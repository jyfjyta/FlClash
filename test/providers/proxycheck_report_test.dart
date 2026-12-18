import 'package:fl_clash/core/core.dart';
import 'package:fl_clash/providers/core.dart';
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
}
