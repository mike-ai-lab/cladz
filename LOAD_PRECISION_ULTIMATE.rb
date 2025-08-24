# LOAD CladzFinal V8 ULTIMATE with ALL FIXES
# Fixes: 1) Active group context, 2) Preset loading, 3) Multi-value support

puts "Applying ULTIMATE PRECISION CUTTING with ALL FIXES..."

# Load the existing core
load File.join(File.dirname(__FILE__), '..', 'cladzfinal', 'cladzfinal_core_v8_ultimate_precision.rb')

# Override with all fixes
module BR_CLADZFINAL
  
  # NEW: Multi-value support for height and length
  @@multi_heights = []
  @@multi_lengths = []
  @@use_multi_values = false
  
  # NEW: Parse multi-values (semicolon separated)
  def self.parse_multi_values(value_string)
    return [] if value_string.nil? || value_string.strip.empty?
    
    values = value_string.split(';').map(&:strip).reject(&:empty?).map(&:to_f)
    values.select { |v| v > 0 }  # Only positive values
  end
  
  # NEW: Get active group context for layout creation
  def self.get_active_context
    model = Sketchup.active_model
    
    # Check if we're in group/component edit mode
    if model.active_path && model.active_path.length > 0
      # We're inside a group/component - use the active entities
      active_entities = model.active_entities
      context_name = "Active Group/Component"
      puts "[CladzFinal] Using active group/component context"
      return [active_entities, context_name]
    else
      # We're at model level
      return [model.entities, "Model"]
    end
  end
  
  # FIXED: Preset loading with proper value conversion
  def self.load_preset(dialog, preset_name)
    puts "[CladzFinal] Loading preset: #{preset_name}"
    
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
      
      # Read preset file and convert values to current units
      File.open(preset_file, 'r').each_line do |line|
        line = line.strip
        next if line.empty? || line.start_with?('CladzFinal preset parameters')
        
        parts = line.split(';')
        next if parts.size < 2
        
        key = parts[0]
        raw_value = parts[1]
        
        case key
        when "@@length"
          # Convert from stored units (assume meters) to current units
          stored_value = raw_value.to_f
          current_value = stored_value / unit_conversion  # Convert to model units
          values['length'] = current_value.round(precision)
        when "@@height"
          stored_value = raw_value.to_f
          current_value = stored_value / unit_conversion
          values['height'] = current_value.round(precision)
        when "@@thickness"
          stored_value = raw_value.to_f
          current_value = stored_value / unit_conversion
          values['thickness'] = current_value.round(precision)
        when "@@joint_length"
          stored_value = raw_value.to_f
          current_value = stored_value / unit_conversion
          values['joint_length'] = current_value.round(precision)
        when "@@joint_width"
          stored_value = raw_value.to_f
          current_value = stored_value / unit_conversion
          values['joint_width'] = current_value.round(precision)
        when "@@row_offset"
          stored_value = raw_value.to_f
          current_value = stored_value / unit_conversion
          values['row_offset'] = current_value.round(precision)
        when "@@color_name"
          values['color_name'] = raw_value
        end
      end
      
      puts "[CladzFinal] Preset values loaded and converted to #{unit_name}: #{values}"
      
      # Send values to dialog
      dialog.execute_script("setPresetValues(#{values.to_json});")
      
    rescue => e
      puts "[CladzFinal] Error loading preset: #{e.message}"
      UI.messagebox("Error loading preset: #{e.message}")
    end
  end
  
  # ULTIMATE: Create layout with all fixes
  def self.create_layout(face_position, redo_mode = 0, options = {})
    return 0 unless face_position && face_position.face
    
    is_preview = options[:preview] || false
    
    begin
      model = Sketchup.active_model
      
      # FIX 1: Get active context (group or model)
      active_entities, context_name = get_active_context
      
      if is_preview
        puts "[CladzFinal] Creating ULTIMATE PRECISION preview in #{context_name}..."
        remove_preview
      else
        model.start_operation("CladzFinal ULTIMATE Layout in #{context_name}", true)
        puts "[CladzFinal] Creating ULTIMATE PRECISION layout in #{context_name}..."
        remove_preview
      end
      
      # Get unit conversion
      unit_conversion = get_unit_conversion
      unit_name = get_unit_name
      
      # FIX 3: Check for multi-values
      length_values = parse_multi_values(@@length.to_s)
      height_values = parse_multi_values(@@height.to_s)
      
      # If no multi-values, use single values
      if length_values.empty?
        length_values = [@@length.to_f]
      end
      if height_values.empty?
        height_values = [@@height.to_f]
      end
      
      puts "[CladzFinal] Using lengths: #{length_values.map{|v| v.round(3)}.join(';')} #{unit_name}"
      puts "[CladzFinal] Using heights: #{height_values.map{|v| v.round(3)}.join(';')} #{unit_name}"
      
      # Convert to SketchUp units
      thickness_su = @@thickness * unit_conversion
      joint_length_su = @@joint_length * unit_conversion
      joint_width_su = @@joint_width * unit_conversion
      
      # Validation
      if length_values.any? { |v| v <= 0 } || height_values.any? { |v| v <= 0 }
        if !is_preview
          UI.messagebox("Invalid dimensions: all length and height values must be positive")
          model.abort_operation
        end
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
      
      # Use average element size for layout calculation
      avg_length = length_values.sum / length_values.length
      avg_height = height_values.sum / height_values.length
      avg_length_su = avg_length * unit_conversion
      avg_height_su = avg_height * unit_conversion
      
      # Calculate number of elements
      elements_x = ((layout_width + joint_length_su) / (avg_length_su + joint_length_su)).ceil + 2
      elements_y = ((layout_height + joint_width_su) / (avg_height_su + joint_width_su)).ceil + 2
      
      # Calculate centered start position
      total_layout_width = elements_x * avg_length_su + (elements_x - 1) * joint_length_su
      total_layout_height = elements_y * avg_height_su + (elements_y - 1) * joint_width_su
      
      start_x = cutting_bounds.min.x - (total_layout_width - layout_width) / 2.0
      start_y = cutting_bounds.min.y - (total_layout_height - layout_height) / 2.0
      
      puts "[CladzFinal] ULTIMATE setup: #{elements_x}×#{elements_y} elements, cutting bounds: #{(layout_width/unit_conversion).round(2)}×#{(layout_height/unit_conversion).round(2)} #{unit_name}"
      
      # Create materials
      materials = create_materials(@@color_name)
      base_material = materials.first
      
      # FIX 1: Create main group in active context
      if is_preview
        main_group = active_entities.add_group
        main_group.name = "CladzFinal ULTIMATE Preview (#{context_name})"
        @@preview_group = main_group
      else
        main_group = active_entities.add_group
        main_group.name = "CladzFinal ULTIMATE Layout (#{context_name})"
      end
      
      # Generate layout with ULTIMATE PRECISION CUTTING + MULTI-VALUES
      element_count = 0
      trimmed_count = 0
      
      pos_y = start_y
      
      for row in 0...elements_y
        break if element_count >= 1000  # Performance limit
        
        # FIX 3: Select height for this row (cycle through heights)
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
          break if element_count >= 1000  # Performance limit
          
          # FIX 3: Select length for this column (cycle through lengths)
          current_length = length_values[col % length_values.length]
          current_length_su = current_length * unit_conversion
          
          element_right = pos_x + current_length_su
          element_top = pos_y + current_height_su
          
          # Calculate intersection with cutting bounds - ULTIMATE PRECISION CUTTING
          intersect_left = [pos_x, cutting_bounds.min.x].max
          intersect_right = [element_right, cutting_bounds.max.x].min
          intersect_bottom = [pos_y, cutting_bounds.min.y].max
          intersect_top = [element_top, cutting_bounds.max.y].min
          
          # Create trimmed element if there's overlap
          if intersect_left < intersect_right && intersect_bottom < intersect_top
            trimmed_width = intersect_right - intersect_left
            trimmed_height = intersect_top - intersect_bottom
            
            # Only create if meaningful size (1mm minimum)
            if trimmed_width > 0.001 && trimmed_height > 0.001
              # Create trimmed face - ULTIMATE PRECISION CUTTING!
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
                  if thickness_su != 0
                    begin
                      face_element.pushpull(-thickness_su.abs)
                    rescue => e
                      puts "[CladzFinal] Warning: Could not add thickness: #{e.message}"
                    end
                  end
                  
                  element_count += 1
                  
                  # Check if element was trimmed
                  if trimmed_width < current_length_su - 0.001 || trimmed_height < current_height_su - 0.001
                    trimmed_count += 1
                  end
                end
              rescue => e
                puts "[CladzFinal] Warning: Could not create element: #{e.message}"
              end
            end
          end
          
          pos_x += current_length_su + joint_length_su
        end
        
        pos_y += current_height_su + joint_width_su
      end
      
      if !is_preview
        model.commit_operation
        multi_info = length_values.length > 1 || height_values.length > 1 ? "\nMulti-value pattern used!" : ""
        UI.messagebox("✅ ULTIMATE PRECISION Layout completed!\n\n#{element_count} elements created\n#{trimmed_count} elements precisely trimmed\nContext: #{context_name}\nPattern: #{@@pattern_type.gsub('_', ' ').capitalize}#{multi_info}")
      end
      
      puts "[CladzFinal] ✅ ULTIMATE SUCCESS: #{element_count} elements (#{trimmed_count} trimmed) in #{context_name}"
      return 1
      
    rescue => e
      puts "[CladzFinal] Error in ULTIMATE layout: #{e.message}"
      puts e.backtrace
      if !is_preview
        model.abort_operation if model
      end
      return 0
    end
  end
  
end

# Load the loader
load File.join(File.dirname(__FILE__), '..', 'cladzfinal', 'cladzfinal_loader_v8_ultimate.rb')

puts "✅ ULTIMATE PRECISION CUTTING with ALL FIXES applied!"
puts "   → FIX 1: Layout created in active group context"
puts "   → FIX 2: Preset loading fixed with unit conversion"
puts "   → FIX 3: Multi-value support (semicolon separated)"
puts "   → Check Extensions menu for 'CladzFinal V8 ULTIMATE'"