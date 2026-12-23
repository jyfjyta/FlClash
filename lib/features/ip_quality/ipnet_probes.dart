import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/core/service_probe.dart';
import 'package:fl_clash/features/ip_quality/ipnet_report.dart';
import 'package:fl_clash/l10n/l10n.dart';
import 'package:fl_clash/ui/icons/icons.dart';
import 'package:fl_clash/widgets/widgets.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_svg/flutter_svg.dart';

const ipnetConnectivityTargets = [
  ServiceTarget.claude,
  ServiceTarget.chatgpt,
  ServiceTarget.gemini,
  ServiceTarget.google,
  ServiceTarget.github,
  ServiceTarget.youtube,
];

class IpnetConnectivitySection extends StatelessWidget {
  const IpnetConnectivitySection({
    super.key,
    required this.checks,
    required this.loading,
    required this.onRetest,
  });

  final Map<ServiceTarget, ServiceCheck>? checks;
  final bool loading;
  final VoidCallback onRetest;

  @override
  Widget build(BuildContext context) {
    final l = context.appLocalizations;
    return generateSection(
      title: l.ipnetConnectivity,
      actions: [
        IconButtonData(
          glyph: AppGlyphs.refresh,
          tooltip: l.retry,
          isLoading: loading,
          onPressed: onRetest,
        ),
      ],
      items: [
        if (!loading && checks == null)
          DetailRow(
            title: l.status,
            value: Text(l.ipnetConnectivityUnavailable),
          )
        else
          for (final target in ipnetConnectivityTargets)
            ServiceProbeRow(
              target: target,
              check: checks?[target],
              loading: loading && checks?[target] == null,
            ),
      ],
    );
  }
}

class ServiceProbeRow extends StatelessWidget {
  const ServiceProbeRow({
    super.key,
    required this.target,
    required this.check,
    required this.loading,
  });

  final ServiceTarget target;
  final ServiceCheck? check;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    final l = context.appLocalizations;
    final colors = context.colorScheme;
    final c = check;
    final statusColor = c == null
        ? colors.onSurfaceVariant
        : _serviceStatusColor(colors, c.status);
    final subtitleParts = <String>[
      if (c?.region != null) '${c!.region!.countryFlagEmoji} ${c.region!}',
      if (c?.ip != null) c!.ip!,
    ];
    return DecorationListItem(
      leading: DecoratedBox(
        decoration: ShapeDecoration(
          color: context.raisedSurfaceLevel.colorOf(colors),
          shape: AppShape.sm,
        ),
        child: SizedBox.square(
          dimension: 28,
          child: Center(
            child: SvgPicture.asset(
              'assets/images/services/${target.icon}.svg',
              width: 16,
              height: 16,
              excludeFromSemantics: true,
              theme: SvgTheme(currentColor: colors.onSurfaceVariant),
            ),
          ),
        ),
      ),
      title: Text(target.label),
      subtitle: subtitleParts.isEmpty ? null : Text(subtitleParts.join(' · ')),
      trailing: loading
          ? Text(l.loading, style: context.listValueStyle)
          : c == null
          ? Text('—', style: context.listValueStyle)
          : Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  _serviceStatusLabel(l, c.status),
                  style: AppTextStyle.footnote
                      .of(context, emphasized: true)
                      .copyWith(color: statusColor),
                ),
                if (c.delay != null)
                  Text(
                    '${c.delay} ms',
                    style: AppTextStyle.caption1
                        .of(context)
                        .toTabular
                        .copyWith(
                          color:
                              colors.delayColor(c.delay) ??
                              colors.onSurfaceVariant,
                        ),
                  ),
              ],
            ),
    );
  }
}

class IpnetDnsSection extends StatelessWidget {
  const IpnetDnsSection({
    super.key,
    required this.dns,
    required this.loading,
    required this.error,
    required this.exitCountryCode,
    required this.onRetest,
  });

  final IpnetDnsLeak? dns;
  final bool loading;
  final Object? error;
  final String? exitCountryCode;
  final VoidCallback onRetest;

  @override
  Widget build(BuildContext context) {
    final l = context.appLocalizations;
    final colors = context.colorScheme;
    final status = _dnsVerdict(l, colors);
    final resolvers = dns?.resolvers ?? const <IpnetResolver>[];
    final summary = [
      if (resolvers.isNotEmpty) '${l.ipnetNameserver}: ${resolvers.length}',
      if (exitCountryCode != null && exitCountryCode!.isNotEmpty)
        '${exitCountryCode!.countryFlagEmoji} ${exitCountryCode!.toUpperCase()}',
    ].join(' · ');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ListHeader(
          title: l.ipnetDnsLeak,
          caption: l.ipnetDnsScopeHint,
          actions: [
            IconButtonData(
              glyph: AppGlyphs.refresh,
              tooltip: l.retry,
              isLoading: loading,
              onPressed: onRetest,
            ),
          ],
        ),
        Card(
          inert: true,
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  GlyphIcon(status.$2, size: 22, color: status.$3),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      status.$1,
                      style: AppTextStyle.title3
                          .of(context, emphasized: true)
                          .copyWith(color: status.$3),
                    ),
                  ),
                ],
              ),
              if (summary.isNotEmpty) ...[
                const SizedBox(height: 6),
                Text(
                  summary,
                  style: AppTextStyle.footnote
                      .of(context)
                      .copyWith(color: colors.onSurfaceVariant),
                ),
              ],
            ],
          ),
        ),
        if (resolvers.isNotEmpty)
          generateSection(
            title: l.ipnetNameserver,
            items: [
              for (final resolver in resolvers)
                _ResolverRow(
                  resolver: resolver,
                  exitCountryCode: exitCountryCode,
                ),
            ],
          ),
      ],
    );
  }

  (String, Glyph, Color) _dnsVerdict(AppLocalizations l, ColorScheme colors) {
    if (loading) return (l.loading, AppGlyphs.dns, colors.onSurfaceVariant);
    if (error != null || dns == null) {
      return (l.ipnetDnsUnknown, AppGlyphs.warning, colors.warning);
    }
    if (dns!.resolvers.isEmpty || dns!.incomplete) {
      return (l.ipnetDnsIncomplete, AppGlyphs.warning, colors.warning);
    }
    if (exitCountryCode == null || exitCountryCode!.isEmpty) {
      return (l.ipnetDnsUnknown, AppGlyphs.info, colors.onSurfaceVariant);
    }
    return dnsResolversLeak(dns!.resolvers, exitCountryCode)
        ? (l.ipnetDnsLeakFound, AppGlyphs.error, colors.error)
        : (l.ipnetDnsNoLeak, AppGlyphs.checkCircle, colors.success);
  }
}

class _ResolverRow extends StatelessWidget {
  const _ResolverRow({required this.resolver, required this.exitCountryCode});

  final IpnetResolver resolver;
  final String? exitCountryCode;

  @override
  Widget build(BuildContext context) {
    final l = context.appLocalizations;
    final colors = context.colorScheme;
    final leaks = resolverLeaks(resolver, exitCountryCode);
    final flag =
        resolver.countryCode != null && resolver.countryCode!.isNotEmpty
        ? '${resolver.countryCode!.countryFlagEmoji} '
        : '';
    final parts = <String>[
      for (final part in [
        resolver.country,
        resolver.city,
        resolver.isp,
        resolver.asn,
      ])
        if (part != null && part.isNotEmpty) part,
    ];
    final subtitle = parts.isEmpty ? null : '$flag${parts.join(' · ')}';
    final badge = switch (leaks) {
      true => (l.ipnetDnsMismatch, colors.error),
      false => (l.ipnetDnsMatch, colors.success),
      null => null,
    };
    return DecorationListItem(
      onPressed: () => dialogs.copy(resolver.ip),
      title: Text(resolver.ip, style: AppTextStyle.body.of(context).toTabular),
      subtitle: subtitle == null ? null : Text(subtitle),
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

String _serviceStatusLabel(AppLocalizations l, ServiceProbeStatus status) {
  return switch (status) {
    ServiceProbeStatus.available => l.serviceAvailable,
    ServiceProbeStatus.restricted => l.serviceRestricted,
    ServiceProbeStatus.unavailable => l.serviceUnavailable,
    ServiceProbeStatus.disallowedIsp => l.serviceDisallowedIsp,
    ServiceProbeStatus.blocked => l.serviceBlocked,
    ServiceProbeStatus.unsupportedRegion => l.serviceUnsupportedRegion,
    ServiceProbeStatus.originalsOnly => l.serviceOriginalsOnly,
    ServiceProbeStatus.comingSoon => l.serviceComingSoon,
    ServiceProbeStatus.timeout => l.timeout,
    ServiceProbeStatus.failed => l.serviceFailed,
  };
}

Color _serviceStatusColor(ColorScheme colors, ServiceProbeStatus status) {
  return switch (status) {
    ServiceProbeStatus.available => colors.success,
    ServiceProbeStatus.restricted ||
    ServiceProbeStatus.disallowedIsp ||
    ServiceProbeStatus.blocked ||
    ServiceProbeStatus.unsupportedRegion ||
    ServiceProbeStatus.originalsOnly ||
    ServiceProbeStatus.comingSoon => colors.warning,
    ServiceProbeStatus.unavailable ||
    ServiceProbeStatus.timeout ||
    ServiceProbeStatus.failed => colors.error,
  };
}
