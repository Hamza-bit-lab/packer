import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/api/report_repository.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/skeleton.dart';
import '../../auth/providers/auth_provider.dart';

/// Reports the user filed, with where each one stands. A report should never
/// disappear into a void.
class MyReportsScreen extends StatefulWidget {
  const MyReportsScreen({super.key});

  @override
  State<MyReportsScreen> createState() => _MyReportsScreenState();
}

class _MyReportsScreenState extends State<MyReportsScreen> {
  List<MyReport> _reports = [];
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      _reports = await ReportRepository(
        context.read<AuthProvider>().client,
      ).fetchMine();
    } catch (_) {
      _error = 'Could not load your reports. Pull down to try again.';
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  static String _reason(String value) {
    final text = value.replaceAll('_', ' ');
    return text[0].toUpperCase() + text.substring(1);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('My reports')),
      body: _isLoading
          ? const Padding(
              padding: EdgeInsets.all(20),
              child: SkeletonCards(count: 3, cardHeight: 110),
            )
          : RefreshIndicator(
              color: AppColors.primary,
              onRefresh: _load,
              child: _error != null
                  ? ListView(
                      children: [
                        Padding(
                          padding: const EdgeInsets.all(32),
                          child: Text(
                            _error!,
                            textAlign: TextAlign.center,
                            style: TextStyle(color: AppColors.textSecondary),
                          ),
                        ),
                      ],
                    )
                  : _reports.isEmpty
                  ? ListView(
                      children: const [
                        SizedBox(height: 80),
                        EmptyState(
                          icon: Icons.flag_outlined,
                          title: 'No reports',
                          message:
                              'If something goes wrong with a booking or a person, use "Report" and you will see its progress here.',
                        ),
                      ],
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.all(20),
                      itemCount: _reports.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 12),
                      itemBuilder: (context, i) => _ReportTile(
                        report: _reports[i],
                        reason: _reason(_reports[i].reason),
                      ),
                    ),
            ),
    );
  }
}

class _ReportTile extends StatelessWidget {
  const _ReportTile({required this.report, required this.reason});

  final MyReport report;
  final String reason;

  @override
  Widget build(BuildContext context) {
    final (label, color, bg) = switch (report.status) {
      'reviewed' => ('Resolved', AppColors.success, AppColors.successSoft),
      'dismissed' => (
        'Closed',
        AppColors.textSecondary,
        AppColors.surfaceMuted,
      ),
      _ => ('Under review', AppColors.warning, AppColors.warningSoft),
    };

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadii.tile),
        boxShadow: AppShadows.card,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  reason,
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 15,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: bg,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  label,
                  style: TextStyle(
                    color: color,
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          if (report.reportedUserName != null) ...[
            const SizedBox(height: 2),
            Text(
              'About ${report.reportedUserName}',
              style: TextStyle(color: AppColors.textSecondary, fontSize: 12.5),
            ),
          ],
          if (report.details != null && report.details!.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(report.details!, style: const TextStyle(fontSize: 13.5)),
          ],
          if (report.adminResponse != null &&
              report.adminResponse!.isNotEmpty) ...[
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.accentSoft,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                'Packer team: ${report.adminResponse}',
                style: const TextStyle(fontSize: 13, height: 1.35),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
