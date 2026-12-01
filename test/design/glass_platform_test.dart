import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:versescroll/core/design/glass.dart';

/// Flutter GPU (preview) crashed in the Android Vulkan driver and Play
/// rejected 1.2.1 for app stability, so Android never uses full glass.
void main() {
  tearDown(() => debugDefaultTargetPlatformOverride = null);

  test('Android never uses full (Flutter GPU) glass', () {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    expect(fullGlassSupported, isFalse);
  });
}
