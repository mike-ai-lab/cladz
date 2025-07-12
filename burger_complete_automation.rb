# COMPLETE BURGER AUTOMATION
# Creates burger pattern + automatically cuts 600mm pieces into 300mm pairs
# SAFE: Only affects the layout it creates, nothing else in the project

module BurgerCompleteAutomation
  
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
  
  def self.create_complete_burger_pattern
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
    
    puts "BURGER AUTOMATION: Unit = #{unit_name}, Conversion = #{unit_conversion}"
    
    # BURGER PATTERN VALUES (corrected)
    length_values = [600.0, 300.0]  # 600mm pieces (will be cut) and 300mm pieces
    height_values = [300.0, 800.0, 300.0, 100.0]  # Bottom bun, Patty row, Cheese, Top bun
    thickness = 50.0  # 50mm thickness
    joint = 3.0  # 3mm joints (as per your parameters)
    
    puts "BURGER AUTOMATION: Pattern values:"
    puts "  Lengths: #{length_values} mm (600mm pieces will be cut into 300mm pairs)"
    puts "  Heights: #{height_values} mm"
    puts "  Thickness: #{thickness} mm"
    puts "  Joints: #{joint} mm"
    
    # Convert to SU units
    thickness_su = thickness * unit_conversion
    joint_su = joint * unit_conversion
    
    # Get face bounds
    bounds = face.bounds
    min_x = bounds.min.x
    min_y = bounds.min.y
    max_x = bounds.max.x
    max_y = bounds.max.y
    
    face_width_mm = (max_x - min_x) / unit_conversion
    face_height_mm = (max_y - min_y) / unit_conversion
    
    puts "BURGER AUTOMATION: Face bounds: #{face_width_mm.round(0)} × #{face_height_mm.round(0)} mm"
    
    # Ask for confirmation
    result = UI.messagebox(
      "🍔 COMPLETE BURGER AUTOMATION 🍔\n\n" +
      "Will create burger pattern with automatic patty cutting:\n\n" +
      "PATTERN:\n" +
      "• Row 1 (Bottom): 300mm high, 600mm pieces\n" +
      "• Row 2 (Patty):  800mm high, 300mm pieces\n" +
      "• Row 3 (Cheese): 300mm high, 600mm pieces\n" +
      "• Row 4 (Top):    100mm high, 600mm pieces\n\n" +
      "PATTY CUTTING:\n" +
      "• 600mm pieces → cut into 300mm + 300mm pairs\n" +
      "• 3mm gap between pieces\n" +
      "• Only affects generated layout\n\n" +
      "Face size: #{face_width_mm.round(0)} × #{face_height_mm.round(0)} mm\n" +
      "Thickness: #{thickness.round(0)} mm\n\n" +
      "Create complete burger pattern?",
      MB_YESNO
    )
    
    return unless result == 6  # Yes
    
    # Create material
    materials = model.materials
    material = materials["BurgerPattern_Complete"] || materials.add("BurgerPattern_Complete")
    material.color = Sketchup::Color.new(200, 150, 100)
    
    # Start operation
    model.start_operation("Complete Burger Pattern with Patty Cutting", true)
    
    begin
      # STEP 1: Create the burger pattern
      puts "BURGER AUTOMATION: STEP 1 - Creating burger pattern..."
      
      created_entities = []  # Track what we create
      element_count = 0
      pos_y = min_y
      row_index = 0
      max_elements = 100  # Reasonable limit
      
      while pos_y < max_y && element_count < max_elements
        # Get height for this row
        current_height_mm = get_cycling_value(height_values, row_index)
        current_height_su = current_height_mm * unit_conversion
        
        puts "BURGER AUTOMATION: Row #{row_index + 1}: height = #{current_height_mm.round(0)} mm"
        
        pos_x = min_x
        col_index = 0
        
        while pos_x < max_x && element_count < max_elements
          # Get length for this column
          current_length_mm = get_cycling_value(length_values, col_index)
          current_length_su = current_length_mm * unit_conversion
          
          # Check if element fits
          if pos_x + current_length_su > max_x
            break
          end
          
          # CREATE ELEMENT
          points = [
            Geom::Point3d.new(pos_x, pos_y, 0),
            Geom::Point3d.new(pos_x + current_length_su, pos_y, 0),
            Geom::Point3d.new(pos_x + current_length_su, pos_y + current_height_su, 0),
            Geom::Point3d.new(pos_x, pos_y + current_height_su, 0)
          ]
          
          # Add face
          new_face = model.entities.add_face(points)
          
          if new_face
            new_face.material = material
            new_face.back_material = material
            
            # Add thickness
            if thickness_su > 0
              begin
                new_face.pushpull(thickness_su)
                # Track the group created by pushpull
                created_entities << model.entities.to_a.last if model.entities.to_a.last.is_a?(Sketchup::Group)
              rescue => e
                puts "BURGER AUTOMATION: Could not add thickness: #{e.message}"
                created_entities << new_face
              end
            else
              created_entities << new_face
            end
            
            element_count += 1
            puts "BURGER AUTOMATION: Element #{element_count}: #{current_length_mm.round(0)}×#{current_height_mm.round(0)} mm"
          end
          
          pos_x += current_length_su + joint_su
          col_index += 1
        end
        
        pos_y += current_height_su + joint_su
        row_index += 1
      end
      
      puts "BURGER AUTOMATION: STEP 1 COMPLETE - Created #{element_count} elements"
      
      # STEP 2: Cut the 600mm pieces into 300mm pairs
      puts "BURGER AUTOMATION: STEP 2 - Cutting 600mm pieces into 300mm pairs..."
      
      cut_count = 0
      gap_size_su = 3 * unit_conversion  # 3mm gap
      
      # Process only the entities we just created
      created_entities.each do |entity|
        if entity.is_a?(Sketchup::Group)
          # Handle extruded faces (groups)
          entity.entities.each do |sub_entity|
            if sub_entity.is_a?(Sketchup::Face)
              if cut_600mm_piece_lengthwise(sub_entity, gap_size_su, unit_conversion)
                cut_count += 1
              end
            end
          end
        elsif entity.is_a?(Sketchup::Face)
          # Handle flat faces
          if cut_600mm_piece_lengthwise(entity, gap_size_su, unit_conversion)
            cut_count += 1
          end
        end
      end
      
      puts "BURGER AUTOMATION: STEP 2 COMPLETE - Cut #{cut_count} pieces"
      
      model.commit_operation
      
      puts "BURGER AUTOMATION: SUCCESS! Created #{element_count} elements, cut #{cut_count} pieces"
      UI.messagebox("🍔 COMPLETE BURGER SUCCESS! 🍔\n\n#{element_count} burger elements created\n#{cut_count} pieces cut into 300mm pairs\n\nYour complete burger pattern is ready!")
      
    rescue => e
      puts "BURGER AUTOMATION: Error: #{e.message}"
      puts e.backtrace.join("\n")
      model.abort_operation
      UI.messagebox("Error: #{e.message}")
    end
  end
  
  # Cut 600mm pieces lengthwise into 300mm + 300mm pairs
  def self.cut_600mm_piece_lengthwise(face, gap_size_su, unit_conversion)
    return false unless face && face.valid?
    
    begin
      # Get face bounds
      bounds = face.bounds
      face_width = bounds.max.x - bounds.min.x
      face_height = bounds.max.y - bounds.min.y
      
      face_width_mm = face_width / unit_conversion
      face_height_mm = face_height / unit_conversion
      
      # Only cut pieces that are approximately 600mm wide
      if face_width_mm < 580 || face_width_mm > 620  # Allow some tolerance
        return false  # Not a 600mm piece
      end
      
      puts "BURGER AUTOMATION: Cutting 600mm piece (#{face_width_mm.round(0)}×#{face_height_mm.round(0)} mm) lengthwise"
      
      # Calculate cut position (middle of width)
      cut_x = bounds.min.x + (face_width * 0.5)
      
      # Calculate gap boundaries
      gap_half = gap_size_su / 2.0
      gap_left = cut_x - gap_half
      gap_right = cut_x + gap_half
      
      # Get face boundaries
      min_y = bounds.min.y
      max_y = bounds.max.y
      min_z = bounds.min.z
      max_z = bounds.max.z
      
      # Create left piece (300mm)
      left_points = [
        Geom::Point3d.new(bounds.min.x, min_y, min_z),
        Geom::Point3d.new(gap_left, min_y, min_z),
        Geom::Point3d.new(gap_left, max_y, min_z),
        Geom::Point3d.new(bounds.min.x, max_y, min_z)
      ]
      
      # Create right piece (300mm)
      right_points = [
        Geom::Point3d.new(gap_right, min_y, min_z),
        Geom::Point3d.new(bounds.max.x, min_y, min_z),
        Geom::Point3d.new(bounds.max.x, max_y, min_z),
        Geom::Point3d.new(gap_right, max_y, min_z)
      ]
      
      # Get original face properties
      original_material = face.material
      original_back_material = face.back_material
      
      # Check if face has thickness
      face_thickness = max_z - min_z
      
      # Get the parent entities
      entities = face.parent.entities
      
      # Remove original face
      entities.erase_entities(face)
      
      # Create left piece
      left_face = entities.add_face(left_points)
      if left_face
        left_face.material = original_material
        left_face.back_material = original_back_material
        
        # Add thickness if original had it
        if face_thickness > 0.001
          begin
            left_face.pushpull(face_thickness)
          rescue => e
            puts "BURGER AUTOMATION: Could not add thickness to left piece: #{e.message}"
          end
        end
      end
      
      # Create right piece
      right_face = entities.add_face(right_points)
      if right_face
        right_face.material = original_material
        right_face.back_material = original_back_material
        
        # Add thickness if original had it
        if face_thickness > 0.001
          begin
            right_face.pushpull(face_thickness)
          rescue => e
            puts "BURGER AUTOMATION: Could not add thickness to right piece: #{e.message}"
          end
        end
      end
      
      puts "BURGER AUTOMATION: Successfully cut 600mm piece into 300mm + 300mm pair"
      return true
      
    rescue => e
      puts "BURGER AUTOMATION: Error cutting piece: #{e.message}"
      return false
    end
  end
  
end

# Add menu item
unless file_loaded?(__FILE__)
  extensions_menu = UI.menu("Extensions")
  extensions_menu.add_item("🍔 COMPLETE Burger Automation") { BurgerCompleteAutomation.create_complete_burger_pattern }
  file_loaded(__FILE__)
  puts "COMPLETE BURGER AUTOMATION: Menu added - Creates pattern + cuts patties!"
end

puts "COMPLETE BURGER AUTOMATION: Loaded - Full automation with safe patty cutting!"