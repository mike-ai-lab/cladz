# ENHANCED BURGER GENERATOR V4
# Version: 1600 (16:00)
# NEW: Extension controls + Advanced dialog + Enhanced console logging
# FEATURES: First row height control, Extension distances, Summary dialog

module EnhancedBurgerGeneratorV4_1600
  
  VERSION = "1600"
  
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
          return false
        end
      end
      
      right_points.each_with_index do |point, i|
        next_point = right_points[(i + 1) % right_points.length]
        if point.distance(next_point) < 0.001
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
        # Silent error handling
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
        # Silent error handling
      end
      
      return true
      
    rescue => e
      return false
    end
  end
  
  # Show advanced configuration dialog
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
    
    # ADVANCED CONFIGURATION DIALOG WITH EXTENSIONS
    prompts = [
      "Layout Position:",
      "Starting Corner:",
      "First Row Height:",
      "Extension Left (#{unit_name}):",
      "Extension Right (#{unit_name}):",
      "Extension Top (#{unit_name}):",
      "Extension Bottom (#{unit_name}):",
      "Thickness (#{unit_name}):",
      "Joint Length (#{unit_name}):",
      "Joint Width (#{unit_name}):",
      "Material Name:"
    ]
    
    defaults = [
      "Above Face",
      "Bottom-Left",
      "800",
      "0",
      "0", 
      "0",
      "0",
      "30",
      "3",
      "3",
      "Enhanced-Burger"
    ]
    
    list = [
      "Above Face|Below Face|On Face",
      "Bottom-Left|Bottom-Right|Top-Left|Top-Right",
      "800|300|100",
      "",
      "",
      "",
      "",
      "",
      "",
      "",
      ""
    ]
    
    input = UI.inputbox(prompts, defaults, list, "🍔 Enhanced Burger Generator V4 (#{VERSION}) - Advanced Configuration")
    
    return unless input
    
    # Parse inputs
    layout_position = input[0]
    starting_corner = input[1]
    first_row_height = input[2].to_i
    ext_left = input[3].to_f
    ext_right = input[4].to_f
    ext_top = input[5].to_f
    ext_bottom = input[6].to_f
    thickness = input[7].to_f
    joint_length = input[8].to_f
    joint_width = input[9].to_f
    material_name = input[10]
    
    # Create extensions hash
    extensions = {
      left: ext_left,
      right: ext_right,
      top: ext_top,
      bottom: ext_bottom
    }
    
    # Show summary dialog before generation
    show_summary_dialog(layout_position, starting_corner, first_row_height, extensions, thickness, joint_length, joint_width, material_name, unit_name, face, unit_conversion)
  end
  
  # Show summary dialog
  def self.show_summary_dialog(layout_position, starting_corner, first_row_height, extensions, thickness, joint_length, joint_width, material_name, unit_name, face, unit_conversion)
    # Calculate pattern preview
    base_pattern = [800, 300, 800, 300, 100]
    start_index = base_pattern.index(first_row_height) || 0
    pattern_preview = []
    5.times do |i|
      pattern_preview << base_pattern[(start_index + i) % base_pattern.length]
    end
    
    # Calculate generation direction
    start_config = calculate_starting_config(starting_corner, 100, 100)  # Dummy values for direction
    x_dir = start_config[:x_dir] > 0 ? "Right" : "Left"
    y_dir = start_config[:y_dir] > 0 ? "Up" : "Down"
    
    # Format extensions
    ext_parts = []
    ext_parts << "Left: +#{extensions[:left]}#{unit_name}" if extensions[:left] > 0
    ext_parts << "Right: +#{extensions[:right]}#{unit_name}" if extensions[:right] > 0
    ext_parts << "Top: +#{extensions[:top]}#{unit_name}" if extensions[:top] > 0
    ext_parts << "Bottom: +#{extensions[:bottom]}#{unit_name}" if extensions[:bottom] > 0
    ext_text = ext_parts.empty? ? "None" : ext_parts.join(", ")
    
    # Summary dialog
    result = UI.messagebox(
      "🍔 NEW PATTERN===ENHANCED BURGER GENERATOR V4 (#{VERSION}) - CONFIGURATION:\n\n" +
      "🦒 Height Pattern: #{pattern_preview.join(';')} mm\n" +
      "🔃 Starting row height: #{first_row_height} mm\n" +
      "↔️ Generation Direction: X=#{x_dir}, Y=#{y_dir}\n" +
      "⇱± Extension: #{ext_text}\n" +
      "|| Joint Length: #{joint_length} #{unit_name}\n" +
      "== Joint Width: #{joint_width} #{unit_name}\n" +
      "📍 Layout Position: #{layout_position}\n" +
      "📐 Starting Corner: #{starting_corner}\n" +
      "📏 Thickness: #{thickness} #{unit_name}\n" +
      "🎨 Material: #{material_name}\n\n" +
      "Generate pattern?",
      MB_YESNO
    )
    
    return unless result == 6  # Yes
    
    # Generate with configuration
    generate_burger_pattern_with_config(face, layout_position, starting_corner, first_row_height, extensions, thickness, joint_length, joint_width, material_name, unit_conversion)
  end
  
  # Generate pattern with configuration
  def self.generate_burger_pattern_with_config(face, layout_position, starting_corner, first_row_height, extensions, thickness, joint_length, joint_width, material_name, unit_conversion)
    model = Sketchup.active_model
    
    model.start_operation("Enhanced Burger Generator V4 (#{VERSION})", true)
    
    begin
      # Create face position object
      face_position = FacePosition.new
      face_position.face = face
      face_position.matrix = Geom::Transformation.new
      
      # Pattern parameters
      length_bun = 610.0 * unit_conversion      # 610mm bun pieces
      
      # BASE HEIGHT PATTERN: 800;300;800;300;100 (original cycle)
      base_pattern = [800, 300, 800, 300, 100]
      
      # Find starting index based on first row height
      start_index = base_pattern.index(first_row_height) || 0
      
      # Create height pattern starting from chosen height
      height_pattern = []
      5.times do |i|
        height_mm = base_pattern[(start_index + i) % base_pattern.length]
        height_pattern << height_mm * unit_conversion
      end
      
      thickness_su = thickness * unit_conversion
      joint_length_su = joint_length * unit_conversion
      joint_width_su = joint_width * unit_conversion
      
      # Convert extensions to SketchUp units
      extensions_su = {
        left: extensions[:left] * unit_conversion,
        right: extensions[:right] * unit_conversion,
        top: extensions[:top] * unit_conversion,
        bottom: extensions[:bottom] * unit_conversion
      }
      
      # Generate the layout
      result_group = generate_enhanced_layout(
        face_position, 
        layout_position, 
        starting_corner, 
        length_bun, 
        height_pattern, 
        extensions_su,
        thickness_su, 
        joint_length_su, 
        joint_width_su, 
        material_name, 
        unit_conversion,
        first_row_height
      )
      
      if result_group
        # Auto-cut patty pieces
        cut_count = auto_cut_bun_pieces(result_group, unit_conversion)
        
        model.commit_operation
        
        # Enhanced console completion log
        puts "===============------------END-----------============="
      else
        model.abort_operation
        puts "ENHANCED BURGER GENERATOR V4 (#{VERSION}): Error generating pattern"
      end
      
    rescue => e
      puts "ENHANCED BURGER GENERATOR V4 (#{VERSION}): Error: #{e.message}"
      model.abort_operation
    end
  end
  
  # Calculate starting position and generation direction - FIXED CORNER SELECTION
  def self.calculate_starting_config(starting_corner, face_width, face_height)
    case starting_corner
    when "Bottom-Left"
      return { offset: [0.0, 0.0], x_dir: 1, y_dir: 1 }
    when "Bottom-Right"
      return { offset: [face_width, 0.0], x_dir: -1, y_dir: 1 }
    when "Top-Left"
      return { offset: [0.0, face_height], x_dir: 1, y_dir: -1 }
    when "Top-Right"
      return { offset: [face_width, face_height], x_dir: -1, y_dir: -1 }
    else
      return { offset: [0.0, 0.0], x_dir: 1, y_dir: 1 }  # Default to bottom-left
    end
  end
  
  # Generate enhanced layout with extensions
  def self.generate_enhanced_layout(face_position, layout_position, starting_corner, length_bun, height_pattern, extensions, thickness, joint_length, joint_width, material_name, unit_conversion, first_row_height)
    face = face_position.face
    
    # Get face properties
    normal = face.normal
    normal.normalize!
    
    # Create main group
    main_group = face.parent.entities.add_group
    main_group.name = "Enhanced-Burger-Pattern-V4-#{VERSION}"
    
    # Get face geometry
    vertices = face.vertices
    mean_point = GeomTools.getMeanPoint(vertices)
    
    # FIXED: Always use world coordinate system for horizontal rows
    vect_x = Geom::Vector3d.new(1, 0, 0)  # Always X direction (horizontal)
    vect_y = Geom::Vector3d.new(0, 1, 0)  # Always Y direction (vertical)
    vect_z = normal
    
    # Handle "On Face" layout position to prevent zero vector error
    if layout_position == "On Face"
      offset_vector = Geom::Vector3d.new(normal.x * 0.001, normal.y * 0.001, normal.z * 0.001)
      vect_z = offset_vector
    elsif layout_position == "Below Face"
      vect_z = normal.reverse
    end
    
    # Calculate face bounds in world coordinate system
    min_x = nil
    max_x = nil
    min_y = nil
    max_y = nil
    
    vertices.each do |vertex|
      pos = vertex.position
      
      min_x = pos.x if min_x.nil? || pos.x < min_x
      max_x = pos.x if max_x.nil? || pos.x > max_x
      min_y = pos.y if min_y.nil? || pos.y < min_y
      max_y = pos.y if max_y.nil? || pos.y > max_y
    end
    
    # APPLY EXTENSIONS TO FACE DIMENSIONS
    extended_min_x = min_x - extensions[:left]
    extended_max_x = max_x + extensions[:right]
    extended_min_y = min_y - extensions[:bottom]
    extended_max_y = max_y + extensions[:top]
    
    # Calculate extended dimensions
    face_width = extended_max_x - extended_min_x
    face_height = extended_max_y - extended_min_y
    
    # Get starting configuration (position and direction)
    start_config = calculate_starting_config(starting_corner, face_width, face_height)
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
    
    # ENHANCED CONSOLE LOG - START
    puts "||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||"
    puts "===============------------START-----------============="
    puts "🍔 NEW PATTERN===ENHANCED BURGER GENERATOR V4 (#{VERSION}) - CONFIGURATION:"
    
    # Calculate and display pattern
    height_pattern_mm = height_pattern.map { |h| (h/unit_conversion).round(0) }
    puts "🦒 Height Pattern: #{height_pattern_mm.join(';')} mm"
    puts "🔃 Starting row height: #{first_row_height} mm"
    puts "↔️ Generation Direction: X=#{x_direction > 0 ? 'Right' : 'Left'}, Y=#{y_direction > 0 ? 'Up' : 'Down'}"
    
    # Format and display extensions
    ext_parts = []
    ext_parts << "Left: +#{(extensions[:left]/unit_conversion).round(1)}#{unit_name}" if extensions[:left] > 0
    ext_parts << "Right: +#{(extensions[:right]/unit_conversion).round(1)}#{unit_name}" if extensions[:right] > 0
    ext_parts << "Top: +#{(extensions[:top]/unit_conversion).round(1)}#{unit_name}" if extensions[:top] > 0
    ext_parts << "Bottom: +#{(extensions[:bottom]/unit_conversion).round(1)}#{unit_name}" if extensions[:bottom] > 0
    ext_text = ext_parts.empty? ? "None" : ext_parts.join(", ")
    puts "⇱± Extension: #{ext_text}"
    
    puts "|| Joint Length: #{(joint_length/unit_conversion).round(1)} #{unit_name}"
    puts "== Joint Width: #{(joint_width/unit_conversion).round(1)} #{unit_name}"
    puts "Layout Position: #{layout_position}"
    
    # Create transformation matrix using extended bounds
    corner_point = Geom::Point3d.new(extended_min_x + start_x, extended_min_y + start_y, mean_point.z)
    mat_corner = Geom::Transformation.new(vect_x, vect_y, vect_z, corner_point)
    
    # Create material
    material = create_materials(material_name)
    
    # Generate pattern starting from the chosen corner and direction
    pos_x = 0.0
    pos_y = 0.0
    height_index = 0
    
    created_faces = []
    
    # Generate rows based on direction
    while (y_direction > 0 ? pos_y < face_height : pos_y > -face_height)
      current_height = height_pattern[height_index % height_pattern.length]
      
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
              # Silent error handling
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
    
    puts "ENHANCED BURGER GENERATOR V4 (#{VERSION}): Generated #{created_faces.length} faces"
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
    
    puts "ENHANCED BURGER GENERATOR V4 (#{VERSION}): Found #{patty_faces.length} patty pieces (610×800mm) to cut"
    
    # Cut each patty piece
    patty_faces.each do |face|
      if cut_bun_into_patties(face, unit_conversion)
        cut_count += 1
      end
    end
    
    puts "ENHANCED BURGER GENERATOR V4 (#{VERSION}): Cut #{cut_count} patty pieces into 300mm pairs"
    puts "ENHANCED BURGER GENERATOR V4 (#{VERSION}): Pattern generation complete"
    return cut_count
  end
  
end

# Add menu item
unless file_loaded?(__FILE__)
  extensions_menu = UI.menu("Extensions")
  extensions_menu.add_item("🍔 Enhanced Burger Generator V4 (#{EnhancedBurgerGeneratorV4_1600::VERSION})") { EnhancedBurgerGeneratorV4_1600.show_configuration_dialog }
  file_loaded(__FILE__)
end

puts "🍔 ENHANCED BURGER GENERATOR V4 LOADED - Version: #{EnhancedBurgerGeneratorV4_1600::VERSION}"
puts "   NEW: Extension controls (Left/Right/Top/Bottom)"
puts "   NEW: Advanced dialog with summary"
puts "   NEW: Enhanced console logging with emojis"