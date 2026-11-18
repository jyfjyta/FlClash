import 'package:fl_clash/features/ip_quality/ip_quality_sheet.dart';
import 'package:fl_clash/features/ip_quality/organization_name.dart';
import 'package:fl_clash/providers/app.dart';
import 'package:fl_clash/providers/proxycheck_report.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/test_app.dart';

void main() {
  const ip = '203.0.113.9';
  final quality = ProxyReport({
    'network': {
      'type': 'Hosting',
      'provider': 'Amazon.com, Inc.',
      'organisation': 'Amazon Data Services Japan',
    },
    'location': {
      'country_name': 'Japan',
      'city_name': 'Tokyo',
      'timezone': 'Asia/Tokyo',
      'latitude': 35.0,
      'longitude': 139.0,
      'currency': {'code': 'JPY'},
    },
    'detections': {'risk': 75, 'hosting': true},
  });

  testWidgets('organization names follow changes to the application locale', (
    tester,
  ) async {
    const raw = 'Amazon Data Services Japan';
    for (final entry in [
      (const Locale('zh', 'CN'), '亚马逊数据服务（日本）'),
      (const Locale('ja'), 'アマゾンデータサービス（日本）'),
      (const Locale('en'), raw),
    ]) {
      await tester.pumpWidget(
        TestApp(
          locale: entry.$1,
          child: Builder(
            builder: (context) => Text(organizationDisplayName(context, raw)!),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text(entry.$2), findsOneWidget);
    }
  });

  testWidgets(
    'opens outbound IP details with the provider score and location',
    (tester) async {
      const view = Size(1200, 1000);
      tester.view.physicalSize = view;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        TestApp(
          locale: const Locale('zh', 'CN'),
          overrides: [
            viewSizeProvider.overrideWithBuild((_, _) => view),
            proxyReportProvider(ip).overrideWith((_) async => quality),
          ],
          child: Builder(
            builder: (context) => GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => showIpQualitySheet(context, ip: ip),
              child: const Text('Open'),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      expect(find.text('风险评分'), findsOneWidget);
      expect(find.text('75%'), findsOneWidget);
      final risk = tester.widget<Text>(find.text('75%'));
      expect(risk.style?.color, isNotNull);
      expect(find.text('日本 · 东京'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('亚马逊数据服务（日本）'),
        200,
        scrollable: find.byType(Scrollable).last,
      );
      expect(find.text('亚马逊公司'), findsOneWidget);
    },
  );
}
