# CladzFinal V002 - COMPLETE FIXED VERSION - PART 2
# Layout creation and dialog functions

module BR_CLADZFINAL_V002_COMPLETE
  
  # FIXED: Create layout with TRUE PRECISE EDGE CUTTING and LAYOUT STARTING POINT
  def self.create_layout(face_position, redo_mode = 0, options = {})
    return 0 unless face_position && face_position.face
    
    is_preview = options[:preview] || false
    
    begin
      model = Sketchup.active_model
      
      # Get active context
      active_entities, context_name = get_active_context
      
      if is_preview
        puts "[V002] Creating TRUE PRECISE CUTTING preview in #{context_name}..."
        remove_preview
      else
        model.start_operation("CladzFinal V002 TRUE PRECISE CUTTING Layout", true)
        puts "[V002] Creating TRUE PRECISE CUTTING layout in #{context_name}..."
        remove_preview
      end
      
      # Use effective unit
      unit_conversion = get_effective_unit_conversion
      unit_name = get_effective_unit
      
      # Parse multi-values with randomization
      length_values = parse_multi_values(@@length.to_s, @@randomize_lengths)
      height_values = parse_multi_values(@@height.to_s, @@randomize_heights)
      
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
      puts "[V002] Start direction: #{@@layout_start_direction}"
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
      
      puts "[V002] Setup: #{elements_x}×#{elements_y} elements from #{@@layout_start_direction} for TRUE PRECISE CUTTING"
      puts "[V002] Coverage area: #{(layout_width/unit_conversion).round(2)}×#{(layout_height/unit_conversion).round(2)} #{unit_name}"
      
      # Create materials
      materials = create_materials(@@color_name)
      base_material = materials.first
      
      # Create main group
      if is_preview
        main_group = active_entities.add_group
        main_group.name = "CladzFinal V002 TRUE PRECISE CUTTING Preview"
        @@preview_group = main_group
      else
        main_group = active_entities.add_group
        main_group.name = "CladzFinal V002 TRUE PRECISE CUTTING Layout"
      end
      
      # FIXED: Generate layout with TRUE PRECISE EDGE CUTTING
      element_count = 0
      trimmed_count = 0
      
      pos_y = start_y
      
      for row in 0...elements_y
        break if element_count >= 1000
        
        current_height = height_values[row % height_values.length]
        current_height_su = current_height * unit_conversion
        
        # Calculate pattern offset for running bond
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
          break if element_count >= 1000
          
          current_length = length_values[col % length_values.length]
          current_length_su = current_length * unit_conversion
          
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
          
          pos_x += current_length_su + joint_length_su
        end
        
        pos_y += current_height_su + joint_width_su
      end
      
      if !is_preview
        model.commit_operation
        puts "[V002] TRUE PRECISE CUTTING layout completed: #{element_count} elements (#{trimmed_count} trimmed)"
        UI.messagebox("✅ TRUE PRECISE CUTTING Layout completed!\n\n#{element_count} elements created\n#{trimmed_count} elements precisely trimmed\nPattern: #{@@pattern_type.gsub('_', ' ').capitalize}\nStart: #{@@layout_start_direction}")
      else
        puts "[V002] TRUE PRECISE CUTTING preview completed: #{element_count} elements (#{trimmed_count} trimmed)"
      end
      
      puts "[V002] ✅ SUCCESS: #{element_count} elements with TRUE PRECISE EDGE CUTTING from #{@@layout_start_direction}!"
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
  
  # Display dialog with FIXED PRESET MENU and RANDOMIZATION
  def self.display_dialog(face_position, redo_mode = 0)
    @@current_face_position = face_position
    
    # Create default preset
    create_default_preset
    
    # Create HTML dialog
    dialog_options = {
      :dialog_title => "CladzFinal V002 COMPLETE FIXED (2024-12-13 16:35)",
      :preferences_key => "CladzFinalV002Complete",
      :scrollable => true,
      :resizable => true,
      :width => 500,
      :height => 800,
      :left => 200,
      :top => 100,
      :min_width => 400,
      :min_height => 600,
      :style => UI::HtmlDialog::STYLE_DIALOG
    }
    
    @@current_dialog = UI::HtmlDialog.new(dialog_options)
    
    # Create HTML content
    html_content = create_v002_complete_dialog
    @@current_dialog.set_html(html_content)
    
    # Setup callbacks
    setup_dialog_callbacks(@@current_dialog, face_position, redo_mode)
    
    # Show dialog
    @@current_dialog.show
    
    puts "[V002] COMPLETE FIXED Dialog displayed: 2024-12-13 16:35"
  end
  
end

puts "✅ CladzFinal V002 COMPLETE FIXED - Part 2 loaded!"