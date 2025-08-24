# DIRECT FIX - Replaces the broken methods immediately
# This directly patches the existing loaded module

puts "APPLYING DIRECT FIX to existing module..."

# DIRECT PATCH: Fix the multi-value parsing
module BR_CLADZFINAL
  
  # OVERRIDE: Multi-value parsing that actually works
  def self.parse_multi_values(value_string)
    return [] if value_string.nil? || value_string.strip.empty?
    
    cleaned = value_string.to_s.strip
    puts "[DIRECT FIX] Parsing: '#{cleaned}'"
    
    if cleaned.include?(';')
      values = cleaned.split(';').map { |v| v.strip.to_f }.select { |v| v > 0 }
      puts "[DIRECT FIX] Multi-values: #{values.join(';')}"
      values
    else
      single_val = cleaned.to_f
      result = single_val > 0 ? [single_val] : []
      puts "[DIRECT FIX] Single value: #{result.first}"
      result
    end
  end
  
  # OVERRIDE: Fix preset loading with correct conversion
  def self.load_preset(dialog, preset_name)
    puts "[DIRECT FIX] Loading preset: #{preset_name}"
    
    preset_file = File.join(get_preset_directory, "#{preset_name}.cladzfinal")
    
    unless File.exist?(preset_file)
      UI.messagebox("Preset file not found: #{preset_name}")
      return
    end
    
    begin
      values = {}
      unit_name = get_unit_name
      precision = get_unit_precision
      
      puts "[DIRECT FIX] Current unit: #{unit_name}, precision: #{precision}"
      
      File.open(preset_file, 'r').each_line do |line|
        line = line.strip
        next if line.empty? || line.start_with?('CladzFinal preset parameters')
        
        parts = line.split(';')
        next if parts.size < 2
        
        key = parts[0]
        raw_value = parts[1].to_f
        
        # DIRECT FIX: Correct conversion from inches to current units
        case key
        when "@@length"
          case unit_name
          when "mm"
            current_value = raw_value * 25.4  # inches to mm
          when "cm"
            current_value = raw_value * 2.54  # inches to cm
          when "m"
            current_value = raw_value * 0.0254  # inches to m
          when "feet"
            current_value = raw_value / 12.0  # inches to feet
          else
            current_value = raw_value  # inches
          end
          values['length'] = current_value.round(precision)
          puts "[DIRECT FIX] Length: #{raw_value}\" → #{current_value} #{unit_name}"
          
        when "@@height"
          case unit_name
          when "mm"
            current_value = raw_value * 25.4
          when "cm"
            current_value = raw_value * 2.54
          when "m"
            current_value = raw_value * 0.0254
          when "feet"
            current_value = raw_value / 12.0
          else
            current_value = raw_value
          end
          values['height'] = current_value.round(precision)
          puts "[DIRECT FIX] Height: #{raw_value}\" → #{current_value} #{unit_name}"
          
        when "@@thickness"
          case unit_name
          when "mm"
            current_value = raw_value * 25.4
          when "cm"
            current_value = raw_value * 2.54
          when "m"
            current_value = raw_value * 0.0254
          when "feet"
            current_value = raw_value / 12.0
          else
            current_value = raw_value
          end
          values['thickness'] = current_value.round(precision)
          
        when "@@joint_length"
          case unit_name
          when "mm"
            current_value = raw_value * 25.4
          when "cm"
            current_value = raw_value * 2.54
          when "m"
            current_value = raw_value * 0.0254
          when "feet"
            current_value = raw_value / 12.0
          else
            current_value = raw_value
          end
          values['joint_length'] = current_value.round(precision)
          
        when "@@joint_width"
          case unit_name
          when "mm"
            current_value = raw_value * 25.4
          when "cm"
            current_value = raw_value * 2.54
          when "m"
            current_value = raw_value * 0.0254
          when "feet"
            current_value = raw_value / 12.0
          else
            current_value = raw_value
          end
          values['joint_width'] = current_value.round(precision)
          
        when "@@row_offset"
          case unit_name
          when "mm"
            current_value = raw_value * 25.4
          when "cm"
            current_value = raw_value * 2.54
          when "m"
            current_value = raw_value * 0.0254
          when "feet"
            current_value = raw_value / 12.0
          else
            current_value = raw_value
          end
          values['row_offset'] = current_value.round(precision)
          
        when "@@color_name"
          values['color_name'] = parts[1]
        end
      end
      
      puts "[DIRECT FIX] Converted values: #{values}"
      
      # Send to dialog
      dialog.execute_script("setPresetValues(#{values.to_json});")
      
    rescue => e
      puts "[DIRECT FIX] Error: #{e.message}"
      UI.messagebox("Error loading preset: #{e.message}")
    end
  end
  
  # OVERRIDE: Process layout with multi-value support
  def self.process_layout_with_values(values_json, face_position, redo_mode, is_preview = false)
    begin
      values = JSON.parse(values_json)
      puts "[DIRECT FIX] Processing values (preview=#{is_preview}): #{values}"
      
      # Store as strings for multi-value parsing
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
      
      puts "[DIRECT FIX] Stored L=#{@@length}, H=#{@@height} as strings"
      
      result = create_layout(face_position, redo_mode, { preview: is_preview })
      
      if result == 0
        if !is_preview
          UI.messagebox("Layout creation failed.")
        end
      else
        puts "[DIRECT FIX] Layout #{is_preview ? 'preview' : 'permanent'} created!"
      end
      
      return result
      
    rescue => e
      puts "[DIRECT FIX] Error: #{e.message}"
      if !is_preview
        UI.messagebox("Error: #{e.message}")
      end
      return 0
    end
  end
  
  # OVERRIDE: Create layout with multi-value support
  def self.create_layout(face_position, redo_mode = 0, options = {})
    return 0 unless face_position && face_position.face
    
    is_preview = options[:preview] || false
    
    begin
      model = Sketchup.active_model
      
      # Get active context
      active_entities, context_name = get_active_context
      
      if is_preview
        puts "[DIRECT FIX] Creating preview in #{context_name}..."
        remove_preview
      else
        model.start_operation("CladzFinal DIRECT FIX Layout", true)
        puts "[DIRECT FIX] Creating layout in #{context_name}..."
        remove_preview
      end
      
      # Get unit conversion
      unit_conversion = get_unit_conversion
      unit_name = get_unit_name
      
      # DIRECT FIX: Parse multi-values
      length_values = parse_multi_values(@@length.to_s)
      height_values = parse_multi_values(@@height.to_s)
      
      # Safe defaults
      if length_values.empty?
        case unit_name
        when "mm"
          length_values = [600.0]
        when "cm"
          length_values = [60.0]
        when "m"
          length_values = [0.6]
        else
          length_values = [24.0]
        end
      end
      
      if height_values.empty?
        case unit_name
        when "mm"
          height_values = [300.0]
        when "cm"
          height_values = [30.0]
        when "m"
          height_values = [0.3]
        else
          height_values = [12.0]
        end
      end
      
      puts "[DIRECT FIX] Using lengths: #{length_values.map{|v| v.round(1)}.join(';')} #{unit_name}"
      puts "[DIRECT FIX] Using heights: #{height_values.map{|v| v.round(1)}.join(';')} #{unit_name}"
      
      # Convert to SketchUp units
      thickness_su = @@thickness * unit_conversion
      joint_length_su = @@joint_length * unit_conversion
      joint_width_su = @@joint_width * unit_conversion
      
      # Size validation
      avg_length_su = (length_values.sum / length_values.length) * unit_conversion
      avg_height_su = (height_values.sum / height_values.length) * unit_conversion
      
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
        error_msg = "DIRECT FIX: Elements too small!\n\n" +
                   "Size: #{(avg_length_su/unit_conversion).round(1)} × #{(avg_height_su/unit_conversion).round(1)} #{unit_name}\n" +
                   "Minimum: #{(min_size_su/unit_conversion).round(1)} #{unit_name}"
        
        if !is_preview
          UI.messagebox(error_msg)
          model.abort_operation
        end
        puts "[DIRECT FIX] #{error_msg}"
        return 0
      end
      
      face = face_position.face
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
      
      elements_x = ((layout_width + joint_length_su) / (avg_length_su + joint_length_su)).ceil + 1
      elements_y = ((layout_height + joint_width_su) / (avg_height_su + joint_width_su)).ceil + 1
      
      # Performance limits
      elements_x = [elements_x, 50].min
      elements_y = [elements_y, 50].min
      
      estimated_elements = elements_x * elements_y
      
      if estimated_elements > 500
        warning_msg = "DIRECT FIX: Will create #{estimated_elements} elements. Continue?"
        if !is_preview
          result = UI.messagebox(warning_msg, MB_YESNO)
          if result != 6
            model.abort_operation
            return 0
          end
        end
      end
      
      # Calculate starting position
      total_layout_width = elements_x * avg_length_su + (elements_x - 1) * joint_length_su
      total_layout_height = elements_y * avg_height_su + (elements_y - 1) * joint_width_su
      
      start_x = cutting_bounds.min.x + (layout_width - total_layout_width) / 2.0
      start_y = cutting_bounds.min.y + (layout_height - total_layout_height) / 2.0
      
      puts "[DIRECT FIX] Setup: #{elements_x}×#{elements_y} elements (#{estimated_elements} total)"
      
      # Create materials
      materials = create_materials(@@color_name)
      base_material = materials.first
      
      # Create main group
      if is_preview
        main_group = active_entities.add_group
        main_group.name = "CladzFinal DIRECT FIX Preview"
        @@preview_group = main_group
      else
        main_group = active_entities.add_group
        main_group.name = "CladzFinal DIRECT FIX Layout"
      end
      
      # Generate layout with multi-values
      element_count = 0
      trimmed_count = 0
      
      pos_y = start_y
      
      for row in 0...elements_y
        break if element_count >= 500
        
        current_height = height_values[row % height_values.length]
        current_height_su = current_height * unit_conversion
        
        pattern_offset = case @@pattern_type
        when "running_bond"
          (row % 2) * (avg_length_su + joint_length_su) * 0.5
        when "stack_bond"
          0.0
        else
          (row % 2) * (avg_length_su + joint_length_su) * 0.5
        end
        
        pos_x = start_x + pattern_offset
        
        for col in 0...elements_x
          break if element_count >= 500
          
          current_length = length_values[col % length_values.length]
          current_length_su = current_length * unit_conversion
          
          element_right = pos_x + current_length_su
          element_top = pos_y + current_height_su
          
          # Calculate intersection
          intersect_left = [pos_x, cutting_bounds.min.x].max
          intersect_right = [element_right, cutting_bounds.max.x].min
          intersect_bottom = [pos_y, cutting_bounds.min.y].max
          intersect_top = [element_top, cutting_bounds.max.y].min
          
          if intersect_left < intersect_right && intersect_bottom < intersect_top
            trimmed_width = intersect_right - intersect_left
            trimmed_height = intersect_top - intersect_bottom
            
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
                      puts "[DIRECT FIX] Could not add thickness: #{e.message}"
                    end
                  end
                  
                  element_count += 1
                  
                  if trimmed_width < current_length_su - 0.001 || trimmed_height < current_height_su - 0.001
                    trimmed_count += 1
                  end
                end
              rescue => e
                puts "[DIRECT FIX] Could not create element: #{e.message}"
              end
            end
          end
          
          pos_x += current_length_su + joint_length_su
        end
        
        pos_y += current_height_su + joint_width_su
      end
      
      if !is_preview
        model.commit_operation
        puts "[DIRECT FIX] Layout completed: #{element_count} elements (#{trimmed_count} trimmed)"
      else
        puts "[DIRECT FIX] Preview completed: #{element_count} elements (#{trimmed_count} trimmed)"
      end
      
      puts "[DIRECT FIX] ✅ SUCCESS: #{element_count} elements in #{context_name}"
      return 1
      
    rescue => e
      puts "[DIRECT FIX] ERROR: #{e.message}"
      puts e.backtrace
      if !is_preview
        model.abort_operation if model
      end
      return 0
    end
  end
  
end

puts "✅ DIRECT FIX applied to existing module!"
puts "   → Multi-value parsing PATCHED"
puts "   → Unit conversion PATCHED"
puts "   → Layout creation PATCHED"
puts "   → Now try: Length: 600;800;400"