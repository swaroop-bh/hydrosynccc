import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:geolocator/geolocator.dart';

import '../models/report_model.dart';
import 'notification_service.dart';

// ============================================================
// FIRESTORE SERVICE
// ============================================================

/// Singleton service that wraps all Firestore reads and writes
/// for the HydroSync app.
///
/// Usage:
///   final id = await FirestoreService.instance.createReport(report);
///   final stream = FirestoreService.instance.getUserReports(uid);
class FirestoreService {
  FirestoreService._();

  /// The single shared instance.
  static final FirestoreService instance = FirestoreService._();

  final FirebaseFirestore _db = FirebaseFirestore.instance;

  // Collection names
  static const String _reports = 'reports';
  static const String _users = 'users';

  // ----------------------------------------------------------------
  // USER PROFILE
  // ----------------------------------------------------------------

  /// Saves (or overwrites) the extended user profile in Firestore
  /// after successful registration. Called from [RegisterPage].
  ///
  /// Fields stored: uid, name, email, phone, location, role, isAdmin, createdAt, updatedAt.
  Future<void> saveUserProfile({
    required String uid,
    required String name,
    required String email,
    required String phone,
    required String location,
    String? role,
  }) async {
    final userRole = role ?? (email.toLowerCase().contains('admin') ? 'admin' : 'citizen');
    final isAdmin = userRole == 'admin';

    await _db.collection(_users).doc(uid).set({
      'uid': uid,
      'name': name,
      'email': email,
      'phone': phone,
      'location': location,
      'role': userRole,
      'isAdmin': isAdmin,
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  /// Returns the stored profile for [uid], or null if not found.
  Future<Map<String, dynamic>?> getUserProfile(String uid) async {
    final doc = await _db.collection(_users).doc(uid).get();
    return doc.data();
  }

  /// Checks whether a user with [uid] and optional [email] has admin permissions.
  Future<bool> checkIsAdmin(String uid, [String? email]) async {
    if (email != null && email.toLowerCase().contains('admin')) {
      return true;
    }
    final doc = await _db.collection(_users).doc(uid).get();
    if (!doc.exists || doc.data() == null) return false;
    final data = doc.data()!;
    final role = data['role'] as String? ?? '';
    final isAdminBool = data['isAdmin'] as bool? ?? false;
    return role == 'admin' || isAdminBool;
  }

  // ----------------------------------------------------------------
  // REPORTS — CREATE
  // ----------------------------------------------------------------

  /// Generates a new unique document ID for a report without writing it yet.
  String newReportId() {
    return _db.collection(_reports).doc().id;
  }

  /// Writes [report] to the 'reports' collection and returns the
  /// auto-generated Firestore document ID.
  ///
  /// NOTE: A composite Firestore index on (userId ASC, createdAt DESC)
  /// is required for [getUserReports]. Firestore will print a URL in
  /// the debug console the first time that query runs — click it to
  /// create the index automatically.
  Future<String> createReport(Report report) async {
    final docRef = await _db.collection(_reports).add(report.toMap());
    return docRef.id;
  }

  /// Writes [report] to the 'reports' collection using a specified document ID.
  Future<void> createReportWithId(String reportId, Report report) async {
    await _db.collection(_reports).doc(reportId).set(report.toMap());
  }

  // ----------------------------------------------------------------
  // REPORTS — READ
  // ----------------------------------------------------------------

  /// Real-time stream of all reports submitted by [userId],
  /// newest first.
  ///
  /// Requires a composite index: userId (ASC) + createdAt (DESC).
  Stream<List<Report>> getUserReports(String userId) {
    return _db
        .collection(_reports)
        .where('userId', isEqualTo: userId)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map(
          (snapshot) =>
              snapshot.docs.map((doc) => Report.fromFirestore(doc)).toList(),
        );
  }

  /// Real-time stream of ALL reports across all users, newest first.
  /// Intended for admin / authority dashboards.
  Stream<List<Report>> getAllReports() {
    return _db
        .collection(_reports)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map(
          (snapshot) =>
              snapshot.docs.map((doc) => Report.fromFirestore(doc)).toList(),
        );
  }

  /// Checks for active reports near the specified [latitude] and [longitude]
  /// matching the [problemType].
  ///
  /// Returns a list of nearby active [Report] items with their distances in meters,
  /// sorted closest first. Filters out resolved or rejected reports.
  Future<List<MapEntry<Report, double>>> findNearbyDuplicates({
    required String problemType,
    required double latitude,
    required double longitude,
    double maxDistanceMeters = 300.0,
  }) async {
    final snapshot = await _db
        .collection(_reports)
        .where('problemType', isEqualTo: problemType)
        .get();

    final List<MapEntry<Report, double>> nearbyList = [];

    for (var doc in snapshot.docs) {
      final report = Report.fromFirestore(doc);
      // Ignore resolved or rejected reports
      if (report.status == ReportStatus.resolved ||
          report.status == ReportStatus.rejected) {
        continue;
      }

      final distance = Geolocator.distanceBetween(
        latitude,
        longitude,
        report.latitude,
        report.longitude,
      );

      if (distance <= maxDistanceMeters) {
        nearbyList.add(MapEntry(report, distance));
      }
    }

    nearbyList.sort((a, b) => a.value.compareTo(b.value));
    return nearbyList;
  }

  /// Real-time stream of reports filtered to a specific [status],
  /// newest first.
  Stream<List<Report>> getReportsByStatus(ReportStatus status) {
    return _db
        .collection(_reports)
        .where('status', isEqualTo: status.value)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map(
          (snapshot) =>
              snapshot.docs.map((doc) => Report.fromFirestore(doc)).toList(),
        );
  }

  /// Fetches a single report document by its [reportId].
  /// Returns null if the document does not exist.
  Future<Report?> getReportById(String reportId) async {
    final doc = await _db.collection(_reports).doc(reportId).get();
    if (!doc.exists) return null;
    return Report.fromFirestore(doc);
  }

  /// Real-time stream of a single report document by its [reportId].
  /// Emits updated [Report] whenever the document changes in Firestore.
  Stream<Report?> getReportStream(String reportId) {
    return _db.collection(_reports).doc(reportId).snapshots().map((doc) {
      if (!doc.exists || doc.data() == null) return null;
      return Report.fromFirestore(doc);
    });
  }

  // ----------------------------------------------------------------
  // REPORTS — UPDATE
  // ----------------------------------------------------------------

  /// Partially updates a report's mutable admin fields.
  ///
  /// Only the non-null arguments are written; [updatedAt] is always
  /// set to the server timestamp.
  ///
  /// Parameters:
  /// - [status] — new lifecycle status.
  /// - [adminComment] — comment from the reviewing authority.
  /// - [assignedDepartment] — department tasked with resolving the issue.
  Future<void> updateReport(
    String reportId, {
    ReportStatus? status,
    String? adminComment,
    String? assignedDepartment,
  }) async {
    Report? existingReport;
    if (status != null) {
      existingReport = await getReportById(reportId);
    }

    final Map<String, dynamic> updates = {
      'updatedAt': FieldValue.serverTimestamp(),
    };

    if (status != null) updates['status'] = status.value;
    if (adminComment != null) updates['adminComment'] = adminComment;
    if (assignedDepartment != null) {
      updates['assignedDepartment'] = assignedDepartment;
    }

    await _db.collection(_reports).doc(reportId).update(updates);

    // Dispatch notification ONLY for major status changes (Under Review, Assigned, In Progress, Resolved)
    if (status != null && existingReport != null) {
      if (NotificationService.instance.isNotifiableStatusChange(
        existingReport.status,
        status,
      )) {
        await NotificationService.instance.dispatchStatusNotification(
          report: existingReport,
          newStatus: status,
          adminComment: adminComment,
        );
      }
    }
  }

  /// Updates the [photoUrl] on an existing report after the image has
  /// been uploaded to Firebase Storage.
  Future<void> updateReportPhoto(String reportId, String photoUrl) async {
    await _db.collection(_reports).doc(reportId).update({
      'photoUrl': photoUrl,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  // ----------------------------------------------------------------
  // REPORTS — DELETE
  // ----------------------------------------------------------------

  /// Permanently removes a report document. Intended for admin use only.
  Future<void> deleteReport(String reportId) async {
    await _db.collection(_reports).doc(reportId).delete();
  }
}
