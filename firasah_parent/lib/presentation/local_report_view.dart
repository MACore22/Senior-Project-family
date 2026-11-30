// ignore_for_file: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';

import '../data/local_api.dart';
import '../data/report_export.dart';
import '../domain/local_report.dart';
import 'hisn_report_summary.dart';

class LocalReportView extends StatefulWidget {
  const LocalReportView({
    super.key,
    required this.api,
    required this.owner,
    required this.arabic,
    this.initialChildId,
  });
  final LocalApi api;
  final String owner;
  final bool arabic;
  final int? initialChildId;
  @override
  State<LocalReportView> createState() => _LocalReportViewState();
}

class _LocalReportViewState extends State<LocalReportView> {
  int days = 7;
  int? childId;
  late Future<List<dynamic>> children;
  late Future<LocalReport> future;
  bool exporting = false;
  String tr(String ar, String en) => widget.arabic ? ar : en;
  @override
  void initState() {
    super.initState();
    childId = widget.initialChildId;
    children = widget.api
        .call('/children', token: widget.owner)
        .then((value) => value as List<dynamic>);
    future = widget.api.localReport(
      widget.owner,
      DateTime.now(),
      days,
      childId: childId,
    );
  }

  void select(int value) => setState(() {
    days = value;
    future = widget.api.localReport(
      widget.owner,
      DateTime.now(),
      days,
      childId: childId,
    );
  });
  Future<void> share(LocalReport report, {required bool pdf}) async {
    setState(() => exporting = true);
    try {
      final bytes = pdf
          ? await ReportExport.pdf(
              report,
              scope: childId == null
                  ? 'All demo profiles'
                  : 'Demo profile #$childId',
            )
          : ReportExport.csv(
              report,
              scope: childId == null
                  ? 'All demo profiles'
                  : 'Demo profile #$childId',
            );
      final extension = pdf ? 'pdf' : 'csv';
      await SharePlus.instance.share(
        ShareParams(
          files: [
            XFile.fromData(
              bytes,
              mimeType: pdf ? 'application/pdf' : 'text/csv',
            ),
          ],
          fileNameOverrides: ['hisn_demo_${report.days}d.$extension'],
          title: tr('مشاركة تقرير تجريبي', 'Share demo report'),
        ),
      );
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              tr(
                'تعذر إنشاء التقرير أو فتح المشاركة.',
                'Could not create the report or open sharing.',
              ),
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => exporting = false);
    }
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        tr('تقرير محلي', 'Local report'),
        style: Theme.of(context).textTheme.titleLarge?.copyWith(
          fontWeight: FontWeight.bold,
          color: Theme.of(context).colorScheme.primary,
        ),
      ),
      const SizedBox(height: 8),
      Text(
        tr(
          'بيانات تجريبية لملفات غير مرتبطة بأجهزة.',
          'Demo profiles are not linked to devices.',
        ),
        style: Theme.of(context).textTheme.bodySmall,
      ),
      const SizedBox(height: 12),
      ExpansionTile(
        title: Text(tr('اختيار ملف التقرير', 'Choose report profile')),
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: FutureBuilder<List<dynamic>>(
              future: children,
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return Text(
                    tr('تعذر تحميل الملفات.', 'Could not load profiles.'),
                  );
                }
                if (!snapshot.hasData) return const CircularProgressIndicator();
                return DropdownButtonFormField<int>(
                  initialValue: childId,
                  decoration: InputDecoration(
                    labelText: tr(
                      'ملف التقرير التجريبي',
                      'Demo report profile',
                    ),
                  ),
                  items: [
                    DropdownMenuItem<int>(
                      value: null,
                      child: Text(tr('كل الملفات', 'All profiles')),
                    ),
                    for (final child in snapshot.data!)
                      DropdownMenuItem<int>(
                        value: child['id'] as int,
                        child: Text(child['name'] as String),
                      ),
                  ],
                  onChanged: (value) {
                    childId = value;
                    select(days);
                  },
                );
              },
            ),
          ),
        ],
      ),
      const SizedBox(height: 12),
      Wrap(
        spacing: 8,
        children: [
          for (final option in [1, 7, 30])
            ChoiceChip(
              label: Text(
                option == 1
                    ? tr('اليوم', 'Today')
                    : option == 7
                    ? tr('آخر ٧ أيام', 'Last 7 days')
                    : tr('آخر ٣٠ يوماً', 'Last 30 days'),
              ),
              selected: days == option,
              onSelected: (_) => select(option),
            ),
        ],
      ),
      FutureBuilder<LocalReport>(
        future: future,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return TextButton(
              onPressed: () => select(days),
              child: Text(
                tr(
                  'تعذر تحميل التقرير، أعد المحاولة',
                  'Could not load report. Retry',
                ),
              ),
            );
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final report = snapshot.data!;
          return HisnReportSummary(
            report: report,
            arabic: widget.arabic,
            exporting: exporting,
            onPdf: () => share(report, pdf: true),
            onCsv: () => share(report, pdf: false),
          );
        },
      ),
    ],
  );
}
