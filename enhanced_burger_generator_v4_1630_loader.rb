# ENHANCED BURGER GENERATOR V4 - SKETCHUP EXTENSION LOADER
# Version: 1630 (16:30)
# This file registers the extension with SketchUp for auto-loading

require 'sketchup.rb'
require 'extensions.rb'

# Create the extension
enhanced_burger_ext = SketchupExtension.new(
  'Enhanced Burger Generator V4 (1630)', 
  'cladz/enhanced_burger_generator_v4_1630.rb'
)

enhanced_burger_ext.description = 'Advanced multi-face pattern generator with cookie cutter functionality. Generate burger patterns over multiple faces with precise trimming.'
enhanced_burger_ext.version = '1630'
enhanced_burger_ext.creator = 'Enhanced Burger Generator Team'
enhanced_burger_ext.copyright = '2024'

# Register the extension with SketchUp
Sketchup.register_extension(enhanced_burger_ext, true)

puts "🍔 Enhanced Burger Generator V4 (1630) extension registered with SketchUp"