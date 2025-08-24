# ENHANCED BURGER GENERATOR V5 ADVANCED - LOADER
# Version: v002 (Advanced Preview Edition)
# Unique Tag: BURGGEN_V002_20250118_1400
# NEW: Center starting position, Advanced dialog with preview, Navigation support

require 'sketchup.rb'
require 'extensions.rb'

# Create the extension
burger_extension_v5_fixed = SketchupExtension.new(
  "Enhanced Burger Generator V5 FIXED", 
  "cladz/extensions/BurgerGenerator/v002/enhanced_burger_generator_v5_fixed.rb"
)

burger_extension_v5_fixed.description = "FIXED burger pattern generator with working center positioning. Uses proven algorithm from v001 with proper center offset calculation. No broken dialog - just works!"
burger_extension_v5_fixed.version = "v002_fixed"
burger_extension_v5_fixed.copyright = "2025"
burger_extension_v5_fixed.creator = "Enhanced Burger Generator Team"

# Register the extension
Sketchup.register_extension(burger_extension_v5_fixed, true)

puts "✅ Enhanced Burger Generator V5 FIXED extension registered (v002_fixed) [TAG: BURGGEN_V002_20250118_1500]"