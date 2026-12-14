import 'package:flutter/material.dart';

const _avatarPalette = <Color>[
  Color(0xFF2563EB),
  Color(0xFF15803D),
  Color(0xFF7C3AED),
  Color(0xFFBE185D),
  Color(0xFFC2410C),
  Color(0xFF0F766E),
  Color(0xFF713F12),
  Color(0xFF475569),
  Color(0xFF4D7C0F),
  Color(0xFFB91C1C),
];

Color colorFromName(String name) {
  var hash = 0x811C9DC5;
  for (final codeUnit in name.trim().toLowerCase().codeUnits) {
    hash = ((hash ^ codeUnit) * 0x01000193) & 0xFFFFFFFF;
  }
  return _avatarPalette[hash % _avatarPalette.length];
}

class UserAvatar extends StatelessWidget {
  const UserAvatar({super.key, required this.name, this.radius = 20});

  final String name;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final trimmedName = name.trim();
    final initial = trimmedName.isEmpty
        ? '?'
        : String.fromCharCode(trimmedName.runes.first).toUpperCase();

    return CircleAvatar(
      radius: radius,
      backgroundColor: colorFromName(name),
      child: Text(
        initial,
        style: TextStyle(
          color: Colors.white,
          fontSize: radius * 0.8,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}
