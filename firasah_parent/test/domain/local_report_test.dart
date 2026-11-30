import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:firasah_parent/domain/usage_repository.dart';
import 'package:firasah_parent/domain/local_report.dart';
import 'package:firasah_parent/data/report_export.dart';

void main() {
  test(
    'report calculates a selected inclusive period and safe CSV values',
    () async {
      final records = [
        UsageRecord(
          ownerId: 'p:1',
          day: DateTime(2026, 11, 28),
          appId: 'Games',
          minutes: 30,
          source: UsageSource.demo,
        ),
        UsageRecord(
          ownerId: 'p:2',
          day: DateTime(2026, 11, 27),
          appId: '=unsafe',
          minutes: 45,
          source: UsageSource.demo,
        ),
        UsageRecord(
          ownerId: 'p:2',
          day: DateTime(2026, 11, 20),
          appId: 'Video',
          minutes: 99,
          source: UsageSource.demo,
        ),
      ];
      final report = LocalReport.fromRecords(
        records,
        end: DateTime(2026, 11, 28),
        days: 7,
      );
      expect(report.totalMinutes, 75);
      expect(report.changePercent, isNull);
      expect(report.dailyComplete.any((complete) => !complete), isTrue);
      expect(report.categoryMinutes['Games'], 30);
      expect(report.dailyMinutes.last, 30);
      expect(report.dailyMinutes[5], 45);
      final csv = utf8.decode(ReportExport.csv(report));
      expect(csv, contains('DEMO DATA'));
      expect(csv, contains("'=unsafe"));
      expect(csv, contains('Games'));
      expect(csv, isNot(contains('Video')));
      expect(utf8.decode(ReportExport.csv(report, scope: 'Demo profile #7')), contains('Demo profile #7'));
      final pdf = await ReportExport.pdf(report);
      expect(ascii.decode(pdf.take(5).toList()), '%PDF-');
      expect(pdf.length, greaterThan(500));
    },
  );
  test('empty reports do not invent activity', () {
    final report = LocalReport.fromRecords(
      [],
      end: DateTime(2026, 11, 28),
      days: 1,
    );
    expect(report.totalMinutes, 0);
    expect(report.categoryMinutes, isEmpty);
    expect(utf8.decode(ReportExport.csv(report)), contains('No activity'));
  });
}
