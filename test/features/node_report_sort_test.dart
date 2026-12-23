import 'package:fl_clash/enum/enum.dart';
import 'package:fl_clash/features/ip_quality/ipnet_report.dart';
import 'package:fl_clash/features/ip_quality/node_report_sort.dart';
import 'package:fl_clash/models/models.dart';
import 'package:fl_clash/providers/proxycheck_report.dart';
import 'package:flutter_test/flutter_test.dart';

Proxy _proxy(String name) => Proxy(name: name, type: 'Vless');

IpnetReport _ipnet(int score) => IpnetReport(
  ip: '1.1.1.1',
  score: score,
  type: 'residential',
  factors: const [],
  proxy: false,
  vpn: false,
  tor: false,
  datacenter: false,
  mobile: false,
);

ProxyReport _risk(int risk) => ProxyReport({
  'detections': {'risk': risk},
});

void main() {
  test('sorts ProxyCheck ascending by risk with delay tie-break', () {
    final proxies = [
      _proxy('timeout'),
      _proxy('untested'),
      _proxy('delay-only'),
      _proxy('risk-50'),
      _proxy('risk-20-slow'),
      _proxy('risk-20-fast'),
    ];
    final reports = <String, NodeReport>{
      'risk-50': (
        ip: '1.1.1.1',
        report: _risk(50),
        ipnet: null,
        loading: false,
      ),
      'risk-20-slow': (
        ip: '1.1.1.2',
        report: _risk(20),
        ipnet: null,
        loading: false,
      ),
      'risk-20-fast': (
        ip: '1.1.1.3',
        report: _risk(20),
        ipnet: null,
        loading: false,
      ),
    };
    final delays = <String, int?>{
      'timeout': -1,
      'delay-only': 90,
      'risk-50': 40,
      'risk-20-slow': 250,
      'risk-20-fast': 80,
    };

    final sorted = sortProxiesByTestResult(
      proxies: proxies,
      reports: reports,
      source: OutboundReportSource.proxyCheck,
      delays: delays,
    );
    expect(
      [for (final p in sorted) p.name],
      [
        'risk-20-fast',
        'risk-20-slow',
        'risk-50',
        'delay-only',
        'untested',
        'timeout',
      ],
    );
  });

  test('sorts IPNet descending by purity score with delay tie-break', () {
    final proxies = [
      _proxy('low'),
      _proxy('high-slow'),
      _proxy('high-fast'),
      _proxy('no-score'),
      _proxy('failed'),
    ];
    final reports = <String, NodeReport>{
      'low': (ip: '2.2.2.1', report: null, ipnet: _ipnet(45), loading: false),
      'high-slow': (
        ip: '2.2.2.2',
        report: null,
        ipnet: _ipnet(90),
        loading: false,
      ),
      'high-fast': (
        ip: '2.2.2.3',
        report: null,
        ipnet: _ipnet(90),
        loading: false,
      ),
    };
    final delays = <String, int?>{
      'low': 50,
      'high-slow': 200,
      'high-fast': 75,
      'no-score': 120,
      'failed': 0,
    };

    final sorted = sortProxiesByTestResult(
      proxies: proxies,
      reports: reports,
      source: OutboundReportSource.ipnet,
      delays: delays,
    );
    expect(
      [for (final p in sorted) p.name],
      ['high-fast', 'high-slow', 'low', 'no-score', 'failed'],
    );
  });
}
