import 'package:flutter/material.dart';

class WasteCategory {
  const WasteCategory({
    required this.name,
    required this.color,
    required this.icon,
  });

  final String name;
  final Color color;
  final IconData icon;

  static const all = <WasteCategory>[
    WasteCategory(
        name: 'PLASTIC', color: Color(0xFF176B45), icon: Icons.recycling),
    WasteCategory(
        name: 'PAPER',
        color: Color(0xFF2563A6),
        icon: Icons.description_outlined),
    WasteCategory(
        name: 'METAL',
        color: Color(0xFF9A702F),
        icon: Icons.inventory_2_outlined),
    WasteCategory(
        name: 'ORGANIC', color: Color(0xFF397B42), icon: Icons.eco_outlined),
  ];
}
