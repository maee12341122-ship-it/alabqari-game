/// Advertising is intentionally absent from the launch build.
///
/// Reintroduce the Google Mobile Ads dependency and the reviewed consent,
/// age-treatment, and privacy implementation in a future release before
/// enabling ads. This no-op keeps call sites source-compatible without
/// importing or initializing any advertising SDK.
class AdsService {
  AdsService._();
  static final AdsService instance = AdsService._();

  static const bool enabled = false;
  bool get available => false;

  Future<void> initialize() async {}

  Future<bool> get privacyOptionsRequired async => false;

  Future<bool> showPrivacyOptions() async => false;

  Future<bool> showInterstitialAfterLevel() async => false;

  Future<bool> showRewardedHint({String? ssvCustomData}) async => false;
}
