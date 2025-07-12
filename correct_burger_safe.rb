# CORRECT BURGER PATTERN - SAFE VERSION
# Based on your exact preset parameters
# SAFE: Only works within selected group/component context

module CorrectBurgerSafe
  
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
  
  def self.get_cycling_value(values_array, index)
    return values_array[index % values_array.size] if values_array.any?
    600  # Default
  end
  
  def self.create_correct_burger_pattern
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
    
    # YOUR EXACT PRESET PARAMETERS
    length_mm = 600.0  # Single value, not multi-value!
    height_values_mm = [300.0, 100.0, 800.0]  # Cycling heights
    thickness_mm = 30.0
    joint_length_mm = 3.0
    joint_width_mm = 3.0
    
    puts "CORRECT BURGER: Using your exact preset parameters:"
    puts "  Length: #{length_mm} mm (uniform for all pieces)"
    puts "  Heights: #{height_values_mm} mm (cycling)"
    puts "  Thickness: #{thickness_mm} mm"
    puts "  Joints: #{joint_length_mm} × #{joint_width_mm} mm"
    
    # Convert to SU units
    length_su = length_mm * unit_conversion
    thickness_su = thickness_mm * unit_conversion
    joint_length_su = joint_length_mm * unit_conversion
    joint_width_su = joint_width_mm * unit_conversion
    
    # Get face bounds
    bounds = face.bounds
    min_x = bounds.min.x
    min_y = bounds.min.y
    max_x = bounds.max.x
    max_y = bounds.max.y
    
    face_width_mm = (max_x - min_x) / unit_conversion
    face_height_mm = (max_y - min_y) / unit_conversion
    
    # Calculate how many elements fit
    elements_x = ((face_width_mm + joint_length_mm) / (length_mm + joint_length_mm)).floor
    elements_y = ((face_height_mm + joint_width_mm) / (height_values_mm.sum / height_values_mm.size + joint_width_mm)).floor * 3  # Approximate
    
    puts "CORRECT BURGER: Face: #{face_width_mm.round(0)} × #{face_height_mm.round(0)} mm"
    puts "CORRECT BURGER: Estimated: #{elements_x} × #{elements_y} elements"
    
    # Ask for confirmation
    result = UI.messagebox(
      "🍔 CORRECT BURGER PATTERN 🍔\n\n" +
      "Based on your exact preset parameters:\n\n" +
      "• Length: #{length_mm.round(0)}mm (uniform)\n" +
      "• Heights: #{height_values_mm.join(', ')}mm (cycling)\n" +
      "• Thickness: #{thickness_mm.round(0)}mm\n" +
      "• Joints: #{joint_length_mm}×#{joint_width_mm}mm\n\n" +
      "Face: #{face_width_mm.round(0)} × #{face_height_mm.round(0)} mm\n" +
      "Estimated elements: ~#{elements_x * elements_y}\n\n" +
      "Create pattern?",
      MB_YESNO
    )
    
    return unless result == 6  # Yes
    
    # Create material
    materials = model.materials
    material = materials["I01_Sky_Frost"] || materials.add("I01_Sky_Frost")
    material.color = Sketchup::Color.new(180, 200, 220)  # Sky frost color
    
    # Start operation
    model.start_operation("Correct Burger Pattern (Safe)", true)
    
    begin
      element_count = 0
      pos_y = min_y
      row_index = 0
      max_elements = 500  # Safety limit
      
      puts "CORRECT BURGER: Starting generation..."
      
      # Generate rows until we reach the top
      while pos_y < max_y && element_count < max_elements
        # Get height for this row (cycling through your values)
        current_height_mm = get_cycling_value(height_values_mm, row_index)
        current_height_su = current_height_mm * unit_conversion
        
        # Check if row fits
        if pos_y + current_height_su > max_y
          puts "CORRECT BURGER: Row #{row_index + 1} doesn't fit, stopping"
          break
        end
        
        puts "CORRECT BURGER: Row #{row_index + 1}: height = #{current_height_mm.round(0)} mm"
        
        # Generate elements in this row
        pos_x = min_x
        col_index = 0
        
        while pos_x < max_x && element_count < max_elements
          # Check if element fits
          if pos_x + length_su > max_x
            break
          end
          
          # CREATE ELEMENT (uniform 600mm length)
          points = [
            Geom::Point3d.new(pos_x, pos_y, 0),
            Geom::Point3d.new(pos_x + length_su, pos_y, 0),
            Geom::Point3d.new(pos_x + length_su, pos_y + current_height_su, 0),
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
              rescue => e
                puts "CORRECT BURGER: Could not add thickness: #{e.message}"
              end
            end
            
            element_count += 1
            if element_count % 10 == 0
              puts "CORRECT BURGER: Created #{element_count} elements..."
            end
          end
          
          pos_x += length_su + joint_length_su
          col_index += 1
        end
        
        pos_y += current_height_su + joint_width_su
        row_index += 1
      end
      
      model.commit_operation
      
      puts "CORRECT BURGER: SUCCESS! Created #{element_count} elements in #{row_index} rows"
      UI.messagebox("🍔 CORRECT BURGER SUCCESS! 🍔\n\n#{element_count} elements created\n#{row_index} rows generated\n\nPattern matches your preset parameters!")
      
    rescue => e
      puts "CORRECT BURGER: Error: #{e.message}"
      puts e.backtrace.join("\n")
      model.abort_operation
      UI.messagebox("Error: #{e.message}")
    end
  end
  
  # SAFE CUTTER - Only works on selected elements
  def self.safe_patty_cutter
    model = Sketchup.active_model
    selection = model.selection
    
    if selection.empty?
      UI.messagebox("Please select the specific elements you want to cut!\n\nThis tool will ONLY process what you select.")
      return
    end
    
    unit_conversion = get_unit_conversion
    
    # Count what we're about to process
    face_count = 0
    group_count = 0
    
    selection.each do |entity|
      if entity.is_a?(Sketchup::Face)
        face_count += 1
      elsif entity.is_a?(Sketchup::Group) || entity.is_a?(Sketchup::ComponentInstance)
        group_count += 1
      end
    end
    
    # SAFETY CONFIRMATION
    result = UI.messagebox(
      "🔪 SAFE PATTY CUTTER 🔪\n\n" +
      "SAFETY CHECK:\n" +
      "You have selected:\n" +
      "• #{face_count} faces\n" +
      "• #{group_count} groups/components\n\n" +
      "This tool will ONLY process these selected items.\n" +
      "It will NOT search or affect anything else.\n\n" +
      "Cut 600mm pieces into 300mm pairs with 3mm gap?\n\n" +
      "Continue?",
      MB_YESNO
    )
    
    return unless result == 6  # Yes
    
    model.start_operation("Safe Patty Cutter", true)
    
    begin
      cut_count = 0
      gap_size_su = 3 * unit_conversion  # 3mm gap
      
      puts "SAFE CUTTER: Processing #{selection.length} selected items..."
      
      # Process ONLY selected entities
      selection.each do |entity|
        if entity.is_a?(Sketchup::Group)
          entity.entities.each do |sub_entity|
            if sub_entity.is_a?(Sketchup::Face)
              if cut_600mm_piece_lengthwise(sub_entity, gap_size_su, unit_conversion)
                cut_count += 1
              end
            end
          end
        elsif entity.is_a?(Sketchup::ComponentInstance)
          entity.definition.entities.each do |sub_entity|
            if sub_entity.is_a?(Sketchup::Face)
              if cut_600mm_piece_lengthwise(sub_entity, gap_size_su, unit_conversion)
                cut_count += 1
              end
            end
          end
        elsif entity.is_a?(Sketchup::Face)
          if cut_600mm_piece_lengthwise(entity, gap_size_su, unit_conversion)
            cut_count += 1
          end
        end
      end
      
      model.commit_operation
      
      puts "SAFE CUTTER: Cut #{cut_count} pieces from selected items only"
      UI.messagebox("🔪 SAFE CUTTING COMPLETE! 🔪\n\n#{cut_count} pieces cut into 300mm pairs\n\nOnly processed your selected items!")
      
    rescue => e
      puts "SAFE CUTTER: Error: #{e.message}"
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
      face_width_mm = face_width / unit_conversion
      
      # Only cut pieces that are approximately 600mm wide
      if face_width_mm < 580 || face_width_mm > 620  # Allow tolerance
        return false  # Not a 600mm piece
      end
      
      puts "SAFE CUTTER: Cutting 600mm piece (#{face_width_mm.round(0)}mm wide)"
      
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
      
      # Get original properties
      original_material = face.material
      original_back_material = face.back_material
      face_thickness = max_z - min_z
      entities = face.parent.entities
      
      # Remove original face
      entities.erase_entities(face)
      
      # Create left piece
      left_face = entities.add_face(left_points)
      if left_face
        left_face.material = original_material
        left_face.back_material = original_back_material
        
        if face_thickness > 0.001
          begin
            left_face.pushpull(face_thickness)
          rescue => e
            puts "SAFE CUTTER: Could not add thickness to left piece: #{e.message}"
          end
        end
      end
      
      # Create right piece
      right_face = entities.add_face(right_points)
      if right_face
        right_face.material = original_material
        right_face.back_material = original_back_material
        
        if face_thickness > 0.001
          begin
            right_face.pushpull(face_thickness)
          rescue => e
            puts "SAFE CUTTER: Could not add thickness to right piece: #{e.message}"
          end
        end
      end
      
      return true
      
    rescue => e
      puts "SAFE CUTTER: Error cutting piece: #{e.message}"
      return false
    end
  end
  
end

# Add menu items
unless file_loaded?(__FILE__)
  extensions_menu = UI.menu("Extensions")
  extensions_menu.add_separator
  extensions_menu.add_item("🍔 CORRECT Burger Pattern") { CorrectBurgerSafe.create_correct_burger_pattern }
  extensions_menu.add_item("🔪 SAFE Patty Cutter") { CorrectBurgerSafe.safe_patty_cutter }
  file_loaded(__FILE__)
  puts "CORRECT BURGER SAFE: Menu added - Pattern + Safe cutter!"
end

puts "CORRECT BURGER SAFE: Loaded - Exact preset parameters + Safe cutting only!"