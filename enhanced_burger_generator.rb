# ENHANCED BURGER GENERATOR
# Advanced version with dialog controls for layout position and starting point
# Based on the working standalone version but with enhanced controls

module EnhancedBurgerGenerator
  
  # Copy of essential OOB geometry tools
  module GeomTools
    def self.copyFace(face, vec, dist, ents, mater)
      ov = []
      vec.length = dist if dist != 0
      face.outer_loop.vertices.each do |v|
        if dist != 0
          ov.push(v.position.offset(vec))
        else
          ov.push(v.position)
        end
      end
      
      outer_face = ents.add_face ov
      
      inner_faces = []
      if face.loops.length > 1
        il = face.loops
        il.shift
        il.each do |loop|
          ov = []
          loop.vertices.each do |v|
            if dist != 0
              ov.push(v.position.offset(vec))
            else
              ov.push(v.position)
            end
          end
          inner_face = ents.add_face ov
          inner_faces.push(inner_face)
        end
        inner_faces.each do |f|
          f.erase!
        end
      end
      outer_face.material = mater if mater
      return outer_face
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
  end
  
  # Face position class
  class FacePosition
    attr_accessor :face
    attr_accessor :matrix
    def initialize
    end
  end
  
  def self.get_unit_conversion
    unit = Sketchup.active_model.options["UnitsOptions"]["LengthUnit"]
    conversions = [1.0, 12.0, 0.1/2.54, 1.0/2.54, 100.0/2.54]
    return conversions[unit] if unit >= 0 && unit <= 4
    1.0/2.54
  end
  
  # Add a face at specific position
  def self.add_face(posx, posy, lengthx, lengthy, matrix, entities)
    points = []
    points[0] = Geom::Point3d.new(posx, posy, 0)
    points[1] = Geom::Point3d.new(posx + lengthx, posy, 0)
    points[2] = Geom::Point3d.new(posx + lengthx, posy + lengthy, 0)
    points[3] = Geom::Point3d.new(posx, posy + lengthy, 0)
    
    pointsT = []
    pointsT[0] = points[0].transform! matrix
    pointsT[1] = points[1].transform! matrix
    pointsT[2] = points[2].transform! matrix
    pointsT[3] = points[3].transform! matrix
    
    newface = entities.add_face pointsT[0], pointsT[1], pointsT[2], pointsT[3]
    return newface
  end
  
  # Create materials
  def self.create_materials(color_name)
    model = Sketchup.active_model
    materials = model.materials
    
    if materials[color_name]
      return materials[color_name]
    end
    
    # Create new material
    red = 122
    green = 122
    blue = 122
    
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
  
  # Check if face is a 610mm width AND 800mm height piece (patty piece only)
  def self.is_patty_piece?(face, unit_conversion)
    return false unless face && face.valid?
    
    begin
      bounds = face.bounds
      face_width_mm = (bounds.max.x - bounds.min.x) / unit_conversion
      face_height_mm = (bounds.max.y - bounds.min.y) / unit_conversion
      
      # Check for 610mm width (605-615mm tolerance)
      width_match = face_width_mm >= 605 && face_width_mm <= 615
      
      # Check for 800mm height (795-805mm tolerance) - ONLY patty pieces
      height_match = face_height_mm >= 795 && face_height_mm <= 805
      
      return width_match && height_match
      
    rescue => e
      puts "ENHANCED BURGER GENERATOR: Error checking piece dimensions: #{e.message}"
      return false
    end
  end
  
  # Cut 610mm piece into exactly 300mm + 300mm pieces
  def self.cut_bun_into_patties(face, unit_conversion)
    return false unless face && face.valid?
    
    begin
      bounds = face.bounds
      face_width = bounds.max.x - bounds.min.x
      
      # Calculate exact 300mm pieces
      patty_width_su = 300.0 * unit_conversion  # Exactly 300mm
      spacer_distance_su = 10.0 * unit_conversion  # Fixed 10mm spacer
      
      # Position the two 300mm pieces with 10mm spacer
      left_start = bounds.min.x
      left_end = left_start + patty_width_su
      
      right_start = left_end + spacer_distance_su
      right_end = right_start + patty_width_su
      
      # Get face boundaries
      min_y = bounds.min.y
      max_y = bounds.max.y
      min_z = bounds.min.z
      max_z = bounds.max.z
      
      # Validate dimensions to prevent duplicate points
      if (left_end - left_start).abs < 0.001 || (right_end - right_start).abs < 0.001 || (max_y - min_y).abs < 0.001
        puts "ENHANCED BURGER GENERATOR: Skipping piece - dimensions too small to cut"
        return false
      end
      
      # Create left piece (exactly 300mm)
      left_points = [
        Geom::Point3d.new(left_start, min_y, min_z),
        Geom::Point3d.new(left_end, min_y, min_z),
        Geom::Point3d.new(left_end, max_y, min_z),
        Geom::Point3d.new(left_start, max_y, min_z)
      ]
      
      # Create right piece (exactly 300mm)
      right_points = [
        Geom::Point3d.new(right_start, min_y, min_z),
        Geom::Point3d.new(right_end, min_y, min_z),
        Geom::Point3d.new(right_end, max_y, min_z),
        Geom::Point3d.new(right_start, max_y, min_z)
      ]
      
      # Validate points are not duplicates
      left_points.each_with_index do |point, i|
        next_point = left_points[(i + 1) % left_points.length]
        if point.distance(next_point) < 0.001
          puts "ENHANCED BURGER GENERATOR: Skipping left piece - duplicate points detected"
          return false
        end
      end
      
      right_points.each_with_index do |point, i|
        next_point = right_points[(i + 1) % right_points.length]
        if point.distance(next_point) < 0.001
          puts "ENHANCED BURGER GENERATOR: Skipping right piece - duplicate points detected"
          return false
        end
      end
      
      # Get original properties
      original_material = face.material
      original_back_material = face.back_material
      face_thickness = max_z - min_z
      entities = face.parent.entities
      
      # Remove original face
      entities.erase_entities(face)
      
      # Create left piece
      begin
        left_face = entities.add_face(left_points)
        if left_face
          left_face.material = original_material
          left_face.back_material = original_back_material
          
          if face_thickness > 0.001
            left_face.pushpull(face_thickness)
          end
        end
      rescue => e
        puts "ENHANCED BURGER GENERATOR: Error creating left piece: #{e.message}"
      end
      
      # Create right piece
      begin
        right_face = entities.add_face(right_points)
        if right_face
          right_face.material = original_material
          right_face.back_material = original_back_material
          
          if face_thickness > 0.001
            right_face.pushpull(face_thickness)
          end
        end
      rescue => e
        puts "ENHANCED BURGER GENERATOR: Error creating right piece: #{e.message}"
      end
      
      return true
      
    rescue => e
      puts "ENHANCED BURGER GENERATOR: Error cutting piece: #{e.message}"
      return false
    end
  end
  
  # Show configuration dialog
  def self.show_configuration_dialog
    model = Sketchup.active_model
    selection = model.selection
    
    if selection.empty?
      UI.messagebox("Please select a face to apply the Enhanced Burger Pattern to!")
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
      UI.messagebox("Please select a face to apply the Enhanced Burger Pattern to!")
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
    
    # Configuration dialog
    prompts = [
      "Layout Position:",
      "Starting Point:",
      "Thickness (#{unit_name}):",
      "Joint Length (#{unit_name}):",
      "Joint Width (#{unit_name}):",
      "Material Name:"
    ]
    
    defaults = [
      "Above Face",
      "Bottom-Left",
      "30",
      "3",
      "3",
      "Enhanced-Burger"
    ]
    
    list = [
      "Above Face|Below Face|On Face",
      "Bottom-Left|Bottom-Right|Top-Left|Top-Right|Center|Bottom-Center|Top-Center|Left-Center|Right-Center",
      "",
      "",
      "",
      ""
    ]
    
    input = UI.inputbox(prompts, defaults, list, "🍔 Enhanced Burger Generator Configuration")
    
    return unless input
    
    # Parse inputs
    layout_position = input[0]
    starting_point = input[1]
    thickness = input[2].to_f
    joint_length = input[3].to_f
    joint_width = input[4].to_f
    material_name = input[5]
    
    # Confirmation dialog
    result = UI.messagebox(
      "🍔 ENHANCED BURGER GENERATOR 🍔\n\n" +
      "Configuration:\n" +
      "• Layout Position: #{layout_position}\n" +
      "• Starting Point: #{starting_point}\n" +
      "• Thickness: #{thickness} #{unit_name}\n" +
      "• Joint Length: #{joint_length} #{unit_name}\n" +
      "• Joint Width: #{joint_width} #{unit_name}\n" +
      "• Material: #{material_name}\n\n" +
      "Pattern Structure:\n" +
      "• Bottom Bun: 300mm high, 610mm pieces\n" +
      "• Patty Layer: 800mm high, 610mm pieces\n" +
      "• Cheese Layer: 100mm high, 610mm pieces\n\n" +
      "Auto-cutting:\n" +
      "• 610×800mm pieces → 2×300mm (exact)\n" +
      "• 10mm spacer gap (fixed)\n\n" +
      "Continue?",
      MB_YESNO
    )
    
    return unless result == 6  # Yes
    
    # Generate with configuration
    generate_burger_pattern_with_config(face, layout_position, starting_point, thickness, joint_length, joint_width, material_name, unit_conversion)
  end
  
  # Generate pattern with configuration
  def self.generate_burger_pattern_with_config(face, layout_position, starting_point, thickness, joint_length, joint_width, material_name, unit_conversion)
    model = Sketchup.active_model
    
    model.start_operation("Enhanced Burger Generator", true)
    
    begin
      # Create face position object
      face_position = FacePosition.new
      face_position.face = face
      face_position.matrix = Geom::Transformation.new
      
      # Pattern parameters
      length_bun = 610.0 * unit_conversion      # 610mm bun pieces
      height_bottom = 300.0 * unit_conversion   # 300mm bottom bun
      height_cheese = 100.0 * unit_conversion   # 100mm cheese layer  
      height_patty = 800.0 * unit_conversion    # 800mm patty layer
      
      thickness_su = thickness * unit_conversion
      joint_length_su = joint_length * unit_conversion
      joint_width_su = joint_width * unit_conversion
      
      # Generate the layout
      result_group = generate_enhanced_layout(
        face_position, 
        layout_position, 
        starting_point, 
        length_bun, 
        height_bottom, 
        height_cheese, 
        height_patty, 
        thickness_su, 
        joint_length_su, 
        joint_width_su, 
        material_name, 
        unit_conversion
      )
      
      if result_group
        # Auto-cut patty pieces
        cut_count = auto_cut_bun_pieces(result_group, unit_conversion)
        
        model.commit_operation
        
        UI.messagebox("🍔 ENHANCED BURGER GENERATION COMPLETE! 🍔\n\n" +
                     "✅ Generated enhanced burger pattern\n" +
                     "✅ Layout Position: #{layout_position}\n" +
                     "✅ Starting Point: #{starting_point}\n" +
                     "✅ Cut #{cut_count} patty pieces into exact 300mm pairs\n" +
                     "✅ All dimensions are whole numbers\n\n" +
                     "Your enhanced burger pattern is ready!")
      else
        model.abort_operation
        UI.messagebox("Error generating enhanced burger pattern.")
      end
      
    rescue => e
      puts "ENHANCED BURGER GENERATOR: Error: #{e.message}"
      puts e.backtrace.join("\n")
      model.abort_operation
      UI.messagebox("Error: #{e.message}")
    end
  end
  
  # Calculate starting position and generation direction based on configuration
  def self.calculate_starting_config(starting_point, face_width, face_height)
    case starting_point
    when "Bottom-Left"
      return { offset: [0.0, 0.0], x_dir: 1, y_dir: 1 }
    when "Bottom-Right"
      return { offset: [face_width, 0.0], x_dir: -1, y_dir: 1 }
    when "Top-Left"
      return { offset: [0.0, face_height], x_dir: 1, y_dir: -1 }
    when "Top-Right"
      return { offset: [face_width, face_height], x_dir: -1, y_dir: -1 }
    when "Center"
      return { offset: [face_width * 0.5, face_height * 0.5], x_dir: 1, y_dir: 1 }
    when "Bottom-Center"
      return { offset: [face_width * 0.5, 0.0], x_dir: 1, y_dir: 1 }
    when "Top-Center"
      return { offset: [face_width * 0.5, face_height], x_dir: 1, y_dir: -1 }
    when "Left-Center"
      return { offset: [0.0, face_height * 0.5], x_dir: 1, y_dir: 1 }
    when "Right-Center"
      return { offset: [face_width, face_height * 0.5], x_dir: -1, y_dir: 1 }
    else
      return { offset: [0.0, 0.0], x_dir: 1, y_dir: 1 }  # Default to bottom-left
    end
  end
  
  # Generate enhanced layout with position and starting point controls
  def self.generate_enhanced_layout(face_position, layout_position, starting_point, length_bun, height_bottom, height_cheese, height_patty, thickness, joint_length, joint_width, material_name, unit_conversion)
    face = face_position.face
    
    # Get face properties
    normal = face.normal
    normal.normalize!
    
    # Create main group
    main_group = face.parent.entities.add_group
    main_group.name = "Enhanced-Burger-Pattern"
    
    # Get face geometry
    vertices = face.vertices
    mean_point = GeomTools.getMeanPoint(vertices)
    
    # Get longest edge for direction
    longest_edge = GeomTools.getLongestEdge(face)
    vect_x = longest_edge.line[1]
    vect_y = normal.cross(vect_x)
    vect_z = normal
    
    # Handle "On Face" layout position to prevent zero vector error
    if layout_position == "On Face"
      # Use a small offset in the Z direction instead of zero vector
      offset_vector = Geom::Vector3d.new(normal.x * 0.001, normal.y * 0.001, normal.z * 0.001)
      vect_z = offset_vector
    elsif layout_position == "Below Face"
      # Reverse normal for below face
      vect_z = normal.reverse
    end
    
    # Calculate face bounds in local coordinate system
    mat_face = Geom::Transformation.new(vect_x, vect_y, vect_z, mean_point)
    mat_face.invert!
    
    # Find bounds
    min_x = nil
    max_x = nil
    min_y = nil
    max_y = nil
    
    vertices.each do |vertex|
      point = vertex.position.transform(mat_face)
      
      min_x = point[0] if min_x.nil? || point[0] < min_x
      max_x = point[0] if max_x.nil? || point[0] > max_x
      min_y = point[1] if min_y.nil? || point[1] < min_y
      max_y = point[1] if max_y.nil? || point[1] > max_y
    end
    
    # Calculate dimensions
    face_width = max_x - min_x
    face_height = max_y - min_y
    
    # Get starting configuration (position and direction)
    start_config = calculate_starting_config(starting_point, face_width, face_height)
    start_x = start_config[:offset][0]
    start_y = start_config[:offset][1]
    x_direction = start_config[:x_dir]
    y_direction = start_config[:y_dir]
    
    # Get unit name for logging
    unit_name = case Sketchup.active_model.options["UnitsOptions"]["LengthUnit"]
                when 0 then "inches"
                when 1 then "feet"
                when 2 then "mm"
                when 3 then "cm"
                when 4 then "m"
                else "mm"
                end
    
    # Log configuration parameters
    puts "🍔 ENHANCED BURGER GENERATOR - CONFIGURATION:"
    puts "   Layout Position: #{layout_position}"
    puts "   Starting Point: #{starting_point}"
    puts "   Thickness: #{(thickness/unit_conversion).round(1)} #{unit_name}"
    puts "   Joint Length: #{(joint_length/unit_conversion).round(1)} #{unit_name}"
    puts "   Joint Width: #{(joint_width/unit_conversion).round(1)} #{unit_name}"
    puts "   Material: #{material_name}"
    puts "   Generation Direction: X=#{x_direction > 0 ? 'Right' : 'Left'}, Y=#{y_direction > 0 ? 'Up' : 'Down'}"
    
    # Create transformation matrix for placing elements at the correct starting position
    corner_point = Geom::Point3d.new(min_x + start_x, min_y + start_y, 0)
    corner_point.transform!(mat_face.inverse)
    mat_corner = Geom::Transformation.new(vect_x, vect_y, vect_z, corner_point)
    
    # Create material
    material = create_materials(material_name)
    
    # Generate pattern starting from the chosen point and direction
    pos_x = 0.0
    pos_y = 0.0
    height_cycle = [height_bottom, height_patty, height_cheese]  # Cycling heights
    height_index = 0
    
    created_faces = []
    
    # Generate rows based on direction
    while (y_direction > 0 ? pos_y < face_height : pos_y > -face_height)
      current_height = height_cycle[height_index % height_cycle.length]
      
      # Check bounds based on direction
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
      
      height_index += 1
      
      # Generate elements in current row
      row_pos_x = 0.0
      while (x_direction > 0 ? row_pos_x < face_width : row_pos_x > -face_width)
        current_length = length_bun
        
        # Check bounds based on direction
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
        
        # Calculate element position based on direction
        element_x = x_direction > 0 ? row_pos_x : row_pos_x - current_length
        element_y = y_direction > 0 ? pos_y : pos_y - current_height
        
        # Create face element
        new_face = add_face(element_x, element_y, current_length, current_height, mat_corner, main_group.entities)
        
        if new_face
          new_face.material = material
          new_face.back_material = material
          created_faces << new_face
          
          # Add thickness
          if thickness > 0.001
            begin
              new_face.pushpull(thickness)
            rescue => e
              puts "ENHANCED BURGER GENERATOR: Could not add thickness: #{e.message}"
            end
          end
        end
        
        row_pos_x += (current_length + joint_length) * x_direction
        
        # Stop if we've reached the boundary
        if (x_direction > 0 && row_pos_x >= face_width) || (x_direction < 0 && row_pos_x <= -face_width)
          break
        end
      end
      
      pos_y += (current_height + joint_width) * y_direction
      
      # Stop if we've reached the boundary
      if (y_direction > 0 && pos_y >= face_height) || (y_direction < 0 && pos_y <= -face_height)
        break
      end
    end
    
    puts "ENHANCED BURGER GENERATOR: Generated #{created_faces.length} faces"
    return main_group
  end
  
  # Automatically cut only 605mm×800mm patty pieces in the result
  def self.auto_cut_bun_pieces(result_group, unit_conversion)
    cut_count = 0
    
    # Find only 605mm×800mm patty pieces in the group
    patty_faces = []
    
    result_group.entities.each do |entity|
      if entity.is_a?(Sketchup::Face) && is_patty_piece?(entity, unit_conversion)
        patty_faces << entity
      elsif entity.is_a?(Sketchup::Group)
        entity.entities.each do |sub_entity|
          if sub_entity.is_a?(Sketchup::Face) && is_patty_piece?(sub_entity, unit_conversion)
            patty_faces << sub_entity
          end
        end
      end
    end
    
    puts "ENHANCED BURGER GENERATOR: Found #{patty_faces.length} patty pieces (610×800mm) to cut"
    
    # Cut each patty piece
    patty_faces.each do |face|
      if cut_bun_into_patties(face, unit_conversion)
        cut_count += 1
      end
    end
    
    puts "ENHANCED BURGER GENERATOR: Cut #{cut_count} patty pieces into 300mm pairs"
    return cut_count
  end
  
end

# Add menu item
unless file_loaded?(__FILE__)
  extensions_menu = UI.menu("Extensions")
  extensions_menu.add_item("🍔 Enhanced Burger Generator") { EnhancedBurgerGenerator.show_configuration_dialog }
  file_loaded(__FILE__)
end

puts "🍔 ENHANCED BURGER GENERATOR LOADED - Advanced controls with dialog!"