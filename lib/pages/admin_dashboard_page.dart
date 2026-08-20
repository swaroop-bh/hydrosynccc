import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/report_model.dart';
import '../services/firestore_service.dart';
import 'report_details_page.dart';
import 'reports_map_page.dart';

// ============================================================
// ADMIN DASHBOARD PAGE
// ============================================================

/// Dashboard for administrators to view, filter, assign, and update water problem reports.
class AdminDashboardPage extends StatefulWidget {
  const AdminDashboardPage({super.key});

  @override
  State<AdminDashboardPage> createState() => _AdminDashboardPageState();
}

class _AdminDashboardPageState extends State<AdminDashboardPage> {
  ReportStatus? _selectedFilter; // null means 'All'
  bool _checkingAdmin = true;
  bool _isAdmin = false;

  @override
  void initState() {
    super.initState();
    _verifyAdminAccess();
  }

  Future<void> _verifyAdminAccess() async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) {
        if (mounted) {
          setState(() {
            _checkingAdmin = false;
            _isAdmin = false;
          });
        }
        return;
      }

      final isAdmin = await FirestoreService.instance.checkIsAdmin(user.uid, user.email);
      if (mounted) {
        setState(() {
          _checkingAdmin = false;
          _isAdmin = isAdmin;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _checkingAdmin = false;
          _isAdmin = false;
        });
      }
    }
  }

  String _formatDate(DateTime dt) {
    return '${dt.year}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')} '
        '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
  }

  void _openUpdateDialog(BuildContext context, Report report) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => _AdminUpdateBottomSheet(report: report),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Admin Dashboard'),
        actions: [
          IconButton(
            tooltip: 'Admin Map Overview',
            icon: const Icon(Icons.map_outlined),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const ReportsMapPage(isAdmin: true),
                ),
              );
            },
          ),
          IconButton(
            tooltip: 'Refresh Access',
            icon: const Icon(Icons.refresh),
            onPressed: () {
              setState(() {
                _checkingAdmin = true;
              });
              _verifyAdminAccess();
            },
          ),
        ],
      ),
      body: _checkingAdmin
          ? const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CircularProgressIndicator(),
                  SizedBox(height: 16),
                  Text('Verifying admin privileges...'),
                ],
              ),
            )
          : !_isAdmin
              ? _buildAccessDeniedWidget(context)
              : StreamBuilder<List<Report>>(
                  stream: FirestoreService.instance.getAllReports(),
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Center(
                        child: CircularProgressIndicator(),
                      );
                    }

                    if (snapshot.hasError) {
                      return Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Icon(
                                Icons.error_outline,
                                color: Colors.red,
                                size: 60,
                              ),
                              const SizedBox(height: 16),
                              Text(
                                'Error loading admin data:\n${snapshot.error}',
                                textAlign: TextAlign.center,
                              ),
                            ],
                          ),
                        ),
                      );
                    }

                    final allReports = snapshot.data ?? [];

                    // Calculate counts per status
                    final totalCount = allReports.length;
                    final Map<ReportStatus, int> counts = {
                      for (var status in ReportStatus.values) status: 0,
                    };

                    for (var r in allReports) {
                      counts[r.status] = (counts[r.status] ?? 0) + 1;
                    }

                    // Apply filter if selected
                    final filteredReports = _selectedFilter == null
                        ? allReports
                        : allReports
                            .where((r) => r.status == _selectedFilter)
                            .toList();

                    return Column(
                      children: [
                        // METRICS SUMMARY HEADER
                        Container(
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          color: Colors.blue.shade50,
                          child: SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            child: Row(
                              children: [
                                _MetricChip(
                                  label: 'All Reports ($totalCount)',
                                  color: Colors.blueGrey,
                                  isSelected: _selectedFilter == null,
                                  onTap: () {
                                    setState(() {
                                      _selectedFilter = null;
                                    });
                                  },
                                ),
                                for (var status in ReportStatus.values) ...[
                                  const SizedBox(width: 8),
                                  _MetricChip(
                                    label: '${status.label} (${counts[status] ?? 0})',
                                    color: status.color,
                                    isSelected: _selectedFilter == status,
                                    onTap: () {
                                      setState(() {
                                        _selectedFilter = status;
                                      });
                                    },
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ),

                        // REPORT LIST
                        Expanded(
                          child: filteredReports.isEmpty
                              ? Center(
                                  child: Text(
                                    _selectedFilter == null
                                        ? 'No reports in system yet.'
                                        : 'No reports under "${_selectedFilter!.label}".',
                                    style: const TextStyle(
                                      fontSize: 16,
                                      color: Colors.grey,
                                    ),
                                  ),
                                )
                              : ListView.builder(
                                  padding: const EdgeInsets.all(16),
                                  itemCount: filteredReports.length,
                                  itemBuilder: (context, index) {
                                    final report = filteredReports[index];
                                    return _AdminReportCard(
                                      report: report,
                                      formattedDate: _formatDate(report.createdAt),
                                      onViewDetails: () {
                                        Navigator.push(
                                          context,
                                          MaterialPageRoute(
                                            builder: (_) => ReportDetailsPage(
                                              report: report,
                                            ),
                                          ),
                                        );
                                      },
                                      onManage: () {
                                        _openUpdateDialog(context, report);
                                      },
                                    );
                                  },
                                ),
                        ),
                      ],
                    );
                  },
                ),
    );
  }

  Widget _buildAccessDeniedWidget(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.gavel,
              size: 80,
              color: Colors.redAccent,
            ),
            const SizedBox(height: 20),
            const Text(
              'Access Denied',
              style: TextStyle(
                fontSize: 26,
                fontWeight: FontWeight.bold,
                color: Colors.redAccent,
              ),
            ),
            const SizedBox(height: 12),
            const Text(
              'You do not have administrator privileges to view this section.\n'
              'Only authorized accounts can manage reports.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 15,
                color: Colors.black87,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: () {
                Navigator.pop(context);
              },
              icon: const Icon(Icons.arrow_back),
              label: const Text('Back to Home'),
            ),
          ],
        ),
      ),
    );
  }
}

// ============================================================
// METRIC CHIP WIDGET
// ============================================================

class _MetricChip extends StatelessWidget {
  final String label;
  final Color color;
  final bool isSelected;
  final VoidCallback onTap;

  const _MetricChip({
    required this.label,
    required this.color,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return FilterChip(
      selected: isSelected,
      label: Text(
        label,
        style: TextStyle(
          color: isSelected ? Colors.white : color,
          fontWeight: isSelected ? FontWeight.bold : FontWeight.w600,
          fontSize: 13,
        ),
      ),
      selectedColor: color,
      backgroundColor: color.withAlpha(20),
      side: BorderSide(
        color: isSelected ? color : color.withAlpha(100),
      ),
      onSelected: (_) => onTap(),
    );
  }
}

// ============================================================
// ADMIN REPORT CARD
// ============================================================

class _AdminReportCard extends StatelessWidget {
  final Report report;
  final String formattedDate;
  final VoidCallback onViewDetails;
  final VoidCallback onManage;

  const _AdminReportCard({
    required this.report,
    required this.formattedDate,
    required this.onViewDetails,
    required this.onManage,
  });

  @override
  Widget build(BuildContext context) {
    final hasPhoto = report.photoUrl != null && report.photoUrl!.isNotEmpty;

    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      elevation: 3,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // USER INFO & STATUS
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        report.userName,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        report.userEmail,
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey.shade700,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: report.status.color.withAlpha(25),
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

            const Divider(height: 20),

            // PROBLEM TYPE & DESCRIPTION
            Text(
              report.problemType,
              style: const TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.bold,
                color: Colors.blue,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              report.description,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 14),
            ),

            const SizedBox(height: 10),

            // ASSIGNED DEPT & COMMENT (IF ANY)
            if (report.assignedDepartment != null) ...[
              Text(
                'Department: ${report.assignedDepartment}',
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: Colors.purple,
                ),
              ),
              const SizedBox(height: 4),
            ],

            // DATE & PHOTO BADGE
            Row(
              children: [
                const Icon(Icons.calendar_today, size: 14, color: Colors.grey),
                const SizedBox(width: 4),
                Text(
                  formattedDate,
                  style: const TextStyle(fontSize: 12, color: Colors.grey),
                ),
                if (hasPhoto) ...[
                  const SizedBox(width: 12),
                  const Icon(Icons.photo, size: 14, color: Colors.blue),
                  const SizedBox(width: 2),
                  const Text(
                    'Photo',
                    style: TextStyle(fontSize: 12, color: Colors.blue),
                  ),
                ],
              ],
            ),

            const SizedBox(height: 14),

            // ACTION BUTTONS
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                OutlinedButton.icon(
                  onPressed: onViewDetails,
                  icon: const Icon(Icons.visibility, size: 16),
                  label: const Text('Details'),
                ),
                const SizedBox(width: 10),
                ElevatedButton.icon(
                  onPressed: onManage,
                  icon: const Icon(Icons.edit, size: 16),
                  label: const Text('Manage'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// ============================================================
// ADMIN UPDATE BOTTOM SHEET
// ============================================================

class _AdminUpdateBottomSheet extends StatefulWidget {
  final Report report;

  const _AdminUpdateBottomSheet({required this.report});

  @override
  State<_AdminUpdateBottomSheet> createState() => _AdminUpdateBottomSheetState();
}

class _AdminUpdateBottomSheetState extends State<_AdminUpdateBottomSheet> {
  late ReportStatus _selectedStatus;
  late TextEditingController _departmentController;
  late TextEditingController _commentController;
  bool _saving = false;

  final List<String> _departmentPresets = [
    'Water Maintenance & Repair',
    'Water Quality & Health Division',
    'Sanitation & Drainage Team',
    'Emergency Pipeline Crew',
    'Customer Relations',
  ];

  @override
  void initState() {
    super.initState();
    _selectedStatus = widget.report.status;
    _departmentController = TextEditingController(
      text: widget.report.assignedDepartment ?? '',
    );
    _commentController = TextEditingController(
      text: widget.report.adminComment ?? '',
    );
  }

  @override
  void dispose() {
    _departmentController.dispose();
    _commentController.dispose();
    super.dispose();
  }

  Future<void> _saveChanges() async {
    if (widget.report.id == null) return;

    setState(() {
      _saving = true;
    });

    try {
      await FirestoreService.instance.updateReport(
        widget.report.id!,
        status: _selectedStatus,
        assignedDepartment: _departmentController.text.trim().isNotEmpty
            ? _departmentController.text.trim()
            : null,
        adminComment: _commentController.text.trim().isNotEmpty
            ? _commentController.text.trim()
            : null,
      );

      if (!mounted) return;

      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Report updated successfully!'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to update report: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _saving = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        top: 20,
        left: 20,
        right: 20,
        bottom: MediaQuery.of(context).viewInsets.bottom + 20,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Manage Report',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Report ID: ${widget.report.id ?? "N/A"}',
              style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
            ),
            const Divider(height: 24),

            // STATUS DROPDOWN
            const Text(
              'Update Status',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
            ),
            const SizedBox(height: 8),
            DropdownButtonFormField<ReportStatus>(
              value: _selectedStatus,
              decoration: const InputDecoration(
                border: OutlineInputBorder(),
                contentPadding: EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              ),
              items: ReportStatus.values.map((status) {
                return DropdownMenuItem(
                  value: status,
                  child: Row(
                    children: [
                      Icon(Icons.circle, color: status.color, size: 14),
                      const SizedBox(width: 8),
                      Text(status.label),
                    ],
                  ),
                );
              }).toList(),
              onChanged: (val) {
                if (val != null) {
                  setState(() {
                    _selectedStatus = val;
                  });
                }
              },
            ),

            const SizedBox(height: 16),

            // ASSIGN DEPARTMENT
            const Text(
              'Assign Department',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _departmentController,
              decoration: InputDecoration(
                border: const OutlineInputBorder(),
                hintText: 'e.g. Pipeline Repair Crew',
                suffixIcon: PopupMenuButton<String>(
                  icon: const Icon(Icons.arrow_drop_down),
                  onSelected: (val) {
                    setState(() {
                      _departmentController.text = val;
                    });
                  },
                  itemBuilder: (context) {
                    return _departmentPresets.map((preset) {
                      return PopupMenuItem(
                        value: preset,
                        child: Text(preset),
                      );
                    }).toList();
                  },
                ),
              ),
            ),

            const SizedBox(height: 16),

            // ADMIN COMMENT / REMARKS
            const Text(
              'Admin Remarks / Remarks for User',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _commentController,
              maxLines: 3,
              decoration: const InputDecoration(
                border: OutlineInputBorder(),
                hintText: 'Enter official remarks or update notes...',
              ),
            ),

            const SizedBox(height: 24),

            // SAVE BUTTON
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton.icon(
                onPressed: _saving ? null : _saveChanges,
                icon: _saving
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.save),
                label: Text(
                  _saving ? 'Saving Updates...' : 'Save Updates',
                  style: const TextStyle(fontSize: 16),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
