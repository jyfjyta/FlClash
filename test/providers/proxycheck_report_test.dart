import 'package:fl_clash/core/controller.dart';
import 'package:fl_clash/core/interface.dart';
import 'package:fl_clash/models/models.dart';
import 'package:fl_clash/providers/core.dart';
import 'package:fl_clash/providers/proxycheck_report.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:riverpod/riverpod.dart';

class MockCore extends Mock implements CoreHandlerInterface {}

void main() {
  setUpAll(() => registerFallbackValue(const OutboundIpParams(timeout: 0)));
  test(
    'checks each node through its own outbound and displays its report',
    () async {
      final core = MockCore();
      when(() => core.outboundIp(any())).thenAnswer((call) async {
        final args = call.positionalArguments.first as OutboundIpParams;
        return OutboundIpResult(
          url: 'https://www.cloudflare.com/cdn-cgi/trace',
          body: 'ip=${args.proxyName == 'A' ? '1.1.1.1' : '2.2.2.2'}\nloc=US\n',
        );
      });
      final container = ProviderContainer(
        overrides: [
          coreHandlerProvider.overrideWithValue(CoreController.scoped(core)),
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
