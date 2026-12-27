/// Canonical artwork paths for AL ABQARI ocean-adventure characters.
///
/// Keep legacy avatar keys mapped so existing player profiles remain intact.
class AbqariMascotCatalog {
  AbqariMascotCatalog._();

  static const Map<String, String> _avatarAssets = {
    'ocean_octopus': 'assets/images/mascots/octopus.png',
    'ocean_turtle': 'assets/images/mascots/turtle.png',
    'fox_avatar': 'assets/images/mascots/fox_ocean.png',
    'fox': 'assets/images/mascots/fox_ocean.png',
    'owl_avatar': 'assets/images/mascots/owl_ocean.png',
    'owl': 'assets/images/mascots/owl_ocean.png',
    'cosmetic_owl_avatar': 'assets/images/mascots/owl_ocean.png',
    'robot_avatar': 'assets/images/mascots/robot_ocean.png',
    'robot': 'assets/images/mascots/robot_ocean.png',
    'cosmetic_robot_avatar': 'assets/images/mascots/robot_ocean.png',
    'ocean_whale_pirate': 'assets/images/mascots/pirate_whale.png',
    'ocean_dragon': 'assets/images/mascots/sea_dragon.png',
    'ocean_phoenix': 'assets/images/mascots/phoenix.png',
    // Compatibility with players who selected the older four-mascot set.
    'bird': 'assets/images/mascots/bird.png',
    'bird_avatar': 'assets/images/mascots/bird.png',
    'cosmetic_bird_avatar': 'assets/images/mascots/bird.png',
    'cosmetic_fox_avatar': 'assets/images/mascots/fox_ocean.png',
  };

  static const List<String> worldAssets = [
    'assets/images/mascots/octopus.png',
    'assets/images/mascots/turtle.png',
    'assets/images/mascots/fox_ocean.png',
    'assets/images/mascots/owl_ocean.png',
    'assets/images/mascots/robot_ocean.png',
    'assets/images/mascots/pirate_whale.png',
    'assets/images/mascots/sea_dragon.png',
    'assets/images/mascots/phoenix.png',
  ];

  static String? assetForAvatar(String? key) => key == null ? null : _avatarAssets[key];

  static String? assetForCosmetic(String? key) => assetForAvatar(key);

  static String worldAssetAt(int index) => worldAssets[index % worldAssets.length];
}
