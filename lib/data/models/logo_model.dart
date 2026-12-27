import 'dart:typed_data';

class LogoModel {
  final String id;
  final String name;
  final String? imagePath;
  final Uint8List? imageBytes;
  final double x;
  final double y;
  final double scale;
  final double rotation;
  final int zIndex;

  const LogoModel({
    required this.id,
    required this.name,
    this.imagePath,
    this.imageBytes,
    this.x = 0.5,
    this.y = 0.35,
    this.scale = 1.0,
    this.rotation = 0.0,
    this.zIndex = 0,
  });

  LogoModel copyWith({
    String? id,
    String? name,
    String? imagePath,
    Uint8List? imageBytes,
    double? x,
    double? y,
    double? scale,
    double? rotation,
    int? zIndex,
  }) {
    return LogoModel(
      id: id ?? this.id,
      name: name ?? this.name,
      imagePath: imagePath ?? this.imagePath,
      imageBytes: imageBytes ?? this.imageBytes,
      x: x ?? this.x,
      y: y ?? this.y,
      scale: scale ?? this.scale,
      rotation: rotation ?? this.rotation,
      zIndex: zIndex ?? this.zIndex,
    );
  }

  bool get hasImage => imagePath != null || imageBytes != null;
}