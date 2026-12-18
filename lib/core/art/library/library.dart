import '../art_asset.dart';
import 'animals.dart';
import 'backgrounds.dart';
import 'buildings.dart';
import 'characters.dart';
import 'crops.dart';
import 'decorations.dart';
import 'flowers.dart';
import 'orchard.dart';
import 'products.dart';
import 'props.dart';
import 'tools.dart';
import 'ui_art.dart';
import 'vehicles.dart';

/// Every painted asset in the game, by family.
List<ArtAsset> allArt() => [
      ...cropArt(),
      ...orchardArt(),
      ...flowerArt(),
      ...productArt(),
      ...toolArt(),
      ...animalArt(),
      ...characterArt(),
      ...vehicleArt(),
      ...buildingArt(),
      ...decorationArt(),
      ...propArt(),
      ...uiArt(),
      ...backgroundArt(),
    ];

/// Every animation rig.
List<RigDef> allRigs() => [
      ...animalRigs(),
      ...characterRigs(),
      ...vehicleRigs(),
    ];
