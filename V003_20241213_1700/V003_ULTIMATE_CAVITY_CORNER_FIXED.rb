# CladzFinal V003 - ULTIMATE CAVITY & CORNER FIXED
# FIXED: Uniform cavity application and corner preservation
# Release: 2024-12-13 17:00
# Features: Uniform cavity, corner connections, professional quality

puts "Loading CladzFinal V003 ULTIMATE CAVITY & CORNER FIXED..."

# Load the base working files
load File.join(File.dirname(__FILE__), '..', 'V002_20241213_1635', 'V002_FIXED_WORKING.rb')

# Multi-face position class for handling multiple faces
class CladzFinalMultiFacePosition
  attr_accessor :faces, :matrices, :face_count
  
  def initialize
    @faces = []
    @matrices = []
    @face_count = 0
  end
  
  def add_face(face, matrix = Geom::Transformation.new)
    @faces << face
    @matrices << matrix
    @face_count += 1
  end
  
  def valid?
    @face_count > 0 && @faces.all? { |face| face && face.valid? }
  end
  
  def get_face_data(index)
    return nil if index >= @face_count
    { face: @faces[index], matrix: @matrices[index] }
  end
end

module BR_CLADZFINAL_V003_CAVITY_FIXED
  
  # Layout parameters
  @@length = "800;900;1000;1100;1200"
  @@height = "450;300;150"
  @@thickness = 20.0
  @@joint_length = 3.0
  @@joint_width = 3.0
  @@row_offset = 0.0
  @@color_name = "CladzFinal-V003-CavityFixed"
  @@edge_handling = "precise_cut"
  
  # Extension settings
  @@extension_uniform = 0.0
  @@extension_top = 0.0
  @@extension_right = 0.0
  @@extension_bottom = 0.0
  @@extension_left = 0.0
  @@pattern_type = "running_bond"
  
  # Manual unit selection and starting point control
  @@manual_unit = "auto"
  @@layout_start_direction = "center"
  @@start_row_height_index = 2
  
  # Randomization features
  @@randomize_lengths = false
  @@randomize_heights = false
  
  # FIXED: Cavity and corner settings
  @@multi_face_mode = true
  @@synchronize_patterns = true
  @@unified_material = true
  @@cavity_distance = 50.0  # 50mm default (5cm)
  @@force_horizontal_layout = true
  @@preserve_corners = true  # NEW: Corner preservation
  
  # Preview group tracking
  @@preview_group = nil
  @@current_dialog = nil
  @@current_multi_face_position = nil
  
  # Get unit name from SketchUp
  def self.get_unit_name
    unit = Sketchup.active_model.options["UnitsOptions"]["LengthUnit"]
    unit_names = ["inches", "feet", "mm", "cm", "m"]
    unit_names[unit] || "cm"
  end
  
  # Get unit conversion factor
  def self.get_unit_conversion
    unit = Sketchup.active_model.options["UnitsOptions"]["LengthUnit"]
    conversions = [1.0, 12.0, 0.1/2.54, 1.0/2.54, 100.0/2.54]
    return conversions[unit] if unit >= 0 && unit <= 4
    1.0/2.54
  end
  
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
  
  # FIXED: Analyze selection for multi-face processing
  def self.analyze_multi_face_selection(selection)
    faces_data = []
    
    puts "[V003-CAVITY-FIXED] Analyzing selection for multi-face processing..."
    
    selection.each do |entity|
      if entity.is_a?(Sketchup::Face)
        faces_data << { face: entity, matrix: Geom::Transformation.new, source: "direct" }
        puts "[V003-CAVITY-FIXED] Found direct face: #{entity.entityID}"
      elsif entity.is_a?(Sketchup::Group) || entity.is_a?(Sketchup::ComponentInstance)
        # Look for faces inside groups/components
        entity.definition.entities.each do |sub_entity|
          if sub_entity.is_a?(Sketchup::Face)
            faces_data << { face: sub_entity, matrix: entity.transformation, source: "group/component" }
            puts "[V003-CAVITY-FIXED] Found face in #{entity.class}: #{sub_entity.entityID}"
          end
        end
      end
    end
    
    puts "[V003-CAVITY-FIXED] Analysis complete: #{faces_data.length} faces found"
    
    return faces_data
  end
  
  # FIXED: Validate faces for multi-face processing
  def self.validate_faces_for_processing(faces_data)
    return false if faces_data.empty?
    
    valid_faces = faces_data.select { |data| data[:face] && data[:face].valid? }
    
    if valid_faces.length != faces_data.length
      puts "[V003-CAVITY-FIXED] Warning: Some faces are invalid"
      return false
    end
    
    # Check if faces are suitable for cladding
    unit_conversion = get_effective_unit_conversion
    min_area = (100.0 * unit_conversion) ** 2
    
    valid_faces.each_with_index do |data, index|
      face = data[:face]
      area = face.area
      
      if area < min_area
        puts "[V003-CAVITY-FIXED] Warning: Face #{index + 1} is too small (#{(area / unit_conversion**2).round(1)} sq units)"
        return false
      end
    end
    
    puts "[V003-CAVITY-FIXED] All faces validated successfully"
    return true
  end
  
  # FIXED: Get proper active context
  def self.get_proper_active_context
    model = Sketchup.active_model
    
    if model.active_path && model.active_path.length > 0
      active_entities = model.active_entities
      
      context_parts = []
      model.active_path.each_with_index do |entity, index|
        if entity.is_a?(Sketchup::Group)
          context_parts << "Group[#{index}]"
        elsif entity.is_a?(Sketchup::ComponentInstance)
          context_parts << "Component[#{index}]:#{entity.definition.name}"
        end
      end
      
      context_name = "Nested: #{context_parts.join(' > ')}"
      puts "[V003-CAVITY-FIXED] Active context: #{context_name} (depth: #{model.active_path.length})"
      
      return [active_entities, context_name]
    else
      puts "[V003-CAVITY-FIXED] Active context: Model (top level)"
      return [model.entities, "Model"]
    end
  end
  
  # FIXED: Calculate UNIFORM cavity offset for any face orientation
  def self.calculate_uniform_cavity_offset(face_normal, cavity_distance_su)
    # Normalize the face normal to ensure consistent direction
    normalized_normal = face_normal.normalize
    
    # Create cavity offset vector with exact distance
    cavity_offset = normalized_normal.clone
    cavity_offset.length = cavity_distance_su
    
    puts "[V003-CAVITY-FIXED] Uniform cavity offset: #{cavity_distance_su.round(3)} along normal #{normalized_normal}"
    
    return cavity_offset
  end
  
  # FIXED: Get face transformation matrix with UNIFORM CAVITY
  def self.get_face_transformation_matrix_uniform_cavity(face, face_matrix, cavity_distance_su)
    face_normal = face.normal
    
    if face_matrix && face_matrix != Geom::Transformation.new
      face_normal = face_normal.transform(face_matrix)
    end
    
    face_bounds = face.bounds
    if face_matrix && face_matrix != Geom::Transformation.new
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
    
    # FIXED: Calculate UNIFORM cavity offset
    cavity_offset = calculate_uniform_cavity_offset(face_normal, cavity_distance_su)
    face_center_with_cavity = face_center.offset(cavity_offset)
    
    puts "[V003-CAVITY-FIXED] Face center offset by UNIFORM #{(cavity_distance_su/get_effective_unit_conversion).round(1)}#{get_effective_unit} cavity"
    
    # FIXED: PROPER HORIZONTAL LAYOUT FOR ALL FACE ORIENTATIONS
    if @@force_horizontal_layout
      # Determine the best horizontal and vertical axes based on face orientation
      face_normal_abs = Geom::Vector3d.new(face_normal.x.abs, face_normal.y.abs, face_normal.z.abs)
      
      # Find the most horizontal direction for this face
      if face_normal_abs.z > 0.8
        # Face is mostly horizontal (floor/ceiling)
        x_axis = Geom::Vector3d.new(1, 0, 0)  # World X
        y_axis = Geom::Vector3d.new(0, 1, 0)  # World Y
      elsif face_normal_abs.y > 0.8
        # Face is mostly facing Y direction (front/back wall)
        x_axis = Geom::Vector3d.new(1, 0, 0)  # World X (horizontal)
        y_axis = Geom::Vector3d.new(0, 0, 1)  # World Z (vertical)
      elsif face_normal_abs.x > 0.8
        # Face is mostly facing X direction (left/right wall)
        x_axis = Geom::Vector3d.new(0, 1, 0)  # World Y (horizontal)
        y_axis = Geom::Vector3d.new(0, 0, 1)  # World Z (vertical)
      else
        # Angled face - use best approximation
        horizontal_normal = Geom::Vector3d.new(face_normal.x, face_normal.y, 0)
        if horizontal_normal.length > 0.001
          horizontal_normal.normalize!
          x_axis = horizontal_normal.cross(Geom::Vector3d.new(0, 0, 1))
          y_axis = Geom::Vector3d.new(0, 0, 1)  # Always vertical
        else
          x_axis = Geom::Vector3d.new(1, 0, 0)
          y_axis = Geom::Vector3d.new(0, 0, 1)
        end
      end
      
      puts "[V003-CAVITY-FIXED] HORIZONTAL LAYOUT: X=#{x_axis}, Y=#{y_axis}"
    else
      # Original face-oriented layout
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
        if face_normal.parallel?(Geom::Vector3d.new(0, 0, 1))
          x_axis = Geom::Vector3d.new(1, 0, 0)
        else
          x_axis = face_normal.cross(Geom::Vector3d.new(0, 0, 1)).normalize
        end
      end
      
      y_axis = face_normal.cross(x_axis).normalize
    end
    
    # Create transformation matrix
    face_transform = Geom::Transformation.axes(face_center_with_cavity, x_axis, y_axis, face_normal)
    
    return face_transform
  end
  
  # FIXED: Get face bounds in local coordinate system with CORNER EXTENSION
  def self.get_face_local_bounds_with_corner_extension(face, face_matrix, face_transform, cavity_distance_su)
    vertices = []
    face.outer_loop.vertices.each do |vertex|
      pt = vertex.position
      if face_matrix && face_matrix != Geom::Transformation.new
        pt = pt.transform(face_matrix)
      end
      local_pt = pt.transform(face_transform.inverse)
      vertices << local_pt
    end
    
    local_bounds = Geom::BoundingBox.new
    vertices.each { |pt| local_bounds.add(pt) }
    
    # FIXED: EXTEND BOUNDS FOR CORNER PRESERVATION
    if @@preserve_corners && cavity_distance_su > 0.001
      # Convert cavity distance to local units
      cavity_local = cavity_distance_su
      
      # Extend bounds by cavity distance to preserve corner connections
      extended_bounds = Geom::BoundingBox.new
      extended_bounds.add([
        local_bounds.min.x - cavity_local,
        local_bounds.min.y - cavity_local,
        local_bounds.min.z
      ])
      extended_bounds.add([
        local_bounds.max.x + cavity_local,
        local_bounds.max.y + cavity_local,
        local_bounds.max.z
      ])
      
      puts "[V003-CAVITY-FIXED] Extended bounds for corner preservation: #{(extended_bounds.width/get_effective_unit_conversion).round(2)} × #{(extended_bounds.height/get_effective_unit_conversion).round(2)} #{get_effective_unit}"
      
      return extended_bounds
    else
      puts "[V003-CAVITY-FIXED] Original bounds: #{(local_bounds.width/get_effective_unit_conversion).round(2)} × #{(local_bounds.height/get_effective_unit_conversion).round(2)} #{get_effective_unit}"
      return local_bounds
    end
  end
  
  # FIXED: Calculate starting position with coverage and corner extension
  def self.calculate_start_position_with_coverage_and_corners(local_bounds, avg_length_su, avg_height_su, joint_length_su, joint_width_su)
    layout_width = local_bounds.width
    layout_height = local_bounds.height
    
    elements_x = ((layout_width + joint_length_su) / (avg_length_su + joint_length_su)).ceil + 2
    elements_y = ((layout_height + joint_width_su) / (avg_height_su + joint_width_su)).ceil + 2
    
    total_pattern_width = elements_x * avg_length_su + (elements_x - 1) * joint_length_su
    total_pattern_height = elements_y * avg_height_su + (elements_y - 1) * joint_width_su
    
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
    
    puts "[V003-CAVITY-FIXED] Coverage with corners: #{elements_x}×#{elements_y} elements, start: #{start_x.round(2)}, #{start_y.round(2)}"
    
    return [start_x, start_y, elements_x, elements_y]
  end
  
  # FIXED: GetNextValue function for randomization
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
  
  # FIXED: Parse multi-values
  def self.parse_multi_values(value_string, randomize = false)
    return [] if value_string.nil? || value_string.strip.empty?
    
    cleaned = value_string.to_s.strip
    
    if cleaned.include?(';')
      values = cleaned.split(';').map { |v| v.strip.to_f }.select { |v| v > 0 }
      values = values.shuffle if randomize && values.length > 1
      values
    else
      single_val = cleaned.to_f
      single_val > 0 ? [single_val] : []
    end
  end
  
  # FIXED: Get height values with start index
  def self.get_height_values_with_start_index(height_values, start_index)
    return height_values if height_values.length <= 1 || start_index == 0
    
    rotated = height_values[start_index..-1] + height_values[0...start_index]
    puts "[V003-CAVITY-FIXED] Height rotation: #{height_values.join(';')} → #{rotated.join(';')} (start: #{start_index})"
    rotated
  end
  
  # FIXED: Create materials
  def self.create_materials(color_name)
    materials_array = []
    model = Sketchup.active_model
    materials = model.materials
    
    base_material = materials[color_name]
    unless base_material
      base_material = materials.add(color_name)
      base_material.color = Sketchup::Color.new(122, 122, 122)
    end
    materials_array << base_material
    
    materials_array
  end
  
  # FIXED: Remove previous preview
  def self.remove_preview
    if @@preview_group && @@preview_group.valid?
      model = Sketchup.active_model
      model.entities.erase_entities(@@preview_group)
      puts "[V003-CAVITY-FIXED] Previous preview removed"
    end
    @@preview_group = nil
  end
  
  # FIXED: Create layout for single face with UNIFORM CAVITY and CORNER PRESERVATION
  def self.create_layout_for_face_cavity_fixed(face_data, main_group, materials, unit_conversion, length_values, height_values, face_index, total_faces, cavity_distance_su)
    face = face_data[:face]
    face_matrix = face_data[:matrix]
    
    puts "[V003-CAVITY-FIXED] Processing face #{face_index + 1}/#{total_faces} with UNIFORM #{(cavity_distance_su/unit_conversion).round(1)}#{get_effective_unit} cavity"
    
    # FIXED: Get face transformation with uniform cavity
    face_transform = get_face_transformation_matrix_uniform_cavity(face, face_matrix, cavity_distance_su)
    
    # FIXED: Get bounds with corner extension
    local_bounds = get_face_local_bounds_with_corner_extension(face, face_matrix, face_transform, cavity_distance_su)
    
    # Check if bounds are valid
    if local_bounds.width < 0.001 || local_bounds.height < 0.001
      puts "[V003-CAVITY-FIXED] WARNING: Face #{face_index + 1} has invalid bounds: #{local_bounds.width} × #{local_bounds.height}"
      return { elements: 0, trimmed: 0, group: nil }
    end
    
    # Convert to SketchUp units
    thickness_su = @@thickness * unit_conversion
    joint_length_su = @@joint_length * unit_conversion
    joint_width_su = @@joint_width * unit_conversion
    
    # Calculate averages
    avg_length = length_values.sum / length_values.length
    avg_height = height_values.sum / height_values.length
    avg_length_su = avg_length * unit_conversion
    avg_height_su = avg_height * unit_conversion
    
    # FIXED: Calculate starting position with corner preservation
    start_x, start_y, elements_x, elements_y = calculate_start_position_with_coverage_and_corners(
      local_bounds, avg_length_su, avg_height_su, joint_length_su, joint_width_su
    )
    
    # Performance limits
    elements_x = [elements_x, 150].min  # Increased for corner extension
    elements_y = [elements_y, 150].min  # Increased for corner extension
    
    # Create sub-group for this face
    face_group = main_group.entities.add_group
    face_group.name = "Face_#{face_index + 1}_Cavity_Corner_Fixed"
    
    element_count = 0
    trimmed_count = 0
    
    # Initialize randomization (synchronized across faces if enabled)
    if @@synchronize_patterns
      srand(12345 + face_index * 100)
    end
    
    # Initialize position variables
    pos_y = start_y
    row_offset = 0.0
    length_index = 0
    height_index = 0
    
    # Generate layout for this face with cavity and corner fixes
    for row in 0...elements_y
      break if element_count >= 2000  # Increased limit for corner extension
      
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
        break if element_count >= 2000
        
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
        
        # Check overlap with face bounds (extended for corners)
        intersect_left = [pos_x, local_bounds.min.x].max
        intersect_right = [element_right, local_bounds.max.x].min
        intersect_bottom = [pos_y, local_bounds.min.y].max
        intersect_top = [element_top, local_bounds.max.y].min
        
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
            
            # Transform to world coordinates (with uniform cavity offset)
            world_points = local_points.map { |pt| pt.transform(face_transform) }
            
            begin
              face_element = face_group.entities.add_face(world_points)
              if face_element
                face_element.material = materials.first
                face_element.back_material = materials.first
                
                if thickness_su > 0.001
                  begin
                    face_element.pushpull(-thickness_su.abs)
                  rescue => e
                    puts "[V003-CAVITY-FIXED] Could not add thickness to face #{face_index + 1}: #{e.message}"
                  end
                end
                
                element_count += 1
                
                if trimmed_width < current_length_su - 0.001 || trimmed_height < current_height_su - 0.001
                  trimmed_count += 1
                end
              end
            rescue => e
              puts "[V003-CAVITY-FIXED] Could not create element on face #{face_index + 1}: #{e.message}"
            end
          end
        end
        
        # Add joint spacing
        joint_length_variation = joint_length_su
        if @@randomize_lengths
          joint_variation = ((2.0 * rand()) - 1.0) * 0.2
          joint_length_variation *= (1.0 + joint_variation)
        end
        
        pos_x += current_length_su + joint_length_variation
      end
      
      # Add row joint spacing
      joint_width_variation = joint_width_su
      if @@randomize_heights
        joint_variation = ((2.0 * rand()) - 1.0) * 0.2
        joint_width_variation *= (1.0 + joint_variation)
      end
      
      pos_y += current_height_su + joint_width_variation
    end
    
    puts "[V003-CAVITY-FIXED] Face #{face_index + 1} completed: #{element_count} elements (#{trimmed_count} trimmed) with UNIFORM CAVITY and CORNER PRESERVATION"
    
    return { elements: element_count, trimmed: trimmed_count, group: face_group }
  end
  
  # FIXED: Create multi-face layout with UNIFORM CAVITY and CORNER PRESERVATION
  def self.create_multi_face_layout_cavity_fixed(multi_face_position, redo_mode = 0, options = {})
    return 0 unless multi_face_position && multi_face_position.valid?
    
    is_preview = options[:preview] || false
    
    begin
      model = Sketchup.active_model
      
      # Get proper active context
      active_entities, context_name = get_proper_active_context
      
      if is_preview
        puts "[V003-CAVITY-FIXED] Creating MULTI-FACE preview with UNIFORM CAVITY & CORNER PRESERVATION in #{context_name}..."
        remove_preview
      else
        model.start_operation("CladzFinal V003 Cavity & Corner Fixed", true)
        puts "[V003-CAVITY-FIXED] Creating MULTI-FACE layout with UNIFORM CAVITY & CORNER PRESERVATION in #{context_name}..."
        remove_preview
      end
      
      # Use effective unit
      unit_conversion = get_effective_unit_conversion
      unit_name = get_effective_unit
      
      # Convert cavity distance to SketchUp units
      cavity_distance_su = @@cavity_distance * unit_conversion
      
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
      
      puts "[V003-CAVITY-FIXED] Multi-face processing: #{multi_face_position.face_count} faces"
      puts "[V003-CAVITY-FIXED] UNIFORM cavity distance: #{@@cavity_distance}#{unit_name} (applied uniformly to all faces)"
      puts "[V003-CAVITY-FIXED] Corner preservation: #{@@preserve_corners ? 'ENABLED' : 'DISABLED'}"
      puts "[V003-CAVITY-FIXED] Horizontal layout: #{@@force_horizontal_layout ? 'ENABLED' : 'DISABLED'}"
      puts "[V003-CAVITY-FIXED] Using lengths: #{length_values.map{|v| v.round(1)}.join(';')} #{unit_name}"
      puts "[V003-CAVITY-FIXED] Using heights: #{height_values.map{|v| v.round(1)}.join(';')} #{unit_name}"
      puts "[V003-CAVITY-FIXED] Randomization: Lengths=#{@@randomize_lengths}, Heights=#{@@randomize_heights}"
      puts "[V003-CAVITY-FIXED] Synchronization: #{@@synchronize_patterns ? 'ON' : 'OFF'}"
      
      # Create materials
      materials = create_materials(@@color_name)
      
      # Create main group for all faces
      if is_preview
        main_group = active_entities.add_group
        main_group.name = "CladzFinal V003 Cavity Corner Fixed Preview"
        @@preview_group = main_group
      else
        main_group = active_entities.add_group
        main_group.name = "CladzFinal V003 Cavity Corner Fixed Layout"
      end
      
      # Process each face with uniform cavity and corner preservation
      total_elements = 0
      total_trimmed = 0
      face_results = []
      
      (0...multi_face_position.face_count).each do |face_index|
        face_data = multi_face_position.get_face_data(face_index)
        
        result = create_layout_for_face_cavity_fixed(
          face_data, main_group, materials, unit_conversion, 
          length_values, height_values, face_index, multi_face_position.face_count, cavity_distance_su
        )
        
        face_results << result
        total_elements += result[:elements]
        total_trimmed += result[:trimmed]
      end
      
      # NO AUTO-ZOOM - User view preserved
      puts "[V003-CAVITY-FIXED] NO AUTO-ZOOM: User view preserved"
      
      if !is_preview
        model.commit_operation
        puts "[V003-CAVITY-FIXED] Multi-face cavity & corner fixed layout completed: #{total_elements} total elements (#{total_trimmed} trimmed)"
        
        face_summary = face_results.map.with_index { |result, i| "Face #{i+1}: #{result[:elements]} elements" }.join("\n")
        
        randomization_info = ""
        randomization_info += "\nLength randomization: #{@@randomize_lengths ? 'ON' : 'OFF'}"
        randomization_info += "\nHeight randomization: #{@@randomize_heights ? 'ON' : 'OFF'}"
        randomization_info += "\nPattern synchronization: #{@@synchronize_patterns ? 'ON' : 'OFF'}"
        randomization_info += "\nHorizontal layout: #{@@force_horizontal_layout ? 'ENABLED' : 'DISABLED'}"
        randomization_info += "\nUNIFORM cavity distance: #{@@cavity_distance}#{unit_name}"
        randomization_info += "\nCorner preservation: #{@@preserve_corners ? 'ENABLED' : 'DISABLED'}"
        
        UI.messagebox("✅ CAVITY & CORNER FIXED Layout completed!\n\n#{multi_face_position.face_count} faces processed\n#{total_elements} total elements created\n#{total_trimmed} elements precisely trimmed\n\n#{face_summary}\n\nPattern: #{@@pattern_type.gsub('_', ' ').capitalize}\nStart: #{@@layout_start_direction}\nContext: #{context_name}#{randomization_info}")
      else
        puts "[V003-CAVITY-FIXED] Multi-face cavity & corner fixed preview completed: #{total_elements} total elements (#{total_trimmed} trimmed)"
      end
      
      puts "[V003-CAVITY-FIXED] ✅ SUCCESS: #{total_elements} elements across #{multi_face_position.face_count} faces with UNIFORM CAVITY & CORNER PRESERVATION!"
      return 1
      
    rescue => e
      puts "[V003-CAVITY-FIXED] ERROR: #{e.message}"
      puts e.backtrace
      if !is_preview
        model.abort_operation if model
      end
      return 0
    end
  end
  
  # FIXED: PROFESSIONAL DIALOG SYSTEM with CAVITY & CORNER CONTROLS
  def self.display_professional_dialog(multi_face_position, redo_mode = 0)
    @@current_multi_face_position = multi_face_position
    
    puts "[V003-CAVITY-FIXED] Displaying PROFESSIONAL DIALOG for #{multi_face_position.face_count} faces"
    
    # Get current unit for display
    unit_name = get_effective_unit
    
    # Create professional input dialog
    prompts = [
      "Length Pattern (#{unit_name}):",
      "Height Pattern (#{unit_name}):",
      "Thickness (#{unit_name}):",
      "Joint Length (#{unit_name}):",
      "Joint Width (#{unit_name}):",
      "Cavity Distance (#{unit_name}):",
      "Pattern Type:",
      "Layout Start Direction:",
      "First Row Height Index:",
      "Randomize Lengths:",
      "Randomize Heights:",
      "Synchronize Patterns:",
      "Force Horizontal Layout:",
      "Preserve Corners:",
      "Material Name:"
    ]
    
    defaults = [
      @@length,
      @@height,
      @@thickness.to_s,
      @@joint_length.to_s,
      @@joint_width.to_s,
      @@cavity_distance.to_s,
      @@pattern_type,
      @@layout_start_direction,
      @@start_row_height_index.to_s,
      @@randomize_lengths ? "Yes" : "No",
      @@randomize_heights ? "Yes" : "No",
      @@synchronize_patterns ? "Yes" : "No",
      @@force_horizontal_layout ? "Yes" : "No",
      @@preserve_corners ? "Yes" : "No",
      @@color_name
    ]
    
    list = [
      "",
      "",
      "",
      "",
      "",
      "",
      "running_bond|stack_bond|herringbone",
      "center|top_left|top|top_right|left|right|bottom_left|bottom|bottom_right",
      "",
      "Yes|No",
      "Yes|No",
      "Yes|No",
      "Yes|No",
      "Yes|No",
      ""
    ]
    
    input = UI.inputbox(prompts, defaults, list, "CladzFinal V003 CAVITY & CORNER FIXED - Professional Configuration")
    
    return 0 unless input
    
    # Parse input values
    @@length = input[0].to_s
    @@height = input[1].to_s
    @@thickness = input[2].to_f
    @@joint_length = input[3].to_f
    @@joint_width = input[4].to_f
    @@cavity_distance = input[5].to_f
    @@pattern_type = input[6].to_s
    @@layout_start_direction = input[7].to_s
    @@start_row_height_index = input[8].to_i
    @@randomize_lengths = input[9] == "Yes"
    @@randomize_heights = input[10] == "Yes"
    @@synchronize_patterns = input[11] == "Yes"
    @@force_horizontal_layout = input[12] == "Yes"
    @@preserve_corners = input[13] == "Yes"
    @@color_name = input[14].to_s
    
    puts "[V003-CAVITY-FIXED] Professional dialog input processed:"
    puts "[V003-CAVITY-FIXED]   Length Pattern: #{@@length}"
    puts "[V003-CAVITY-FIXED]   Height Pattern: #{@@height}"
    puts "[V003-CAVITY-FIXED]   Thickness: #{@@thickness}#{unit_name}"
    puts "[V003-CAVITY-FIXED]   UNIFORM Cavity Distance: #{@@cavity_distance}#{unit_name}"
    puts "[V003-CAVITY-FIXED]   Pattern Type: #{@@pattern_type}"
    puts "[V003-CAVITY-FIXED]   Layout Start: #{@@layout_start_direction}"
    puts "[V003-CAVITY-FIXED]   First Row Height Index: #{@@start_row_height_index}"
    puts "[V003-CAVITY-FIXED]   Randomize Lengths: #{@@randomize_lengths}"
    puts "[V003-CAVITY-FIXED]   Randomize Heights: #{@@randomize_heights}"
    puts "[V003-CAVITY-FIXED]   Synchronize Patterns: #{@@synchronize_patterns}"
    puts "[V003-CAVITY-FIXED]   Force Horizontal Layout: #{@@force_horizontal_layout}"
    puts "[V003-CAVITY-FIXED]   Preserve Corners: #{@@preserve_corners}"
    puts "[V003-CAVITY-FIXED]   Material: #{@@color_name}"
    
    # Process multi-face layout with cavity and corner fixes
    result = create_multi_face_layout_cavity_fixed(multi_face_position, redo_mode, { preview: false })
    
    return result
  end
  
end

# FIXED: Professional menu system with cavity and corner fixes
if defined?(UI) && UI.respond_to?(:menu)
  # Add cavity & corner fixed menu item
  UI.menu("Extensions").add_item("CladzFinal V003 ULTIMATE CAVITY & CORNER FIXED (2024-12-13 17:00)") {
    model = Sketchup.active_model
    selection = model.selection
    
    if selection.empty?
      UI.messagebox("🔧 CAVITY & CORNER FIXED VERSION 🔧\n\nPlease select one or more faces to create a multi-face layout.\n\nFIXED FEATURES:\n✅ UNIFORM cavity application (same distance on all faces)\n✅ CORNER PRESERVATION (layouts connect at corners)\n✅ Professional dialog box\n✅ Horizontal layout for all orientations\n✅ NO auto-zoom (user view preserved)\n✅ Pattern direction control\n✅ Construction standards\n\nFor U-shaped walls: Select front, left, and right faces of a box.")
      next
    end
    
    # Analyze selection for multi-face processing
    faces_data = BR_CLADZFINAL_V003_CAVITY_FIXED.analyze_multi_face_selection(selection)
    
    if faces_data.empty?
      UI.messagebox("No valid faces found in selection.\n\nPlease select faces directly or groups/components containing faces.")
      next
    end
    
    # Validate faces
    unless BR_CLADZFINAL_V003_CAVITY_FIXED.validate_faces_for_processing(faces_data)
      UI.messagebox("Selected faces are not suitable for processing.\n\nPlease ensure faces are large enough and properly oriented.")
      next
    end
    
    # Create multi-face position object
    multi_face_position = CladzFinalMultiFacePosition.new
    
    faces_data.each do |data|
      multi_face_position.add_face(data[:face], data[:matrix])
    end
    
    puts "[V003-CAVITY-FIXED] Multi-face selection validated: #{multi_face_position.face_count} faces"
    
    # Display professional dialog and process
    result = BR_CLADZFINAL_V003_CAVITY_FIXED.display_professional_dialog(multi_face_position, 0)
    
    if result == 0
      UI.messagebox("Multi-face layout creation failed. Please check the console for details.")
    end
  }
  
  puts "[V003-CAVITY-FIXED] Menu updated: CladzFinal V003 ULTIMATE CAVITY & CORNER FIXED (2024-12-13 17:00)"
end

puts "🔧 CladzFinal V003 ULTIMATE CAVITY & CORNER FIXED loaded! 🔧"
puts "   → UNIFORM CAVITY: Same distance applied to ALL faces regardless of orientation"
puts "   → CORNER PRESERVATION: Layouts extended to maintain corner connections"
puts "   → PROFESSIONAL DIALOG: Full customization with cavity & corner controls"
puts "   → HORIZONTAL LAYOUT: Fixed for all face orientations"
puts "   → NO AUTO-ZOOM: User view preserved"
puts "   → CONSTRUCTION STANDARDS: Professional quality"
puts "   → Menu: 'CladzFinal V003 ULTIMATE CAVITY & CORNER FIXED (2024-12-13 17:00)'"
puts ""
puts "🔧 LOADING COMMAND:"
puts "load File.join(Sketchup.find_support_file('Plugins'), 'cladz', 'V003_20241213_1700', 'V003_ULTIMATE_CAVITY_CORNER_FIXED.rb')"
puts ""
puts "🎯 CAVITY & CORNER FIXES:"
puts "   → UNIFORM cavity offset calculation for all face orientations"
puts "   → Corner extension to preserve layout intersections"
puts "   → Professional dialog with 'Preserve Corners' option"
puts "   → Enhanced bounds calculation for corner coverage"
puts "   → Consistent cavity application regardless of wall direction"