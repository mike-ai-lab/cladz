# Simple Test for V11 VISIBLE
# This creates a minimal working version to test basic functionality

puts "=== SIMPLE V11 TEST STARTING ==="

# Simple test module
module SimpleV11Test
  
  def self.create_simple_layout
    puts "Creating simple test layout..."
    
    model = Sketchup.active_model
    selection = model.selection
    
    if selection.empty?
      UI.messagebox("Please select a face first!")
      return
    end
    
    # Find first face
    face = nil
    selection.each do |entity|
      if entity.is_a?(Sketchup::Face)
        face = entity
        break
      end
    end
    
    unless face
      UI.messagebox("No face selected!")
      return
    end
    
    puts "Found face with bounds: #{face.bounds}"
    
    # Start operation
    model.start_operation("Simple V11 Test", true)
    
    begin
      # Create a simple group
      group = model.entities.add_group
      group.name = "SimpleV11Test_#{Time.now.strftime("%H%M%S")}"
      
      # Get face bounds
      bounds = face.bounds
      width = bounds.max.x - bounds.min.x
      height = bounds.max.y - bounds.min.y
      
      puts "Face size: #{width} × #{height}"
      
      # Create a simple rectangle in the group
      points = [
        [bounds.min.x + width * 0.1, bounds.min.y + height * 0.1, 0],
        [bounds.min.x + width * 0.9, bounds.min.y + height * 0.1, 0],
        [bounds.min.x + width * 0.9, bounds.min.y + height * 0.9, 0],
        [bounds.min.x + width * 0.1, bounds.min.y + height * 0.9, 0]
      ]
      
      test_face = group.entities.add_face(points)
      
      if test_face
        # Create material
        materials = model.materials
        test_material = materials.add("SimpleV11Test")
        test_material.color = Sketchup::Color.new(255, 100, 0)  # Bright orange
        
        test_face.material = test_material
        test_face.back_material = test_material
        
        # Add thickness
        test_face.pushpull(0.1)  # 10cm thickness
        
        puts "✅ Simple test layout created successfully!"
        UI.messagebox("Simple V11 test completed!\nCreated orange rectangle on selected face.")
      else
        puts "❌ Failed to create test face"
        UI.messagebox("Failed to create test face")
      end
      
      model.commit_operation
      
    rescue => e
      puts "❌ Error in simple test: #{e.message}"
      puts e.backtrace.join("\n")
      model.abort_operation
      UI.messagebox("Error in simple test: #{e.message}")
    end
  end
  
  # Add menu item
  unless file_loaded?(__FILE__)
    extensions_menu = UI.menu("Extensions")
    extensions_menu.add_item("Simple V11 Test") { self.create_simple_layout }
    file_loaded(__FILE__)
    puts "Simple V11 Test menu added"
  end
  
end

puts "=== SIMPLE V11 TEST LOADED ==="