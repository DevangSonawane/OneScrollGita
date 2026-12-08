import 'package:flutter/material.dart';

/// Colour tokens (PRD section 4). Some starting values were adjusted so every
/// text/background pair passes the contrast test in test/design/.
@immutable
class AppColors extends ThemeExtension<AppColors> {
  const AppColors({
    required this.bg,
    required this.surface,
    required this.surfaceSoft,
    required this.hairline,
    required this.textPrimary,
    required this.textSecondary,
    required this.textTertiary,
    required this.accent,
    required this.onAccent,
    required this.accentText,
    required this.accentSoft,
    required this.danger,
    required this.shadow,
  });

  final Color bg;
  final Color surface;
  final Color surfaceSoft;
  final Color hairline;
  final Color textPrimary;
  final Color textSecondary;
  final Color textTertiary;
  final Color accent;
  final Color onAccent;
  final Color accentText;
  final Color accentSoft;
  final Color danger;
  final Color shadow;

  static const light = AppColors(
    bg: Color(0xFFFBF8F3),
    surface: Color(0xFFFFFFFF),
    surfaceSoft: Color(0xFFF4EFE7),
    hairline: Color(0xFFE8E1D6),
    textPrimary: Color(0xFF232120),
    textSecondary: Color(0xFF5F5850), // was #6B645C
    textTertiary: Color(0xFF706960), // was #9A9288 (2.9:1)
    accent: Color(0xFFD2691E),
    onAccent: Color(0xFF1F130A),
    accentText: Color(0xFFA04A12), // was #A94E14 (4.45:1 on accentSoft)
    accentSoft: Color(0xFFF6E3D2),
    danger: Color(0xFFB3261E),
    shadow: Color(0x14000000), // 8% black
  );

  static const dark = AppColors(
    bg: Color(0xFF14110F),
    surface: Color(0xFF1D1915),
    surfaceSoft: Color(0xFF26211C),
    hairline: Color(0xFF342E27),
    textPrimary: Color(0xFFEDE6DC),
    textSecondary: Color(0xFFB5ACA0),
    textTertiary: Color(0xFF9A9184), // was #8A8277
    accent: Color(0xFFE39A5E),
    onAccent: Color(0xFF14110F),
    accentText: Color(0xFFE39A5E),
    accentSoft: Color(0xFF3A2A1E),
    danger: Color(0xFFF2B8B5),
    shadow: Color(0x66000000), // 40% black
  );

  static AppColors of(BuildContext context) =>
      Theme.of(context).extension<AppColors>()!;

  @override
  AppColors copyWith() => this;

  @override
  AppColors lerp(AppColors? other, double t) {
    if (other == null) return this;
    Color l(Color a, Color b) => Color.lerp(a, b, t)!;
    return AppColors(
      bg: l(bg, other.bg),
      surface: l(surface, other.surface),
      surfaceSoft: l(surfaceSoft, other.surfaceSoft),
      hairline: l(hairline, other.hairline),
      textPrimary: l(textPrimary, other.textPrimary),
      textSecondary: l(textSecondary, other.textSecondary),
      textTertiary: l(textTertiary, other.textTertiary),
      accent: l(accent, other.accent),
      onAccent: l(onAccent, other.onAccent),
      accentText: l(accentText, other.accentText),
      accentSoft: l(accentSoft, other.accentSoft),
      danger: l(danger, other.danger),
      shadow: l(shadow, other.shadow),
    );
  }
}

abstract final class Space {
  static const s4 = 4.0;
  static const s8 = 8.0;
  static const s12 = 12.0;
  static const s16 = 16.0;
  static const s24 = 24.0;
  static const s32 = 32.0;
  static const s48 = 48.0;

  /// Side padding of reading screens on phones.
  static const readingSide = 24.0;

  /// Reading column max width (also tablets).
  static const contentMaxWidth = 600.0;

  /// Horizontal dead zone at the reader edges (Android back gesture).
  static const edgeDeadZone = 16.0;

  static const paragraph = 14.0;
}

abstract final class Radii {
  static const chip = 8.0;
  static const input = 12.0;
  static const card = 20.0;

  /// Today's verse on Home: a squarer card (owner, 2026-12-03).
  static const dailyCard = 12.0;
  static const sheet = 28.0;
  static const pill = 999.0;
}

abstract final class IconSizes {
  static const small = 20.0;
  static const regular = 24.0;
  static const large = 28.0;
}

abstract final class Touch {
  static const minTarget = 48.0;
  static const pillHeight = 44.0;
}

abstract final class AppDurations {
  static const instant = Duration(milliseconds: 90);
  static const fast = Duration(milliseconds: 160);
  static const base = Duration(milliseconds: 240);
  static const slow = Duration(milliseconds: 360);
  static const navHide = Duration(milliseconds: 200);
  static const savePulse = Duration(milliseconds: 200);
  static const droplet = Duration(milliseconds: 380);

  /// A locked chapter's lock wiggles before the paywall (PRD_v14).
  static const lockWiggle = Duration(milliseconds: 420);
  static const stagger = Duration(milliseconds: 60);
  static const positionDebounce = Duration(milliseconds: 600);
  static const historyDwell = Duration(seconds: 2);
  static const undo = Duration(seconds: 5);

  /// "Good work" popup auto-dismiss (PRD_v2 section 4).
  static const streakPopup = Duration(seconds: 4);

  /// Search typing debounce (PRD_v2 section 10).
  static const searchDebounce = Duration(milliseconds: 250);

  // Sadhak paywall (all ambient loops stop under reduced motion).
  static const paywallEntrance = Duration(milliseconds: 1400);
  static const auraCycle = Duration(seconds: 24);
  static const mandalaTurn = Duration(seconds: 120);
  static const sparkRise = Duration(seconds: 11);
  static const shimmer = Duration(milliseconds: 3200);
  static const bloom = Duration(milliseconds: 1600);
  static const planSelect = Duration(milliseconds: 280);

  // Study layer and trainer.
  static const noteAutosave = Duration(milliseconds: 600);
  static const wordReveal = Duration(milliseconds: 220);

  // Shravan player.
  static const soundWave = Duration(milliseconds: 900);
  static const breathe = Duration(milliseconds: 4200);
}

abstract final class AppCurves {
  static const standard = Curves.easeOutCubic;
  static const position = Curves.easeInOutCubic;
}

abstract final class Elevation {
  static List<BoxShadow> soft(AppColors c) => [
    BoxShadow(color: c.shadow, offset: const Offset(0, 8), blurRadius: 24),
  ];
}

/// Floating glass menu (reader overflow).
abstract final class GlassMenuMetrics {
  static const width = 232.0;
  static const rowHeight = 52.0;
  static const gap = 8.0;

  /// Scale the menu grows from when it opens (1 under reduced motion).
  static const openScale = 0.92;
}

/// Streak card and share card sizes.
abstract final class StreakMetrics {
  static const dot = 10.0;
  static const bigNumber = 44.0;

  /// 1080 x 1350 at pixel ratio 3.
  static const shareCardSize = Size(360, 450);
}

/// Navigation pill geometry.
/// "Go to verse" sheet (PRD_v7 section 3).
abstract final class GoToMetrics {
  static const tileWidth = 132.0;
  static const tileHeight = 104.0;
  static const chip = 56.0;
}

/// Home (PRD_v5 section 5).
abstract final class HomeMetrics {
  static const greeting = 26.0;
  static const progress = 6.0;

  /// The Continue button above the nav pill.
  static const continueHeight = 52.0;
}

/// Reader page behaviour.
abstract final class ReaderMetrics {
  /// Deliberate over-pull, from a drag that starts at a long verse's edge,
  /// that turns the page. Momentum from a flick never turns it.
  static const pullToTurn = 40.0;

  /// A flick at the edge this fast (logical px/s) turns even when short.
  static const flickVelocity = 700.0;

  /// The least pull past the edge a quick flick needs.
  static const flickPull = 8.0;

  /// A release at least this fast (px/s) counts as a swipe to the next or
  /// previous verse; slower releases settle by position.
  static const snapVelocity = 550.0;

  /// A swipe must move the text at least this far (px) to turn a verse.
  static const swipeMinDistance = 24.0;

  /// How close to an edge still counts as "at the edge".
  static const edgeSlop = 2.0;

  /// Height of the "more below" fade above the nav area.
  static const moreFade = 72.0;
}

abstract final class NavBarMetrics {
  /// Taller since v7: each tab shows its name under the icon.
  static const height = 58.0;
  static const icon = 22.0;
  static const labelSize = 11.0;
  static const maxWidth = 300.0;
  static const sideMargin = 20.0;
  static const bottomGap = 8.0;
  static const minTabWidth = 48.0;

  /// Apple's iOS 26 navigation bar, until UIKit reports its own height.
  static const nativeHeight = 54.0;
}

/// Every tunable of the glass look in one place, light and dark.
@immutable
class GlassTokens {
  const GlassTokens({
    required this.refractionHeight,
    required this.refractionAmount,
    required this.frost,
    required this.tintOpacity,
    required this.highlight,
    required this.borderOpacity,
    required this.frostedBlur,
    required this.lightFrost,
    required this.lightTintOpacity,
  });

  final double refractionHeight;
  final double refractionAmount;
  final double frost;

  /// Fraction of `surface` mixed into the glass so labels stay readable.
  final double tintOpacity;
  final double highlight;
  final double borderOpacity;

  /// Blur sigma of the frosted (BackdropFilter) fallback.
  final double frostedBlur;

  /// "Light" glass used for the reader top row and purport controls.
  final double lightFrost;
  final double lightTintOpacity;

  static const light = GlassTokens(
    refractionHeight: 18,
    refractionAmount: 48,
    frost: 6,
    tintOpacity: 0.62,
    highlight: 0.8,
    borderOpacity: 0.5,
    frostedBlur: 20,
    lightFrost: 4,
    lightTintOpacity: 0.55,
  );

  static const dark = GlassTokens(
    refractionHeight: 18,
    refractionAmount: 48,
    frost: 7,
    tintOpacity: 0.66,
    highlight: 0.6,
    borderOpacity: 0.35,
    frostedBlur: 20,
    lightFrost: 5,
    lightTintOpacity: 0.6,
  );

  static GlassTokens of(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark ? dark : light;
}

/// Sadhak (premium) look: warm gold on the existing saffron palette.
/// Decorative colours only; text keeps the AppColors text tokens.
@immutable
class PremiumColors {
  const PremiumColors({
    required this.gold,
    required this.goldSoft,
    required this.glow,
    required this.auraA,
    required this.auraB,
    required this.cardTop,
    required this.cardBottom,
  });

  final Color gold;
  final Color goldSoft;

  /// Soft saffron glow behind the selected plan and the lotus.
  final Color glow;

  /// The two drifting light sources of the hero aura.
  final Color auraA;
  final Color auraB;

  /// The Profile "Sadhak" card gradient.
  final Color cardTop;
  final Color cardBottom;

  static const light = PremiumColors(
    gold: Color(0xFFC08A2C),
    goldSoft: Color(0xFFF3E3BF),
    glow: Color(0x40E58A3C),
    auraA: Color(0x66F2B26B),
    auraB: Color(0x4DE9C78A),
    cardTop: Color(0xFFF8E7D2),
    cardBottom: Color(0xFFF2D9BC),
  );

  static const dark = PremiumColors(
    gold: Color(0xFFE2B866),
    goldSoft: Color(0xFF3A2D18),
    glow: Color(0x40E39A5E),
    auraA: Color(0x40E39A5E),
    auraB: Color(0x33D9B26A),
    cardTop: Color(0xFF2E2219),
    cardBottom: Color(0xFF221A14),
  );

  static PremiumColors of(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark ? dark : light;
}

/// Sadhak paywall geometry.
/// The paywall figure (PRD_v6 section 3).
abstract final class FigureMetrics {
  /// One breath; the reading figure turns a page at the end of each.
  static const cycle = Duration(milliseconds: 6400);
  static const minHeight = 96.0;
  static const minHeightShort = 56.0;
  static const maxHeight = 230.0;
  static const motes = 7;
  static const waves = 3;
}

abstract final class PaywallMetrics {
  /// One-screen paywall sizes (PRD_v6 section 3).
  static const nameSize = 30.0;
  static const headline = 23.0;
  static const price = 19.0;

  /// Below this screen height the paywall uses its compact layout.
  static const shortScreen = 740.0;
  static const heroHeight = 280.0;
  static const mandalaSize = 260.0;
  static const lotusIcon = 44.0;
  static const titleSize = 52.0;
  static const ctaHeight = 56.0;
  static const benefitIcon = 30.0;
  static const radioSize = 22.0;
  static const sparkCount = 22;
  static const selectedBorder = 2.0;
  static const glowBlur = 28.0;
  static const entranceRise = 18.0;
  static const bloomPetals = 8;
  static const bloomSize = 180.0;
}

/// Guided first launch and the sign-up step (owner, 2026-11-22).
abstract final class OnboardingMetrics {
  /// Step titles and the app name on the first step.
  static const title = 24.0;
  static const heroTitle = 32.0;
  static const ctaHeight = 52.0;
  static const providerHeight = 52.0;
  static const providerLogo = 20.0;
  static const heroArt = 220.0;
  static const heroArtShort = 150.0;
  static const lotus = 52.0;
  static const lotusSmall = 48.0;

  /// One slow breath of the sign-up lotus.
  static const breath = Duration(milliseconds: 3200);

  /// The lit diya above the reminder and sign-up steps (PRD_v13).
  static const diyaSmall = 72.0;
  static const statNumber = 22.0;
  static const benefitIcon = 40.0;
  static const dayNumber = 72.0;
  static const entranceRise = 14.0;

  /// Below this height the hero art shrinks.
  static const shortScreen = 720.0;

  /// The feature demos (scrolling, Sadhak, Shravan).
  static const demoCard = 340.0;
  static const playButton = 68.0;
  static const playRing = 3.0;
  static const blankMinWidth = 44.0;
  static const hintBounce = Duration(milliseconds: 1400);

  /// The whole staggered entrance of one step.
  static const entrance = Duration(milliseconds: 900);
}

/// Chunky 3D buttons and icon tiles (owner, 2026-11-23).
abstract final class TactileMetrics {
  /// How far the face sits above its base; it sinks to 0 when pressed.
  static const depth = 4.0;
  static const radius = 14.0;
  static const press = Duration(milliseconds: 70);
  static const shake = Duration(milliseconds: 360);
}

/// Feeling cards on Home: one gentle hue per card, top and bottom of the
/// icon tile's gradient.
@immutable
/// Home's auto-scrolling plan banners (owner artwork, 2026-11-24).
abstract final class BannerMetrics {
  static const interval = Duration(seconds: 4);
  static const slide = Duration(milliseconds: 600);

  /// Width / height of the banner artwork in assets/banners.
  static const aspect = 2.5;

  /// Share of the screen width one banner takes in the carousel.
  static const viewport = 0.9;
}

/// Home's "Find a verse for" cards: wide, 3D icon above the word.
abstract final class FeelingMetrics {
  static const width = 148.0;
  static const height = 112.0;
  static const icon = 48.0;
  static const word = 15.0;

  /// The word grows up to this much, so the cards keep their shape.
  static const maxTextScale = 1.6;
}

/// Third-party brand marks, used only inside their own logos and buttons
/// (Sign in with Apple and Google branding guidelines).
abstract final class BrandColors {
  static const appleBlack = Color(0xFF000000);
  static const appleWhite = Color(0xFFFFFFFF);
  static const googleBlue = Color(0xFF4285F4);
  static const googleRed = Color(0xFFEA4335);
  static const googleYellow = Color(0xFFFBBC05);
  static const googleGreen = Color(0xFF34A853);

  /// Google's light button: white fill, #747775 stroke, #1F1F1F text.
  static const googleLightFill = Color(0xFFFFFFFF);
  static const googleLightStroke = Color(0xFF747775);
  static const googleLightText = Color(0xFF1F1F1F);

  /// Google's dark button: #131314 fill, #8E918F stroke, #E3E3E3 text.
  static const googleDarkFill = Color(0xFF131314);
  static const googleDarkStroke = Color(0xFF8E918F);
  static const googleDarkText = Color(0xFFE3E3E3);
}

/// Highlight colours: a soft band behind the translation (text keeps
/// `textPrimary`, at least 4.5:1, see test/design/contrast_test.dart) and a
/// stronger swatch for pickers and list markers.
@immutable
class HighlightColors {
  const HighlightColors(this.bands, this.swatches);

  /// saffron, leaf, sky, lotus (in `HighlightColor` order).
  final List<Color> bands;
  final List<Color> swatches;

  static const light = HighlightColors(
    [
      Color(0xFFFBE3CC),
      Color(0xFFDDEFD9),
      Color(0xFFDCE9F7),
      Color(0xFFF6DDE8),
    ],
    [
      Color(0xFFD2691E),
      Color(0xFF4F8A4B),
      Color(0xFF3D7CC0),
      Color(0xFFC0577F),
    ],
  );

  static const dark = HighlightColors(
    [
      Color(0xFF43301F),
      Color(0xFF26372A),
      Color(0xFF22313F),
      Color(0xFF3E2633),
    ],
    [
      Color(0xFFE39A5E),
      Color(0xFF8CC487),
      Color(0xFF86B4E8),
      Color(0xFFE59AB8),
    ],
  );

  static HighlightColors of(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark ? dark : light;
}

/// Shloka trainer geometry.
abstract final class TrainerMetrics {
  /// Words in the 3D word bank under the verse.
  static const bankWord = 17.0;

  static const blankMinWidth = 36.0;
  static const blankHeight = 30.0;
  static const stepDot = 8.0;
  static const stepDotActive = 22.0;
}

/// Shravan audio: Listen pill, mini player and full player.
/// Verse share image.
abstract final class ShareCardMetrics {
  /// Verse text relative to the reader ramp (shloka 22 -> 20).
  static const verseTextFactor = 20 / 22;
}

abstract final class PlayerMetrics {
  /// Verse text in the player, relative to the reader (keeps the ramp).
  static const verseTextFactor = 0.86;

  /// The Listen pill: icon only on narrow screens, icon + label otherwise.
  static const pillCompact = 64.0;
  static const pillWide = 116.0;
  static const pillGap = 8.0;

  /// Wide pill only when the screen is at least this wide.
  static const wideFrom = 380.0;

  static const miniHeight = 64.0;
  static const miniTile = 44.0;
  static const miniGap = 8.0;
  static const progressLine = 2.0;

  static const art = 180.0;
  static const artNumeral = 48.0;
  static const playButton = 60.0;
  static const scrubberHeight = 24.0;
  static const tickHeight = 8.0;
  static const chapterTile = 40.0;
  static const waveBar = 3.0;
  static const waveHeight = 18.0;

  /// The full player (Apple Music style): the big cover shrinks a little
  /// while paused; the verse and Up next views show a small cover on top.
  static const coverRadius = 12.0;
  static const coverPausedScale = 0.86;
  static const coverNumeral = 120.0;
  static const thumb = 60.0;
  static const thumbRadius = 8.0;
  static const rowThumb = 44.0;

  /// Title type: under the big cover (two lines at most) and beside the
  /// small one (one line), with the line height used to size the gap.
  static const titleSize = 18.0;
  static const subtitleSize = 15.0;
  static const smallTitleSize = 15.0;
  static const smallSubtitleSize = 13.0;
  static const titleLine = 1.3;

  /// Up next, a size smaller than the rest of the player.
  static const upNextHeading = 17.0;
  static const upNextTitle = 15.0;
  static const upNextTime = 12.0;

  /// How far a view rises as it fades in.
  static const paneSlide = 24.0;

  /// Pull down to close: past this share of the screen, or flung faster
  /// than this (px/s), it closes; otherwise it springs back. Pulling up
  /// moves it only a little (rubber band).
  static const dismissShare = 0.22;
  static const dismissVelocity = 700.0;
  static const rubberBand = 0.3;

  /// While pulled, the corners round to this and it shrinks a little.
  static const dragRadius = 40.0;
  static const dragScale = 0.06;

  /// The spring it settles back with: a small, lively bounce.
  static const springMass = 1.0;
  static const springStiffness = 420.0;
  static const springDamping = 24.0;

  /// The thin progress bar: thicker while dragged.
  static const barHeight = 6.0;
  static const barHeightActive = 10.0;

  /// Previous / next and the play button (icons, no circles).
  static const transportIcon = 40.0;
  static const playIcon = 52.0;

  /// The three view buttons at the foot (verse text, speed, Up next).
  static const viewButton = 52.0;

  /// Space kept below the verse text, where it fades out.
  static const verseFoot = 72.0;
}

/// Listen library: the fanned chapter deck and the chapter tiles
/// (owner reference, 2026-11-27).
/// The native switch's starting width, until UIKit reports its own.
abstract final class SwitchMetrics {
  static const width = 64.0;
}

/// The native glass Go to verse sheet (PRD_v14 section 9): a floating panel
/// inset from the screen edges, over a light scrim so the reader shows
/// softly through it.
abstract final class GlassSheetMetrics {
  static const inset = 8.0;
  static const scrim = Color(0x1F000000);
}

/// The glass pill that drops in from the top (streak).
abstract final class ToastMetrics {
  static const height = 48.0;
  static const maxWidth = 360.0;
  static const topGap = 8.0;
  static const icon = 18.0;
  static const text = 15.0;
  static const maxTextScale = 1.6;
}

abstract final class ListenMetrics {
  /// A chapter card: share of the screen width, capped, and height / width.
  static const deckShare = 0.64;
  static const deckMaxWidth = 280.0;
  static const deckAspect = 1.3;

  /// The Mac's chapter grid: the smallest a cover gets before a column
  /// drops.
  static const gridTileWidth = 200.0;

  /// Space between the chapter cards in their sideways row.
  static const cardGap = 16.0;

  static const cardTitle = 17.0;
  static const cardSubtitle = 13.0;
  static const tileWidth = 168.0;
  static const tileHeight = 216.0;
  static const numeral = 120.0;

  /// "Listen what you feel": a feeling's name on a text cover (tile and
  /// playlist), and the playlist page's cover share, title and Play pill.
  static const feelingTitle = 20.0;
  static const feelingCoverTitle = 34.0;
  static const playlistCoverShare = 0.66;
  static const playlistTitle = 24.0;
  static const playlistPlay = 52.0;
  static const playlistPlayWidth = 200.0;

  /// The lock badge on the top right of chapters that need Shravan.
  static const lockBadge = 32.0;
  static const lockIcon = 16.0;

  /// The lock's largest swing, in radians.
  static const lockWiggleTurn = 0.3;

  /// Text on cards and tiles grows up to this much, so they keep their shape.
  static const maxTextScale = 1.4;
}

/// Chapter covers: the owner's artwork (assets/chapter_art), with deep warm
/// gradients behind it while it loads. White text sits on dark scrims.
abstract final class ListenArtColors {
  static const gradients = [
    [Color(0xFF6E2A0C), Color(0xFFD2691E)],
    [Color(0xFF4E1620), Color(0xFFB0443A)],
    [Color(0xFF34203F), Color(0xFFB85C3C)],
    [Color(0xFF2E361C), Color(0xFFA9822A)],
    [Color(0xFF1E2848), Color(0xFF85579A)],
    [Color(0xFF452010), Color(0xFFC08A2C)],
  ];
  static const onArt = Color(0xFFFFFFFF);
  static const onArtSoft = Color(0xE6FFFFFF);
  static const watermark = Color(0x26FFFFFF);
  static const scrim = Color(0x99000000);
  static const scrimStrong = Color(0xB3000000);
  static const pill = Color(0x38000000);
  static const pillBorder = Color(0x40FFFFFF);
  static const disc = Color(0xFFFFFFFF);
  static const discIcon = Color(0xFFA04A12);
  static const lockBadge = Color(0x73000000);

  /// The full player sits on the chapter's colours under this shade, so
  /// white text always reads (light and dark theme alike).
  static const playerShade = Color(0x99000000);
  static const playerDim = Color(0x99FFFFFF);
  static const playerFaint = Color(0x4DFFFFFF);
  static const playerTrack = Color(0x40FFFFFF);
  static const playerFill = Color(0x33FFFFFF);
  static const playerFillSoft = Color(0x1AFFFFFF);
}

/// The first-launch journey (PRD_v13 revision 2): timings and layout.
abstract final class CinemaTokens {
  /// The opening title lines appear one after another.
  static const lineDelay = Duration(milliseconds: 900);
  static const lineFade = Duration(milliseconds: 800);
  static const lineRise = 12.0;

  /// A tap on the "next" chevron glides to the next beat.
  static const beatGlide = Duration(milliseconds: 1100);

  /// The paper panel under Hear, Read and the reminder: its share of the
  /// screen (larger on short screens and at large text).
  static const panelShare = 0.58;
  static const panelShareCompact = 0.7;

  /// The least height a panel below the film needs to be usable.
  static const panelMin = 280.0;

  /// The film (owner's video): its shape, the most of the screen height
  /// its window may take, and the blur of the ambience around it.
  static const filmAspect = 16 / 9;
  static const frameShare = 0.42;
  static const ambientBlur = 36.0;

  /// Room for a story beat's words under the film, when the two are
  /// centred together on the screen.
  static const storyBlock = 200.0;

  /// The scrubber under the film.
  static const scrubberHeight = 3.0;

  static const titleSize = 30.0;
  static const subtitleSize = 17.0;
  static const chevron = 56.0;

  /// The "Hear it" pill that grows into the panel (PRD_v15 section 2), and
  /// how far the panel must be open before its contents fade in.
  static const pillWidth = 168.0;
  static const pillHeight = 56.0;
  static const panelContentFrom = 0.55;

  /// The flame that lights under Read (PRD_v15 section 3).
  static const flame = 36.0;
  static const flameFrom = 0.6;
}

/// The first-launch journey art (PRD_v13 revision 2), painted in code.
abstract final class JourneyTokens {
  static const nightTop = Color(0xFF0B1028);
  static const nightMid = Color(0xFF1F1E43);
  static const nightLow = Color(0xFF4A3550);
  static const dawnTop = Color(0xFF233765);
  static const dawnMid = Color(0xFFB4677A);
  static const dawnLow = Color(0xFFF6B26B);
  static const sunCore = Color(0xFFFFEBC2);
  static const sunGlow = Color(0xFFFFB55E);
  static const hillNight = Color(0xFF2A2440);
  static const hillDawn = Color(0xFF6E4A5E);
  static const groundFar = Color(0xFF3A2838);
  static const groundLit = Color(0xFF8A5A4A);
  static const groundNear = Color(0xFF1C1219);
  static const silhouette = Color(0xFF150D14);
  static const silhouetteFar = Color(0xFF2A1A24);
  static const haze = Color(0xFF7C5E78);
  static const rim = Color(0xFFFFC978);
  static const halo = Color(0xFFFFE2A8);
  static const feather = Color(0xFF2F8C86);
  static const featherEye = Color(0xFF1B3F8F);
  static const star = Color(0xFFF4F1FF);
  static const conch = Color(0xFFFFF4E2);
  static const bannerSaffron = Color(0xFFE0782F);
  static const bannerCrimson = Color(0xFF9A2F2F);
  static const dust = Color(0xFFFFE2B0);
  static const vignette = Color(0xFF05030A);
  static const silhouetteDeep = Color(0xFF0B0609);
  static const lightWrap = Color(0xFF5A3020);
  static const rimHot = Color(0xFFFFE6B0);
  static const sunWhite = Color(0xFFFFF8EA);
  static const scarf = Color(0xFF2A1218);
  static const garland = Color(0xFF8A3A2A);
  static const featherBarb = Color(0xFF2E6B4E);
  static const featherGold = Color(0xFFB8A040);
  static const conchShade = Color(0xFFD9C3A0);
  static const cloudNight = Color(0xFF2B2A4A);
  static const cloudGold = Color(0xFFF7B46A);
  static const cloudRose = Color(0xFFC77A8A);
  static const groundMid = Color(0xFF4A2E2A);
  static const dustCloud = Color(0xFFB08060);
  static const flareWarm = Color(0xFFFFC27A);
  static const flareTeal = Color(0xFF7FD0C8);
  static const flareRose = Color(0xFFFF9A9A);
  static const gradeWarm = Color(0xFFFFB070);
  static const gradeCool = Color(0xFF14303C);
  static const grain = Color(0x1AFFFFFF);

  /// Words over the art, and the scrim that keeps them legible.
  static const title = Color(0xFFFFF4E4);
  static const subtitle = Color(0xFFF0D9C0);
  static const scrim = Color(0xFF0A0610);

  /// The dark veil over the blurred ambience around the film.
  static const ambientTop = Color(0x8C0A0610);
  static const ambientBottom = Color(0xD90A0610);
}

/// Wide windows (the Mac app, PRD_v18 section 3).
abstract final class DesktopMetrics {
  /// From this window width the tabs move into a sidebar.
  static const sidebarBreakpoint = 900.0;
  static const sidebarWidth = 232.0;

  /// Content next to the sidebar keeps a phone-like reading width, centred.
  static const contentMaxWidth = 720.0;

  /// Desktop tab pages (Home, Profile, Listen): widest content, side
  /// padding and the gap between columns.
  static const pageMaxWidth = 1160.0;
  static const pagePadding = 40.0;
  static const columnGap = 28.0;

  /// Below this content width desktop columns stack.
  static const twoColumnMinWidth = 820.0;

  /// Today's verse on the desktop Home: a larger shloka.
  static const heroShlokaScale = 1.25;

  /// Pages over the whole window (search, player, paywall) on the Mac.
  static const pageFrameWidth = 760.0;

  /// Room for the Mac's traffic lights above the sidebar items.
  static const titleBarHeight = 52.0;

  /// Top padding for pages under the native toolbar (unified style).
  static const titleBarInset = 52.0;
  static const itemHeight = 48.0;
  static const itemIcon = 18.0;

  /// Smallest window the Mac app allows.
  static const minWindowWidth = 420.0;
  static const minWindowHeight = 600.0;
}

/// The purport beside the verse in wide windows (PRD_v18 section 3).
abstract final class SplitMetrics {
  /// Content area (next to the sidebar) needed for verse and purport side
  /// by side; narrower windows open the purport as a page.
  static const minContentWidth = 980.0;

  /// The verse column's share of the content area while the purport is open.
  static const readerFraction = 0.44;
  static const readerMinWidth = 420.0;
  static const readerMaxWidth = 600.0;
}
