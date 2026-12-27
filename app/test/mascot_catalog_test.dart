import 'package:flutter_test/flutter_test.dart';

import 'package:alabqari/core/mascot_catalog.dart';

void main() {
  group('AbqariMascotCatalog', () {
    test('maps all eight ocean characters to bundled artwork', () {
      const expected = <String, String>{
        'ocean_octopus': 'assets/images/mascots/octopus.png',
        'ocean_turtle': 'assets/images/mascots/turtle.png',
        'fox_avatar': 'assets/images/mascots/fox_ocean.png',
        'owl_avatar': 'assets/images/mascots/owl_ocean.png',
        'robot_avatar': 'assets/images/mascots/robot_ocean.png',
        'ocean_whale_pirate': 'assets/images/mascots/pirate_whale.png',
        'ocean_dragon': 'assets/images/mascots/sea_dragon.png',
        'ocean_phoenix': 'assets/images/mascots/phoenix.png',
      };
      for (final entry in expected.entries) {
        expect(AbqariMascotCatalog.assetForAvatar(entry.key), entry.value);
      }
    });

    test('keeps legacy profile avatar keys mapped', () {
      // Legacy bird profiles keep their saved identity while using the
      // unified ocean-phoenix artwork and animated model.
      expect(AbqariMascotCatalog.assetForAvatar('bird_avatar'),
          'assets/images/mascots/phoenix.png');
      expect(AbqariMascotCatalog.assetForAvatar('cosmetic_bird_avatar'),
          'assets/images/mascots/phoenix.png');
      expect(AbqariMascotCatalog.assetForAvatar('fox'),
          'assets/images/mascots/fox_ocean.png');
      expect(AbqariMascotCatalog.assetForAvatar('owl'),
          'assets/images/mascots/owl_ocean.png');
      expect(AbqariMascotCatalog.assetForAvatar('cosmetic_owl_avatar'),
          'assets/images/mascots/owl_ocean.png');
      expect(AbqariMascotCatalog.assetForAvatar('robot'),
          'assets/images/mascots/robot_ocean.png');
      expect(AbqariMascotCatalog.assetForAvatar('cosmetic_robot_avatar'),
          'assets/images/mascots/robot_ocean.png');
    });

    test('maps all eight ocean characters and legacy aliases to GLB models', () {
      const expected = <String, String>{
        'ocean_octopus': 'assets/models/mascots/ocean_octopus.glb',
        'ocean_turtle': 'assets/models/mascots/ocean_turtle.glb',
        'fox_avatar': 'assets/models/mascots/ocean_fox.glb',
        'owl_avatar': 'assets/models/mascots/ocean_owl.glb',
        'robot_avatar': 'assets/models/mascots/ocean_robot.glb',
        'ocean_whale_pirate': 'assets/models/mascots/pirate_whale.glb',
        'ocean_dragon': 'assets/models/mascots/ocean_dragon.glb',
        'ocean_phoenix': 'assets/models/mascots/ocean_phoenix.glb',
      };
      for (final entry in expected.entries) {
        expect(AbqariMascotCatalog.modelForAvatar(entry.key), entry.value);
      }
      expect(AbqariMascotCatalog.modelForAvatar('fox'), expected['fox_avatar']);
      expect(AbqariMascotCatalog.modelForAvatar('owl'), expected['owl_avatar']);
      expect(AbqariMascotCatalog.modelForAvatar('robot'), expected['robot_avatar']);
      const accessories = <String, String>{
        'ocean_hat': 'assets/models/mascots/ocean_hat.glb',
        'ocean_glasses': 'assets/models/mascots/ocean_glasses.glb',
        'ocean_outfit': 'assets/models/mascots/ocean_outfit.glb',
        'ocean_frame': 'assets/models/mascots/ocean_frame.glb',
        'ocean_background': 'assets/models/mascots/ocean_background.glb',
        'ocean_companion': 'assets/models/mascots/ocean_companion.glb',
        'ocean_win_effect': 'assets/models/mascots/ocean_win_effect.glb',
      };
      for (final entry in accessories.entries) {
        expect(AbqariMascotCatalog.modelForCosmetic(entry.key), entry.value);
      }
      expect(AbqariMascotCatalog.modelForAvatar('bird_avatar'),
          expected['ocean_phoenix']);
      expect(AbqariMascotCatalog.modelForAvatar('cosmetic_bird_avatar'),
          expected['ocean_phoenix']);
      expect(AbqariMascotCatalog.modelForAvatar('unknown'), isNull);
    });

    test('returns no image for unknown keys and cycles world art safely', () {
      expect(AbqariMascotCatalog.assetForAvatar('unknown'), isNull);
      expect(AbqariMascotCatalog.worldAssetAt(0),
          'assets/images/mascots/octopus.png');
      expect(AbqariMascotCatalog.worldAssetAt(8),
          'assets/images/mascots/octopus.png');
    });
  });
}
