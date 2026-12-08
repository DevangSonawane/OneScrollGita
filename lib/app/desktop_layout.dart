import 'package:flutter/widgets.dart';

import '../core/design/tokens.dart';
import '../core/utils/apple_platform.dart';

/// The Mac app (PRD_v18) lays pages out for a desktop window, with AppKit's
/// own sidebar and toolbar. Phones and tablets keep their layouts.
bool useSidebar(BuildContext context) => isMacOS;

/// Tab pages with their own desktop layout (PRD_v18 section 3). Every other
/// page keeps its phone layout at a reading width, centred.
const desktopRootPaths = {'/home', '/profile', '/listen'};

/// Pages that open over the whole window on the Mac (search, player,
/// paywall, first launch...): the phone layout at a reading width, centred
/// on the page colour, so it never stretches across a wide window.
class MacPageFrame extends StatelessWidget {
  const MacPageFrame({
    super.key,
    required this.child,
    this.maxWidth = DesktopMetrics.pageFrameWidth,
  });

  final Widget child;
  final double maxWidth;

  @override
  Widget build(BuildContext context) {
    if (!isMacOS) return child;
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth <= maxWidth) return child;
        final media = MediaQuery.of(context);
        return ColoredBox(
          color: AppColors.of(context).bg,
          child: Center(
            child: SizedBox(
              width: maxWidth,
              child: MediaQuery(
                data: media.copyWith(
                  size: Size(maxWidth, constraints.maxHeight),
                ),
                child: child,
              ),
            ),
          ),
        );
      },
    );
  }
}

/// A desktop tab page's content: at most [DesktopMetrics.pageMaxWidth]
/// wide, centred, with the desktop side padding.
class DesktopPage extends StatelessWidget {
  const DesktopPage({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Center(
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: DesktopMetrics.pageMaxWidth),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: DesktopMetrics.pagePadding,
        ),
        child: child,
      ),
    ),
  );
}
