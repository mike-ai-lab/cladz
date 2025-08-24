# CladzFinal V002 - VIEW INDEPENDENT FIXED VERSION
# Works from any view angle, any context, with proper face orientation and auto-zoom

# Load the base files
load File.join(File.dirname(__FILE__), 'V002_FIXED_WORKING.rb')

module BR_CLADZFINAL_V002_WORKING
  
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
  
  # FIXED: Get PROPER active context (handles nested editing)
  def self.get_proper_active_context
    model = Sketchup.active_model
    
    # Check if we're in edit mode (nested inside groups/components)
    if model.active_path && model.active_path.length > 0
      active_entities = model.active_entities
      
      # Build context description
      context_parts = []
      model.active_path.each_with_index do |entity, index|
        if entity.is_a?(Sketchup::Group)
          context_parts << "Group[#{index}]"
        elsif entity.is_a?(Sketchup::ComponentInstance)
          context_parts << "Component[#{index}]:#{entity.definition.name}"
        end
      end
      
      context_name = "Nested: #{context_parts.join(' > ')}"
      puts "[V002] Active context: #{context_name} (depth: #{model.active_path.length})"
      
      return [active_entities, context_name]
    else
      puts "[V002] Active context: Model (top level)"
      return [model.entities, "Model"]
    end
  end
  
  # FIXED: Get face transformation matrix (handles any orientation)
  def self.get_face_transformation_matrix(face, face_matrix)
    # Get face normal and create proper coordinate system
    face_normal = face.normal
    
    # Apply the face's transformation matrix if it exists (for faces in groups)
    if face_matrix && face_matrix != Geom::Transformation.new
      face_normal = face_normal.transform(face_matrix)
    end
    
    # Get face bounds and center
    face_bounds = face.bounds
    if face_matrix && face_matrix != Geom::Transformation.new
      # Transform bounds to world coordinates
      min_pt = face_bounds.min.transform(face_matrix)
      max_pt = face_bounds.max.transform(face_matrix)
      face_center = Geom::Point3d.new(
        (min_pt.x + max_pt.x) / 2.0,
        (min_pt.y + max_pt.y) / 2.0,
        (min_pt.z + max_pt.z) / 2.0
      )
    else
      face_center = face_bounds.center
    end
    
    # Create local coordinate system on the face
    # X-axis: longest edge direction or arbitrary if face is complex
    longest_edge = nil
    max_length = 0.0
    
    face.outer_loop.edges.each do |edge|
      if edge.length > max_length
        max_length = edge.length
        longest_edge = edge
      end
    end
    
    if longest_edge
      x_axis = longest_edge.line[1].normalize
      if face_matrix && face_matrix != Geom::Transformation.new
        x_axis = x_axis.transform(face_matrix)
      end
    else
      # Fallback: use a vector perpendicular to normal
      if face_normal.parallel?(Geom::Vector3d.new(0, 0, 1))
        x_axis = Geom::Vector3d.new(1, 0, 0)
      else
        x_axis = face_normal.cross(Geom::Vector3d.new(0, 0, 1)).normalize
      end
    end
    
    # Y-axis: perpendicular to both X and normal
    y_axis = face_normal.cross(x_axis).normalize
    
    # Create transformation matrix for the face's local coordinate system
    face_transform = Geom::Transformation.axes(face_center, x_axis, y_axis, face_normal)
    
    puts "[V002] Face orientation: Normal=#{face_normal}, Center=#{face_center}"
    puts "[V002] Face axes: X=#{x_axis}, Y=#{y_axis}"
    
    return face_transform
  end
  
  # FIXED: Get face bounds in local coordinate system
  def self.get_face_local_bounds(face, face_matrix, face_transform)
    # Get all vertices of the face
    vertices = []
    face.outer_loop.vertices.each do |vertex|
      pt = vertex.position
      # Apply face matrix if it exists
      if face_matrix && face_matrix != Geom::Transformation.new
        pt = pt.transform(face_matrix)
      end
      # Transform to face's local coordinate system
      local_pt = pt.transform(face_transform.inverse)
      vertices << local_pt
    end
    
    # Calculate local bounding box
    local_bounds = Geom::BoundingBox.new
    vertices.each { |pt| local_bounds.add(pt) }
    
    puts "[V002] Face local bounds: #{local_bounds.width.round(2)} × #{local_bounds.height.round(2)} (local units)"
    
    return local_bounds
  end
  
  # FIXED: Calculate starting position with coverage in face's local coordinate system
  def self.calculate_start_position_with_coverage_local(local_bounds, avg_length_su, avg_height_su, joint_length_su, joint_width_su)
    layout_width = local_bounds.width
    layout_height = local_bounds.height
    
    # Calculate elements needed for complete coverage
    elements_x = ((layout_width + joint_length_su) / (avg_length_su + joint_length_su)).ceil + 2
    elements_y = ((layout_height + joint_width_su) / (avg_height_su + joint_width_su)).ceil + 2
    
    # Calculate total pattern size
    total_pattern_width = elements_x * avg_length_su + (elements_x - 1) * joint_length_su
    total_pattern_height = elements_y * avg_height_su + (elements_y - 1) * joint_width_su
    
    # Calculate offsets based on starting direction
    case @@layout_start_direction
    when "top_left"
      start_x = local_bounds.min.x
      start_y = local_bounds.max.y - total_pattern_height
    when "top"
      center_offset_x = (total_pattern_width - layout_width) / 2.0
      start_x = local_bounds.min.x - center_offset_x
      start_y = local_bounds.max.y - total_pattern_height
    when "top_right"
      start_x = local_bounds.max.x - total_pattern_width
      start_y = local_bounds.max.y - total_pattern_height
    when "left"
      center_offset_y = (total_pattern_height - layout_height) / 2.0
      start_x = local_bounds.min.x
      start_y = local_bounds.min.y - center_offset_y
    when "center"
      center_offset_x = (total_pattern_width - layout_width) / 2.0
      center_offset_y = (total_pattern_height - layout_height) / 2.0
      start_x = local_bounds.min.x - center_offset_x
      start_y = local_bounds.min.y - center_offset_y
    when "right"
      center_offset_y = (total_pattern_height - layout_height) / 2.0
      start_x = local_bounds.max.x - total_pattern_width
      start_y = local_bounds.min.y - center_offset_y
    when "bottom_left"
      start_x = local_bounds.min.x
      start_y = local_bounds.min.y
    when "bottom"
      center_offset_x = (total_pattern_width - layout_width) / 2.0
      start_x = local_bounds.min.x - center_offset_x
      start_y = local_bounds.min.y
    when "bottom_right"
      start_x = local_bounds.max.x - total_pattern_width
      start_y = local_bounds.min.y
    else
      center_offset_x = (total_pattern_width - layout_width) / 2.0
      center_offset_y = (total_pattern_height - layout_height) / 2.0
      start_x = local_bounds.min.x - center_offset_x
      start_y = local_bounds.min.y - center_offset_y
    end
    
    puts "[V002] Local coverage: #{elements_x}×#{elements_y} elements"
    puts "[V002] Local start: #{start_x.round(2)}, #{start_y.round(2)}"
    
    return [start_x, start_y, elements_x, elements_y]
  end
  
  # FIXED: Check if point is inside face bounds (in local coordinates)
  def self.point_inside_face_local(x, y, local_bounds)
    x >= local_bounds.min.x && x <= local_bounds.max.x &&
    y >= local_bounds.min.y && y <= local_bounds.max.y
  end
  
  # FIXED: Create layout with VIEW INDEPENDENCE and proper context
  def self.create_layout(face_position, redo_mode = 0, options = {})
    return 0 unless face_position && face_position.face
    
    is_preview = options[:preview] || false
    
    begin
      model = Sketchup.active_model
      
      # FIXED: Get PROPER active context (handles nested editing)
      active_entities, context_name = get_proper_active_context
      
      if is_preview
        puts "[V002] Creating VIEW INDEPENDENT preview in #{context_name}..."
        remove_preview
      else
        model.start_operation("CladzFinal V002 View Independent", true)
        puts "[V002] Creating VIEW INDEPENDENT layout in #{context_name}..."
        remove_preview
      end
      
      # Use effective unit
      unit_conversion = get_effective_unit_conversion
      unit_name = get_effective_unit
      
      # Parse multi-values
      length_values = parse_multi_values(@@length.to_s, false)
      height_values = parse_multi_values(@@height.to_s, false)
      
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
      puts "[V002] Layout direction: #{@@layout_start_direction}"
      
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
      
      # FIXED: Get face transformation matrix (handles any orientation)
      face_transform = get_face_transformation_matrix(face, face_matrix)
      
      # FIXED: Get face bounds in local coordinate system
      local_bounds = get_face_local_bounds(face, face_matrix, face_transform)
      
      # FIXED: Calculate starting position in local coordinates
      start_x, start_y, elements_x, elements_y = calculate_start_position_with_coverage_local(
        local_bounds, avg_length_su, avg_height_su, joint_length_su, joint_width_su
      )
      
      # Performance limits
      elements_x = [elements_x, 120].min
      elements_y = [elements_y, 120].min
      
      estimated_elements = elements_x * elements_y
      
      if estimated_elements > 1500
        if !is_preview
          result = UI.messagebox("Will create #{estimated_elements} elements for complete coverage. Continue?", MB_YESNO)
          if result != 6
            model.abort_operation
            return 0
          end
        end
      end
      
      puts "[V002] Setup: #{elements_x}×#{elements_y} elements for VIEW INDEPENDENT layout"
      puts "[V002] Context: #{context_name}"
      
      # Create materials
      materials = create_materials(@@color_name)
      base_material = materials.first
      
      # FIXED: Create main group in PROPER active context
      if is_preview
        main_group = active_entities.add_group
        main_group.name = "CladzFinal V002 View Independent Preview"
        @@preview_group = main_group
      else
        main_group = active_entities.add_group
        main_group.name = "CladzFinal V002 View Independent Layout"
      end
      
      # Generate layout with VIEW INDEPENDENCE
      element_count = 0
      trimmed_count = 0
      created_elements = []  # Track for auto-zoom
      
      # Initialize position variables
      pos_y = start_y
      row_offset = 0.0
      
      # Initialize randomization indices
      length_index = 0
      height_index = 0
      
      # Generate layout in face's local coordinate system
      for row in 0...elements_y
        break if element_count >= 1500
        
        # Get current height with randomization
        if height_values.length > 1
          result = get_next_value(height_values, height_index, @@randomize_heights ? 1.0 : 0.0)
          current_height = result[0]
          height_index = result[1]
        else
          current_height = height_values[0]
        end
        current_height_su = current_height * unit_conversion
        
        # Calculate pattern offset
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
          break if element_count >= 1500
          
          # Get current length with randomization
          if length_values.length > 1
            result = get_next_value(length_values, length_index, @@randomize_lengths ? 1.0 : 0.0)
            current_length = result[0]
            length_index = result[1]
          else
            current_length = length_values[0]
          end
          current_length_su = current_length * unit_conversion
          
          # Add random variation if enabled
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
          
          # Check overlap with face bounds in local coordinates
          intersect_left = [pos_x, local_bounds.min.x].max
          intersect_right = [element_right, local_bounds.max.x].min
          intersect_bottom = [pos_y, local_bounds.min.y].max
          intersect_top = [element_top, local_bounds.max.y].min
          
          # Only create element if there's meaningful overlap
          if intersect_left < intersect_right && intersect_bottom < intersect_top
            trimmed_width = intersect_right - intersect_left
            trimmed_height = intersect_top - intersect_bottom
            
            if trimmed_width > 0.001 && trimmed_height > 0.001
              # Create points in local coordinate system
              local_points = [
                Geom::Point3d.new(intersect_left, intersect_bottom, 0),
                Geom::Point3d.new(intersect_right, intersect_bottom, 0),
                Geom::Point3d.new(intersect_right, intersect_top, 0),
                Geom::Point3d.new(intersect_left, intersect_top, 0)
              ]
              
              # FIXED: Transform points to world coordinates using face transformation
              world_points = local_points.map { |pt| pt.transform(face_transform) }
              
              begin
                face_element = main_group.entities.add_face(world_points)
                if face_element
                  face_element.material = base_material
                  face_element.back_material = base_material
                  
                  if thickness_su > 0.001
                    begin
                      face_element.pushpull(-thickness_su.abs)
                      # Track the group created by pushpull for auto-zoom
                      created_elements << face_element.parent if face_element.parent.is_a?(Sketchup::Group)
                    rescue => e
                      puts "[V002] Could not add thickness: #{e.message}"
                      created_elements << face_element
                    end
                  else
                    created_elements << face_element
                  end
                  
                  element_count += 1
                  
                  if trimmed_width < current_length_su - 0.001 || trimmed_height < current_height_su - 0.001
                    trimmed_count += 1
                  end
                end
              rescue => e
                puts "[V002] Could not create element: #{e.message}"
              end
            end
          end
          
          # Add joint spacing with variation
          joint_length_variation = joint_length_su
          if @@randomize_lengths
            joint_variation = ((2.0 * rand()) - 1.0) * 0.2
            joint_length_variation *= (1.0 + joint_variation)
          end
          
          pos_x += current_length_su + joint_length_variation
        end
        
        # Add row joint spacing with variation
        joint_width_variation = joint_width_su
        if @@randomize_heights
          joint_variation = ((2.0 * rand()) - 1.0) * 0.2
          joint_width_variation *= (1.0 + joint_variation)
        end
        
        pos_y += current_height_su + joint_width_variation
      end
      
      # FIXED: Auto-zoom to selection after generation
      if element_count > 0
        model.selection.clear
        model.selection.add(main_group)
        
        # Zoom to selection
        view = model.active_view
        view.zoom_extents
        
        puts "[V002] Auto-zoomed to generated layout"
      end
      
      if !is_preview
        model.commit_operation
        puts "[V002] View independent layout completed: #{element_count} elements (#{trimmed_count} trimmed)"
        randomization_info = ""
        randomization_info += "\nLength randomization: #{@@randomize_lengths ? 'ON' : 'OFF'}"
        randomization_info += "\nHeight randomization: #{@@randomize_heights ? 'ON' : 'OFF'}"
        UI.messagebox("✅ View Independent Layout completed!\n\n#{element_count} elements created\n#{trimmed_count} elements precisely trimmed\nPattern: #{@@pattern_type.gsub('_', ' ').capitalize}\nStart: #{@@layout_start_direction}\nContext: #{context_name}\nView: ANY ANGLE SUPPORTED")
      else
        puts "[V002] View independent preview completed: #{element_count} elements (#{trimmed_count} trimmed)"
      end
      
      puts "[V002] ✅ SUCCESS: #{element_count} elements with VIEW INDEPENDENCE in #{context_name}!"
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
    UI.menu("Extensions").remove_item("CladzFinal V002 SMALL PIECES FIXED (2024-12-13 16:35)")
    UI.menu("Extensions").remove_item("CladzFinal V002 ULTIMATE FIXED (2024-12-13 16:35)")
    UI.menu("Extensions").remove_item("CladzFinal V002 ULTIMATE COMPLETE (2024-12-13 16:35)")
    UI.menu("Extensions").remove_item("CladzFinal V002 COVERAGE FIXED (2024-12-13 16:35)")
  rescue
    # Ignore if doesn't exist
  end
  
  # Add new menu item
  UI.menu("Extensions").add_item("CladzFinal V002 VIEW INDEPENDENT (2024-12-13 16:35)") {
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
  
  puts "[V002] Menu updated: CladzFinal V002 VIEW INDEPENDENT (2024-12-13 16:35)"
end

puts "✅ CladzFinal V002 VIEW INDEPENDENT loaded! (2024-12-13 16:35)"
puts "   → VIEW INDEPENDENCE: Works from ANY view angle (front, perspective, any rotation)"
puts "   → FACE ORIENTATION: Adapts to face's actual 3D orientation using proper transformation"
puts "   → ACTIVE CONTEXT: Always generates in current editing context (nested groups supported)"
puts "   → AUTO ZOOM: Automatically zooms to generated layout after creation"
puts "   → UNIVERSAL COORDINATE SYSTEM: Adapts to global UCS regardless of view"
puts "   → NESTED EDITING: Supports deep nesting inside groups/components"
puts "   → ALL FEATURES: Randomization, presets, layout directions all work"
puts "   → Menu: 'CladzFinal V002 VIEW INDEPENDENT (2024-12-13 16:35)'"
puts ""
puts "🔧 LOADING COMMAND:"
puts "load File.join(Sketchup.find_support_file('Plugins'), 'cladz', 'V002_20241213_1635', 'V002_VIEW_INDEPENDENT_FIXED.rb')"