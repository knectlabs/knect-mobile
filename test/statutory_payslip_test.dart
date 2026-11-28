import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:knect_mobile/core/theme/app_theme.dart';
import 'package:knect_mobile/features/payroll/data/payslip_repository.dart';
import 'package:knect_mobile/features/payroll/presentation/payslip_detail_screen.dart';
import 'package:knect_mobile/features/payroll/presentation/payslip_format.dart';

Payslip slip() => Payslip.fromJson({
      'id': 'snapshot-1',
      'payrollPeriodId': 'period-1',
      'employee': {'name': 'Rina Putri', 'code': 'EMP-001'},
      'basicSalary': '10000000.00',
      'totalAllowance': '0.00',
      'overtimeAmount': '0.00',
      'grossSalary': '10000000.00',
      'totalDeduction': '138650.00',
      'taxAmount': '-261350.00',
      'netSalary': '9861350.00',
      'status': 'FINALIZED',
      'lines': [
        {
          'id': 'basic',
          'componentType': 'EARNING',
          'code': 'BASIC_SALARY',
          'name': 'Basic salary',
          'amount': '10000000.00'
        },
        {
          'id': 'kes',
          'componentType': 'DEDUCTION',
          'code': 'BPJS_KES_EMPLOYEE',
          'name': 'BPJS Kesehatan',
          'amount': '100000.00'
        },
        {
          'id': 'jht',
          'componentType': 'DEDUCTION',
          'code': 'JHT_EMPLOYEE',
          'name': 'Jaminan Hari Tua',
          'amount': '200000.00'
        },
        {
          'id': 'jp',
          'componentType': 'DEDUCTION',
          'code': 'JP_EMPLOYEE',
          'name': 'Jaminan Pensiun',
          'amount': '100000.00'
        },
        {
          'id': 'tax',
          'componentType': 'DEDUCTION',
          'code': 'PPH21',
          'name': 'PPh21 reconciliation',
          'amount': '-261350.00'
        },
        {
          'id': 'benefit',
          'componentType': 'BENEFIT',
          'code': 'BPJS_KES_EMPLOYER',
          'name': 'BPJS Kesehatan',
          'amount': '400000.00'
        },
      ],
    });

void main() {
  setUpAll(() async {
    if (Platform.environment['KNECT_CAPTURE_UI'] != '1') return;
    final loader = FontLoader('Roboto')
      ..addFont(Future.value(ByteData.sublistView(
          await File('assets/fonts/Roboto-Regular.ttf').readAsBytes())));
    await loader.load();
  });
  test('groups employer benefits separately and preserves a signed tax refund',
      () {
    final payslip = slip();
    expect(payslip.benefits.single.code, 'BPJS_KES_EMPLOYER');
    expect(payslip.earnings.length, 1);
    expect(payslip.deductions.length, 4);
    expect(payslip.deductions.last.amount, '-261350.00');
    expect(payslip.netSalary, '9861350.00');
    expect(formatIdr(payslip.taxAmount), 'Rp -261.350');
  });
  for (final width in [320.0, 390.0]) {
    for (final scale in [1.0, 1.3]) {
      for (final brightness in Brightness.values) {
        testWidgets('statutory payslip at $width / $scale / $brightness',
            (tester) async {
          tester.view.physicalSize = Size(width, 800);
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);
          await tester.pumpWidget(RepaintBoundary(
              key: const Key('payslip.capture'),
              child: MaterialApp(
                  debugShowCheckedModeBanner: false,
                  theme: brightness == Brightness.light
                      ? AppTheme.light
                      : AppTheme.dark,
                  builder: (context, child) => MediaQuery(
                      data: MediaQuery.of(context)
                          .copyWith(textScaler: TextScaler.linear(scale)),
                      child: child!),
                  home: Scaffold(
                      body: PayslipContent(
                          payslip: slip(), periodName: 'December 2026')))));
          await tester.pumpAndSettle();
          expect(find.text('Take home pay'), findsOneWidget);
          expect(find.text('Rp 9.861.350'), findsOneWidget);
          Future<void> capture(String name) async {
            if (Platform.environment['KNECT_CAPTURE_UI'] != '1' ||
                width != 390 ||
                scale != 1 ||
                brightness != Brightness.light) {
              return;
            }
            final boundary = tester.renderObject<RenderRepaintBoundary>(
                find.byKey(const Key('payslip.capture')));
            await tester.runAsync(() async {
              final image = await boundary.toImage();
              final bytes =
                  await image.toByteData(format: ui.ImageByteFormat.png);
              final dir = Directory('.agents/tasks/talenta-alignment-batch');
              await dir.create(recursive: true);
              await File('${dir.path}/$name.png')
                  .writeAsBytes(bytes!.buffer.asUint8List());
              image.dispose();
            });
          }

          await capture('payslip-top');
          await tester.scrollUntilVisible(find.text('Benefit'), 300);
          expect(find.text('Rp -261.350'), findsOneWidget);
          expect(find.text('Rp 400.000'), findsOneWidget);
          expect(tester.takeException(), isNull);
          await capture('payslip-benefit');
        });
      }
    }
  }
}
