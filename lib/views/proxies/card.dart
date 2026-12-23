import 'package:fl_clash/features/ip_quality/ip_quality_sheet.dart';
import 'package:fl_clash/features/ip_quality/node_report_sort.dart';
import 'package:fl_clash/l10n/l10n.dart';
import 'package:fl_clash/providers/proxycheck_report.dart';
import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/enum/enum.dart';
import 'package:fl_clash/models/custom_proxy_names.dart';
import 'package:fl_clash/models/models.dart';
import 'package:fl_clash/providers/providers.dart';
import 'package:fl_clash/state.dart';
import 'package:fl_clash/ui/icons/icons.dart';
import 'package:fl_clash/widgets/widgets.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

void selectGroupProxy(
  WidgetRef ref, {
  required String groupName,
  required GroupType groupType,
  required String proxyName,
}) {
  final isComputedSelected = groupType.isComputedSelected;
  if (isComputedSelected || groupType == GroupType.Selector) {
    final currentProxyName = ref.read(proxyNameProvider(groupName));
    final nextProxyName = switch (isComputedSelected) {
      true => currentProxyName == proxyName ? '' : proxyName,
      false => proxyName,
    };
    ref
        .read(proxiesActionProvider.notifier)
        .changeProxyDebounce(groupName, nextProxyName);
    return;
  }
  dialogs.showBanner(
    currentAppLocalizations.notSelectedTip,
    level: BannerLevel.warning,
  );
}

/// Built-ins and groups have no definition, and a custom profile's own proxies
/// are the local proxies already.
bool _isAddableToLocal(Proxy proxy, {required bool isCustomProfile}) {
  return (proxy.providerName != null || !isCustomProfile) &&
      !reservedCustomProxyNames.contains(proxy.name) &&
      GroupTypeExtension.getGroupType(proxy.type) == null;
}

class ProxyCard extends ConsumerWidget {
  final String groupName;
  final Proxy proxy;
  final GroupType groupType;
  final ProxyCardType type;
  final String? testUrl;

  const ProxyCard({
    super.key,
    required this.groupName,
    required this.testUrl,
    required this.proxy,
    required this.groupType,
    required this.type,
  });

  Measure get measure => globalState.measure;

  Widget _buildProxyNameText(BuildContext context) {
    if (type == ProxyCardType.compact) {
      return SizedBox(
        height: measure.textHeight(AppTextStyle.subheadline) * 1,
        child: EmojiText(
          proxy.name,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AppTextStyle.subheadline.of(context),
        ),
      );
    } else {
      return SizedBox(
        height: measure.textHeight(AppTextStyle.subheadline) * 2,
        child: EmojiText(
          proxy.name,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: AppTextStyle.subheadline.of(context),
        ),
      );
    }
  }

  void _handleSelect(WidgetRef ref) {
    selectGroupProxy(
      ref,
      groupName: groupName,
      groupType: groupType,
      proxyName: proxy.name,
    );
  }

  void _handleAddToLocalProxies(WidgetRef ref) {
    final proxiesAction = ref.read(proxiesActionProvider.notifier);
    globalState.safeRun(() => proxiesAction.addToLocalProxies(proxy.name));
  }

  List<PopupMenuItem> _menuItems(
    BuildContext context,
    WidgetRef ref, {
    required bool inUse,
    required bool pinned,
    required bool addable,
  }) {
    final appLocalizations = context.appLocalizations;
    return [
      if (groupType == GroupType.Selector)
        PopupMenuItem(
          glyph: AppGlyphs.checkCircle,
          label: appLocalizations.select,
          checked: inUse,
          onPressed: () => _handleSelect(ref),
        )
      else if (groupType.isComputedSelected)
        PopupMenuItem(
          glyph: AppGlyphs.pin,
          label: appLocalizations.preferred,
          checked: pinned,
          onPressed: () => _handleSelect(ref),
        ),
      if (addable)
        PopupMenuItem(
          glyph: AppGlyphs.listAdd,
          label: appLocalizations.addToLocalProxies,
          onPressed: () => _handleAddToLocalProxies(ref),
        ),
    ];
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final measure = globalState.measure;
    final isLoose = type == ProxyCardType.loose;
    final delayText = _DelayText(
      proxy: proxy,
      testUrl: testUrl,
      alignment: isLoose ? Alignment.centerLeft : Alignment.centerRight,
    );
    final proxyNameText = _buildProxyNameText(context);
    final typeStyle = AppTextStyle.footnote
        .of(context)
        .copyWith(
          overflow: TextOverflow.ellipsis,
          color: context.colorScheme.onSurface.opacity80,
        );
    final details = isLoose
        ? Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                height: measure.textHeight(AppTextStyle.footnote),
                child: _ProxyDesc(proxy: proxy, style: typeStyle),
              ),
              const SizedBox(height: 6),
              delayText,
            ],
          )
        : SizedBox(
            height: measure.textHeight(AppTextStyle.footnote),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Flexible(
                  flex: 1,
                  child: TooltipText(
                    text: Text(proxy.type, maxLines: 1, style: typeStyle),
                  ),
                ),
                delayText,
              ],
            ),
          );
    return Consumer(
      builder: (context, ref, _) {
        final inUse = ref.watch(
          selectedProxyNameProvider(
            groupName,
          ).select((name) => name == proxy.name),
        );
        final pinned =
            groupType.isComputedSelected &&
            ref.watch(
              proxyNameProvider(groupName).select((name) => name == proxy.name),
            );
        final isCustomProfile = ref.watch(
          currentProfileProvider.select(
            (profile) => profile?.type == ProfileType.custom,
          ),
        );
        return ContextMenuRegion(
          menuItems: _menuItems(
            context,
            ref,
            inUse: inUse,
            pinned: pinned,
            addable: _isAddableToLocal(proxy, isCustomProfile: isCustomProfile),
          ),
          child: Card(
            radius: AppCorner.lg,
            enterActionsOnRight: true,
            key: key,
            onPressed: () => _handleSelect(ref),
            isSelected: inUse,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 4,
                  children: [
                    Expanded(child: proxyNameText),
                    if (pinned)
                      SelectionBadge(glyph: Glyphs.pin, tonal: !inUse)
                    else if (inUse)
                      const SelectionBadge(),
                  ],
                ),
                const SizedBox(height: 8),
                details,
                _NodeQualityBar(proxyName: proxy.name),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _NodeQualityBar extends ConsumerWidget {
  const _NodeQualityBar({required this.proxyName});

  final String proxyName;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final check = ref.watch(nodeReportsProvider.select((s) => s[proxyName]));
    if (check == null) return const SizedBox.shrink();
    final source = ref.watch(
      appSettingProvider.select((s) => s.outboundReportSource),
    );
    final l = context.appLocalizations;
    final colors = context.colorScheme;
    final isIpnet = source == OutboundReportSource.ipnet;
    final content = isIpnet
        ? _ipnetBarContent(context, l, colors, check)
        : _proxyCheckBarContent(context, l, colors, check);
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: check.ip == null
          ? null
          : () => showIpQualitySheet(
              context,
              ip: check.ip!,
              proxyName: proxyName,
            ),
      child: Tooltip(
        message: content.tooltip,
        child: Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Row(
            children: [
              if (content.segments > 0 && content.color != null) ...[
                _MiniMeter(
                  filled: content.segments,
                  color: content.color!,
                  trackColor: colors.onSurface.opacity12,
                ),
                const SizedBox(width: 5),
              ],
              Expanded(
                child: Text(
                  content.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyle.caption2
                      .of(context, emphasized: content.emphasized)
                      .toTabular
                      .copyWith(
                        color: content.color ?? colors.onSurfaceVariant,
                      ),
                ),
              ),
              if (content.dots.isNotEmpty) ...[
                const SizedBox(width: 4),
                for (final dot in content.dots) ...[
                  DecoratedBox(
                    decoration: ShapeDecoration(
                      color: dot,
                      shape: AppShape.circle,
                    ),
                    child: const SizedBox.square(dimension: 5),
                  ),
                  const SizedBox(width: 3),
                ],
              ],
            ],
          ),
        ),
      ),
    );
  }

  _QualityBarData _proxyCheckBarContent(
    BuildContext context,
    AppLocalizations l,
    ColorScheme colors,
    NodeReport check,
  ) {
    final report = check.report;
    if (report == null) {
      final text = check.loading ? l.loading : l.pcUnavailable;
      return (
        label: text,
        tooltip: text,
        color: colors.onSurfaceVariant,
        segments: 0,
        emphasized: false,
        dots: const <Color>[],
      );
    }
    final risk = report.risk;
    final label =
        '${risk == null ? l.unknown : l.ipRiskShort(risk)} · ${detectionSummary(report, l)}';
    return (
      label: label,
      tooltip: label,
      color: riskColor(context, risk),
      segments: risk == null ? 0 : ((risk + 19) ~/ 20).clamp(1, 5),
      emphasized: true,
      dots: const <Color>[],
    );
  }

  _QualityBarData _ipnetBarContent(
    BuildContext context,
    AppLocalizations l,
    ColorScheme colors,
    NodeReport check,
  ) {
    final report = check.ipnet;
    if (report == null) {
      final text = check.loading ? l.loading : l.pcUnavailable;
      return (
        label: text,
        tooltip: text,
        color: colors.onSurfaceVariant,
        segments: 0,
        emphasized: false,
        dots: const <Color>[],
      );
    }
    final score = report.score;
    final typeText = ipnetTypeShort(l, report.type);
    final parts = <String>[
      if (score != null) '$score' else l.unknown,
      if (report.isNative == true) l.ipnetNativeShort,
      if (typeText.isNotEmpty) typeText,
    ];
    final tooltipParts = <String>[
      if (score != null) l.ipnetScoreShort(score),
      if (report.isNative == true) l.ipnetNative,
      if (typeText.isNotEmpty) typeText,
      if (report.claude != null) 'Claude: ${report.claude!.verdict}',
      if (report.gpt != null) 'GPT: ${report.gpt!.verdict}',
    ];
    Color dotOf(String verdict) => switch (verdict) {
      'ok' => colors.success,
      'risky' => colors.warning,
      'blocked' => colors.error,
      _ => colors.onSurfaceVariant,
    };
    final dots = <Color>[
      if (report.claude != null) dotOf(report.claude!.verdict),
      if (report.gpt != null) dotOf(report.gpt!.verdict),
    ];
    return (
      label: parts.join(' · '),
      tooltip: tooltipParts.join(' · '),
      color: ipnetScoreColor(context, score),
      segments: score == null ? 0 : ((score + 19) ~/ 20).clamp(1, 5),
      emphasized: true,
      dots: dots,
    );
  }
}

typedef _QualityBarData = ({
  String label,
  String tooltip,
  Color? color,
  int segments,
  bool emphasized,
  List<Color> dots,
});

class _MiniMeter extends StatelessWidget {
  const _MiniMeter({
    required this.filled,
    required this.color,
    required this.trackColor,
  });

  final int filled;
  final Color color;
  final Color trackColor;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 24,
      child: Row(
        children: [
          for (var i = 0; i < 5; i++)
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(right: 1),
                child: DecoratedBox(
                  decoration: ShapeDecoration(
                    color: i < filled ? color : trackColor,
                    shape: AppShape.xs,
                  ),
                  child: const SizedBox(height: 5),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _ProxyDesc extends ConsumerWidget {
  const _ProxyDesc({required this.proxy, required this.style});

  final Proxy proxy;
  final TextStyle style;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isGroup = GroupType.values.any((type) => type.name == proxy.type);
    final nodeName = isGroup
        ? ref.watch(
            realSelectedProxyStateProvider(
              proxy.name,
            ).select((state) => state.proxyName),
          )
        : proxy.name;
    return EmojiText(
      nodeName == proxy.name ? proxy.type : '${proxy.type}($nodeName)',
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: style,
    );
  }
}

class _DelayText extends ConsumerStatefulWidget {
  const _DelayText({
    required this.proxy,
    required this.testUrl,
    required this.alignment,
  });

  final Proxy proxy;
  final String? testUrl;
  final Alignment alignment;

  @override
  ConsumerState<_DelayText> createState() => _DelayTextState();
}

class _DelayTextState extends ConsumerState<_DelayText> {
  final FocusNode _focusNode = SkipTraversalFocusNode();
  bool _isFocused = false;

  @override
  void initState() {
    super.initState();
    _focusNode.addListener(_handleFocusChange);
  }

  @override
  void dispose() {
    _focusNode.removeListener(_handleFocusChange);
    _focusNode.dispose();
    super.dispose();
  }

  void _handleFocusChange() {
    final isFocused = _focusNode.hasPrimaryFocus;
    if (isFocused == _isFocused) {
      return;
    }
    setState(() {
      _isFocused = isFocused;
    });
  }

  void _handleTestCurrentDelay() {
    ref
        .read(proxiesActionProvider.notifier)
        .proxyDelayTest(widget.proxy, widget.testUrl);
  }

  Widget _withFocusRing(BuildContext context, Widget child) {
    if (!_isFocused) {
      return child;
    }
    return Stack(
      clipBehavior: Clip.none,
      children: [
        child,
        Positioned(
          top: -2,
          right: -3,
          bottom: -2,
          left: -3,
          child: IgnorePointer(
            child: DecoratedBox(
              decoration: ShapeDecoration(
                shape: AppShape.xs.copyWith(
                  side: focusRingSide(context.colorScheme),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final slot = globalState.measure.textHeight(AppTextStyle.footnote);
    final delay = ref.watch(
      delayProvider(proxyName: widget.proxy.name, testUrl: widget.testUrl),
    );
    final phase = ref.watch(
      delayTestPhaseProvider(
        proxyName: widget.proxy.name,
        testUrl: widget.testUrl,
      ),
    );
    return Actions(
      actions: {
        ActivateIntent: CallbackAction<ActivateIntent>(
          onInvoke: (_) {
            _handleTestCurrentDelay();
            return null;
          },
        ),
      },
      child: Focus(
        focusNode: _focusNode,
        child: SizedBox(
          height: slot,
          child: FadeBox(
            alignment: widget.alignment,
            child: phase != null || delay == null
                ? SizedBox(
                    height: slot,
                    width: slot,
                    child: _withFocusRing(context, switch (phase) {
                      DelayTestPhase.running => ActivityIndicator(size: slot),
                      DelayTestPhase.queued => GlyphIcon(
                        AppGlyphs.clock,
                        size: slot,
                        color: context.colorScheme.onSurfaceVariant.opacity38,
                      ),
                      null => HoverTooltip(
                        message: context.appLocalizations.delayTest,
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: _handleTestCurrentDelay,
                          child: GlyphIcon(AppGlyphs.bolt, size: slot),
                        ),
                      ),
                    }),
                  )
                : GestureDetector(
                    onTap: _handleTestCurrentDelay,
                    child: _withFocusRing(
                      context,
                      Text(
                        delay > 0
                            ? '$delay ms'
                            : delayFailureText(delay, context.appLocalizations),
                        maxLines: 1,
                        style: AppTextStyle.caption2
                            .of(context, emphasized: true)
                            .copyWith(
                              overflow: TextOverflow.ellipsis,
                              color: context.colorScheme.delayColor(delay),
                            ),
                      ),
                    ),
                  ),
          ),
        ),
      ),
    );
  }
}
