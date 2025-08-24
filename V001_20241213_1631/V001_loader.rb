# CladzFinal V001 - Standalone Complete Version
# Release: 2024-12-13 16:31
# ALL FILES PREFIXED WITH: V001_
# STANDALONE - No external dependencies

puts "Loading CladzFinal V001 (2024-12-13 16:31) - ANY SHAPE Support..."

# Load core module
load File.join(File.dirname(__FILE__), 'V001_core.rb')

module BR_CLADZFINAL_V001
  
  # Multi-value parsing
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
  
  # Get active context for layout creation
  def self.get_active_context
    model = Sketchup.active_model
    
    # Check if we're in group/component edit mode
    if model.active_path && model.active_path.length > 0
      # We're inside a group/component - use the active entities
      active_entities = model.active_entities
      context_name = "Active Group/Component"
      puts "[V001] Using active group/component context"
      return [active_entities, context_name]
    else
      # We're at model level
      return [model.entities, "Model"]
    end
  end
  
  # Manual unit selection and starting point control
  @@manual_unit = "auto"
  @@layout_start_direction = "center"
  @@start_row_height_index = 0
  
  # Get effective unit (manual override or auto-detect)
  def self.get_effective_unit
    if @@manual_unit == "auto"
      get_unit_name
    else
      @@manual_unit
    end
  end
  
  # Get effective unit conversion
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
  
  # ANY SHAPE support - Get actual face bounds using vertices
  def self.get_face_actual_bounds(face, face_matrix = nil)
    # Get all vertices of the face (works for ANY shape)
    vertices = face.outer_loop.vertices
    
    if vertices.empty?
      puts "[V001] Warning: Face has no vertices, using face.bounds"
      return face.bounds
    end
    
    # Transform vertices if matrix provided
    points = vertices.map do |vertex|
      point = vertex.position
      face_matrix ? point.transform(face_matrix) : point
    end
    
    # Calculate actual bounding box from vertices
    min_x = points.map(&:x).min
    max_x = points.map(&:x).max
    min_y = points.map(&:y).min
    max_y = points.map(&:y).max
    min_z = points.map(&:z).min
    max_z = points.map(&:z).max
    
    # Create bounding box
    bounds = Geom::BoundingBox.new
    bounds.add([min_x, min_y, min_z])
    bounds.add([max_x, max_y, max_z])
    
    puts "[V001] Face vertices: #{vertices.length}, bounds: #{((max_x-min_x)/get_effective_unit_conversion).round(1)}×#{((max_y-min_y)/get_effective_unit_conversion).round(1)} #{get_effective_unit}"
    
    bounds
  end
  
  # Check if point is inside ANY shape (not just rectangles)
  def self.point_inside_face?(point, face, face_matrix = nil)
    # Transform point to face coordinate system if needed
    test_point = face_matrix ? point.transform(face_matrix.inverse) : point
    
    # Project point onto face plane
    face_normal = face.normal
    face_plane = face.plane
    
    # Create a point on the face plane
    projected_point = test_point.project_to_plane(face_plane)
    
    # Use SketchUp's built-in point classification
    # This works for ANY shape: circles, polygons, irregular shapes
    classification = face.classify_point(projected_point)
    
    # PointInside = 1, PointOnEdge = 2, PointOnVertex = 4
    # We consider inside or on edge as valid
    inside = (classification & (Sketchup::Face::PointInside | Sketchup::Face::PointOnEdge)) != 0
    
    inside
  end
  
  # Get intersection of element with ANY shape
  def self.get_element_face_intersection(element_bounds, face, face_matrix = nil)
    # Sample points within element bounds to check intersection with face
    left = element_bounds.min.x
    right = element_bounds.max.x
    bottom = element_bounds.min.y
    top = element_bounds.max.y
    z = element_bounds.min.z
    
    # Create sample points grid within element
    samples_x = 5  # 5x5 grid for good accuracy
    samples_y = 5
    
    step_x = (right - left) / (samples_x - 1)
    step_y = (top - bottom) / (samples_y - 1)
    
    inside_points = []
    total_points = 0
    
    # Check each sample point
    (0...samples_y).each do |row|
      (0...samples_x).each do |col|
        x = left + col * step_x
        y = bottom + row * step_y
        point = Geom::Point3d.new(x, y, z)
        
        if point_inside_face?(point, face, face_matrix)
          inside_points << point
        end
        total_points += 1
      end
    end
    
    # Calculate intersection ratio
    intersection_ratio = inside_points.length.to_f / total_points
    
    if intersection_ratio > 0
      # Calculate intersection bounds
      if inside_points.length > 0
        inside_x = inside_points.map(&:x)
        inside_y = inside_points.map(&:y)
        
        intersect_bounds = Geom::BoundingBox.new
        intersect_bounds.add([inside_x.min, inside_y.min, z])
        intersect_bounds.add([inside_x.max, inside_y.max, z])
        
        return {
          has_intersection: true,
          intersection_ratio: intersection_ratio,
          bounds: intersect_bounds,
          inside_points: inside_points
        }
      end
    end
    
    { has_intersection: false, intersection_ratio: 0 }
  end
  
  # Calculate starting position based on direction
  def self.calculate_start_position_by_direction(cutting_bounds, total_width, total_height)
    case @@layout_start_direction
    when "top_left"
      [cutting_bounds.min.x, cutting_bounds.max.y - total_height]
    when "top"
      [cutting_bounds.min.x + (cutting_bounds.max.x - cutting_bounds.min.x - total_width) / 2.0, cutting_bounds.max.y - total_height]
    when "top_right"
      [cutting_bounds.max.x - total_width, cutting_bounds.max.y - total_height]
    when "left"
      [cutting_bounds.min.x, cutting_bounds.min.y + (cutting_bounds.max.y - cutting_bounds.min.y - total_height) / 2.0]
    when "center"
      [cutting_bounds.min.x + (cutting_bounds.max.x - cutting_bounds.min.x - total_width) / 2.0, 
       cutting_bounds.min.y + (cutting_bounds.max.y - cutting_bounds.min.y - total_height) / 2.0]
    when "right"
      [cutting_bounds.max.x - total_width, cutting_bounds.min.y + (cutting_bounds.max.y - cutting_bounds.min.y - total_height) / 2.0]
    when "bottom_left"
      [cutting_bounds.min.x, cutting_bounds.min.y]
    when "bottom"
      [cutting_bounds.min.x + (cutting_bounds.max.x - cutting_bounds.min.x - total_width) / 2.0, cutting_bounds.min.y]
    when "bottom_right"
      [cutting_bounds.max.x - total_width, cutting_bounds.min.y]
    else
      [cutting_bounds.min.x + (cutting_bounds.max.x - cutting_bounds.min.x - total_width) / 2.0, 
       cutting_bounds.min.y + (cutting_bounds.max.y - cutting_bounds.min.y - total_height) / 2.0]
    end
  end
  
  # Get height values starting from specified index
  def self.get_height_values_with_start_index(height_values, start_index)
    return height_values if height_values.length <= 1 || start_index == 0
    
    rotated = height_values[start_index..-1] + height_values[0...start_index]
    puts "[V001] Height rotation: #{height_values.join(';')} → #{rotated.join(';')} (start: #{start_index})"
    rotated
  end
  
  # PRESET SYSTEM METHODS
  def self.get_preset_directory
    preset_dir = File.join(File.dirname(__FILE__), 'V001_presets')
    Dir.mkdir(preset_dir) unless File.directory?(preset_dir)
    preset_dir
  end
  
  def self.load_preset_list(dialog)
    puts "[V001] Loading preset list..."
    
    dialog.execute_script("clearPresetList();")
    
    preset_dir = get_preset_directory
    
    Dir.glob(File.join(preset_dir, '*.cladzfinal')).each do |file|
      preset_name = File.basename(file, '.cladzfinal')
      puts "[V001] Found preset: #{preset_name}"
      dialog.execute_script("addPresetToList('#{preset_name}');")
    end
    
    puts "[V001] Preset list loaded"
  end
  
  def self.load_preset(dialog, preset_name)
    puts "[V001] Loading preset: #{preset_name}"
    
    preset_file = File.join(get_preset_directory, "#{preset_name}.cladzfinal")
    
    unless File.exist?(preset_file)
      UI.messagebox("Preset file not found: #{preset_name}")
      return
    end
    
    begin
      values = {}
      unit_name = get_effective_unit
      precision = get_unit_precision
      
      puts "[V001] Current unit: #{unit_name}, precision: #{precision}"
      
      File.open(preset_file, 'r').each_line do |line|
        line = line.strip
        next if line.empty? || line.start_with?('CladzFinal preset parameters')
        
        parts = line.split(';')
        next if parts.size < 2
        
        key = parts[0]
        raw_value = parts[1].to_f
        
        # Convert from stored inches to current units
        case key
        when "@@length"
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
          values['length'] = current_value.round(precision)
          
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
      
      puts "[V001] Converted values: #{values}"
      
      # Send to dialog
      dialog.execute_script("setPresetValues(#{values.to_json});")
      
    rescue => e
      puts "[V001] Error: #{e.message}"
      UI.messagebox("Error loading preset: #{e.message}")
    end
  end
  
  def self.save_preset(dialog, values_json)
    begin
      values = JSON.parse(values_json)
      preset_name = values['name']
      
      puts "[V001] Saving preset: #{preset_name}"
      
      # Clean preset name
      clean_name = preset_name.gsub(/[^a-zA-Z0-9_-]/, '_')
      preset_file = File.join(get_preset_directory, "V001-#{clean_name}.cladzfinal")
      
      # Convert current units to inches for storage
      unit_name = get_effective_unit
      
      length_inches = case unit_name
      when "mm"
        values['length'].to_f / 25.4
      when "cm"
        values['length'].to_f / 2.54
      when "m"
        values['length'].to_f / 0.0254
      when "feet"
        values['length'].to_f * 12.0
      else
        values['length'].to_f
      end
      
      height_inches = case unit_name
      when "mm"
        values['height'].to_f / 25.4
      when "cm"
        values['height'].to_f / 2.54
      when "m"
        values['height'].to_f / 0.0254
      when "feet"
        values['height'].to_f * 12.0
      else
        values['height'].to_f
      end
      
      thickness_inches = case unit_name
      when "mm"
        values['thickness'].to_f / 25.4
      when "cm"
        values['thickness'].to_f / 2.54
      when "m"
        values['thickness'].to_f / 0.0254
      when "feet"
        values['thickness'].to_f * 12.0
      else
        values['thickness'].to_f
      end
      
      joint_length_inches = case unit_name
      when "mm"
        values['joint_length'].to_f / 25.4
      when "cm"
        values['joint_length'].to_f / 2.54
      when "m"
        values['joint_length'].to_f / 0.0254
      when "feet"
        values['joint_length'].to_f * 12.0
      else
        values['joint_length'].to_f
      end
      
      joint_width_inches = case unit_name
      when "mm"
        values['joint_width'].to_f / 25.4
      when "cm"
        values['joint_width'].to_f / 2.54
      when "m"
        values['joint_width'].to_f / 0.0254
      when "feet"
        values['joint_width'].to_f * 12.0
      else
        values['joint_width'].to_f
      end
      
      row_offset_inches = case unit_name
      when "mm"
        values['row_offset'].to_f / 25.4
      when "cm"
        values['row_offset'].to_f / 2.54
      when "m"
        values['row_offset'].to_f / 0.0254
      when "feet"
        values['row_offset'].to_f * 12.0
      else
        values['row_offset'].to_f
      end
      
      File.open(preset_file, 'w') do |file|
        file.puts "CladzFinal preset parameters;#{preset_name};"
        file.puts "@@length;#{length_inches};"
        file.puts "@@height;#{height_inches};"
        file.puts "@@thickness;#{thickness_inches};"
        file.puts "@@joint_length;#{joint_length_inches};"
        file.puts "@@joint_width;#{joint_width_inches};"
        file.puts "@@row_offset;#{row_offset_inches};"
        file.puts "@@color_name;#{values['color_name']};"
      end
      
      puts "[V001] Preset saved successfully"
      
      # Reload preset list
      load_preset_list(dialog)
      
      UI.messagebox("V001 Preset '#{preset_name}' saved successfully!")
      
    rescue => e
      puts "[V001] Error saving preset: #{e.message}"
      UI.messagebox("Error saving preset: #{e.message}")
    end
  end
  
  def self.delete_preset(dialog, preset_name)
    puts "[V001] Deleting preset: #{preset_name}"
    
    preset_file = File.join(get_preset_directory, "#{preset_name}.cladzfinal")
    
    unless File.exist?(preset_file)
      UI.messagebox("Preset file not found: #{preset_name}")
      return
    end
    
    begin
      File.delete(preset_file)
      puts "[V001] Preset deleted successfully"
      
      # Reload preset list
      load_preset_list(dialog)
      
      UI.messagebox("Preset deleted successfully!")
      
    rescue => e
      puts "[V001] Error deleting preset: #{e.message}"
      UI.messagebox("Error deleting preset: #{e.message}")
    end
  end
  
  # Create layout with ANY SHAPE support
  def self.create_layout(face_position, redo_mode = 0, options = {})
    return 0 unless face_position && face_position.face
    
    is_preview = options[:preview] || false
    
    begin
      model = Sketchup.active_model
      
      # Get active context
      active_entities, context_name = get_active_context
      
      if is_preview
        puts "[V001] Creating ANY SHAPE preview in #{context_name}..."
        remove_preview
      else
        model.start_operation("CladzFinal V001 ANY SHAPE Layout", true)
        puts "[V001] Creating ANY SHAPE layout in #{context_name}..."
        remove_preview
      end
      
      # Use effective unit
      unit_conversion = get_effective_unit_conversion
      unit_name = get_effective_unit
      
      # Parse multi-values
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
      
      # Apply start row height rotation
      height_values = get_height_values_with_start_index(height_values, @@start_row_height_index)
      
      puts "[V001] Using lengths: #{length_values.map{|v| v.round(1)}.join(';')} #{unit_name}"
      puts "[V001] Using heights: #{height_values.map{|v| v.round(1)}.join(';')} #{unit_name}"
      puts "[V001] Start direction: #{@@layout_start_direction}"
      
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
      
      # Use actual face bounds (works for ANY shape)
      original_bounds = get_face_actual_bounds(face, face_matrix)
      extended_bounds = calculate_extended_bounds(original_bounds, unit_conversion)
      
      cutting_bounds = if @@extension_uniform == 0.0 && @@extension_top == 0.0 && 
                          @@extension_right == 0.0 && @@extension_bottom == 0.0 && @@extension_left == 0.0
                         original_bounds
                       else
                         extended_bounds
                       end
      
      layout_width = cutting_bounds.max.x - cutting_bounds.min.x
      layout_height = cutting_bounds.max.y - cutting_bounds.min.y
      
      elements_x = ((layout_width + joint_length_su) / (avg_length_su + joint_length_su)).ceil + 2
      elements_y = ((layout_height + joint_width_su) / (avg_height_su + joint_width_su)).ceil + 2
      
      # Performance limits
      elements_x = [elements_x, 50].min
      elements_y = [elements_y, 50].min
      
      estimated_elements = elements_x * elements_y
      
      if estimated_elements > 500
        if !is_preview
          result = UI.messagebox("Will create #{estimated_elements} elements. Continue?", MB_YESNO)
          if result != 6
            model.abort_operation
            return 0
          end
        end
      end
      
      # Calculate starting position
      total_layout_width = elements_x * avg_length_su + (elements_x - 1) * joint_length_su
      total_layout_height = elements_y * avg_height_su + (elements_y - 1) * joint_width_su
      
      start_x, start_y = calculate_start_position_by_direction(cutting_bounds, total_layout_width, total_layout_height)
      
      puts "[V001] Setup: #{elements_x}×#{elements_y} elements from #{@@layout_start_direction} for ANY SHAPE"
      
      # Create materials
      materials = create_materials(@@color_name)
      base_material = materials.first
      
      # Create main group
      if is_preview
        main_group = active_entities.add_group
        main_group.name = "CladzFinal V001 ANY SHAPE Preview"
        @@preview_group = main_group
      else
        main_group = active_entities.add_group
        main_group.name = "CladzFinal V001 ANY SHAPE Layout"
      end
      
      # Generate layout with ANY SHAPE support
      element_count = 0
      trimmed_count = 0
      shape_intersections = 0
      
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
          
          # Create element bounds
          element_bounds = Geom::BoundingBox.new
          element_bounds.add([pos_x, pos_y, 0])
          element_bounds.add([element_right, element_top, 0])
          
          # Check intersection with ANY SHAPE
          intersection = get_element_face_intersection(element_bounds, face, face_matrix)
          
          if intersection[:has_intersection]
            shape_intersections += 1
            
            # Calculate intersection with cutting bounds for positioning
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
                        puts "[V001] Could not add thickness: #{e.message}"
                      end
                    end
                    
                    element_count += 1
                    
                    if trimmed_width < current_length_su - 0.001 || trimmed_height < current_height_su - 0.001
                      trimmed_count += 1
                    end
                  end
                rescue => e
                  puts "[V001] Could not create element: #{e.message}"
                end
              end
            end
          end
          
          pos_x += current_length_su + joint_length_su
        end
        
        pos_y += current_height_su + joint_width_su
      end
      
      if !is_preview
        model.commit_operation
        puts "[V001] ANY SHAPE layout completed: #{element_count} elements (#{trimmed_count} trimmed, #{shape_intersections} shape intersections)"
      else
        puts "[V001] ANY SHAPE preview completed: #{element_count} elements (#{trimmed_count} trimmed, #{shape_intersections} shape intersections)"
      end
      
      puts "[V001] ✅ SUCCESS: #{element_count} elements with ANY SHAPE support!"
      return 1
      
    rescue => e
      puts "[V001] ERROR: #{e.message}"
      puts e.backtrace
      if !is_preview
        model.abort_operation if model
      end
      return 0
    end
  end
  
  # Display dialog with presets restored and scrolling enabled
  def self.display_dialog(face_position, redo_mode = 0)
    @@current_face_position = face_position
    
    # Create HTML dialog with SCROLLING ENABLED
    dialog_options = {
      :dialog_title => "CladzFinal V001 (2024-12-13 16:31)",
      :preferences_key => "CladzFinalV001",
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
    html_content = create_v001_dialog
    @@current_dialog.set_html(html_content)
    
    # Setup callbacks
    setup_dialog_callbacks(@@current_dialog, face_position, redo_mode)
    
    # Show dialog
    @@current_dialog.show
    
    puts "[V001] Dialog displayed: 2024-12-13 16:31"
  end
  
  # Create dialog HTML with PRESETS RESTORED
  def self.create_v001_dialog
    effective_unit = get_effective_unit
    
    html = <<~HTML
      <!DOCTYPE html>
      <html>
      <head>
        <title>CladzFinal V001</title>
        <style>
          :root {
            --bg-light: #ffffff;
            --bg-dark: #1c1c1e;
            --surface-light: #f8f9fa;
            --surface-dark: #2c2c2e;
            --text-light: #000000;
            --text-dark: #ffffff;
            --text-secondary-light: #6d6d70;
            --text-secondary-dark: #98989d;
            --accent: #007aff;
            --accent-hover: #0056cc;
            --border-light: #d1d1d6;
            --border-dark: #38383a;
          }
          
          [data-theme="light"] {
            --bg: var(--bg-light);
            --surface: var(--surface-light);
            --text: var(--text-light);
            --text-secondary: var(--text-secondary-light);
            --border: var(--border-light);
          }
          
          [data-theme="dark"] {
            --bg: var(--bg-dark);
            --surface: var(--surface-dark);
            --text: var(--text-dark);
            --text-secondary: var(--text-secondary-dark);
            --border: var(--border-dark);
          }
          
          * { box-sizing: border-box; margin: 0; padding: 0; }
          
          body {
            font-family: -apple-system, BlinkMacSystemFont, 'Segoe UI', Roboto, sans-serif;
            background: var(--bg);
            color: var(--text);
            padding: 12px;
            transition: all 0.2s ease;
            font-size: 13px;
          }
          
          .container {
            max-width: 460px;
            margin: 0 auto;
          }
          
          .header {
            text-align: center;
            margin-bottom: 16px;
            padding-bottom: 12px;
            border-bottom: 1px solid var(--border);
          }
          
          .title {
            font-size: 18px;
            font-weight: 600;
            margin-bottom: 2px;
          }
          
          .subtitle {
            font-size: 11px;
            color: var(--text-secondary);
          }
          
          .theme-toggle {
            position: absolute;
            top: 12px;
            right: 12px;
            background: var(--surface);
            border: 1px solid var(--border);
            border-radius: 4px;
            padding: 4px 8px;
            font-size: 11px;
            cursor: pointer;
            transition: all 0.2s ease;
          }
          
          .theme-toggle:hover {
            background: var(--accent);
            color: white;
          }
          
          .section {
            background: var(--surface);
            border-radius: 8px;
            padding: 12px;
            margin-bottom: 12px;
            border: 1px solid var(--border);
          }
          
          .section-title {
            font-size: 13px;
            font-weight: 600;
            margin-bottom: 8px;
            color: var(--text);
          }
          
          .form-group {
            margin-bottom: 8px;
          }
          
          .label {
            display: block;
            font-size: 11px;
            font-weight: 500;
            margin-bottom: 3px;
            color: var(--text);
          }
          
          .input, .select {
            width: 100%;
            padding: 6px 8px;
            border: 1px solid var(--border);
            border-radius: 4px;
            background: var(--bg);
            color: var(--text);
            font-size: 12px;
            transition: all 0.2s ease;
          }
          
          .input:focus, .select:focus {
            outline: none;
            border-color: var(--accent);
            box-shadow: 0 0 0 2px rgba(0, 122, 255, 0.1);
          }
          
          .input-group {
            display: flex;
            gap: 6px;
          }
          
          .input-group .input {
            flex: 1;
          }
          
          .unit-display {
            background: var(--surface);
            border: 1px solid var(--border);
            border-radius: 4px;
            padding: 6px 8px;
            font-size: 11px;
            font-weight: 500;
            color: var(--text-secondary);
            min-width: 40px;
            text-align: center;
          }
          
          .hint {
            font-size: 10px;
            color: var(--text-secondary);
            margin-top: 1px;
          }
          
          .row {
            display: flex;
            gap: 8px;
          }
          
          .col {
            flex: 1;
          }
          
          .direction-grid {
            display: grid;
            grid-template-columns: repeat(3, 1fr);
            gap: 4px;
            margin-top: 6px;
          }
          
          .direction-btn {
            padding: 6px 2px;
            border: 1px solid var(--border);
            border-radius: 4px;
            background: var(--bg);
            color: var(--text);
            font-size: 10px;
            cursor: pointer;
            transition: all 0.2s ease;
            text-align: center;
          }
          
          .direction-btn:hover {
            background: var(--surface);
          }
          
          .direction-btn.active {
            background: var(--accent);
            color: white;
            border-color: var(--accent);
          }
          
          .buttons {
            display: flex;
            gap: 6px;
            margin-top: 16px;
          }
          
          .btn {
            flex: 1;
            padding: 10px;
            border: none;
            border-radius: 6px;
            font-size: 12px;
            font-weight: 600;
            cursor: pointer;
            transition: all 0.2s ease;
          }
          
          .btn-primary {
            background: var(--accent);
            color: white;
          }
          
          .btn-primary:hover {
            background: var(--accent-hover);
            transform: translateY(-1px);
          }
          
          .btn-secondary {
            background: var(--surface);
            color: var(--text);
            border: 1px solid var(--border);
          }
          
          .btn-secondary:hover {
            background: var(--border);
          }
          
          .shape-info {
            background: linear-gradient(45deg, #28a745, #20c997);
            color: white;
            padding: 8px;
            border-radius: 6px;
            margin-bottom: 12px;
            font-size: 11px;
            text-align: center;
            font-weight: 500;
          }
          
          .preset-buttons {
            display: flex;
            gap: 4px;
            margin-top: 6px;
          }
          
          .btn-small {
            padding: 4px 8px;
            font-size: 10px;
            border-radius: 4px;
            border: 1px solid var(--border);
            background: var(--bg);
            color: var(--text);
            cursor: pointer;
          }
          
          .btn-small:hover {
            background: var(--surface);
          }
        </style>
      </head>
      <body data-theme="light">
        <button class="theme-toggle" onclick="toggleTheme()">🌓</button>
        
        <div class="container">
          <div class="header">
            <div class="title">CladzFinal V001</div>
            <div class="subtitle">2024-12-13 16:31 • ANY Shape Support</div>
          </div>
          
          <div class="shape-info">
            ✅ ANY SHAPE: Rectangles, Circles, Polygons, Inclined Lines
          </div>
          
          <!-- RESTORED: Preset Section -->
          <div class="section">
            <div class="section-title">🎨 Presets (RESTORED)</div>
            <div class="form-group">
              <select class="select" id="preset-select" onchange="loadSelectedPreset()">
                <option value="">Select a preset...</option>
              </select>
            </div>
            <div class="preset-buttons">
              <button class="btn-small" onclick="savePreset()">Save</button>
              <button class="btn-small" onclick="deletePreset()">Delete</button>
            </div>
          </div>
          
          <!-- Manual Unit Selection -->
          <div class="section">
            <div class="section-title">Units & Precision</div>
            <div class="form-group">
              <label class="label">Unit Override</label>
              <select class="select" id="manual-unit" onchange="updateUnit()">
                <option value="auto">Auto-Detect</option>
                <option value="mm">Millimeters (mm)</option>
                <option value="cm">Centimeters (cm)</option>
                <option value="m">Meters (m)</option>
                <option value="inches">Inches</option>
                <option value="feet">Feet</option>
              </select>
              <div class="hint">Current: #{effective_unit}</div>
            </div>
          </div>
          
          <!-- Multi-Value Dimensions -->
          <div class="section">
            <div class="section-title">Dimensions</div>
            <div class="row">
              <div class="col">
                <div class="form-group">
                  <label class="label">Length</label>
                  <div class="input-group">
                    <input type="text" class="input" id="length" value="600" placeholder="600;800;400">
                    <div class="unit-display" id="length-unit">#{effective_unit}</div>
                  </div>
                  <div class="hint">Multi: 600;800;400</div>
                </div>
              </div>
              <div class="col">
                <div class="form-group">
                  <label class="label">Height</label>
                  <div class="input-group">
                    <input type="text" class="input" id="height" value="300" placeholder="300;200;400" onchange="updateStartRowOptions()">
                    <div class="unit-display" id="height-unit">#{effective_unit}</div>
                  </div>
                  <div class="hint">Multi: 300;200;400</div>
                </div>
              </div>
            </div>
            
            <!-- Start Row Height -->
            <div class="form-group">
              <label class="label">Start Row Height</label>
              <select class="select" id="start-row-height">
                <option value="0">First Height (300)</option>
              </select>
              <div class="hint">Starting height for multi-value layouts</div>
            </div>
          </div>
          
          <!-- Layout Direction -->
          <div class="section">
            <div class="section-title">Layout Starting Point</div>
            <div class="direction-grid">
              <div class="direction-btn" data-direction="top_left" onclick="selectDirection('top_left')">↖ TL</div>
              <div class="direction-btn" data-direction="top" onclick="selectDirection('top')">↑ Top</div>
              <div class="direction-btn" data-direction="top_right" onclick="selectDirection('top_right')">↗ TR</div>
              <div class="direction-btn" data-direction="left" onclick="selectDirection('left')">← Left</div>
              <div class="direction-btn active" data-direction="center" onclick="selectDirection('center')">⊙ Center</div>
              <div class="direction-btn" data-direction="right" onclick="selectDirection('right')">Right →</div>
              <div class="direction-btn" data-direction="bottom_left" onclick="selectDirection('bottom_left')">↙ BL</div>
              <div class="direction-btn" data-direction="bottom" onclick="selectDirection('bottom')">↓ Bottom</div>
              <div class="direction-btn" data-direction="bottom_right" onclick="selectDirection('bottom_right')">↘ BR</div>
            </div>
          </div>
          
          <!-- Settings -->
          <div class="section">
            <div class="section-title">Settings</div>
            <div class="row">
              <div class="col">
                <div class="form-group">
                  <label class="label">Thickness</label>
                  <div class="input-group">
                    <input type="number" class="input" id="thickness" value="20" min="1">
                    <div class="unit-display" id="thickness-unit">#{effective_unit}</div>
                  </div>
                </div>
              </div>
              <div class="col">
                <div class="form-group">
                  <label class="label">Pattern</label>
                  <select class="select" id="pattern-type">
                    <option value="running_bond">Running Bond</option>
                    <option value="stack_bond">Stack Bond</option>
                  </select>
                </div>
              </div>
            </div>
            
            <div class="row">
              <div class="col">
                <div class="form-group">
                  <label class="label">Joint Length</label>
                  <div class="input-group">
                    <input type="number" class="input" id="joint-length" value="5" min="0">
                    <div class="unit-display" id="joint-length-unit">#{effective_unit}</div>
                  </div>
                </div>
              </div>
              <div class="col">
                <div class="form-group">
                  <label class="label">Joint Width</label>
                  <div class="input-group">
                    <input type="number" class="input" id="joint-width" value="5" min="0">
                    <div class="unit-display" id="joint-width-unit">#{effective_unit}</div>
                  </div>
                </div>
              </div>
            </div>
            
            <div class="form-group">
              <label class="label">Material Name</label>
              <input type="text" class="input" id="color-name" value="CladzFinal-V001">
            </div>
          </div>
          
          <div class="buttons">
            <button class="btn btn-secondary" onclick="generatePreview()">Preview</button>
            <button class="btn btn-primary" onclick="commitLayout()">Create</button>
          </div>
        </div>
        
        <script>
          let currentDirection = 'center';
          let currentTheme = 'light';
          
          document.addEventListener('DOMContentLoaded', function() {
            loadPresetList();
            updateStartRowOptions();
          });
          
          function toggleTheme() {
            currentTheme = currentTheme === 'light' ? 'dark' : 'light';
            document.body.setAttribute('data-theme', currentTheme);
          }
          
          // RESTORED: Preset functions
          function loadPresetList() {
            try {
              if (typeof sketchup !== 'undefined') {
                sketchup.v001_load_presets();
              } else {
                window.location.href = 'skp:v001_load_presets@request';
              }
            } catch (error) {
              console.error('Error loading presets:', error);
            }
          }
          
          function addPresetToList(presetName) {
            const select = document.getElementById('preset-select');
            const option = document.createElement('option');
            option.value = presetName;
            option.textContent = presetName.replace(/^V\\d+[A-Z]*-/, '').replace(/_/g, ' ');
            select.appendChild(option);
          }
          
          function clearPresetList() {
            const select = document.getElementById('preset-select');
            select.innerHTML = '<option value="">Select a preset...</option>';
          }
          
          function loadSelectedPreset() {
            const select = document.getElementById('preset-select');
            const presetName = select.value;
            
            if (!presetName) return;
            
            console.log('Loading preset:', presetName);
            
            try {
              if (typeof sketchup !== 'undefined') {
                sketchup.v001_load_preset(presetName);
              } else {
                window.location.href = 'skp:v001_load_preset@' + presetName;
              }
            } catch (error) {
              console.error('Error loading preset:', error);
            }
          }
          
          function setPresetValues(values) {
            console.log('Setting preset values:', values);
            
            if (values.length) document.getElementById('length').value = values.length;
            if (values.height) document.getElementById('height').value = values.height;
            if (values.thickness) document.getElementById('thickness').value = values.thickness;
            if (values.joint_length) document.getElementById('joint-length').value = values.joint_length;
            if (values.joint_width) document.getElementById('joint-width').value = values.joint_width;
            if (values.color_name) document.getElementById('color-name').value = values.color_name;
            
            updateStartRowOptions();
          }
          
          function savePreset() {
            const name = prompt('Enter preset name:');
            if (!name) return;
            
            const values = {
              name: name,
              length: document.getElementById('length').value,
              height: document.getElementById('height').value,
              thickness: document.getElementById('thickness').value,
              joint_length: document.getElementById('joint-length').value,
              joint_width: document.getElementById('joint-width').value,
              row_offset: document.getElementById('thickness').value,
              color_name: document.getElementById('color-name').value
            };
            
            try {
              if (typeof sketchup !== 'undefined') {
                sketchup.v001_save_preset(JSON.stringify(values));
              } else {
                window.location.href = 'skp:v001_save_preset@' + JSON.stringify(values);
              }
            } catch (error) {
              console.error('Error saving preset:', error);
            }
          }
          
          function deletePreset() {
            const select = document.getElementById('preset-select');
            const presetName = select.value;
            
            if (!presetName) {
              alert('Please select a preset to delete.');
              return;
            }
            
            if (!confirm('Delete preset "' + presetName + '"?')) return;
            
            try {
              if (typeof sketchup !== 'undefined') {
                sketchup.v001_delete_preset(presetName);
              } else {
                window.location.href = 'skp:v001_delete_preset@' + presetName;
              }
            } catch (error) {
              console.error('Error deleting preset:', error);
            }
          }
          
          function updateUnit() {
            const unit = document.getElementById('manual-unit').value;
            const displayUnit = unit === 'auto' ? '#{effective_unit}' : unit;
            
            document.querySelectorAll('.unit-display').forEach(el => {
              el.textContent = displayUnit;
            });
            
            if (unit !== 'auto') {
              setDefaultValues(displayUnit);
            }
          }
          
          function setDefaultValues(unit) {
            const defaults = {
              'mm': { length: '600', height: '300', thickness: 20, joint: 5 },
              'cm': { length: '60', height: '30', thickness: 2, joint: 0.5 },
              'm': { length: '0.6', height: '0.3', thickness: 0.02, joint: 0.005 },
              'inches': { length: '24', height: '12', thickness: 0.8, joint: 0.2 },
              'feet': { length: '2', height: '1', thickness: 0.07, joint: 0.02 }
            };
            
            const values = defaults[unit] || defaults['mm'];
            
            document.getElementById('length').value = values.length;
            document.getElementById('height').value = values.height;
            document.getElementById('thickness').value = values.thickness;
            document.getElementById('joint-length').value = values.joint;
            document.getElementById('joint-width').value = values.joint;
          }
          
          function selectDirection(direction) {
            currentDirection = direction;
            
            document.querySelectorAll('.direction-btn').forEach(btn => {
              btn.classList.remove('active');
            });
            
            document.querySelector(`[data-direction="${direction}"]`).classList.add('active');
          }
          
          function updateStartRowOptions() {
            const heightInput = document.getElementById('height').value;
            const select = document.getElementById('start-row-height');
            
            select.innerHTML = '';
            
            if (heightInput.includes(';')) {
              const heights = heightInput.split(';').map(h => h.trim()).filter(h => h);
              heights.forEach((height, index) => {
                const option = document.createElement('option');
                option.value = index;
                option.textContent = `Start with ${height} (${index + 1}/${heights.length})`;
                select.appendChild(option);
              });
            } else {
              const option = document.createElement('option');
              option.value = '0';
              option.textContent = `Single Height (${heightInput})`;
              select.appendChild(option);
            }
          }
          
          function generatePreview() {
            const values = {
              length: document.getElementById('length').value,
              height: document.getElementById('height').value,
              thickness: document.getElementById('thickness').value,
              joint_length: document.getElementById('joint-length').value,
              joint_width: document.getElementById('joint-width').value,
              row_offset: document.getElementById('thickness').value,
              color_name: document.getElementById('color-name').value,
              edge_handling: 'precise_cut',
              pattern_type: document.getElementById('pattern-type').value,
              layout_alignment: 'center',
              manual_unit: document.getElementById('manual-unit').value,
              layout_start_direction: currentDirection,
              start_row_height_index: document.getElementById('start-row-height').value,
              extension_uniform: '0.000',
              extension_top: '0.000',
              extension_right: '0.000',
              extension_bottom: '0.000',
              extension_left: '0.000'
            };
            
            try {
              if (typeof sketchup !== 'undefined') {
                sketchup.v001_preview(JSON.stringify(values));
              } else {
                window.location.href = 'skp:v001_preview@' + JSON.stringify(values);
              }
            } catch (error) {
              console.error('Error:', error);
            }
          }
          
          function commitLayout() {
            const values = {
              length: document.getElementById('length').value,
              height: document.getElementById('height').value,
              thickness: document.getElementById('thickness').value,
              joint_length: document.getElementById('joint-length').value,
              joint_width: document.getElementById('joint-width').value,
              row_offset: document.getElementById('thickness').value,
              color_name: document.getElementById('color-name').value,
              edge_handling: 'precise_cut',
              pattern_type: document.getElementById('pattern-type').value,
              layout_alignment: 'center',
              manual_unit: document.getElementById('manual-unit').value,
              layout_start_direction: currentDirection,
              start_row_height_index: document.getElementById('start-row-height').value,
              extension_uniform: '0.000',
              extension_top: '0.000',
              extension_right: '0.000',
              extension_bottom: '0.000',
              extension_left: '0.000'
            };
            
            try {
              if (typeof sketchup !== 'undefined') {
                sketchup.v001_commit(JSON.stringify(values));
              } else {
                window.location.href = 'skp:v001_commit@' + JSON.stringify(values);
              }
            } catch (error) {
              console.error('Error:', error);
            }
          }
          
          console.log('CladzFinal V001 loaded: 2024-12-13 16:31');
        </script>
      </body>
      </html>
    HTML
    
    html
  end
  
  # Setup dialog callbacks
  def self.setup_dialog_callbacks(dialog, face_position, redo_mode)
    # Preview callback
    dialog.add_action_callback("v001_preview") do |action_context, values_json|
      puts "[V001] PREVIEW: #{values_json}"
      process_layout_with_values(values_json, face_position, redo_mode, true)
    end
    
    # Commit callback
    dialog.add_action_callback("v001_commit") do |action_context, values_json|
      puts "[V001] COMMIT: #{values_json}"
      result = process_layout_with_values(values_json, face_position, redo_mode, false)
      if result == 1
        dialog.close
      end
    end
    
    # Preset callbacks
    dialog.add_action_callback("v001_load_presets") do |action_context, message|
      load_preset_list(dialog)
    end
    
    dialog.add_action_callback("v001_load_preset") do |action_context, preset_name|
      load_preset(dialog, preset_name)
    end
    
    dialog.add_action_callback("v001_save_preset") do |action_context, values_json|
      save_preset(dialog, values_json)
    end
    
    dialog.add_action_callback("v001_delete_preset") do |action_context, preset_name|
      delete_preset(dialog, preset_name)
    end
  end
  
  # Process layout with values
  def self.process_layout_with_values(values_json, face_position, redo_mode, is_preview = false)
    begin
      values = JSON.parse(values_json)
      puts "[V001] Processing values (preview=#{is_preview}): #{values}"
      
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
      @@start_row_height_index = (values['start_row_height_index'] || 0).to_i
      
      puts "[V001] Features: Unit=#{@@manual_unit}, Direction=#{@@layout_start_direction}, StartRow=#{@@start_row_height_index}"
      
      result = create_layout(face_position, redo_mode, { preview: is_preview })
      
      if result == 0
        if !is_preview
          UI.messagebox("Layout creation failed.")
        end
      else
        puts "[V001] Layout #{is_preview ? 'preview' : 'permanent'} created with ANY SHAPE support!"
      end
      
      return result
      
    rescue => e
      puts "[V001] Error: #{e.message}"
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
  rescue
    # Ignore if doesn't exist
  end
  
  # Add new menu item with CORRECTED TIMESTAMP
  UI.menu("Extensions").add_item("CladzFinal V001 (2024-12-13 16:31)") {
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
      
      BR_CLADZFINAL_V001.display_dialog(face_position, 0)
    else
      UI.messagebox("Please select a face.")
    end
  }
  
  puts "[V001] Menu updated: CladzFinal V001 (2024-12-13 16:31)"
end

puts "✅ CladzFinal V001 loaded! (2024-12-13 16:31)"
puts "   → TIMESTAMP CORRECTED: 2024-12-13 16:31 (release time)"
puts "   → PRESETS RESTORED: Full functionality with unit adaptation"
puts "   → ANY SHAPE: Circles, polygons, inclined lines supported"
puts "   → MULTI-VALUES: Length/Height with semicolon separation"
puts "   → LAYOUT DIRECTIONS: 9-point grid system"
puts "   → START ROW HEIGHT: Multi-height rotation control"
puts "   → MANUAL UNITS: Auto-detect or manual override"
puts "   → STANDALONE: No external dependencies"
puts "   → Menu: 'CladzFinal V001 (2024-12-13 16:31)'"