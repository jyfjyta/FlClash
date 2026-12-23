import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/ui/icons/icons.dart';
import 'package:fl_clash/widgets/widgets.dart';
import 'package:flutter/widgets.dart';

class GroupActions extends StatelessWidget {
  const GroupActions({
    super.key,
    required this.isExpand,
    required this.unfold,
    required this.isDelayTesting,
    required this.isSortedByResult,
    required this.groupType,
    required this.onScrollToSelected,
    required this.onDelayTest,
    required this.onToggleResultSort,
    required this.onToggle,
  });

  final bool isExpand;
  final Animation<double> unfold;
  final bool isDelayTesting;
  final bool isSortedByResult;
  final String groupType;
  final VoidCallback onScrollToSelected;
  final VoidCallback onDelayTest;
  final VoidCallback onToggleResultSort;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final l = context.appLocalizations;
    return TonalButtonTheme(
      size: TonalButtonSize.compact,
      child: Row(
        children: [
          if (isExpand)
            TonalButtonGroup(
              size: TonalButtonSize.compact,
              children: [
                IconButton(
                  tooltip: l.scrollToSelected,
                  onPressed: onScrollToSelected,
                  iconSize: 19,
                  icon: const GlyphIcon(AppGlyphs.locate),
                ),
                IconButton(
                  tooltip: l.delayTest,
                  onPressed: isDelayTesting ? null : onDelayTest,
                  icon: isDelayTesting
                      ? const ActivityIndicator(size: 24)
                      : const GlyphIcon(AppGlyphs.bolt),
                ),
                IconButton(
                  tooltip: isSortedByResult
                      ? l.cancelSortByTestResult
                      : l.sortByTestResult,
                  onPressed: onToggleResultSort,
                  iconSize: 19,
                  icon: GlyphIcon(
                    AppGlyphs.sort,
                    color: isSortedByResult
                        ? context.colorScheme.primary
                        : null,
                  ),
                ),
              ],
            )
          else
            Text(
              groupType,
              style: AppTextStyle.caption1
                  .of(context, emphasized: true)
                  .toLight,
            ),
          const SizedBox(width: 6),
          ElasticPress(
            child: IconButton(
              tooltip: isExpand ? l.showLess : l.showMore,
              onPressed: onToggle,
              icon: RotationTransition(
                turns: unfold.drive(UnfoldMotion.chevronTurns),
                child: const GlyphIcon(Glyphs.caretDown, fill: 1),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
