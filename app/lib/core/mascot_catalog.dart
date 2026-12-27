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
    // Legacy bird ownership is presented with the animated ocean phoenix
    // so the old 2D bird does not become a second, inconsistent mascot style.
    'bird': 'assets/images/mascots/phoenix.png',
    'bird_avatar': 'assets/images/mascots/phoenix.png',
    'cosmetic_bird_avatar': 'assets/images/mascots/phoenix.png',
    'cosmetic_fox_avatar': 'assets/images/mascots/fox_ocean.png',
  };

  static const Map<String, String> _modelAssets = {
    'ocean_octopus': 'assets/models/mascots/ocean_octopus.glb',
    'ocean_turtle': 'assets/models/mascots/ocean_turtle.glb',
    'fox_avatar': 'assets/models/mascots/ocean_fox.glb',
    'fox': 'assets/models/mascots/ocean_fox.glb',
    'cosmetic_fox_avatar': 'assets/models/mascots/ocean_fox.glb',
    'bird': 'assets/models/mascots/ocean_phoenix.glb',
    'bird_avatar': 'assets/models/mascots/ocean_phoenix.glb',
    'cosmetic_bird_avatar': 'assets/models/mascots/ocean_phoenix.glb',
    'owl_avatar': 'assets/models/mascots/ocean_owl.glb',
    'owl': 'assets/models/mascots/ocean_owl.glb',
    'cosmetic_owl_avatar': 'assets/models/mascots/ocean_owl.glb',
    'robot_avatar': 'assets/models/mascots/ocean_robot.glb',
    'robot': 'assets/models/mascots/ocean_robot.glb',
    'cosmetic_robot_avatar': 'assets/models/mascots/ocean_robot.glb',
    'ocean_whale_pirate': 'assets/models/mascots/pirate_whale.glb',
    'ocean_dragon': 'assets/models/mascots/ocean_dragon.glb',
    'ocean_phoenix': 'assets/models/mascots/ocean_phoenix.glb',
    // Standalone 3D previews for purchasable accessory slots.
    'ocean_hat': 'assets/models/mascots/ocean_hat.glb',
    'ocean_glasses': 'assets/models/mascots/ocean_glasses.glb',
    'ocean_outfit': 'assets/models/mascots/ocean_outfit.glb',
    'ocean_frame': 'assets/models/mascots/ocean_frame.glb',
    'ocean_background': 'assets/models/mascots/ocean_background.glb',
    'ocean_companion': 'assets/models/mascots/ocean_companion.glb',
    'ocean_win_effect': 'assets/models/mascots/ocean_win_effect.glb',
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

  static String? modelForAvatar(String? key) =>
      key == null ? null : _modelAssets[key];

  static String? modelForCosmetic(String? key) => modelForAvatar(key);

  static String worldAssetAt(int index) => worldAssets[index % worldAssets.length];
}
