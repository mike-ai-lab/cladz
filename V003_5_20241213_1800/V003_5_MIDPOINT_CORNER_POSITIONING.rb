# CladzFinal V003.5 - MIDPOINT CORNER POSITIONING
# Based on V003.5 with midpoint corner positioning logic
# Release: 2024-12-13 18:00
# NEW: Corner positioning based on short side midpoints for clean joins

puts "Loading CladzFinal V003.5 MIDPOINT CORNER POSITIONING..."

load File.join(File.dirname(__FILE__), '..', 'V002_20241213_1635', 'V002_FIXED_WORKING.rb')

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

module BR_CLADZFINAL_V003_5_MIDPOINT
  
  # ALL V003.5 parameters preserved
  @@length = "800;900;1000;1100;1200"
  @@height = "450;300;150"
  @@thickness = 20.0
  @@joint_length = 3.0
  @@joint_width = 3.0
  @@row_offset = 0.0
  @@color_name = "CladzFinal-V003_5-Midpoint"
  @@edge_handling = "precise_cut"
  @@extension_uniform = 0.0
  @@extension_top = 0.0
  @@extension_right = 0.0
  @@extension_bottom = 0.0
  @@extension_left = 0.0
  @@pattern_type = "running_bond"
  @@manual_unit = "auto"
  @@layout_start_direction = "center"
  @@start_row_height_index = 2
  @@randomize_lengths = false
  @@randomize_heights = false
  @@multi_face_mode = true
  @@synchronize_patterns = true
  @@unified_material = true
  @@cavity_distance = 50.0
  @@force_horizontal_layout = true
  @@preserve_corners = true
  @@preview_group = nil
  @@current_dialog = nil
  @@current_multi_face_position = nil
  
  # ALL V003.5 methods preserved
  def self.get_unit_name
    unit = Sketchup.active_model.options["UnitsOptions"]["LengthUnit"]
    unit_names = ["inches", "feet", "mm", "cm", "m"]
    unit_names[unit] || "cm"
  end
  
  def self.get_unit_conversion
    unit = Sketchup.active_model.options["UnitsOptions"]["LengthUnit"]
    conversions = [1.0, 12.0, 0.1/2.54, 1.0/2.54, 100.0/2.54]
    return conversions[unit] if unit >= 0 && unit <= 4
    1.0/2.54
  end
  
  def self.get_effective_unit
    @@manual_unit == "auto" ? get_unit_name : @@manual_unit
  end
  
  def self.get_effective_unit_conversion
    unit = get_effective_unit
    case unit
    when "mm"; 0.1/2.54
    when "cm"; 1.0/2.54
    when "m"; 100.0/2.54
    when "feet"; 12.0
    when "inches"; 1.0
    else; get_unit_conversion
    end
  end
  
  def self.analyze_multi_face_selection(selection)
    faces_data = []
    selection.each do |entity|
      if entity.is_a?(Sketchup::Face)
        faces_data << { face: entity, matrix: Geom::Transformation.new, source: "direct" }
      elsif entity.is_a?(Sketchup::Group) || entity.is_a?(Sketchup::ComponentInstance)
        entity.definition.entities.each do |sub_entity|
          if sub_entity.is_a?(Sketchup::Face)
            faces_data << { face: sub_entity, matrix: entity.transformation, source: "group/component" }
          end
        end
      end
    end
    faces_data
  end
  
  def self.validate_faces_for_processing(faces_data)
    return false if faces_data.empty?
    valid_faces = faces_data.select { |data| data[:face] && data[:face].valid? }
    valid_faces.length == faces_data.length
  end
  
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
      return [active_entities, context_name]
    else
      return [model.entities, "Model"]
    end
  end
  
  # V003.5 cavity logic preserved
  def self.calculate_cavity_offset_pure_space(original_face, face_matrix, cavity_distance_su, thickness_su)
    original_face_normal = original_face.normal
    original_face_normal = original_face_normal.transform(face_matrix) if face_matrix && face_matrix != Geom::Transformation.new
    
    outward_normal = original_face_normal.clone
    outward_normal.normalize!
    
    total_offset = cavity_distance_su + thickness_su
    
    cavity_offset = outward_normal.clone
    cavity_offset.length = total_offset
    
    { cavity_offset: cavity_offset, original_normal: original_face_normal, outward_normal: outward_normal }
  end
  
  def self.create_virtual_extended_bounds(face, face_matrix, cavity_distance_su, thickness_su, face_index)
    face_bounds = face.bounds
    if face_matrix && face_matrix != Geom::Transformation.new
      min_pt = face_bounds.min.transform(face_matrix)
      max_pt = face_bounds.max.transform(face_matrix)
      face_center = Geom::Point3d.new((min_pt.x + max_pt.x) / 2.0, (min_pt.y + max_pt.y) / 2.0, (min_pt.z + max_pt.z) / 2.0)
    else
      face_center = face_bounds.center
    end
    
    cavity_data = calculate_cavity_offset_pure_space(face, face_matrix, cavity_distance_su, thickness_su)
    cavity_offset = cavity_data[:cavity_offset]
    original_normal = cavity_data[:original_normal]
    outward_normal = cavity_data[:outward_normal]
    
    face_center_with_cavity = face_center.offset(cavity_offset)
    
    { face_center_with_cavity: face_center_with_cavity, original_normal: original_normal, outward_normal: outward_normal, cavity_offset: cavity_offset }
  end
  
  def self.get_face_transformation_matrix_user_logic(face, face_matrix, cavity_distance_su, thickness_su, face_index)
    face_normal = face.normal
    face_normal = face_normal.transform(face_matrix) if face_matrix && face_matrix != Geom::Transformation.new
    
    bounds_data = create_virtual_extended_bounds(face, face_matrix, cavity_distance_su, thickness_su, face_index)
    face_center_with_cavity = bounds_data[:face_center_with_cavity]
    original_normal = bounds_data[:original_normal]
    outward_normal = bounds_data[:outward_normal]
    
    # ALL V003.5 horizontal layout logic preserved
    if @@force_horizontal_layout
      face_normal_abs = Geom::Vector3d.new(face_normal.x.abs, face_normal.y.abs, face_normal.z.abs)
      
      if face_normal_abs.z > 0.8
        x_axis = Geom::Vector3d.new(1, 0, 0)
        y_axis = Geom::Vector3d.new(0, 1, 0)
      elsif face_normal_abs.y > 0.8
        x_axis = Geom::Vector3d.new(1, 0, 0)
        y_axis = Geom::Vector3d.new(0, 0, 1)
      elsif face_normal_abs.x > 0.8
        x_axis = Geom::Vector3d.new(0, 1, 0)
        y_axis = Geom::Vector3d.new(0, 0, 1)
      else
        x_axis = Geom::Vector3d.new(1, 0, 0)
        y_axis = Geom::Vector3d.new(0, 0, 1)
      end
    else
      x_axis = Geom::Vector3d.new(1, 0, 0)
      y_axis = face_normal.cross(x_axis).normalize
    end
    
    face_transform = Geom::Transformation.axes(face_center_with_cavity, x_axis, y_axis, face_normal)
    { transform: face_transform, original_normal: original_normal, outward_normal: outward_normal }
  end
  
  # NEW: Midpoint corner positioning logic
  def self.get_face_local_bounds_with_midpoint_corner_positioning(face, face_matrix, face_transform, cavity_distance_su, avg_length_su, face_index)
    vertices = []
    face.outer_loop.vertices.each do |vertex|
      pt = vertex.position
      pt = pt.transform(face_matrix) if face_matrix && face_matrix != Geom::Transformation.new
      local_pt = pt.transform(face_transform.inverse)
      vertices << local_pt
    end
    
    local_bounds = Geom::BoundingBox.new
    vertices.each { |pt| local_bounds.add(pt) }
    
    unit_conversion = get_effective_unit_conversion
    unit_name = get_effective_unit
    
    puts "[V003.5-MIDPOINT] 🎯 FACE #{face_index + 1} MIDPOINT CORNER POSITIONING:"
    puts "[V003.5-MIDPOINT]   ├─ Original bounds: #{(local_bounds.width/unit_conversion).round(2)} × #{(local_bounds.height/unit_conversion).round(2)} #{unit_name}"
    
    # NEW: Midpoint corner positioning
    if @@preserve_corners && cavity_distance_su > 0.001
      # Calculate short side midpoint offset
      # For clean corner joins, offset by half the average element length
      midpoint_offset = avg_length_su * 0.5
      
      # Extend bounds to allow for midpoint positioning
      extended_bounds = Geom::BoundingBox.new
      extended_bounds.add([
        local_bounds.min.x - midpoint_offset,
        local_bounds.min.y - midpoint_offset,
        local_bounds.min.z
      ])
      extended_bounds.add([
        local_bounds.max.x + midpoint_offset,
        local_bounds.max.y + midpoint_offset,
        local_bounds.max.z
      ])
      
      puts "[V003.5-MIDPOINT]   ├─ Midpoint offset: #{(midpoint_offset/unit_conversion).round(2)}#{unit_name} (half element length)"
      puts "[V003.5-MIDPOINT]   ├─ Extended bounds: #{(extended_bounds.width/unit_conversion).round(2)} × #{(extended_bounds.height/unit_conversion).round(2)} #{unit_name}"
      puts "[V003.5-MIDPOINT]   └─ Logic: Midpoint corner positioning for clean joins"
      
      return extended_bounds
    else
      puts "[V003.5-MIDPOINT]   └─ No corner positioning applied (cavity = 0)"
      return local_bounds
    end
  end
  
  # NEW: Calculate layout start position with midpoint corner alignment
  def self.calculate_start_position_with_midpoint_corners(local_bounds, avg_length_su, avg_height_su, joint_length_su, joint_width_su, face_index)
    layout_width = local_bounds.width
    layout_height = local_bounds.height
    
    elements_x = ((layout_width + joint_length_su) / (avg_length_su + joint_length_su)).ceil + 2
    elements_y = ((layout_height + joint_width_su) / (avg_height_su + joint_width_su)).ceil + 2
    
    total_pattern_width = elements_x * avg_length_su + (elements_x - 1) * joint_length_su
    total_pattern_height = elements_y * avg_height_su + (elements_y - 1) * joint_width_su
    
    # NEW: Midpoint corner alignment
    # Offset the start position by half element length to center the short sides at corners
    midpoint_offset_x = avg_length_su * 0.5
    midpoint_offset_y = avg_height_su * 0.5
    
    case @@layout_start_direction
    when "center"
      center_offset_x = (total_pattern_width - layout_width) / 2.0
      center_offset_y = (total_pattern_height - layout_height) / 2.0
      start_x = local_bounds.min.x - center_offset_x - midpoint_offset_x
      start_y = local_bounds.min.y - center_offset_y - midpoint_offset_y
    else
      start_x = local_bounds.min.x - midpoint_offset_x
      start_y = local_bounds.min.y - midpoint_offset_y
    end
    
    unit_conversion = get_effective_unit_conversion
    unit_name = get_effective_unit
    
    puts "[V003.5-MIDPOINT] 🎯 FACE #{face_index + 1} MIDPOINT START POSITION:"
    puts "[V003.5-MIDPOINT]   ├─ Elements: #{elements_x} × #{elements_y}"
    puts "[V003.5-MIDPOINT]   ├─ Midpoint offset: #{(midpoint_offset_x/unit_conversion).round(2)}, #{(midpoint_offset_y/unit_conversion).round(2)} #{unit_name}"
    puts "[V003.5-MIDPOINT]   ├─ Start position: #{(start_x/unit_conversion).round(2)}, #{(start_y/unit_conversion).round(2)} #{unit_name}"
    puts "[V003.5-MIDPOINT]   └─ Logic: Short side midpoints aligned for clean corner joins"
    
    [start_x, start_y, elements_x, elements_y]
  end
  
  # ALL V003.5 methods preserved
  def self.get_next_value(value_array, current_index, randomize_factor)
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
    [result, current_index]
  end
  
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
  
  def self.get_height_values_with_start_index(height_values, start_index)
    return height_values if height_values.length <= 1 || start_index == 0
    height_values[start_index..-1] + height_values[0...start_index]
  end
  
  def self.create_materials(color_name)
    model = Sketchup.active_model
    materials = model.materials
    base_material = materials[color_name]
    unless base_material
      base_material = materials.add(color_name)
      base_material.color = Sketchup::Color.new(122, 122, 122)
    end
    [base_material]
  end
  
  def self.remove_preview
    if @@preview_group && @@preview_group.valid?
      model = Sketchup.active_model
      model.entities.erase_entities(@@preview_group)
    end
    @@preview_group = nil
  end
  
  def self.create_layout_for_face_user_logic(face_data, main_group, materials, unit_conversion, length_values, height_values, face_index, total_faces, cavity_distance_su)
    face = face_data[:face]
    face_matrix = face_data[:matrix]
    
    thickness_su = @@thickness * unit_conversion
    
    # V003.5 fixes applied
    transform_data = get_face_transformation_matrix_user_logic(face, face_matrix, cavity_distance_su, thickness_su, face_index)
    face_transform = transform_data[:transform]
    original_normal = transform_data[:original_normal]
    
    # Calculate averages for midpoint positioning
    avg_length = length_values.sum / length_values.length
    avg_height = height_values.sum / height_values.length
    avg_length_su = avg_length * unit_conversion
    avg_height_su = avg_height * unit_conversion
    
    # NEW: Use midpoint corner positioning
    local_bounds = get_face_local_bounds_with_midpoint_corner_positioning(face, face_matrix, face_transform, cavity_distance_su, avg_length_su, face_index)
    
    return { elements: 0, trimmed: 0, group: nil } if local_bounds.width < 0.001 || local_bounds.height < 0.001
    
    joint_length_su = @@joint_length * unit_conversion
    joint_width_su = @@joint_width * unit_conversion
    
    # NEW: Use midpoint corner start positioning
    start_x, start_y, elements_x, elements_y = calculate_start_position_with_midpoint_corners(local_bounds, avg_length_su, avg_height_su, joint_length_su, joint_width_su, face_index)
    
    elements_x = [elements_x, 150].min
    elements_y = [elements_y, 150].min
    
    face_group = main_group.entities.add_group
    face_group.name = "Face_#{face_index + 1}_Midpoint_Corners"
    
    element_count = 0
    trimmed_count = 0
    
    srand(12345 + face_index * 100) if @@synchronize_patterns
    
    pos_y = start_y
    length_index = 0
    height_index = 0
    
    for row in 0...elements_y
      break if element_count >= 2000
      
      if height_values.length > 1
        result = get_next_value(height_values, height_index, @@randomize_heights ? 1.0 : 0.0)
        current_height = result[0]
        height_index = result[1]
      else
        current_height = height_values[0]
      end
      current_height_su = current_height * unit_conversion
      
      case @@pattern_type
      when "running_bond"
        base_offset = (row % 2) * (avg_length_su + joint_length_su) * 0.5
        row_offset = @@randomize_lengths ? base_offset + (avg_length_su * (((2.0 * rand()) - 1.0) * 0.3)) : base_offset
      when "stack_bond"
        row_offset = @@randomize_lengths ? avg_length_su * (((2.0 * rand()) - 1.0) * 0.1) : 0.0
      else
        row_offset = (row % 2) * (avg_length_su + joint_length_su) * 0.5
      end
      
      pos_x = start_x + row_offset
      length_index = 0 unless @@randomize_lengths
      
      for col in 0...elements_x
        break if element_count >= 2000
        
        if length_values.length > 1
          result = get_next_value(length_values, length_index, @@randomize_lengths ? 1.0 : 0.0)
          current_length = result[0]
          length_index = result[1]
        else
          current_length = length_values[0]
        end
        current_length_su = current_length * unit_conversion
        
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
        
        intersect_left = [pos_x, local_bounds.min.x].max
        intersect_right = [element_right, local_bounds.max.x].min
        intersect_bottom = [pos_y, local_bounds.min.y].max
        intersect_top = [element_top, local_bounds.max.y].min
        
        if intersect_left < intersect_right && intersect_bottom < intersect_top
          trimmed_width = intersect_right - intersect_left
          trimmed_height = intersect_top - intersect_bottom
          
          if trimmed_width > 0.001 && trimmed_height > 0.001
            local_points = [
              Geom::Point3d.new(intersect_left, intersect_bottom, 0),
              Geom::Point3d.new(intersect_right, intersect_bottom, 0),
              Geom::Point3d.new(intersect_right, intersect_top, 0),
              Geom::Point3d.new(intersect_left, intersect_top, 0)
            ]
            
            world_points = local_points.map { |pt| pt.transform(face_transform) }
            
            begin
              face_element = face_group.entities.add_face(world_points)
              if face_element
                face_element.material = materials.first
                face_element.back_material = materials.first
                
                # V003.5 thickness logic preserved
                if thickness_su > 0.001
                  begin
                    layout_normal = face_element.normal
                    
                    if layout_normal.samedirection?(original_normal)
                      pushpull_distance = -thickness_su
                    else
                      pushpull_distance = thickness_su
                    end
                    
                    face_element.pushpull(pushpull_distance)
                  rescue => e
                    # Skip failed thickness
                  end
                end
                
                element_count += 1
                trimmed_count += 1 if trimmed_width < current_length_su - 0.001 || trimmed_height < current_height_su - 0.001
              end
            rescue => e
              # Skip failed elements
            end
          end
        end
        
        joint_length_variation = joint_length_su
        joint_length_variation *= (1.0 + (((2.0 * rand()) - 1.0) * 0.2)) if @@randomize_lengths
        pos_x += current_length_su + joint_length_variation
      end
      
      joint_width_variation = joint_width_su
      joint_width_variation *= (1.0 + (((2.0 * rand()) - 1.0) * 0.2)) if @@randomize_heights
      pos_y += current_height_su + joint_width_variation
    end
    
    { elements: element_count, trimmed: trimmed_count, group: face_group }
  end
  
  def self.create_multi_face_layout_user_logic(multi_face_position, redo_mode = 0, options = {})
    return 0 unless multi_face_position && multi_face_position.valid?
    
    is_preview = options[:preview] || false
    
    begin
      model = Sketchup.active_model
      active_entities, context_name = get_proper_active_context
      
      if is_preview
        remove_preview
      else
        model.start_operation("CladzFinal V003.5 Midpoint Corner Positioning", true)
        remove_preview
      end
      
      unit_conversion = get_effective_unit_conversion
      unit_name = get_effective_unit
      cavity_distance_su = @@cavity_distance * unit_conversion
      
      length_values = parse_multi_values(@@length.to_s, false)
      height_values = parse_multi_values(@@height.to_s, false)
      
      # Safe defaults
      if length_values.empty?
        case unit_name
        when "mm"; length_values = [800.0, 900.0, 1000.0, 1100.0, 1200.0]
        when "cm"; length_values = [80.0, 90.0, 100.0, 110.0, 120.0]
        when "m"; length_values = [0.8, 0.9, 1.0, 1.1, 1.2]
        else; length_values = [32.0, 36.0, 40.0, 44.0, 48.0]
        end
      end
      
      if height_values.empty?
        case unit_name
        when "mm"; height_values = [450.0, 300.0, 150.0]
        when "cm"; height_values = [45.0, 30.0, 15.0]
        when "m"; height_values = [0.45, 0.3, 0.15]
        else; height_values = [18.0, 12.0, 6.0]
        end
      end
      
      height_values = get_height_values_with_start_index(height_values, @@start_row_height_index)
      
      materials = create_materials(@@color_name)
      
      if is_preview
        main_group = active_entities.add_group
        main_group.name = "CladzFinal V003.5 Midpoint Corners Preview"
        @@preview_group = main_group
      else
        main_group = active_entities.add_group
        main_group.name = "CladzFinal V003.5 Midpoint Corners Layout"
      end
      
      total_elements = 0
      total_trimmed = 0
      face_results = []
      
      (0...multi_face_position.face_count).each do |face_index|
        face_data = multi_face_position.get_face_data(face_index)
        result = create_layout_for_face_user_logic(face_data, main_group, materials, unit_conversion, length_values, height_values, face_index, multi_face_position.face_count, cavity_distance_su)
        face_results << result
        total_elements += result[:elements]
        total_trimmed += result[:trimmed]
      end
      
      if !is_preview
        model.commit_operation
        
        face_summary = face_results.map.with_index do |result, i| 
          "Face #{i+1}: #{result[:elements]} elements"
        end.join("\n")
        
        UI.messagebox("✅ V003.5 MIDPOINT CORNERS Layout completed!\n\n#{multi_face_position.face_count} faces processed\n#{total_elements} total elements created\n#{total_trimmed} elements trimmed\n\n#{face_summary}\n\nNEW FEATURES:\n✅ Midpoint corner positioning for clean joins\n✅ Short side midpoints aligned at corners\n✅ Pure cavity space (#{@@cavity_distance}#{unit_name} + #{@@thickness}#{unit_name} thickness)\n✅ ALL V003.5 features preserved")
      end
      
      return 1
      
    rescue => e
      model.abort_operation if model && !is_preview
      return 0
    end
  end
  
  def self.display_professional_dialog(multi_face_position, redo_mode = 0)
    @@current_multi_face_position = multi_face_position
    unit_name = get_effective_unit
    
    # ALL V003.5 dialog options preserved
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
      @@length, @@height, @@thickness.to_s, @@joint_length.to_s, @@joint_width.to_s, @@cavity_distance.to_s,
      @@pattern_type, @@layout_start_direction, @@start_row_height_index.to_s,
      @@randomize_lengths ? "Yes" : "No", @@randomize_heights ? "Yes" : "No", @@synchronize_patterns ? "Yes" : "No",
      @@force_horizontal_layout ? "Yes" : "No", @@preserve_corners ? "Yes" : "No", @@color_name
    ]
    
    list = ["", "", "", "", "", "", "running_bond|stack_bond|herringbone", "center|top_left|top|top_right|left|right|bottom_left|bottom|bottom_right", "", "Yes|No", "Yes|No", "Yes|No", "Yes|No", "Yes|No", ""]
    
    input = UI.inputbox(prompts, defaults, list, "CladzFinal V003.5 MIDPOINT CORNER POSITIONING")
    return 0 unless input
    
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
    
    create_multi_face_layout_user_logic(multi_face_position, redo_mode, { preview: false })
  end
end

# Menu
if defined?(UI) && UI.respond_to?(:menu)
  UI.menu("Extensions").add_item("CladzFinal V003.5 MIDPOINT CORNER POSITIONING (2024-12-13 18:00)") {
    model = Sketchup.active_model
    selection = model.selection
    
    if selection.empty?
      UI.messagebox("🎯 V003.5 MIDPOINT CORNER POSITIONING\n\nSelect faces to create layout.\n\nNEW FEATURES:\n✅ Midpoint corner positioning for clean joins\n✅ Short side midpoints aligned at corners\n✅ Pure cavity space (cavity + thickness positioning)\n✅ PROPER thickness pushpull preserved\n✅ ALL V003.5 features preserved")
      next
    end
    
    faces_data = BR_CLADZFINAL_V003_5_MIDPOINT.analyze_multi_face_selection(selection)
    
    if faces_data.empty?
      UI.messagebox("No valid faces found.")
      next
    end
    
    unless BR_CLADZFINAL_V003_5_MIDPOINT.validate_faces_for_processing(faces_data)
      UI.messagebox("Selected faces not suitable.")
      next
    end
    
    multi_face_position = CladzFinalMultiFacePosition.new
    faces_data.each { |data| multi_face_position.add_face(data[:face], data[:matrix]) }
    
    BR_CLADZFINAL_V003_5_MIDPOINT.display_professional_dialog(multi_face_position)
  }
end

puts "🎯 CladzFinal V003.5 MIDPOINT CORNER POSITIONING loaded!"
puts "   → NEW: Midpoint corner positioning for clean joins"
puts "   → NEW: Short side midpoints aligned at corners"
puts "   → V003.5: Pure cavity space (cavity + thickness positioning)"
puts "   → V003.5: PROPER thickness pushpull preserved"
puts "   → ALL V003.5 features preserved"
puts ""
puts "🔧 LOADING COMMAND:"
puts "load File.join(Sketchup.find_support_file('Plugins'), 'cladz', 'V003_5_20241213_1800', 'V003_5_MIDPOINT_CORNER_POSITIONING.rb')"