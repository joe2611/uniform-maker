# Uniform Maker - Plano de Desenvolvimento

## 1. Visão Geral do Projeto

**Objetivo:** Aplicativo mobile responsivo para personalização de camisetas com escolha de cor, tamanho e posicionamento de logotipos.

**Stack:** Flutter (cross-platform)
**Resolução Alvo:** Tablet (1024x768 ou maior), com responsividade para outros dispositivos

---

## 2. Arquitetura do Projeto

```
lib/
├── main.dart
├── app/
│   ├── app.dart                    # Configuração principal do app
│   └── theme.dart                  # Tema e cores do app
├── core/
│   ├── constants/
│   │   ├── app_constants.dart      # Dimensões, paddings, etc.
│   │   └── tshirt_constants.dart   # Tamanhos de camiseta, áreas de impressão
│   └── utils/
│       └── extensions.dart        # Extensões úteis
├── data/
│   ├── models/
│   │   ├── tshirt_model.dart       # Modelo da camiseta (cor, tamanho)
│   │   ├── logo_model.dart         # Modelo do logo
│   │   └── design_model.dart       # Modelo do design completo
│   └── repositories/
│       └── design_repository.dart  # Repositório para designs
├── features/
│   ├── home/
│   │   ├── screens/
│   │   │   └── home_screen.dart
│   │   └── widgets/
│   │       └── home_widgets.dart
│   ├── designer/
│   │   ├── screens/
│   │   │   └── designer_screen.dart    # Tela principal do designer
│   │   └── widgets/
│   │       ├── tshirt_canvas.dart     # Canvas da camiseta
│   │       ├── logo_placement_area.dart # Área de posicionamento do logo
│   │       ├── color_picker_widget.dart
│   │       ├── size_selector_widget.dart
│   │       └── logo_selector_widget.dart
│   └── preview/
│       └── screens/
│           └── preview_screen.dart    # Preview final
├── services/
│   ├── image_service.dart          # Serviço para carregar processar imagens
│   └── export_service.dart         # Serviço para exportar design
└── shared/
    └── widgets/
        ├── responsive_builder.dart  # Widget para responsividade
        └── custom_button.dart      # Botões customizados
```

---

## 3. Funcionalidades por Fase

### Fase 1: Configuração e Estrutura Base
- [ ] Configurar projeto Flutter corretamente
- [ ] Configurar pubspec.yaml com dependências
- [ ] Implementar tema base e constants
- [ ] Criar modelos de dados (TShirt, Logo, Design)
- [ ] Implementar estrutura de navegação

### Fase 2: Designer de Camiseta
- [ ] Widget de Canvas da camiseta (custom painting)
- [ ] Seletor de cores (cores pré-definidas + color picker)
- [ ] Seletor de tamanhos (P, M, G, GG, XGG)
- [ ] Renderização da camiseta com cor selecionada

### Fase 3: Sistema de Logotipos
- [ ] Seletor de logotipos (galeria pré-definida + upload)
- [ ] Posicionamento do logo via drag & drop
- [ ] Redimensionamento do logo
- [ ] Controles de rotação

### Fase 4: Preview e Exportação
- [ ] Tela de preview do design final
- [ ] Opções de zoom e rotação
- [ ] Exportar como imagem (PNG)
- [ ] Compartilhar design

### Fase 5: Responsividade e Polish
- [ ] Layout adaptativo para tablet
- [ ] Layout para mobile (portrait/landscape)
- [ ] Animações e transições
- [ ] Estados de loading e feedback

---

## 4. Dependências Flutter Sugeridas

```yaml
dependencies:
  flutter:
    sdk: flutter

  # State Management
  flutter_riverpod: ^2.4.0      # Gerenciamento de estado

  # UI Components
  flutter_colorpicker: ^1.0.3   # Seletor de cores
  google_fonts: ^6.1.0          # Fontes

  # Image Handling
  image_picker: ^1.0.7          # Upload de logos
  image_cropper: ^4.0.1        # Recortar imagens

  # Utils
  uuid: ^4.3.3                 # IDs únicos
  path_provider: ^2.1.2        # Pastas do sistema
  share_plus: ^7.2.1           # Compartilhar
  permission_handler: ^11.3.0   # Permissões

  # Storage
  shared_preferences: ^2.2.2    # Preferências locais
```

---

## 5. Modelos de Dados

### TShirtModel
```dart
class TShirtModel {
  String id;
  String color;           // Hex color
  String size;            // P, M, G, GG, XGG
  double price;
  // Áreas de impressão definidas por tamanho
}
```

### LogoModel
```dart
class LogoModel {
  String id;
  String name;
  String imagePath;       // Path ou URL
  double x;               // Posição X no canvas
  double y;               // Posição Y no canvas
  double scale;           // Escala do logo
  double rotation;        // Rotação em graus
}
```

### DesignModel
```dart
class DesignModel {
  String id;
  TShirtModel tshirt;
  List<LogoModel> logos;
  DateTime createdAt;
  DateTime updatedAt;
}
```

---

## 6. Considerações de UI/UX

### Layout para Tablet (Landscape)
```
┌─────────────────────────────────────────────────────┐
│  [Logo]  Uniform Maker              [Preview] [Save]│
├─────────────────────────┬───────────────────────────┤
│                         │   Cores   Tamanho  Logos  │
│                         │                           │
│     Canvas da           │   [■] [■] [■]            │
│     Camiseta            │   P  M  G  GG  XGG       │
│     (Área Central)      │                           │
│                         │   [Upload] [Galeria]     │
│     [Logo Draggable]    │                           │
│                         │                           │
├─────────────────────────┴───────────────────────────┤
│               Controles do Logo                     │
└─────────────────────────────────────────────────────┘
```

### Layout para Mobile (Portrait)
```
┌─────────────────────────┐
│  [Logo]  Uniform Maker  │
├─────────────────────────┤
│                         │
│   Canvas da Camiseta    │
│                         │
│                         │
├─────────────────────────┤
│   Seletor de Cor        │
│   [■] [■] [■] [■]      │
├─────────────────────────┤
│   Seletor de Tamanho    │
│   P  M  G  GG  XGG     │
├─────────────────────────┤
│   Logotipo              │
│   [Upload] [Galeria]    │
├─────────────────────────┤
│   [Preview]  [Salvar]   │
└─────────────────────────┘
```

---

## 7. Áreas de Impressão por Tamanho

| Tamanho | Largura Canvas | Altura Canvas |
|---------|---------------|---------------|
| P       | 80%           | 70%           |
| M       | 82%           | 72%           |
| G       | 84%           | 74%           |
| GG      | 86%           | 76%           |
| XGG     | 88%           | 78%           |

---

## 8. Próximos Passos Recomendados

1. **Criar estrutura base do projeto Flutter**
   - `flutter create uniform_maker`
   - Configurar pubspec.yaml com dependências
   - Criar estrutura de pastas

2. **Implementar modelos de dados**
   - TShirtModel
   - LogoModel
   - DesignModel

3. **Criar componentes base**
   - TShirtCanvas (CustomPainter)
   - ResponsiveBuilder

4. **Implementar fluxo básico**
   - Selecionar cor
   - Selecionar tamanho
   - Visualizar camiseta

5. **Adicionar sistema de logos**
   - Upload de imagem
   - Drag & drop
   - Controles de escala/rotação

---

## 9. Validação do MVP

Para validar o MVP, o app deve:
- [ ] Permitir selecionar cor da camiseta
- [ ] Permitir selecionar tamanho
- [ ] Exibir camiseta visualmente
- [ ] Permitir upload de logo
- [ ] Permitir posicionar logo na camiseta
- [ ] Permitir redimensionar/rotacionar logo
- [ ] Exibir preview do design final
- [ ] Funcionar bem em tablet (landscape)
- [ ] Funcionar bem em mobile (portrait)

---

*Documento em revisão - Atualizar conforme o desenvolvimento progride*