import 'package:flutter_test/flutter_test.dart';

import '../lib/core/mascot_catalog.dart';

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
      expect(AbqariMascotCatalog.assetForAvatar('bird_avatar'),
          'assets/images/mascots/bird.png');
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

    test('returns no image for unknown keys and cycles world art safely', () {
      expect(AbqariMascotCatalog.assetForAvatar('unknown'), isNull);
      expect(AbqariMascotCatalog.worldAssetAt(0),
          'assets/images/mascots/octopus.png');
      expect(AbqariMascotCatalog.worldAssetAt(8),
          'assets/images/mascots/octopus.png');
    });
  });
}
