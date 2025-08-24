# EMERGENCY FIX for CladzFinal V8 ULTIMATE
# Fixes: Multi-value input, Unit sync, Performance, Preset conversion

puts "Applying EMERGENCY FIXES..."

# Load the existing core
load File.join(File.dirname(__FILE__), '..', 'cladzfinal', 'cladzfinal_core_v8_ultimate.rb')

# Emergency fixes
module BR_CLADZFINAL
  
  # EMERGENCY FIX 1: Multi-value parsing with better validation
  def self.parse_multi_values(value_string)
    return [] if value_string.nil? || value_string.strip.empty?
    
    # Clean the string and handle semicolons properly
    cleaned = value_string.to_s.strip
    
    if cleaned.include?(';')
      # Multi-value: split by semicolon and clean each value
      values = cleaned.split(';').map { |v| v.strip.gsub(/[^\d\.]/, '').to_f }.select { |v| v > 0 }
      puts "[CladzFinal] EMERGENCY: Parsed multi-values: #{values.join(';')}"
      values
    else
      # Single value
      single_val = cleaned.gsub(/[^\d\.]/, '').to_f
      single_val > 0 ? [single_val] : []
    end
  end
  
  # EMERGENCY FIX 2: Better unit conversion for presets
  def self.load_preset(dialog, preset_name)
    puts "[CladzFinal] EMERGENCY: Loading preset: #{preset_name}"
    
    preset_file = File.join(get_preset_directory, "#{preset_name}.cladzfinal")
    
    unless File.exist?(preset_file)
      UI.messagebox("Preset file not found: #{preset_name}")
      return
    end
    
    begin
      values = {}
      unit_conversion = get_unit_conversion
      unit_name = get_unit_name
      precision = get_unit_precision
      
      puts "[CladzFinal] EMERGENCY: Current unit: #{unit_name}, conversion: #{unit_conversion}"
      
      # EMERGENCY FIX: Proper preset value conversion
      File.open(preset_file, 'r').each_line do |line|
        line = line.strip
        next if line.empty? || line.start_with?('CladzFinal preset parameters')
        
        parts = line.split(';')
        next if parts.size < 2
        
        key = parts[0]
        raw_value = parts[1].to_f
        
        case key
        when "@@length"
          # EMERGENCY: Convert from stored inches to current units with proper scaling
          if unit_name == "mm"
            current_value = raw_value * 25.4  # inches to mm
          elsif unit_name == "cm"
            current_value = raw_value * 2.54  # inches to cm
          elsif unit_name == "m"
            current_value = raw_value * 0.0254  # inches to m
          else
            current_value = raw_value  # keep as inches
          end
          values['length'] = current_value.round(precision)
        when "@@height"
          if unit_name == "mm"
            current_value = raw_value * 25.4
          elsif unit_name == "cm"
            current_value = raw_value * 2.54
          elsif unit_name == "m"
            current_value = raw_value * 0.0254
          else
            current_value = raw_value
          end
          values['height'] = current_value.round(precision)
        when "@@thickness"
          if unit_name == "mm"
            current_value = raw_value * 25.4
          elsif unit_name == "cm"
            current_value = raw_value * 2.54
          elsif unit_name == "m"
            current_value = raw_value * 0.0254
          else
            current_value = raw_value
          end
          values['thickness'] = current_value.round(precision)
        when "@@joint_length"
          if unit_name == "mm"
            current_value = raw_value * 25.4
          elsif unit_name == "cm"
            current_value = raw_value * 2.54
          elsif unit_name == "m"
            current_value = raw_value * 0.0254
          else
            current_value = raw_value
          end
          values['joint_length'] = current_value.round(precision)
        when "@@joint_width"
          if unit_name == "mm"
            current_value = raw_value * 25.4
          elsif unit_name == "cm"
            current_value = raw_value * 2.54
          elsif unit_name == "m"
            current_value = raw_value * 0.0254
          else
            current_value = raw_value
          end
          values['joint_width'] = current_value.round(precision)
        when "@@row_offset"
          if unit_name == "mm"
            current_value = raw_value * 25.4
          elsif unit_name == "cm"
            current_value = raw_value * 2.54
          elsif unit_name == "m"
            current_value = raw_value * 0.0254
          else
            current_value = raw_value
          end
          values['row_offset'] = current_value.round(precision)
        when "@@color_name"
          values['color_name'] = parts[1]
        end
      end
      
      puts "[CladzFinal] EMERGENCY: Preset values converted to #{unit_name}: #{values}"
      
      # Send values to dialog
      dialog.execute_script("setPresetValues(#{values.to_json});")
      
    rescue => e
      puts "[CladzFinal] EMERGENCY: Error loading preset: #{e.message}"
      UI.messagebox("Error loading preset: #{e.message}")
    end
  end
  
  # EMERGENCY FIX 3: Performance protection and better layout creation
  def self.create_layout(face_position, redo_mode = 0, options = {})
    return 0 unless face_position && face_position.face
    
    is_preview = options[:preview] || false
    
    begin
      model = Sketchup.active_model
      
      # Get active context
      active_entities, context_name = get_active_context
      
      if is_preview
        puts "[CladzFinal] EMERGENCY: Creating preview in #{context_name}..."
        remove_preview
      else
        model.start_operation("CladzFinal EMERGENCY Layout in #{context_name}", true)
        puts "[CladzFinal] EMERGENCY: Creating layout in #{context_name}..."
        remove_preview
      end
      
      # Get unit conversion
      unit_conversion = get_unit_conversion
      unit_name = get_unit_name
      
      # EMERGENCY FIX: Parse multi-values properly
      length_values = parse_multi_values(@@length.to_s)
      height_values = parse_multi_values(@@height.to_s)
      
      # If no valid values, use safe defaults
      if length_values.empty?
        case unit_name
        when "mm"
          length_values = [600.0]  # 600mm
        when "cm"
          length_values = [60.0]   # 60cm
        when "m"
          length_values = [0.6]    # 0.6m
        else
          length_values = [24.0]   # 24 inches
        end
      end
      
      if height_values.empty?
        case unit_name
        when "mm"
          height_values = [300.0]  # 300mm
        when "cm"
          height_values = [30.0]   # 30cm
        when "m"
          height_values = [0.3]    # 0.3m
        else
          height_values = [12.0]   # 12 inches
        end
      end
      
      puts "[CladzFinal] EMERGENCY: Using lengths: #{length_values.map{|v| v.round(1)}.join(';')} #{unit_name}"
      puts "[CladzFinal] EMERGENCY: Using heights: #{height_values.map{|v| v.round(1)}.join(';')} #{unit_name}"
      
      # Convert to SketchUp units
      thickness_su = @@thickness * unit_conversion
      joint_length_su = @@joint_length * unit_conversion
      joint_width_su = @@joint_width * unit_conversion
      
      # EMERGENCY VALIDATION: Check for tiny values that cause crashes
      min_size_su = case unit_name
      when "mm"
        50.0 * unit_conversion  # 50mm minimum
      when "cm"
        5.0 * unit_conversion   # 5cm minimum
      when "m"
        0.05 * unit_conversion  # 5cm minimum
      else
        2.0 * unit_conversion   # 2 inches minimum
      end
      
      avg_length_su = (length_values.sum / length_values.length) * unit_conversion
      avg_height_su = (height_values.sum / height_values.length) * unit_conversion
      
      if avg_length_su < min_size_su || avg_height_su < min_size_su
        error_msg = "EMERGENCY STOP: Elements too small!\n\n" +
                   "Average size: #{(avg_length_su/unit_conversion).round(1)} × #{(avg_height_su/unit_conversion).round(1)} #{unit_name}\n" +
                   "Minimum safe size: #{(min_size_su/unit_conversion).round(1)} #{unit_name}\n\n" +
                   "This would create too many elements and crash SketchUp."
        
        if !is_preview
          UI.messagebox(error_msg)
          model.abort_operation
        end
        puts "[CladzFinal] EMERGENCY: #{error_msg}"
        return 0
      end
      
      face = face_position.face
      original_bounds = face.bounds
      extended_bounds = calculate_extended_bounds(original_bounds, unit_conversion)
      
      # Determine cutting bounds
      cutting_bounds = if @@extension_uniform == 0.0 && @@extension_top == 0.0 && 
                          @@extension_right == 0.0 && @@extension_bottom == 0.0 && @@extension_left == 0.0
                         original_bounds
                       else
                         extended_bounds
                       end
      
      # Calculate layout area
      layout_width = cutting_bounds.max.x - cutting_bounds.min.x
      layout_height = cutting_bounds.max.y - cutting_bounds.min.y
      
      # Calculate number of elements with EMERGENCY LIMITS
      elements_x = ((layout_width + joint_length_su) / (avg_length_su + joint_length_su)).ceil + 1
      elements_y = ((layout_height + joint_width_su) / (avg_height_su + joint_width_su)).ceil + 1
      
      # EMERGENCY: Hard limits to prevent crashes
      elements_x = [elements_x, 100].min  # Max 100 columns
      elements_y = [elements_y, 100].min  # Max 100 rows
      
      estimated_elements = elements_x * elements_y
      
      # EMERGENCY PERFORMANCE CHECK
      if estimated_elements > 1000
        warning_msg = "⚠️ EMERGENCY PERFORMANCE WARNING ⚠️\n\n" +
                     "This will create #{estimated_elements} elements!\n\n" +
                     "Surface: #{(layout_width/unit_conversion).round(1)} × #{(layout_height/unit_conversion).round(1)} #{unit_name}\n" +
                     "Element: #{(avg_length_su/unit_conversion).round(1)} × #{(avg_height_su/unit_conversion).round(1)} #{unit_name}\n\n" +
                     "This may freeze SketchUp. Continue?"
        
        if !is_preview
          result = UI.messagebox(warning_msg, MB_YESNO)
          if result != 6 # Not Yes
            model.abort_operation
            return 0
          end
        end
      end
      
      # Calculate starting position (center for emergency)
      total_layout_width = elements_x * avg_length_su + (elements_x - 1) * joint_length_su
      total_layout_height = elements_y * avg_height_su + (elements_y - 1) * joint_width_su
      
      start_x = cutting_bounds.min.x + (layout_width - total_layout_width) / 2.0
      start_y = cutting_bounds.min.y + (layout_height - total_layout_height) / 2.0
      
      puts "[CladzFinal] EMERGENCY: Setup #{elements_x}×#{elements_y} elements (#{estimated_elements} total)"
      
      # Create materials
      materials = create_materials(@@color_name)
      base_material = materials.first
      
      # Create main group in active context
      if is_preview
        main_group = active_entities.add_group
        main_group.name = "CladzFinal EMERGENCY Preview"
        @@preview_group = main_group
      else
        main_group = active_entities.add_group
        main_group.name = "CladzFinal EMERGENCY Layout"
      end
      
      # Generate layout with EMERGENCY LIMITS
      element_count = 0
      trimmed_count = 0
      
      pos_y = start_y
      
      for row in 0...elements_y
        break if element_count >= 1000  # EMERGENCY LIMIT
        
        # Select height for this row
        current_height = height_values[row % height_values.length]
        current_height_su = current_height * unit_conversion
        
        # Calculate pattern offset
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
          break if element_count >= 1000  # EMERGENCY LIMIT
          
          # Select length for this column
          current_length = length_values[col % length_values.length]
          current_length_su = current_length * unit_conversion
          
          element_right = pos_x + current_length_su
          element_top = pos_y + current_height_su
          
          # Calculate intersection with cutting bounds
          intersect_left = [pos_x, cutting_bounds.min.x].max
          intersect_right = [element_right, cutting_bounds.max.x].min
          intersect_bottom = [pos_y, cutting_bounds.min.y].max
          intersect_top = [element_top, cutting_bounds.max.y].min
          
          # Create trimmed element if there's overlap
          if intersect_left < intersect_right && intersect_bottom < intersect_top
            trimmed_width = intersect_right - intersect_left
            trimmed_height = intersect_top - intersect_bottom
            
            # Only create if meaningful size
            if trimmed_width > 0.001 && trimmed_height > 0.001
              # Create trimmed face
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
                  
                  # Add thickness
                  if thickness_su > 0.001
                    begin
                      face_element.pushpull(-thickness_su.abs)
                    rescue => e
                      puts "[CladzFinal] EMERGENCY: Could not add thickness: #{e.message}"
                    end
                  end
                  
                  element_count += 1
                  
                  # Check if element was trimmed
                  if trimmed_width < current_length_su - 0.001 || trimmed_height < current_height_su - 0.001
                    trimmed_count += 1
                  end
                end
              rescue => e
                puts "[CladzFinal] EMERGENCY: Could not create element: #{e.message}"
              end
            end
          end
          
          pos_x += current_length_su + joint_length_su
        end
        
        pos_y += current_height_su + joint_width_su
      end
      
      if !is_preview
        model.commit_operation
        puts "[CladzFinal] EMERGENCY: Layout completed: #{element_count} elements (#{trimmed_count} trimmed)"
      else
        puts "[CladzFinal] EMERGENCY: Preview completed: #{element_count} elements (#{trimmed_count} trimmed)"
      end
      
      puts "[CladzFinal] ✅ EMERGENCY SUCCESS: #{element_count} elements in #{context_name}"
      return 1
      
    rescue => e
      puts "[CladzFinal] EMERGENCY ERROR: #{e.message}"
      puts e.backtrace
      if !is_preview
        model.abort_operation if model
      end
      return 0
    end
  end
  
  # EMERGENCY: Process layout with better validation
  def self.process_layout_with_values(values_json, face_position, redo_mode, is_preview = false)
    begin
      values = JSON.parse(values_json)
      puts "[CladzFinal] EMERGENCY: Processing values (preview=#{is_preview}): #{values}"
      
      # Store values as strings for multi-value parsing
      @@length = values['length'].to_s
      @@height = values['height'].to_s
      @@thickness = values['thickness'].to_f
      @@joint_length = values['joint_length'].to_f
      @@joint_width = values['joint_width'].to_f
      @@row_offset = values['row_offset'].to_f
      @@color_name = values['color_name'].to_s
      
      # Process advanced parameters
      @@edge_handling = values['edge_handling'] || "precise_cut"
      @@extension_uniform = (values['extension_uniform'] || 0.0).to_f
      @@extension_top = (values['extension_top'] || 0.0).to_f
      @@extension_right = (values['extension_right'] || 0.0).to_f
      @@extension_bottom = (values['extension_bottom'] || 0.0).to_f
      @@extension_left = (values['extension_left'] || 0.0).to_f
      @@pattern_type = values['pattern_type'] || "running_bond"
      
      puts "[CladzFinal] EMERGENCY: Parameters set: L=#{@@length}, H=#{@@height}, T=#{@@thickness} #{get_unit_name}"
      
      result = create_layout(face_position, redo_mode, { preview: is_preview })
      
      if result == 0
        if !is_preview
          UI.messagebox("CladzFinal EMERGENCY layout creation failed. Check your parameters.")
        end
      else
        puts "[CladzFinal] EMERGENCY: Layout #{is_preview ? 'preview' : 'permanent'} created successfully!"
      end
      
      return result
      
    rescue => e
      puts "[CladzFinal] EMERGENCY: Error processing values: #{e.message}"
      if !is_preview
        UI.messagebox("Error processing layout parameters: #{e.message}")
      end
      return 0
    end
  end
  
end

# Load the loader
load File.join(File.dirname(__FILE__), '..', 'cladzfinal', 'cladzfinal_loader_v8_ultimate.rb')

puts "✅ EMERGENCY FIXES applied!"
puts "   → Multi-value parsing improved"
puts "   → Unit conversion fixed for presets"
puts "   → Performance limits added (max 1000 elements)"
puts "   → Size validation to prevent crashes"