import 'package:fl_clash/features/ip_quality/ipnet_report.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('reads lookup, registry, score, and platform verdicts', () {
    final report = parseIpnetReport({
      'ip': '1.1.1.1',
      'location': {
        'country': 'Australia',
        'country_code': 'AU',
        'region': 'Queensland',
        'city': 'South Brisbane',
        'lat': -27.4766,
        'lon': 153.0166,
        'timezone': 'Australia/Brisbane',
      },
      'network': {
        'asn': 'AS13335',
        'as_name': 'CLOUDFLARENET',
        'isp': 'Cloudflare, Inc',
        'org': 'APNIC and Cloudflare DNS Resolver project',
        'ptr': 'one.one.one.one',
      },
      'registry': {
        'country': 'AU',
        'native': true,
        'leased': false,
        'cn_owned': false,
        'holder': 'APNIC Research and Development',
        'net_name': 'APNIC-LABS',
        'operator': {'name': 'Cloudflare, Inc.'},
      },
      'type': 'datacenter',
      'flags': {
        'proxy': false,
        'vpn': false,
        'tor': false,
        'datacenter': true,
        'mobile': false,
      },
      'blacklist': {'listed': 0, 'checked': 6},
      'score': 63,
      'data_complete': false,
      'missing': ['proxy'],
      'checked_at': '2026-12-21T02:39:38.194Z',
      'factors': [
        {
          'code': 'hosting',
          'points': -35,
          'label': 'Datacenter / cloud server',
          'detail': 'Hosting range',
        },
      ],
      'scenarios': {
        'claude': {
          'verdict': 'risky',
          'reasons': ['DATACENTER_IP'],
          'tiers': {
            'fatal': [],
            'impact': ['datacenter'],
            'hint': ['leased'],
          },
          'network': {
            'state': 'risk',
            'notes': ['leased'],
          },
          'data_complete': false,
          'missing': ['proxy'],
          'disposition': {'level': 1, 'label': 'A few', 'blocked': false},
        },
        'gpt': {
          'verdict': 'risky',
          'reasons': ['DATACENTER_IP'],
          'network': {'state': 'risk'},
        },
      },
    });

    expect(report.countryCode, 'AU');
    expect(report.lat, -27.4766);
    expect(report.lon, 153.0166);
    expect(report.asn, 'AS13335');
    expect(report.asName, 'CLOUDFLARENET');
    expect(report.ptr, 'one.one.one.one');
    expect(report.registryCountry, 'AU');
    expect(report.netName, 'APNIC-LABS');
    expect(report.isNative, isTrue);
    expect(report.isLeased, isFalse);
    expect(report.cnOwned, isFalse);
    expect(report.holder, 'APNIC Research and Development');
    expect(report.operatorName, 'Cloudflare, Inc.');
    expect(report.score, 63);
    expect(report.dataComplete, isFalse);
    expect(report.missing, ['proxy']);
    expect(report.checkedAt, '2026-12-21T02:39:38.194Z');
    expect(ipnetScoreBand(report.score), 'fair');
    expect(report.datacenter, isTrue);
    expect(report.claude?.verdict, 'risky');
    expect(report.claude?.dispositionLabel, 'A few');
    expect(report.claude?.dispositionLevel, 1);
    expect(report.claude?.dispositionBlocked, isFalse);
    expect(report.claude?.impactTiers, ['datacenter']);
    expect(report.claude?.hintTiers, ['leased']);
    expect(report.claude?.networkNotes, ['leased']);
    expect(report.claude?.dataComplete, isFalse);
    expect(report.gpt?.reasons, ['DATACENTER_IP']);
    expect(report.factors.single.detail, 'Hosting range');
  });

  test('maps supported locales including Vietnamese', () {
    expect(ipnetLocaleOf('zh'), 'zh');
    expect(ipnetLocaleOf('ja'), 'ja');
    expect(ipnetLocaleOf('ko'), 'ko');
    expect(ipnetLocaleOf('vi'), 'vi');
    expect(ipnetLocaleOf('ru'), 'ru');
    expect(ipnetLocaleOf('fr'), 'en');
  });

  test('builds valid web lookup URIs per locale', () {
    expect(
      ipnetWebUri('35.76.56.150', 'zh').toString(),
      'https://ipnet.coffee/ip?ip=35.76.56.150',
    );
    expect(
      ipnetWebUri('35.76.56.150', 'ja').toString(),
      'https://ipnet.coffee/ja/ip?ip=35.76.56.150',
    );
    expect(
      ipnetWebUri('35.76.56.150', 'ko').toString(),
      'https://ipnet.coffee/ko/ip?ip=35.76.56.150',
    );
    expect(
      ipnetWebUri('35.76.56.150', 'ru').toString(),
      'https://ipnet.coffee/ru/ip?ip=35.76.56.150',
    );
    expect(
      ipnetWebUri('35.76.56.150', 'fr').toString(),
      'https://ipnet.coffee/en/ip?ip=35.76.56.150',
    );
  });

  test('parses platform scenario scores from /api/v1/check', () {
    final scenarios = parseIpnetCheckScenarios({
      'ip': '35.76.56.150',
      'results': [
        {
          'scenario': 'claude',
          'verdict': 'risky',
          'score': 79,
          'region': 'supported',
          'reasons': ['DATACENTER_IP'],
          'tiers': {
            'fatal': [],
            'impact': ['datacenter'],
            'hint': [],
          },
          'network': {'state': 'risk', 'notes': []},
          'disposition': {'level': 1, 'label': '少量', 'blocked': false},
        },
        {
          'scenario': 'antigravity',
          'verdict': 'risky',
          'score': 81,
          'region': 'supported',
          'reasons': ['DATACENTER_IP'],
        },
        {
          'scenario': 'tiktok',
          'verdict': 'risky',
          'score': 76,
          'region': 'unsupported',
          'reasons': ['DATACENTER_IP'],
        },
      ],
    });
    expect(scenarios['claude']?.score, 79);
    expect(scenarios['claude']?.region, 'supported');
    expect(scenarios['claude']?.dispositionLabel, '少量');
    expect(scenarios['antigravity']?.score, 81);
    expect(scenarios['tiktok']?.score, 76);
    expect(scenarios['tiktok']?.region, 'unsupported');
  });

  test('detects per-resolver country mismatches', () {
    const abroad = IpnetResolver(ip: '1.1.1.1', countryCode: 'US');
    const local = IpnetResolver(ip: '61.50.244.38', countryCode: 'CN');
    const unknown = IpnetResolver(ip: '8.8.4.4');

    expect(resolverLeaks(abroad, 'jp'), isTrue);
    expect(resolverLeaks(local, 'CN'), isFalse);
    expect(resolverLeaks(unknown, 'JP'), isNull);
    expect(resolverLeaks(abroad, null), isNull);
    expect(dnsResolversLeak(const [abroad], 'JP'), isTrue);
    expect(dnsResolversLeak(const [local], 'CN'), isFalse);
    expect(dnsResolversLeak(const [unknown], 'JP'), isFalse);
    expect(dnsResolversLeak(const [abroad], null), isFalse);
  });
}
