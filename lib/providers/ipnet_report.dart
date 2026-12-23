import 'dart:async';

import 'package:dio/dio.dart';
import 'package:fl_clash/common/request.dart';
import 'package:fl_clash/features/ip_quality/ipnet_report.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

typedef IpnetReportKey = ({String ip, String locale});

final ipnetReportProvider = FutureProvider.autoDispose
    .family<IpnetReport, IpnetReportKey>((ref, key) async {
      final token = CancelToken();
      ref.onDispose(token.cancel);
      final report = await fetchIpnetReport(
        request.releaseDio,
        key.ip,
        locale: key.locale,
        timezone: localTimeZoneId(),
        acceptLang: key.locale,
        cancelToken: token,
      );
      final link = ref.keepAlive();
      final expiry = Timer(const Duration(minutes: 15), link.close);
      ref.onDispose(expiry.cancel);
      return report;
    }, retry: (_, _) => null);

final ipnetCheckProvider = FutureProvider.autoDispose
    .family<Map<String, IpnetScenario>, IpnetReportKey>((ref, key) async {
      final token = CancelToken();
      ref.onDispose(token.cancel);
      final scenarios = await fetchIpnetCheck(
        request.releaseDio,
        key.ip,
        locale: key.locale,
        cancelToken: token,
      );
      final link = ref.keepAlive();
      final expiry = Timer(const Duration(minutes: 15), link.close);
      ref.onDispose(expiry.cancel);
      return scenarios;
    }, retry: (_, _) => null);

final ipnetDnsLeakFetcherProvider =
    Provider<Future<IpnetDnsLeak> Function(CancelToken?)>(
      (ref) =>
          (token) => fetchIpnetDnsLeak(request.releaseDio, cancelToken: token),
    );
