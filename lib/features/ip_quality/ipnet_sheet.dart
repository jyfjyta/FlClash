import 'package:dio/dio.dart';
import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/core/service_probe.dart';
import 'package:fl_clash/features/ip_quality/ip_quality_sheet.dart'
    show formatUpdated;
import 'package:fl_clash/features/ip_quality/ipnet_hero_card.dart';
import 'package:fl_clash/features/ip_quality/ipnet_probes.dart';
import 'package:fl_clash/features/ip_quality/ipnet_report.dart';
import 'package:fl_clash/features/ip_quality/ipnet_sections.dart';
import 'package:fl_clash/features/ip_quality/node_report_sort.dart'
    show ipnetTypeShort;
import 'package:fl_clash/features/ip_quality/outbound_source_switch.dart';
import 'package:fl_clash/providers/ipnet_report.dart';
import 'package:fl_clash/providers/providers.dart';
import 'package:fl_clash/ui/icons/icons.dart';
import 'package:fl_clash/widgets/widgets.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

class IpNetBody extends ConsumerStatefulWidget {
  const IpNetBody({
    super.key,
    required this.ip,
    this.proxyName,
    this.onLoadingChanged,
  });

  final String ip;
  final String? proxyName;
  final ValueChanged<bool>? onLoadingChanged;

  @override
  ConsumerState<IpNetBody> createState() => IpNetBodyState();
}

class IpNetBodyState extends ConsumerState<IpNetBody> {
  IpnetTab _tab = IpnetTab.query;
  Map<ServiceTarget, ServiceCheck>? _connectivity;
  bool _connectivityLoading = false;
  int _connectivityGen = 0;
  IpnetDnsLeak? _dns;
  bool _dnsLoading = false;
  Object? _dnsError;
  int _dnsGen = 0;
  CancelToken? _dnsToken;
  String? _lastLocale;
  bool _reportedLoading = false;

  @override
  void initState() {
    super.initState();
    _startConnectivity();
    _startDns();
  }

  @override
  void didUpdateWidget(IpNetBody oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.ip != widget.ip || oldWidget.proxyName != widget.proxyName) {
      _startConnectivity();
      _startDns();
    }
  }

  @override
  void dispose() {
    _connectivityGen++;
    _dnsGen++;
    _dnsToken?.cancel();
    super.dispose();
  }

  void refresh() {
    final locale = _lastLocale;
    if (locale != null) {
      ref.invalidate(ipnetReportProvider((ip: widget.ip, locale: locale)));
      ref.invalidate(ipnetCheckProvider((ip: widget.ip, locale: locale)));
    }
    _startConnectivity();
    _startDns();
  }

  Future<void> _startConnectivity() async {
    final gen = ++_connectivityGen;
    setState(() => _connectivityLoading = true);
    _syncLoading();
    Map<ServiceTarget, ServiceCheck>? result;
    try {
      result = await checkServices(
        ref.read(coreHandlerProvider),
        proxyName: widget.proxyName ?? '',
        targets: ipnetConnectivityTargets,
      );
    } catch (_) {
      result = null;
    }
    if (!mounted || gen != _connectivityGen) return;
    setState(() {
      _connectivity = result;
      _connectivityLoading = false;
    });
    _syncLoading();
  }

  Future<void> _startDns() async {
    final gen = ++_dnsGen;
    _dnsToken?.cancel();
    final token = CancelToken();
    _dnsToken = token;
    setState(() {
      _dnsLoading = true;
      _dnsError = null;
    });
    _syncLoading();
    try {
      final fetcher = ref.read(ipnetDnsLeakFetcherProvider);
      final leak = await fetcher(token);
      if (!mounted || gen != _dnsGen) return;
      setState(() {
        _dns = leak;
        _dnsLoading = false;
      });
    } catch (error) {
      if (!mounted || gen != _dnsGen) return;
      setState(() {
        _dnsError = error;
        _dnsLoading = false;
      });
    }
    _syncLoading();
  }

  void _syncLoading([bool? reportLoading]) {
    final next =
        (reportLoading ?? false) || _connectivityLoading || _dnsLoading;
    if (next == _reportedLoading) return;
    _reportedLoading = next;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) widget.onLoadingChanged?.call(_reportedLoading);
    });
  }

  @override
  Widget build(BuildContext context) {
    final l = context.appLocalizations;
    final locale = ipnetLocaleOf(Localizations.localeOf(context).languageCode);
    _lastLocale = locale;
    final reportAsync = ref.watch(
      ipnetReportProvider((ip: widget.ip, locale: locale)),
    );
    final checkScenarios = ref
        .watch(ipnetCheckProvider((ip: widget.ip, locale: locale)))
        .value;
    final hide = ref.watch(appSettingProvider.select((state) => state.hideIp));
    final report = reportAsync.value;
    _syncLoading(reportAsync.isLoading);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        IpnetHeroCard(
          ip: widget.ip,
          proxyName: widget.proxyName,
          hide: hide,
          report: report,
          loading: reportAsync.isLoading,
          error: reportAsync.error,
          dns: _dns,
          dnsLoading: _dnsLoading,
          dnsError: _dnsError,
          onSelectTab: (tab) => setState(() => _tab = tab),
        ),
        const SizedBox(height: 8),
        _IpnetSummaryCard(report: report),
        const SizedBox(height: 16),
        _IpnetTabGrid(
          tab: _tab,
          report: report,
          connectivity: _connectivity,
          connectivityLoading: _connectivityLoading,
          dns: _dns,
          dnsLoading: _dnsLoading,
          dnsError: _dnsError,
          onChanged: (tab) => setState(() => _tab = tab),
        ),
        const SizedBox(height: 8),
        _buildActiveSection(report, checkScenarios),
        generateSection(
          title: l.other,
          items: [
            DecorationListItem(
              title: Text(l.ipnetOpenWeb),
              onPressed: () => launchUrl(
                ipnetWebUri(widget.ip, locale),
                mode: LaunchMode.externalApplication,
              ),
            ),
            if (report?.checkedAt != null)
              DetailRow.text(
                title: l.lastUpdated,
                value: formatUpdated(report!.checkedAt) ?? report.checkedAt!,
              ),
            DecorationListItem(
              title: Text(l.hideIp),
              trailing: Switch(
                value: hide,
                onChanged: (value) => ref
                    .read(appSettingProvider.notifier)
                    .update((state) => state.copyWith(hideIp: value)),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildActiveSection(
    IpnetReport? report,
    Map<String, IpnetScenario>? checkScenarios,
  ) {
    return switch (_tab) {
      IpnetTab.query => IpnetQuerySection(report: report),
      IpnetTab.score => IpnetScoreSection(
        report: report,
        scenarios: checkScenarios,
      ),
      IpnetTab.claude => IpnetScenarioSection(
        scenario: checkScenarios?['claude'] ?? report?.claude,
        target: ServiceTarget.claude,
        liveCheck: _connectivity?[ServiceTarget.claude],
        liveLoading: _connectivityLoading,
      ),
      IpnetTab.gpt => IpnetScenarioSection(
        scenario: checkScenarios?['gpt'] ?? report?.gpt,
        target: ServiceTarget.chatgpt,
        liveCheck: _connectivity?[ServiceTarget.chatgpt],
        liveLoading: _connectivityLoading,
      ),
      IpnetTab.connectivity => IpnetConnectivitySection(
        checks: _connectivity,
        loading: _connectivityLoading,
        onRetest: _startConnectivity,
      ),
      IpnetTab.dns => IpnetDnsSection(
        dns: _dns,
        loading: _dnsLoading,
        error: _dnsError,
        exitCountryCode: report?.countryCode,
        onRetest: _startDns,
      ),
    };
  }
}

class IpNetSheet extends StatefulWidget {
  const IpNetSheet({super.key, required this.ip, this.proxyName});

  final String ip;
  final String? proxyName;

  @override
  State<IpNetSheet> createState() => _IpNetSheetState();
}

class _IpNetSheetState extends State<IpNetSheet> {
  final _bodyKey = GlobalKey<IpNetBodyState>();
  bool _loading = false;

  @override
  Widget build(BuildContext context) {
    final l = context.appLocalizations;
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
            isLoading: _loading,
            onPressed: () => _bodyKey.currentState?.refresh(),
          ),
        ),
      ],
      body: ListView(
        padding: const EdgeInsets.symmetric(horizontal: 16).copyWith(
          top: context.contentTopPadding,
          bottom: context.bottomInset + 20,
        ),
        children: [
          IpNetBody(
            key: _bodyKey,
            ip: widget.ip,
            proxyName: widget.proxyName,
            onLoadingChanged: (value) {
              if (_loading != value) setState(() => _loading = value);
            },
          ),
        ],
      ),
    );
  }
}

class _IpnetSummaryCard extends StatelessWidget {
  const _IpnetSummaryCard({required this.report});

  final IpnetReport? report;

  @override
  Widget build(BuildContext context) {
    final l = context.appLocalizations;
    final colors = context.colorScheme;
    final r = report;
    final property = switch ((r?.isNative, r?.isLeased)) {
      (true, _) => (l.ipnetNative, colors.success),
      (_, true) => (l.ipnetLeased, colors.warning),
      (false, _) => (l.ipnetBroadcast, colors.warning),
      _ => ('—', colors.onSurface),
    };
    final blacklistColor = r?.blacklistListed == null
        ? colors.onSurface
        : r!.blacklistListed! > 0
        ? colors.error
        : colors.success;
    final typeText = ipnetTypeShort(l, r?.type);
    final metrics = [
      (l.networkType, typeText.isEmpty ? '—' : typeText, colors.onSurface),
      (l.ipnetProperty, property.$1, property.$2),
      (l.ipnetBlacklist, ipnetBlacklistText(r), blacklistColor),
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
                  Text(
                    metric.$2,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyle.headline
                        .of(context)
                        .toTabular
                        .copyWith(color: metric.$3),
                  ),
                  Text(
                    metric.$1,
                    textAlign: TextAlign.center,
                    style: AppTextStyle.caption1
                        .of(context)
                        .copyWith(color: colors.onSurfaceVariant),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _IpnetTabGrid extends StatelessWidget {
  const _IpnetTabGrid({
    required this.tab,
    required this.report,
    required this.connectivity,
    required this.connectivityLoading,
    required this.dns,
    required this.dnsLoading,
    required this.dnsError,
    required this.onChanged,
  });

  final IpnetTab tab;
  final IpnetReport? report;
  final Map<ServiceTarget, ServiceCheck>? connectivity;
  final bool connectivityLoading;
  final IpnetDnsLeak? dns;
  final bool dnsLoading;
  final Object? dnsError;
  final ValueChanged<IpnetTab> onChanged;

  @override
  Widget build(BuildContext context) {
    final l = context.appLocalizations;
    final colors = context.colorScheme;
    final items = [
      (IpnetTab.query, l.ipnetQuery, null),
      (IpnetTab.score, l.ipnetScore, _scoreDot(colors)),
      (
        IpnetTab.claude,
        l.ipnetClaude,
        report?.claude == null
            ? null
            : ipnetVerdictColor(context, report!.claude!.verdict),
      ),
      (
        IpnetTab.gpt,
        l.ipnetGpt,
        report?.gpt == null
            ? null
            : ipnetVerdictColor(context, report!.gpt!.verdict),
      ),
      (IpnetTab.connectivity, l.ipnetConnectivity, _connectivityDot(colors)),
      (IpnetTab.dns, l.ipnetDnsLeak, _dnsDot(colors)),
    ];
    return WidthBuilder(
      builder: (context, width) {
        final columns = width >= 300 ? 3 : 2;
        final tileWidth = (width - 6 * (columns - 1)) / columns;
        return Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            for (final item in items)
              SizedBox(
                width: tileWidth,
                child: _TabTile(
                  label: item.$2,
                  dotColor: item.$3,
                  selected: item.$1 == tab,
                  onTap: () => onChanged(item.$1),
                ),
              ),
          ],
        );
      },
    );
  }

  Color? _scoreDot(ColorScheme colors) {
    final score = report?.score;
    if (score == null) return null;
    if (score >= 75) return colors.success;
    if (score >= 40) return colors.warning;
    return colors.error;
  }

  Color? _connectivityDot(ColorScheme colors) {
    if (connectivityLoading || connectivity == null) return null;
    final ok =
        connectivity![ServiceTarget.claude]?.status ==
            ServiceProbeStatus.available &&
        connectivity![ServiceTarget.chatgpt]?.status ==
            ServiceProbeStatus.available;
    return ok ? colors.success : colors.warning;
  }

  Color? _dnsDot(ColorScheme colors) {
    if (dnsLoading) return null;
    if (dnsError != null || dns == null || dns!.incomplete) {
      return colors.warning;
    }
    final exit = report?.countryCode;
    if (exit == null || exit.isEmpty || dns!.resolvers.isEmpty) {
      return colors.warning;
    }
    return dnsResolversLeak(dns!.resolvers, exit)
        ? colors.error
        : colors.success;
  }
}

class _TabTile extends StatelessWidget {
  const _TabTile({
    required this.label,
    required this.dotColor,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final Color? dotColor;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colorScheme;
    final foreground = selected ? colors.onPrimary : colors.onSurface;
    return PressRegion(
      onTap: onTap,
      shape: AppShape.md,
      fill: selected
          ? colors.primary
          : context.raisedSurfaceLevel.colorOf(colors),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (dotColor != null) ...[
              Container(
                width: 7,
                height: 7,
                decoration: ShapeDecoration(
                  shape: AppShape.circle,
                  color: selected ? colors.onPrimary : dotColor,
                ),
              ),
              const SizedBox(width: 6),
            ],
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyle.footnote
                    .of(context, emphasized: selected)
                    .copyWith(color: foreground),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
