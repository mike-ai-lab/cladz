# SIMPLE WORKING CLADZ - GUARANTEED TO WORK
# Load this file in SketchUp Ruby Console: load 'SIMPLE_WORKING_CLADZ.rb'

puts "=== LOADING SIMPLE WORKING CLADZ ==="

# Simple Cladz Module - Everything in one file
module SimpleWorkingCladz
  
  def self.get_unit_conversion
    unit = Sketchup.active_model.options["UnitsOptions"]["LengthUnit"]
    conversions = [1.0, 12.0, 0.1/2.54, 1.0/2.54, 100.0/2.54]
    return conversions[unit] if unit >= 0 && unit <= 4
    1.0/2.54
  end
  
  def self.get_unit_name
    unit = Sketchup.active_model.options["UnitsOptions"]["LengthUnit"]
    unit_names = ["inches", "feet", "mm", "cm", "m"]
    unit_names[unit] || "cm"
  end
  
  def self.create_simple_layout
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
      UI.messagebox("Please select a face!")
      return
    end
    
    # Get unit info
    unit_conversion = get_unit_conversion
    unit_name = get_unit_name
    
    # Simple input dialog
    prompts = ["Length (#{unit_name}):", "Height (#{unit_name}):", "Thickness (#{unit_name}):"]
    defaults = ["1.0", "0.3", "0.02"]
    
    input = UI.inputbox(prompts, defaults, "Simple Cladz Layout")
    return unless input
    
    length = input[0].to_f * unit_conversion
    height = input[1].to_f * unit_conversion
    thickness = input[2].to_f * unit_conversion
    
    if length <= 0 || height <= 0
      UI.messagebox("Invalid dimensions!")
      return
    end
    
    # Start operation
    model.start_operation("Simple Cladz Layout", true)
    
    begin
      # Create group
      group = model.entities.add_group
      group.name = "Simple Cladz Layout"
      
      # Get face bounds
      bounds = face.bounds
      min_x = bounds.min.x
      max_x = bounds.max.x
      min_y = bounds.min.y
      max_y = bounds.max.y
      
      # Create material
      materials = model.materials
      material = materials.add("SimpleCladz")
      material.color = Sketchup::Color.new(180, 120, 80)
      
      # Generate simple grid
      element_count = 0
      pos_y = min_y
      
      while pos_y < max_y && element_count < 100
        pos_x = min_x
        
        while pos_x < max_x && element_count < 100
          # Create rectangle
          points = [
            Geom::Point3d.new(pos_x, pos_y, 0),
            Geom::Point3d.new(pos_x + length, pos_y, 0),
            Geom::Point3d.new(pos_x + length, pos_y + height, 0),
            Geom::Point3d.new(pos_x, pos_y + height, 0)
          ]
          
          rect_face = group.entities.add_face(points)
          if rect_face
            rect_face.material = material
            rect_face.back_material = material
            
            # Add thickness
            if thickness > 0
              begin
                rect_face.pushpull(thickness)
              rescue => e
                puts "Warning: Could not add thickness: #{e.message}"
              end
            end
            
            element_count += 1
          end
          
          pos_x += length + (0.01 * unit_conversion) # Small gap
        end
        
        pos_y += height + (0.01 * unit_conversion) # Small gap
      end
      
      model.commit_operation
      
      UI.messagebox("Simple Cladz Layout created!\n\n#{element_count} elements\nLength: #{input[0]} #{unit_name}\nHeight: #{input[1]} #{unit_name}")
      puts "✓ Simple Cladz Layout created with #{element_count} elements"
      
    rescue => e
      model.abort_operation
      UI.messagebox("Error creating layout: #{e.message}")
      puts "✗ Error: #{e.message}"
    end
  end
  
end

# Add menu item
unless file_loaded?(__FILE__)
  extensions_menu = UI.menu("Extensions")
  extensions_menu.add_separator
  extensions_menu.add_item("✅ SIMPLE Working Cladz") { SimpleWorkingCladz.create_simple_layout }
  file_loaded(__FILE__)
  puts "✅ SIMPLE Working Cladz menu added successfully!"
end

puts "✅ SIMPLE WORKING CLADZ LOADED - Check Extensions menu!"
puts "   → Look for '✅ SIMPLE Working Cladz' in Extensions menu"
puts "   → Select a face and click it to test"