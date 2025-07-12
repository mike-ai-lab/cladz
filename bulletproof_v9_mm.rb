# BULLETPROOF V9 MM - PROPER MM UNITS ONLY
# No more unit confusion - everything in MM as it should be!

module BULLETPROOF_V9_MM
  
  def self.get_unit_conversion
    unit = Sketchup.active_model.options["UnitsOptions"]["LengthUnit"]
    conversions = [1.0, 12.0, 0.1/2.54, 1.0/2.54, 100.0/2.54]
    return conversions[unit] if unit >= 0 && unit <= 4
    1.0/2.54
  end
  
  def self.get_unit_name
    unit = Sketchup.active_model.options["UnitsOptions"]["LengthUnit"]
    unit_names = ["inches", "feet", "mm", "cm", "m"]
    unit_names[unit] || "mm"
  end
  
  def self.parse_multi_values(value_string)
    if value_string.is_a?(String) && value_string.include?(';')
      value_string.split(';').map { |v| v.strip.to_f }.reject { |v| v <= 0 }
    else
      [value_string.to_f].reject { |v| v <= 0 }
    end
  end
  
  def self.get_cycling_value(values_array, index)
    return 600 if values_array.empty?
    values_array[index % values_array.size]
  end
  
  def self.create_burger_layout
    model = Sketchup.active_model
    selection = model.selection
    
    if selection.empty?
      UI.messagebox("Select a face first!")
      return
    end
    
    face = nil
    selection.each do |entity|
      if entity.is_a?(Sketchup::Face)
        face = entity
        break
      end
    end
    
    unless face
      UI.messagebox("Select a face first!")
      return
    end
    
    # Get unit info
    unit_conversion = get_unit_conversion
    unit_name = get_unit_name
    
    puts "BULLETPROOF MM: Unit = #{unit_name}, Conversion = #{unit_conversion}"
    
    # FORCE MM VALUES - NO MORE CONFUSION!
    length_values = [600.0, 300.0]  # 600mm and 300mm pieces
    height_values = [300.0, 800.0, 300.0, 100.0]  # Your burger layers in MM
    thickness = 50.0  # 50mm thickness
    joint = 10.0  # 10mm joints
    
    puts "BULLETPROOF MM: Using FIXED MM values:"
    puts "  Lengths: #{length_values} mm"
    puts "  Heights: #{height_values} mm"
    puts "  Thickness: #{thickness} mm"
    
    # Convert to SU units
    thickness_su = thickness * unit_conversion
    joint_su = joint * unit_conversion
    
    puts "BULLETPROOF MM: Converted to SU units:"
    puts "  Thickness: #{thickness}mm → #{thickness_su} SU"
    puts "  Joint: #{joint}mm → #{joint_su} SU"
    
    # Get face bounds
    bounds = face.bounds
    min_x = bounds.min.x
    min_y = bounds.min.y
    max_x = bounds.max.x
    max_y = bounds.max.y
    
    face_width_mm = (max_x - min_x) / unit_conversion
    face_height_mm = (max_y - min_y) / unit_conversion
    
    puts "BULLETPROOF MM: Face bounds: #{face_width_mm.round(0)} × #{face_height_mm.round(0)} mm"
    
    # Ask for confirmation with CORRECT MM VALUES
    result = UI.messagebox(
      "🍔 BURGER PATTERN READY (MM UNITS) 🍔\n\n" +
      "Row 1 (Bottom): 300mm high, 600mm pieces\n" +
      "Row 2 (Patty):  800mm high, 300mm pieces\n" +
      "Row 3 (Cheese): 300mm high, 600mm pieces\n" +
      "Row 4 (Top):    100mm high, 600mm pieces\n\n" +
      "Face size: #{face_width_mm.round(0)} × #{face_height_mm.round(0)} mm\n" +
      "Thickness: #{thickness.round(0)} mm\n\n" +
      "Create pattern?",
      MB_YESNO
    )
    
    return unless result == 6  # Yes
    
    # Create material
    materials = model.materials
    material = materials["BurgerPattern_MM"] || materials.add("BurgerPattern_MM")
    material.color = Sketchup::Color.new(200, 150, 100)
    
    # Start operation
    model.start_operation("Bulletproof Burger Pattern MM", true)
    
    begin
      element_count = 0
      pos_y = min_y
      row_index = 0
      max_elements = 100  # Reasonable limit
      
      puts "BULLETPROOF MM: Starting generation with MM values..."
      
      while pos_y < max_y && element_count < max_elements
        # Get height for this row in MM, then convert to SU
        current_height_mm = get_cycling_value(height_values, row_index)
        current_height_su = current_height_mm * unit_conversion
        
        puts "BULLETPROOF MM: Row #{row_index + 1}: height = #{current_height_mm.round(0)} mm"
        
        pos_x = min_x
        col_index = 0
        
        while pos_x < max_x && element_count < max_elements
          # Get length for this column in MM, then convert to SU
          current_length_mm = get_cycling_value(length_values, col_index)
          current_length_su = current_length_mm * unit_conversion
          
          # Check if element fits
          if pos_x + current_length_su > max_x
            break
          end
          
          # CREATE ELEMENT DIRECTLY IN MODEL
          points = [
            Geom::Point3d.new(pos_x, pos_y, 0),
            Geom::Point3d.new(pos_x + current_length_su, pos_y, 0),
            Geom::Point3d.new(pos_x + current_length_su, pos_y + current_height_su, 0),
            Geom::Point3d.new(pos_x, pos_y + current_height_su, 0)
          ]
          
          # Add face directly to model
          new_face = model.entities.add_face(points)
          
          if new_face
            new_face.material = material
            new_face.back_material = material
            
            # Add thickness
            if thickness_su > 0
              begin
                new_face.pushpull(thickness_su)
              rescue => e
                puts "BULLETPROOF MM: Could not add thickness: #{e.message}"
              end
            end
            
            element_count += 1
            puts "BULLETPROOF MM: Element #{element_count}: #{current_length_mm.round(0)}×#{current_height_mm.round(0)} mm"
          end
          
          pos_x += current_length_su + joint_su
          col_index += 1
        end
        
        pos_y += current_height_su + joint_su
        row_index += 1
      end
      
      model.commit_operation
      
      puts "BULLETPROOF MM: SUCCESS! Created #{element_count} elements"
      UI.messagebox("🍔 BULLETPROOF MM SUCCESS! 🍔\n\n#{element_count} burger pattern elements created\n\nAll dimensions in MM as they should be!\nNo group deletion issues!")
      
    rescue => e
      puts "BULLETPROOF MM: Error: #{e.message}"
      puts e.backtrace.join("\n")
      model.abort_operation
      UI.messagebox("Error: #{e.message}")
    end
  end
  
end

# Add menu
unless file_loaded?(__FILE__)
  extensions_menu = UI.menu("Extensions")
  extensions_menu.add_item("🍔 BULLETPROOF MM Burger Pattern") { BULLETPROOF_V9_MM.create_burger_layout }
  file_loaded(__FILE__)
  puts "BULLETPROOF MM: Menu added - PROPER MM UNITS ONLY!"
end

puts "BULLETPROOF MM: Loaded - Everything in MM, no unit confusion!"