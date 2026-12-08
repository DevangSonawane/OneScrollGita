import 'package:flutter/foundation.dart';

/// iPhone or Mac: the App Store, Apple's sign-in sheet and StoreKit apply.
/// The Mac app (PRD_v18) shares the iPhone app's bundle id and products
/// (Universal Purchase), so most "iOS" checks mean "Apple" instead.
bool get isApplePlatform =>
    !kIsWeb &&
    (defaultTargetPlatform == TargetPlatform.iOS ||
        defaultTargetPlatform == TargetPlatform.macOS);

/// The Mac app (PRD_v18).
bool get isMacOS => !kIsWeb && defaultTargetPlatform == TargetPlatform.macOS;
