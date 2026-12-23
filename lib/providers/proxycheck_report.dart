import 'dart:async';
import 'dart:convert';
import 'dart:ui' show PlatformDispatcher;

import 'package:dio/dio.dart';
import 'package:fl_clash/common/proxycheck_request.dart';
import 'package:fl_clash/common/request.dart';
import 'package:fl_clash/common/task_pool.dart';
import 'package:fl_clash/core/service_probe.dart';
import 'package:fl_clash/enum/enum.dart';
import 'package:fl_clash/features/ip_quality/ipnet_report.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'config.dart';
import 'core.dart';
import 'ip_quality.dart';
import 'ipnet_report.dart';

class ProxyReport {
  ProxyReport(this.data);
  final Map<String, dynamic> data;
  Map<String, dynamic> section(String name) =>
      data[name] is Map<String, dynamic>
      ? data[name] as Map<String, dynamic>
      : {};
  Map<String, dynamic> get detections => section('detections');
  static const flags = [
    'hosting',
    'proxy',
    'vpn',
    'compromised',
    'scraper',
    'tor',
  ];
  int? get risk => detections['risk'] as int?;
}

class ReportFailure implements Exception {
  const ReportFailure(this.status);
  final int? status;
}

final proxyReportProvider = FutureProvider.autoDispose
    .family<ProxyReport, String>((ref, ip) async {
      final token = CancelToken();
      ref.onDispose(token.cancel);
      final key = await ref.read(proxyCheckKeyLoaderProvider)();
      final response = await proxyCheckGet(
        request.releaseDio,
        Uri.https('proxycheck.io', '/v3/$ip').toString(),
        key,
        cancelToken: token,
        timeout: const Duration(seconds: 12),
      );
      if (response.statusCode != 200) throw ReportFailure(response.statusCode);
      final body = jsonDecode(response.data ?? '') as Map<String, dynamic>;
      if (!['ok', 'warning'].contains(body['status']) ||
          body[ip] is! Map<String, dynamic>) {
        throw const ReportFailure(null);
      }
      final link = ref.keepAlive();
      final expiry = Timer(const Duration(minutes: 15), link.close);
      ref.onDispose(expiry.cancel);
      return ProxyReport(body[ip] as Map<String, dynamic>);
    }, retry: (_, _) => null);

typedef NodeReport = ({
  String? ip,
  ProxyReport? report,
  IpnetReport? ipnet,
  bool loading,
});

final nodeReportsProvider =
    NotifierProvider<NodeReports, Map<String, NodeReport>>(NodeReports.new);

class NodeReports extends Notifier<Map<String, NodeReport>> {
  final _pool = TaskPool(3);
  int _generation = 0;

  @override
  Map<String, NodeReport> build() {
    ref.watch(currentProfileIdProvider);
    ref.listen(
      appSettingProvider.select((state) => state.outboundReportSource),
      (prev, next) {
        if (prev != next) {
          unawaited(backfillForSource(next));
        }
      },
    );
    _generation++;
    return {};
  }

  String _activeLocale() {
    final configured = ref.read(appSettingProvider).locale;
    if (configured != null && configured.isNotEmpty) {
      final language = configured.split(RegExp(r'[-_]')).first;
      return ipnetLocaleOf(language);
    }
    return ipnetLocaleOf(PlatformDispatcher.instance.locale.languageCode);
  }

  Future<ProxyReport?> _loadProxyReport(String ip) async {
    final subscription = ref.listen(proxyReportProvider(ip).future, (_, _) {});
    try {
      return await subscription.read();
    } finally {
      subscription.close();
    }
  }

  Future<IpnetReport?> _loadIpnetReport(String ip) async {
    final subscription = ref.listen(
      ipnetReportProvider((ip: ip, locale: _activeLocale())).future,
      (_, _) {},
    );
    try {
      return await subscription.read();
    } finally {
      subscription.close();
    }
  }

  Future<void> check(String name) async {
    final prev = state[name];
    if (prev?.loading == true) return;
    final generation = _generation;
    state = {
      ...state,
      name: (
        ip: prev?.ip,
        report: prev?.report,
        ipnet: prev?.ipnet,
        loading: true,
      ),
    };
    await _pool.run(() async {
      if (!ref.mounted || generation != _generation) return;
      final source = ref.read(appSettingProvider).outboundReportSource;
      String? ip;
      ProxyReport? report;
      IpnetReport? ipnet;
      try {
        final result = await lookupOutboundIp(
          ref.read(coreHandlerProvider),
          name,
        );
        ip = parseOutboundIp(result)?.ip;
        if (ip != null && ref.mounted && generation == _generation) {
          final sameIp = prev?.ip == ip;
          report = sameIp ? prev?.report : null;
          ipnet = sameIp ? prev?.ipnet : null;
          if (source == OutboundReportSource.ipnet) {
            ipnet = await _loadIpnetReport(ip);
          } else {
            report = await _loadProxyReport(ip);
          }
        }
      } catch (_) {
        // Failed probes keep no score for the active source.
      }
      if (ref.mounted && generation == _generation) {
        state = {
          ...state,
          name: (ip: ip, report: report, ipnet: ipnet, loading: false),
        };
      }
    });
  }

  Future<void> backfillForSource(OutboundReportSource source) async {
    final generation = _generation;
    final targets = <(String, String)>[
      for (final entry in state.entries)
        if (!entry.value.loading &&
            entry.value.ip != null &&
            (source == OutboundReportSource.ipnet
                ? entry.value.ipnet == null
                : entry.value.report == null))
          (entry.key, entry.value.ip!),
    ];
    if (targets.isEmpty) return;
    await Future.wait([
      for (final (name, ip) in targets)
        _backfillOne(name, ip, source, generation),
    ]);
  }

  Future<void> _backfillOne(
    String name,
    String ip,
    OutboundReportSource source,
    int generation,
  ) async {
    final current = state[name];
    if (current == null || current.loading || current.ip != ip) return;
    state = {
      ...state,
      name: (
        ip: current.ip,
        report: current.report,
        ipnet: current.ipnet,
        loading: true,
      ),
    };
    await _pool.run(() async {
      if (!ref.mounted || generation != _generation) return;
      final latest = state[name];
      if (latest == null || latest.ip != ip) return;
      var report = latest.report;
      var ipnet = latest.ipnet;
      try {
        if (source == OutboundReportSource.ipnet) {
          ipnet = await _loadIpnetReport(ip);
        } else {
          report = await _loadProxyReport(ip);
        }
      } catch (_) {
        // Leave the missing source empty on lookup failure.
      }
      if (ref.mounted && generation == _generation) {
        state = {
          ...state,
          name: (ip: ip, report: report, ipnet: ipnet, loading: false),
        };
      }
    });
  }
}
