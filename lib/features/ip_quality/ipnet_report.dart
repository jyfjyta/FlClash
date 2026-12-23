import 'dart:async';
import 'dart:io';

import 'package:dio/dio.dart';

class IpnetFailure implements Exception {
  const IpnetFailure(this.status);

  final int? status;
}

class IpnetFactor {
  const IpnetFactor({
    required this.code,
    required this.points,
    required this.label,
    this.detail,
  });

  final String code;
  final int points;
  final String label;
  final String? detail;
}

class IpnetScenario {
  const IpnetScenario({
    required this.verdict,
    required this.reasons,
    this.score,
    this.region,
    this.networkState,
    this.networkNotes = const [],
    this.dispositionLabel,
    this.dispositionLevel,
    this.dispositionBlocked = false,
    this.fatalTiers = const [],
    this.impactTiers = const [],
    this.hintTiers = const [],
    this.dataComplete = true,
    this.missing = const [],
  });

  final String verdict;
  final List<String> reasons;
  final int? score;
  final String? region;
  final String? networkState;
  final List<String> networkNotes;
  final String? dispositionLabel;
  final int? dispositionLevel;
  final bool dispositionBlocked;
  final List<String> fatalTiers;
  final List<String> impactTiers;
  final List<String> hintTiers;
  final bool dataComplete;
  final List<String> missing;
}

class IpnetResolver {
  const IpnetResolver({
    required this.ip,
    this.country,
    this.countryCode,
    this.city,
    this.isp,
    this.asn,
  });

  final String ip;
  final String? country;
  final String? countryCode;
  final String? city;
  final String? isp;
  final String? asn;
}

class IpnetDnsLeak {
  const IpnetDnsLeak({required this.resolvers, required this.incomplete});

  final List<IpnetResolver> resolvers;
  final bool incomplete;
}

class IpnetReport {
  const IpnetReport({
    required this.ip,
    required this.score,
    required this.type,
    required this.factors,
    required this.proxy,
    required this.vpn,
    required this.tor,
    required this.datacenter,
    required this.mobile,
    this.country,
    this.countryCode,
    this.region,
    this.city,
    this.lat,
    this.lon,
    this.timezone,
    this.asn,
    this.asName,
    this.isp,
    this.org,
    this.ptr,
    this.registryCountry,
    this.netName,
    this.holder,
    this.operatorName,
    this.isNative,
    this.isLeased,
    this.cnOwned = false,
    this.cnOwnedBy,
    this.blacklistListed,
    this.blacklistChecked,
    this.dataComplete = true,
    this.missing = const [],
    this.checkedAt,
    this.claude,
    this.gpt,
  });

  final String ip;
  final int? score;
  final String? type;
  final String? country;
  final String? countryCode;
  final String? region;
  final String? city;
  final double? lat;
  final double? lon;
  final String? timezone;
  final String? asn;
  final String? asName;
  final String? isp;
  final String? org;
  final String? ptr;
  final String? registryCountry;
  final String? netName;
  final String? holder;
  final String? operatorName;
  final bool? isNative;
  final bool? isLeased;
  final bool cnOwned;
  final String? cnOwnedBy;
  final bool proxy;
  final bool vpn;
  final bool tor;
  final bool datacenter;
  final bool mobile;
  final int? blacklistListed;
  final int? blacklistChecked;
  final bool dataComplete;
  final List<String> missing;
  final String? checkedAt;
  final List<IpnetFactor> factors;
  final IpnetScenario? claude;
  final IpnetScenario? gpt;
}

String ipnetLocaleOf(String languageCode) {
  return switch (languageCode) {
    'zh' || 'en' || 'ja' || 'ko' || 'vi' || 'ru' => languageCode,
    _ => 'en',
  };
}

Uri ipnetWebUri(String ip, String locale) {
  final path = switch (locale) {
    'zh' => '/ip',
    'ja' => '/ja/ip',
    'ko' => '/ko/ip',
    'ru' => '/ru/ip',
    _ => '/en/ip',
  };
  return Uri.https('ipnet.coffee', path, {'ip': ip});
}

String? ipnetScoreBand(int? score) {
  return switch (score) {
    null => null,
    >= 90 => 'veryClean',
    >= 75 => 'clean',
    >= 60 => 'fair',
    >= 40 => 'poor',
    _ => 'highRisk',
  };
}

bool? resolverLeaks(IpnetResolver resolver, String? exitCountryCode) {
  final code = resolver.countryCode;
  if (exitCountryCode == null ||
      exitCountryCode.isEmpty ||
      code == null ||
      code.isEmpty) {
    return null;
  }
  return code.toUpperCase() != exitCountryCode.toUpperCase();
}

bool dnsResolversLeak(List<IpnetResolver> resolvers, String? exitCountryCode) {
  return resolvers.any(
    (resolver) => resolverLeaks(resolver, exitCountryCode) == true,
  );
}

String? localTimeZoneId() {
  try {
    final target = Link('/etc/localtime').targetSync();
    const marker = 'zoneinfo/';
    final index = target.indexOf(marker);
    if (index < 0) return null;
    final id = target.substring(index + marker.length);
    return id.isEmpty ? null : id;
  } on FileSystemException {
    return null;
  }
}

IpnetReport parseIpnetReport(Map<String, dynamic> json) {
  final location = _map(json['location']);
  final network = _map(json['network']);
  final flags = _map(json['flags']);
  final blacklist = _map(json['blacklist']);
  final registry = _map(json['registry']);
  final operator = _map(registry['operator']);
  final scenarios = _map(json['scenarios']);
  return IpnetReport(
    ip: _text(json['ip']) ?? '',
    score: _int(json['score']),
    type: _text(json['type']),
    country: _text(location['country']),
    countryCode: _text(location['country_code']),
    region: _text(location['region']),
    city: _text(location['city']),
    lat: _double(location['lat']),
    lon: _double(location['lon']),
    timezone: _text(location['timezone']),
    asn: _text(network['asn']),
    asName: _text(network['as_name']),
    isp: _text(network['isp']),
    org: _text(network['org']),
    ptr: _text(network['ptr']),
    registryCountry: _text(registry['country']),
    netName: _text(registry['net_name']),
    holder: _text(registry['holder']),
    operatorName: _text(operator['name']),
    isNative: registry['native'] is bool ? registry['native'] as bool : null,
    isLeased: registry['leased'] is bool ? registry['leased'] as bool : null,
    cnOwned: registry['cn_owned'] == true,
    cnOwnedBy: _text(registry['cn_owned_by']),
    proxy: flags['proxy'] == true,
    vpn: flags['vpn'] == true,
    tor: flags['tor'] == true,
    datacenter: flags['datacenter'] == true,
    mobile: flags['mobile'] == true,
    blacklistListed: _int(blacklist['listed']),
    blacklistChecked: _int(blacklist['checked']),
    dataComplete: json['data_complete'] != false,
    missing: _strings(json['missing']),
    checkedAt: _text(json['checked_at']),
    factors: [
      for (final item
          in json['factors'] is List ? json['factors'] as List : const [])
        if (item is Map<String, dynamic>)
          IpnetFactor(
            code: _text(item['code']) ?? '',
            points: _int(item['points']) ?? 0,
            label: _text(item['label']) ?? '',
            detail: _text(item['detail']),
          ),
    ],
    claude: _scenario(scenarios['claude']),
    gpt: _scenario(scenarios['gpt']),
  );
}

Future<IpnetReport> fetchIpnetReport(
  Dio dio,
  String ip, {
  required String locale,
  String? timezone,
  String? acceptLang,
  CancelToken? cancelToken,
}) async {
  final response = await dio.get<Map<String, dynamic>>(
    'https://ipnet.coffee/api/v1/ip/$ip',
    queryParameters: {
      'scenarios': 'claude,gpt',
      'locale': locale,
      'timezone': ?timezone,
      'accept_lang': ?acceptLang,
    },
    cancelToken: cancelToken,
    options: Options(
      sendTimeout: const Duration(seconds: 12),
      receiveTimeout: const Duration(seconds: 12),
      responseType: ResponseType.json,
      validateStatus: (status) => status != null && status < 500,
    ),
  );
  final data = response.data;
  if (response.statusCode != 200 || data == null) {
    throw IpnetFailure(response.statusCode);
  }
  return parseIpnetReport(data);
}

Map<String, IpnetScenario> parseIpnetCheckScenarios(Map<String, dynamic> json) {
  final raw = json['results'];
  if (raw is! List) return const {};
  final parsed = <String, IpnetScenario>{};
  for (final item in raw) {
    if (item is! Map<String, dynamic>) continue;
    final key = _text(item['scenario']);
    final scenario = _scenario(item);
    if (key != null && scenario != null) {
      parsed[key] = scenario;
    }
  }
  return parsed;
}

Future<Map<String, IpnetScenario>> fetchIpnetCheck(
  Dio dio,
  String ip, {
  required String locale,
  CancelToken? cancelToken,
}) async {
  final response = await dio.get<Map<String, dynamic>>(
    'https://ipnet.coffee/api/v1/check',
    queryParameters: {'ip': ip, 'scenario': 'all', 'locale': locale},
    cancelToken: cancelToken,
    options: Options(
      sendTimeout: const Duration(seconds: 12),
      receiveTimeout: const Duration(seconds: 12),
      responseType: ResponseType.json,
      validateStatus: (status) => status != null && status < 500,
    ),
  );
  final data = response.data;
  if (response.statusCode != 200 || data == null) {
    throw IpnetFailure(response.statusCode);
  }
  return parseIpnetCheckScenarios(data);
}

const _dnsHeaders = {
  'Origin': 'https://ipnet.coffee',
  'Referer': 'https://ipnet.coffee/dns',
};

const _dnsPollDelays = [
  Duration(milliseconds: 800),
  Duration(milliseconds: 900),
  Duration(milliseconds: 1000),
];

void _throwIfCancelled(CancelToken? token, String path) {
  if (token?.isCancelled == true) {
    throw DioException.requestCancelled(
      requestOptions: RequestOptions(path: path),
      reason: token?.cancelError,
    );
  }
}

Future<IpnetDnsLeak> fetchIpnetDnsLeak(
  Dio dio, {
  CancelToken? cancelToken,
}) async {
  final started = await dio.post<Map<String, dynamic>>(
    'https://ipnet.coffee/api/dns-check',
    cancelToken: cancelToken,
    options: Options(
      headers: _dnsHeaders,
      sendTimeout: const Duration(seconds: 10),
      receiveTimeout: const Duration(seconds: 10),
      responseType: ResponseType.json,
      validateStatus: (status) => status != null && status < 500,
    ),
  );
  final body = started.data;
  final token = _text(body?['token']);
  final domain = _text(body?['domain']);
  if (started.statusCode != 200 ||
      body?['enabled'] != true ||
      token == null ||
      domain == null) {
    throw IpnetFailure(started.statusCode == 200 ? null : started.statusCode);
  }
  await Future.wait([
    for (var i = 0; i < 6; i++)
      InternetAddress.lookup(
        '$token-$i.$domain',
      ).timeout(const Duration(seconds: 4)).then((_) {}, onError: (_) {}),
  ]);
  _throwIfCancelled(cancelToken, 'https://ipnet.coffee/api/dns-check/$token');
  IpnetDnsLeak? leak;
  for (var attempt = 0; attempt < _dnsPollDelays.length; attempt++) {
    await Future<void>.delayed(_dnsPollDelays[attempt]);
    _throwIfCancelled(cancelToken, 'https://ipnet.coffee/api/dns-check/$token');
    final isLast = attempt == _dnsPollDelays.length - 1;
    leak = await _readDnsLeak(
      dio,
      token,
      last: isLast,
      cancelToken: cancelToken,
    );
    if (!leak.incomplete && leak.resolvers.isNotEmpty) {
      return leak;
    }
  }
  return leak ?? const IpnetDnsLeak(resolvers: [], incomplete: true);
}

Future<IpnetDnsLeak> _readDnsLeak(
  Dio dio,
  String token, {
  required bool last,
  CancelToken? cancelToken,
}) async {
  final response = await dio.get<Map<String, dynamic>>(
    'https://ipnet.coffee/api/dns-check/$token',
    queryParameters: last ? {'last': '1'} : null,
    cancelToken: cancelToken,
    options: Options(
      headers: _dnsHeaders,
      sendTimeout: const Duration(seconds: 10),
      receiveTimeout: const Duration(seconds: 10),
      responseType: ResponseType.json,
      validateStatus: (status) => status != null && status < 500,
    ),
  );
  final data = response.data;
  if (response.statusCode != 200 || data?['available'] != true) {
    throw IpnetFailure(response.statusCode);
  }
  final raw = data?['resolvers'];
  final resolvers = <IpnetResolver>[
    if (raw is List)
      for (final item in raw)
        if (item is Map<String, dynamic> && _text(item['ip']) != null)
          IpnetResolver(
            ip: _text(item['ip'])!,
            country: _text(item['country']),
            countryCode:
                _text(item['countryCode']) ?? _text(item['country_code']),
            city: _text(item['city']),
            isp: _text(item['isp']),
            asn: _text(item['asn']),
          ),
  ];
  final pending = _int(data?['pending']) ?? 0;
  return IpnetDnsLeak(resolvers: resolvers, incomplete: pending > 0);
}

Map<String, dynamic> _map(Object? value) {
  return value is Map<String, dynamic> ? value : const {};
}

String? _text(Object? value) {
  return value is String && value.isNotEmpty ? value : null;
}

int? _int(Object? value) {
  return switch (value) {
    final int number => number,
    final num number => number.toInt(),
    _ => null,
  };
}

double? _double(Object? value) {
  return value is num ? value.toDouble() : null;
}

List<String> _strings(Object? value) {
  if (value is! List) return const [];
  return [
    for (final item in value)
      if (item is String && item.isNotEmpty) item,
  ];
}

IpnetScenario? _scenario(Object? value) {
  if (value is! Map<String, dynamic>) return null;
  final network = _map(value['network']);
  final disposition = _map(value['disposition']);
  final tiers = _map(value['tiers']);
  return IpnetScenario(
    verdict: _text(value['verdict']) ?? 'unknown',
    reasons: _strings(value['reasons']),
    score: _int(value['score']),
    region: _text(value['region']),
    networkState: _text(network['state']),
    networkNotes: _strings(network['notes']),
    dispositionLabel: _text(disposition['label']),
    dispositionLevel: _int(disposition['level']),
    dispositionBlocked: disposition['blocked'] == true,
    fatalTiers: _strings(tiers['fatal']),
    impactTiers: _strings(tiers['impact']),
    hintTiers: _strings(tiers['hint']),
    dataComplete: value['data_complete'] != false,
    missing: _strings(value['missing']),
  );
}
