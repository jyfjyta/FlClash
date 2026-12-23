import 'package:fl_clash/enum/enum.dart';
import 'package:fl_clash/l10n/l10n.dart';
import 'package:fl_clash/models/models.dart';
import 'package:fl_clash/providers/config.dart';
import 'package:fl_clash/providers/proxycheck_report.dart';
import 'package:fl_clash/ui/ui.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final groupTestResultSortProvider =
    NotifierProvider<GroupTestResultSort, Set<String>>(GroupTestResultSort.new);

class GroupTestResultSort extends Notifier<Set<String>> {
  @override
  Set<String> build() {
    ref.watch(currentProfileIdProvider);
    return const {};
  }

  void toggle(String groupName) {
    final next = Set<String>.of(state);
    if (!next.remove(groupName)) {
      next.add(groupName);
    }
    state = next;
  }
}

List<Proxy> sortProxiesByTestResult({
  required List<Proxy> proxies,
  required Map<String, NodeReport> reports,
  required OutboundReportSource source,
  required Map<String, int?> delays,
}) {
  if (proxies.length < 2) return proxies;
  final indexed = [
    for (var i = 0; i < proxies.length; i++) (index: i, proxy: proxies[i]),
  ];
  indexed.sort((a, b) {
    final ra = _rankOf(a.proxy.name, a.index, reports, source, delays);
    final rb = _rankOf(b.proxy.name, b.index, reports, source, delays);
    if (ra.$1 != rb.$1) return ra.$1.compareTo(rb.$1);
    if (ra.$2 != rb.$2) return ra.$2.compareTo(rb.$2);
    if (ra.$3 != rb.$3) return ra.$3.compareTo(rb.$3);
    return ra.$4.compareTo(rb.$4);
  });
  return [for (final item in indexed) item.proxy];
}

(int, int, int, int) _rankOf(
  String name,
  int index,
  Map<String, NodeReport> reports,
  OutboundReportSource source,
  Map<String, int?> delays,
) {
  final entry = reports[name];
  final score = source == OutboundReportSource.ipnet
      ? entry?.ipnet?.score
      : entry?.report?.risk;
  final delay = delays[name];
  final validDelay = delay != null && delay > 0 ? delay : null;
  if (score != null) {
    final primary = source == OutboundReportSource.ipnet ? -score : score;
    return (0, primary, validDelay ?? (1 << 30), index);
  }
  if (validDelay != null) {
    return (1, validDelay, 0, index);
  }
  if (delay == null) {
    return (2, 0, 0, index);
  }
  return (3, 0, 0, index);
}

Color ipnetScoreColor(BuildContext context, int? score) {
  final colors = context.colorScheme;
  if (score == null) return colors.onSurfaceVariant;
  if (score >= 75) return colors.success;
  if (score >= 40) return colors.warning;
  return colors.error;
}

String ipnetTypeShort(AppLocalizations l, String? type) {
  return switch (type) {
    'residential' => l.ipnetTypeResidential,
    'mobile' => l.ipnetTypeMobile,
    'datacenter' => l.ipnetTypeDatacenter,
    'vpn' => l.ipnetTypeVpn,
    'proxy' => l.ipnetTypeProxy,
    'tor' => l.ipnetTypeTor,
    'unknown' => l.unknown,
    _ => type ?? '',
  };
}
