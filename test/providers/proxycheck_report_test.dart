import 'package:fl_clash/core/core.dart';
import 'package:fl_clash/enum/enum.dart';
import 'package:fl_clash/features/ip_quality/ipnet_report.dart';
import 'package:fl_clash/providers/config.dart';
import 'package:fl_clash/providers/core.dart';
import 'package:fl_clash/providers/ipnet_report.dart';
import 'package:fl_clash/providers/proxycheck_report.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:riverpod/riverpod.dart';

import '../helpers/core_mocks.dart';

void main() {
  test(
    'checks each node through its own outbound and displays its report',
    () async {
      final mocks = coreMocks();
      when(
        () => mocks.api.outboundIp(
          any(),
          any(),
          timeout: any(named: 'timeout'),
          guard: any(named: 'guard'),
        ),
      ).thenAnswer((invocation) async {
        final proxy = invocation.positionalArguments.first as String;
        return OutboundIp(
          url: 'https://www.cloudflare.com/cdn-cgi/trace',
          body: 'ip=${proxy == 'A' ? '1.1.1.1' : '2.2.2.2'}\nloc=US\n',
          delay: 1,
          chains: const [],
          stamp: const RouteStampDto(epoch: 0, version: 0),
        );
      });
      final container = ProviderContainer(
        overrides: [
          coreHandlerProvider.overrideWithValue(mocks.controller),
          proxyReportProvider('1.1.1.1').overrideWith(
            (ref) async => ProxyReport({
              'detections': {'risk': 12},
            }),
          ),
          proxyReportProvider('2.2.2.2').overrideWith(
            (ref) async => ProxyReport({
              'detections': {'risk': 34},
            }),
          ),
        ],
      );
      addTearDown(container.dispose);
      final node = container.read(nodeReportsProvider.notifier);
      await Future.wait([node.check('A'), node.check('B')]);
      expect(container.read(nodeReportsProvider)['A']?.report?.risk, 12);
      expect(container.read(nodeReportsProvider)['B']?.report?.risk, 34);
      expect(container.read(nodeReportsProvider)['A']?.ip, '1.1.1.1');
    },
  );

  test('backfills IPNet reports for known node IPs on source switch', () async {
    final mocks = coreMocks();
    var outboundLookups = 0;
    when(
      () => mocks.api.outboundIp(
        any(),
        any(),
        timeout: any(named: 'timeout'),
        guard: any(named: 'guard'),
      ),
    ).thenAnswer((_) async {
      outboundLookups++;
      return const OutboundIp(
        url: 'https://www.cloudflare.com/cdn-cgi/trace',
        body: 'ip=1.1.1.1\nloc=JP\n',
        delay: 1,
        chains: [],
        stamp: RouteStampDto(epoch: 0, version: 0),
      );
    });
    const sampleIpnet = IpnetReport(
      ip: '1.1.1.1',
      score: 88,
      type: 'residential',
      isNative: true,
      factors: [],
      proxy: false,
      vpn: false,
      tor: false,
      datacenter: false,
      mobile: false,
    );
    final container = ProviderContainer(
      overrides: [
        coreHandlerProvider.overrideWithValue(mocks.controller),
        proxyReportProvider('1.1.1.1').overrideWith(
          (ref) async => ProxyReport({
            'detections': {'risk': 15},
          }),
        ),
        ipnetReportProvider((
          ip: '1.1.1.1',
          locale: 'en',
        )).overrideWith((ref) async => sampleIpnet),
        ipnetReportProvider((
          ip: '1.1.1.1',
          locale: 'zh',
        )).overrideWith((ref) async => sampleIpnet),
      ],
    );
    addTearDown(container.dispose);
    container.listen(nodeReportsProvider, (_, _) {});
    container.listen(appSettingProvider, (_, _) {});
    container
        .read(appSettingProvider.notifier)
        .update((s) => s.copyWith(locale: 'en'));

    final node = container.read(nodeReportsProvider.notifier);
    await node.check('JP-1');
    expect(outboundLookups, 1);
    expect(container.read(nodeReportsProvider)['JP-1']?.report?.risk, 15);
    expect(container.read(nodeReportsProvider)['JP-1']?.ipnet, isNull);

    await node.backfillForSource(OutboundReportSource.ipnet);
    expect(outboundLookups, 1);
    expect(container.read(nodeReportsProvider)['JP-1']?.ipnet?.score, 88);
    expect(container.read(nodeReportsProvider)['JP-1']?.report?.risk, 15);
  });
}
