import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../application/audio_providers.dart';
import '../../application/core_providers.dart';
import '../../application/premium_providers.dart';
import '../../application/scripture_providers.dart';
import '../../application/search_providers.dart';
import '../../core/design/glass_nav_bar.dart';
import '../../core/design/native_glass.dart';
import '../../core/design/tokens.dart';
import '../../core/design/typography.dart';
import '../../domain/audio/audio.dart';
import '../../domain/models/written_content.dart';
import '../../domain/shravan.dart';
import '../common/common_widgets.dart';
import '../premium/paywall_screen.dart';
import 'listen_widgets.dart';

// "Listen what you feel" (owner, 2026-11-30): each feeling is a playlist of
// the shlokas its situation-search theme lists (assets/search/themes.json,
// chosen from the dataset text; reviewed:false). Chapter 1's shlokas are
// free to hear; the rest need Shravan.

/// The owner's feeling pictures (from assets/Listen, made smaller), in the
/// order the Listen row shows them.
const Map<String, String> feelingArt = {
  'peace': 'assets/feeling_art/peace.jpg',
  'stress': 'assets/feeling_art/stress.jpg',
  'confusion': 'assets/feeling_art/confusion.jpg',
  'anger': 'assets/feeling_art/anger.jpg',
  'motivation': 'assets/feeling_art/motivation.jpg',
};

/// Feelings with a picture first (in [feelingArt]'s order), then the rest
/// in the themes file's order.
List<SearchTheme> orderedFeelings(List<SearchTheme> themes) {
  final byId = {for (final t in themes) t.id: t};
  return [
    for (final id in feelingArt.keys) ?byId[id],
    for (final t in themes)
      if (!feelingArt.containsKey(t.id)) t,
  ];
}

/// The playlist a feeling plays.
AudioPlaylist feelingPlaylist(SearchTheme t, String lang) =>
    AudioPlaylist(id: t.id, title: t.title.of(lang), verseIds: t.verseIds);

/// A feeling's two colours (steady for each feeling).
List<Color> feelingColors(String themeId) =>
    ListenArtColors.gradients[themeId.codeUnits.fold(0, (a, b) => a + b) %
        ListenArtColors.gradients.length];

void openFeeling(BuildContext context, String themeId) =>
    context.push('/listen/feeling/$themeId');

/// The feeling's square cover: the owner's picture, or for feelings without
/// one, its name on warm colours.
class FeelingCover extends StatelessWidget {
  const FeelingCover({
    super.key,
    required this.themeId,
    required this.title,
    this.titleSize = ListenMetrics.feelingTitle,
  });

  final String themeId;
  final String title;
  final double titleSize;

  @override
  Widget build(BuildContext context) {
    final art = feelingArt[themeId];
    final colors = feelingColors(themeId);
    final dpr = MediaQuery.devicePixelRatioOf(context);
    return ExcludeSemantics(
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.bottomLeft,
            end: Alignment.topRight,
            colors: colors,
          ),
        ),
        child: art != null
            ? LayoutBuilder(
                builder: (context, box) => Image.asset(
                  art,
                  fit: BoxFit.cover,
                  width: double.infinity,
                  height: double.infinity,
                  cacheWidth: box.maxWidth.isFinite
                      ? (box.maxWidth * dpr).round()
                      : null,
                ),
              )
            : Center(
                child: Padding(
                  padding: const EdgeInsets.all(Space.s12),
                  child: Text(
                    title,
                    textAlign: TextAlign.center,
                    maxLines: 4,
                    overflow: TextOverflow.ellipsis,
                    style: ReadingStyles(AppColors.of(context), 1)
                        .translation('en')
                        .copyWith(
                          fontSize: titleSize,
                          height: 1.2,
                          fontWeight: FontWeight.w600,
                          color: ListenArtColors.onArt,
                        ),
                  ),
                ),
              ),
      ),
    );
  }
}

/// One feeling as a tile, the size of the old chapter tiles.
class FeelingTile extends StatelessWidget {
  const FeelingTile({
    super.key,
    required this.theme,
    required this.lang,
    this.width = ListenMetrics.tileWidth,
  });

  final SearchTheme theme;
  final String lang;
  final double? width;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final title = theme.title.of(lang);
    return Semantics(
      button: true,
      label: '$title. ${theme.verseIds.length} shlokas',
      excludeSemantics: true,
      child: SizedBox(
        width: width,
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(Radii.card),
            boxShadow: Elevation.soft(c),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(Radii.card),
            child: Stack(
              fit: StackFit.expand,
              children: [
                FeelingCover(themeId: theme.id, title: title),
                Material(
                  type: MaterialType.transparency,
                  child: InkWell(onTap: () => openFeeling(context, theme.id)),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The Listen screen's row: the feelings with pictures, swiped sideways.
class FeelingRow extends ConsumerWidget {
  const FeelingRow({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themes = ref.watch(themesProvider).value ?? const [];
    final lang = ref.watch(languageProvider);
    final shown = orderedFeelings(themes)
        .where((t) => feelingArt.containsKey(t.id))
        .toList();
    if (shown.isEmpty) return const SizedBox.shrink();
    return SizedBox(
      height: ListenMetrics.tileHeight,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: Space.readingSide),
        itemCount: shown.length,
        separatorBuilder: (_, _) => const SizedBox(width: Space.s12),
        itemBuilder: (context, i) => FeelingTile(theme: shown[i], lang: lang),
      ),
    );
  }
}

/// Every feeling ("See more") as a plain list of names, like a playlist's
/// rows. Tap one to open its playlist.
class FeelingsScreen extends ConsumerWidget {
  const FeelingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = AppColors.of(context);
    final ui = UiStyles(c);
    final lang = ref.watch(languageProvider);
    final themes = orderedFeelings(ref.watch(themesProvider).value ?? const []);
    return Scaffold(
      appBar: AppBar(title: const Text('Listen what you feel')),
      body: ListView.builder(
        padding: EdgeInsets.only(bottom: navBarInset(context) + Space.s16),
        itemCount: themes.length + 1,
        itemBuilder: (context, i) {
          if (i == 0) {
            return Padding(
              padding: const EdgeInsets.fromLTRB(
                Space.readingSide,
                Space.s8,
                Space.readingSide,
                Space.s8,
              ),
              child: Text(
                'Pick a feeling to hear the shlokas that speak to it.',
                style: ui.body(size: 14),
              ),
            );
          }
          final t = themes[i - 1];
          final title = t.title.of(lang);
          final count = t.verseIds.length;
          return ContentWidth(
            child: Semantics(
              button: true,
              label: '$title. $count shlokas',
              excludeSemantics: true,
              child: InkWell(
                onTap: () => openFeeling(context, t.id),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: Space.readingSide,
                  ),
                  child: Container(
                    constraints: const BoxConstraints(
                      minHeight: Touch.minTarget,
                    ),
                    padding: const EdgeInsets.symmetric(vertical: Space.s12),
                    decoration: BoxDecoration(
                      border: Border(bottom: BorderSide(color: c.hairline)),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                title,
                                style: chapterNameStyle(
                                  ui.label(size: PlayerMetrics.titleSize),
                                  lang,
                                ),
                              ),
                              Text(
                                '$count shlokas',
                                style: ui.body(
                                  size: PlayerMetrics.smallSubtitleSize,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Icon(
                          LucideIcons.chevron_right,
                          size: IconSizes.small,
                          color: c.textTertiary,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

/// A feeling's playlist: its cover, name and Play, then its shlokas.
/// Shlokas from chapters that need Shravan carry a lock.
class FeelingPlaylistScreen extends ConsumerWidget {
  const FeelingPlaylistScreen({super.key, required this.themeId});

  final String themeId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ui = UiStyles(AppColors.of(context));
    final lang = ref.watch(languageProvider);
    final themes = orderedFeelings(ref.watch(themesProvider).value ?? const []);
    final i = themes.indexWhere((t) => t.id == themeId);
    if (i < 0) {
      return Scaffold(
        appBar: AppBar(),
        body: Center(
          child: themes.isEmpty
              ? const CircularProgressIndicator()
              : Text('Feeling not found', style: ui.emptyTitle),
        ),
      );
    }
    final theme = themes[i];
    final playlist = feelingPlaylist(theme, lang);
    final audio = ref.read(audioControllerProvider.notifier);
    // Rebuild when Shravan or the verse being heard changes.
    ref.watch(shravanEntitlementProvider);
    final s = ref.watch(audioControllerProvider);
    final hereVerse = s.playlist?.id == theme.id ? s.track?.verseId : null;
    final locked = [for (final id in theme.verseIds) audio.verseLocked(id)];
    final openCount = locked.where((l) => !l).length;
    final colors = feelingColors(theme.id);

    Future<void> play({String? verseId}) async {
      if (verseId != null && audio.verseLocked(verseId) || openCount == 0) {
        await openShravanPaywall(context, reason: ListenFeature.recitation);
        return;
      }
      // The player opens at once and shows the load itself.
      if (hereVerse != null && verseId == null) {
        if (!s.playing) unawaited(audio.toggle());
      } else {
        unawaited(audio.playPlaylist(playlist, verseId: verseId));
      }
      openPlayer(context);
    }

    final meta = openCount == theme.verseIds.length
        ? 'Sanskrit, then its meaning'
        : '$openCount free · ${theme.verseIds.length - openCount} with Shravan';

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: colors.first,
        body: DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [colors.last, colors.first],
            ),
          ),
          child: DecoratedBox(
            decoration: const BoxDecoration(color: ListenArtColors.playerShade),
            child: MediaQuery.withClampedTextScaling(
              maxScaleFactor: ListenMetrics.maxTextScale,
              child: ListView(
                padding: EdgeInsets.only(
                  top: MediaQuery.paddingOf(context).top + Space.s8,
                  bottom: navBarInset(context) + Space.s16,
                ),
                children: [
                  ContentWidth(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (useNativeGlass(context, ref))
                          // Apple's iOS 26 bar: the back chevron in its
                          // Liquid Glass circle, dark over the artwork.
                          NativeNavBar(
                            dark: true,
                            onBack: () => context.canPop()
                                ? context.pop()
                                : context.go('/listen'),
                          )
                        else
                          Align(
                            alignment: Alignment.centerLeft,
                            child: Padding(
                              padding: const EdgeInsets.only(left: Space.s16),
                              child: _CircleButton(
                                label: 'Back',
                                onTap: () => context.canPop()
                                    ? context.pop()
                                    : context.go('/listen'),
                              ),
                            ),
                          ),
                        const SizedBox(height: Space.s8),
                        Center(
                          child: FractionallySizedBox(
                            widthFactor: ListenMetrics.playlistCoverShare,
                            child: AspectRatio(
                              aspectRatio: 1,
                              child: DecoratedBox(
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(
                                    PlayerMetrics.coverRadius,
                                  ),
                                  boxShadow: Elevation.soft(
                                    AppColors.of(context),
                                  ),
                                ),
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(
                                    PlayerMetrics.coverRadius,
                                  ),
                                  child: FeelingCover(
                                    themeId: theme.id,
                                    title: playlist.title,
                                    titleSize: ListenMetrics.feelingCoverTitle,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: Space.s24),
                        Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: Space.readingSide,
                          ),
                          child: Column(
                            children: [
                              Semantics(
                                header: true,
                                child: Text(
                                  playlist.title,
                                  textAlign: TextAlign.center,
                                  style: ui
                                      .label(
                                        size: ListenMetrics.playlistTitle,
                                        color: ListenArtColors.onArt,
                                      )
                                      .copyWith(fontWeight: FontWeight.w700),
                                ),
                              ),
                              const SizedBox(height: Space.s4),
                              Text(
                                'Bhagavad-gītā · '
                                '${theme.verseIds.length} shlokas',
                                textAlign: TextAlign.center,
                                style: ui.label(
                                  size: PlayerMetrics.titleSize,
                                  color: ListenArtColors.onArtSoft,
                                ),
                              ),
                              const SizedBox(height: Space.s4),
                              Text(
                                meta,
                                textAlign: TextAlign.center,
                                style: ui.label(
                                  size: PlayerMetrics.smallSubtitleSize,
                                  color: ListenArtColors.playerDim,
                                ),
                              ),
                              const SizedBox(height: Space.s16),
                              _PlayButton(
                                label: openCount == 0
                                    ? 'Unlock with Shravan'
                                    : hereVerse != null && s.playing
                                    ? 'Playing'
                                    : 'Play',
                                locked: openCount == 0,
                                onTap: play,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: Space.s24),
                        const Divider(
                          height: 1,
                          indent: Space.readingSide,
                          endIndent: Space.readingSide,
                          color: ListenArtColors.playerTrack,
                        ),
                        for (var n = 0; n < theme.verseIds.length; n++)
                          _ShlokaRow(
                            number: n + 1,
                            verseId: theme.verseIds[n],
                            locked: locked[n],
                            playing: theme.verseIds[n] == hereVerse,
                            audioPlaying: s.playing,
                            last: n == theme.verseIds.length - 1,
                            onTap: () => play(verseId: theme.verseIds[n]),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A round 48 dp button on the playlist's colours.
class _CircleButton extends StatelessWidget {
  const _CircleButton({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: label,
      child: Semantics(
        button: true,
        label: label,
        excludeSemantics: true,
        child: Material(
          color: ListenArtColors.playerFill,
          shape: const CircleBorder(),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: const SizedBox.square(
              dimension: Touch.minTarget,
              child: Icon(
                LucideIcons.chevron_left,
                size: IconSizes.regular,
                color: ListenArtColors.onArt,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The white Play pill.
class _PlayButton extends StatelessWidget {
  const _PlayButton({
    required this.label,
    required this.locked,
    required this.onTap,
  });

  final String label;
  final bool locked;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ui = UiStyles(AppColors.of(context));
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      child: Material(
        color: ListenArtColors.disc,
        borderRadius: BorderRadius.circular(Radii.pill),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minHeight: ListenMetrics.playlistPlay,
              minWidth: ListenMetrics.playlistPlayWidth,
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: Space.s24),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    locked ? LucideIcons.lock : LucideIcons.play,
                    size: IconSizes.small,
                    color: ListenArtColors.discIcon,
                  ),
                  const SizedBox(width: Space.s8),
                  Flexible(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: ui
                          .label(
                            size: PlayerMetrics.titleSize,
                            color: ListenArtColors.discIcon,
                          )
                          .copyWith(fontWeight: FontWeight.w700),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// One shloka of the playlist: its number, reference and opening words
/// from the dataset, and a lock when its chapter needs Shravan.
class _ShlokaRow extends ConsumerWidget {
  const _ShlokaRow({
    required this.number,
    required this.verseId,
    required this.locked,
    required this.playing,
    required this.audioPlaying,
    required this.last,
    required this.onTap,
  });

  final int number;
  final String verseId;
  final bool locked;
  final bool playing;
  final bool audioPlaying;
  final bool last;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ui = UiStyles(AppColors.of(context));
    final entry = ref.watch(entryProvider(verseId)).value;
    final label = entry?.label ?? '';
    final opening = entry == null || entry.transliteration.isEmpty
        ? ''
        : entry.transliteration.first;
    final dim = locked ? ListenArtColors.playerDim : ListenArtColors.onArt;
    return Semantics(
      button: true,
      label:
          'Shloka $number, Bhagavad-gītā $label'
          '${locked ? '. Locked. Play with Shravan' : ''}',
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: Space.readingSide),
          child: Container(
            constraints: const BoxConstraints(minHeight: Touch.minTarget),
            padding: const EdgeInsets.symmetric(vertical: Space.s12),
            decoration: BoxDecoration(
              border: last
                  ? null
                  : const Border(
                      bottom: BorderSide(color: ListenArtColors.playerTrack),
                    ),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: Space.s32,
                  child: playing
                      ? Padding(
                          padding: const EdgeInsets.only(top: Space.s4),
                          child: SoundWave(
                            playing: audioPlaying,
                            color: ListenArtColors.onArt,
                          ),
                        )
                      : Text(
                          '$number',
                          style: ui.label(
                            size: PlayerMetrics.titleSize,
                            color: ListenArtColors.playerDim,
                          ),
                        ),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Bhagavad-gītā $label',
                        style: ui.label(
                          size: PlayerMetrics.titleSize,
                          color: dim,
                        ),
                      ),
                      if (opening.isNotEmpty)
                        Text(
                          opening,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: ui.body(
                            size: PlayerMetrics.subtitleSize,
                            color: ListenArtColors.playerDim,
                          ),
                        ),
                    ],
                  ),
                ),
                if (locked) ...[
                  const SizedBox(width: Space.s8),
                  const Padding(
                    padding: EdgeInsets.only(top: Space.s4),
                    child: Icon(
                      LucideIcons.lock,
                      size: IconSizes.small,
                      color: ListenArtColors.playerDim,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
