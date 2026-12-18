import 'package:flutter/material.dart';

/// Cute chibi pixel-art animal icon for each type — replaces emoji everywhere
/// (map markers, chips, tiles) with the 256px transparent PNG set in
/// assets/animals/. Size is in logical pixels; medium filter quality keeps
/// crisp pixel outlines clean at small sizes.
class AnimalFace extends StatelessWidget {
  final String animalType;
  final double size;

  const AnimalFace({super.key, required this.animalType, this.size = 32});

  static const Map<String, String> _paths = {
    'Cat': 'assets/animals/cat.png',
    'Dog': 'assets/animals/dog.png',
    'Rabbit': 'assets/animals/rabbit.png',
    'Ferret': 'assets/animals/ferret.png',
    'Hamster': 'assets/animals/hamster.png',
    'Other': 'assets/animals/other.png',
  };

  @override
  Widget build(BuildContext context) {
    final path = _paths[animalType] ?? _paths['Other']!;
    return Image.asset(
      path,
      width: size,
      height: size,
      fit: BoxFit.contain,
      filterQuality: FilterQuality.medium,
      errorBuilder: (context, error, stackTrace) =>
          const Text('🐾', style: TextStyle(fontSize: 24)),
    );
  }
}
