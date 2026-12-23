import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/core/service_probe.dart';
import 'package:fl_clash/features/ip_quality/ip_quality_sheet.dart'
    show formatLocalTime, localizedReportValue;
import 'package:fl_clash/features/ip_quality/ipnet_probes.dart';
import 'package:fl_clash/features/ip_quality/ipnet_report.dart';
import 'package:fl_clash/features/ip_quality/node_report_sort.dart'
    show ipnetScoreColor;
import 'package:fl_clash/features/ip_quality/organization_name.dart';
import 'package:fl_clash/l10n/l10n.dart';
import 'package:fl_clash/ui/icons/icons.dart';
import 'package:fl_clash/widgets/widgets.dart';
import 'package:flutter/widgets.dart';
import 'package:url_launcher/url_launcher.dart';

class IpnetQuerySection extends StatelessWidget {
  const IpnetQuerySection({super.key, required this.report});

  final IpnetReport? report;

  @override
  Widget build(BuildContext context) {
    final l = context.appLocalizations;
    final r = report;
    final coords = r?.lat != null && r?.lon != null
        ? '${r!.lat}, ${r.lon}'
        : null;
    final blacklistColor = r?.blacklistListed == null
        ? null
        : r!.blacklistListed! > 0
        ? context.colorScheme.error
        : context.colorScheme.success;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 12, 4, 9),
          child: Text(l.pcChecks, style: AppTextStyle.headline.of(context)),
        ),
        _FlagGrid(report: r),
        generateSection(
          title: l.network,
          items: [
            _row(l.ipAsn, r?.asn, copyable: r?.asn != null),
            if (r?.asName != null) _row(l.ipnetAsName, r!.asName),
            _row(l.pcCompany, organizationDisplayName(context, r?.isp)),
            _row(l.ipOrganization, organizationDisplayName(context, r?.org)),
            _row(l.ipnetPtr, r?.ptr, copyable: r?.ptr != null),
            DetailRow(
              title: l.ipnetBlacklist,
              value: Text(
                ipnetBlacklistText(r),
                style: blacklistColor == null
                    ? null
                    : TextStyle(color: blacklistColor),
              ),
            ),
          ],
        ),
        _RegistrySection(report: r, coords: coords),
      ],
    );
  }
}

class _FlagGrid extends StatelessWidget {
  const _FlagGrid({required this.report});

  final IpnetReport? report;

  @override
  Widget build(BuildContext context) {
    final l = context.appLocalizations;
    final r = report;
    final flags = [
      (l.ipnetFlagProxy, r?.proxy, AppGlyphs.link, false),
      (l.ipnetFlagVpn, r?.vpn, AppGlyphs.vpn, false),
      (l.ipnetFlagTor, r?.tor, AppGlyphs.eyeOff, true),
      (l.ipnetFlagDatacenter, r?.datacenter, AppGlyphs.layers, false),
      (l.ipnetFlagMobile, r?.mobile, AppGlyphs.proxies, false),
      (l.ipnetFlagCnOwned, r?.cnOwned, AppGlyphs.warning, true),
    ];
    return WidthBuilder(
      builder: (context, width) {
        final columns = width >= 300 ? 3 : 2;
        final tileWidth = (width - 6 * (columns - 1)) / columns;
        return Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            for (final item in flags)
              SizedBox(
                width: tileWidth,
                child: _IpnetFlagChip(
                  label: item.$1,
                  value: r == null ? null : item.$2,
                  glyph: item.$3,
                  severe: item.$4,
                ),
              ),
          ],
        );
      },
    );
  }
}

class _RegistrySection extends StatelessWidget {
  const _RegistrySection({required this.report, required this.coords});

  final IpnetReport? report;
  final String? coords;

  @override
  Widget build(BuildContext context) {
    final l = context.appLocalizations;
    final r = report;
    return generateSection(
      title: l.ipnetRegistrySection,
      items: [
        _row(l.ipLocation, ipnetPlace(context, r)),
        _row(l.ipnetHolder, r?.holder),
        _row(l.ipnetOperator, r?.operatorName),
        if (r?.netName != null) _row(l.ipnetNetName, r!.netName),
        if (r?.registryCountry != null)
          _row(
            l.ipnetRegistryCountry,
            localizedReportValue(context, r!.registryCountry),
          ),
        if (r?.cnOwnedBy != null) _row(l.ipnetFlagCnOwned, r!.cnOwnedBy),
        _row(l.pcZone, localizedReportValue(context, r?.timezone)),
        _row(l.pcLocalTime, formatLocalTime(r?.timezone)),
        if (coords != null) _row(l.pcCoordinates, coords, copyable: true),
        if (coords != null)
          DecorationListItem(
            title: const Text('Google Maps ↗'),
            onPressed: () => launchUrl(
              Uri.https('www.google.com', '/maps/search/', {
                'api': '1',
                'query': coords!,
              }),
              mode: LaunchMode.externalApplication,
            ),
          ),
      ],
    );
  }
}

class _IpnetFlagChip extends StatelessWidget {
  const _IpnetFlagChip({
    required this.label,
    required this.value,
    required this.glyph,
    required this.severe,
  });

  final String label;
  final bool? value;
  final Glyph glyph;
  final bool severe;

  @override
  Widget build(BuildContext context) {
    final colors = context.colorScheme;
    final active = value == true;
    final color = active
        ? (severe ? colors.error : colors.primary)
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
            GlyphIcon(glyph, size: 18, color: color),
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

class IpnetScoreSection extends StatelessWidget {
  const IpnetScoreSection({super.key, required this.report, this.scenarios});

  final IpnetReport? report;
  final Map<String, IpnetScenario>? scenarios;

  @override
  Widget build(BuildContext context) {
    final l = context.appLocalizations;
    final colors = context.colorScheme;
    final factors = report?.factors ?? const <IpnetFactor>[];
    final score = report?.score;
    final band = switch (ipnetScoreBand(score)) {
      'veryClean' => l.ipnetScoreVeryClean,
      'clean' => l.ipnetScoreClean,
      'fair' => l.ipnetScoreFair,
      'poor' => l.ipnetScorePoor,
      'highRisk' => l.ipnetScoreHighRisk,
      _ => null,
    };
    final scoreTone = ipnetScoreColor(context, score);
    final platformItems = scenarios ?? const <String, IpnetScenario>{};
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (score != null) ...[
          const SizedBox(height: 8),
          Card(
            inert: true,
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        band == null
                            ? l.ipnetPurityLabel
                            : '${l.ipnetPurityLabel} · $band',
                        style: AppTextStyle.title3
                            .of(context, emphasized: true)
                            .copyWith(color: scoreTone),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${l.ipnetFactors}: ${factors.length}',
                        style: AppTextStyle.caption1
                            .of(context)
                            .copyWith(color: colors.onSurfaceVariant),
                      ),
                    ],
                  ),
                ),
                Text(
                  '$score / 100',
                  style: AppTextStyle.title2
                      .of(context, emphasized: true)
                      .toTabular
                      .copyWith(color: scoreTone),
                ),
              ],
            ),
          ),
        ],
        if (platformItems.isNotEmpty)
          _PlatformScoresGrid(scenarios: platformItems),
        generateSection(
          title: l.ipnetFactors,
          items: [
            if (factors.isEmpty)
              const DetailRow(title: '—', value: Text('—'))
            else
              for (final factor in factors)
                DecorationListItem(
                  title: Text(
                    factor.label.isEmpty ? factor.code : factor.label,
                  ),
                  subtitle: factor.detail == null ? null : Text(factor.detail!),
                  trailing: Text(
                    factor.points > 0
                        ? '+${factor.points}'
                        : '${factor.points}',
                    style: context.listValueStyle.toTabular.copyWith(
                      color: factor.points <= -20
                          ? colors.error
                          : factor.points < 0
                          ? colors.warning
                          : colors.success,
                    ),
                  ),
                ),
          ],
        ),
      ],
    );
  }
}

class _PlatformScoresGrid extends StatelessWidget {
  const _PlatformScoresGrid({required this.scenarios});

  final Map<String, IpnetScenario> scenarios;

  static const _platforms = [
    ('claude', 'Claude'),
    ('gpt', 'ChatGPT'),
    ('antigravity', 'Antigravity'),
    ('grok', 'Grok'),
    ('tiktok', 'TikTok'),
    ('meta', 'Meta'),
  ];

  @override
  Widget build(BuildContext context) {
    final l = context.appLocalizations;
    final colors = context.colorScheme;
    final entries = [
      for (final (key, label) in _platforms)
        if (scenarios[key] case final scenario?) (label, scenario),
    ];
    if (entries.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 16, 4, 9),
          child: Text(
            l.ipnetPlatformScores,
            style: AppTextStyle.headline.of(context),
          ),
        ),
        WidthBuilder(
          builder: (context, width) {
            final columns = width >= 300 ? 3 : 2;
            final tileWidth = (width - 6 * (columns - 1)) / columns;
            return Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final (label, scenario) in entries)
                  SizedBox(
                    width: tileWidth,
                    child: DecoratedBox(
                      decoration: ShapeDecoration(
                        color: context.raisedSurfaceLevel.colorOf(colors),
                        shape: AppShape.md,
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 10,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              label,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTextStyle.caption1
                                  .of(context)
                                  .copyWith(color: colors.onSurfaceVariant),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              scenario.score == null
                                  ? '—'
                                  : '${scenario.score}',
                              style: AppTextStyle.title3
                                  .of(context, emphasized: true)
                                  .toTabular
                                  .copyWith(
                                    color: ipnetVerdictColor(
                                      context,
                                      scenario.verdict,
                                    ),
                                  ),
                            ),
                            if (scenario.dispositionLabel != null)
                              Text(
                                scenario.dispositionLabel!,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppTextStyle.caption2
                                    .of(context)
                                    .copyWith(color: colors.onSurfaceVariant),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ],
    );
  }
}

class IpnetScenarioSection extends StatelessWidget {
  const IpnetScenarioSection({
    super.key,
    required this.scenario,
    required this.target,
    required this.liveCheck,
    required this.liveLoading,
  });

  final IpnetScenario? scenario;
  final ServiceTarget target;
  final ServiceCheck? liveCheck;
  final bool liveLoading;

  @override
  Widget build(BuildContext context) {
    final l = context.appLocalizations;
    final colors = context.colorScheme;
    final s = scenario;
    final notes = [
      for (final note in s?.networkNotes ?? const <String>[])
        if (!(note == 'cn_owned' && (s?.reasons.contains('CN_OWNED') ?? false)))
          note,
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 8),
        _ScenarioVerdictCard(scenario: s),
        if (liveLoading || liveCheck != null)
          generateSection(
            title: l.ipnetLiveProbe,
            items: [
              ServiceProbeRow(
                target: target,
                check: liveCheck,
                loading: liveLoading,
              ),
            ],
          ),
        generateSection(
          title: l.ipnetReasons,
          items: [
            if (s == null)
              DetailRow(title: l.ipnetDisposition, value: const Text('—'))
            else if (s.reasons.isEmpty && notes.isEmpty)
              DetailRow(
                title: l.ipnetDisposition,
                value: Text(
                  l.ipnetNoRisks,
                  style: TextStyle(color: colors.success),
                ),
              )
            else ...[
              for (final reason in s.reasons)
                _ReasonRow(
                  label: _reasonLabel(l, reason),
                  tier: _tierOf(l, colors, s, reason),
                ),
              for (final note in notes)
                _ReasonRow(
                  label: _noteLabel(l, note),
                  tier: note == 'cn_owned'
                      ? (l.ipnetTierImpact, colors.warning)
                      : (l.ipnetTierHint, colors.onSurfaceVariant),
                ),
            ],
          ],
        ),
      ],
    );
  }
}

class _ScenarioVerdictCard extends StatelessWidget {
  const _ScenarioVerdictCard({required this.scenario});

  final IpnetScenario? scenario;

  @override
  Widget build(BuildContext context) {
    final l = context.appLocalizations;
    final colors = context.colorScheme;
    final s = scenario;
    final verdictColor = ipnetVerdictColor(context, s?.verdict);
    final verdictGlyph = switch (s?.verdict) {
      'ok' => AppGlyphs.checkCircle,
      'risky' => AppGlyphs.warning,
      'blocked' => AppGlyphs.error,
      _ => AppGlyphs.info,
    };
    return Card(
      inert: true,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              GlyphIcon(verdictGlyph, size: 22, color: verdictColor),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  _verdictLabel(l, s?.verdict),
                  style: AppTextStyle.title3
                      .of(context, emphasized: true)
                      .copyWith(color: verdictColor),
                ),
              ),
              if (s?.score != null)
                Text(
                  '${s!.score}',
                  style: AppTextStyle.title1
                      .of(context, emphasized: true)
                      .toTabular
                      .copyWith(color: verdictColor),
                )
              else if (s?.dispositionLabel != null)
                DecoratedBox(
                  decoration: ShapeDecoration(
                    color: verdictColor.withValues(alpha: 0.14),
                    shape: AppShape.full,
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    child: Text(
                      s!.dispositionLabel!,
                      style: AppTextStyle.caption1
                          .of(context, emphasized: true)
                          .copyWith(color: verdictColor),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                _networkLabel(l, s?.networkState),
                style: AppTextStyle.footnote
                    .of(context)
                    .copyWith(color: colors.onSurfaceVariant),
              ),
              if (s?.score != null && s?.dispositionLabel != null)
                _MiniBadge(label: s!.dispositionLabel!, color: verdictColor),
              if (s?.region == 'supported')
                _MiniBadge(label: l.ipnetRegionSupported, color: colors.success)
              else if (s?.region == 'unsupported')
                _MiniBadge(
                  label: l.ipnetRegionUnsupported,
                  color: colors.error,
                ),
            ],
          ),
          if (s != null && !s.dataComplete) ...[
            const SizedBox(height: 4),
            Text(
              l.ipnetDataIncomplete,
              style: AppTextStyle.caption1
                  .of(context)
                  .copyWith(color: colors.warning),
            ),
          ],
        ],
      ),
    );
  }
}

class _MiniBadge extends StatelessWidget {
  const _MiniBadge({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: ShapeDecoration(
        color: color.withValues(alpha: 0.14),
        shape: AppShape.full,
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        child: Text(
          label,
          style: AppTextStyle.caption1
              .of(context, emphasized: true)
              .copyWith(color: color),
        ),
      ),
    );
  }
}

class _ReasonRow extends StatelessWidget {
  const _ReasonRow({required this.label, required this.tier});

  final String label;
  final (String, Color)? tier;

  @override
  Widget build(BuildContext context) {
    final badge = tier;
    return DecorationListItem(
      title: Text(label),
      trailing: badge == null
          ? null
          : DecoratedBox(
              decoration: ShapeDecoration(
                color: badge.$2.withValues(alpha: 0.14),
                shape: AppShape.full,
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                child: Text(
                  badge.$1,
                  style: AppTextStyle.caption1
                      .of(context, emphasized: true)
                      .copyWith(color: badge.$2),
                ),
              ),
            ),
    );
  }
}

Widget _row(String title, String? value, {bool copyable = false}) {
  return DetailRow.text(
    title: title,
    value: value ?? '—',
    copyable: copyable && value != null,
  );
}

String ipnetPlace(BuildContext context, IpnetReport? report) {
  if (report == null) return '—';
  final parts = <String>[];
  for (final raw in [report.country, report.region, report.city]) {
    final localized = localizedReportValue(context, raw);
    if (localized != null &&
        localized.isNotEmpty &&
        !parts.contains(localized)) {
      parts.add(localized);
    }
  }
  return parts.isEmpty ? '—' : parts.join(' · ');
}

String ipnetBlacklistText(IpnetReport? report) {
  if (report?.blacklistListed == null) return '—';
  return '${report!.blacklistListed}/${report.blacklistChecked ?? 0}';
}

Color ipnetVerdictColor(BuildContext context, String? verdict) {
  final colors = context.colorScheme;
  return switch (verdict) {
    'ok' => colors.success,
    'risky' => colors.warning,
    'blocked' => colors.error,
    _ => colors.onSurfaceVariant,
  };
}

String _verdictLabel(AppLocalizations l, String? verdict) {
  return switch (verdict) {
    'ok' => l.ipnetVerdictOk,
    'risky' => l.ipnetVerdictRisky,
    'blocked' => l.ipnetVerdictBlocked,
    _ => '—',
  };
}

String _networkLabel(AppLocalizations l, String? state) {
  return switch (state) {
    'pass' => l.ipnetNetworkPass,
    'risk' => l.ipnetNetworkRisk,
    'region_unsupported' => l.ipnetNetworkRegion,
    'unknown' => l.ipnetNetworkUnknown,
    _ => '—',
  };
}

String _reasonLabel(AppLocalizations l, String reason) {
  return switch (reason) {
    'REGION_UNSUPPORTED' => l.ipnetReasonRegion,
    'TOR_EXIT' => l.ipnetReasonTor,
    'DATACENTER_IP' => l.ipnetReasonDatacenter,
    'BLACKLISTED' => l.ipnetReasonBlacklist,
    'PROXY_DETECTED' => l.ipnetReasonProxy,
    'PROXY_SUSPECTED' => l.ipnetReasonProxySuspected,
    'VPN_DETECTED' => l.ipnetReasonVpn,
    'TIMEZONE_MISMATCH' => l.ipnetReasonTimezone,
    'LANGUAGE_MISMATCH' => l.ipnetReasonLanguage,
    'CN_OWNED' => l.ipnetReasonCnOwned,
    'DNS_LEAK' => l.ipnetDnsLeak,
    _ => reason,
  };
}

String _noteLabel(AppLocalizations l, String note) {
  return switch (note) {
    'type_unknown' => l.ipnetNoteTypeUnknown,
    'reg_mismatch' => l.ipnetNoteRegMismatch,
    'leased' => l.ipnetNoteLeased,
    'cn_owned' => l.ipnetReasonCnOwned,
    _ => note,
  };
}

(String, Color)? _tierOf(
  AppLocalizations l,
  ColorScheme colors,
  IpnetScenario scenario,
  String reason,
) {
  final key = switch (reason) {
    'REGION_UNSUPPORTED' => 'region_unsupported',
    'TOR_EXIT' => 'tor',
    'DATACENTER_IP' => 'datacenter',
    'BLACKLISTED' => 'blacklist_abuse',
    'PROXY_DETECTED' => 'proxy',
    'PROXY_SUSPECTED' => 'proxy_suspected',
    'VPN_DETECTED' => 'vpn',
    'CN_OWNED' => 'cn_owned',
    _ => reason.toLowerCase(),
  };
  bool matches(List<String> list) => list.any(
    (entry) =>
        entry == key ||
        (reason == 'BLACKLISTED' && entry.startsWith('blacklist')),
  );
  if (matches(scenario.fatalTiers)) return (l.ipnetTierFatal, colors.error);
  if (matches(scenario.impactTiers)) return (l.ipnetTierImpact, colors.warning);
  if (matches(scenario.hintTiers)) {
    return (l.ipnetTierHint, colors.onSurfaceVariant);
  }
  return null;
}
