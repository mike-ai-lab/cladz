# STANDALONE BURGER GENERATOR
# Extracts OOB layout logic + auto-cuts 610mm pieces into exact 300mm pairs
# Based on sec. preset but modified for exact 300mm patties

module StandaloneBurgerGenerator
  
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
  
  # Boolean 2D operation (simplified from OOB)
  def self.boolean2d(entities_for_result, face_selection)
    model = Sketchup.active_model
    
    # Create group for result
    gp2 = entities_for_result.add_group()
    cents = gp2.entities
    
    # Add selected entities to group
    face_selection.each do |entity|
      if entity.is_a?(Sketchup::Face)
        GeomTools.copyFace(entity, Geom::Vector3d.new(0,0,0), 0, cents, entity.material)
      elsif entity.is_a?(Sketchup::Group)
        entity.entities.each do |sub_entity|
          if sub_entity.is_a?(Sketchup::Face)
            GeomTools.copyFace(sub_entity, Geom::Vector3d.new(0,0,0), 0, cents, sub_entity.material)
          end
        end
      end
    end
    
    return gp2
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
      
      is_patty = width_match && height_match
      
      if is_patty
        puts "BURGER GENERATOR: Found patty piece to cut: #{face_width_mm.round(0)}×#{face_height_mm.round(0)} mm"
      end
      
      return is_patty
      
    rescue => e
      puts "BURGER GENERATOR: Error checking piece dimensions: #{e.message}"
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
        puts "BURGER GENERATOR: Skipping piece - dimensions too small to cut"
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
          puts "BURGER GENERATOR: Skipping left piece - duplicate points detected"
          return false
        end
      end
      
      right_points.each_with_index do |point, i|
        next_point = right_points[(i + 1) % right_points.length]
        if point.distance(next_point) < 0.001
          puts "BURGER GENERATOR: Skipping right piece - duplicate points detected"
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
        puts "BURGER GENERATOR: Error creating left piece: #{e.message}"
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
        puts "BURGER GENERATOR: Error creating right piece: #{e.message}"
      end
      
      return true
      
    rescue => e
      puts "BURGER GENERATOR: Error cutting piece: #{e.message}"
      return false
    end
  end
  
  # Main generation function
  def self.generate_burger_pattern
    model = Sketchup.active_model
    selection = model.selection
    
    if selection.empty?
      UI.messagebox("Please select a face to apply the Burger Pattern to!")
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
      UI.messagebox("Please select a face to apply the Burger Pattern to!")
      return
    end
    
    # Create face position object
    face_position = FacePosition.new
    face_position.face = face
    face_position.matrix = Geom::Transformation.new
    
    # REVISED BURGER PATTERN PARAMETERS (based on sec. but modified)
    unit_conversion = get_unit_conversion
    
    # Modified sec. parameters for exact 300mm patties
    length_bun = 610.0 * unit_conversion      # 610mm bun pieces (covers 2×300mm + 10mm spacer)
    height_bottom = 300.0 * unit_conversion   # 300mm bottom bun
    height_cheese = 100.0 * unit_conversion   # 100mm cheese layer  
    height_patty = 800.0 * unit_conversion    # 800mm patty layer
    
    thickness = 30.0 * unit_conversion        # 30mm thickness
    joint_length = 3.0 * unit_conversion      # 3mm joint length
    joint_width = 3.0 * unit_conversion       # 3mm joint width
    
    # Confirmation dialog
    result = UI.messagebox(
      "🍔 STANDALONE BURGER GENERATOR 🍔\n\n" +
      "Will generate burger pattern with:\n\n" +
      "• Bottom Bun: 300mm high, 610mm pieces\n" +
      "• Patty Layer: 800mm high, 610mm pieces\n" +
      "• Cheese Layer: 100mm high, 610mm pieces\n" +
      "• Pattern repeats vertically\n\n" +
      "Then automatically cut 610mm pieces into:\n" +
      "• 2 pieces of exactly 300mm each\n" +
      "• 10mm spacer gap (fixed)\n\n" +
      "Continue?",
      MB_YESNO
    )
    
    return unless result == 6  # Yes
    
    model.start_operation("Standalone Burger Generator", true)
    
    begin
      # Generate the layout using modified OOB logic
      result_group = generate_layout(face_position, length_bun, height_bottom, height_cheese, height_patty, thickness, joint_length, joint_width, unit_conversion)
      
      if result_group
        # Now automatically cut the 610mm pieces into 300mm pairs
        cut_count = auto_cut_bun_pieces(result_group, unit_conversion)
        
        model.commit_operation
        
        UI.messagebox("🍔 BURGER GENERATION COMPLETE! 🍔\n\n" +
                     "✅ Generated burger pattern layout\n" +
                     "✅ Cut #{cut_count} bun pieces into exact 300mm pairs\n" +
                     "✅ All patty pieces are exactly 300mm\n" +
                     "✅ 10mm spacer gaps maintained\n\n" +
                     "Your burger pattern is ready!")
      else
        model.abort_operation
        UI.messagebox("Error generating burger pattern.")
      end
      
    rescue => e
      puts "BURGER GENERATOR: Error: #{e.message}"
      puts e.backtrace.join("\n")
      model.abort_operation
      UI.messagebox("Error: #{e.message}")
    end
  end
  
  # Generate layout (simplified from OOB CalepinageFace)
  def self.generate_layout(face_position, length_bun, height_bottom, height_cheese, height_patty, thickness, joint_length, joint_width, unit_conversion)
    face = face_position.face
    
    # Get face properties
    normal = face.normal
    normal.normalize!
    
    # Create main group
    main_group = face.parent.entities.add_group
    main_group.name = "Burger-Pattern"
    
    # Get face geometry
    vertices = face.vertices
    mean_point = GeomTools.getMeanPoint(vertices)
    
    # Get longest edge for direction
    longest_edge = GeomTools.getLongestEdge(face)
    vect_x = longest_edge.line[1]
    vect_z = normal
    vect_y = vect_z.cross vect_x
    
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
    
    puts "BURGER GENERATOR: Face dimensions: #{(face_width/unit_conversion).round(1)}×#{(face_height/unit_conversion).round(1)} mm"
    
    # Create transformation matrix for placing elements
    corner_point = Geom::Point3d.new(min_x, min_y, 0)
    corner_point.transform!(mat_face.inverse)
    mat_corner = Geom::Transformation.new(vect_x, vect_y, vect_z, corner_point)
    
    # Create material
    material = create_materials("Burger-Material")
    
    # Generate pattern - constrained to face bounds
    pos_x = 0.0
    pos_y = 0.0
    height_cycle = [height_bottom, height_patty, height_cheese]  # Cycling heights
    height_index = 0
    
    created_faces = []
    
    # Generate rows - only within face height
    while pos_y < face_height
      current_height = height_cycle[height_index % height_cycle.length]
      
      # Check if current row would exceed face bounds
      if (pos_y + current_height) > face_height
        # Adjust height to fit within face bounds
        current_height = face_height - pos_y
        if current_height < (10.0 * unit_conversion)  # Skip if less than 10mm
          break
        end
      end
      
      height_index += 1
      
      # Generate elements in current row - only within face width
      row_pos_x = 0.0
      while row_pos_x < face_width
        current_length = length_bun
        
        # Check if current element would exceed face bounds
        if (row_pos_x + current_length) > face_width
          # Adjust length to fit within face bounds
          current_length = face_width - row_pos_x
          if current_length < (10.0 * unit_conversion)  # Skip if less than 10mm
            break
          end
        end
        
        # Create face element with adjusted dimensions
        new_face = add_face(row_pos_x, pos_y, current_length, current_height, mat_corner, main_group.entities)
        
        if new_face
          new_face.material = material
          new_face.back_material = material
          created_faces << new_face
          
          # Add thickness
          if thickness > 0.001
            begin
              new_face.pushpull(thickness)
            rescue => e
              puts "BURGER GENERATOR: Could not add thickness: #{e.message}"
            end
          end
        end
        
        row_pos_x += current_length + joint_length
        
        # Stop if we've reached the face boundary
        if row_pos_x >= face_width
          break
        end
      end
      
      pos_y += current_height + joint_width
      
      # Stop if we've reached the face boundary
      if pos_y >= face_height
        break
      end
    end
    
    puts "BURGER GENERATOR: Generated #{created_faces.length} faces within face bounds"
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
    
    puts "BURGER GENERATOR: Found #{patty_faces.length} patty pieces (610×800mm) to cut"
    
    # Cut each patty piece
    patty_faces.each do |face|
      if cut_bun_into_patties(face, unit_conversion)
        cut_count += 1
      end
    end
    
    puts "BURGER GENERATOR: Cut #{cut_count} patty pieces into 300mm pairs"
    return cut_count
  end
  
end

# Add menu item
unless file_loaded?(__FILE__)
  extensions_menu = UI.menu("Extensions")
  extensions_menu.add_item("🍔 Standalone Burger Generator") { StandaloneBurgerGenerator.generate_burger_pattern }
  file_loaded(__FILE__)
end

puts "🍔 STANDALONE BURGER GENERATOR LOADED - Generate pattern + auto-cut to exact 300mm!"