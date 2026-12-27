import 'tshirt_model.dart';
import 'logo_model.dart';

class DesignModel {
  final String id;
  final TShirtModel tshirt;
  final List<LogoModel> logos;
  final DateTime createdAt;
  final DateTime updatedAt;

  const DesignModel({
    required this.id,
    required this.tshirt,
    required this.logos,
    required this.createdAt,
    required this.updatedAt,
  });

  DesignModel copyWith({
    String? id,
    TShirtModel? tshirt,
    List<LogoModel>? logos,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return DesignModel(
      id: id ?? this.id,
      tshirt: tshirt ?? this.tshirt,
      logos: logos ?? this.logos,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  static DesignModel empty() {
    final now = DateTime.now();
    return DesignModel(
      id: '',
      tshirt: TShirtModel.defaultTShirt(),
      logos: const [],
      createdAt: now,
      updatedAt: now,
    );
  }
}