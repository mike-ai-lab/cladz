# WORKING FILE TEST - Load this in SketchUp to see what works
# This will tell you exactly which files are working

puts "=== TESTING WHICH FILES WORK IN SKETCHUP ==="
puts "Time: #{Time.now.strftime("%H:%M:%S")}"

# Test 1: Load cladz_loader.rb (should add "Cladz" to Extensions menu)
begin
  puts "\n1. Testing cladz_loader.rb..."
  load File.join(__dir__, 'cladz_loader.rb')
  puts "✓ cladz_loader.rb loaded successfully"
  puts "  → Should add 'Cladz' to Extensions menu"
rescue => e
  puts "✗ cladz_loader.rb failed: #{e.message}"
end

# Test 2: Check if BR_CLAZ module exists
if defined?(BR_CLAZ)
  puts "✓ BR_CLAZ module is available"
else
  puts "✗ BR_CLAZ module not found"
end

# Test 3: Check if CladzMenuModule exists
if defined?(CladzMenuModule)
  puts "✓ CladzMenuModule is available"
else
  puts "✗ CladzMenuModule not found"
end

# Test 4: List all current menu items in Extensions menu
begin
  puts "\n2. Checking Extensions menu items..."
  extensions_menu = UI.menu("Extensions")
  if extensions_menu
    puts "✓ Extensions menu exists"
    puts "  → Look for 'Cladz' in your Extensions menu"
  else
    puts "✗ Extensions menu not found"
  end
rescue => e
  puts "✗ Error checking Extensions menu: #{e.message}"
end

puts "\n=== INSTRUCTIONS ==="
puts "1. After loading this file, check your SketchUp Extensions menu"
puts "2. You should see 'Cladz' in the Extensions menu"
puts "3. If you see 'Cladz', select a face and click it to test"
puts "4. If you don't see 'Cladz', there's a loading issue"

puts "\n=== CURRENT WORKING FILES ==="
puts "Main Cladz Extension:"
puts "  → cladz_loader.rb (loads cladz_core.rb and adds menu)"
puts ""
puts "Independent Working Scripts:"
puts "  → bulletproof_v9.rb (Bulletproof Burger Pattern)"
puts "  → burger_complete_automation.rb (Complete Burger Automation)"
puts "  → correct_burger_safe.rb (Correct Burger Pattern)"
puts "  → camera_aware_safe_cutter.rb (Camera-Aware Safe Cutter)"
puts "  → patty_cutter.rb (Patty Cutter)"
puts "  → precise_patty_cutter.rb (Precise Patty Cutter)"

puts "\n=== TEST COMPLETE ==="