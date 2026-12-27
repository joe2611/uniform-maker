import 'package:flutter/material.dart';

enum TShirtSize {
  p('P', 0.80, 0.70),
  m('M', 0.82, 0.72),
  g('G', 0.84, 0.74),
  gg('GG', 0.86, 0.76),
  xgg('XGG', 0.88, 0.78);

  final String label;
  final double widthRatio;
  final double heightRatio;

  const TShirtSize(this.label, this.widthRatio, this.heightRatio);
}

class TShirtModel {
  final String id;
  final String name;
  final Color color;
  final TShirtSize size;
  final double price;

  const TShirtModel({
    required this.id,
    required this.name,
    required this.color,
    required this.size,
    this.price = 29.99,
  });

  TShirtModel copyWith({
    String? id,
    String? name,
    Color? color,
    TShirtSize? size,
    double? price,
  }) {
    return TShirtModel(
      id: id ?? this.id,
      name: name ?? this.name,
      color: color ?? this.color,
      size: size ?? this.size,
      price: price ?? this.price,
    );
  }

  static TShirtModel defaultTShirt() {
    return TShirtModel(
      id: 'default',
      name: 'Camiseta',
      color: Colors.white,
      size: TShirtSize.m,
    );
  }
}