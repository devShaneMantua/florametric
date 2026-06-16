enum SunlightProfile { high, low }

enum WaterProfile { high, medium, low }

class PlantProfileSelection {
  final String name;
  final SunlightProfile sunlight;
  final WaterProfile water;

  const PlantProfileSelection({
    required this.name,
    required this.sunlight,
    required this.water,
  });

  String get id => '${name}_${sunlight.name}_${water.name}';
}

class PlantProfiles {
  static const options = <PlantProfileSelection>[
    PlantProfileSelection(
      name: 'Tropical (Bright / Moist)',
      sunlight: SunlightProfile.high,
      water: WaterProfile.high,
    ),
    PlantProfileSelection(
      name: 'Tropical (Low light / Moist)',
      sunlight: SunlightProfile.low,
      water: WaterProfile.high,
    ),
    PlantProfileSelection(
      name: 'Hardy (Bright / Moderate)',
      sunlight: SunlightProfile.high,
      water: WaterProfile.medium,
    ),
    PlantProfileSelection(
      name: 'Succulent (Bright / Dry)',
      sunlight: SunlightProfile.high,
      water: WaterProfile.low,
    ),
    PlantProfileSelection(
      name: 'Shade (Low light / Dry)',
      sunlight: SunlightProfile.low,
      water: WaterProfile.low,
    ),
  ];

  static PlantProfileSelection defaultOption() => options.first;
}
