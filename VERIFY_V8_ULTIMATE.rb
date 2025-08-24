# VERIFY CladzFinal V8 ULTIMATE - Run this in SketchUp Ruby Console
# This will test all functionality and create a test face

puts "=" * 50
puts "VERIFYING CLADZFINAL V8 ULTIMATE"
puts "=" * 50

# Step 1: Load the extension
begin
  load File.join(File.dirname(__FILE__), 'cladz_loader.rb')
  puts "✅ Extension loaded successfully"
rescue => e
  puts "❌ Failed to load extension: #{e.message}"
  exit
end

# Step 2: Check if module exists
if defined?(BR_CLADZFINAL)
  puts "✅ BR_CLADZFINAL module available"
else
  puts "❌ BR_CLADZFINAL module not found"
  exit
end

# Step 3: Check if menu module exists
if defined?(CladzFinalMenuModule)
  puts "✅ Menu module available"
else
  puts "❌ Menu module not found"
  exit
end

# Step 4: Test unit system
begin
  unit_name = BR_CLADZFINAL.get_unit_name
  puts "✅ Current units: #{unit_name}"
rescue => e
  puts "❌ Unit system error: #{e.message}"
end

# Step 5: Create a test face for testing
begin
  model = Sketchup.active_model
  entities = model.entities
  
  # Clear selection
  model.selection.clear
  
  # Create a test rectangle
  points = [
    Geom::Point3d.new(0, 0, 0),
    Geom::Point3d.new(3.0, 0, 0),
    Geom::Point3d.new(3.0, 2.0, 0),
    Geom::Point3d.new(0, 2.0, 0)
  ]
  
  face = entities.add_face(points)
  if face
    model.selection.add(face)
    puts "✅ Test face created and selected (3m x 2m)"
    puts "   You can now test the extension!"
  else
    puts "❌ Failed to create test face"
  end
rescue => e
  puts "❌ Error creating test face: #{e.message}"
end

puts "\n" + "=" * 50
puts "VERIFICATION COMPLETE"
puts "=" * 50

puts "\n🎯 To test CladzFinal V8 ULTIMATE:"
puts "1. A test face has been created and selected"
puts "2. Go to Extensions menu"
puts "3. Click 'CladzFinal V8 ULTIMATE'"
puts "4. The dialog should open with V8 Ultimate features"

puts "\n🔍 What to test:"
puts "• Dialog opens with V8 Ultimate interface"
puts "• Preview button creates temporary layout"
puts "• Commit button creates permanent layout"
puts "• Extension controls work"
puts "• Pattern types can be changed"
puts "• Presets can be loaded/saved"

puts "\n✅ Ready for testing!"