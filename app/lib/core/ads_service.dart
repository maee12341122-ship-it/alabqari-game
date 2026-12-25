import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app_config.dart';
import 'local_progress_store.dart';

/// Rewarded ads are optional and disabled unless ENABLE_ADS=true is supplied.
/// The built-in ad unit is Google's test unit and must never be treated as revenue.
class AdsService {
  AdsService._();
  static final AdsService instance = AdsService._();

  static const bool enabled =
      bool.fromEnvironment('ENABLE_ADS', defaultValue: false);
  static const String rewardedUnitId =
      String.fromEnvironment('ADMOB_REWARDED_AD_UNIT_ID');
  static const String testRewardedUnitId =
      'ca-app-pub-3940256099942544/5224354917';

  bool _initialized = false;
  bool _consentAllowsAds = false;
  bool _initializing = false;
  int _completedLevelsSinceInterstitial = 0;

  bool get available =>
      enabled && defaultTargetPlatform == TargetPlatform.android &&
      _initialized && _consentAllowsAds;

  Future<void> initialize() async {
    if (!enabled || defaultTargetPlatform != TargetPlatform.android ||
        kIsWeb || _initialized || _initializing) {
      return;
    }
    // Lock before awaiting the profile lookup so Home and Account cannot
    // launch duplicate UMP flows at the same time.
    _initializing = true;
    try {
      if (!(await _activePlayerIsAdult())) return;
      final canRequest = await _gatherConsent()
          .timeout(const Duration(seconds: 10), onTimeout: () => false);
      if (!canRequest) return;
      await MobileAds.instance.updateRequestConfiguration(
        RequestConfiguration(
          maxAdContentRating: MaxAdContentRating.g,
        ),
      );
      await MobileAds.instance.initialize()
          .timeout(const Duration(seconds: 20));
      _consentAllowsAds = true;
      _initialized = true;
    } catch (_) {
      _consentAllowsAds = false;
      _initialized = false;
    } finally {
      _initializing = false;
    }
  }

  Future<bool> _gatherConsent() async {
    final result = Completer<bool>();
    ConsentInformation.instance.requestConsentInfoUpdate(
      ConsentRequestParameters(),
      () async {
        await ConsentForm.loadAndShowConsentFormIfRequired((_) async {});
        final allowed = await ConsentInformation.instance.canRequestAds();
        if (!result.isCompleted) result.complete(allowed);
      },
      (_) async {
        final allowed = await ConsentInformation.instance.canRequestAds();
        if (!result.isCompleted) result.complete(allowed);
      },
    );
    return result.future;
  }

  String? get _rewardedUnit {
    // Never serve production inventory from a Debug build.
    if (kDebugMode) return testRewardedUnitId;
    if (rewardedUnitId.isNotEmpty) return rewardedUnitId;
    return null;
  }

  Future<bool> get privacyOptionsRequired async {
    if (!enabled || defaultTargetPlatform != TargetPlatform.android ||
        kIsWeb || !_initialized || !(await _activePlayerIsAdult())) {
      return false;
    }
    try {
      return await ConsentInformation.instance.getPrivacyOptionsRequirementStatus() ==
          PrivacyOptionsRequirementStatus.required;
    } catch (_) {
      return false;
    }
  }

  Future<bool> showPrivacyOptions() async {
    if (!enabled || defaultTargetPlatform != TargetPlatform.android ||
        kIsWeb || !_initialized || !(await _activePlayerIsAdult())) {
      return false;
    }
    final result = Completer<bool>();
    try {
      await ConsentForm.showPrivacyOptionsForm((error) {
        if (!result.isCompleted) result.complete(error == null);
      });
      return await result.future.timeout(
        const Duration(minutes: 2),
        onTimeout: () => false,
      );
    } catch (_) {
      return false;
    }
  }

  Future<bool> _activePlayerIsAdult() async {
    if (!AppConfig.supabaseConfigured) return false;
    try {
      final playerId = await LocalProgressStore().activePlayerId();
      if (playerId == null || Supabase.instance.client.auth.currentUser == null) {
        return false;
      }
      final profile = await Supabase.instance.client
          .from('player_profiles')
          .select('player_kind,age_band')
          .eq('id', playerId)
          .maybeSingle();
      return profile?['player_kind'] == 'adult' &&
          profile?['age_band'] == 'adult';
    } catch (_) {
      return false;
    }
  }

  Future<bool> showInterstitialAfterLevel() async {
    if (!available || !(await _activePlayerIsAdult())) return false;
    _completedLevelsSinceInterstitial += 1;
    if (_completedLevelsSinceInterstitial < 5) return false;
    _completedLevelsSinceInterstitial = 0;
    const testUnit = 'ca-app-pub-3940256099942544/1033173712';
    const unit = String.fromEnvironment('ADMOB_INTERSTITIAL_AD_UNIT_ID');
    final adUnitId = kDebugMode ? testUnit : (unit.isNotEmpty ? unit : null);
    if (adUnitId == null) return false;

    final result = Completer<bool>();
    unawaited(InterstitialAd.load(
      adUnitId: adUnitId,
      request: const AdRequest(),
      adLoadCallback: InterstitialAdLoadCallback(
        onAdLoaded: (ad) {
          ad.fullScreenContentCallback = FullScreenContentCallback(
            onAdDismissedFullScreenContent: (shownAd) {
              unawaited(shownAd.dispose());
              if (!result.isCompleted) result.complete(true);
            },
            onAdFailedToShowFullScreenContent: (shownAd, _) {
              unawaited(shownAd.dispose());
              if (!result.isCompleted) result.complete(false);
            },
          );
          unawaited(ad.show());
        },
        onAdFailedToLoad: (_) {
          if (!result.isCompleted) result.complete(false);
        },
      ),
    ).catchError((Object _) {
      if (!result.isCompleted) result.complete(false);
    }));
    return result.future.timeout(
      const Duration(minutes: 2),
      onTimeout: () => false,
    );
  }

  Future<bool> showRewardedHint({String? ssvCustomData}) async {
    if (!available || !(await _activePlayerIsAdult())) return false;
    final unit = _rewardedUnit;
    if (unit == null) return false;

    final result = Completer<bool>();
    unawaited(RewardedAd.load(
      adUnitId: unit,
      request: const AdRequest(),
      rewardedAdLoadCallback: RewardedAdLoadCallback(
        onAdLoaded: (ad) {
          var earned = false;
          ad.fullScreenContentCallback = FullScreenContentCallback(
            onAdDismissedFullScreenContent: (shownAd) {
              unawaited(shownAd.dispose());
              if (!result.isCompleted) result.complete(earned);
            },
            onAdFailedToShowFullScreenContent: (shownAd, _) {
              unawaited(shownAd.dispose());
              if (!result.isCompleted) result.complete(false);
            },
          );
          Future<void> present() async {
            try {
              if (ssvCustomData != null) {
                await ad.setServerSideOptions(
                  ServerSideVerificationOptions(customData: ssvCustomData),
                );
              }
              await ad.show(onUserEarnedReward: (_, _) => earned = true);
            } catch (_) {
              unawaited(ad.dispose());
              if (!result.isCompleted) result.complete(false);
            }
          }
          unawaited(present());
        },
        onAdFailedToLoad: (_) {
          if (!result.isCompleted) result.complete(false);
        },
      ),
    ).catchError((Object _) {
      if (!result.isCompleted) result.complete(false);
    }));
    return result.future.timeout(
      const Duration(minutes: 2),
      onTimeout: () => false,
    );
  }
}
