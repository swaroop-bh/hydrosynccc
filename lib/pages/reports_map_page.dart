import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/report_model.dart';
import '../services/firestore_service.dart';
import 'report_details_page.dart';

// ============================================================
// REPORTS MAP PAGE
// ============================================================

/// Interactive Map displaying report locations.
/// - Citizens see only their own reports on the map.
/// - Administrators see all reports across the system.
/// - Tapping a marker opens full report details.
class ReportsMapPage extends StatefulWidget {
  final bool isAdmin;

  const ReportsMapPage({
    super.key,
    this.isAdmin = false,
  });

  @override
  State<ReportsMapPage> createState() => _ReportsMapPageState();
}

class _ReportsMapPageState extends State<ReportsMapPage> {
  final MapController _mapController = MapController();


  void _showReportPreview(BuildContext context, Report report) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      report.problemType,
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: report.status.color.withAlpha(30),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: report.status.color,
                        width: 1.2,
                      ),
                    ),
                    child: Text(
                      report.status.label,
                      style: TextStyle(
                        color: report.status.color,
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              if (widget.isAdmin) ...[
                Text(
                  'Submitted by: ${report.userName} (${report.userEmail})',
                  style: TextStyle(fontSize: 13, color: Colors.grey.shade700),
                ),
                const SizedBox(height: 4),
              ],
              Text(
                report.description,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 14),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  const Icon(Icons.location_on, size: 16, color: Colors.blue),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      report.address != null && report.address!.isNotEmpty
                          ? report.address!
                          : 'Lat: ${report.latitude.toStringAsFixed(4)}, Lng: ${report.longitude.toStringAsFixed(4)}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 13, color: Colors.grey),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton.icon(
                  onPressed: () {
                    Navigator.pop(context);
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => ReportDetailsPage(report: report),
                      ),
                    );
                  },
                  icon: const Icon(Icons.info_outline),
                  label: const Text('View Full Details'),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final currentUser = FirebaseAuth.instance.currentUser;
    final stream = widget.isAdmin
        ? FirestoreService.instance.getAllReports()
        : (currentUser != null
            ? FirestoreService.instance.getUserReports(currentUser.uid)
            : Stream.value(<Report>[]));

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.isAdmin ? 'Admin Map Overview' : 'My Reports Map'),
      ),
      body: StreamBuilder<List<Report>>(
        stream: stream,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CircularProgressIndicator(),
                  SizedBox(height: 16),
                  Text('Loading map reports...'),
                ],
              ),
            );
          }

          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  'Error loading map reports:\n${snapshot.error}',
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }

          final reports = snapshot.data ?? [];

          if (reports.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.map_outlined,
                      size: 80,
                      color: Colors.blue.shade200,
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'No Map Locations Yet',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      widget.isAdmin
                          ? 'No reports have been submitted in the system.'
                          : 'You have not submitted any reports with GPS location yet.',
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: Colors.grey),
                    ),
                  ],
                ),
              ),
            );
          }

          // Calculate center of reports
          double sumLat = 0;
          double sumLng = 0;
          for (var r in reports) {
            sumLat += r.latitude;
            sumLng += r.longitude;
          }
          final centerLat = sumLat / reports.length;
          final centerLng = sumLng / reports.length;

          return FlutterMap(
            mapController: _mapController,
            options: MapOptions(
              initialCenter: LatLng(centerLat, centerLng),
              initialZoom: 12.0,
            ),
            children: [
              TileLayer(
                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'com.example.hydrosync',
              ),
              MarkerLayer(
                markers: reports.map((report) {
                  return Marker(
                    width: 44,
                    height: 44,
                    point: LatLng(report.latitude, report.longitude),
                    child: GestureDetector(
                      onTap: () => _showReportPreview(context, report),
                      child: Container(
                        decoration: BoxDecoration(
                          color: report.status.color,
                          shape: BoxShape.circle,
                          boxShadow: const [
                            BoxShadow(
                              color: Colors.black26,
                              blurRadius: 6,
                              offset: Offset(0, 3),
                            ),
                          ],
                          border: Border.all(
                            color: Colors.white,
                            width: 2.5,
                          ),
                        ),
                        child: Icon(
                          _getIconForType(report.problemType),
                          color: Colors.white,
                          size: 22,
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ],
          );
        },
      ),
    );
  }

  IconData _getIconForType(String type) {
    if (type.contains('Leak')) return Icons.water_drop;
    if (type.contains('Contaminat')) return Icons.warning;
    return Icons.waves;
  }
}
