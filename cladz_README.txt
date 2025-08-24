# CLADZ EXTENSIONS WORKSPACE
# Organized Extension Collection for SketchUp Cladding and Layout Generation
# Maintainer: Muhamad Shkeir, Interior Architect, Riyadh, Saudi Arabia
# Organization Date: 2025-01-18 12:00

================================================================================
WORKSPACE OVERVIEW
================================================================================

This workspace contains a collection of SketchUp extensions for cladding, 
layout generation, and architectural pattern creation. Each extension is 
organized into versioned folders with complete independence and traceability.

================================================================================
AVAILABLE EXTENSIONS
================================================================================

1. CladzFinal
   - Latest Version: v001
   - Tag: CLADZFINAL_V001_20250118_1200
   - Description: Perfect centering and precise edge cutting for cladding layouts
   - Features: Advanced pattern controls, extension settings, component generation
   - Menu: "CladzFinal V8 ULTIMATE [TAG: CLADZFINAL_V001_20250118_1200]"

2. SimplifiedOOBStoneGenerator
   - Latest Version: v001
   - Tag: SOOBSG_V001_20250118_1200
   - Description: Stone pattern generation based on OOB logic with enhanced controls
   - Features: Multi-unit support, configurable patterns, thickness control
   - Menu: "🏗️ Simplified OOB Stone Generator v001 [TAG: SOOBSG_V001_20250118_1200]"

3. CladzPro
   - Latest Version: v001
   - Tag: CLADZPRO_V001_20250118_1200
   - Description: Clean and stable cladding layout generation
   - Features: HTML dialog interface, preset management, core layout generation
   - Menu: "Cladz Pro [TAG: CLADZPRO_V001_20250118_1200]"

4. BurgerGenerator
   - Latest Version: v001
   - Tag: BURGGEN_V001_20250118_1200
   - Description: Enhanced Burger Generator V4 with multi-face cookie cutter
   - Features: Patty cutting, advanced configuration, cookie cutter trimming
   - Menu: "🍔 Enhanced Burger Generator V4 v001 [TAG: BURGGEN_V001_20250118_1200]"

5. OOB
   - Latest Version: v001
   - Tag: OOB_V001_20250118_1200
   - Description: Original OOB layout generation with advanced cladding patterns
   - Features: Material randomization, staggered patterns, geometric analysis
   - Menu: "OOB Layouts v001 [TAG: OOB_V001_20250118_1200]"

================================================================================
LOADING INSTRUCTIONS
================================================================================

Each extension can be loaded independently using its loader.rb file:

1. CladzFinal:
   load 'cladz/extensions/CladzFinal/v001/loader.rb'

2. SimplifiedOOBStoneGenerator:
   load 'cladz/extensions/SimplifiedOOBStoneGenerator/v001/loader.rb'

3. CladzPro:
   load 'cladz/extensions/CladzPro/v001/loader.rb'

4. BurgerGenerator:
   load 'cladz/extensions/BurgerGenerator/v001/loader.rb'

5. OOB:
   load 'cladz/extensions/OOB/v001/loader.rb'

================================================================================
FOLDER STRUCTURE
================================================================================

cladz/
├── cladz_README.txt                    ← This file
├── AI_WORKSPACE_RULES.txt              ← AI behavior instructions
├── extensions/
│   ├── CladzFinal/
│   │   ├── changelog.txt
│   │   └── v001/
│   │       ├── loader.rb
│   │       ├── cladzfinal_v8_ultimate.rb
│   │       ├── cladzfinal_loader_v8_ultimate.rb
│   │       ├── cladzfinal_core_v8_ultimate.rb
│   │       └── dialogs/
│   │           └── CladzFinalDialog_V8_Ultimate.html
│   ├── SimplifiedOOBStoneGenerator/
│   │   ├── changelog.txt
│   │   └── v001/
│   │       ├── loader.rb
│   │       └── simplified_oob_stone_generator.rb
│   ├── CladzPro/
│   │   ├── changelog.txt
│   │   └── v001/
│   │       ├── loader.rb
│   │       ├── cladz_pro.rb
│   │       ├── core.rb
│   │       ├── presets.rb
│   │       ├── dialog.html
│   │       └── dialog.js
│   ├── BurgerGenerator/
│   │   ├── changelog.txt
│   │   └── v001/
│   │       ├── loader.rb
│   │       └── enhanced_burger_generator_v4_1630.rb
│   └── OOB/
│       ├── changelog.txt
│       └── v001/
│           ├── loader.rb
│           └── Oob.rb
└── archive/                            ← Deprecated files

================================================================================
VERSION TRACKING
================================================================================

All extensions use unique tags for complete traceability:
- Menu items display the tag
- Dialog titles include the tag  
- Console logs show the tag on load
- File headers contain version information

Tag Format: [EXTENSION]_V[VERSION]_[YYYYMMDD]_[HHMM]

================================================================================
CHANGELOG LOCATIONS
================================================================================

Each extension maintains its own changelog:
- /extensions/CladzFinal/changelog.txt
- /extensions/SimplifiedOOBStoneGenerator/changelog.txt
- /extensions/CladzPro/changelog.txt
- /extensions/BurgerGenerator/changelog.txt
- /extensions/OOB/changelog.txt

================================================================================
TESTING INSTRUCTIONS
================================================================================

After loading any extension:
1. Check the Extensions menu for the tagged menu item
2. Verify console shows the load message with unique tag
3. Test basic functionality with a selected face
4. Confirm dialog titles display the correct tag

================================================================================
MAINTENANCE NOTES
================================================================================

- Each version is completely self-contained
- No external dependencies between extensions
- All required files are copied into version folders
- Future updates create new version folders (v002, v003, etc.)
- Archive folder contains deprecated or unsorted files

================================================================================
CONTACT INFORMATION
================================================================================

Workspace Maintainer: Muhamad Shkeir
Location: Riyadh, Saudi Arabia
Role: Interior Architect | SketchUp Automation Expert
Organization Date: 2025-01-18 12:00

================================================================================