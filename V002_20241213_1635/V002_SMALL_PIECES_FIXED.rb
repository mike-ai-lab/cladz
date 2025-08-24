# CladzFinal V002 - SMALL PIECES REMOVAL FIXED
# Based on OOB logic for removing small pieces and extending previous elements

# Load the base files
load File.join(File.dirname(__FILE__), 'V002_FIXED_WORKING.rb')

module BR_CLADZFINAL_V002_WORKING
  
  # FIXED: GetNextValue function like in .rb for proper randomization
  def self.get_next_value(value_array, current_index, randomize_factor)
    puts "[V002] GetNextValue #{current_index}, randomize=#{randomize_factor}"
    result = 0.0
    
    if randomize_factor == 0.0 || !randomize_factor
      # No randomization, take next value in sequence
      current_index = 0 if current_index >= value_array.length
      result = value_array[current_index].to_f
      current_index = current_index + 1
    else
      # Randomization: pick a different index than the previous one
      max = value_array.length
      if max > 1
        new_index = current_index + (rand() * (max - 1) + 1).to_i
        new_index = new_index - max if new_index >= max
        result = value_array[new_index].to_f
        current_index = new_index
      else
        result = value_array[0].to_f
      end
    end
    
    puts "[V002] GetNextValue result: #{result}, next_index: #{current_index}"
    return [result, current_index]
  end
  
  # FIXED: Remove small pieces and extend previous elements (based on OOB logic)
  def self.remove_small_pieces_and_extend(main_group, min_size_su, unit_conversion)
    return unless main_group && main_group.valid?
    
    puts "[V002] Starting small piece removal (min size: #{(min_size_su * unit_conversion).round(1)}#{get_unit_name})"
    
    # Collect all faces from the group
    faces_in_group = []
    main_group.entities.each do |entity|
      if entity.is_a?(Sketchup::Face)
        faces_in_group << entity
      elsif entity.is_a?(Sketchup::Group) || entity.is_a?(Sketchup::ComponentInstance)
        # If faces are inside sub-groups (from pushpull), get the bottom face
        entity.entities.each do |sub_entity|
          if sub_entity.is_a?(Sketchup::Face)
            faces_in_group << sub_entity
            break # Take first face (usually the bottom one)
          end
        end
      end
    end
    
    return if faces_in_group.empty?
    
    removed_count = 0
    extended_count = 0
    
    # Group faces by rows (similar Y positions) - based on OOB logic
    tolerance = 10.0 * unit_conversion  # 10 unit tolerance for grouping rows
    rows = []
    
    faces_in_group.each do |face|
      next unless face && face.valid?
      
      # Get face bounds - handle both direct faces and faces in groups
      bounds = if face.parent.is_a?(Sketchup::Group) || face.parent.is_a?(Sketchup::ComponentInstance)
                 # Transform bounds to main group coordinate system
                 face_transform = face.parent.transformation
                 face_bounds = face.bounds
                 # Transform min and max points
                 min_transformed = face_bounds.min.transform(face_transform)
                 max_transformed = face_bounds.max.transform(face_transform)
                 # Create new bounding box
                 new_bounds = Geom::BoundingBox.new
                 new_bounds.add(min_transformed)
                 new_bounds.add(max_transformed)
                 new_bounds
               else
                 face.bounds
               end
      
      face_y = bounds.min.y
      
      # Find existing row or create new one
      row_found = false
      rows.each do |row|
        if (face_y - row[:y]).abs < tolerance
          row[:faces] << { face: face, bounds: bounds }
          row_found = true
          break
        end
      end
      
      unless row_found
        rows << { y: face_y, faces: [{ face: face, bounds: bounds }] }
      end
    end
    
    puts "[V002] Found #{rows.length} rows for processing"
    
    # Process each row - based on OOB logic
    rows.each_with_index do |row, row_index|
      next if row[:faces].empty?
      
      # Sort faces by X position within the row
      row[:faces].sort! { |a, b| a[:bounds].min.x <=> b[:bounds].min.x }
      
      puts "[V002] Processing row #{row_index + 1} with #{row[:faces].length} elements"
      
      # Check for small pieces and extend previous ones
      faces_to_remove = []
      
      row[:faces].each_with_index do |face_data, index|
        face = face_data[:face]
        bounds = face_data[:bounds]
        
        next unless face && face.valid?
        
        face_width = bounds.max.x - bounds.min.x
        
        puts "[V002] Element #{index + 1}: width = #{(face_width * unit_conversion).round(1)}#{get_unit_name}"
        
        # If this piece is too small and there's a previous piece to extend
        if face_width < min_size_su && index > 0
          previous_face_data = row[:faces][index - 1]
          previous_face = previous_face_data[:face]
          previous_bounds = previous_face_data[:bounds]
          
          if previous_face && previous_face.valid?
            puts "[V002] Found small piece (#{(face_width * unit_conversion).round(1)}#{get_unit_name}), extending previous element"
            
            begin
              # Calculate new width for the extended previous piece
              # It goes from the start of the previous piece to the end of the small piece
              new_width = (bounds.max.x - previous_bounds.min.x)
              height = previous_bounds.max.y - previous_bounds.min.y
              
              puts "[V002] Extending from #{(previous_bounds.width * unit_conversion).round(1)}#{get_unit_name} to #{(new_width * unit_conversion).round(1)}#{get_unit_name}"
              
              # Get material and properties from previous face
              material = get_face_material(previous_face)
              back_material = get_face_back_material(previous_face)
              thickness_value = get_face_thickness(previous_face)
              
              # Get the parent entities where we'll create the new face
              parent_entities = main_group.entities
              
              # Create points for the new extended face
              z_level = previous_bounds.min.z
              points = [
                Geom::Point3d.new(previous_bounds.min.x, previous_bounds.min.y, z_level),
                Geom::Point3d.new(previous_bounds.min.x + new_width, previous_bounds.min.y, z_level),
                Geom::Point3d.new(previous_bounds.min.x + new_width, previous_bounds.max.y, z_level),
                Geom::Point3d.new(previous_bounds.min.x, previous_bounds.max.y, z_level)
              ]
              
              # Remove both original elements
              remove_face_or_group(previous_face, main_group)
              remove_face_or_group(face, main_group)
              
              # Create new extended face
              new_face = parent_entities.add_face(points)
              
              if new_face
                new_face.material = material if material
                new_face.back_material = back_material if back_material
                
                # Add thickness if original had it
                if thickness_value > 0.001
                  begin
                    new_face.pushpull(thickness_value)
                  rescue => e
                    puts "[V002] Warning: Could not add thickness: #{e.message}"
                  end
                end
                
                # Update the row data
                row[:faces][index - 1] = { 
                  face: new_face, 
                  bounds: Geom::BoundingBox.new.tap { |bb| bb.add(points[0]); bb.add(points[2]) }
                }
                faces_to_remove << index
                
                extended_count += 1
                removed_count += 1
                
                puts "[V002] Successfully extended element and removed small piece"
              end
              
            rescue => e
              puts "[V002] Error extending element: #{e.message}"
              puts e.backtrace
            end
          end
        end
      end
      
      # Remove processed small faces from the row array
      faces_to_remove.sort.reverse.each { |i| row[:faces].delete_at(i) }
    end
    
    if removed_count > 0
      puts "[V002] ✅ Small piece removal completed: removed #{removed_count} pieces, extended #{extended_count} elements"
    else
      puts "[V002] No small pieces found to remove"
    end
  end
  
  # Helper: Get face material safely
  def self.get_face_material(face)
    return nil unless face && face.valid?
    
    if face.parent.is_a?(Sketchup::Group) || face.parent.is_a?(Sketchup::ComponentInstance)
      # If face is in a group, try to get material from the group or the face
      face.parent.material || face.material
    else
      face.material
    end
  end
  
  # Helper: Get face back material safely
  def self.get_face_back_material(face)
    return nil unless face && face.valid?
    
    if face.parent.is_a?(Sketchup::Group) || face.parent.is_a?(Sketchup::ComponentInstance)
      face.parent.back_material || face.back_material
    else
      face.back_material
    end
  end
  
  # Helper: Get face thickness safely
  def self.get_face_thickness(face)
    return 0.0 unless face && face.valid?
    
    if face.parent.is_a?(Sketchup::Group) || face.parent.is_a?(Sketchup::ComponentInstance)
      # If face is in a group (from pushpull), get the group's depth
      face.parent.bounds.depth
    else
      0.0
    end
  end
  
  # Helper: Remove face or its containing group safely
  def self.remove_face_or_group(face, main_group)
    return unless face && face.valid? && main_group && main_group.valid?
    
    begin
      if face.parent.is_a?(Sketchup::Group) || face.parent.is_a?(Sketchup::ComponentInstance)
        # If face is in a sub-group, remove the entire group
        if face.parent.parent == main_group.entities
          main_group.entities.erase_entities([face.parent])
        end
      else
        # If face is directly in main group, remove just the face
        main_group.entities.erase_entities([face])
      end
    rescue => e
      puts "[V002] Warning: Could not remove face/group: #{e.message}"
    end
  end
  
  # FIXED: Create layout with SMALL PIECE REMOVAL
  def self.create_layout(face_position, redo_mode = 0, options = {})
    return 0 unless face_position && face_position.face
    
    is_preview = options[:preview] || false
    
    begin
      model = Sketchup.active_model
      
      # Get active context
      active_entities, context_name = get_active_context
      
      if is_preview
        puts "[V002] Creating preview with small piece removal in #{context_name}..."
        remove_preview
      else
        model.start_operation("CladzFinal V002 Small Pieces Fixed", true)
        puts "[V002] Creating layout with small piece removal in #{context_name}..."
        remove_preview
      end
      
      # Use effective unit
      unit_conversion = get_effective_unit_conversion
      unit_name = get_effective_unit
      
      # Parse multi-values - DON'T shuffle here, we'll randomize during placement
      length_values = parse_multi_values(@@length.to_s, false)  # No shuffle here
      height_values = parse_multi_values(@@height.to_s, false)  # No shuffle here
      
      # Safe defaults
      if length_values.empty?
        case unit_name
        when "mm"
          length_values = [800.0, 900.0, 1000.0, 1100.0, 1200.0]
        when "cm"
          length_values = [80.0, 90.0, 100.0, 110.0, 120.0]
        when "m"
          length_values = [0.8, 0.9, 1.0, 1.1, 1.2]
        else
          length_values = [32.0, 36.0, 40.0, 44.0, 48.0]
        end
      end
      
      if height_values.empty?
        case unit_name
        when "mm"
          height_values = [450.0, 300.0, 150.0]
        when "cm"
          height_values = [45.0, 30.0, 15.0]
        when "m"
          height_values = [0.45, 0.3, 0.15]
        else
          height_values = [18.0, 12.0, 6.0]
        end
      end
      
      # Apply start row height rotation
      height_values = get_height_values_with_start_index(height_values, @@start_row_height_index)
      
      puts "[V002] Using lengths: #{length_values.map{|v| v.round(1)}.join(';')} #{unit_name}"
      puts "[V002] Using heights: #{height_values.map{|v| v.round(1)}.join(';')} #{unit_name}"
      puts "[V002] Randomization: Lengths=#{@@randomize_lengths}, Heights=#{@@randomize_heights}"
      
      # Convert to SketchUp units
      thickness_su = @@thickness * unit_conversion
      joint_length_su = @@joint_length * unit_conversion
      joint_width_su = @@joint_width * unit_conversion
      
      # Size validation
      avg_length = length_values.sum / length_values.length
      avg_height = height_values.sum / height_values.length
      avg_length_su = avg_length * unit_conversion
      avg_height_su = avg_height * unit_conversion
      
      min_size_su = case unit_name
      when "mm"
        50.0 * unit_conversion
      when "cm"
        5.0 * unit_conversion
      when "m"
        0.05 * unit_conversion
      else
        2.0 * unit_conversion
      end
      
      if avg_length_su < min_size_su || avg_height_su < min_size_su
        error_msg = "Elements too small!\n\n" +
                   "Size: #{avg_length.round(1)} × #{avg_height.round(1)} #{unit_name}\n" +
                   "Minimum: #{(min_size_su/unit_conversion).round(1)} #{unit_name}"
        
        if !is_preview
          UI.messagebox(error_msg)
          model.abort_operation
        end
        return 0
      end
      
      face = face_position.face
      face_matrix = face_position.matrix
      
      # Get face bounds
      original_bounds = face.bounds
      extended_bounds = calculate_extended_bounds(original_bounds, unit_conversion)
      
      cutting_bounds = if @@extension_uniform == 0.0 && @@extension_top == 0.0 && 
                          @@extension_right == 0.0 && @@extension_bottom == 0.0 && @@extension_left == 0.0
                         original_bounds
                       else
                         extended_bounds
                       end
      
      layout_width = cutting_bounds.max.x - cutting_bounds.min.x
      layout_height = cutting_bounds.max.y - cutting_bounds.min.y
      
      # Calculate grid to ensure complete coverage
      elements_x = ((layout_width + joint_length_su) / (avg_length_su + joint_length_su)).ceil + 1
      elements_y = ((layout_height + joint_width_su) / (avg_height_su + joint_width_su)).ceil + 1
      
      # Performance limits
      elements_x = [elements_x, 100].min
      elements_y = [elements_y, 100].min
      
      estimated_elements = elements_x * elements_y
      
      if estimated_elements > 1000
        if !is_preview
          result = UI.messagebox("Will create #{estimated_elements} elements. Continue?", MB_YESNO)
          if result != 6
            model.abort_operation
            return 0
          end
        end
      end
      
      # Calculate starting position using layout direction
      total_layout_width = elements_x * avg_length_su + (elements_x - 1) * joint_length_su
      total_layout_height = elements_y * avg_height_su + (elements_y - 1) * joint_width_su
      
      # FIXED: Use layout starting point direction
      start_x, start_y = calculate_start_position_by_direction(cutting_bounds, total_layout_width, total_layout_height)
      
      puts "[V002] Setup: #{elements_x}×#{elements_y} elements from #{@@layout_start_direction} with small piece removal"
      puts "[V002] Coverage area: #{(layout_width/unit_conversion).round(2)}×#{(layout_height/unit_conversion).round(2)} #{unit_name}"
      
      # Create materials
      materials = create_materials(@@color_name)
      base_material = materials.first
      
      # Create main group
      if is_preview
        main_group = active_entities.add_group
        main_group.name = "CladzFinal V002 Small Pieces Fixed Preview"
        @@preview_group = main_group
      else
        main_group = active_entities.add_group
        main_group.name = "CladzFinal V002 Small Pieces Fixed Layout"
      end
      
      # FIXED: Generate layout with PROPER RANDOMIZATION
      element_count = 0
      trimmed_count = 0
      
      # Initialize position variables
      pos_y = start_y
      row_offset = 0.0
      
      # Initialize randomization indices
      length_index = 0
      height_index = 0
      
      # Generate layout (same as randomization version)
      for row in 0...elements_y
        break if element_count >= 1000
        
        # Get current height with proper randomization
        if height_values.length > 1
          result = get_next_value(height_values, height_index, @@randomize_heights ? 1.0 : 0.0)
          current_height = result[0]
          height_index = result[1]
        else
          current_height = height_values[0]
        end
        current_height_su = current_height * unit_conversion
        
        # Calculate pattern offset for running bond with randomization
        case @@pattern_type
        when "running_bond"
          base_offset = (row % 2) * (avg_length_su + joint_length_su) * 0.5
          if @@randomize_lengths
            random_factor = ((2.0 * rand()) - 1.0) * 0.3
            row_offset = base_offset + (avg_length_su * random_factor)
          else
            row_offset = base_offset
          end
        when "stack_bond"
          if @@randomize_lengths
            random_factor = ((2.0 * rand()) - 1.0) * 0.1
            row_offset = avg_length_su * random_factor
          else
            row_offset = 0.0
          end
        else
          row_offset = (row % 2) * (avg_length_su + joint_length_su) * 0.5
        end
        
        pos_x = start_x + row_offset
        length_index = 0 unless @@randomize_lengths
        
        for col in 0...elements_x
          break if element_count >= 1000
          
          # Get current length with proper randomization
          if length_values.length > 1
            result = get_next_value(length_values, length_index, @@randomize_lengths ? 1.0 : 0.0)
            current_length = result[0]
            length_index = result[1]
          else
            current_length = length_values[0]
          end
          current_length_su = current_length * unit_conversion
          
          # Add small random variation to dimensions if randomization is enabled
          if @@randomize_lengths
            length_variation = ((2.0 * rand()) - 1.0) * 0.05
            current_length_su *= (1.0 + length_variation)
          end
          
          if @@randomize_heights
            height_variation = ((2.0 * rand()) - 1.0) * 0.05
            current_height_su *= (1.0 + height_variation)
          end
          
          element_right = pos_x + current_length_su
          element_top = pos_y + current_height_su
          
          # TRUE PRECISE CUTTING - Check overlap with cutting bounds
          intersect_left = [pos_x, cutting_bounds.min.x].max
          intersect_right = [element_right, cutting_bounds.max.x].min
          intersect_bottom = [pos_y, cutting_bounds.min.y].max
          intersect_top = [element_top, cutting_bounds.max.y].min
          
          # Only create element if there's meaningful overlap
          if intersect_left < intersect_right && intersect_bottom < intersect_top
            trimmed_width = intersect_right - intersect_left
            trimmed_height = intersect_top - intersect_bottom
            
            # Create element only if it has meaningful size
            if trimmed_width > 0.001 && trimmed_height > 0.001
              points = [
                Geom::Point3d.new(intersect_left, intersect_bottom, 0),
                Geom::Point3d.new(intersect_right, intersect_bottom, 0),
                Geom::Point3d.new(intersect_right, intersect_top, 0),
                Geom::Point3d.new(intersect_left, intersect_top, 0)
              ]
              
              begin
                face_element = main_group.entities.add_face(points)
                if face_element
                  face_element.material = base_material
                  face_element.back_material = base_material
                  
                  if thickness_su > 0.001
                    begin
                      face_element.pushpull(-thickness_su.abs)
                    rescue => e
                      puts "[V002] Could not add thickness: #{e.message}"
                    end
                  end
                  
                  element_count += 1
                  
                  # Check if element was trimmed
                  if trimmed_width < current_length_su - 0.001 || trimmed_height < current_height_su - 0.001
                    trimmed_count += 1
                  end
                end
              rescue => e
                puts "[V002] Could not create element: #{e.message}"
              end
            end
          end
          
          # Add random spacing variation to joints if randomization is enabled
          joint_length_variation = joint_length_su
          if @@randomize_lengths
            joint_variation = ((2.0 * rand()) - 1.0) * 0.2
            joint_length_variation *= (1.0 + joint_variation)
          end
          
          pos_x += current_length_su + joint_length_variation
        end
        
        # Add random spacing variation to row joints if randomization is enabled
        joint_width_variation = joint_width_su
        if @@randomize_heights
          joint_variation = ((2.0 * rand()) - 1.0) * 0.2
          joint_width_variation *= (1.0 + joint_variation)
        end
        
        pos_y += current_height_su + joint_width_variation
      end
      
      puts "[V002] Initial layout created: #{element_count} elements (#{trimmed_count} trimmed)"
      
      # FIXED: Apply small piece removal and extension (150mm minimum)
      min_piece_size = case unit_name
      when "mm"
        150.0 * unit_conversion
      when "cm"
        15.0 * unit_conversion
      when "m"
        0.15 * unit_conversion
      when "inches"
        6.0 * unit_conversion
      else
        6.0 * unit_conversion
      end
      
      puts "[V002] Applying small piece removal (minimum: #{(min_piece_size / unit_conversion).round(1)}#{unit_name})"
      remove_small_pieces_and_extend(main_group, min_piece_size, get_unit_conversion)
      
      # Count final elements
      final_count = 0
      main_group.entities.each do |entity|
        if entity.is_a?(Sketchup::Face)
          final_count += 1
        elsif entity.is_a?(Sketchup::Group) || entity.is_a?(Sketchup::ComponentInstance)
          final_count += 1
        end
      end
      
      if !is_preview
        model.commit_operation
        puts "[V002] Small pieces fixed layout completed: #{final_count} final elements"
        UI.messagebox("✅ Small Pieces Fixed Layout completed!\n\n#{final_count} elements created\nSmall pieces (<150#{unit_name}) removed and extended\nPattern: #{@@pattern_type.gsub('_', ' ').capitalize}\nStart: #{@@layout_start_direction}")
      else
        puts "[V002] Small pieces fixed preview completed: #{final_count} final elements"
      end
      
      puts "[V002] ✅ SUCCESS: #{final_count} elements with SMALL PIECES REMOVED from #{@@layout_start_direction}!"
      return 1
      
    rescue => e
      puts "[V002] ERROR: #{e.message}"
      puts e.backtrace
      if !is_preview
        model.abort_operation if model
      end
      return 0
    end
  end
  
end

# Update menu
if defined?(UI) && UI.respond_to?(:menu)
  # Remove old menu items
  begin
    UI.menu("Extensions").remove_item("CladzFinal V8 ULTIMATE")
    UI.menu("Extensions").remove_item("CladzFinal FIXED")
    UI.menu("Extensions").remove_item("CladzFinal V001 (2024-12-13 16:15)")
    UI.menu("Extensions").remove_item("CladzFinal V001 (2024-12-13 16:31)")
    UI.menu("Extensions").remove_item("CladzFinal V002 (2024-12-13 16:35)")
    UI.menu("Extensions").remove_item("CladzFinal V002 COMPLETE FIXED (2024-12-13 16:35)")
    UI.menu("Extensions").remove_item("CladzFinal V002 WORKING FIXED (2024-12-13 16:35)")
    UI.menu("Extensions").remove_item("CladzFinal V002 RANDOMIZATION FIXED (2024-12-13 16:35)")
  rescue
    # Ignore if doesn't exist
  end
  
  # Add new menu item
  UI.menu("Extensions").add_item("CladzFinal V002 SMALL PIECES FIXED (2024-12-13 16:35)") {
    model = Sketchup.active_model
    selection = model.selection
    
    if selection.empty?
      UI.messagebox("Please select a face first.")
      next
    end
    
    face = nil
    matrix = Geom::Transformation.new
    
    selection.each do |entity|
      if entity.is_a?(Sketchup::Face)
        face = entity
        break
      elsif entity.is_a?(Sketchup::Group) || entity.is_a?(Sketchup::ComponentInstance)
        entity.definition.entities.each do |sub_entity|
          if sub_entity.is_a?(Sketchup::Face)
            face = sub_entity
            matrix = entity.transformation
            break
          end
        end
        break if face
      end
    end
    
    if face
      face_position = CladzFinalFacePosition.new
      face_position.face = face
      face_position.matrix = matrix
      
      BR_CLADZFINAL_V002_WORKING.display_dialog(face_position, 0)
    else
      UI.messagebox("Please select a face.")
    end
  }
  
  puts "[V002] Menu updated: CladzFinal V002 SMALL PIECES FIXED (2024-12-13 16:35)"
end

puts "✅ CladzFinal V002 SMALL PIECES FIXED loaded! (2024-12-13 16:35)"
puts "   → SMALL PIECE REMOVAL: IMPLEMENTED - Removes pieces <150mm and extends previous"
puts "   → SEAMLESS EXTENSION: Previous elements extended to cover small piece areas"
puts "   → CONSTRUCTION STANDARDS: Follows proper masonry/cladding design principles"
puts "   → VISUAL ENHANCEMENT: Eliminates unsightly small pieces"
puts "   → BASED ON OOB LOGIC: Uses proven small piece removal algorithms"
puts "   → AUTOMATIC PROCESSING: Applied after main layout generation"
puts "   → Menu: 'CladzFinal V002 SMALL PIECES FIXED (2024-12-13 16:35)'"
puts ""
puts "🔧 LOADING COMMAND:"
puts "load File.join(Sketchup.find_support_file('Plugins'), 'cladz', 'V002_20241213_1635', 'V002_SMALL_PIECES_FIXED.rb')"