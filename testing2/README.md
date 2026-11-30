# 3D Cozy Character Customization & Hogwarts Student Namecard (Godot 4)

A cute, stylized, web-optimized 3D character customization and Hogwarts Student Namecard system built from scratch in Godot 4 using 100% GDScript (lightweight and fast to load in browsers).

---

## 🎨 Features & Visual Design

### 1. Flowing Stylized 3D Hair (Zero Bun Shapes, Smooth Layered Flow)
- **Completely Rebuilt without Buns**: All bun-like structures (space buns, topknots, messy bun tucks, spherical lumps) have been eliminated.
- **Sculpted Flowing Tresses**: Built using contoured scalp coverage and smooth flowing hair locks with tapered ends that drape naturally along head contours.
- **Front Hair / Bangs (6 Options)**:
  - *Curtain Sweep* (Signature style): Smooth natural center-parted locks framing the forehead and cheeks with tapered side tendrils.
  - *Soft Fringe*: Delicate curved brow fringe with smooth side tapers.
  - *Side-Swept*: Sleek diagonal flowing tress.
  - *Face-Framing*: Long smooth straight locks along the jawline.
  - *Textured Layers*: Multi-layered feathered modern fringe.
  - *Center-Parted*: Graceful clean center-parted flowing locks.
- **Back Hair (6 Options — No Buns)**:
  - *Shoulder Bob* (Signature style): Smooth inward-curving bob locks hugging the nape and neck.
  - *Long Cascade*: Tiered flowing locks draping past the shoulders.
  - *Soft Waves*: Medium-length flowing wavy layered hair.
  - *Clean Taper*: Neat modern short tapered crop.
  - *Wolf Cut*: Layered feathery shag with flared nape ends.
  - *High Ponytail*: Sleek swept high ponytail flowing backward (clean hair tie, no bun).
- **Unified Hair Color**: Color swatches apply uniformly across the front and back pieces.

### 2. Streamlined Customizer UI
- Only 3 main customization tabs:
  1. **Face**: 5 facial expressions (*Cheerful*, *Gentle*, *Curious*, *Sleepy*, *Playful*) + 8 eye/iris colors.
  2. **Skin tone**: 8 curated warm natural skin tones.
  3. **Hair**: 8 hair colors + Front Hair selection grid + Back Hair selection grid.
- **Reframed & Zoomed-Out Camera**: `FOV 42°` at `z = 2.35` clearly frames the full head, front bangs, and upper body with comfortable breathing room.
- **Click-and-Drag 360° Rotation**: Smooth turntable rotation with momentum and damping.
- **Single "Done ✨" Button**: Clicking "Done" persists the character and transitions directly into the Hogwarts Student Namecard screen.

### 3. Interactive Hogwarts Student Namecard
An authentic vintage parchment ID card inspired by wizarding identification:
- **Left Column**: Live 3D character snapshot portrait framed in an ornate bronze viewport.
- **Organization: "Vitamin-C"**: Prominently displayed in an official parchment badge on the identification card and in-game.
- **Center Column**: Clean manual entry fields (no dummy data prefilled):
  - **Student Name**: `LineEdit` (*"Enter Student Name..."*)
  - **Student Roll No.**: `LineEdit` (*"e.g. HOG-7429..."*)
  - **Date of Birth (Interactive Mini Calendar Picker)**: Replaces manual typing with a click-based date picker! Clicking opens a cozy calendar popup with month/year navigation buttons and a grid of days (1–31).
  - **House Affiliation**: 4 interactive selectable buttons:
    - 🦁 **Gryffindor** (`#740001` Scarlet / `#D3A625` Gold)
    - 🐍 **Slytherin** (`#1A472A` Emerald / `#AAAAAA` Silver)
    - 🦅 **Ravenclaw** (`#0E1A40` Midnight Blue / `#946B2D` Bronze)
    - 🦡 **Hufflepuff** (`#ECB939` Warm Gold / `#372E29` Charcoal)
- **Right Column (Dynamic House Stamp)**:
  - Circular wax-seal crest in the designated stamp area.
  - Switches immediately to the selected house's mascot emblem (Lion, Serpent, Eagle, Badger), Latin motto, and signature colors with an animated bounce.
- **Actions Bar**:
  - **"← Edit Character"**: Returns to the customizer preserving your inputs.
  - **"Enter Hogwarts 🏰"**: Enters the 3D scene displaying your student name, roll number, house, and Organization "Vitamin-C".
  - **"Download ID Card 📸"**: Captures the card and saves it to `user://hogwarts_id_card.png`.

---

## 📁 Project Directory Structure

```text
├── project.godot                  # Godot 4 config (GL Compatibility for Web export)
├── README.md                      # Documentation & model swapping guide
├── test_runner.gd / .tscn         # Automated headless test runner
├── data/                          # Resource presets (.tres)
├── scripts/
│   ├── autoload/
│   │   └── customization_manager.gd   # Global singleton managing character & student state
│   ├── character/
│   │   └── hair_base.gd               # Base class propagating hair color to hair meshes
│   ├── resources/
│   │   ├── character_customization_data.gd  # Data model (customization + student fields)
│   │   ├── hair_style_data.gd
│   │   ├── face_preset_data.gd
│   │   └── color_swatch_data.gd
│   └── ui/
│       ├── color_swatch_button.gd     # Rounded color chip button
│       ├── date_picker_popup.gd       # Interactive mini calendar date picker
│       ├── customization_screen.gd    # Customizer controller (split-screen & single Done button)
│       └── hogwarts_namecard.gd       # Hogwarts ID card controller (calendar + Vitamin-C + dynamic stamp)
└── scenes/
    ├── character/
    │   ├── character.tscn / .gd       # 3D character with FrontHairAnchor & BackHairAnchor
    │   └── hair/
    │       ├── front/                 # 6 flowing Front Hair / Bangs scenes (No Buns)
    │       │   ├── front_curtain_sweep.tscn
    │       │   ├── front_soft_fringe.tscn
    │       │   ├── front_side_swept.tscn
    │       │   ├── front_face_framing.tscn
    │       │   ├── front_textured_layers.tscn
    │       │   └── front_center_part.tscn
    │       └── back/                  # 6 flowing Back Hair scenes (No Buns)
    │           ├── back_shoulder_bob.tscn
    │           ├── back_long_cascade.tscn
    │           ├── back_soft_waves.tscn
    │           ├── back_clean_taper.tscn
    │           ├── back_wolf_cut.tscn
    │           └── back_flowing_ponytail.tscn
    ├── ui/
    │   ├── customization_screen.tscn  # Main customizer UI scene
    │   └── hogwarts_namecard.tscn     # Hogwarts Student Namecard scene
    └── game/
        └── main_game.tscn / .gd       # 3D scene displaying student character & Vitamin-C badge
```

---

## 🚀 How to Run

1. Open **Godot 4.3+** and import `c:/Users/Yoon Phyu Phyu Aung/Desktop/testing2/project.godot`.
2. Press **F5** to start.
3. Customize Face, Skin tone, Hair color, and explore the flowing Front Bangs and Back Hair options (zero buns).
4. Click **Done ✨** to open the Hogwarts Student Namecard.
5. Click **Date of Birth** to pick your birthday using the interactive mini calendar, type your Name and Roll No., and select your House to watch the dynamic stamp update live!
