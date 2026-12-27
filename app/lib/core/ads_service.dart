import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app_config.dart';
import 'local_progress_store.dart';

/// Ads are optional and disabled unless ENABLE_ADS=true is supplied.
/// Child/unknown-age profiles receive child age treatment and G-rated inventory.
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

  /// Ads are available to every profile. The request receives age treatment
  /// based on the active profile; guests and unknown profiles default to child.
  Future<void> initialize() async {
    if (!enabled || defaultTargetPlatform != TargetPlatform.android ||
        kIsWeb || _initialized || _initializing) {
      return;
    }
    _initializing = true;
    try {
      final ageTreatment = await _activePlayerAgeTreatment();
      final underAge = ageTreatment != AgeRestrictedTreatment.unspecified;

      // Apply age and content safeguards before initializing the SDK.
      await MobileAds.instance.updateRequestConfiguration(
        RequestConfiguration(
          maxAdContentRating: MaxAdContentRating.g,
          ageRestrictedTreatment: ageTreatment,
        ),
      );

      final canRequest = await _gatherConsent(underAge: underAge)
          .timeout(const Duration(seconds: 10), onTimeout: () => false);
      if (!canRequest) return;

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

  Future<AgeRestrictedTreatment> _activePlayerAgeTreatment() async {
    // A guest, offline session, or missing age declaration is treated
    // conservatively as a child rather than silently enabling adult ads.
    if (!AppConfig.supabaseConfigured) return AgeRestrictedTreatment.child;
    try {
      final playerId = await LocalProgressStore().activePlayerId();
      if (playerId == null ||
          Supabase.instance.client.auth.currentUser == null) {
        return AgeRestrictedTreatment.child;
      }
      final profile = await Supabase.instance.client
          .from('player_profiles')
          .select('player_kind,age_band')
          .eq('id', playerId)
          .maybeSingle();
      final kind = profile?['player_kind']?.toString().toLowerCase();
      final band = profile?['age_band']?.toString().toLowerCase();
      if (kind == 'child' || band == 'child' || band == 'under_13') {
        return AgeRestrictedTreatment.child;
      }
      if (band == 'teen' || band == 'adolescent') {
        return AgeRestrictedTreatment.teen;
      }
      if (kind == 'adult' && band == 'adult') {
        return AgeRestrictedTreatment.unspecified;
      }
      return AgeRestrictedTreatment.child;
    } catch (_) {
      return AgeRestrictedTreatment.child;
    }
  }

  Future<bool> _gatherConsent({required bool underAge}) async {
    final result = Completer<bool>();
    ConsentInformation.instance.requestConsentInfoUpdate(
      ConsentRequestParameters(tagForUnderAgeOfConsent: underAge),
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
        kIsWeb || !_initialized) {
      return false;
    }
    try {
      return await ConsentInformation.instance
              .getPrivacyOptionsRequirementStatus() ==
          PrivacyOptionsRequirementStatus.required;
    } catch (_) {
      return false;
    }
  }

  Future<bool> showPrivacyOptions() async {
    if (!enabled || defaultTargetPlatform != TargetPlatform.android ||
        kIsWeb || !_initialized) {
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

  Future<bool> showInterstitialAfterLevel() async {
    if (!available) return false;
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
    if (!available) return false;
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
