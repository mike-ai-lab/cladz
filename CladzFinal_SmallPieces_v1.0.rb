# CladzFinal Small Pieces Enhanced v1.0 - Main Loader
# This file loads the actual extension from the cladz subdirectory

puts "Loading CladzFinal Small Pieces Enhanced v1.0..."

begin
  # Load the actual extension file from the cladz subdirectory
  cladz_path = File.join(File.dirname(__FILE__), 'cladz', 'CladzFinal_SmallPieces_v1.0.rb')
  
  if File.exist?(cladz_path)
    load cladz_path
    puts "✅ CladzFinal Small Pieces Enhanced v1.0 loaded successfully from cladz directory"
  else
    puts "❌ ERROR: Could not find CladzFinal_SmallPieces_v1.0.rb in cladz directory"
    puts "   Expected path: #{cladz_path}"
  end
  
rescue => e
  puts "❌ ERROR loading CladzFinal Small Pieces Enhanced v1.0: #{e.message}"
  puts e.backtrace
end