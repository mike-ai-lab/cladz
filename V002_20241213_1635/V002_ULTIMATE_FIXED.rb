# CladzFinal V002 - ULTIMATE FIXED VERSION
# Fixed small piece removal with optional dialog control

# Load the base files
load File.join(File.dirname(__FILE__), 'V002_FIXED_WORKING.rb')

module BR_CLADZFINAL_V002_WORKING
  
  # Add new variables for small piece removal
  @@remove_small_pieces = false
  @@min_piece_size = 150.0  # Default 150mm
  
  # FIXED: GetNextValue function
  def self.get_next_value(value_array, current_index, randomize_factor)
    result = 0.0
    
    if randomize_factor == 0.0 || !randomize_factor
      current_index = 0 if current_index >= value_array.length
      result = value_array[current_index].to_f
      current_index = current_index + 1
    else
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
    
    return [result, current_index]
  end
  
  # FIXED: Proper small piece removal that actually works
  def self.remove_small_pieces_and_extend_properly(main_group, min_size_su, unit_conversion)
    return unless main_group && main_group.valid?
    return unless @@remove_small_pieces
    
    puts "[V002] Starting PROPER small piece removal (min size: #{(min_size_su / unit_conversion).round(1)}#{get_unit_name})"
    
    # Collect all face entities (not sub-groups)
    all_faces = []
    main_group.entities.each do |entity|
      if entity.is_a?(Sketchup::Face)
        all_faces << entity
      elsif (entity.is_a?(Sketchup::Group) || entity.is_a?(Sketchup::ComponentInstance)) && entity.entities.length > 0
        # Get the base face from pushpulled elements
        entity.entities.each do |sub_entity|
          if sub_entity.is_a?(Sketchup::Face)
            all_faces << sub_entity
            break
          end
        end
      end
    end
    
    return if all_faces.empty?
    
    puts "[V002] Found #{all_faces.length} faces to analyze"
    
    # Group faces by rows with proper tolerance
    tolerance = 5.0 / unit_conversion  # 5 units in current measurement
    rows = []
    
    all_faces.each do |face|
      next unless face && face.valid?
      
      # Get face bounds in world coordinates
      bounds = face.bounds
      if face.parent.is_a?(Sketchup::Group) || face.parent.is_a?(Sketchup::ComponentInstance)
        # Transform bounds if face is in a group
        transform = face.parent.transformation
        min_pt = bounds.min.transform(transform)
        max_pt = bounds.max.transform(transform)
        bounds = Geom::BoundingBox.new
        bounds.add(min_pt)
        bounds.add(max_pt)
      end
      
      face_y = bounds.min.y
      face_width = bounds.width
      
      # Skip faces that are too small to be meaningful (likely precision errors)
      next if face_width < 0.001
      
      # Find existing row or create new one
      row_found = false
      rows.each do |row|
        if (face_y - row[:y]).abs < tolerance
          row[:faces] << { face: face, bounds: bounds, width: face_width }
          row_found = true
          break
        end
      end
      
      unless row_found
        rows << { y: face_y, faces: [{ face: face, bounds: bounds, width: face_width }] }
      end
    end
    
    puts "[V002] Organized into #{rows.length} rows"
    
    removed_count = 0
    extended_count = 0
    
    # Process each row
    rows.each_with_index do |row, row_index|
      next if row[:faces].empty?
      
      # Sort faces by X position
      row[:faces].sort! { |a, b| a[:bounds].min.x <=> b[:bounds].min.x }
      
      puts "[V002] Processing row #{row_index + 1} with #{row[:faces].length} elements"
      
      # Find small pieces and extend previous elements
      i = 0
      while i < row[:faces].length
        face_data = row[:faces][i]
        face = face_data[:face]
        bounds = face_data[:bounds]
        width = face_data[:width]
        
        # Skip if face is no longer valid
        unless face && face.valid?
          i += 1
          next
        end
        
        puts "[V002] Element #{i + 1}: width = #{(width / unit_conversion).round(1)}#{get_unit_name}"
        
        # Check if this is a small piece and there's a previous element
        if width < min_size_su && i > 0
          prev_data = row[:faces][i - 1]
          prev_face = prev_data[:face]
          prev_bounds = prev_data[:bounds]
          
          # Skip if previous face is no longer valid
          unless prev_face && prev_face.valid?
            i += 1
            next
          end
          
          puts "[V002] Found small piece (#{(width / unit_conversion).round(1)}#{get_unit_name}), extending previous element"
          
          begin
            # Calculate new extended width
            new_width = bounds.max.x - prev_bounds.min.x
            height = prev_bounds.height
            
            # Validate the new dimensions
            if new_width <= prev_bounds.width || new_width < 0.001 || height < 0.001
              puts "[V002] Invalid extension dimensions, skipping"
              i += 1
              next
            end
            
            puts "[V002] Extending from #{(prev_bounds.width / unit_conversion).round(1)}#{get_unit_name} to #{(new_width / unit_conversion).round(1)}#{get_unit_name}"
            
            # Get properties from previous element
            prev_material = get_face_material_safe(prev_face)
            prev_back_material = get_face_back_material_safe(prev_face)
            prev_thickness = get_face_thickness_safe(prev_face)
            
            # Create new extended face points
            z_level = prev_bounds.min.z
            new_points = [
              Geom::Point3d.new(prev_bounds.min.x, prev_bounds.min.y, z_level),
              Geom::Point3d.new(prev_bounds.min.x + new_width, prev_bounds.min.y, z_level),
              Geom::Point3d.new(prev_bounds.min.x + new_width, prev_bounds.min.y + height, z_level),
              Geom::Point3d.new(prev_bounds.min.x, prev_bounds.min.y + height, z_level)
            ]
            
            # Validate points are not duplicates
            if new_points.uniq.length < 4
              puts "[V002] Duplicate points detected, skipping extension"
              i += 1
              next
            end
            
            # Remove both original elements safely
            remove_element_safely(prev_face, main_group)
            remove_element_safely(face, main_group)
            
            # Create new extended element
            new_face = main_group.entities.add_face(new_points)
            
            if new_face && new_face.valid?
              # Apply materials
              new_face.material = prev_material if prev_material
              new_face.back_material = prev_back_material if prev_back_material
              
              # Add thickness if original had it
              if prev_thickness > 0.001
                begin
                  new_face.pushpull(-prev_thickness.abs)
                rescue => e
                  puts "[V002] Could not add thickness: #{e.message}"
                end
              end
              
              # Update the row data
              new_bounds = Geom::BoundingBox.new
              new_bounds.add(new_points[0])
              new_bounds.add(new_points[2])
              
              row[:faces][i - 1] = { face: new_face, bounds: new_bounds, width: new_width }
              row[:faces].delete_at(i)  # Remove the small piece entry
              
              extended_count += 1
              removed_count += 1
              
              puts "[V002] Successfully extended element"
              
              # Don't increment i since we removed an element
              next
            else
              puts "[V002] Failed to create extended face"
            end
            
          rescue => e
            puts "[V002] Error extending element: #{e.message}"
          end
        end
        
        i += 1
      end
    end
    
    if removed_count > 0
      puts "[V002] ✅ Small piece removal completed: removed #{removed_count} pieces, extended #{extended_count} elements"
    else
      puts "[V002] No small pieces found to remove"
    end
  end
  
  # Helper: Safely get face material
  def self.get_face_material_safe(face)
    return nil unless face && face.valid?
    
    begin
      if face.parent.is_a?(Sketchup::Group) || face.parent.is_a?(Sketchup::ComponentInstance)
        face.parent.material || face.material
      else
        face.material
      end
    rescue
      nil
    end
  end
  
  # Helper: Safely get face back material
  def self.get_face_back_material_safe(face)
    return nil unless face && face.valid?
    
    begin
      if face.parent.is_a?(Sketchup::Group) || face.parent.is_a?(Sketchup::ComponentInstance)
        face.parent.back_material || face.back_material
      else
        face.back_material
      end
    rescue
      nil
    end
  end
  
  # Helper: Safely get face thickness
  def self.get_face_thickness_safe(face)
    return 0.0 unless face && face.valid?
    
    begin
      if face.parent.is_a?(Sketchup::Group) || face.parent.is_a?(Sketchup::ComponentInstance)
        face.parent.bounds.depth
      else
        0.0
      end
    rescue
      0.0
    end
  end
  
  # Helper: Safely remove element
  def self.remove_element_safely(face, main_group)
    return unless face && face.valid? && main_group && main_group.valid?
    
    begin
      if face.parent.is_a?(Sketchup::Group) || face.parent.is_a?(Sketchup::ComponentInstance)
        # Remove the containing group
        parent_group = face.parent
        if parent_group.parent == main_group.entities
          main_group.entities.erase_entities([parent_group])
        end
      else
        # Remove just the face
        main_group.entities.erase_entities([face])
      end
    rescue => e
      puts "[V002] Warning: Could not remove element: #{e.message}"
    end
  end
  
  # Process layout with values including small piece removal settings
  def self.process_layout_with_values(values_json, face_position, redo_mode, is_preview = false)
    begin
      values = JSON.parse(values_json)
      puts "[V002] Processing values (preview=#{is_preview}): #{values}"
      
      # Store values
      @@length = values['length'].to_s
      @@height = values['height'].to_s
      @@thickness = values['thickness'].to_f
      @@joint_length = values['joint_length'].to_f
      @@joint_width = values['joint_width'].to_f
      @@row_offset = values['row_offset'].to_f
      @@color_name = values['color_name'].to_s
      
      @@edge_handling = values['edge_handling'] || "precise_cut"
      @@extension_uniform = (values['extension_uniform'] || 0.0).to_f
      @@extension_top = (values['extension_top'] || 0.0).to_f
      @@extension_right = (values['extension_right'] || 0.0).to_f
      @@extension_bottom = (values['extension_bottom'] || 0.0).to_f
      @@extension_left = (values['extension_left'] || 0.0).to_f
      @@pattern_type = values['pattern_type'] || "running_bond"
      
      # Store new features
      @@manual_unit = values['manual_unit'] || "auto"
      @@layout_start_direction = values['layout_start_direction'] || "center"
      @@start_row_height_index = (values['start_row_height_index'] || 2).to_i
      @@randomize_lengths = values['randomize_lengths'] || false
      @@randomize_heights = values['randomize_heights'] || false
      
      # NEW: Store small piece removal settings
      @@remove_small_pieces = values['remove_small_pieces'] || false
      @@min_piece_size = (values['min_piece_size'] || 150.0).to_f
      
      puts "[V002] Features: Unit=#{@@manual_unit}, Direction=#{@@layout_start_direction}, StartRow=#{@@start_row_height_index}, RandomL=#{@@randomize_lengths}, RandomH=#{@@randomize_heights}"
      puts "[V002] Small pieces: Remove=#{@@remove_small_pieces}, MinSize=#{@@min_piece_size}"
      
      result = create_layout(face_position, redo_mode, { preview: is_preview })
      
      if result == 0
        if !is_preview
          UI.messagebox("Layout creation failed.")
        end
      else
        puts "[V002] Layout #{is_preview ? 'preview' : 'permanent'} created with ULTIMATE FIXES!"
      end
      
      return result
      
    rescue => e
      puts "[V002] Error: #{e.message}"
      if !is_preview
        UI.messagebox("Error: #{e.message}")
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
    UI.menu("Extensions").remove_item("CladzFinal V002 SMALL PIECES FIXED (2024-12-13 16:35)")
  rescue
    # Ignore if doesn't exist
  end
  
  # Add new menu item
  UI.menu("Extensions").add_item("CladzFinal V002 ULTIMATE FIXED (2024-12-13 16:35)") {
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
  
  puts "[V002] Menu updated: CladzFinal V002 ULTIMATE FIXED (2024-12-13 16:35)"
end

puts "✅ CladzFinal V002 ULTIMATE FIXED loaded! (2024-12-13 16:35)"
puts "   → SMALL PIECE REMOVAL: OPTIONAL - Toggle on/off with user input"
puts "   → USER CONTROL: Input field for minimum piece size"
puts "   → PROPER EXTENSION: Fixed algorithm that actually extends previous elements"
puts "   → NO INFINITE LOOPS: Fixed 0.0mm width handling"
puts "   → NO DUPLICATE POINTS: Proper validation before face creation"
puts "   → CONSTRUCTION STANDARDS: Professional quality results"
puts "   → Menu: 'CladzFinal V002 ULTIMATE FIXED (2024-12-13 16:35)'"
puts ""
puts "🔧 LOADING COMMAND:"
puts "load File.join(Sketchup.find_support_file('Plugins'), 'cladz', 'V002_20241213_1635', 'V002_ULTIMATE_FIXED.rb')"