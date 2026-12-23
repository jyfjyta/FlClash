import 'package:fl_clash/enum/enum.dart';
import 'package:fl_clash/features/ip_quality/ipnet_report.dart';
import 'package:fl_clash/models/models.dart';
import 'package:fl_clash/providers/config.dart';
import 'package:fl_clash/providers/ipnet_report.dart';
import 'package:fl_clash/providers/proxycheck_report.dart';
import 'package:fl_clash/ui/ui.dart';
import 'package:fl_clash/views/dashboard/widgets/card.dart';
import 'package:fl_clash/views/dashboard/widgets/current_outbound.dart';
import 'package:fl_clash/views/dashboard/widgets/current_outbound_exit.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/test_app.dart';

void main() {
  const ip = '203.0.113.9';
  const quality = IpQuality(
    ip: ip,
    type: IpType.hosting,
    reports: [],
    organization: 'Example Corp',
  );

  testWidgets('shows active source score chip beside type and quality chips', (
    tester,
  ) async {
    final container = ProviderContainer(
      overrides: [
        proxyReportProvider(ip).overrideWith(
          (_) async => ProxyReport({
            'detections': {'risk': 25},
          }),
        ),
        ipnetReportProvider((ip: ip, locale: 'zh')).overrideWith(
          (_) async => const IpnetReport(
            ip: ip,
            score: 82,
            type: 'residential',
            factors: [],
            proxy: false,
            vpn: false,
            tor: false,
            datacenter: false,
            mobile: false,
          ),
        ),
      ],
    );
    addTearDown(container.dispose);
    container.listen(appSettingProvider, (_, _) {});

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: TestApp(
          locale: const Locale('zh', 'CN'),
          child: Center(
            child: OutboundExitRow(
              info: const IpInfo(ip: ip, countryCode: 'JP'),
              flag: const CountryFlag('JP'),
              failed: false,
              loading: false,
              checking: false,
              onRefresh: () {},
              quality: quality,
              active: true,
              badgeSize: 44,
              ipStyle: AppTextStyle.title2,
              large: true,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('风险 25%'), findsOneWidget);

    container
        .read(appSettingProvider.notifier)
        .update(
          (s) => s.copyWith(outboundReportSource: OutboundReportSource.ipnet),
        );
    await tester.pumpAndSettle();
    expect(find.text('评分 82'), findsOneWidget);
  });

  testWidgets('ExitStatusPreview does not query report providers', (
    tester,
  ) async {
    var queried = false;
    final container = ProviderContainer(
      overrides: [
        proxyReportProvider('203.0.113.1').overrideWith((_) async {
          queried = true;
          return ProxyReport({
            'detections': {'risk': 10},
          });
        }),
      ],
    );
    addTearDown(container.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const TestApp(
          locale: Locale('zh', 'CN'),
          child: Center(
            child: ExitStatusPreview(
              header: Text('Status'),
              running: true,
              suspended: false,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(queried, isFalse);
  });

  testWidgets('maps IPNet score 57 to amber warn and 30 to error', (
    tester,
  ) async {
    Future<DashboardChipTone> toneFor(int score) async {
      final container = ProviderContainer(
        overrides: [
          ipnetReportProvider((ip: ip, locale: 'zh')).overrideWith(
            (_) async => IpnetReport(
              ip: ip,
              score: score,
              type: 'datacenter',
              factors: const [],
              proxy: false,
              vpn: false,
              tor: false,
              datacenter: true,
              mobile: false,
            ),
          ),
        ],
      );
      addTearDown(container.dispose);
      container.listen(appSettingProvider, (_, _) {});
      container
          .read(appSettingProvider.notifier)
          .update(
            (s) => s.copyWith(outboundReportSource: OutboundReportSource.ipnet),
          );
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: TestApp(
            key: ValueKey(score),
            locale: const Locale('zh', 'CN'),
            child: Center(
              child: OutboundExitRow(
                info: const IpInfo(ip: ip, countryCode: 'JP'),
                flag: const CountryFlag('JP'),
                failed: false,
                loading: false,
                checking: false,
                onRefresh: () {},
                quality: quality,
                active: true,
                badgeSize: 44,
                ipStyle: AppTextStyle.title2,
                large: true,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      return tester
          .widget<DashboardChip>(
            find.ancestor(
              of: find.text('评分 $score'),
              matching: find.byType(DashboardChip),
            ),
          )
          .tone;
    }

    expect(await toneFor(57), DashboardChipTone.warn);
    expect(await toneFor(30), DashboardChipTone.error);
  });
}
