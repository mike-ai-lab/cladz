# LOAD CladzFinal V8 ULTIMATE PRECISION in SketchUp
# This loads the precision cutting version

puts "Loading CladzFinal V8 ULTIMATE with TRUE PRECISION CUTTING..."

# Load the precision cutting core directly
load File.join(File.dirname(__FILE__), '..', 'cladzfinal', 'cladzfinal_core_v8_ultimate.rb')

# Load the loader
load File.join(File.dirname(__FILE__), '..', 'cladzfinal', 'cladzfinal_loader_v8_ultimate.rb')

puts "✅ CladzFinal V8 ULTIMATE PRECISION loaded!"
puts "   → Check Extensions menu for 'CladzFinal V8 ULTIMATE'"
puts "   → Now with TRUE precision cutting at surface boundaries"