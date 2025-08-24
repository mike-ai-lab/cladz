# CUSTOMIZABLE STONE GENERATOR V6.0
# NEW EXTENSION: User-customizable height patterns in dialog
# Based on SIMPLIFIED OOB STONE GENERATOR V3.0 with TRUE CENTER LAYOUT
# Enhanced with customizable height cycle input

module CustomizableStoneGeneratorV6
  
  VERSION = "6.0"
  
  # Geometry tools (simplified from OOB)
  module StoneGeomTools
    def self.getMeanPoint(verticelist)
      xm = 0.0
      ym = 0.0
      zm = 0.0
      
      verticelist.each do |vertex|
        xm += vertex.position[0]
        ym += vertex.position[1]
        zm += vertex.position[2]
      end
      
      if verticelist.size() > 0
        meanPt = Geom::Point3d.new xm/verticelist.size(), ym/verticelist.size(), zm/verticelist.size()
        return meanPt
      end
    end
    
    def self.getLongestEdge(face)
      oloop = face.outer_loop
      lmax = 0.0
      edgemax = nil
      oloop.edges.each do |edge|
        if edge.length > lmax
          lmax = edge.length
          edgemax = edge
        end
      end
      return edgemax
    end
  end
  
  def self.get_unit_conversion
    unit = Sketchup.active_model.options["UnitsOptions"]["LengthUnit"]
    conversions = [1.0, 12.0, 0.1/2.54, 1.0/2.54, 100.0/2.54]
    return conversions[unit] if unit >= 0 && unit <= 4
    1.0/2.54
  end
  
  # Add face (OOB style but fixed)
  def self.add_stone_face(posx, posy, lengthx, lengthy, matrix, entities)
    points = []
    points[0] = Geom::Point3d.new(posx, posy, 0)
    points[1] = Geom::Point3d.new(posx + lengthx, posy, 0)
    points[2] = Geom::Point3d.new(posx + lengthx, posy + lengthy, 0)
    points[3] = Geom::Point3d.new(posx, posy + lengthy, 0)
    
    pointsT = []
    pointsT[0] = points[0].transform(matrix)
    pointsT[1] = points[1].transform(matrix)
    pointsT[2] = points[2].transform(matrix)
    pointsT[3] = points[3].transform(matrix)
    
    newface = entities.add_face pointsT[0], pointsT[1], pointsT[2], pointsT[3]
    return newface
  end
  
  # Create materials
  def self.create_stone_materials(color_name)
    model = Sketchup.active_model
    materials = model.materials
    
    if materials[color_name]
      return materials[color_name]
    end
    
    # Create stone-like material
    red = 180
    green = 160
    blue = 140
    
    # Parse color if in format "122,250,0"
    splittab = color_name.split(',')
    if splittab.size >= 3
      red = splittab[0].to_i
      green = splittab[1].to_i
      blue = splittab[2].to_i
      color_name = red.to_s + green.to_s + blue.to_s
    end
    
    icolor = Sketchup::Color.new(red, green, blue)
    m = materials.add color_name
    m.color = icolor
    
    return m
  end
  
  # Get next value (OOB multi-value logic)
  def self.get_next_stone_value(value_array, index, random_factor)
    result = 0.0
    
    if random_factor == 0.0  # No random, sequential
      index = 0 if index >= value_array.length
      result = value_array[index].to_f
      index = index + 1
    else  # Random selection
      max = value_array.length
      new_index = index + (rand() * (max - 1) + 1).to_i
      new_index = new_index - max if new_index >= max
      result = value_array[new_index].to_f
      index = new_index
    end
    
    return [result, index]
  end
  
  # Parse custom height pattern from user input
  def self.parse_height_pattern(height_input, unit_conversion)
    # Default pattern if input is empty or invalid
    default_heights = [450, 150, 300]
    
    return default_heights.map { |h| h * unit_conversion } if height_input.nil? || height_input.strip.empty?
    
    begin
      # Parse comma or semicolon separated values
      height_strings = height_input.split(/[,;]/).map(&:strip)
      heights = height_strings.map { |h| h.to_f }
      
      # Filter out invalid values (zero or negative)
      heights = heights.select { |h| h > 0 }
      
      # If no valid heights, use default
      if heights.empty?
        heights = default_heights
      end
      
      # Convert to SketchUp internal units
      return heights.map { |h| h * unit_conversion }
      
    rescue => e
      puts "   Warning: Invalid height pattern '#{height_input}', using default: 450;150;300"
      return default_heights.map { |h| h * unit_conversion }
    end
  end
  
  # Show configuration dialog with customizable height pattern
  def self.show_stone_configuration_dialog
    model = Sketchup.active_model
    selection = model.selection
    
    if selection.empty?
      UI.messagebox("Please select a face to apply the Stone Pattern to!")
      return
    end
    
    # Find first face in selection
    face = nil
    selection.each do |entity|
      if entity.is_a?(Sketchup::Face)
        face = entity
        break
      end
    end
    
    unless face
      UI.messagebox("Please select a face to apply the Stone Pattern to!")
      return
    end
    
    # Get unit name for display
    unit_conversion = get_unit_conversion
    unit_name = case Sketchup.active_model.options["UnitsOptions"]["LengthUnit"]
                when 0 then "inches"
                when 1 then "feet"
                when 2 then "mm"
                when 3 then "cm"
                when 4 then "m"
                else "mm"
                end
    
    # Configuration dialog with customizable height pattern
    prompts = [
      "Layout Position:",
      "Starting From:",
      "Height Pattern (#{unit_name}):",
      "Length Pattern (#{unit_name}):",
      "Remove Small Pieces (<150#{unit_name}):",
      "Thickness (#{unit_name}):",
      "Joint Length (#{unit_name}):",
      "Joint Width (#{unit_name}):",
      "Material Name:"
    ]
    
    defaults = [
      "Above Face",
      "Bottom-Left",
      "450;150;300",
      "800;900;1000;1100;1200",
      "Yes",
      "30",
      "3",
      "3",
      "StonePattern"
    ]
    
    list = [
      "Above Face|Below Face|On Face",
      "Bottom-Left|Bottom-Right|Top-Left|Top-Right|Center",
      "",
      "",
      "Yes|No",
      "",
      "",
      "",
      ""
    ]
    
    input = UI.inputbox(prompts, defaults, list, "🏗️ Customizable Stone Generator V#{VERSION}")
    
    return unless input
    
    # Parse inputs
    layout_position = input[0]
    starting_from = input[1]
    height_pattern_input = input[2]
    length_pattern_input = input[3]
    remove_small_pieces = input[4] == "Yes"
    thickness = input[5].to_f
    joint_length = input[6].to_f
    joint_width = input[7].to_f
    material_name = input[8]
    
    # Generate directly
    generate_stone_pattern(face, layout_position, starting_from, height_pattern_input, length_pattern_input, remove_small_pieces, thickness, joint_length, joint_width, material_name, unit_conversion)
  end
  
  # Parse custom length pattern from user input
  def self.parse_length_pattern(length_input, unit_conversion)
    # Default pattern if input is empty or invalid
    default_lengths = [800, 900, 1000, 1100, 1200]
    
    return default_lengths.map { |l| l * unit_conversion } if length_input.nil? || length_input.strip.empty?
    
    begin
      # Parse comma or semicolon separated values
      length_strings = length_input.split(/[,;]/).map(&:strip)
      lengths = length_strings.map { |l| l.to_f }
      
      # Filter out invalid values (zero or negative)
      lengths = lengths.select { |l| l > 0 }
      
      # If no valid lengths, use default
      if lengths.empty?
        lengths = default_lengths
      end
      
      # Convert to SketchUp internal units
      return lengths.map { |l| l * unit_conversion }
      
    rescue => e
      puts "   Warning: Invalid length pattern '#{length_input}', using default: 800;900;1000;1100;1200"
      return default_lengths.map { |l| l * unit_conversion }
    end
  end
  
  # Generate stone pattern with CUSTOMIZABLE HEIGHT PATTERN
  def self.generate_stone_pattern(face, layout_position, starting_from, height_pattern_input, length_pattern_input, remove_small_pieces, thickness, joint_length, joint_width, material_name, unit_conversion)
    model = Sketchup.active_model
    
    model.start_operation("Customizable Stone Generator V#{VERSION}", true)
    
    begin
      # Parse custom height and length patterns
      height_values_su = parse_height_pattern(height_pattern_input, unit_conversion)
      length_values_su = parse_length_pattern(length_pattern_input, unit_conversion)
      
      # Create height pattern (use all provided heights in sequence)
      height_pattern = height_values_su
      
      thickness_su = thickness * unit_conversion
      joint_length_su = joint_length * unit_conversion
      joint_width_su = joint_width * unit_conversion
      
      # Get face properties
      normal = face.normal
      normal.normalize!
      
      # Get face vertices and bounds
      vertices = face.vertices
      mean_point = StoneGeomTools.getMeanPoint(vertices)
      
      # Calculate face bounds
      min_x = vertices.map { |v| v.position.x }.min
      max_x = vertices.map { |v| v.position.x }.max
      min_y = vertices.map { |v| v.position.y }.min
      max_y = vertices.map { |v| v.position.y }.max
      
      face_width = max_x - min_x
      face_height = max_y - min_y
      
      # Create main group
      main_group = face.parent.entities.add_group
      main_group.name = "Customizable-Stone-Pattern-V#{VERSION}"
      
      # Create coordinate system
      vect_x = Geom::Vector3d.new(1, 0, 0)
      vect_y = Geom::Vector3d.new(0, 1, 0)
      vect_z = normal
      
      # Handle layout position
      if layout_position == "On Face"
        vect_z = Geom::Vector3d.new(0, 0, 0.001)
      elsif layout_position == "Below Face"
        vect_z = normal.reverse
      end
      
      # Create material
      material = create_stone_materials(material_name)
      
      # Log configuration
      unit_name = case unit_conversion
                  when 1.0 then "inches"
                  when 12.0 then "feet"
                  when 0.1/2.54 then "mm"
                  when 1.0/2.54 then "cm"
                  when 100.0/2.54 then "m"
                  else "units"
                  end
      
      puts "🏗️ CUSTOMIZABLE STONE GENERATOR V#{VERSION} - CONFIGURATION:"
      puts "   Layout Position: #{layout_position}"
      puts "   Starting From: #{starting_from}"
      puts "   Remove Small Pieces: #{remove_small_pieces ? 'Yes' : 'No'}"
      puts "   Face Size: #{(face_width/unit_conversion).round(1)} × #{(face_height/unit_conversion).round(1)} #{unit_name}"
      puts "   Thickness: #{thickness} #{unit_name}"
      puts "   Joint Length: #{joint_length} #{unit_name}"
      puts "   Joint Width: #{joint_width} #{unit_name}"
      puts "   Material: #{material_name}"
      
      # DIFFERENT GENERATION LOGIC FOR CENTER vs CORNERS
      created_faces = []
      
      if starting_from == "Center"
        puts "   Generation Mode: CENTER OUTWARD (all directions)"
        created_faces = generate_center_outward_pattern(
          face_width, face_height, min_x, min_y, mean_point.z,
          length_values_su, height_pattern, thickness_su, joint_length_su, joint_width_su,
          material, main_group.entities, vect_x, vect_y, vect_z, unit_conversion
        )
      else
        puts "   Generation Mode: CORNER DIRECTIONAL"
        # Calculate starting position for corners
        start_config = calculate_corner_starting_config(starting_from, face_width, face_height)
        start_x = start_config[:offset][0]
        start_y = start_config[:offset][1]
        x_direction = start_config[:x_dir]
        y_direction = start_config[:y_dir]
        puts "   Generation Direction: X=#{x_direction > 0 ? 'Right' : 'Left'}, Y=#{y_direction > 0 ? 'Up' : 'Down'}"
        
        # Create transformation matrix
        corner_point = Geom::Point3d.new(min_x + start_x, min_y + start_y, mean_point.z)
        mat_corner = Geom::Transformation.new(vect_x, vect_y, vect_z, corner_point)
        
        created_faces = generate_corner_pattern(
          face_width, face_height, x_direction, y_direction,
          length_values_su, height_pattern, thickness_su, joint_length_su, joint_width_su,
          material, main_group.entities, mat_corner, unit_conversion
        )
      end
      
      # Log patterns
      length_pattern_display = length_values_su.map { |v| (v/unit_conversion).round(0) }
      height_pattern_display = height_pattern.map { |h| (h/unit_conversion).round(0) }
      puts "   Length Pattern: #{length_pattern_display.join(';')} #{unit_name} (random)"
      puts "   Height Pattern: #{height_pattern_display.join(';')} #{unit_name} (custom cycle)"
      
      puts "CUSTOMIZABLE STONE GENERATOR V#{VERSION}: Generated #{created_faces.length} stone elements"
      
      # Remove small pieces if requested
      if remove_small_pieces && !created_faces.empty?
        min_size_su = 150.0 * unit_conversion
        created_faces = remove_small_pieces_and_extend(created_faces, min_size_su, unit_conversion)
        puts "CUSTOMIZABLE STONE GENERATOR V#{VERSION}: Final count after small piece removal: #{created_faces.length} stones"
      end
      
      # Extend small row heights to 150mm minimum
      if !created_faces.empty?
        min_row_height_su = 150.0 * unit_conversion
        created_faces = extend_small_row_heights(created_faces, min_row_height_su, unit_conversion)
        puts "CUSTOMIZABLE STONE GENERATOR V#{VERSION}: Applied minimum row height extension"
      end
      
      # Ensure visibility
      main_group.visible = true
      created_faces.each { |f| f.visible = true if f.valid? }
      
      model.commit_operation
      
      # Select the result for visibility
      model.selection.clear
      model.selection.add(main_group)
      
      puts "CUSTOMIZABLE STONE GENERATOR V#{VERSION}: Pattern generation complete - #{created_faces.length} stones created"
      
    rescue => e
      puts "CUSTOMIZABLE STONE GENERATOR V#{VERSION}: Error: #{e.message}"
      puts e.backtrace
      model.abort_operation
    end
  end
  
  # Generate TRUE CENTER OUTWARD pattern
  def self.generate_center_outward_pattern(face_width, face_height, min_x, min_y, z_pos, length_values_su, height_pattern, thickness_su, joint_length_su, joint_width_su, material, entities, vect_x, vect_y, vect_z, unit_conversion)
    created_faces = []
    
    # Calculate center point
    center_x = face_width / 2.0
    center_y = face_height / 2.0
    
    height_index = 0
    
    # Generate center row first
    row_height = height_pattern[height_index % height_pattern.length]
    height_index += 1
    
    # Adjust center row to be centered vertically
    row_start_y = center_y - (row_height / 2.0)
    
    # Generate stones in center row (left and right from center)
    center_row_faces = generate_center_row(
      center_x, row_start_y, row_height, face_width,
      length_values_su, thickness_su, joint_length_su,
      material, entities, min_x, min_y, z_pos, vect_x, vect_y, vect_z, unit_conversion
    )
    created_faces.concat(center_row_faces)
    
    # Generate rows above center
    current_y_up = row_start_y + row_height + joint_width_su
    while current_y_up < face_height
      row_height = height_pattern[height_index % height_pattern.length]
      height_index += 1
      
      if (current_y_up + row_height) > face_height
        row_height = face_height - current_y_up
        if row_height < (10.0 * unit_conversion)
          break
        end
      end
      
      row_faces = generate_center_row(
        center_x, current_y_up, row_height, face_width,
        length_values_su, thickness_su, joint_length_su,
        material, entities, min_x, min_y, z_pos, vect_x, vect_y, vect_z, unit_conversion
      )
      created_faces.concat(row_faces)
      
      current_y_up += row_height + joint_width_su
    end
    
    # Generate rows below center
    height_index = 0  # Reset for symmetry
    current_y_down = row_start_y - joint_width_su
    while current_y_down > 0
      row_height = height_pattern[height_index % height_pattern.length]
      height_index += 1
      
      row_start = current_y_down - row_height
      if row_start < 0
        row_height = current_y_down
        row_start = 0
        if row_height < (10.0 * unit_conversion)
          break
        end
      end
      
      row_faces = generate_center_row(
        center_x, row_start, row_height, face_width,
        length_values_su, thickness_su, joint_length_su,
        material, entities, min_x, min_y, z_pos, vect_x, vect_y, vect_z, unit_conversion
      )
      created_faces.concat(row_faces)
      
      current_y_down = row_start - joint_width_su
    end
    
    return created_faces
  end
  
  # Generate a single row centered horizontally
  def self.generate_center_row(center_x, row_y, row_height, face_width, length_values_su, thickness_su, joint_length_su, material, entities, min_x, min_y, z_pos, vect_x, vect_y, vect_z, unit_conversion)
    row_faces = []
    length_index = 0
    
    # Generate center stone first
    result = get_next_stone_value(length_values_su, length_index, 1.0)
    center_stone_length = result[0]
    length_index = result[1]
    
    center_stone_x = center_x - (center_stone_length / 2.0)
    
    # Create transformation matrix for center stone
    corner_point = Geom::Point3d.new(min_x + center_stone_x, min_y + row_y, z_pos)
    mat_corner = Geom::Transformation.new(vect_x, vect_y, vect_z, corner_point)
    
    # Create center stone
    center_face = add_stone_face(0, 0, center_stone_length, row_height, mat_corner, entities)
    if center_face
      center_face.material = material
      center_face.back_material = material
      row_faces << center_face
      
      if thickness_su > 0.001
        begin
          center_face.pushpull(thickness_su)
        rescue => e
          # Silent error handling
        end
      end
    end
    
    # Generate stones to the right of center
    current_x_right = center_stone_x + center_stone_length + joint_length_su
    while current_x_right < face_width
      result = get_next_stone_value(length_values_su, length_index, 1.0)
      stone_length = result[0]
      length_index = result[1]
      
      if (current_x_right + stone_length) > face_width
        stone_length = face_width - current_x_right
        if stone_length < (10.0 * unit_conversion)
          break
        end
      end
      
      corner_point = Geom::Point3d.new(min_x + current_x_right, min_y + row_y, z_pos)
      mat_corner = Geom::Transformation.new(vect_x, vect_y, vect_z, corner_point)
      
      stone_face = add_stone_face(0, 0, stone_length, row_height, mat_corner, entities)
      if stone_face
        stone_face.material = material
        stone_face.back_material = material
        row_faces << stone_face
        
        if thickness_su > 0.001
          begin
            stone_face.pushpull(thickness_su)
          rescue => e
            # Silent error handling
          end
        end
      end
      
      current_x_right += stone_length + joint_length_su
    end
    
    # Generate stones to the left of center
    current_x_left = center_stone_x - joint_length_su
    while current_x_left > 0
      result = get_next_stone_value(length_values_su, length_index, 1.0)
      stone_length = result[0]
      length_index = result[1]
      
      stone_start = current_x_left - stone_length
      if stone_start < 0
        stone_length = current_x_left
        stone_start = 0
        if stone_length < (10.0 * unit_conversion)
          break
        end
      end
      
      corner_point = Geom::Point3d.new(min_x + stone_start, min_y + row_y, z_pos)
      mat_corner = Geom::Transformation.new(vect_x, vect_y, vect_z, corner_point)
      
      stone_face = add_stone_face(0, 0, stone_length, row_height, mat_corner, entities)
      if stone_face
        stone_face.material = material
        stone_face.back_material = material
        row_faces << stone_face
        
        if thickness_su > 0.001
          begin
            stone_face.pushpull(thickness_su)
          rescue => e
            # Silent error handling
          end
        end
      end
      
      current_x_left = stone_start - joint_length_su
    end
    
    return row_faces
  end
  
  # Generate corner pattern (original logic)
  def self.generate_corner_pattern(face_width, face_height, x_direction, y_direction, length_values_su, height_pattern, thickness_su, joint_length_su, joint_width_su, material, entities, mat_corner, unit_conversion)
    created_faces = []
    
    pos_x = 0.0
    pos_y = 0.0
    height_index = 0
    length_index = 0
    
    # Generate rows
    while (y_direction > 0 ? pos_y < face_height : pos_y > -face_height)
      
      # Get current height
      current_height = height_pattern[height_index % height_pattern.length]
      height_index += 1
      
      # Check Y bounds
      if y_direction > 0
        if (pos_y + current_height) > face_height
          current_height = face_height - pos_y
          if current_height < (10.0 * unit_conversion)
            break
          end
        end
      else
        if (pos_y - current_height) < -face_height
          current_height = face_height + pos_y
          if current_height < (10.0 * unit_conversion)
            break
          end
        end
      end
      
      # Generate elements in row
      row_pos_x = 0.0
      row_length_index = length_index
      
      while (x_direction > 0 ? row_pos_x < face_width : row_pos_x > -face_width)
        
        # Get next length (random)
        result = get_next_stone_value(length_values_su, row_length_index, 1.0)
        current_length = result[0]
        row_length_index = result[1]
        
        # Check X bounds
        if x_direction > 0
          if (row_pos_x + current_length) > face_width
            current_length = face_width - row_pos_x
            if current_length < (10.0 * unit_conversion)
              break
            end
          end
        else
          if (row_pos_x - current_length) < -face_width
            current_length = face_width + row_pos_x
            if current_length < (10.0 * unit_conversion)
              break
            end
          end
        end
        
        # Calculate element position
        element_x = x_direction > 0 ? row_pos_x : row_pos_x - current_length
        element_y = y_direction > 0 ? pos_y : pos_y - current_height
        
        # Create stone element
        new_face = add_stone_face(element_x, element_y, current_length, current_height, mat_corner, entities)
        
        if new_face
          new_face.material = material
          new_face.back_material = material
          created_faces << new_face
          
          # Add thickness
          if thickness_su > 0.001
            begin
              new_face.pushpull(thickness_su)
            rescue => e
              # Silent error handling
            end
          end
        end
        
        row_pos_x += (current_length + joint_length_su) * x_direction
        
        if (x_direction > 0 && row_pos_x >= face_width) || (x_direction < 0 && row_pos_x <= -face_width)
          break
        end
      end
      
      # Update for next row
      length_index = row_length_index
      pos_y += (current_height + joint_width_su) * y_direction
      
      if (y_direction > 0 && pos_y >= face_height) || (y_direction < 0 && pos_y <= -face_height)
        break
      end
    end
    
    return created_faces
  end
  
  # Calculate corner starting configuration
  def self.calculate_corner_starting_config(starting_from, face_width, face_height)
    case starting_from
    when "Bottom-Left"
      return { offset: [0.0, 0.0], x_dir: 1, y_dir: 1 }
    when "Bottom-Right"
      return { offset: [face_width, 0.0], x_dir: -1, y_dir: 1 }
    when "Top-Left"
      return { offset: [0.0, face_height], x_dir: 1, y_dir: -1 }
    when "Top-Right"
      return { offset: [face_width, face_height], x_dir: -1, y_dir: -1 }
    else
      return { offset: [0.0, 0.0], x_dir: 1, y_dir: 1 }
    end
  end
  
  # Extend small row heights to minimum 150mm
  def self.extend_small_row_heights(created_faces, min_row_height_su, unit_conversion)
    return created_faces unless created_faces && !created_faces.empty?
    
    extended_count = 0
    
    # Group faces by rows (similar Y positions)
    tolerance = 10.0 * unit_conversion
    rows = []
    
    created_faces.each do |face|
      next unless face && face.valid?
      
      bounds = face.bounds
      face_y = bounds.min.y
      
      # Find existing row or create new one
      row_found = false
      rows.each do |row|
        if (face_y - row[:y]).abs < tolerance
          row[:faces] << face
          row_found = true
          break
        end
      end
      
      unless row_found
        rows << { y: face_y, faces: [face] }
      end
    end
    
    # Process each row
    rows.each do |row|
      next if row[:faces].empty?
      
      # Check row height
      first_face = row[:faces].first
      next unless first_face && first_face.valid?
      
      bounds = first_face.bounds
      current_height = bounds.max.y - bounds.min.y
      
      # If row height is less than minimum, extend it to minimum
      if current_height < min_row_height_su
        row[:faces].each do |face|
          next unless face && face.valid?
          
          begin
            face_bounds = face.bounds
            face_width = face_bounds.max.x - face_bounds.min.x
            
            # Get material and thickness
            material = face.material
            back_material = face.back_material
            
            # Check if face has thickness
            has_thickness = false
            thickness_value = 0.0
            
            if face.parent.is_a?(Sketchup::Group)
              group_bounds = face.parent.bounds
              thickness_value = group_bounds.max.z - group_bounds.min.z
              has_thickness = thickness_value > 0.001
            end
            
            # Remove original face
            entities = face.parent.entities
            entities.erase_entities(face)
            
            # Create extended face with minimum height (150mm)
            points = [
              Geom::Point3d.new(face_bounds.min.x, face_bounds.min.y, face_bounds.min.z),
              Geom::Point3d.new(face_bounds.min.x + face_width, face_bounds.min.y, face_bounds.min.z),
              Geom::Point3d.new(face_bounds.min.x + face_width, face_bounds.min.y + min_row_height_su, face_bounds.min.z),
              Geom::Point3d.new(face_bounds.min.x, face_bounds.min.y + min_row_height_su, face_bounds.min.z)
            ]
            
            new_face = entities.add_face(points)
            
            if new_face
              new_face.material = material
              new_face.back_material = back_material
              
              # Add thickness if original had it
              if has_thickness && thickness_value > 0.001
                begin
                  new_face.pushpull(thickness_value)
                rescue => e
                  # Silent error handling
                end
              end
              
              # Update the face in the array
              face_index = row[:faces].index(face)
              row[:faces][face_index] = new_face if face_index
              
              extended_count += 1
            end
            
          rescue => e
            puts "   Warning: Could not extend row height: #{e.message}"
          end
        end
      end
    end
    
    if extended_count > 0
      puts "   Row Height Extension: Extended #{extended_count} stones to minimum height (150#{unit_conversion == 0.1/2.54 ? 'mm' : 'units'})"
    end
    
    # Return updated faces list
    updated_faces = []
    rows.each { |row| updated_faces.concat(row[:faces]) }
    updated_faces.compact
  end
  
  # Remove small pieces and extend previous stones
  def self.remove_small_pieces_and_extend(created_faces, min_size_su, unit_conversion)
    return created_faces unless created_faces && !created_faces.empty?
    
    removed_count = 0
    extended_count = 0
    
    # Group faces by rows (similar Y positions)
    tolerance = 10.0 * unit_conversion
    rows = []
    
    created_faces.each do |face|
      next unless face && face.valid?
      
      bounds = face.bounds
      face_y = bounds.min.y
      
      # Find existing row or create new one
      row_found = false
      rows.each do |row|
        if (face_y - row[:y]).abs < tolerance
          row[:faces] << face
          row_found = true
          break
        end
      end
      
      unless row_found
        rows << { y: face_y, faces: [face] }
      end
    end
    
    # Process each row
    rows.each do |row|
      # Sort faces by X position
      row[:faces].sort! { |a, b| a.bounds.min.x <=> b.bounds.min.x }
      
      # Check for small pieces and extend previous ones
      faces_to_remove = []
      
      row[:faces].each_with_index do |face, index|
        next unless face && face.valid?
        
        bounds = face.bounds
        face_width = bounds.max.x - bounds.min.x
        
        # If this piece is too small
        if face_width < min_size_su && index > 0
          previous_face = row[:faces][index - 1]
          
          if previous_face && previous_face.valid?
            begin
              # Get dimensions
              prev_bounds = previous_face.bounds
              small_bounds = bounds
              
              # Calculate new width (previous + small + gap)
              new_width = (small_bounds.max.x - prev_bounds.min.x)
              height = prev_bounds.max.y - prev_bounds.min.y
              
              # Get material and thickness
              material = previous_face.material
              back_material = previous_face.back_material
              
              # Check if face has thickness
              has_thickness = false
              thickness_value = 0.0
              
              if previous_face.parent.is_a?(Sketchup::Group)
                group_bounds = previous_face.parent.bounds
                thickness_value = group_bounds.max.z - group_bounds.min.z
                has_thickness = thickness_value > 0.001
              end
              
              # Remove both faces
              entities = previous_face.parent.entities
              entities.erase_entities([previous_face, face])
              
              # Create extended face
              points = [
                Geom::Point3d.new(prev_bounds.min.x, prev_bounds.min.y, prev_bounds.min.z),
                Geom::Point3d.new(prev_bounds.min.x + new_width, prev_bounds.min.y, prev_bounds.min.z),
                Geom::Point3d.new(prev_bounds.min.x + new_width, prev_bounds.max.y, prev_bounds.min.z),
                Geom::Point3d.new(prev_bounds.min.x, prev_bounds.max.y, prev_bounds.min.z)
              ]
              
              new_face = entities.add_face(points)
              
              if new_face
                new_face.material = material
                new_face.back_material = back_material
                
                # Add thickness if original had it
                if has_thickness && thickness_value > 0.001
                  begin
                    new_face.pushpull(thickness_value)
                  rescue => e
                    # Silent error handling
                  end
                end
                
                # Update the row array
                row[:faces][index - 1] = new_face
                faces_to_remove << index
                
                extended_count += 1
              end
              
              removed_count += 1
              
            rescue => e
              puts "   Warning: Could not extend stone to remove small piece: #{e.message}"
            end
          end
        end
      end
      
      # Remove processed small faces from the row array
      faces_to_remove.reverse.each { |i| row[:faces].delete_at(i) }
    end
    
    if removed_count > 0
      puts "   Small Piece Removal: Removed #{removed_count} small pieces, extended #{extended_count} stones"
    end
    
    # Return updated faces list
    updated_faces = []
    rows.each { |row| updated_faces.concat(row[:faces]) }
    updated_faces.compact
  end
  
end

# Add NEW menu item for V6 Customizable Stone Generator
unless file_loaded?(__FILE__)
  extensions_menu = UI.menu("Extensions")
  extensions_menu.add_item("🎛️ Customizable Stone Generator V#{CustomizableStoneGeneratorV6::VERSION}") { CustomizableStoneGeneratorV6.show_stone_configuration_dialog }
  file_loaded(__FILE__)
end

puts "🎛️ CUSTOMIZABLE STONE GENERATOR V#{CustomizableStoneGeneratorV6::VERSION} LOADED"
puts "   NEW EXTENSION: User-customizable height and length patterns"
puts "   Default Heights: 450;150;300 (fully customizable in dialog)"
puts "   Default Lengths: 800;900;1000;1100;1200 (fully customizable in dialog)"
puts "   Input Format: Semicolon or comma separated values (e.g., '450;150;300' or '450,150,300')"
puts "   Features: TRUE CENTER LAYOUT + Corner modes + Custom patterns"
puts "   Based on: SIMPLIFIED OOB STONE GENERATOR V3.0 with enhanced customization"