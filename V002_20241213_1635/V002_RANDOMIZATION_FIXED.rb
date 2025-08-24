# CladzFinal V002 - RANDOMIZATION FIXED VERSION
# Based on .rb logic for proper row shifting and offsetting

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
  
  # FIXED: Create layout with PROPER RANDOMIZATION like .rb
  def self.create_layout(face_position, redo_mode = 0, options = {})
    return 0 unless face_position && face_position.face
    
    is_preview = options[:preview] || false
    
    begin
      model = Sketchup.active_model
      
      # Get active context
      active_entities, context_name = get_active_context
      
      if is_preview
        puts "[V002] Creating RANDOMIZED preview in #{context_name}..."
        remove_preview
      else
        model.start_operation("CladzFinal V002 RANDOMIZED Layout", true)
        puts "[V002] Creating RANDOMIZED layout in #{context_name}..."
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
      
      puts "[V002] Setup: #{elements_x}×#{elements_y} elements from #{@@layout_start_direction} for RANDOMIZED LAYOUT"
      puts "[V002] Coverage area: #{(layout_width/unit_conversion).round(2)}×#{(layout_height/unit_conversion).round(2)} #{unit_name}"
      
      # Create materials
      materials = create_materials(@@color_name)
      base_material = materials.first
      
      # Create main group
      if is_preview
        main_group = active_entities.add_group
        main_group.name = "CladzFinal V002 RANDOMIZED Preview"
        @@preview_group = main_group
      else
        main_group = active_entities.add_group
        main_group.name = "CladzFinal V002 RANDOMIZED Layout"
      end
      
      # FIXED: Generate layout with PROPER RANDOMIZATION like .rb
      element_count = 0
      trimmed_count = 0
      
      # Initialize position variables like in .rb
      pos_y = start_y
      row_offset = 0.0  # Offset for running bond pattern
      
      # Initialize randomization indices
      length_index = 0
      height_index = 0
      
      # FIXED: Loop through rows (Y direction) like in .rb
      for row in 0...elements_y
        break if element_count >= 1000
        
        # FIXED: Get current height with proper randomization
        if height_values.length > 1
          result = get_next_value(height_values, height_index, @@randomize_heights ? 1.0 : 0.0)
          current_height = result[0]
          height_index = result[1]
        else
          current_height = height_values[0]
        end
        current_height_su = current_height * unit_conversion
        
        # FIXED: Calculate pattern offset for running bond with randomization
        case @@pattern_type
        when "running_bond"
          # Base offset for running bond
          base_offset = (row % 2) * (avg_length_su + joint_length_su) * 0.5
          
          # Add randomization to the offset if enabled
          if @@randomize_lengths
            random_factor = ((2.0 * rand()) - 1.0) * 0.3  # ±30% randomization
            row_offset = base_offset + (avg_length_su * random_factor)
          else
            row_offset = base_offset
          end
        when "stack_bond"
          # Stack bond with optional randomization
          if @@randomize_lengths
            random_factor = ((2.0 * rand()) - 1.0) * 0.1  # ±10% randomization for stack bond
            row_offset = avg_length_su * random_factor
          else
            row_offset = 0.0
          end
        else
          row_offset = (row % 2) * (avg_length_su + joint_length_su) * 0.5
        end
        
        # Reset position X for each row with offset
        pos_x = start_x + row_offset
        
        # Reset length index for each row if not randomizing
        length_index = 0 unless @@randomize_lengths
        
        # FIXED: Loop through columns (X direction) like in .rb
        for col in 0...elements_x
          break if element_count >= 1000
          
          # FIXED: Get current length with proper randomization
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
            length_variation = ((2.0 * rand()) - 1.0) * 0.05  # ±5% variation
            current_length_su *= (1.0 + length_variation)
          end
          
          if @@randomize_heights
            height_variation = ((2.0 * rand()) - 1.0) * 0.05  # ±5% variation
            current_height_su *= (1.0 + height_variation)
          end
          
          element_right = pos_x + current_length_su
          element_top = pos_y + current_height_su
          
          # FIXED: TRUE PRECISE CUTTING - Check overlap with cutting bounds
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
          
          # FIXED: Add random spacing variation to joints if randomization is enabled
          joint_length_variation = joint_length_su
          if @@randomize_lengths
            joint_variation = ((2.0 * rand()) - 1.0) * 0.2  # ±20% joint variation
            joint_length_variation *= (1.0 + joint_variation)
          end
          
          pos_x += current_length_su + joint_length_variation
        end
        
        # FIXED: Add random spacing variation to row joints if randomization is enabled
        joint_width_variation = joint_width_su
        if @@randomize_heights
          joint_variation = ((2.0 * rand()) - 1.0) * 0.2  # ±20% joint variation
          joint_width_variation *= (1.0 + joint_variation)
        end
        
        pos_y += current_height_su + joint_width_variation
      end
      
      if !is_preview
        model.commit_operation
        puts "[V002] RANDOMIZED layout completed: #{element_count} elements (#{trimmed_count} trimmed)"
        randomization_info = ""
        randomization_info += "\nLength randomization: #{@@randomize_lengths ? 'ON' : 'OFF'}"
        randomization_info += "\nHeight randomization: #{@@randomize_heights ? 'ON' : 'OFF'}"
        UI.messagebox("✅ RANDOMIZED Layout completed!\n\n#{element_count} elements created\n#{trimmed_count} elements precisely trimmed\nPattern: #{@@pattern_type.gsub('_', ' ').capitalize}\nStart: #{@@layout_start_direction}#{randomization_info}")
      else
        puts "[V002] RANDOMIZED preview completed: #{element_count} elements (#{trimmed_count} trimmed)"
      end
      
      puts "[V002] ✅ SUCCESS: #{element_count} elements with PROPER RANDOMIZATION from #{@@layout_start_direction}!"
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
  rescue
    # Ignore if doesn't exist
  end
  
  # Add new menu item
  UI.menu("Extensions").add_item("CladzFinal V002 RANDOMIZATION FIXED (2024-12-13 16:35)") {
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
  
  puts "[V002] Menu updated: CladzFinal V002 RANDOMIZATION FIXED (2024-12-13 16:35)"
end

puts "✅ CladzFinal V002 RANDOMIZATION FIXED loaded! (2024-12-13 16:35)"
puts "   → RANDOMIZATION: FIXED - Now properly randomizes row shifting and offsetting"
puts "   → LENGTH RANDOMIZATION: Varies element lengths and positions"
puts "   → HEIGHT RANDOMIZATION: Varies element heights and row spacing"
puts "   → JOINT RANDOMIZATION: Varies joint spacing when randomization is enabled"
puts "   → PATTERN OFFSET: Running bond with randomized offsets"
puts "   → BASED ON OOB.RB: Uses same logic as the reference extension"
puts "   → Menu: 'CladzFinal V002 RANDOMIZATION FIXED (2024-12-13 16:35)'"
puts ""
puts "🔧 LOADING COMMAND:"
puts "load File.join(Sketchup.find_support_file('Plugins'), 'cladz', 'V002_20241213_1635', 'V002_RANDOMIZATION_FIXED.rb')"