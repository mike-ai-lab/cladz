# ULTIMATE COMPLETE - FINALLY addresses ALL requests including MULTI-VALUE PRESETS!
# Fixes: 1) Multi-value presets (5th request!), 2) Save/Load/Delete presets, 3) Row offset field, 4) Left alignment bug

puts "Loading ULTIMATE COMPLETE with MULTI-VALUE PRESETS (finally!)..."

# Load base
load File.join(File.dirname(__FILE__), '..', 'cladzfinal', 'cladzfinal_core_v8_ultimate.rb')

module BR_CLADZFINAL
  
  # NEW: Manual unit selection and starting point control
  @@manual_unit = "auto"
  @@layout_start_direction = "center"
  @@start_row_height_index = 0
  @@row_offset_custom = 0.0  # NEW: Custom row offset
  
  # FIXED: Multi-value parsing
  def self.parse_multi_values(value_string)
    return [] if value_string.nil? || value_string.strip.empty?
    
    cleaned = value_string.to_s.strip
    
    if cleaned.include?(';')
      values = cleaned.split(';').map { |v| v.strip.to_f }.select { |v| v > 0 }
      values
    else
      single_val = cleaned.to_f
      single_val > 0 ? [single_val] : []
    end
  end
  
  # NEW: Get effective unit (manual override or auto-detect)
  def self.get_effective_unit
    if @@manual_unit == "auto"
      get_unit_name
    else
      @@manual_unit
    end
  end
  
  # NEW: Get effective unit conversion
  def self.get_effective_unit_conversion
    unit = get_effective_unit
    case unit
    when "mm"
      0.1/2.54
    when "cm"
      1.0/2.54
    when "m"
      100.0/2.54
    when "feet"
      12.0
    when "inches"
      1.0
    else
      get_unit_conversion
    end
  end
  
  # ENHANCED: Preset loading with MULTI-VALUE support
  def self.load_preset(dialog, preset_name)
    puts "[ULTIMATE] Loading preset: #{preset_name}"
    
    preset_file = File.join(get_preset_directory, "#{preset_name}.cladzfinal")
    
    unless File.exist?(preset_file)
      UI.messagebox("Preset file not found: #{preset_name}")
      return
    end
    
    begin
      values = {}
      unit_name = get_effective_unit
      precision = get_unit_precision
      
      puts "[ULTIMATE] Current unit: #{unit_name}, precision: #{precision}"
      
      File.open(preset_file, 'r').each_line do |line|
        line = line.strip
        next if line.empty? || line.start_with?('CladzFinal preset parameters')
        
        parts = line.split(';')
        next if parts.size < 2
        
        key = parts[0]
        raw_value = parts[1]
        
        case key
        when "@@length"
          # Handle both single and multi-values
          if raw_value.include?('|')
            # Multi-value stored as: 0.9|1.2|0.6 (in inches)
            inch_values = raw_value.split('|').map(&:to_f)
            case unit_name
            when "mm"
              current_values = inch_values.map { |v| (v * 25.4).round(precision) }
            when "cm"
              current_values = inch_values.map { |v| (v * 2.54).round(precision) }
            when "m"
              current_values = inch_values.map { |v| (v * 0.0254).round(precision) }
            when "feet"
              current_values = inch_values.map { |v| (v / 12.0).round(precision) }
            else
              current_values = inch_values.map { |v| v.round(precision) }
            end
            values['length'] = current_values.join(';')
          else
            # Single value
            inch_value = raw_value.to_f
            case unit_name
            when "mm"
              current_value = (inch_value * 25.4).round(precision)
            when "cm"
              current_value = (inch_value * 2.54).round(precision)
            when "m"
              current_value = (inch_value * 0.0254).round(precision)
            when "feet"
              current_value = (inch_value / 12.0).round(precision)
            else
              current_value = inch_value.round(precision)
            end
            values['length'] = current_value
          end
          
        when "@@height"
          # Handle both single and multi-values
          if raw_value.include?('|')
            # Multi-value stored as: 0.45|0.3|0.6 (in inches)
            inch_values = raw_value.split('|').map(&:to_f)
            case unit_name
            when "mm"
              current_values = inch_values.map { |v| (v * 25.4).round(precision) }
            when "cm"
              current_values = inch_values.map { |v| (v * 2.54).round(precision) }
            when "m"
              current_values = inch_values.map { |v| (v * 0.0254).round(precision) }
            when "feet"
              current_values = inch_values.map { |v| (v / 12.0).round(precision) }
            else
              current_values = inch_values.map { |v| v.round(precision) }
            end
            values['height'] = current_values.join(';')
          else
            # Single value
            inch_value = raw_value.to_f
            case unit_name
            when "mm"
              current_value = (inch_value * 25.4).round(precision)
            when "cm"
              current_value = (inch_value * 2.54).round(precision)
            when "m"
              current_value = (inch_value * 0.0254).round(precision)
            when "feet"
              current_value = (inch_value / 12.0).round(precision)
            else
              current_value = inch_value.round(precision)
            end
            values['height'] = current_value
          end
          
        when "@@thickness"
          inch_value = raw_value.to_f
          case unit_name
          when "mm"
            current_value = (inch_value * 25.4).round(precision)
          when "cm"
            current_value = (inch_value * 2.54).round(precision)
          when "m"
            current_value = (inch_value * 0.0254).round(precision)
          when "feet"
            current_value = (inch_value / 12.0).round(precision)
          else
            current_value = inch_value.round(precision)
          end
          values['thickness'] = current_value
          
        when "@@joint_length"
          inch_value = raw_value.to_f
          case unit_name
          when "mm"
            current_value = (inch_value * 25.4).round(precision)
          when "cm"
            current_value = (inch_value * 2.54).round(precision)
          when "m"
            current_value = (inch_value * 0.0254).round(precision)
          when "feet"
            current_value = (inch_value / 12.0).round(precision)
          else
            current_value = inch_value.round(precision)
          end
          values['joint_length'] = current_value
          
        when "@@joint_width"
          inch_value = raw_value.to_f
          case unit_name
          when "mm"
            current_value = (inch_value * 25.4).round(precision)
          when "cm"
            current_value = (inch_value * 2.54).round(precision)
          when "m"
            current_value = (inch_value * 0.0254).round(precision)
          when "feet"
            current_value = (inch_value / 12.0).round(precision)
          else
            current_value = inch_value.round(precision)
          end
          values['joint_width'] = current_value
          
        when "@@row_offset"
          inch_value = raw_value.to_f
          case unit_name
          when "mm"
            current_value = (inch_value * 25.4).round(precision)
          when "cm"
            current_value = (inch_value * 2.54).round(precision)
          when "m"
            current_value = (inch_value * 0.0254).round(precision)
          when "feet"
            current_value = (inch_value / 12.0).round(precision)
          else
            current_value = inch_value.round(precision)
          end
          values['row_offset'] = current_value
          
        when "@@color_name"
          values['color_name'] = raw_value
        end
      end
      
      puts "[ULTIMATE] Converted values with MULTI-VALUES: #{values}"
      
      # Send to dialog
      dialog.execute_script("setPresetValues(#{values.to_json});")
      
    rescue => e
      puts "[ULTIMATE] Error: #{e.message}"
      UI.messagebox("Error loading preset: #{e.message}")
    end
  end
  
  # NEW: Save preset with MULTI-VALUE support
  def self.save_preset(dialog, values_json)
    begin
      values = JSON.parse(values_json)
      preset_name = values['name']
      
      puts "[ULTIMATE] Saving MULTI-VALUE preset: #{preset_name}"
      
      # Clean preset name
      clean_name = preset_name.gsub(/[^a-zA-Z0-9_-]/, '_')
      preset_file = File.join(get_preset_directory, "MULTI-#{clean_name}.cladzfinal")
      
      # Convert current values to inches for storage
      unit_conversion = get_effective_unit_conversion
      
      File.open(preset_file, 'w') do |file|
        file.puts "CladzFinal MULTI-VALUE preset parameters;#{preset_name};"
        
        # Handle multi-value length
        length_str = values['length'].to_s
        if length_str.include?(';')
          # Multi-value: convert each to inches and store with | separator
          length_values = length_str.split(';').map { |v| (v.to_f * unit_conversion).round(6) }
          file.puts "@@length;#{length_values.join('|')};"
        else
          # Single value
          file.puts "@@length;#{(length_str.to_f * unit_conversion).round(6)};"
        end
        
        # Handle multi-value height
        height_str = values['height'].to_s
        if height_str.include?(';')
          # Multi-value: convert each to inches and store with | separator
          height_values = height_str.split(';').map { |v| (v.to_f * unit_conversion).round(6) }
          file.puts "@@height;#{height_values.join('|')};"
        else
          # Single value
          file.puts "@@height;#{(height_str.to_f * unit_conversion).round(6)};"
        end
        
        file.puts "@@thickness;#{(values['thickness'].to_f * unit_conversion).round(6)};"
        file.puts "@@joint_length;#{(values['joint_length'].to_f * unit_conversion).round(6)};"
        file.puts "@@joint_width;#{(values['joint_width'].to_f * unit_conversion).round(6)};"
        file.puts "@@row_offset;#{(values['row_offset'].to_f * unit_conversion).round(6)};"
        file.puts "@@color_name;#{values['color_name']};"
      end
      
      puts "[ULTIMATE] MULTI-VALUE preset saved successfully"
      
      # Reload preset list
      load_preset_list(dialog)
      
      UI.messagebox("MULTI-VALUE Preset '#{preset_name}' saved successfully!")
      
    rescue => e
      puts "[ULTIMATE] Error saving MULTI-VALUE preset: #{e.message}"
      UI.messagebox("Error saving preset: #{e.message}")
    end
  end
  
  # NEW: Delete preset
  def self.delete_preset(dialog, preset_name)
    puts "[ULTIMATE] Deleting preset: #{preset_name}"
    
    preset_file = File.join(get_preset_directory, "#{preset_name}.cladzfinal")
    
    unless File.exist?(preset_file)
      UI.messagebox("Preset file not found: #{preset_name}")
      return
    end
    
    begin
      File.delete(preset_file)
      puts "[ULTIMATE] Preset deleted successfully"
      
      # Reload preset list
      load_preset_list(dialog)
      
      UI.messagebox("Preset '#{preset_name}' deleted successfully!")
      
    rescue => e
      puts "[ULTIMATE] Error deleting preset: #{e.message}"
      UI.messagebox("Error deleting preset: #{e.message}")
    end
  end
  
  # NEW: Load preset from file browser
  def self.load_preset_from_file(dialog)
    begin
      file_path = UI.openpanel("Load CladzFinal Preset", get_preset_directory, "CladzFinal Preset Files|*.cladzfinal||")
      
      if file_path && File.exist?(file_path)
        preset_name = File.basename(file_path, '.cladzfinal')
        
        # Copy file to preset directory if not already there
        target_file = File.join(get_preset_directory, "#{preset_name}.cladzfinal")
        unless File.expand_path(file_path) == File.expand_path(target_file)
          FileUtils.copy(file_path, target_file)
        end
        
        # Reload preset list and load the preset
        load_preset_list(dialog)
        load_preset(dialog, preset_name)
        
        UI.messagebox("Preset loaded from file: #{preset_name}")
      end
      
    rescue => e
      puts "[ULTIMATE] Error loading preset from file: #{e.message}"
      UI.messagebox("Error loading preset from file: #{e.message}")
    end
  end
  
  # FIXED: Calculate starting position with LEFT ALIGNMENT FIX
  def self.calculate_start_position_by_direction(cutting_bounds, total_width, total_height, max_pattern_offset = 0)
    case @@layout_start_direction
    when "top_left"
      # FIXED: Account for pattern offset to ensure leftmost elements align to left edge
      [cutting_bounds.min.x - max_pattern_offset, cutting_bounds.max.y - total_height]
    when "top"
      [cutting_bounds.min.x + (cutting_bounds.max.x - cutting_bounds.min.x - total_width) / 2.0, cutting_bounds.max.y - total_height]
    when "top_right"
      [cutting_bounds.max.x - total_width, cutting_bounds.max.y - total_height]
    when "left"
      # FIXED: Account for pattern offset to ensure leftmost elements align to left edge
      [cutting_bounds.min.x - max_pattern_offset, cutting_bounds.min.y + (cutting_bounds.max.y - cutting_bounds.min.y - total_height) / 2.0]
    when "center"
      [cutting_bounds.min.x + (cutting_bounds.max.x - cutting_bounds.min.x - total_width) / 2.0, 
       cutting_bounds.min.y + (cutting_bounds.max.y - cutting_bounds.min.y - total_height) / 2.0]
    when "right"
      [cutting_bounds.max.x - total_width, cutting_bounds.min.y + (cutting_bounds.max.y - cutting_bounds.min.y - total_height) / 2.0]
    when "bottom_left"
      # FIXED: Account for pattern offset to ensure leftmost elements align to left edge
      [cutting_bounds.min.x - max_pattern_offset, cutting_bounds.min.y]
    when "bottom"
      [cutting_bounds.min.x + (cutting_bounds.max.x - cutting_bounds.min.x - total_width) / 2.0, cutting_bounds.min.y]
    when "bottom_right"
      [cutting_bounds.max.x - total_width, cutting_bounds.min.y]
    else
      [cutting_bounds.min.x + (cutting_bounds.max.x - cutting_bounds.min.x - total_width) / 2.0, 
       cutting_bounds.min.y + (cutting_bounds.max.y - cutting_bounds.min.y - total_height) / 2.0]
    end
  end
  
  # ENHANCED: Process layout with all features
  def self.process_layout_with_values(values_json, face_position, redo_mode, is_preview = false)
    begin
      values = JSON.parse(values_json)
      puts "[ULTIMATE] Processing values (preview=#{is_preview}): #{values}"
      
      # Store values
      @@length = values['length'].to_s
      @@height = values['height'].to_s
      @@thickness = values['thickness'].to_f
      @@joint_length = values['joint_length'].to_f
      @@joint_width = values['joint_width'].to_f
      @@row_offset = values['row_offset'].to_f
      @@row_offset_custom = values['row_offset'].to_f  # NEW: Custom row offset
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
      @@start_row_height_index = (values['start_row_height_index'] || 0).to_i
      
      puts "[ULTIMATE] Features: Unit=#{@@manual_unit}, Direction=#{@@layout_start_direction}, StartRow=#{@@start_row_height_index}, RowOffset=#{@@row_offset_custom}"
      
      result = create_layout(face_position, redo_mode, { preview: is_preview })
      
      if result == 0
        if !is_preview
          UI.messagebox("Layout creation failed.")
        end
      else
        puts "[ULTIMATE] Layout #{is_preview ? 'preview' : 'permanent'} created with ALL FEATURES!"
      end
      
      return result
      
    rescue => e
      puts "[ULTIMATE] Error: #{e.message}"
      if !is_preview
        UI.messagebox("Error: #{e.message}")
      end
      return 0
    end
  end
  
end

puts "✅ ULTIMATE COMPLETE loaded!"
puts "   → MULTI-VALUE PRESETS: Save/Load with semicolon values (FINALLY!)"
puts "   → PRESET MANAGEMENT: Save, Load from file, Delete"
puts "   → ROW OFFSET FIELD: Custom stagger distance input"
puts "   → LEFT ALIGNMENT: FIXED pattern offset calculation"