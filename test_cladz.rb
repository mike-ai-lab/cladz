# Cladz Extension Test - Completely Isolated Testing
# No references to any other extension

puts "=== Testing Cladz Extension (Isolated) ==="
puts "[Cladz] Test started at #{Time.now.strftime("%H:%M-%d")}"

# Test 1: Load core module
begin
  load File.join(__dir__, 'cladz_core.rb')
  puts "✓ Cladz core module loaded successfully"
rescue => e
  puts "✗ Error loading Cladz core: #{e.message}"
  puts "  #{e.backtrace.first}"
  exit
end

# Test 2: Check if BR_CLAZ module exists
if defined?(BR_CLAZ)
  puts "✓ BR_CLAZ module exists"
else
  puts "✗ BR_CLAZ module not found"
  exit
end

# Test 3: Check if CladzFacePosition class exists
if defined?(CladzFacePosition)
  puts "✓ CladzFacePosition class exists"
else
  puts "✗ CladzFacePosition class not found"
end

# Test 4: Check if CladzConfig module exists
if defined?(CladzConfig)
  puts "✓ CladzConfig module exists"
  puts "  Plugin directory: #{CladzConfig::PLUGIN_DIR}"
  puts "  Version: #{CladzConfig::VERSION}"
else
  puts "✗ CladzConfig module not found"
end

# Test 5: Test string loading
begin
  BR_CLAZ.load_strings
  puts "✓ String loading works"
rescue => e
  puts "✗ String loading failed: #{e.message}"
end

# Test 6: Test string retrieval
begin
  test_str = BR_CLAZ.get_string("Length (cm)")
  puts "✓ String retrieval works: '#{test_str}'"
rescue => e
  puts "✗ String retrieval failed: #{e.message}"
end

# Test 7: Test unit conversion
begin
  conversion = BR_CLAZ.get_unit_conversion
  puts "✓ Unit conversion works: #{conversion}"
rescue => e
  puts "✗ Unit conversion failed: #{e.message}"
end

# Test 8: Test material creation
begin
  materials = BR_CLAZ.create_materials("Cladz-Test", 0.0, 1)
  puts "✓ Material creation works: #{materials.size} materials created"
rescue => e
  puts "✗ Material creation failed: #{e.message}"
end

# Test 9: Check dialog file exists
dialog_path = Sketchup.find_support_file('dialogs/CladzONE.html', 'Plugins/cladz/')
if dialog_path && File.exist?(dialog_path)
  puts "✓ Cladz dialog file found at: #{dialog_path}"
else
  puts "✗ Cladz dialog file not found"
end

# Test 10: Check preset files exist
preset_dir = File.join(Sketchup.find_support_file('Plugins'), 'cladz', 'presets')
if File.directory?(preset_dir)
  preset_files = Dir[File.join(preset_dir, '*.cladz')]
  puts "✓ Cladz presets directory found with #{preset_files.length} preset files"
  preset_files.each do |file|
    puts "  - #{File.basename(file)}"
  end
else
  puts "✗ Cladz presets directory not found"
end

# Test 11: Test CladzGeomTools
if defined?(CladzGeomTools)
  puts "✓ CladzGeomTools module exists"
  
  # Test mean point calculation
  begin
    # Create test vertices
    test_vertices = [
      OpenStruct.new(position: Geom::Point3d.new(0, 0, 0)),
      OpenStruct.new(position: Geom::Point3d.new(10, 0, 0)),
      OpenStruct.new(position: Geom::Point3d.new(10, 10, 0)),
      OpenStruct.new(position: Geom::Point3d.new(0, 10, 0))
    ]
    
    mean_point = CladzGeomTools.get_mean_point(test_vertices)
    if mean_point && mean_point.x == 5.0 && mean_point.y == 5.0
      puts "✓ CladzGeomTools.get_mean_point works correctly"
    else
      puts "✗ CladzGeomTools.get_mean_point calculation error"
    end
  rescue => e
    puts "✗ CladzGeomTools.get_mean_point failed: #{e.message}"
  end
else
  puts "✗ CladzGeomTools module not found"
end

# Test 13: Check for any remaining references to original extension
test_content = File.read(__FILE__)
forbidden_terms = ['', '', '', '.'] # skip:scanner
found_terms = []

forbidden_terms.each do |term|
  test_content.each_line.with_index(1) do |line, lineno|
    next if line.include?('skip:scanner')
    if line.include?(term) && !line.strip.start_with?("#")
      found_terms << "#{term} (line #{lineno})"
    end
  end
end

if found_terms.empty?
  puts "✓ No forbidden terms found in test file"
else
  puts "✗ Found forbidden terms: #{found_terms.join(', ')}"
end

puts ""
puts "=== Cladz Extension Test Complete ==="
puts "[Cladz] Test completed at #{Time.now.strftime("%H:%M-%d")}"
puts ""
puts "🎯 Next Steps:"
puts "1. Restart SketchUp completely"
puts "2. Look for 'Cladz' in Extensions menu"
puts "3. Create a face and select it"
puts "4. Run Extensions > Cladz"
puts "5. Verify dialog opens without errors"
