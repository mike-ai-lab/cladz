# Simple test to verify Cladz extension works
puts "=== Testing Cladz Extension ==="

# Test if we can create a simple layout
begin
  # Create a test face
  model = Sketchup.active_model
  entities = model.entities
  
  # Create a simple rectangle face
  points = [
    Geom::Point3d.new(0, 0, 0),
    Geom::Point3d.new(100, 0, 0),
    Geom::Point3d.new(100, 100, 0),
    Geom::Point3d.new(0, 100, 0)
  ]
  
  face = entities.add_face(points)
  
  if face
    puts "✓ Test face created successfully"
    
    # Create face position
    face_position = CladzFacePosition.new
    face_position.face = face
    face_position.matrix = Geom::Transformation.new
    
    puts "✓ Face position created"
    
    # Test basic layout creation
    result = BR_CLAZ.create_layout(face_position, 0, {})
    
    if result == 1
      puts "✓ Layout created successfully!"
    else
      puts "✗ Layout creation failed"
    end
    
  else
    puts "✗ Could not create test face"
  end
  
rescue => e
  puts "✗ Error during test: #{e.message}"
  puts e.backtrace.first(3)
end

puts "=== Test Complete ==="