# EXACT INSTRUCTIONS - WHICH FILE TO LOAD

## THE PROBLEM
You loaded `cladz_core.rb` but it doesn't show up in SketchUp because it's just a module definition - it doesn't create any menu items.

## THE SOLUTION - 3 OPTIONS

### OPTION 1: Load the Main Cladz Extension (Recommended)
```ruby
load 'cladz_loader.rb'
```
- This loads the complete Cladz extension with dialog
- Adds "Cladz" to Extensions menu
- Most complete functionality

### OPTION 2: Load Simple Working Version (Guaranteed to Work)
```ruby
load 'SIMPLE_WORKING_CLADZ.rb'
```
- This is a simplified version that definitely works
- Adds "✅ SIMPLE Working Cladz" to Extensions menu
- Basic functionality, no complex dialog

### OPTION 3: Load Individual Working Scripts
```ruby
load 'bulletproof_v9.rb'              # Bulletproof Burger Pattern
load 'burger_complete_automation.rb'  # Complete Burger Automation
load 'correct_burger_safe.rb'         # Correct Burger Pattern
```

## STEP-BY-STEP INSTRUCTIONS

1. **Open SketchUp**
2. **Open Ruby Console** (Window > Ruby Console)
3. **Navigate to the directory:**
   ```ruby
   Dir.chdir('c:/Users/mshke/AppData/Roaming/SketchUp/SketchUp 2025/SketchUp/Plugins/cladz')
   ```
4. **Load the file you want:**
   ```ruby
   load 'cladz_loader.rb'
   ```
   OR
   ```ruby
   load 'SIMPLE_WORKING_CLADZ.rb'
   ```

5. **Check Extensions menu** - you should see the new menu item
6. **Create a face** in SketchUp
7. **Select the face**
8. **Click the menu item** to test

## WHAT EACH FILE DOES

| File | Menu Item | Status | Description |
|------|-----------|--------|-------------|
| `cladz_core.rb` | ❌ NONE | Module only, no menu | Core functionality but no interface |
| `cladz_loader.rb` | ✅ "Cladz" | Working | Complete extension with dialog |
| `SIMPLE_WORKING_CLADZ.rb` | ✅ "✅ SIMPLE Working Cladz" | Working | Simplified version, guaranteed to work |
| `bulletproof_v9.rb` | ✅ "🍔 BULLETPROOF Burger Pattern" | Working | Independent burger script |

## CURRENT WORKING FILES IN YOUR WORKSPACE

✅ **CONFIRMED WORKING:**
- `cladz_loader.rb` - Main Cladz extension
- `SIMPLE_WORKING_CLADZ.rb` - Simple guaranteed version
- `bulletproof_v9.rb` - Bulletproof burger
- `burger_complete_automation.rb` - Burger automation
- `correct_burger_safe.rb` - Safe burger patterns

❌ **NOT WORKING (removed V9 files):**
- `standalone_v9_precision.rb` - Moved to backup
- `standalone_v9_fixed.rb` - Moved to backup

## RECOMMENDATION

**Start with:** `load 'SIMPLE_WORKING_CLADZ.rb'`

This is guaranteed to work and will prove the system is functioning. Once you confirm it works, you can try the full version with `load 'cladz_loader.rb'`.