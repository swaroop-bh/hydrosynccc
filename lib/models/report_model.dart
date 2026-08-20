// ignore_for_file: constant_identifier_names

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

// ============================================================
// REPORT STATUS
// ============================================================

/// The lifecycle states of a water problem report.
enum ReportStatus {
  submitted,
  under_review,
  assigned,
  in_progress,
  resolved,
  rejected;

  /// The string value stored in Firestore (matches the enum name).
  String get value => name;

  /// Human-readable label shown in the UI.
  String get label {
    switch (this) {
      case ReportStatus.submitted:
        return 'Submitted';
      case ReportStatus.under_review:
        return 'Under Review';
      case ReportStatus.assigned:
        return 'Assigned';
      case ReportStatus.in_progress:
        return 'In Progress';
      case ReportStatus.resolved:
        return 'Resolved';
      case ReportStatus.rejected:
        return 'Rejected';
    }
  }

  /// Colour used for status badges in the UI.
  Color get color {
    switch (this) {
      case ReportStatus.submitted:
        return Colors.blue;
      case ReportStatus.under_review:
        return Colors.orange;
      case ReportStatus.assigned:
        return Colors.purple;
      case ReportStatus.in_progress:
        return Colors.amber.shade700;
      case ReportStatus.resolved:
        return Colors.green;
      case ReportStatus.rejected:
        return Colors.red;
    }
  }

  /// Parses a Firestore string value back into a [ReportStatus].
  /// Falls back to [ReportStatus.submitted] if the value is unrecognised.
  static ReportStatus fromValue(String value) {
    return ReportStatus.values.firstWhere(
      (e) => e.name == value,
      orElse: () => ReportStatus.submitted,
    );
  }
}

// ============================================================
// REPORT MODEL
// ============================================================

/// Represents a single water problem report created by a citizen.
class Report {
  /// Firestore document ID. Null until the document has been created.
  final String? id;

  /// UID of the Firebase Auth user who submitted the report.
  final String userId;

  /// Display name of the submitting user (snapshot at submit time).
  final String userName;

  /// Email of the submitting user (snapshot at submit time).
  final String userEmail;

  /// One of: 'Water Leakage', 'Contaminated Water', 'Water Shortage'.
  final String problemType;

  /// Free-text description entered by the citizen.
  final String description;

  /// GPS latitude captured at report time.
  final double latitude;

  /// GPS longitude captured at report time.
  final double longitude;

  /// Optional human-readable address (from reverse geocoding).
  /// Currently null until a geocoding step is added.
  final String? address;

  /// Download URL of the uploaded photo.
  /// Currently null until Firebase Storage is wired up.
  final String? photoUrl;

  /// Current lifecycle status of the report.
  final ReportStatus status;

  /// UTC timestamp when the report was first created.
  final DateTime createdAt;

  /// UTC timestamp of the most recent update to this report.
  final DateTime updatedAt;

  /// Name of the department or team assigned to resolve this report.
  final String? assignedDepartment;

  /// Comment left by an admin or authority on this report.
  final String? adminComment;

  const Report({
    this.id,
    required this.userId,
    required this.userName,
    required this.userEmail,
    required this.problemType,
    required this.description,
    required this.latitude,
    required this.longitude,
    this.address,
    this.photoUrl,
    this.status = ReportStatus.submitted,
    required this.createdAt,
    required this.updatedAt,
    this.assignedDepartment,
    this.adminComment,
  });

  // ----------------------------------------------------------------
  // FIRESTORE SERIALISATION
  // ----------------------------------------------------------------

  /// Creates a [Report] from a Firestore [DocumentSnapshot].
  factory Report.fromFirestore(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data()!;
    return Report(
      id: doc.id,
      userId: data['userId'] as String? ?? '',
      userName: data['userName'] as String? ?? '',
      userEmail: data['userEmail'] as String? ?? '',
      problemType: data['problemType'] as String? ?? '',
      description: data['description'] as String? ?? '',
      latitude: (data['latitude'] as num?)?.toDouble() ?? 0.0,
      longitude: (data['longitude'] as num?)?.toDouble() ?? 0.0,
      address: data['address'] as String?,
      photoUrl: data['photoUrl'] as String?,
      status: ReportStatus.fromValue(
        data['status'] as String? ?? 'submitted',
      ),
      createdAt:
          (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      updatedAt:
          (data['updatedAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      assignedDepartment: data['assignedDepartment'] as String?,
      adminComment: data['adminComment'] as String?,
    );
  }

  /// Converts this [Report] to a plain map for writing to Firestore.
  Map<String, dynamic> toMap() {
    return {
      'userId': userId,
      'userName': userName,
      'userEmail': userEmail,
      'problemType': problemType,
      'description': description,
      'latitude': latitude,
      'longitude': longitude,
      'address': address,
      'photoUrl': photoUrl,
      'status': status.value,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': Timestamp.fromDate(updatedAt),
      'assignedDepartment': assignedDepartment,
      'adminComment': adminComment,
    };
  }

  // ----------------------------------------------------------------
  // COPY WITH
  // ----------------------------------------------------------------

  /// Returns a copy of this [Report] with the specified fields replaced.
  Report copyWith({
    String? id,
    String? userId,
    String? userName,
    String? userEmail,
    String? problemType,
    String? description,
    double? latitude,
    double? longitude,
    String? address,
    String? photoUrl,
    ReportStatus? status,
    DateTime? createdAt,
    DateTime? updatedAt,
    String? assignedDepartment,
    String? adminComment,
  }) {
    return Report(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      userName: userName ?? this.userName,
      userEmail: userEmail ?? this.userEmail,
      problemType: problemType ?? this.problemType,
      description: description ?? this.description,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      address: address ?? this.address,
      photoUrl: photoUrl ?? this.photoUrl,
      status: status ?? this.status,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      assignedDepartment: assignedDepartment ?? this.assignedDepartment,
      adminComment: adminComment ?? this.adminComment,
    );
  }

  @override
  String toString() =>
      'Report(id: $id, problemType: $problemType, status: ${status.label})';
}
