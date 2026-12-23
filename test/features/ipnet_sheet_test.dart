import 'package:fl_clash/enum/enum.dart';
import 'package:fl_clash/features/ip_quality/ip_quality_sheet.dart';
import 'package:fl_clash/features/ip_quality/ipnet_report.dart';
import 'package:fl_clash/features/ip_quality/outbound_source_switch.dart';
import 'package:fl_clash/providers/app.dart';
import 'package:fl_clash/providers/config.dart';
import 'package:fl_clash/providers/core.dart';
import 'package:fl_clash/providers/ipnet_report.dart';
import 'package:fl_clash/providers/proxycheck_report.dart';
import 'package:fl_clash/ui/ui.dart' show AppBar;
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../helpers/core_mocks.dart';
import '../helpers/probe_dtos.dart';
import '../helpers/test_app.dart';

void main() {
  const ip = '203.0.113.9';
  final proxyReport = ProxyReport({
    'network': {'type': 'Hosting', 'provider': 'Example ISP'},
    'location': {'country_name': 'Japan', 'city_name': 'Tokyo'},
    'detections': {'risk': 20, 'hosting': true},
  });
  const ipnetSample = IpnetReport(
    ip: ip,
    score: 82,
    type: 'residential',
    country: 'Japan',
    countryCode: 'JP',
    region: 'Tokyo',
    city: 'Tokyo',
    asn: 'AS17676',
    isp: 'SoftBank Corp.',
    org: 'SoftBank Corp.',
    ptr: 'jp.example.net',
    holder: 'SoftBank',
    operatorName: 'SoftBank Corp.',
    isNative: true,
    isLeased: false,
    proxy: false,
    vpn: false,
    tor: false,
    datacenter: false,
    mobile: false,
    blacklistListed: 0,
    blacklistChecked: 6,
    dataComplete: true,
    factors: [
      IpnetFactor(
        code: 'ptr_other',
        points: -2,
        label: '反向 DNS 无明显特征',
        detail: 'PTR：jp.example.net',
      ),
    ],
    claude: IpnetScenario(
      verdict: 'ok',
      reasons: ['DATACENTER_IP'],
      networkState: 'pass',
      dispositionLabel: '少量',
      impactTiers: ['datacenter'],
    ),
    gpt: IpnetScenario(verdict: 'ok', reasons: [], networkState: 'pass'),
  );

  setUpAll(() {
    registerFallbackValue(OutboundReportSource.proxyCheck);
  });

  Future<ProviderContainer> pumpSheet(
    WidgetTester tester, {
    OutboundReportSource source = OutboundReportSource.proxyCheck,
    Future<IpnetReport> Function()? ipnetLoader,
    Future<IpnetDnsLeak> Function()? dnsLoader,
  }) async {
    const view = Size(430, 932);
    tester.view.physicalSize = view;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final mocks = coreMocks();
    stubCheckServices(
      mocks.api,
      (sweep) async => [
        for (final name in sweep.names)
          serviceItem(
            name,
            status: 'available',
            delay: 120,
            region: 'JP',
            ip: ip,
            chains: const ['JP-1'],
            checkedAt: 1,
          ),
      ],
    );

    final container = ProviderContainer(
      overrides: [
        viewSizeProvider.overrideWithBuild((_, _) => view),
        coreHandlerProvider.overrideWithValue(mocks.controller),
        proxyReportProvider(ip).overrideWith((_) async => proxyReport),
        ipnetReportProvider((ip: ip, locale: 'zh')).overrideWith(
          (_) async => ipnetLoader != null ? await ipnetLoader() : ipnetSample,
        ),
        ipnetCheckProvider((ip: ip, locale: 'zh')).overrideWith(
          (_) async => const {
            'claude': IpnetScenario(
              verdict: 'ok',
              reasons: ['DATACENTER_IP'],
              score: 79,
              region: 'supported',
              networkState: 'pass',
              dispositionLabel: '少量',
              impactTiers: ['datacenter'],
            ),
            'gpt': IpnetScenario(
              verdict: 'ok',
              reasons: [],
              score: 79,
              region: 'supported',
              networkState: 'pass',
            ),
            'antigravity': IpnetScenario(
              verdict: 'risky',
              reasons: ['DATACENTER_IP'],
              score: 81,
              region: 'supported',
              dispositionLabel: '少量',
            ),
            'tiktok': IpnetScenario(
              verdict: 'risky',
              reasons: ['DATACENTER_IP'],
              score: 76,
              region: 'unsupported',
              dispositionLabel: '限流',
            ),
          },
        ),
        ipnetDnsLeakFetcherProvider.overrideWithValue(
          (_) async => dnsLoader != null
              ? await dnsLoader()
              : const IpnetDnsLeak(
                  resolvers: [
                    IpnetResolver(
                      ip: '198.51.100.1',
                      country: 'United States',
                      countryCode: 'US',
                      isp: 'Cloudflare',
                    ),
                  ],
                  incomplete: false,
                ),
        ),
      ],
    );
    addTearDown(container.dispose);
    container.listen(appSettingProvider, (_, _) {});
    container
        .read(appSettingProvider.notifier)
        .update((s) => s.copyWith(outboundReportSource: source));

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: TestApp(
          locale: const Locale('zh', 'CN'),
          child: Builder(
            builder: (context) => GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => showIpQualitySheet(context, ip: ip),
              child: const Text('Open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    return container;
  }

  testWidgets('switches between ProxyCheck and IPNet from the AppBar', (
    tester,
  ) async {
    final container = await pumpSheet(tester);
    expect(find.byType(OutboundSourceSwitch), findsOneWidget);
    expect(
      find.ancestor(
        of: find.byType(OutboundSourceSwitch),
        matching: find.byType(AppBar),
      ),
      findsOneWidget,
    );
    expect(find.text('proxycheck.io'), findsOneWidget);

    await tester.tap(find.text('IPNet'));
    await tester.pumpAndSettle();
    expect(
      container.read(appSettingProvider).outboundReportSource,
      OutboundReportSource.ipnet,
    );
    expect(find.text('ipnet.coffee'), findsOneWidget);
    expect(find.text('82'), findsOneWidget);
    expect(find.text('日本 · 东京'), findsNWidgets(2));
    expect(find.text('原生 IP'), findsOneWidget);
    expect(find.text('0/6'), findsNWidgets(2));
  });

  testWidgets('hero quick pills jump and all six IPNet tabs render', (
    tester,
  ) async {
    await pumpSheet(tester, source: OutboundReportSource.ipnet);

    await tester.tap(find.text('Claude'));
    await tester.pumpAndSettle();
    expect(find.text('没有明显问题'), findsOneWidget);
    expect(find.text('79'), findsOneWidget);
    expect(find.text('地区支持'), findsOneWidget);
    expect(find.text('影响'), findsOneWidget);

    await tester.tap(find.text('GPT'));
    await tester.pumpAndSettle();
    expect(find.text('未发现风险信号'), findsOneWidget);

    await tester.tap(find.text('IP评分'));
    await tester.pumpAndSettle();
    expect(find.text('IP 纯净度 · 纯净'), findsOneWidget);
    expect(find.text('82 / 100'), findsOneWidget);
    expect(find.text('平台场景评分'), findsOneWidget);
    expect(find.text('81'), findsOneWidget);
    expect(find.text('76'), findsOneWidget);
    expect(find.text('反向 DNS 无明显特征'), findsOneWidget);
    expect(find.text('PTR：jp.example.net'), findsOneWidget);
    expect(find.text('-2'), findsOneWidget);

    await tester.tap(find.text('网络连通'));
    await tester.pumpAndSettle();
    expect(find.text('ChatGPT'), findsOneWidget);
    expect(find.text('Gemini'), findsOneWidget);

    await tester.tap(find.text('DNS泄露'));
    await tester.pumpAndSettle();
    expect(find.text('有解析器不在出口所在国家'), findsOneWidget);
    expect(find.text('跨区'), findsOneWidget);
  });

  testWidgets('shows rate limit error when IPNet returns 429', (tester) async {
    await pumpSheet(
      tester,
      source: OutboundReportSource.ipnet,
      ipnetLoader: () async => throw const IpnetFailure(429),
    );
    expect(find.textContaining('429'), findsOneWidget);
  });
}
