import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/features/ip_quality/ip_quality_text.dart';
import 'package:fl_clash/features/ip_quality/ipnet_report.dart';
import 'package:fl_clash/features/ip_quality/ipnet_sections.dart';
import 'package:fl_clash/l10n/l10n.dart';
import 'package:fl_clash/ui/icons/icons.dart';
import 'package:fl_clash/widgets/widgets.dart';
import 'package:flutter/widgets.dart';

enum IpnetTab { query, score, claude, gpt, connectivity, dns }

class IpnetHeroCard extends StatelessWidget {
  const IpnetHeroCard({
    super.key,
    required this.ip,
    required this.proxyName,
    required this.hide,
    required this.report,
    required this.loading,
    required this.error,
    required this.dns,
    required this.dnsLoading,
    required this.dnsError,
    required this.onSelectTab,
  });

  final String ip;
  final String? proxyName;
  final bool hide;
  final IpnetReport? report;
  final bool loading;
  final Object? error;
  final IpnetDnsLeak? dns;
  final bool dnsLoading;
  final Object? dnsError;
  final ValueChanged<IpnetTab> onSelectTab;

  @override
  Widget build(BuildContext context) {
    final l = context.appLocalizations;
    final score = report?.score;
    final band = _scoreBandLabel(l);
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
            _HeroHeader(proxyName: proxyName, countryCode: report?.countryCode),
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
              ipnetPlace(context, report),
              style: AppTextStyle.footnote
                  .of(context)
                  .copyWith(color: const Color(0xffc8dbdf)),
            ),
            const SizedBox(height: 18),
            Row(
              children: [
                Expanded(
                  child: Text(
                    '${l.ipnetScore} · $band',
                    style: AppTextStyle.subheadline
                        .of(context)
                        .copyWith(color: const Color(0xfff4f8fa)),
                  ),
                ),
                Text(
                  score == null ? '—' : '$score',
                  style: AppTextStyle.largeTitle
                      .of(context, emphasized: true)
                      .toTabular
                      .copyWith(color: _purityColor(score)),
                ),
              ],
            ),
            const SizedBox(height: 6),
            _ScoreBar(score: score),
            const SizedBox(height: 14),
            _HeroQuickPills(
              report: report,
              dns: dns,
              dnsLoading: dnsLoading,
              dnsError: dnsError,
              onSelectTab: onSelectTab,
            ),
            if (report != null && !report!.dataComplete) ...[
              const SizedBox(height: 10),
              Text(
                l.ipnetDataIncomplete,
                style: AppTextStyle.caption1
                    .of(context)
                    .copyWith(color: const Color(0xffffbd66)),
              ),
            ],
          ],
        ),
      ),
    );
  }

  String _scoreBandLabel(AppLocalizations l) {
    final code = error is IpnetFailure ? (error as IpnetFailure).status : null;
    return switch (ipnetScoreBand(report?.score)) {
      'veryClean' => l.ipnetScoreVeryClean,
      'clean' => l.ipnetScoreClean,
      'fair' => l.ipnetScoreFair,
      'poor' => l.ipnetScorePoor,
      'highRisk' => l.ipnetScoreHighRisk,
      _ =>
        loading
            ? l.loading
            : error == null
            ? '—'
            : code == 429
            ? l.networkRateLimitedError
            : '${l.pcUnavailable}${code == null ? '' : ' (HTTP $code)'}',
    };
  }
}

class _ScoreBar extends StatelessWidget {
  const _ScoreBar({required this.score});

  final int? score;

  @override
  Widget build(BuildContext context) {
    final active = _purityColor(score);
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
                  color: score != null && n * 5 < score!
                      ? active
                      : const Color(0xff405264),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _HeroQuickPills extends StatelessWidget {
  const _HeroQuickPills({
    required this.report,
    required this.dns,
    required this.dnsLoading,
    required this.dnsError,
    required this.onSelectTab,
  });

  final IpnetReport? report;
  final IpnetDnsLeak? dns;
  final bool dnsLoading;
  final Object? dnsError;
  final ValueChanged<IpnetTab> onSelectTab;

  @override
  Widget build(BuildContext context) {
    final l = context.appLocalizations;
    Color verdictDot(String? verdict) => switch (verdict) {
      'ok' => const Color(0xff71debb),
      'risky' => const Color(0xffffbd66),
      'blocked' => const Color(0xffff8588),
      _ => const Color(0xff8fa8b5),
    };
    final dnsColor = _dnsQuickColor();
    final dnsText = dnsLoading
        ? 'DNS · …'
        : dnsError != null || dns == null || dns!.incomplete
        ? 'DNS · ?'
        : report?.countryCode == null || report!.countryCode!.isEmpty
        ? 'DNS · ?'
        : dnsResolversLeak(dns!.resolvers, report!.countryCode)
        ? 'DNS · ${l.ipnetDnsMismatch}'
        : 'DNS · ${l.ipnetDnsMatch}';
    return Wrap(
      spacing: 6,
      runSpacing: 6,
      children: [
        _QuickPill(
          label: 'Claude',
          color: verdictDot(report?.claude?.verdict),
          onTap: () => onSelectTab(IpnetTab.claude),
        ),
        _QuickPill(
          label: 'GPT',
          color: verdictDot(report?.gpt?.verdict),
          onTap: () => onSelectTab(IpnetTab.gpt),
        ),
        _QuickPill(
          label: dnsText,
          color: dnsColor,
          onTap: () => onSelectTab(IpnetTab.dns),
        ),
      ],
    );
  }

  Color _dnsQuickColor() {
    if (dnsLoading) return const Color(0xff8fa8b5);
    if (dnsError != null || dns == null || dns!.incomplete) {
      return const Color(0xffffbd66);
    }
    final exit = report?.countryCode;
    if (exit == null || exit.isEmpty || dns!.resolvers.isEmpty) {
      return const Color(0xffffbd66);
    }
    return dnsResolversLeak(dns!.resolvers, exit)
        ? const Color(0xffff8588)
        : const Color(0xff71debb);
  }
}

class _QuickPill extends StatelessWidget {
  const _QuickPill({
    required this.label,
    required this.color,
    required this.onTap,
  });

  final String label;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return PressRegion(
      onTap: onTap,
      shape: AppShape.full,
      fill: const Color(0xff233d57),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            DecoratedBox(
              decoration: ShapeDecoration(color: color, shape: AppShape.circle),
              child: const SizedBox.square(dimension: 6),
            ),
            const SizedBox(width: 6),
            Text(
              label,
              style: AppTextStyle.caption1
                  .of(context, emphasized: true)
                  .copyWith(color: const Color(0xfff4f8fa)),
            ),
          ],
        ),
      ),
    );
  }
}

class _HeroHeader extends StatelessWidget {
  const _HeroHeader({required this.proxyName, required this.countryCode});

  final String? proxyName;
  final String? countryCode;

  @override
  Widget build(BuildContext context) {
    final l = context.appLocalizations;
    final flag = countryCode;
    return Row(
      children: [
        const GlyphIcon(AppGlyphs.locate, size: 16, color: Color(0xff82d9d4)),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            proxyName == null ? l.outboundIp : '$proxyName · ${l.outboundIp}',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyle.footnote
                .of(context)
                .copyWith(color: const Color(0xffc8dbdf)),
          ),
        ),
        if (flag != null && flag.isNotEmpty) ...[
          Text(flag.countryFlagEmoji, style: AppTextStyle.footnote.of(context)),
          const SizedBox(width: 6),
        ],
        Text(
          'ipnet.coffee',
          style: AppTextStyle.caption1
              .of(context)
              .copyWith(color: const Color(0xffc8dbdf)),
        ),
      ],
    );
  }
}

Color _purityColor(int? score) => switch (score) {
  null => const Color(0xffc8dbdf),
  >= 75 => const Color(0xff71debb),
  >= 40 => const Color(0xffffbd66),
  _ => const Color(0xffff8588),
};
