import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'glass.dart';
import 'motion.dart';
import 'native_glass.dart';
import 'tokens.dart';
import 'typography.dart';

/// Smaller pill buttons for secondary actions (Home). The tap area stays
/// 48 dp through Material's padded tap target.
ButtonStyle compactButtonStyle(BuildContext context, {bool filled = true}) {
  final c = AppColors.of(context);
  final style = ButtonStyle(
    minimumSize: const WidgetStatePropertyAll(Size(0, 40)),
    padding: const WidgetStatePropertyAll(
      EdgeInsets.symmetric(horizontal: Space.s16),
    ),
    visualDensity: VisualDensity.compact,
    textStyle: WidgetStatePropertyAll(UiStyles(c).label(size: 14)),
    tapTargetSize: MaterialTapTargetSize.padded,
  );
  return filled
      ? FilledButton.styleFrom(
          backgroundColor: c.accentSoft,
          foregroundColor: c.accentText,
          shape: const StadiumBorder(),
        ).merge(style)
      : TextButton.styleFrom(foregroundColor: c.accentText).merge(style);
}

/// The heading at the top of a tab (Home "Hi, Devang", Listen "Shravan",
/// Profile "Your library"): the same size, spacing and alignment on each.
class TabHeading extends StatelessWidget {
  const TabHeading({super.key, required this.title, this.subtitle});

  final String title;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final ui = UiStyles(c);
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        Space.readingSide,
        Space.s16,
        Space.readingSide,
        0,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Semantics(
            header: true,
            child: Text(
              title,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: ui.title.copyWith(fontSize: TitleSizes.tab),
            ),
          ),
          if (subtitle != null) ...[
            const SizedBox(height: Space.s4),
            Text(subtitle!, style: ui.body(size: TitleSizes.tabSubtitle)),
          ],
        ],
      ),
    );
  }
}

/// "Bhagavad-gita 2.47".
class ReferenceChip extends StatelessWidget {
  const ReferenceChip({super.key, required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: Space.s12,
        vertical: Space.s4 + 2,
      ),
      decoration: BoxDecoration(
        color: c.surfaceSoft,
        borderRadius: BorderRadius.circular(Radii.chip),
      ),
      child: Text(label, style: UiStyles(c).reference),
    );
  }
}

/// Plain, consistent Lucide back affordance for app bars and page headers.
class LucideBackButton extends StatelessWidget {
  const LucideBackButton({super.key, required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: 'Back',
    onPressed: onPressed,
    icon: const Icon(LucideIcons.chevron_left, size: 22),
  );
}

/// Small spaced uppercase-free section label ("TODAY'S VERSE", "READING").
class SectionHeader extends StatelessWidget {
  const SectionHeader(this.text, {super.key, this.padding});

  final String text;
  final EdgeInsets? padding;

  @override
  Widget build(BuildContext context) => Padding(
    padding:
        padding ??
        const EdgeInsets.fromLTRB(
          Space.readingSide,
          Space.s32,
          Space.readingSide,
          Space.s8,
        ),
    child: Semantics(
      header: true,
      child: Text(text, style: UiStyles(AppColors.of(context)).overline),
    ),
  );
}

class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.sentence,
    required this.buttonLabel,
    required this.onPressed,
  });

  final IconData icon;
  final String title;
  final String sentence;
  final String buttonLabel;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final ui = UiStyles(c);
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(Space.s32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ExcludeSemantics(
              child: Container(
                width: 72,
                height: 72,
                decoration: BoxDecoration(
                  color: c.accentSoft,
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, size: IconSizes.large, color: c.accentText),
              ),
            ),
            const SizedBox(height: Space.s24),
            Text(title, style: ui.emptyTitle, textAlign: TextAlign.center),
            const SizedBox(height: Space.s8),
            Text(sentence, style: ui.body(), textAlign: TextAlign.center),
            const SizedBox(height: Space.s24),
            TextButton(onPressed: onPressed, child: Text(buttonLabel)),
          ],
        ),
      ),
    );
  }
}

/// A grouped settings row with hairline divider below.
class SettingsRow extends StatelessWidget {
  const SettingsRow({
    super.key,
    required this.title,
    this.subtitle,
    this.trailing,
    this.onTap,
    this.destructive = false,
    this.showChevron,
    this.divider = true,
    this.below,
  });

  final String title;
  final String? subtitle;
  final Widget? trailing;
  final VoidCallback? onTap;
  final bool destructive;
  final bool? showChevron;
  final bool divider;

  /// Content shown under the title row (segmented choices, sliders).
  final Widget? below;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final ui = UiStyles(c);
    final chevron = showChevron ?? (onTap != null && !destructive);
    final row = Padding(
      // Compact rows (PRD_v6 section 6); the tap target stays 48 dp.
      padding: const EdgeInsets.symmetric(
        horizontal: Space.readingSide,
        vertical: Space.s8,
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: Touch.minTarget - 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: ui.label(
                          size: 15,
                          color: destructive ? c.danger : c.textPrimary,
                        ),
                      ),
                      if (subtitle != null) ...[
                        const SizedBox(height: 2),
                        Text(subtitle!, style: ui.body(size: 12.5)),
                      ],
                    ],
                  ),
                ),
                ?trailing,
                if (chevron)
                  Padding(
                    padding: const EdgeInsets.only(left: Space.s4),
                    child: Icon(
                      LucideIcons.chevron_right,
                      color: c.textTertiary,
                      size: IconSizes.regular,
                    ),
                  ),
              ],
            ),
            if (below != null) ...[const SizedBox(height: Space.s12), below!],
          ],
        ),
      ),
    );
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        onTap == null
            ? row
            : InkWell(
                onTap: onTap,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: Touch.minTarget),
                  child: row,
                ),
              ),
        if (divider)
          const Padding(
            padding: EdgeInsets.only(left: Space.readingSide),
            child: Divider(),
          ),
      ],
    );
  }
}

/// An on/off toggle. On iOS 26+ it is Apple's UISwitch with its Liquid
/// Glass thumb (docs/PRD_v7.md section 4e); elsewhere the Flutter switch.
class AppSwitch extends ConsumerWidget {
  const AppSwitch({
    super.key,
    required this.value,
    required this.onChanged,
    required this.label,
  });

  final bool value;

  /// Null disables the switch.
  final ValueChanged<bool>? onChanged;

  /// What the switch turns on or off, for screen readers.
  final String label;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!useNativeGlass(context, ref)) {
      return Switch(value: value, onChanged: onChanged);
    }
    return Semantics(
      toggled: value,
      enabled: onChanged != null,
      label: label,
      child: NativePlatformView(
        viewType: 'native_switch',
        size: const Size(SwitchMetrics.width, Touch.minTarget),
        sizeFromNative: (width: true, height: false),
        params: {'value': value, 'enabled': onChanged != null, 'label': label},
        onEvent: (method, args) {
          if (method == 'toggle' && args is bool && args != value) {
            onChanged?.call(args);
          }
        },
      ),
    );
  }
}

class Choice<T> {
  const Choice(this.value, this.label, {this.semanticLabel});
  final T value;
  final String label;
  final String? semanticLabel;
}

/// Segmented control for language and theme.
class SegmentedChoice<T> extends StatefulWidget {
  const SegmentedChoice({
    super.key,
    required this.choices,
    required this.value,
    required this.onChanged,
    this.compact = false,
    this.onSurface = false,
  });

  final List<Choice<T>> choices;
  final T value;
  final ValueChanged<T> onChanged;

  /// Small version used inside floating pills (EN | हि).
  final bool compact;

  /// Transparent track (when placed on glass).
  final bool onSurface;

  @override
  State<SegmentedChoice<T>> createState() => _SegmentedChoiceState<T>();
}

class _SegmentedChoiceState<T> extends State<SegmentedChoice<T>>
    with SingleTickerProviderStateMixin {
  late final AnimationController _position = AnimationController.unbounded(
    vsync: this,
    value: _selectedIndex.toDouble(),
  );

  static final _spring = SpringDescription.withDampingRatio(
    mass: 1,
    stiffness: 320,
    ratio: 0.78,
  );

  int get _selectedIndex {
    final index = widget.choices.indexWhere(
      (choice) => choice.value == widget.value,
    );
    return index < 0 ? 0 : index;
  }

  @override
  void didUpdateWidget(covariant SegmentedChoice<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    final oldIndex = oldWidget.choices.indexWhere(
      (choice) => choice.value == oldWidget.value,
    );
    if (_selectedIndex != (oldIndex < 0 ? 0 : oldIndex)) {
      final motion = Motion.of(context);
      if (motion.reduced) {
        _position.animateTo(
          _selectedIndex.toDouble(),
          duration: AppDurations.fast,
          curve: AppCurves.standard,
        );
      } else {
        _position.animateWith(
          SpringSimulation(
            _spring,
            _position.value,
            _selectedIndex.toDouble(),
            0,
          ),
        );
      }
    }
  }

  @override
  void dispose() {
    _position.dispose();
    super.dispose();
  }

  /// iOS 26+: Apple's UISegmentedControl; compact ones in a glass capsule
  /// (docs/PRD_v7.md section 4e).
  Widget _native(BuildContext context) {
    final choices = widget.choices;
    final label = choices.map((c) => c.semanticLabel ?? c.label).join(', ');
    final params = {
      'labels': [for (final c in choices) c.label],
      'selected': _selectedIndex,
      'compact': widget.compact,
      'label': label,
    };
    void onEvent(String method, Object? args) {
      if (method != 'select' || args is! int) return;
      if (args < 0 || args >= choices.length) return;
      final value = choices[args].value;
      if (value != widget.value) widget.onChanged(value);
    }

    if (widget.compact) {
      return NativePlatformView(
        viewType: 'native_segmented',
        size: Size(choices.length * 52.0, Touch.pillHeight),
        sizeFromNative: (width: true, height: true),
        params: params,
        onEvent: onEvent,
      );
    }
    return LayoutBuilder(
      builder: (context, box) => NativePlatformView(
        viewType: 'native_segmented',
        size: Size(box.maxWidth, Touch.minTarget),
        params: params,
        onEvent: onEvent,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Inside another glass control (the reader bar) the Flutter one stays.
    if (!widget.onSurface) {
      return Consumer(
        builder: (context, ref, _) =>
            useNativeGlass(context, ref) ? _native(context) : _flutter(context),
      );
    }
    return _flutter(context);
  }

  Widget _flutter(BuildContext context) {
    final c = AppColors.of(context);
    final ui = UiStyles(c);
    final height = widget.compact ? 36.0 : Touch.minTarget;
    return SizedBox(
      width: widget.compact ? widget.choices.length * 52.0 : double.infinity,
      height: height,
      child: Container(
        padding: const EdgeInsets.all(3),
        decoration: BoxDecoration(
          color: widget.onSurface ? Colors.transparent : c.surfaceSoft,
          borderRadius: BorderRadius.circular(Radii.pill),
        ),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final tabWidth = constraints.maxWidth / widget.choices.length;
            return Stack(
              children: [
                Positioned(
                  left: 0,
                  top: 0,
                  width: tabWidth,
                  height: height - 6,
                  child: AnimatedBuilder(
                    animation: _position,
                    child: RepaintBoundary(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: widget.onSurface ? c.accentSoft : c.surface,
                          borderRadius: BorderRadius.circular(Radii.pill),
                          boxShadow: widget.onSurface
                              ? [
                                  BoxShadow(
                                    color: c.shadow,
                                    blurRadius: 3,
                                    offset: const Offset(0, 1),
                                  ),
                                ]
                              : [
                                  BoxShadow(
                                    color: c.shadow,
                                    blurRadius: 4,
                                    offset: const Offset(0, 1),
                                  ),
                                ],
                        ),
                      ),
                    ),
                    builder: (context, child) => Transform.translate(
                      offset: Offset(_position.value * tabWidth, 0),
                      child: child,
                    ),
                  ),
                ),
                Row(
                  children: [
                    for (final choice in widget.choices)
                      Expanded(
                        child: Semantics(
                          selected: choice.value == widget.value,
                          button: true,
                          label: choice.semanticLabel ?? choice.label,
                          excludeSemantics: true,
                          child: Pressable(
                            button: false,
                            onTap: () => widget.onChanged(choice.value),
                            child: SizedBox(
                              height: height - 6,
                              child: Center(
                                child: Text(
                                  choice.label,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: ui.label(
                                    size: widget.compact ? 13 : 14,
                                    color: choice.value == widget.value
                                        ? (widget.compact
                                              ? c.accentText
                                              : c.textPrimary)
                                        : c.textSecondary,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

/// Confirmation dialog. Returns true when the user confirms.
Future<bool> showConfirmDialog(
  BuildContext context, {
  required String title,
  required String message,
  required String confirmLabel,
  bool destructive = false,
}) async {
  final c = AppColors.of(context);
  final result = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(title),
      content: Text(message),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          style: TextButton.styleFrom(foregroundColor: c.textSecondary),
          child: const Text('Cancel'),
        ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(true),
          style: destructive
              ? TextButton.styleFrom(foregroundColor: c.danger)
              : null,
          child: Text(confirmLabel),
        ),
      ],
    ),
  );
  return result ?? false;
}

/// Bottom sheet with a glass grabber header and a solid list body.
Future<T?> showAppBottomSheet<T>(
  BuildContext context, {
  required String title,
  required Widget Function(BuildContext context, ScrollController controller)
  builder,
  double initialSize = 0.85,
  double maxSize = 0.85,
  bool nativeGlass = false,
}) {
  final motion = Motion.of(context);
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    useRootNavigator: true,
    // iOS 26 glass (PRD_v14 section 9): the sheet draws its own panel.
    backgroundColor: nativeGlass ? Colors.transparent : null,
    elevation: nativeGlass ? 0 : null,
    shape: nativeGlass ? const RoundedRectangleBorder() : null,
    barrierColor: nativeGlass ? GlassSheetMetrics.scrim : null,
    sheetAnimationStyle: AnimationStyle(
      duration: motion.sheet,
      reverseDuration: AppDurations.base,
      curve: AppCurves.standard,
    ),
    builder: (context) => DraggableScrollableSheet(
      expand: false,
      initialChildSize: initialSize,
      maxChildSize: maxSize,
      minChildSize: 0.25,
      snap: true,
      builder: (context, controller) {
        final c = AppColors.of(context);
        final handle = SizedBox(
          width: 40,
          height: 5,
          child: ColoredBox(color: c.hairline),
        );
        final column = Column(
          children: [
            if (nativeGlass)
              // One glass surface only: the handle is plain on the panel.
              Padding(
                padding: const EdgeInsets.only(top: Space.s8),
                child: ExcludeSemantics(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(Radii.pill),
                    child: handle,
                  ),
                ),
              )
            else
              GlassLayer(
                strength: GlassStrength.light,
                child: Padding(
                  padding: const EdgeInsets.only(top: Space.s8),
                  child: ExcludeSemantics(
                    child: GlassShape(
                      radius: 3,
                      shadow: false,
                      child: handle,
                    ),
                  ),
                ),
              ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                Space.readingSide,
                Space.s16,
                Space.readingSide,
                Space.s8,
              ),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Semantics(
                  header: true,
                  child: Text(title, style: UiStyles(c).emptyTitle),
                ),
              ),
            ),
            Expanded(child: builder(context, controller)),
          ],
        );
        if (!nativeGlass) return column;
        return Padding(
          padding: const EdgeInsets.fromLTRB(
            GlassSheetMetrics.inset,
            0,
            GlassSheetMetrics.inset,
            GlassSheetMetrics.inset,
          ),
          child: Stack(
            children: [
              const Positioned.fill(child: _GlassSheetPanel()),
              MediaQuery.removePadding(
                context: context,
                removeBottom: true,
                child: column,
              ),
            ],
          ),
        );
      },
    ),
  );
}

/// The native glass behind a glass sheet (`NativeGlassPanelView`). Takes no
/// touches, so dragging anywhere on the sheet still moves it.
class _GlassSheetPanel extends StatelessWidget {
  const _GlassSheetPanel();

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final g = GlassTokens.of(context);
    return IgnorePointer(
      child: LayoutBuilder(
        builder: (context, box) => NativePlatformView(
          viewType: 'native_glass_panel',
          params: {
            'radius': Radii.sheet,
            'fill': c.surface.withValues(alpha: g.lightTintOpacity).toARGB32(),
          },
          onEvent: (_, _) {},
          size: box.biggest,
        ),
      ),
    );
  }
}

/// Row used by Favourites, Bookmarks and History.
class VerseListTile extends StatelessWidget {
  const VerseListTile({
    super.key,
    required this.reference,
    required this.chapterTitle,
    required this.preview,
    required this.onTap,
    this.onLongPress,
    this.previewLocale,
    this.highlightPreview = false,
    this.compact = false,
  });

  final String reference;
  final String chapterTitle;
  final String preview;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;
  final Locale? previewLocale;

  /// [preview] marks matches with \u0001 ... \u0002 (search snippets).
  final bool highlightPreview;

  /// Denser layout for result-heavy views such as Search.
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final ui = UiStyles(c);
    return InkWell(
      onTap: onTap,
      onLongPress: onLongPress,
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: Space.readingSide,
          vertical: compact ? Space.s8 : Space.s16,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(
                  reference,
                  style: ui.label(size: compact ? 14 : 15, color: c.accentText),
                ),
                const SizedBox(width: Space.s8),
                Expanded(
                  child: Text(
                    chapterTitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: ui.body(size: 13),
                  ),
                ),
              ],
            ),
            const SizedBox(height: Space.s4),
            Text.rich(
              highlightPreview
                  ? _highlighted(preview, c)
                  : TextSpan(text: preview),
              maxLines: highlightPreview && !compact ? 3 : 2,
              overflow: TextOverflow.ellipsis,
              locale: previewLocale,
              style: ui.body(color: c.textPrimary, size: compact ? 14 : 15),
            ),
          ],
        ),
      ),
    );
  }
}

TextSpan _highlighted(String text, AppColors c) {
  final spans = <TextSpan>[];
  final parts = text.split('\u0001');
  for (var i = 0; i < parts.length; i++) {
    if (i == 0) {
      spans.add(TextSpan(text: parts[i]));
      continue;
    }
    final end = parts[i].indexOf('\u0002');
    final hit = end < 0 ? parts[i] : parts[i].substring(0, end);
    spans.add(
      TextSpan(
        text: hit,
        style: TextStyle(
          color: c.accentText,
          backgroundColor: c.accentSoft,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
    if (end >= 0) spans.add(TextSpan(text: parts[i].substring(end + 1)));
  }
  return TextSpan(children: spans);
}
