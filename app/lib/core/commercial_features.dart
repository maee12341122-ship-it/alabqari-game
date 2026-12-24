/// Commercial integrations are intentionally disabled in the launch build.
/// These switches only control future UI visibility; they never grant access,
/// add wallet balance, or verify a store purchase.
class CommercialFeatures {
  CommercialFeatures._();

  static const paymentsEnabled =
      bool.fromEnvironment('ENABLE_PAYMENTS', defaultValue: false);
  static const adsEnabled =
      bool.fromEnvironment('ENABLE_ADS', defaultValue: false);
  static const subscriptionsEnabled =
      bool.fromEnvironment('ENABLE_SUBSCRIPTIONS', defaultValue: false);

  static bool get storeVisible => paymentsEnabled || subscriptionsEnabled;
}
