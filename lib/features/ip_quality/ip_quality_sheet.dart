import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/common/ip_quality.dart';
import 'package:fl_clash/enum/enum.dart';
import 'package:fl_clash/features/ip_quality/ip_quality_text.dart';
import 'package:fl_clash/features/ip_quality/ipnet_sheet.dart';
import 'package:fl_clash/features/ip_quality/outbound_source_switch.dart';
import 'package:fl_clash/features/ip_quality/organization_name.dart';
import 'package:fl_clash/providers/config.dart';
import 'package:fl_clash/providers/proxycheck_report.dart';
import 'package:fl_clash/l10n/l10n.dart';
import 'package:fl_clash/ui/icons/icons.dart';
import 'package:fl_clash/widgets/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/widgets.dart';
import 'dart:io';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest.dart' as zones;
import 'package:timezone/timezone.dart' as tz;
import 'package:url_launcher/url_launcher.dart';

Future<void> showIpQualitySheet(
  BuildContext context, {
  required String ip,
  String? proxyName,
}) {
  return showNestedSheet<void>(
    context,
    builder: (_) => _IpQualitySheet(ip: ip, proxyName: proxyName),
  );
}

List<String> detectionNames(AppLocalizations l) => [
  l.ipTypeHosting,
  l.ipFlagProxy,
  l.ipFlagVpn,
  l.pcCompromised,
  l.pcScraper,
  l.ipFlagTor,
];

String detectionSummary(ProxyReport r, AppLocalizations l) {
  final labels = detectionNames(l);
  final hits = [
    for (var i = 0; i < labels.length; i++)
      if (r.detections[ProxyReport.flags[i]] == true) labels[i],
  ];
  if (hits.isNotEmpty) return hits.join(' · ');
  return ProxyReport.flags.every((f) => r.detections[f] == false)
      ? l.pcNoHits
      : l.unknown;
}

Color riskColor(BuildContext context, int? risk) {
  if (risk == null) return context.colorScheme.onSurfaceVariant;
  if (risk >= 70) return context.colorScheme.error;
  if (risk >= 40) return context.colorScheme.warning;
  return context.colorScheme.success;
}

String? localizedReportValue(BuildContext context, Object? value) {
  if (value == null) return null;
  final text = value.toString();
  if (Localizations.localeOf(context).languageCode != 'zh') return text;
  const names = {
    'China': '中国',
    'Japan': '日本',
    'Singapore': '新加坡',
    'United States': '美国',
    'United Kingdom': '英国',
    'Hong Kong': '中国香港',
    'Taiwan': '中国台湾',
    'South Korea': '韩国',
    'Germany': '德国',
    'France': '法国',
    'Canada': '加拿大',
    'Australia': '澳大利亚',
    'Asia': '亚洲',
    'Europe': '欧洲',
    'North America': '北美洲',
    'South America': '南美洲',
    'Africa': '非洲',
    'Oceania': '大洋洲',
    'Beijing': '北京',
    'Jinrongjie (Xicheng District)': '金融街（西城区）',
    'Tokyo': '东京',
    'Shibuya City': '涩谷区',
    'Osaka': '大阪',
    'Shanghai': '上海',
    'Guangzhou': '广州',
    'Shenzhen': '深圳',
    'Hosting': '托管机房',
    'Residential': '住宅',
    'Business': '商业',
    'Wireless': '移动网络',
    'Yen': '日元',
    'Asia/Tokyo': '亚洲 / 东京',
    'Asia/Shanghai': '亚洲 / 上海',
    'Asia/Singapore': '亚洲 / 新加坡',
  };
  return names[text] ?? text;
}

String? formatUpdated(Object? raw) {
  if (raw is! String) return null;
  final value = DateTime.tryParse(raw)?.toLocal();
  if (value == null) return raw;
  String two(int n) => n.toString().padLeft(2, '0');
  return '${value.year}-${two(value.month)}-${two(value.day)} '
      '${two(value.hour)}:${two(value.minute)}';
}

bool _zonesReady = false;
String? formatLocalTime(Object? zone) {
  if (zone is! String) return null;
  if (!_zonesReady) {
    zones.initializeTimeZones();
    _zonesReady = true;
  }
  try {
    final time = tz.TZDateTime.now(tz.getLocation(zone));
    return '${time.year.toString().padLeft(4, '0')}-'
        '${time.month.toString().padLeft(2, '0')}-'
        '${time.day.toString().padLeft(2, '0')} '
        '${time.hour.toString().padLeft(2, '0')}:'
        '${time.minute.toString().padLeft(2, '0')}';
  } on tz.LocationNotFoundException {
    return null;
  }
}

class _IpQualitySheet extends ConsumerStatefulWidget {
  const _IpQualitySheet({required this.ip, this.proxyName});
  final String ip;
  final String? proxyName;
  @override
  ConsumerState<_IpQualitySheet> createState() => _IpQualitySheetState();
}

class _IpQualitySheetState extends ConsumerState<_IpQualitySheet> {
  final _ipnetKey = GlobalKey<IpNetBodyState>();
  bool locationTab = false;
  bool _ipnetLoading = false;

  @override
  Widget build(BuildContext context) {
    final source = ref.watch(
      appSettingProvider.select((state) => state.outboundReportSource),
    );
    final isIpnet = source == OutboundReportSource.ipnet;
    final ip = widget.ip;
    final l = context.appLocalizations;
    final result = isIpnet ? null : ref.watch(proxyReportProvider(ip));
    final hide = ref.watch(appSettingProvider.select((s) => s.hideIp));
    return Scaffold(
      titleWidget: Row(
        children: [
          Expanded(
            child: Text(
              l.outboundIp,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(width: 8),
          const OutboundSourceSwitch(),
        ],
      ),
      actions: [
        AppBarActionButton(
          data: IconButtonData(
            glyph: AppGlyphs.refresh,
            tooltip: l.retry,
            isLoading: isIpnet ? _ipnetLoading : (result?.isLoading ?? false),
            onPressed: isIpnet
                ? () => _ipnetKey.currentState?.refresh()
                : () => ref.invalidate(proxyReportProvider(ip)),
          ),
        ),
      ],
      body: ListView(
        padding: const EdgeInsets.symmetric(horizontal: 16).copyWith(
          top: context.contentTopPadding,
          bottom: context.bottomInset + 20,
        ),
        children: [
          if (isIpnet)
            IpNetBody(
              key: _ipnetKey,
              ip: ip,
              proxyName: widget.proxyName,
              onLoadingChanged: (value) {
                if (_ipnetLoading != value) {
                  setState(() => _ipnetLoading = value);
                }
              },
            )
          else
            ..._proxyCheckChildren(context, l, ip, result!, hide),
        ],
      ),
    );
  }

  List<Widget> _proxyCheckChildren(
    BuildContext context,
    AppLocalizations l,
    String ip,
    AsyncValue<ProxyReport> result,
    bool hide,
  ) {
    final report = result.value;
    final code = result.error is ReportFailure
        ? (result.error as ReportFailure).status
        : null;
    return [
      if (report == null)
        generateSection(
          title: l.pcSummary,
          items: [
            _pcRow(l.ipAddress, hide ? '*****' : ip),
            _pcRow(l.ipQualitySources, 'proxycheck.io'),
            _pcRow(
              l.status,
              result.isLoading
                  ? l.loading
                  : code == 429
                  ? l.networkRateLimitedError
                  : '${l.pcUnavailable}${code == null ? '' : ' (HTTP $code)'}',
            ),
          ],
        )
      else ...[
        const SizedBox(height: 12),
        _buildProxyHeroCard(context, l, ip, hide, report),
        const SizedBox(height: 8),
        _buildProxyMetricsCard(context, l, report),
        _buildProxyChecksSection(context, l, report),
        const SizedBox(height: 20),
        SegmentedControl<bool>(
          segments: [(false, l.network), (true, l.ipLocation)],
          value: locationTab,
          onChanged: (next) => setState(() => locationTab = next),
        ),
        if (!locationTab)
          _buildProxyNetworkSection(context, l, report)
        else
          _buildProxyLocationSection(context, l, report),
      ],
      _buildProxyOtherSection(context, l, ip, hide, report),
    ];
  }

  Widget _pcRow(String title, Object? value) =>
      DetailRow(title: title, value: Text(value?.toString() ?? '—'));

  Widget _buildProxyHeroCard(
    BuildContext context,
    AppLocalizations l,
    String ip,
    bool hide,
    ProxyReport report,
  ) {
    final place = report.section('location');
    final geo = {
      for (final k in ['country_name', 'region_name', 'city_name'])
        if (place[k] != null) localizedReportValue(context, place[k]),
    }.join(' · ');
    return DecoratedBox(
      decoration: const ShapeDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xff122334), Color(0xff1b354e)],
        ),
        shape: AppShape.xl,
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const GlyphIcon(
                  AppGlyphs.locate,
                  size: 16,
                  color: Color(0xff82d9d4),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    widget.proxyName == null
                        ? l.outboundIp
                        : '${widget.proxyName!} · ${l.outboundIp}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyle.footnote
                        .of(context)
                        .copyWith(color: const Color(0xffc8dbdf)),
                  ),
                ),
                Text(
                  'proxycheck.io',
                  style: AppTextStyle.caption1
                      .of(context)
                      .copyWith(color: const Color(0xffc8dbdf)),
                ),
              ],
            ),
            const SizedBox(height: 8),
            PressRegion(
              onTap: hide ? null : () => dialogs.copy(ip),
              shape: AppShape.xs,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Flexible(
                    child: Text(
                      hide ? IpQualityText.mask : ip,
                      style: AppTextStyle.title1
                          .of(context, emphasized: true)
                          .toTabular
                          .copyWith(color: const Color(0xfff4f8fa)),
                    ),
                  ),
                  if (!hide) ...[
                    const SizedBox(width: 8),
                    const GlyphIcon(
                      AppGlyphs.copy,
                      size: 15,
                      color: Color(0xff8fa8b5),
                    ),
                  ],
                ],
              ),
            ),
            Text(
              geo.isEmpty ? '—' : geo,
              style: AppTextStyle.footnote
                  .of(context)
                  .copyWith(color: const Color(0xffc8dbdf)),
            ),
            const SizedBox(height: 18),
            Row(
              children: [
                Expanded(
                  child: Text(
                    l.ipRiskScore,
                    style: AppTextStyle.subheadline
                        .of(context)
                        .copyWith(color: const Color(0xfff4f8fa)),
                  ),
                ),
                Text(
                  report.risk == null ? '—' : '${report.risk}%',
                  style: AppTextStyle.largeTitle
                      .of(context, emphasized: true)
                      .copyWith(color: _meterColor(report.risk)),
                ),
              ],
            ),
            const SizedBox(height: 6),
            _RiskBar(risk: report.risk),
          ],
        ),
      ),
    );
  }

  Widget _buildProxyMetricsCard(
    BuildContext context,
    AppLocalizations l,
    ProxyReport report,
  ) {
    final detections = report.detections;
    String flag(Object? value) => value == true
        ? l.yes
        : value == false
        ? l.no
        : '—';
    final metrics = [
      (
        l.pcConfidence,
        detections['confidence'] == null ? '—' : "${detections['confidence']}%",
      ),
      (l.pcAnonymous, flag(detections['anonymous'])),
      (
        l.pcDevices,
        report.section('device_estimate')['address']?.toString() ?? '—',
      ),
    ];
    return Card(
      inert: true,
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
      child: Row(
        children: [
          for (final metric in metrics)
            Expanded(
              child: Column(
                children: [
                  Text(metric.$2, style: AppTextStyle.headline.of(context)),
                  Text(
                    metric.$1,
                    textAlign: TextAlign.center,
                    style: AppTextStyle.caption1
                        .of(context)
                        .copyWith(color: context.colorScheme.onSurfaceVariant),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildProxyChecksSection(
    BuildContext context,
    AppLocalizations l,
    ProxyReport report,
  ) {
    final labels = detectionNames(l);
    final detections = report.detections;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 20, 4, 9),
          child: Text(l.pcChecks, style: AppTextStyle.headline.of(context)),
        ),
        WidthBuilder(
          builder: (context, width) {
            final columns = width >= 300 ? 3 : 2;
            return Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (var i = 0; i < labels.length; i++)
                  SizedBox(
                    width: (width - 6 * (columns - 1)) / columns,
                    child: _DetectionChip(
                      label: labels[i],
                      value: detections[ProxyReport.flags[i]],
                      index: i,
                    ),
                  ),
              ],
            );
          },
        ),
      ],
    );
  }

  Widget _buildProxyNetworkSection(
    BuildContext context,
    AppLocalizations l,
    ProxyReport report,
  ) {
    final network = report.section('network');
    return generateSection(
      title: l.network,
      items: [
        _pcRow(l.ipAsn, network['asn']),
        _pcRow(
          l.pcCompany,
          organizationDisplayName(context, network['provider']),
        ),
        _pcRow(
          l.ipOrganization,
          organizationDisplayName(context, network['organisation']),
        ),
        _pcRow(l.pcRange, network['range']),
        _pcRow(l.hostname, network['hostname']),
        _pcRow(l.networkType, localizedReportValue(context, network['type'])),
      ],
    );
  }

  Widget _buildProxyLocationSection(
    BuildContext context,
    AppLocalizations l,
    ProxyReport report,
  ) {
    final place = report.section('location');
    final currency = place['currency'];
    final coords = place['latitude'] is num && place['longitude'] is num
        ? "${place['latitude']}, ${place['longitude']}"
        : null;
    return generateSection(
      title: l.ipLocation,
      items: [
        _pcRow(l.pcCity, localizedReportValue(context, place['city_name'])),
        _pcRow(l.pcRegion, localizedReportValue(context, place['region_name'])),
        _pcRow(
          l.pcCountry,
          localizedReportValue(context, place['country_name']),
        ),
        _pcRow(
          l.pcContinent,
          localizedReportValue(context, place['continent_name']),
        ),
        _pcRow(l.pcPostal, place['postal_code']),
        _pcRow(l.pcZone, localizedReportValue(context, place['timezone'])),
        _pcRow(l.pcLocalTime, formatLocalTime(place['timezone'])),
        _pcRow(
          l.pcCurrency,
          currency is Map
              ? [
                  localizedReportValue(context, currency['name']),
                  currency['code'],
                  currency['symbol'],
                ].whereType<String>().join(' · ')
              : null,
        ),
        _pcRow(l.pcCoordinates, coords),
        if (coords != null)
          DecorationListItem(
            title: const Text('Google Maps ↗'),
            onPressed: () => launchUrl(
              Uri.https('www.google.com', '/maps/search/', {
                'api': '1',
                'query': coords,
              }),
              mode: LaunchMode.externalApplication,
            ),
          ),
      ],
    );
  }

  Widget _buildProxyOtherSection(
    BuildContext context,
    AppLocalizations l,
    String ip,
    bool hide,
    ProxyReport? report,
  ) {
    return generateSection(
      title: l.other,
      items: [
        DecorationListItem(
          title: const Text('ProxyCheck API Key'),
          onPressed: () async {
            final value = await dialogs.showPasswordInput(
              title: 'ProxyCheck API Key',
            );
            if (value == null) return;
            if (Platform.isAndroid) {
              final preferences = await SharedPreferences.getInstance();
              await preferences.setString('proxycheck_api_key', value.trim());
            } else {
              await saveDesktopProxyCheckKey(value);
            }
            if (context.mounted) {
              ref.invalidate(proxyReportProvider(ip));
            }
          },
        ),
        if (report != null)
          _pcRow(l.lastUpdated, formatUpdated(report.data['last_updated'])),
        DecorationListItem(
          title: Text(l.hideIp),
          trailing: Switch(
            value: hide,
            onChanged: (v) => ref
                .read(appSettingProvider.notifier)
                .update((s) => s.copyWith(hideIp: v)),
          ),
        ),
      ],
    );
  }
}

Color _meterColor(int? risk) => switch (risk) {
  null => const Color(0xffc8dbdf),
  >= 70 => const Color(0xffff8588),
  >= 40 => const Color(0xffffbd66),
  _ => const Color(0xff71debb),
};

class _RiskBar extends StatelessWidget {
  const _RiskBar({required this.risk});

  final int? risk;

  @override
  Widget build(BuildContext context) {
    final active = _meterColor(risk);
    final value = risk ?? 0;
    return Row(
      children: [
        for (var n = 0; n < 20; n++)
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 1),
              child: Container(
                height: 6,
                decoration: ShapeDecoration(
                  shape: AppShape.xs,
                  color: n * 5 < value ? active : const Color(0xff405264),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _DetectionChip extends StatelessWidget {
  const _DetectionChip({
    required this.label,
    required this.value,
    required this.index,
  });
  final int index;
  final String label;
  final Object? value;

  @override
  Widget build(BuildContext context) {
    final colors = context.colorScheme;
    final active = value == true;
    final color = active
        ? (index == 3 ? colors.error : colors.primary)
        : colors.onSurfaceVariant;
    final status = value == null
        ? '—'
        : active
        ? context.appLocalizations.yes
        : context.appLocalizations.no;
    return DecoratedBox(
      decoration: ShapeDecoration(
        color: active
            ? color.withValues(alpha: 0.13)
            : context.raisedSurfaceLevel.colorOf(colors),
        shape: AppShape.md,
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            GlyphIcon(
              [
                AppGlyphs.layers,
                AppGlyphs.link,
                AppGlyphs.vpn,
                AppGlyphs.warning,
                AppGlyphs.search,
                AppGlyphs.eyeOff,
              ][index],
              size: 18,
              color: color,
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 5,
              children: [
                Text(
                  label,
                  style: AppTextStyle.footnote.of(context, emphasized: true),
                ),
                Text(
                  status,
                  style: AppTextStyle.footnote
                      .of(context)
                      .copyWith(color: color),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
