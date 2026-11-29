import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/platform/cinema_sounds.dart';

/// First-launch sounds (PRD_v13). Tests override this with a fake.
final cinemaSoundsProvider = Provider<CinemaSounds>(
  (_) => AudioplayersCinemaSounds(),
);

/// Whether the sound files are bundled (the speaker toggle shows only then).
final cinemaSoundsAvailableProvider = FutureProvider<bool>(
  (ref) => ref.watch(cinemaSoundsProvider).available(),
);
