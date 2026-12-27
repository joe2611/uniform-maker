import 'package:flutter/material.dart';

class AppConstants {
  static const String appName = 'Uniform Maker';

  static const double tabletMinWidth = 600;
  static const double largeTabletMinWidth = 900;

  static const double defaultPadding = 16.0;
  static const double smallPadding = 8.0;
  static const double largePadding = 24.0;

  static const double borderRadius = 12.0;
  static const double smallBorderRadius = 8.0;

  static const Duration animationDuration = Duration(milliseconds: 300);

  static const List<Color> presetColors = [
    Colors.white,
    Color(0xFF1A1A1A),
    Color(0xFFE53935),
    Color(0xFFD81B60),
    Color(0xFF8E24AA),
    Color(0xFF5E35B1),
    Color(0xFF3949AB),
    Color(0xFF1E88E5),
    Color(0xFF039BE5),
    Color(0xFF00ACC1),
    Color(0xFF00897B),
    Color(0xFF43A047),
    Color(0xFF7CB342),
    Color(0xFFC0CA33),
    Color(0xFFFDD835),
    Color(0xFFFFB300),
    Color(0xFFFB8C00),
    Color(0xFFF4511E),
    Color(0xFF6D4C41),
    Color(0xFF757575),
    Color(0xFF546E7A),
  ];

  static const Map<String, double> sizePrices = {
    'P': 29.99,
    'M': 29.99,
    'G': 32.99,
    'GG': 34.99,
    'XGG': 36.99,
  };
}