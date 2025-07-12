# Test script to verify the fix
puts "=== Testing Cladz Fix ==="

# Force reload the core module
load File.join(__dir__, 'cladz_core.rb')

puts "✓ Core module reloaded"

# Test if the problematic method exists
if BR_CLAZ.respond_to?(:get_dialog_values)
  puts "✗ ERROR: get_dialog_values method still exists!"
else
  puts "✓ get_dialog_values method removed successfully"
end

# Test if the new method exists
if BR_CLAZ.respond_to?(:process_layout_with_values)
  puts "✓ process_layout_with_values method exists"
else
  puts "✗ ERROR: process_layout_with_values method missing!"
end

# Test basic functionality
begin
  # Create a test face
  model = Sketchup.active_model
  entities = model.entities
  
  points = [
    Geom::Point3d.new(0, 0, 0),
    Geom::Point3d.new(100, 0, 0),
    Geom::Point3d.new(100, 100, 0),
    Geom::Point3d.new(0, 100, 0)
  ]
  
  face = entities.add_face(points)
  
  if face
    puts "✓ Test face created"
    
    face_position = CladzFacePosition.new
    face_position.face = face
    face_position.matrix = Geom::Transformation.new
    
    # Test the dialog display (should not crash)
    puts "✓ Testing dialog display..."
    BR_CLAZ.display_dialog(face_position, 0)
    puts "✓ Dialog displayed without errors"
    
  else
    puts "✗ Could not create test face"
  end
  
rescue => e
  puts "✗ Error during test: #{e.message}"
  puts e.backtrace.first(3)
end

puts "=== Test Complete ==="
puts ""
puts "🎯 Instructions:"
puts "1. Close any open Cladz dialogs"
puts "2. Restart SketchUp completely"
puts "3. Create a face and select it"
puts "4. Run Extensions > Cladz"
puts "5. The dialog should now work without get_element_value errors"