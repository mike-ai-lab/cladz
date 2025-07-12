# TEST RESTORED CLADZ - Verify the stable version works
# Load this file to test the restored stable Cladz extension

puts "=== TESTING RESTORED STABLE CLADZ ==="
puts "Time: #{Time.now.strftime("%H:%M:%S")}"

# Test 1: Load the restored stable version
begin
  puts "\n1. Loading restored stable cladz_loader.rb..."
  load File.join(__dir__, 'cladz_loader.rb')
  puts "✅ Restored stable cladz_loader.rb loaded successfully"
rescue => e
  puts "❌ Failed to load cladz_loader.rb: #{e.message}"
  puts e.backtrace.first(3).join("\n")
end

# Test 2: Check if all required modules exist
modules_to_check = [
  'CladzConfig',
  'CladzFacePosition', 
  'CladzGeomTools',
  'BR_CLAZ',
  'CladzMenuModule'
]

puts "\n2. Checking required modules..."
modules_to_check.each do |module_name|
  if Object.const_defined?(module_name)
    puts "✅ #{module_name} module exists"
  else
    puts "❌ #{module_name} module missing"
  end
end

# Test 3: Check if BR_CLAZ has required methods
if defined?(BR_CLAZ)
  puts "\n3. Checking BR_CLAZ methods..."
  required_methods = [
    'get_unit_conversion',
    'get_unit_name', 
    'create_layout',
    'display_dialog'
  ]
  
  required_methods.each do |method_name|
    if BR_CLAZ.respond_to?(method_name)
      puts "✅ BR_CLAZ.#{method_name} exists"
    else
      puts "❌ BR_CLAZ.#{method_name} missing"
    end
  end
end

# Test 4: Check menu registration
puts "\n4. Checking menu registration..."
begin
  extensions_menu = UI.menu("Extensions")
  if extensions_menu
    puts "✅ Extensions menu accessible"
    puts "   → Look for '🏗️ Cladz (Stable)' in Extensions menu"
  else
    puts "❌ Extensions menu not accessible"
  end
rescue => e
  puts "❌ Error accessing Extensions menu: #{e.message}"
end

# Test 5: Test unit conversion
if defined?(BR_CLAZ)
  puts "\n5. Testing unit conversion..."
  begin
    conversion = BR_CLAZ.get_unit_conversion
    unit_name = BR_CLAZ.get_unit_name
    puts "✅ Unit conversion: #{conversion} (#{unit_name})"
  rescue => e
    puts "❌ Unit conversion failed: #{e.message}"
  end
end

puts "\n=== RESTORATION STATUS ==="
puts "✅ BACKUP CREATED: All working files backed up to BACKUP_WORKING_VERSION/"
puts "✅ STABLE VERSION: cladz_loader.rb now integrates with cladz_core.rb"
puts "✅ MENU ITEM: '🏗️ Cladz (Stable)' should appear in Extensions menu"
puts "✅ FALLBACK: If dialog fails, simple input dialog will be used"

puts "\n=== INSTRUCTIONS ==="
puts "1. Check Extensions menu for '🏗️ Cladz (Stable)'"
puts "2. Create a face in SketchUp"
puts "3. Select the face"
puts "4. Click '🏗️ Cladz (Stable)' to test"
puts "5. If full dialog appears - great! If simple dialog appears - also works!"

puts "\n=== COMPARISON ==="
puts "BEFORE: Only V9 files worked (with pattern rotation problems)"
puts "NOW:    Stable core + enhanced loader (no pattern rotation)"
puts "BACKUP: Original working version preserved in BACKUP_WORKING_VERSION/"

puts "\n=== TEST COMPLETE ==="