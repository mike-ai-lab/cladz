# Test CladzFinal V8 ULTIMATE Extension
# This file tests the V8 Ultimate version to ensure it's working properly

puts "=== TESTING CLADZFINAL V8 ULTIMATE ==="

# Test 1: Load the V8 Ultimate extension
begin
  require_relative '../cladzfinal_v8_ultimate'
  puts "✅ Test 1 PASSED: V8 Ultimate extension loaded successfully"
rescue => e
  puts "❌ Test 1 FAILED: Could not load V8 Ultimate extension: #{e.message}"
  exit
end

# Test 2: Check if BR_CLADZFINAL module exists
begin
  if defined?(BR_CLADZFINAL)
    puts "✅ Test 2 PASSED: BR_CLADZFINAL module is defined"
  else
    puts "❌ Test 2 FAILED: BR_CLADZFINAL module not found"
    exit
  end
rescue => e
  puts "❌ Test 2 FAILED: Error checking BR_CLADZFINAL: #{e.message}"
  exit
end

# Test 3: Check if core methods exist
begin
  methods_to_check = [
    :get_unit_conversion,
    :get_unit_name,
    :create_materials,
    :create_cladding_component,
    :create_layout,
    :display_dialog
  ]
  
  missing_methods = []
  methods_to_check.each do |method|
    unless BR_CLADZFINAL.respond_to?(method)
      missing_methods << method
    end
  end
  
  if missing_methods.empty?
    puts "✅ Test 3 PASSED: All core methods are available"
  else
    puts "❌ Test 3 FAILED: Missing methods: #{missing_methods.join(', ')}"
    exit
  end
rescue => e
  puts "❌ Test 3 FAILED: Error checking methods: #{e.message}"
  exit
end

# Test 4: Check if dialog file exists
begin
  dialog_path = File.join(__dir__, '..', 'cladzfinal', 'dialogs', 'CladzFinalDialog_V8_Ultimate.html')
  if File.exist?(dialog_path)
    puts "✅ Test 4 PASSED: V8 Ultimate dialog file exists"
  else
    puts "❌ Test 4 FAILED: V8 Ultimate dialog file not found at: #{dialog_path}"
  end
rescue => e
  puts "❌ Test 4 FAILED: Error checking dialog file: #{e.message}"
end

# Test 5: Check if preset directory exists
begin
  preset_dir = File.join(__dir__, '..', 'cladzfinal', 'presets_v5')
  if File.directory?(preset_dir)
    preset_count = Dir.glob(File.join(preset_dir, '*.cladzfinal')).length
    puts "✅ Test 5 PASSED: Preset directory exists with #{preset_count} presets"
  else
    puts "❌ Test 5 FAILED: Preset directory not found at: #{preset_dir}"
  end
rescue => e
  puts "❌ Test 5 FAILED: Error checking preset directory: #{e.message}"
end

# Test 6: Check if menu module exists
begin
  if defined?(CladzFinalMenuModule)
    puts "✅ Test 6 PASSED: CladzFinalMenuModule is defined"
  else
    puts "❌ Test 6 FAILED: CladzFinalMenuModule not found"
  end
rescue => e
  puts "❌ Test 6 FAILED: Error checking menu module: #{e.message}"
end

# Test 7: Test unit conversion
begin
  unit_conversion = BR_CLADZFINAL.get_unit_conversion
  unit_name = BR_CLADZFINAL.get_unit_name
  puts "✅ Test 7 PASSED: Unit system working - #{unit_name} (conversion: #{unit_conversion})"
rescue => e
  puts "❌ Test 7 FAILED: Error testing unit conversion: #{e.message}"
end

# Test 8: Test material creation
begin
  materials = BR_CLADZFINAL.create_materials("Test-V8-Material")
  if materials && materials.length > 0
    puts "✅ Test 8 PASSED: Material creation working"
  else
    puts "❌ Test 8 FAILED: Material creation returned empty result"
  end
rescue => e
  puts "❌ Test 8 FAILED: Error testing material creation: #{e.message}"
end

puts ""
puts "=== V8 ULTIMATE TEST SUMMARY ==="
puts "If all tests passed, the V8 Ultimate extension is ready to use!"
puts "To use it:"
puts "1. Select a face in SketchUp"
puts "2. Go to Extensions menu"
puts "3. Click 'CladzFinal V8 ULTIMATE'"
puts ""
puts "Features available in V8 Ultimate:"
puts "• Perfect centering of layouts"
puts "• Precise edge cutting"
puts "• Advanced extension controls"
puts "• Multiple pattern types (Running Bond, Stack Bond, Custom)"
puts "• Real-time preview"
puts "• Preset system"
puts "• Optimized performance with components"
puts ""