# CladzFinal V8 ULTIMATE - READY FOR USE

## ✅ RESTORATION COMPLETE

The CladzFinal V8 Ultimate extension has been successfully restored and is ready for use in SketchUp.

## 🚀 LOAD COMMAND FOR SKETCHUP

**Copy and paste this into SketchUp's Ruby Console:**

```ruby
load File.join(Sketchup.find_support_file("Plugins"), "cladz", "cladz_loader.rb")
```

**Alternative command if the above doesn't work:**

```ruby
load "C:/Users/mshke/AppData/Roaming/SketchUp/SketchUp 2025/SketchUp/Plugins/cladz/cladz_loader.rb"
```

## 🎯 HOW TO USE

1. **Load the extension** using the command above
2. **Create or select a face** in SketchUp
3. **Go to Extensions menu** → Click "CladzFinal V8 ULTIMATE"
4. **Configure your cladding** in the V8 Ultimate dialog
5. **Use "Gen. Preview"** to see a temporary layout
6. **Use "Commit"** to create the permanent layout

## 🔧 V8 ULTIMATE FEATURES

### Perfect Centering
- Automatically centers cladding layouts on surfaces
- Calculates optimal positioning for balanced appearance

### Precise Edge Cutting
- Elements are cut exactly at surface boundaries
- Multiple edge handling modes:
  - **Precise Cut**: Elements cut exactly at edges (recommended)
  - **Partial**: Include elements that partially overlap
  - **Full Only**: Only complete elements
  - **Center**: Based on element center points

### Advanced Extensions
- Extend layout beyond surface boundaries
- Individual control for each side (Top, Right, Bottom, Left)
- Uniform extension option for all sides

### Pattern Types
- **Running Bond**: Traditional brick pattern with offset rows
- **Stack Bond**: Elements stack directly without offset
- **Custom Stagger**: User-defined staggering patterns

### Real-time Preview
- Generate temporary layouts before committing
- Live preview of settings in dialog
- Easy removal and regeneration

### Preset System
- Save and load common configurations
- Pre-built presets for common cladding types
- Easy sharing of settings

### Performance Optimization
- Uses component instances for better performance
- Handles large layouts efficiently
- Performance warnings for very large layouts

## 🧪 TESTING COMMAND

To create a test face and verify everything works:

```ruby
load File.join(Sketchup.find_support_file("Plugins"), "cladz", "VERIFY_V8_ULTIMATE.rb")
```

## 📁 FILE STRUCTURE

```
cladz/
├── cladz_loader.rb                    # Main loader (points to V8 Ultimate)
├── V8_ULTIMATE_READY.md              # This file
├── SIMPLE_LOAD_COMMAND.txt           # Quick reference
├── VERIFY_V8_ULTIMATE.rb             # Test script
└── ../cladzfinal_v8_ultimate.rb      # V8 Ultimate entry point
└── ../cladzfinal/
    ├── cladzfinal_loader_v8_ultimate.rb     # V8 Ultimate loader
    ├── cladzfinal_core_v8_ultimate.rb       # V8 Ultimate core logic
    ├── dialogs/
    │   └── CladzFinalDialog_V8_Ultimate.html # V8 Ultimate dialog
    └── presets_v5/                          # Preset files
        ├── V5-Brick_Pattern.cladzfinal
        ├── V5-Large_Panels.cladzfinal
        └── ... (other presets)
```

## 🎨 DIALOG FEATURES

The V8 Ultimate dialog includes:

- **Basic Dimensions**: Length, Height, Thickness
- **Joint Settings**: Joint spacing controls
- **Advanced Settings**: Edge handling and pattern selection
- **Extension Controls**: Visual grid for setting extensions
- **Live Preview**: Real-time parameter display
- **Preset Management**: Save, load, and delete presets
- **Action Buttons**: Preview, Commit, Cancel

## 🔍 TROUBLESHOOTING

If the extension doesn't load:
1. Check the Ruby Console for error messages
2. Verify file paths are correct
3. Try the alternative load command
4. Run the verification script

If the dialog doesn't open:
1. Ensure a face is selected
2. Check that the HTML dialog file exists
3. Look for error messages in Ruby Console

## ✅ READY FOR DEVELOPMENT

The V8 Ultimate version is now fully restored and ready for:
- Testing all features
- Adding new functionality
- Performance optimization
- User interface improvements

**Status**: READY FOR USE AND DEVELOPMENT
**Last Updated**: $(date)
**Version**: V8 ULTIMATE - Perfect Centering & Precise Edge Cutting