import 'dart:convert';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../shared/utils/download.dart';

final designProvider =
    StateNotifierProvider<DesignNotifier, DesignState>((ref) {
  return DesignNotifier();
});

class DesignState {
  final Color tshirtColor;
  final String tshirtSize;
  final List<PlacedLogo> logos;
  final String? selectedLogoId;
  final String designName;

  const DesignState({
    this.tshirtColor = Colors.white,
    this.tshirtSize = 'M',
    this.logos = const [],
    this.selectedLogoId,
    this.designName = 'Meu design',
  });

  DesignState copyWith({
    Color? tshirtColor,
    String? tshirtSize,
    List<PlacedLogo>? logos,
    String? selectedLogoId,
    bool clearSelection = false,
    String? designName,
  }) {
    return DesignState(
      tshirtColor: tshirtColor ?? this.tshirtColor,
      tshirtSize: tshirtSize ?? this.tshirtSize,
      logos: logos ?? this.logos,
      selectedLogoId:
          clearSelection ? null : (selectedLogoId ?? this.selectedLogoId),
      designName: designName ?? this.designName,
    );
  }

  Map<String, dynamic> toJson() => {
        'tshirtColor': tshirtColor.toARGB32(),
        'tshirtSize': tshirtSize,
        'designName': designName,
        'logos': logos.map((l) => l.toJson()).toList(),
      };

  factory DesignState.fromJson(Map<String, dynamic> json) {
    return DesignState(
      tshirtColor: Color(json['tshirtColor'] as int? ?? Colors.white.toARGB32()),
      tshirtSize: json['tshirtSize'] as String? ?? 'M',
      designName: json['designName'] as String? ?? 'Meu design',
      logos: (json['logos'] as List<dynamic>? ?? [])
          .map((e) => PlacedLogo.fromJson(e as Map<String, dynamic>))
          .toList(),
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
    this.y = 0.35,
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
      y: (json['y'] as num?)?.toDouble() ?? 0.35,
      scale: (json['scale'] as num?)?.toDouble() ?? 0.8,
      rotation: (json['rotation'] as num?)?.toDouble() ?? 0.0,
    );
  }
}

class DesignNotifier extends StateNotifier<DesignState> {
  DesignNotifier() : super(const DesignState());

  static const _storageKey = 'uniform_maker_designs';
  static const _lastKey = 'uniform_maker_last';

  void setTshirtColor(Color color) {
    state = state.copyWith(tshirtColor: color);
  }

  void setTshirtSize(String size) {
    state = state.copyWith(tshirtSize: size);
  }

  void setDesignName(String name) {
    state = state.copyWith(designName: name);
  }

  void addLogo(Uint8List? bytes, {String name = 'Logo'}) {
    final logo = PlacedLogo(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      name: name,
      imageBytes: bytes,
      x: 0.5,
      y: 0.35,
    );
    state = state.copyWith(
      logos: [...state.logos, logo],
      selectedLogoId: logo.id,
    );
  }

  void updateLogoPosition(String id, double x, double y) {
    state = state.copyWith(
      logos: state.logos
          .map((l) => l.id == id ? l.copyWith(x: x, y: y) : l)
          .toList(),
    );
  }

  void updateLogoScale(String id, double scale) {
    state = state.copyWith(
      logos: state.logos
          .map((l) => l.id == id ? l.copyWith(scale: scale.clamp(0.2, 2.5)) : l)
          .toList(),
    );
  }

  void updateLogoRotation(String id, double rotation) {
    state = state.copyWith(
      logos: state.logos
          .map((l) => l.id == id ? l.copyWith(rotation: rotation) : l)
          .toList(),
    );
  }

  void selectLogo(String? id) {
    state = state.copyWith(selectedLogoId: id, clearSelection: id == null);
  }

  void removeLogo(String id) {
    final updated = state.logos.where((l) => l.id != id).toList();
    state = state.copyWith(
      logos: updated,
      clearSelection: state.selectedLogoId == id,
    );
  }

  void loadState(DesignState newState) {
    state = newState;
  }

  Future<void> saveDesign() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_storageKey);
    final Map<String, dynamic> all =
        raw != null ? (jsonDecode(raw) as Map<String, dynamic>) : {};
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
    if (last != null) {
      await loadDesign(last);
    }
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
    final isWide = screenWidth >= 900;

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
          IconButton(
            tooltip: 'Pré-visualizar',
            icon: const Icon(Icons.visibility_outlined),
            onPressed: () => _showPreview(context, design),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
            child: FilledButton.icon(
              onPressed: _exporting ? null : _exportPng,
              icon: _exporting
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.download),
              label: const Text('Baixar PNG'),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: isWide
            ? _buildWideLayout(context, design)
            : _buildNarrowLayout(context, design),
      ),
    );
  }

  Widget _buildWideLayout(BuildContext context, DesignState design) {
    return Row(
      children: [
        Expanded(flex: 3, child: _buildCanvas(context, design)),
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
        Expanded(flex: 3, child: _buildCanvas(context, design)),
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

  Widget _buildCanvas(BuildContext context, DesignState design) {
    return Container(
      color: const Color(0xFFF3F3F6),
      padding: const EdgeInsets.all(24),
      child: Center(
        child: AspectRatio(
          aspectRatio: 0.72,
          child: LayoutBuilder(
            builder: (context, constraints) {
              return GestureDetector(
                onTapDown: (_) =>
                    ref.read(designProvider.notifier).selectLogo(null),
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
    );
  }

  Widget _buildDraggableLogo(
    BuildContext context,
    PlacedLogo logo,
    BoxConstraints constraints, {
    bool isSelected = false,
  }) {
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
                newY.clamp(0.15, 0.85),
              );
        },
        child: Transform.rotate(
          angle: logo.rotation * 3.1415926535 / 180,
          child: Container(
            width: w,
            height: h,
            decoration: BoxDecoration(
              border: isSelected
                  ? Border.all(color: const Color(0xFF5E35B1), width: 2)
                  : null,
              borderRadius: BorderRadius.circular(4),
            ),
            child: logo.imageBytes != null
                ? Image.memory(
                    logo.imageBytes!,
                    fit: BoxFit.contain,
                    filterQuality: FilterQuality.medium,
                  )
                : Container(
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.7),
                      borderRadius: BorderRadius.circular(4),
                      border: Border.all(color: Colors.grey.shade400),
                    ),
                    child: Icon(Icons.image_outlined,
                        size: w * 0.4, color: Colors.grey.shade500),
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
        const Text('Nome do design',
            style: TextStyle(fontWeight: FontWeight.w600, fontSize: 16)),
        const SizedBox(height: 8),
        TextFormField(
          key: ValueKey('name-${design.designName}-${design.logos.length}'),
          initialValue: design.designName,
          decoration: const InputDecoration(
            hintText: 'Ex.: Uniforme Time A',
            prefixIcon: Icon(Icons.badge_outlined),
          ),
          onChanged: (v) =>
              ref.read(designProvider.notifier).setDesignName(v.isEmpty ? 'Meu design' : v),
        ),
      ],
    );
  }

  Widget _buildColorSection(BuildContext context, DesignState design) {
    const colors = [
      Colors.white,
      Color(0xFF1A1A1A),
      Color(0xFFE53935),
      Color(0xFFD81B60),
      Color(0xFF8E24AA),
      Color(0xFF5E35B1),
      Color(0xFF3949AB),
      Color(0xFF1E88E5),
      Color(0xFF00ACC1),
      Color(0xFF00897B),
      Color(0xFF43A047),
      Color(0xFFFFB300),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Cor da camiseta',
            style: TextStyle(fontWeight: FontWeight.w600, fontSize: 16)),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: colors.map((color) {
            final isSelected = design.tshirtColor.toARGB32() == color.toARGB32();
            return GestureDetector(
              onTap: () =>
                  ref.read(designProvider.notifier).setTshirtColor(color),
              child: Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: color,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: isSelected
                        ? const Color(0xFF5E35B1)
                        : Colors.grey.shade300,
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
        const Text('Tamanho',
            style: TextStyle(fontWeight: FontWeight.w600, fontSize: 16)),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: sizes.map((size) {
            final isSelected = design.tshirtSize == size;
            return ChoiceChip(
              label: Text(size),
              selected: isSelected,
              onSelected: (_) =>
                  ref.read(designProvider.notifier).setTshirtSize(size),
            );
          }).toList(),
        ),
      ],
    );
  }

  Widget _buildLogoSection(BuildContext context, DesignState design) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Logotipos',
            style: TextStyle(fontWeight: FontWeight.w600, fontSize: 16)),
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
                onPressed: () => ref
                    .read(designProvider.notifier)
                    .removeLogo(design.selectedLogoId!),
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
                  onTap: () =>
                      ref.read(designProvider.notifier).selectLogo(logo.id),
                  child: Container(
                    width: 64,
                    height: 64,
                    margin: const EdgeInsets.only(right: 8),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      border: Border.all(
                        color: isSelected
                            ? const Color(0xFF5E35B1)
                            : Colors.grey.shade300,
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
        const Text('Ajustar logotipo',
            style: TextStyle(fontWeight: FontWeight.w600, fontSize: 16)),
        const SizedBox(height: 8),
        _sliderRow(
          label: 'Tamanho',
          value: logo.scale,
          min: 0.2,
          max: 2.5,
          onChanged: (v) => ref
              .read(designProvider.notifier)
              .updateLogoScale(logo.id, v),
        ),
        _sliderRow(
          label: 'Rotação',
          value: logo.rotation,
          min: -180,
          max: 180,
          onChanged: (v) => ref
              .read(designProvider.notifier)
              .updateLogoRotation(logo.id, v),
        ),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            onPressed: () => ref
                .read(designProvider.notifier)
                .updateLogoRotation(logo.id, 0),
            icon: const Icon(Icons.restart_alt),
            label: const Text('Zerar rotação'),
          ),
        ),
      ],
    );
  }

  Widget _sliderRow({
    required String label,
    required double value,
    required double min,
    required double max,
    required ValueChanged<double> onChanged,
  }) {
    return Row(
      children: [
        SizedBox(width: 70, child: Text(label)),
        Expanded(
          child: Slider(
            value: value.clamp(min, max),
            min: min,
            max: max,
            onChanged: onChanged,
          ),
        ),
      ],
    );
  }

  Widget _buildHints() {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Dicas', style: TextStyle(fontWeight: FontWeight.w600)),
          SizedBox(height: 6),
          Text('• Arraste o logo sobre a camiseta para posicionar.'),
          Text('• Clique no logo para selecionar e ajustar tamanho/rotação.'),
          Text('• Use "Baixar PNG" para exportar o design.'),
          Text('• "Salvar" guarda o design no navegador para carregar depois.'),
        ],
      ),
    );
  }

  Future<void> _pickLogo() async {
    try {
      final XFile? file = await _picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 2000,
        imageQuality: 95,
      );
      if (file == null) return;
      final bytes = await file.readAsBytes();
      ref.read(designProvider.notifier).addLogo(bytes, name: file.name);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Não foi possível carregar a imagem: $e')),
      );
    }
  }

  Future<void> _exportPng() async {
    setState(() => _exporting = true);
    try {
      // ensure no selection border in export
      ref.read(designProvider.notifier).selectLogo(null);
      await Future<void>.delayed(const Duration(milliseconds: 50));
      final boundary =
          _canvasKey.currentContext?.findRenderObject() as RenderRepaintBoundary?;
      if (boundary == null) throw Exception('Canvas não encontrado.');
      final image = await boundary.toImage(pixelRatio: 3.0);
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      if (byteData == null) throw Exception('Falha ao gerar imagem.');
      final bytes = byteData.buffer.asUint8List();
      final name = ref.read(designProvider).designName.trim().isEmpty
          ? 'uniform-maker'
          : ref.read(designProvider).designName.trim().replaceAll(' ', '_');
      await downloadPng(bytes, '$name.png');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('PNG gerado com sucesso.')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Erro ao exportar: $e')),
      );
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }

  Future<void> _saveDesign() async {
    final name = ref.read(designProvider).designName.trim();
    if (name.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Dê um nome ao design antes de salvar.')),
      );
      return;
    }
    await ref.read(designProvider.notifier).saveDesign();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Design "$name" salvo.')),
    );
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
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Fechar'),
            ),
          ],
        );
      },
    );
  }

  void _showPreview(BuildContext context, DesignState design) {
    showDialog<void>(
      context: context,
      builder: (context) => Dialog(
        child: Container(
          padding: const EdgeInsets.all(20),
          constraints: const BoxConstraints(maxWidth: 520, maxHeight: 720),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      'Preview — ${design.designName}',
                      style: const TextStyle(
                          fontSize: 18, fontWeight: FontWeight.w600),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Flexible(
                child: AspectRatio(
                  aspectRatio: 0.72,
                  child: Stack(
                    children: [
                      Positioned.fill(
                        child: CustomPaint(
                          painter: TShirtPainter(
                            color: design.tshirtColor,
                            sizeLabel: design.tshirtSize,
                          ),
                        ),
                      ),
                      ...design.logos.map((logo) => LayoutBuilder(
                            builder: (context, constraints) {
                              final base = constraints.maxWidth * 0.28;
                              final w = base * logo.scale;
                              final h = base * logo.scale;
                              return Positioned(
                                left: (logo.x * constraints.maxWidth) - (w / 2),
                                top: (logo.y * constraints.maxHeight) - (h / 2),
                                child: Transform.rotate(
                                  angle: logo.rotation * 3.1415926535 / 180,
                                  child: SizedBox(
                                    width: w,
                                    height: h,
                                    child: logo.imageBytes != null
                                        ? Image.memory(logo.imageBytes!,
                                            fit: BoxFit.contain)
                                        : const Icon(Icons.image_outlined,
                                            color: Colors.grey),
                                  ),
                                ),
                              );
                            },
                          )),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                'Tamanho: ${design.tshirtSize} • ${design.logos.length} logo(s)',
                style: const TextStyle(color: Colors.grey),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class TShirtPainter extends CustomPainter {
  final Color color;
  final String sizeLabel;

  TShirtPainter({required this.color, required this.sizeLabel});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;

    final strokePaint = Paint()
      ..color = Colors.grey.shade400
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;

    final w = size.width;
    final h = size.height;
    final centerX = w / 2;

    final path = Path();
    // Gola e ombros (formato camiseta simples)
    path.moveTo(centerX - w * 0.18, h * 0.10);
    path.lineTo(centerX - w * 0.38, h * 0.16);
    path.lineTo(centerX - w * 0.50, h * 0.28);
    path.lineTo(centerX - w * 0.40, h * 0.34);
    path.lineTo(centerX - w * 0.36, h * 0.30);
    // lateral esquerda
    path.lineTo(centerX - w * 0.36, h * 0.88);
    // barra
    path.quadraticBezierTo(centerX, h * 0.92, centerX + w * 0.36, h * 0.88);
    // lateral direita
    path.lineTo(centerX + w * 0.36, h * 0.30);
    path.lineTo(centerX + w * 0.40, h * 0.34);
    path.lineTo(centerX + w * 0.50, h * 0.28);
    path.lineTo(centerX + w * 0.38, h * 0.16);
    path.lineTo(centerX + w * 0.18, h * 0.10);
    // gola
    path.quadraticBezierTo(centerX, h * 0.20, centerX - w * 0.18, h * 0.10);
    path.close();

    // sombra suave
    canvas.drawShadow(path, Colors.black.withValues(alpha: 0.18), 8, false);
    canvas.drawPath(path, paint);
    canvas.drawPath(path, strokePaint);

    // gola interna
    final collar = Path();
    collar.moveTo(centerX - w * 0.18, h * 0.10);
    collar.quadraticBezierTo(centerX, h * 0.20, centerX + w * 0.18, h * 0.10);
    collar.quadraticBezierTo(centerX, h * 0.14, centerX - w * 0.18, h * 0.10);
    canvas.drawPath(
      collar,
      Paint()
        ..color = Colors.grey.shade400
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );

    // dobra das mangas
    final sleevePaint = Paint()
      ..color = Colors.grey.shade400
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;
    canvas.drawLine(Offset(centerX - w * 0.40, h * 0.34),
        Offset(centerX - w * 0.36, h * 0.30), sleevePaint);
    canvas.drawLine(Offset(centerX + w * 0.40, h * 0.34),
        Offset(centerX + w * 0.36, h * 0.30), sleevePaint);

    // etiqueta de tamanho discreta
    final tp = TextPainter(
      text: TextSpan(
        text: sizeLabel,
        style: TextStyle(
          color: Colors.grey.shade500,
          fontSize: w * 0.035,
          fontWeight: FontWeight.w600,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, Offset(centerX - tp.width / 2, h * 0.82));
  }

  @override
  bool shouldRepaint(covariant TShirtPainter oldDelegate) {
    return oldDelegate.color != color || oldDelegate.sizeLabel != sizeLabel;
  }
}
