import 'dart:convert';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../shared/utils/download.dart';

enum SleeveType { curta, longa, raglan }

extension SleeveTypeX on SleeveType {
  String get label {
    switch (this) {
      case SleeveType.curta:
        return 'Curta';
      case SleeveType.longa:
        return 'Longa';
      case SleeveType.raglan:
        return 'Raglan';
    }
  }

  String get key => name;

  static SleeveType fromKey(String? key) {
    for (final v in SleeveType.values) {
      if (v.name == key) return v;
    }
    return SleeveType.curta;
  }
}

enum ShirtSide { frente, costas }

extension ShirtSideX on ShirtSide {
  String get label => this == ShirtSide.frente ? 'Frente' : 'Costas';
  String get key => name;
}

final designProvider =
    StateNotifierProvider<DesignNotifier, DesignState>((ref) {
  return DesignNotifier();
});

class DesignState {
  final Color tshirtColor;
  final String tshirtSize;
  final List<PlacedLogo> frontLogos;
  final List<PlacedLogo> backLogos;
  final String? selectedLogoId;
  final String designName;
  final SleeveType sleeveType;
  final ShirtSide activeSide;

  const DesignState({
    this.tshirtColor = Colors.white,
    this.tshirtSize = 'M',
    this.frontLogos = const [],
    this.backLogos = const [],
    this.selectedLogoId,
    this.designName = 'Meu design',
    this.sleeveType = SleeveType.curta,
    this.activeSide = ShirtSide.frente,
  });

  List<PlacedLogo> get logos =>
      activeSide == ShirtSide.frente ? frontLogos : backLogos;

  DesignState copyWith({
    Color? tshirtColor,
    String? tshirtSize,
    List<PlacedLogo>? frontLogos,
    List<PlacedLogo>? backLogos,
    String? selectedLogoId,
    bool clearSelection = false,
    String? designName,
    SleeveType? sleeveType,
    ShirtSide? activeSide,
  }) {
    return DesignState(
      tshirtColor: tshirtColor ?? this.tshirtColor,
      tshirtSize: tshirtSize ?? this.tshirtSize,
      frontLogos: frontLogos ?? this.frontLogos,
      backLogos: backLogos ?? this.backLogos,
      selectedLogoId:
          clearSelection ? null : (selectedLogoId ?? this.selectedLogoId),
      designName: designName ?? this.designName,
      sleeveType: sleeveType ?? this.sleeveType,
      activeSide: activeSide ?? this.activeSide,
    );
  }

  Map<String, dynamic> toJson() => {
        'tshirtColor': tshirtColor.toARGB32(),
        'tshirtSize': tshirtSize,
        'designName': designName,
        'sleeveType': sleeveType.key,
        'frontLogos': frontLogos.map((l) => l.toJson()).toList(),
        'backLogos': backLogos.map((l) => l.toJson()).toList(),
      };

  factory DesignState.fromJson(Map<String, dynamic> json) {
    // backward compat: old format had "logos"
    final oldLogos = (json['logos'] as List<dynamic>? ?? [])
        .map((e) => PlacedLogo.fromJson(e as Map<String, dynamic>))
        .toList();
    final front = json['frontLogos'] != null
        ? (json['frontLogos'] as List<dynamic>)
            .map((e) => PlacedLogo.fromJson(e as Map<String, dynamic>))
            .toList()
        : oldLogos;
    final back = json['backLogos'] != null
        ? (json['backLogos'] as List<dynamic>)
            .map((e) => PlacedLogo.fromJson(e as Map<String, dynamic>))
            .toList()
        : <PlacedLogo>[];
    return DesignState(
      tshirtColor: Color(json['tshirtColor'] as int? ?? Colors.white.toARGB32()),
      tshirtSize: json['tshirtSize'] as String? ?? 'M',
      designName: json['designName'] as String? ?? 'Meu design',
      sleeveType: SleeveTypeX.fromKey(json['sleeveType'] as String?),
      frontLogos: front,
      backLogos: back,
    );
  }
}

class PlacedLogo {
  final String id;
  final String name;
  final Uint8List? imageBytes;
  final double x;
  final double y;
  final double scale;
  final double rotation;

  const PlacedLogo({
    required this.id,
    this.name = 'Logo',
    this.imageBytes,
    this.x = 0.5,
    this.y = 0.38,
    this.scale = 0.8,
    this.rotation = 0.0,
  });

  PlacedLogo copyWith({
    String? id,
    String? name,
    Uint8List? imageBytes,
    double? x,
    double? y,
    double? scale,
    double? rotation,
  }) {
    return PlacedLogo(
      id: id ?? this.id,
      name: name ?? this.name,
      imageBytes: imageBytes ?? this.imageBytes,
      x: x ?? this.x,
      y: y ?? this.y,
      scale: scale ?? this.scale,
      rotation: rotation ?? this.rotation,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'imageBytes': imageBytes != null ? base64Encode(imageBytes!) : null,
        'x': x,
        'y': y,
        'scale': scale,
        'rotation': rotation,
      };

  factory PlacedLogo.fromJson(Map<String, dynamic> json) {
    final bytesStr = json['imageBytes'] as String?;
    return PlacedLogo(
      id: json['id'] as String? ?? DateTime.now().millisecondsSinceEpoch.toString(),
      name: json['name'] as String? ?? 'Logo',
      imageBytes: bytesStr != null ? base64Decode(bytesStr) : null,
      x: (json['x'] as num?)?.toDouble() ?? 0.5,
      y: (json['y'] as num?)?.toDouble() ?? 0.38,
      scale: (json['scale'] as num?)?.toDouble() ?? 0.8,
      rotation: (json['rotation'] as num?)?.toDouble() ?? 0.0,
    );
  }
}

class DesignNotifier extends StateNotifier<DesignState> {
  DesignNotifier() : super(const DesignState());

  static const _storageKey = 'uniform_maker_designs_v2';
  static const _lastKey = 'uniform_maker_last_v2';

  void setTshirtColor(Color color) => state = state.copyWith(tshirtColor: color);
  void setTshirtSize(String size) => state = state.copyWith(tshirtSize: size);
  void setDesignName(String name) => state = state.copyWith(designName: name);
  void setSleeveType(SleeveType type) => state = state.copyWith(sleeveType: type);
  void setActiveSide(ShirtSide side) => state = state.copyWith(activeSide: side, clearSelection: true);

  List<PlacedLogo> _currentLogos() => state.activeSide == ShirtSide.frente ? state.frontLogos : state.backLogos;

  void _setCurrentLogos(List<PlacedLogo> logos) {
    if (state.activeSide == ShirtSide.frente) {
      state = state.copyWith(frontLogos: logos);
    } else {
      state = state.copyWith(backLogos: logos);
    }
  }

  void addLogo(Uint8List? bytes, {String name = 'Logo'}) {
    final logo = PlacedLogo(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      name: name,
      imageBytes: bytes,
      x: 0.5,
      y: 0.38,
    );
    _setCurrentLogos([..._currentLogos(), logo]);
    state = state.copyWith(selectedLogoId: logo.id);
  }

  void updateLogoPosition(String id, double x, double y) {
    _setCurrentLogos(_currentLogos().map((l) => l.id == id ? l.copyWith(x: x, y: y) : l).toList());
  }

  void updateLogoScale(String id, double scale) {
    _setCurrentLogos(_currentLogos().map((l) => l.id == id ? l.copyWith(scale: scale.clamp(0.2, 2.5)) : l).toList());
  }

  void updateLogoRotation(String id, double rotation) {
    _setCurrentLogos(_currentLogos().map((l) => l.id == id ? l.copyWith(rotation: rotation) : l).toList());
  }

  void selectLogo(String? id) => state = state.copyWith(selectedLogoId: id, clearSelection: id == null);

  void removeLogo(String id) {
    final updated = _currentLogos().where((l) => l.id != id).toList();
    _setCurrentLogos(updated);
    if (state.selectedLogoId == id) state = state.copyWith(clearSelection: true);
  }

  Future<void> saveDesign() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_storageKey);
    final Map<String, dynamic> all = raw != null ? (jsonDecode(raw) as Map<String, dynamic>) : {};
    all[state.designName] = state.toJson();
    await prefs.setString(_storageKey, jsonEncode(all));
    await prefs.setString(_lastKey, state.designName);
  }

  Future<List<String>> listSavedDesigns() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_storageKey);
    if (raw == null) return [];
    final all = jsonDecode(raw) as Map<String, dynamic>;
    final names = all.keys.toList()..sort();
    return names;
  }

  Future<void> loadDesign(String name) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_storageKey);
    if (raw == null) return;
    final all = jsonDecode(raw) as Map<String, dynamic>;
    final data = all[name];
    if (data is Map<String, dynamic>) {
      state = DesignState.fromJson(data);
      await prefs.setString(_lastKey, name);
    }
  }

  Future<void> deleteDesign(String name) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_storageKey);
    if (raw == null) return;
    final all = jsonDecode(raw) as Map<String, dynamic>;
    all.remove(name);
    await prefs.setString(_storageKey, jsonEncode(all));
  }

  Future<void> loadLast() async {
    final prefs = await SharedPreferences.getInstance();
    final last = prefs.getString(_lastKey);
    if (last != null) await loadDesign(last);
  }
}

class DesignerScreen extends ConsumerStatefulWidget {
  const DesignerScreen({super.key});

  @override
  ConsumerState<DesignerScreen> createState() => _DesignerScreenState();
}

class _DesignerScreenState extends ConsumerState<DesignerScreen> {
  final GlobalKey _canvasKey = GlobalKey();
  final ImagePicker _picker = ImagePicker();
  bool _exporting = false;

  @override
  void initState() {
    super.initState();
    Future.microtask(() => ref.read(designProvider.notifier).loadLast());
  }

  @override
  Widget build(BuildContext context) {
    final design = ref.watch(designProvider);
    final screenWidth = MediaQuery.of(context).size.width;
    final isWide = screenWidth >= 980;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Uniform Maker'),
        actions: [
          IconButton(
            tooltip: 'Carregar design',
            icon: const Icon(Icons.folder_open_outlined),
            onPressed: _openLoadDialog,
          ),
          IconButton(
            tooltip: 'Salvar design',
            icon: const Icon(Icons.save_outlined),
            onPressed: _saveDesign,
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
            child: FilledButton.icon(
              onPressed: _exporting ? null : _exportPng,
              icon: _exporting
                  ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                  : const Icon(Icons.download),
              label: const Text('Baixar PNG (frente + costas)'),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: isWide ? _buildWideLayout(context, design) : _buildNarrowLayout(context, design),
      ),
    );
  }

  Widget _buildWideLayout(BuildContext context, DesignState design) {
    return Row(
      children: [
        Expanded(flex: 3, child: _buildCanvasArea(context, design)),
        Container(
          width: 360,
          decoration: BoxDecoration(
            color: Colors.grey.shade50,
            border: Border(left: BorderSide(color: Colors.grey.shade200)),
          ),
          child: _buildControlsPanel(context, design),
        ),
      ],
    );
  }

  Widget _buildNarrowLayout(BuildContext context, DesignState design) {
    return Column(
      children: [
        Expanded(flex: 3, child: _buildCanvasArea(context, design)),
        Container(
          constraints: const BoxConstraints(maxHeight: 360),
          decoration: BoxDecoration(
            color: Colors.grey.shade50,
            border: Border(top: BorderSide(color: Colors.grey.shade200)),
          ),
          child: _buildControlsPanel(context, design),
        ),
      ],
    );
  }

  Widget _buildCanvasArea(BuildContext context, DesignState design) {
    return Container(
      color: const Color(0xFFF3F3F6),
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          Expanded(
            child: Center(
              child: AspectRatio(
                aspectRatio: 0.72,
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    return GestureDetector(
                      onTapDown: (_) => ref.read(designProvider.notifier).selectLogo(null),
                      child: RepaintBoundary(
                        key: _canvasKey,
                        child: Container(
                          color: const Color(0xFFF3F3F6),
                          child: Stack(
                            children: [
                              Positioned.fill(
                                child: CustomPaint(
                                  painter: TShirtPainter(
                                    color: design.tshirtColor,
                                    sizeLabel: design.tshirtSize,
                                    sleeveType: design.sleeveType,
                                    side: design.activeSide,
                                  ),
                                ),
                              ),
                              ...design.logos.map((logo) => _buildDraggableLogo(
                                    context,
                                    logo,
                                    constraints,
                                    isSelected: logo.id == design.selectedLogoId,
                                  )),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          _buildSideToggle(design),
          const SizedBox(height: 4),
          Text(
            design.activeSide == ShirtSide.frente
                ? 'Editando a frente da camiseta'
                : 'Editando as costas da camiseta',
            style: TextStyle(color: Colors.grey.shade700, fontSize: 13),
          ),
        ],
      ),
    );
  }

  Widget _buildSideToggle(DesignState design) {
    return SegmentedButton<ShirtSide>(
      segments: const [
        ButtonSegment(value: ShirtSide.frente, label: Text('Frente'), icon: Icon(Icons.checkroom_outlined)),
        ButtonSegment(value: ShirtSide.costas, label: Text('Costas'), icon: Icon(Icons.flip_to_back_outlined)),
      ],
      selected: {design.activeSide},
      onSelectionChanged: (s) => ref.read(designProvider.notifier).setActiveSide(s.first),
      showSelectedIcon: false,
    );
  }

  Widget _buildDraggableLogo(BuildContext context, PlacedLogo logo, BoxConstraints constraints, {bool isSelected = false}) {
    final base = constraints.maxWidth * 0.28;
    final w = base * logo.scale;
    final h = base * logo.scale;
    final left = (logo.x * constraints.maxWidth) - (w / 2);
    final top = (logo.y * constraints.maxHeight) - (h / 2);

    return Positioned(
      left: left,
      top: top,
      child: GestureDetector(
        onTap: () => ref.read(designProvider.notifier).selectLogo(logo.id),
        onPanUpdate: (details) {
          final newX = (left + (w / 2) + details.delta.dx) / constraints.maxWidth;
          final newY = (top + (h / 2) + details.delta.dy) / constraints.maxHeight;
          ref.read(designProvider.notifier).updateLogoPosition(
                logo.id,
                newX.clamp(0.15, 0.85),
                newY.clamp(0.15, 0.90),
              );
        },
        child: Transform.rotate(
          angle: logo.rotation * 3.1415926535 / 180,
          child: Container(
            width: w,
            height: h,
            decoration: BoxDecoration(
              border: isSelected ? Border.all(color: const Color(0xFF5E35B1), width: 2) : null,
              borderRadius: BorderRadius.circular(4),
            ),
            child: logo.imageBytes != null
                ? Image.memory(logo.imageBytes!, fit: BoxFit.contain, filterQuality: FilterQuality.medium)
                : Container(
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.7),
                      borderRadius: BorderRadius.circular(4),
                      border: Border.all(color: Colors.grey.shade400),
                    ),
                    child: Icon(Icons.image_outlined, size: w * 0.4, color: Colors.grey.shade500),
                  ),
          ),
        ),
      ),
    );
  }

  Widget _buildControlsPanel(BuildContext context, DesignState design) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildNameSection(context, design),
          const SizedBox(height: 20),
          _buildColorSection(context, design),
          const SizedBox(height: 20),
          _buildSizeSection(context, design),
          const SizedBox(height: 20),
          _buildSleeveSection(context, design),
          const SizedBox(height: 20),
          _buildLogoSection(context, design),
          if (design.selectedLogoId != null) ...[
            const SizedBox(height: 20),
            _buildLogoControls(context, design),
          ],
          const SizedBox(height: 24),
          _buildHints(),
        ],
      ),
    );
  }

  Widget _buildNameSection(BuildContext context, DesignState design) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Nome do design', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 16)),
        const SizedBox(height: 8),
        TextFormField(
          key: ValueKey('name-${design.designName}'),
          initialValue: design.designName,
          decoration: const InputDecoration(hintText: 'Ex.: Uniforme Time A', prefixIcon: Icon(Icons.badge_outlined)),
          onChanged: (v) => ref.read(designProvider.notifier).setDesignName(v.isEmpty ? 'Meu design' : v),
        ),
      ],
    );
  }

  Widget _buildColorSection(BuildContext context, DesignState design) {
    const colors = [
      Colors.white, Color(0xFF1A1A1A), Color(0xFFE53935), Color(0xFFD81B60),
      Color(0xFF8E24AA), Color(0xFF5E35B1), Color(0xFF3949AB), Color(0xFF1E88E5),
      Color(0xFF00ACC1), Color(0xFF00897B), Color(0xFF43A047), Color(0xFFFFB300),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Cor da camiseta', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 16)),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: colors.map((color) {
            final isSelected = design.tshirtColor.toARGB32() == color.toARGB32();
            return GestureDetector(
              onTap: () => ref.read(designProvider.notifier).setTshirtColor(color),
              child: Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: color,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: isSelected ? const Color(0xFF5E35B1) : Colors.grey.shade300,
                    width: isSelected ? 3 : 1,
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }

  Widget _buildSizeSection(BuildContext context, DesignState design) {
    const sizes = ['P', 'M', 'G', 'GG', 'XGG'];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Tamanho', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 16)),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: sizes.map((size) {
            final isSelected = design.tshirtSize == size;
            return ChoiceChip(
              label: Text(size),
              selected: isSelected,
              onSelected: (_) => ref.read(designProvider.notifier).setTshirtSize(size),
            );
          }).toList(),
        ),
      ],
    );
  }

  Widget _buildSleeveSection(BuildContext context, DesignState design) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Modelo da manga', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 16)),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: SleeveType.values.map((type) {
            return ChoiceChip(
              label: Text(type.label),
              selected: design.sleeveType == type,
              onSelected: (_) => ref.read(designProvider.notifier).setSleeveType(type),
            );
          }).toList(),
        ),
      ],
    );
  }

  Widget _buildLogoSection(BuildContext context, DesignState design) {
    final sideLabel = design.activeSide.label.toLowerCase();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Logotipos ($sideLabel)', style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 16)),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: _pickLogo,
                icon: const Icon(Icons.add_photo_alternate_outlined),
                label: const Text('Adicionar imagem'),
              ),
            ),
            if (design.selectedLogoId != null) ...[
              const SizedBox(width: 8),
              IconButton.filledTonal(
                tooltip: 'Remover logo selecionado',
                onPressed: () => ref.read(designProvider.notifier).removeLogo(design.selectedLogoId!),
                icon: const Icon(Icons.delete_outline),
              ),
            ],
          ],
        ),
        if (design.logos.isNotEmpty) ...[
          const SizedBox(height: 12),
          SizedBox(
            height: 64,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              itemCount: design.logos.length,
              itemBuilder: (context, index) {
                final logo = design.logos[index];
                final isSelected = logo.id == design.selectedLogoId;
                return GestureDetector(
                  onTap: () => ref.read(designProvider.notifier).selectLogo(logo.id),
                  child: Container(
                    width: 64,
                    height: 64,
                    margin: const EdgeInsets.only(right: 8),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      border: Border.all(
                        color: isSelected ? const Color(0xFF5E35B1) : Colors.grey.shade300,
                        width: isSelected ? 2 : 1,
                      ),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: logo.imageBytes != null
                        ? Image.memory(logo.imageBytes!, fit: BoxFit.cover)
                        : const Icon(Icons.image_outlined),
                  ),
                );
              },
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildLogoControls(BuildContext context, DesignState design) {
    final selected = design.logos.where((l) => l.id == design.selectedLogoId);
    if (selected.isEmpty) return const SizedBox.shrink();
    final logo = selected.first;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Ajustar logotipo', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 16)),
        const SizedBox(height: 8),
        _sliderRow(label: 'Tamanho', value: logo.scale, min: 0.2, max: 2.5,
          onChanged: (v) => ref.read(designProvider.notifier).updateLogoScale(logo.id, v)),
        _sliderRow(label: 'Rotação', value: logo.rotation, min: -180, max: 180,
          onChanged: (v) => ref.read(designProvider.notifier).updateLogoRotation(logo.id, v)),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            onPressed: () => ref.read(designProvider.notifier).updateLogoRotation(logo.id, 0),
            icon: const Icon(Icons.restart_alt),
            label: const Text('Zerar rotação'),
          ),
        ),
      ],
    );
  }

  Widget _sliderRow({required String label, required double value, required double min, required double max, required ValueChanged<double> onChanged}) {
    return Row(
      children: [
        SizedBox(width: 70, child: Text(label)),
        Expanded(child: Slider(value: value.clamp(min, max), min: min, max: max, onChanged: onChanged)),
      ],
    );
  }

  Widget _buildHints() {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12), border: Border.all(color: Colors.grey.shade200)),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Dicas', style: TextStyle(fontWeight: FontWeight.w600)),
          SizedBox(height: 6),
          Text('• Arraste o logo sobre a camiseta para posicionar.'),
          Text('• Use "Frente / Costas" abaixo da camiseta para editar cada lado.'),
          Text('• O PNG baixado sai com frente e costas juntas.'),
          Text('• "Salvar" guarda o design no navegador.'),
        ],
      ),
    );
  }

  Future<void> _pickLogo() async {
    try {
      final XFile? file = await _picker.pickImage(source: ImageSource.gallery, maxWidth: 2000, imageQuality: 95);
      if (file == null) return;
      final bytes = await file.readAsBytes();
      ref.read(designProvider.notifier).addLogo(bytes, name: file.name);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Não foi possível carregar a imagem: $e')));
    }
  }

  Future<void> _saveDesign() async {
    final name = ref.read(designProvider).designName.trim();
    if (name.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Dê um nome ao design antes de salvar.')));
      return;
    }
    await ref.read(designProvider.notifier).saveDesign();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Design "$name" salvo.')));
  }

  Future<void> _openLoadDialog() async {
    final notifier = ref.read(designProvider.notifier);
    final names = await notifier.listSavedDesigns();
    if (!mounted) return;
    showDialog<void>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Carregar design'),
          content: SizedBox(
            width: 420,
            child: names.isEmpty
                ? const Text('Nenhum design salvo ainda.')
                : ListView.separated(
                    shrinkWrap: true,
                    itemCount: names.length,
                    separatorBuilder: (_, __) => const Divider(height: 1),
                    itemBuilder: (context, index) {
                      final name = names[index];
                      return ListTile(
                        title: Text(name),
                        leading: const Icon(Icons.checkroom_outlined),
                        onTap: () async {
                          await notifier.loadDesign(name);
                          if (context.mounted) Navigator.pop(context);
                        },
                        trailing: IconButton(
                          icon: const Icon(Icons.delete_outline),
                          tooltip: 'Excluir',
                          onPressed: () async {
                            await notifier.deleteDesign(name);
                            if (context.mounted) Navigator.pop(context);
                            _openLoadDialog();
                          },
                        ),
                      );
                    },
                  ),
          ),
          actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('Fechar'))],
        );
      },
    );
  }

  Future<ui.Image> _decodeImage(Uint8List bytes) async {
    final codec = await ui.instantiateImageCodec(bytes);
    final frame = await codec.getNextFrame();
    return frame.image;
  }

  Future<void> _exportPng() async {
    setState(() => _exporting = true);
    try {
      ref.read(designProvider.notifier).selectLogo(null);
      await Future<void>.delayed(const Duration(milliseconds: 30));
      final design = ref.read(designProvider);

      const double sideW = 900;
      const double sideH = 1250;
      const double gap = 80;
      const double padding = 60;
      const double labelH = 70;
      const double totalW = padding * 2 + sideW * 2 + gap;
      const double totalH = padding * 2 + labelH + sideH + 60;

      final recorder = ui.PictureRecorder();
      final canvas = Canvas(recorder);

      // background
      final bgPaint = Paint()..color = const Color(0xFFF3F3F6);
      canvas.drawRect(Rect.fromLTWH(0, 0, totalW, totalH), bgPaint);

      // title
      final titleTp = _textPainter(
        design.designName.isEmpty ? 'Uniform Maker' : design.designName,
        fontSize: 36,
        color: const Color(0xFF222222),
        weight: FontWeight.w700,
      );
      titleTp.paint(canvas, Offset((totalW - titleTp.width) / 2, 28));

      // draw front and back
      await _drawSide(canvas, design, ShirtSide.frente, Offset(padding, padding + labelH), const Size(sideW, sideH));
      await _drawSide(canvas, design, ShirtSide.costas, Offset(padding + sideW + gap, padding + labelH), const Size(sideW, sideH));

      // footer
      final footerTp = _textPainter(
        'Tamanho ${design.tshirtSize} • Manga ${design.sleeveType.label}',
        fontSize: 24,
        color: const Color(0xFF666666),
        weight: FontWeight.w500,
      );
      footerTp.paint(canvas, Offset((totalW - footerTp.width) / 2, totalH - 50));

      final picture = recorder.endRecording();
      final img = await picture.toImage(totalW.toInt(), totalH.toInt());
      final byteData = await img.toByteData(format: ui.ImageByteFormat.png);
      if (byteData == null) throw Exception('Falha ao gerar imagem.');
      final bytes = byteData.buffer.asUint8List();
      final name = design.designName.trim().isEmpty ? 'uniform-maker' : design.designName.trim().replaceAll(' ', '_');
      await downloadPng(bytes, '$name-frente-costas.png');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('PNG (frente + costas) gerado com sucesso.')));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Erro ao exportar: $e')));
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }

  TextPainter _textPainter(String text, {required double fontSize, required Color color, FontWeight weight = FontWeight.w400}) {
    final tp = TextPainter(
      text: TextSpan(text: text, style: TextStyle(color: color, fontSize: fontSize, fontWeight: weight)),
      textDirection: TextDirection.ltr,
    )..layout();
    return tp;
  }

  Future<void> _drawSide(Canvas canvas, DesignState design, ShirtSide side, Offset origin, Size size) async {
    canvas.save();
    canvas.translate(origin.dx, origin.dy);

    // label
    final label = _textPainter(side.label, fontSize: 30, color: const Color(0xFF444444), weight: FontWeight.w600);
    label.paint(canvas, Offset((size.width - label.width) / 2, 0));

    final shirtTop = 50.0;
    final shirtSize = Size(size.width, size.height - shirtTop);
    canvas.save();
    canvas.translate(0, shirtTop);

    // paint shirt
    final painter = TShirtPainter(
      color: design.tshirtColor,
      sizeLabel: design.tshirtSize,
      sleeveType: design.sleeveType,
      side: side,
    );
    painter.paint(canvas, shirtSize);

    // logos
    final logos = side == ShirtSide.frente ? design.frontLogos : design.backLogos;
    for (final logo in logos) {
      if (logo.imageBytes == null) continue;
      final uiImage = await _decodeImage(logo.imageBytes!);
      final base = shirtSize.width * 0.28;
      final w = base * logo.scale;
      final h = base * logo.scale;
      final cx = logo.x * shirtSize.width;
      final cy = logo.y * shirtSize.height;
      final dst = Rect.fromCenter(center: Offset(cx, cy), width: w, height: h);

      canvas.save();
      canvas.translate(cx, cy);
      canvas.rotate(logo.rotation * 3.1415926535 / 180);
      canvas.translate(-cx, -cy);
      final src = Rect.fromLTWH(0, 0, uiImage.width.toDouble(), uiImage.height.toDouble());
      canvas.drawImageRect(uiImage, src, dst, Paint()..filterQuality = FilterQuality.medium);
      canvas.restore();
    }

    canvas.restore();
    canvas.restore();
  }
}

class TShirtPainter extends CustomPainter {
  final Color color;
  final String sizeLabel;
  final SleeveType sleeveType;
  final ShirtSide side;

  TShirtPainter({
    required this.color,
    required this.sizeLabel,
    required this.sleeveType,
    required this.side,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final cx = w / 2;

    final fill = Paint()
      ..color = color
      ..style = PaintingStyle.fill;
    final stroke = Paint()
      ..color = Colors.grey.shade500
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8
      ..strokeJoin = StrokeJoin.round;
    final detail = Paint()
      ..color = Colors.grey.shade500
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;

    // Proportions
    final neckHalf = w * 0.16;
    final shoulderY = h * 0.13;
    final collarDrop = side == ShirtSide.frente ? h * 0.20 : h * 0.155;
    final shoulderOuterX = w * 0.36;
    final armpitY = h * 0.34;
    final armpitX = w * 0.36;
    final hemY = h * 0.90;
    final hemHalf = w * 0.38;
    final sleeveTipX = w * 0.50;

    Path bodyPath() {
      final p = Path();
      // start left neck
      p.moveTo(cx - neckHalf, shoulderY);
      // left shoulder
      p.quadraticBezierTo(cx - neckHalf - w * 0.08, shoulderY + h * 0.01, cx - shoulderOuterX, shoulderY + h * 0.05);

      if (sleeveType == SleeveType.longa) {
        // long sleeve left
        p.lineTo(cx - sleeveTipX, h * 0.30);
        p.lineTo(cx - w * 0.44, h * 0.74); // outer cuff
        p.quadraticBezierTo(cx - w * 0.40, h * 0.76, cx - w * 0.36, h * 0.74); // cuff
        p.lineTo(cx - armpitX, armpitY); // inner sleeve up to armpit
      } else {
        // short / raglan outer sleeve
        p.lineTo(cx - sleeveTipX, h * 0.26);
        p.quadraticBezierTo(cx - sleeveTipX + w * 0.01, h * 0.33, cx - w * 0.44, h * 0.36);
        p.lineTo(cx - armpitX, armpitY);
      }

      // left side body
      p.quadraticBezierTo(cx - armpitX - w * 0.01, h * 0.62, cx - hemHalf, hemY);
      // hem
      p.quadraticBezierTo(cx, hemY + h * 0.015, cx + hemHalf, hemY);
      // right side body
      p.quadraticBezierTo(cx + armpitX + w * 0.01, h * 0.62, cx + armpitX, armpitY);

      if (sleeveType == SleeveType.longa) {
        // long sleeve right
        p.lineTo(cx + w * 0.36, h * 0.74);
        p.quadraticBezierTo(cx + w * 0.40, h * 0.76, cx + w * 0.44, h * 0.74);
        p.lineTo(cx + sleeveTipX, h * 0.30);
      } else {
        // short / raglan right
        p.lineTo(cx + w * 0.44, h * 0.36);
        p.quadraticBezierTo(cx + sleeveTipX - w * 0.01, h * 0.33, cx + sleeveTipX, h * 0.26);
      }

      // right shoulder to neck
      p.lineTo(cx + shoulderOuterX, shoulderY + h * 0.05);
      p.quadraticBezierTo(cx + neckHalf + w * 0.08, shoulderY + h * 0.01, cx + neckHalf, shoulderY);
      // collar
      p.quadraticBezierTo(cx, collarDrop, cx - neckHalf, shoulderY);
      p.close();
      return p;
    }

    final path = bodyPath();

    // shadow
    canvas.drawShadow(path, Colors.black.withValues(alpha: 0.18), 8, false);
    canvas.drawPath(path, fill);
    canvas.drawPath(path, stroke);

    // collar inner line
    final collarInner = Path();
    collarInner.moveTo(cx - neckHalf, shoulderY);
    collarInner.quadraticBezierTo(cx, collarDrop, cx + neckHalf, shoulderY);
    if (side == ShirtSide.frente) {
      collarInner.quadraticBezierTo(cx, collarDrop - h * 0.035, cx - neckHalf, shoulderY);
    } else {
      collarInner.quadraticBezierTo(cx, collarDrop - h * 0.02, cx - neckHalf, shoulderY);
    }
    canvas.drawPath(collarInner, detail);

    // back neck tag line (subtle)
    if (side == ShirtSide.costas) {
      final tag = Path();
      tag.moveTo(cx - w * 0.05, shoulderY + h * 0.03);
      tag.lineTo(cx - w * 0.05, shoulderY + h * 0.06);
      tag.lineTo(cx + w * 0.05, shoulderY + h * 0.06);
      tag.lineTo(cx + w * 0.05, shoulderY + h * 0.03);
      canvas.drawPath(tag, detail);
    }

    // sleeve details
    if (sleeveType == SleeveType.longa) {
      // cuffs
      final cuffL = Path();
      cuffL.moveTo(cx - w * 0.44, h * 0.74);
      cuffL.quadraticBezierTo(cx - w * 0.40, h * 0.76, cx - w * 0.36, h * 0.74);
      canvas.drawPath(cuffL, detail);
      final cuffR = Path();
      cuffR.moveTo(cx + w * 0.36, h * 0.74);
      cuffR.quadraticBezierTo(cx + w * 0.40, h * 0.76, cx + w * 0.44, h * 0.74);
      canvas.drawPath(cuffR, detail);

      // inner sleeve seam hint
      canvas.drawLine(Offset(cx - armpitX, armpitY), Offset(cx - w * 0.36, h * 0.74), detail);
      canvas.drawLine(Offset(cx + armpitX, armpitY), Offset(cx + w * 0.36, h * 0.74), detail);
    } else {
      // short sleeve hem
      final hemSleeveL = Path();
      hemSleeveL.moveTo(cx - w * 0.44, h * 0.36);
      hemSleeveL.quadraticBezierTo(cx - w * 0.47, h * 0.33, cx - sleeveTipX, h * 0.26);
      canvas.drawPath(hemSleeveL, detail);
      final hemSleeveR = Path();
      hemSleeveR.moveTo(cx + w * 0.44, h * 0.36);
      hemSleeveR.quadraticBezierTo(cx + w * 0.47, h * 0.33, cx + sleeveTipX, h * 0.26);
      canvas.drawPath(hemSleeveR, detail);
    }

    // raglan seams
    if (sleeveType == SleeveType.raglan) {
      final raglanPaint = Paint()
        ..color = Colors.grey.shade500
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4;
      // left raglan: collar to armpit
      canvas.drawLine(Offset(cx - neckHalf, shoulderY), Offset(cx - armpitX, armpitY), raglanPaint);
      // right raglan
      canvas.drawLine(Offset(cx + neckHalf, shoulderY), Offset(cx + armpitX, armpitY), raglanPaint);
    } else {
      // set-in sleeve seam (shoulder seam hint)
      final seamPaint = Paint()
        ..color = Colors.grey.shade500
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2;
      canvas.drawLine(Offset(cx - neckHalf - w * 0.08, shoulderY + h * 0.01), Offset(cx - armpitX, armpitY), seamPaint);
      canvas.drawLine(Offset(cx + neckHalf + w * 0.08, shoulderY + h * 0.01), Offset(cx + armpitX, armpitY), seamPaint);
    }

    // side fold hints
    final foldPaint = Paint()
      ..color = Colors.grey.shade400.withValues(alpha: 0.5)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;
    canvas.drawLine(Offset(cx - w * 0.20, h * 0.24), Offset(cx - w * 0.22, h * 0.82), foldPaint);
    canvas.drawLine(Offset(cx + w * 0.20, h * 0.24), Offset(cx + w * 0.22, h * 0.82), foldPaint);

    // hem line
    canvas.drawLine(Offset(cx - hemHalf + w * 0.02, hemY - h * 0.015), Offset(cx + hemHalf - w * 0.02, hemY - h * 0.015), detail);

    // size label
    final tp = TextPainter(
      text: TextSpan(
        text: sizeLabel,
        style: TextStyle(color: Colors.grey.shade500, fontSize: w * 0.04, fontWeight: FontWeight.w600),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, Offset(cx - tp.width / 2, h * 0.82));
  }

  @override
  bool shouldRepaint(covariant TShirtPainter oldDelegate) {
    return oldDelegate.color != color ||
        oldDelegate.sizeLabel != sizeLabel ||
        oldDelegate.sleeveType != sleeveType ||
        oldDelegate.side != side;
  }
}
