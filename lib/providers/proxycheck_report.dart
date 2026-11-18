import 'dart:async';
import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fl_clash/common/request.dart';
import 'package:fl_clash/common/service_probe.dart';
import 'package:fl_clash/common/task_pool.dart';
import 'config.dart';
import 'core.dart';
import 'ip_quality.dart';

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
      final response = await request.releaseDio
          .get<String>(
            Uri.https('proxycheck.io', '/v3/$ip').toString(),
            queryParameters: {if (key.isNotEmpty) 'key': key},
            cancelToken: token,
            options: Options(
              responseType: ResponseType.plain,
              followRedirects: false,
              receiveTimeout: const Duration(seconds: 10),
              validateStatus: (_) => true,
            ),
          )
          .timeout(
            const Duration(seconds: 12),
            onTimeout: () {
              token.cancel();
              throw const ReportFailure(null);
            },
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

typedef NodeReport = ({String? ip, ProxyReport? report, bool loading});
final nodeReportsProvider =
    NotifierProvider<NodeReports, Map<String, NodeReport>>(NodeReports.new);

class NodeReports extends Notifier<Map<String, NodeReport>> {
  final _pool = TaskPool(3);
  int _generation = 0;

  @override
  Map<String, NodeReport> build() {
    ref.watch(currentProfileIdProvider);
    _generation++;
    return {};
  }

  Future<void> check(String name) async {
    if (state[name]?.loading == true) return;
    final generation = _generation;
    state = {...state, name: (ip: null, report: null, loading: true)};
    await _pool.run(() async {
      if (!ref.mounted || generation != _generation) return;
      String? ip;
      ProxyReport? report;
      try {
        final result = await lookupOutboundIp(
          ref.read(coreHandlerProvider),
          name,
        );
        ip = parseOutboundIp(result)?.ip;
        if (ip != null && ref.mounted && generation == _generation) {
          final subscription = ref.listen(
            proxyReportProvider(ip).future,
            (_, _) {},
          );
          try {
            report = await subscription.read();
          } finally {
            subscription.close();
          }
        }
      } catch (_) {
        // Failed probes have no score.
      }
      if (ref.mounted && generation == _generation) {
        state = {...state, name: (ip: ip, report: report, loading: false)};
      }
    });
  }
}
