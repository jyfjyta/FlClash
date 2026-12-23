import 'package:fl_clash/enum/enum.dart';
import 'package:fl_clash/providers/config.dart';
import 'package:fl_clash/widgets/widgets.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class OutboundSourceSwitch extends ConsumerWidget {
  const OutboundSourceSwitch({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final source = ref.watch(
      appSettingProvider.select((state) => state.outboundReportSource),
    );
    final colors = context.colorScheme;
    return DecoratedBox(
      decoration: ShapeDecoration(
        color: context.raisedSurfaceLevel.colorOf(colors),
        shape: AppShape.full,
      ),
      child: SizedBox(
        height: 34,
        child: Padding(
          padding: const EdgeInsets.all(3),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _Segment(
                label: 'ProxyCheck',
                selected: source == OutboundReportSource.proxyCheck,
                onTap: () => ref
                    .read(appSettingProvider.notifier)
                    .update(
                      (state) => state.copyWith(
                        outboundReportSource: OutboundReportSource.proxyCheck,
                      ),
                    ),
              ),
              _Segment(
                label: 'IPNet',
                selected: source == OutboundReportSource.ipnet,
                onTap: () => ref
                    .read(appSettingProvider.notifier)
                    .update(
                      (state) => state.copyWith(
                        outboundReportSource: OutboundReportSource.ipnet,
                      ),
                    ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Segment extends StatelessWidget {
  const _Segment({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colorScheme;
    return PressRegion(
      onTap: onTap,
      shape: AppShape.full,
      child: AnimatedContainer(
        duration: context.motionDuration(const Duration(milliseconds: 180)),
        curve: Curves.easeOutCubic,
        padding: const EdgeInsets.symmetric(horizontal: 10),
        alignment: Alignment.center,
        decoration: ShapeDecoration(
          color: selected ? colors.primary : const Color(0x00000000),
          shape: AppShape.full,
        ),
        child: Text(
          label,
          maxLines: 1,
          style: AppTextStyle.caption1
              .of(context, emphasized: selected)
              .copyWith(
                color: selected ? colors.onPrimary : colors.onSurfaceVariant,
              ),
        ),
      ),
    );
  }
}
