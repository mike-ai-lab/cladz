# Test V11 VISIBLE Loading
# Run this in SketchUp Ruby Console to test loading

puts "=== TESTING V11 VISIBLE LOADING ==="

begin
  # Test if main file exists
  main_file = File.join(File.dirname(__dir__), 'cladzfinal_v11_visible.rb')
  puts "Main file exists: #{File.exist?(main_file)}"
  
  # Test if loader exists
  loader_file = File.join(File.dirname(__dir__), 'cladzfinal', 'cladzfinal_loader_v11_visible.rb')
  puts "Loader file exists: #{File.exist?(loader_file)}"
  
  # Test if core exists
  core_file = File.join(File.dirname(__dir__), 'cladzfinal', 'cladzfinal_core_v11_visible.rb')
  puts "Core file exists: #{File.exist?(core_file)}"
  
  # Test if dialog exists
  dialog_file = File.join(File.dirname(__dir__), 'cladzfinal', 'dialogs', 'CladzFinalDialog_V11_Visible.html')
  puts "Dialog file exists: #{File.exist?(dialog_file)}"
  
  # Try to load the extension
  puts "\n=== ATTEMPTING TO LOAD V11 VISIBLE ==="
  load File.join(File.dirname(__dir__), 'cladzfinal_v11_visible.rb')
  puts "✅ V11 VISIBLE loaded successfully!"
  
  # Check if menu was added
  puts "\n=== CHECKING MENU ==="
  extensions_menu = UI.menu("Extensions")
  puts "Extensions menu exists: #{!extensions_menu.nil?}"
  
rescue => e
  puts "❌ ERROR loading V11 VISIBLE: #{e.message}"
  puts e.backtrace.join("\n")
end

puts "\n=== TEST COMPLETED ==="