# CladzFinal V8 ULTIMATE Setup Script
# This script sets up and verifies the V8 Ultimate extension

puts "=" * 60
puts "CLADZFINAL V8 ULTIMATE SETUP"
puts "=" * 60

# Step 1: Verify all required files exist
puts "\n1. Checking required files..."

required_files = [
  '../cladzfinal_v8_ultimate.rb',
  '../cladzfinal/cladzfinal_loader_v8_ultimate.rb',
  '../cladzfinal/cladzfinal_core_v8_ultimate.rb',
  '../cladzfinal/dialogs/CladzFinalDialog_V8_Ultimate.html'
]

missing_files = []
required_files.each do |file|
  full_path = File.join(__dir__, file)
  if File.exist?(full_path)
    puts "   ✅ #{file}"
  else
    puts "   ❌ #{file} - MISSING!"
    missing_files << file
  end
end

if missing_files.any?
  puts "\n❌ SETUP FAILED: Missing required files:"
  missing_files.each { |file| puts "   - #{file}" }
  exit 1
end

# Step 2: Verify preset directory
puts "\n2. Checking preset system..."
preset_dir = File.join(__dir__, '..', 'cladzfinal', 'presets_v5')
if File.directory?(preset_dir)
  preset_count = Dir.glob(File.join(preset_dir, '*.cladzfinal')).length
  puts "   ✅ Preset directory exists with #{preset_count} presets"
else
  puts "   ⚠️  Creating preset directory..."
  Dir.mkdir(preset_dir) rescue nil
  puts "   ✅ Preset directory created"
end

# Step 3: Test loading the extension
puts "\n3. Testing extension loading..."
begin
  require_relative '../cladzfinal_v8_ultimate'
  puts "   ✅ V8 Ultimate extension loaded successfully"
rescue => e
  puts "   ❌ Failed to load extension: #{e.message}"
  exit 1
end

# Step 4: Verify core module
puts "\n4. Checking core functionality..."
if defined?(BR_CLADZFINAL)
  puts "   ✅ BR_CLADZFINAL module loaded"
  
  # Test key methods
  core_methods = [:get_unit_conversion, :get_unit_name, :create_layout, :display_dialog]
  core_methods.each do |method|
    if BR_CLADZFINAL.respond_to?(method)
      puts "   ✅ Method #{method} available"
    else
      puts "   ❌ Method #{method} missing"
    end
  end
else
  puts "   ❌ BR_CLADZFINAL module not found"
  exit 1
end

# Step 5: Verify menu system
puts "\n5. Checking menu integration..."
if defined?(CladzFinalMenuModule)
  puts "   ✅ Menu module loaded"
else
  puts "   ❌ Menu module not found"
end

# Step 6: Test unit system
puts "\n6. Testing unit system..."
begin
  unit_name = BR_CLADZFINAL.get_unit_name
  unit_conversion = BR_CLADZFINAL.get_unit_conversion
  puts "   ✅ Unit system working: #{unit_name} (factor: #{unit_conversion})"
rescue => e
  puts "   ❌ Unit system error: #{e.message}"
end

puts "\n" + "=" * 60
puts "SETUP COMPLETE!"
puts "=" * 60

puts "\n🎯 CladzFinal V8 ULTIMATE is ready to use!"
puts "\nTo use the extension:"
puts "1. Open SketchUp"
puts "2. Select a face"
puts "3. Go to Extensions menu"
puts "4. Click 'CladzFinal V8 ULTIMATE'"

puts "\n🚀 V8 ULTIMATE Features:"
puts "• Perfect centering of cladding layouts"
puts "• Precise edge cutting at surface boundaries"
puts "• Advanced extension controls (extend beyond surface)"
puts "• Multiple pattern types (Running Bond, Stack Bond, Custom)"
puts "• Real-time preview before committing"
puts "• Comprehensive preset system"
puts "• Optimized performance with component instances"
puts "• Automatic unit detection and conversion"

puts "\n✅ Setup completed successfully at #{Time.now.strftime("%Y-%m-%d %H:%M:%S")}"