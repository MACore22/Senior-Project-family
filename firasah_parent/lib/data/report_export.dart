import 'dart:convert';
import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../domain/local_report.dart';

abstract final class ReportExport {
  static String _date(DateTime date) => date.toIso8601String().substring(0, 10);
  static String _cell(String input) {
    var value = input;
    if (RegExp(r'^\s*[=+\-@\t\r]').hasMatch(value)) value = "'$value";
    return '"${value.replaceAll('"', '""')}"';
  }

  static Uint8List csv(
    LocalReport report, {
    String scope = 'All demo profiles',
  }) {
    final lines = <String>[
      '"HISN DEMO DATA - fictional activity, not device monitoring"',
      '"Scope",${_cell(scope)}',
      '"Period","${_date(report.start)}","${_date(report.end)}"',
      '"Stored minutes (may be incomplete)",${report.totalMinutes}',
      '"Previous stored minutes (may be incomplete)",${report.previousMinutes}',
      '"Change percent",${report.changePercent?.toStringAsFixed(1) ?? 'N/A'}',
      '"Date","Stored minutes","Coverage"',
      for (var i = 0; i < report.days; i++)
        '"${_date(report.start.add(Duration(days: i)))}",${report.dailyMinutes[i]},"${report.dailyComplete[i] ? 'Complete' : 'Incomplete'}"',
      '"Category","Minutes"',
      if (report.categoryMinutes.isEmpty)
        '"No activity",0'
      else
        for (final e in report.categoryMinutes.entries)
          '${_cell(e.key)},${e.value}',
    ];
    return Uint8List.fromList(utf8.encode('${lines.join('\r\n')}\r\n'));
  }

  static Future<Uint8List> pdf(
    LocalReport report, {
    String scope = 'All demo profiles',
  }) async {
    final doc = pw.Document(compress: false);
    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        build: (_) => [
          pw.Header(level: 0, child: pw.Text('HISN - DEMO DATA')),
          pw.Text(
            'Fictional activity. No child device is linked or monitored.',
          ),
          pw.Text('Scope: $scope'),
          pw.SizedBox(height: 12),
          pw.Text('Period: ${_date(report.start)} to ${_date(report.end)}'),
          pw.Text(
            'Stored total (may be incomplete): ${report.totalMinutes} minutes',
          ),
          pw.Text(
            'Previous stored total (may be incomplete): ${report.previousMinutes} minutes',
          ),
          pw.Text(
            'Change: ${report.changePercent == null ? 'No baseline' : '${report.changePercent!.toStringAsFixed(1)}%'}',
          ),
          pw.SizedBox(height: 12),
          pw.Text(
            'Daily totals',
            style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
          ),
          for (var i = 0; i < report.days; i++)
            pw.Text(
              '${_date(report.start.add(Duration(days: i)))}: ${report.dailyMinutes[i]} minutes (${report.dailyComplete[i] ? 'complete' : 'incomplete'})',
            ),
          pw.SizedBox(height: 12),
          pw.Text(
            'Application categories',
            style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
          ),
          if (report.categoryMinutes.isEmpty)
            pw.Text('No activity')
          else
            for (final e in report.categoryMinutes.entries)
              pw.Text('${e.key}: ${e.value} minutes'),
          pw.SizedBox(height: 12),
          pw.Text(
            "These totals do not establish harm or assess a child's health.",
          ),
        ],
      ),
    );
    return doc.save();
  }
}
