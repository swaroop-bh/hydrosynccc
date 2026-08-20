import 'package:flutter/material.dart';
import '../models/report_model.dart';
import '../services/firestore_service.dart';

// ============================================================
// REPORT DETAILS PAGE
// ============================================================

/// Screen displaying complete details for a single water problem report.
/// Listens to real-time updates from Firestore so status changes reflect live.
class ReportDetailsPage extends StatelessWidget {
  final Report report;

  const ReportDetailsPage({
    super.key,
    required this.report,
  });

  String _formatDate(DateTime dt) {
    return '${dt.year}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')} '
        '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final reportId = report.id;

    // If reportId is available, stream real-time updates directly from Firestore
    final reportStream = (reportId != null && reportId.isNotEmpty)
        ? FirestoreService.instance.getReportStream(reportId)
        : null;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Report Details'),
      ),
      body: reportStream == null
          ? _buildReportContent(context, report)
          : StreamBuilder<Report?>(
              stream: reportStream,
              initialData: report,
              builder: (context, snapshot) {
                final currentReport = snapshot.data ?? report;
                return _buildReportContent(context, currentReport);
              },
            ),
    );
  }

  Widget _buildReportContent(BuildContext context, Report currentReport) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // HEADER CARD (Problem Type + Status Badge)
          Card(
            elevation: 2,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Text(
                          currentReport.problemType,
                          style: const TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: currentReport.status.color.withAlpha(30),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: currentReport.status.color,
                            width: 1.5,
                          ),
                        ),
                        child: Text(
                          currentReport.status.label,
                          style: TextStyle(
                            color: currentReport.status.color,
                            fontWeight: FontWeight.bold,
                            fontSize: 13,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      const Icon(
                        Icons.calendar_today,
                        size: 16,
                        color: Colors.grey,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        'Submitted on ${_formatDate(currentReport.createdAt)}',
                        style: TextStyle(
                          color: Colors.grey.shade700,
                          fontSize: 14,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 16),

          // STATUS TIMELINE WIDGET
          _StatusTimelineWidget(status: currentReport.status),

          const SizedBox(height: 16),

          // DESCRIPTION CARD
          Card(
            elevation: 2,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Description',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const Divider(height: 20),
                  Text(
                    currentReport.description,
                    style: const TextStyle(
                      fontSize: 16,
                      height: 1.4,
                    ),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 16),

          // PHOTO CARD (IF PRESENT)
          if (currentReport.photoUrl != null &&
              currentReport.photoUrl!.isNotEmpty) ...[
            Card(
              elevation: 2,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Attached Photo',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const Divider(height: 20),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: Image.network(
                        currentReport.photoUrl!,
                        width: double.infinity,
                        fit: BoxFit.cover,
                        loadingBuilder: (context, child, loadingProgress) {
                          if (loadingProgress == null) return child;
                          return Container(
                            height: 200,
                            color: Colors.grey.shade200,
                            child: Center(
                              child: CircularProgressIndicator(
                                value: loadingProgress.expectedTotalBytes != null
                                    ? loadingProgress.cumulativeBytesLoaded /
                                        loadingProgress.expectedTotalBytes!
                                    : null,
                              ),
                            ),
                          );
                        },
                        errorBuilder: (context, error, stackTrace) {
                          return Container(
                            height: 150,
                            color: Colors.grey.shade200,
                            child: const Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  Icons.broken_image,
                                  size: 48,
                                  color: Colors.grey,
                                ),
                                SizedBox(height: 8),
                                Text(
                                  'Could not load photo',
                                  style: TextStyle(color: Colors.grey),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
          ],

          // LOCATION CARD
          Card(
            elevation: 2,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(
                        Icons.location_on,
                        color: Colors.blue,
                      ),
                      SizedBox(width: 8),
                      Text(
                        'Location Details',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  const Divider(height: 20),
                  if (currentReport.address != null &&
                      currentReport.address!.isNotEmpty) ...[
                    Text(
                      currentReport.address!,
                      style: const TextStyle(fontSize: 15),
                    ),
                    const SizedBox(height: 10),
                  ],
                  Text(
                    'Latitude: ${currentReport.latitude.toStringAsFixed(6)}',
                    style: const TextStyle(fontSize: 15),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Longitude: ${currentReport.longitude.toStringAsFixed(6)}',
                    style: const TextStyle(fontSize: 15),
                  ),
                ],
              ),
            ),
          ),

          // ADMIN COMMENT & DEPARTMENT (IF PRESENT)
          if (currentReport.assignedDepartment != null ||
              currentReport.adminComment != null) ...[
            const SizedBox(height: 16),
            Card(
              elevation: 2,
              color: Colors.blue.shade50,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
                side: BorderSide(color: Colors.blue.shade200),
              ),
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(
                      children: [
                        Icon(
                          Icons.admin_panel_settings,
                          color: Colors.blue,
                        ),
                        SizedBox(width: 8),
                        Text(
                          'Administrative Updates',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                    const Divider(height: 20),
                    if (currentReport.assignedDepartment != null) ...[
                      Text(
                        'Assigned Department: ${currentReport.assignedDepartment}',
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 15,
                        ),
                      ),
                      const SizedBox(height: 8),
                    ],
                    if (currentReport.adminComment != null) ...[
                      const Text(
                        'Official Remarks:',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        currentReport.adminComment!,
                        style: const TextStyle(fontSize: 15),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],

          const SizedBox(height: 16),

          // METADATA CARD
          Card(
            elevation: 1,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Report ID: ${currentReport.id ?? "N/A"}',
                    style: TextStyle(
                      fontSize: 13,
                      color: Colors.grey.shade600,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Last Updated: ${_formatDate(currentReport.updatedAt)}',
                    style: TextStyle(
                      fontSize: 13,
                      color: Colors.grey.shade600,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================
// STATUS TIMELINE WIDGET
// ============================================================

class _StatusTimelineWidget extends StatelessWidget {
  final ReportStatus status;

  const _StatusTimelineWidget({required this.status});

  static const List<ReportStatus> _steps = [
    ReportStatus.submitted,
    ReportStatus.under_review,
    ReportStatus.assigned,
    ReportStatus.in_progress,
    ReportStatus.resolved,
  ];

  @override
  Widget build(BuildContext context) {
    // If report is rejected, display a clear rejection banner instead of normal progression
    if (status == ReportStatus.rejected) {
      return Card(
        elevation: 2,
        color: Colors.red.shade50,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(color: Colors.red.shade300),
        ),
        child: const Padding(
          padding: EdgeInsets.all(20),
          child: Row(
            children: [
              Icon(Icons.cancel, color: Colors.red, size: 36),
              SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Report Rejected',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Colors.red,
                      ),
                    ),
                    SizedBox(height: 4),
                    Text(
                      'This report was reviewed and marked as rejected by authority.',
                      style: TextStyle(fontSize: 13, color: Colors.black87),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    }

    final currentIndex = _steps.indexOf(status);

    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(Icons.timeline, color: Colors.blue),
                SizedBox(width: 8),
                Text(
                  'Status Timeline',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const Divider(height: 24),
            ListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: _steps.length,
              itemBuilder: (context, index) {
                final step = _steps[index];
                final isCompleted = index < currentIndex;
                final isCurrent = index == currentIndex;
                final isLast = index == _steps.length - 1;

                Color iconColor;
                IconData iconData;
                TextStyle textStyle;

                if (isCompleted) {
                  iconColor = Colors.green;
                  iconData = Icons.check_circle;
                  textStyle = const TextStyle(
                    fontWeight: FontWeight.w600,
                    color: Colors.black87,
                    fontSize: 15,
                  );
                } else if (isCurrent) {
                  iconColor = step.color;
                  iconData = Icons.radio_button_checked;
                  textStyle = TextStyle(
                    fontWeight: FontWeight.bold,
                    color: step.color,
                    fontSize: 16,
                  );
                } else {
                  iconColor = Colors.grey.shade400;
                  iconData = Icons.circle_outlined;
                  textStyle = TextStyle(
                    color: Colors.grey.shade500,
                    fontSize: 14,
                  );
                }

                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // STEP ICON + VERTICAL LINE
                    Column(
                      children: [
                        Icon(iconData, color: iconColor, size: 24),
                        if (!isLast)
                          Container(
                            width: 2,
                            height: 32,
                            color: isCompleted
                                ? Colors.green
                                : Colors.grey.shade300,
                          ),
                      ],
                    ),
                    const SizedBox(width: 16),
                    // STEP TEXT + BADGE
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.only(top: 2),
                        child: Row(
                          children: [
                            Text(step.label, style: textStyle),
                            if (isCurrent) ...[
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: step.color.withAlpha(30),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Text(
                                  'Current',
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: step.color,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
