# ENHANCED BURGER GENERATOR V6 - 605x300 LOADER
# Version: v003 (605x300 Dimensions)
# Unique Tag: BURGGEN_V003_20250118_1700

require 'sketchup.rb'

# Load the Enhanced Burger Generator V6 - 605x300 version
begin
  require_relative 'enhanced_burger_generator_v6_605x300.rb'
  puts "✅ Enhanced Burger Generator V6 - 605x300 loaded successfully"
  puts "📐 NEW: 605x300mm dimensions (not 610x300)"
  puts "🧠 NEW: Dialog box parameter memory feature"
  puts "📏 NEW: 5mm joints across all layout"
  puts "🧊 NEW: 3D volume generation based on thickness"
rescue => e
  puts "❌ Error loading Enhanced Burger Generator V6 - 605x300: #{e.message}"
end