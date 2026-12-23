import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

/// Ads setup: consent first (Google UMP), then the Mobile Ads SDK.
///
/// While [useTestAds] is true only Google's sample ad units are used, so no
/// AdMob account is needed and nobody can earn (or get flagged for) clicks.
/// Before the production release: create the AdMob app, paste the real
/// ad unit IDs below, and set [useTestAds] to false.
class AdsService {
  AdsService._();
  static final AdsService instance = AdsService._();

  static const bool useTestAds = true;

  // Replace with real IDs from AdMob before going live.
  static const String _liveBannerAndroid = '';
  static const String _liveBannerIos = '';

  // Google's published sample banner units.
  static const String _testBannerAndroid =
      'ca-app-pub-3940256099942544/9214589741';
  static const String _testBannerIos = 'ca-app-pub-3940256099942544/2435281174';

  static bool get _supported => Platform.isAndroid || Platform.isIOS;

  String? get bannerUnitId {
    if (!_supported) return null;
    final id = useTestAds
        ? (Platform.isAndroid ? _testBannerAndroid : _testBannerIos)
        : (Platform.isAndroid ? _liveBannerAndroid : _liveBannerIos);
    return id.isEmpty ? null : id;
  }

  /// True once the SDK is ready and consent allows requesting ads.
  final ValueNotifier<bool> ready = ValueNotifier(false);

  /// True when the user must be able to reopen the consent choices.
  final ValueNotifier<bool> privacyOptionsRequired = ValueNotifier(false);

  bool _started = false;

  /// Set with --dart-define=SCREENSHOT_MODE=true to keep ads out of store screenshots.
  static const bool _screenshotMode = bool.fromEnvironment('SCREENSHOT_MODE');

  Future<void> start() async {
    if (_started || !_supported || _screenshotMode) return;
    _started = true;
    try {
      final done = Completer<void>();
      ConsentInformation.instance.requestConsentInfoUpdate(
        ConsentRequestParameters(),
        () async {
          await ConsentForm.loadAndShowConsentFormIfRequired((_) {});
          done.complete();
        },
        (_) => done.complete(),
      );
      await done.future;

      await _refreshPrivacyOptions();
      if (await ConsentInformation.instance.canRequestAds()) {
        await MobileAds.instance.initialize();
        ready.value = true;
      }
    } catch (e) {
      // Ads are optional; the app must keep working without them.
      debugPrint('Ads init failed: $e');
    }
  }

  Future<void> _refreshPrivacyOptions() async {
    final status = await ConsentInformation.instance
        .getPrivacyOptionsRequirementStatus();
    privacyOptionsRequired.value =
        status == PrivacyOptionsRequirementStatus.required;
  }

  Future<void> showPrivacyOptions() async {
    await ConsentForm.showPrivacyOptionsForm((_) {});
    await _refreshPrivacyOptions();
    if (!ready.value && await ConsentInformation.instance.canRequestAds()) {
      await MobileAds.instance.initialize();
      ready.value = true;
    }
  }
}
