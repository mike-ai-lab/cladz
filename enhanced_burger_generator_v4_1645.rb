# ENHANCED BURGER GENERATOR V4
# Version: 1645 (16:45)
# FIXED: True face boundary trimming - pieces are cut to exact face shapes
# No more complete pieces extending beyond face boundaries

require 'sketchup.rb'

module EnhancedBurgerGeneratorV4_1645
  
  VERSION = "1645"
  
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
  
  # Calculate combined bounding box for multiple faces
  def self.calculate_multi_face_bounds(faces)
    return nil if faces.empty?
    
    # Initialize bounds with first face
    first_face = faces.first
    vertices = first_face.vertices
    
    min_x = vertices.map { |v| v.position.x }.min
    max_x = vertices.map { |v| v.position.x }.max
    min_y = vertices.map { |v| v.position.y }.min
    max_y = vertices.map { |v| v.position.y }.max
    min_z = vertices.map { |v| v.position.z }.min
    max_z = vertices.map { |v| v.position.z }.max
    
    # Expand bounds to include all other faces
    faces[1..-1].each do |face|
      face.vertices.each do |vertex|
        pos = vertex.position
        min_x = pos.x if pos.x < min_x
        max_x = pos.x if pos.x > max_x
        min_y = pos.y if pos.y < min_y
        max_y = pos.y if pos.y > max_y
        min_z = pos.z if pos.z < min_z
        max_z = pos.z if pos.z > max_z
      end
    end
    
    {
      min_x: min_x, max_x: max_x,
      min_y: min_y, max_y: max_y,
      min_z: min_z, max_z: max_z,
      width: max_x - min_x,
      height: max_y - min_y,
      mean_z: (min_z + max_z) / 2.0
    }
  end
  
  # NEW: Create a temporary group for intersection operations
  def self.create_temp_group_for_faces(faces, entities)
    temp_group = entities.add_group
    
    faces.each do |face|
      # Copy face to temp group
      face_points = face.vertices.map { |v| v.position }
      begin
        temp_face = temp_group.entities.add_face(face_points)
        temp_face.material = face.material if face.material
      rescue => e
        # Skip faces that can't be copied
      end
    end
    
    temp_group
  end
  
  # NEW: Trim pattern piece to face boundaries using intersection
  def self.trim_pattern_piece_to_faces(pattern_face, faces, main_group)
    return nil unless pattern_face && pattern_face.valid?
    
    begin
      # Create a temporary group containing the selected faces
      temp_faces_group = create_temp_group_for_faces(faces, main_group.entities)
      
      # Create a temporary group containing the pattern piece
      temp_pattern_group = main_group.entities.add_group
      pattern_points = pattern_face.vertices.map { |v| v.position }
      temp_pattern_face = temp_pattern_group.entities.add_face(pattern_points)
      temp_pattern_face.material = pattern_face.material if pattern_face.material
      
      # Perform intersection
      result_entities = temp_faces_group.entities.intersect_with(
        false,                    # recurse
        temp_faces_group.transformation,
        temp_faces_group.entities,
        temp_faces_group.transformation,
        false,                    # hidden
        temp_pattern_group.entities
      )
      
      # Clean up temporary groups
      temp_pattern_group.erase!
      
      # Find intersected faces in the temp group
      intersected_faces = []
      temp_faces_group.entities.each do |entity|
        if entity.is_a?(Sketchup::Face)
          intersected_faces << entity
        end
      end
      
      # Copy intersected faces to main group
      trimmed_faces = []
      intersected_faces.each do |face|
        begin
          face_points = face.vertices.map { |v| v.position }
          new_face = main_group.entities.add_face(face_points)
          if new_face
            new_face.material = pattern_face.material if pattern_face.material
            new_face.back_material = pattern_face.back_material if pattern_face.back_material
            trimmed_faces << new_face
          end
        rescue => e
          # Skip faces that can't be created
        end
      end
      
      # Clean up temp group
      temp_faces_group.erase!
      
      return trimmed_faces
      
    rescue => e
      puts "ENHANCED BURGER GENERATOR V4 (#{VERSION}): Trimming error: #{e.message}"
      return nil
    end
  end
  
  # Check if a point is inside any of the selected faces
  def self.point_inside_faces?(point, faces)
    faces.each do |face|
      begin
        result = face.classify_point(point)
        if result == Sketchup::Face::PointInside || result == Sketchup::Face::PointOnEdge || result == Sketchup::Face::PointOnVertex
          return true
        end
      rescue
        # If classify_point fails, use alternative method
        face_bounds = face.bounds
        if point.z.between?(face_bounds.min.z - 0.1, face_bounds.max.z + 0.1) &&
           point.x.between?(face_bounds.min.x, face_bounds.max.x) &&
           point.y.between?(face_bounds.min.y, face_bounds.max.y)
          return true
        end
      end
    end
    false
  end
  
  # Check if a rectangular pattern piece intersects with any selected face
  def self.pattern_piece_intersects_faces?(piece_bounds, faces)
    # Check corners and center of pattern piece
    test_points = [
      Geom::Point3d.new(piece_bounds[:min_x], piece_bounds[:min_y], piece_bounds[:z]),
      Geom::Point3d.new(piece_bounds[:max_x], piece_bounds[:min_y], piece_bounds[:z]),
      Geom::Point3d.new(piece_bounds[:max_x], piece_bounds[:max_y], piece_bounds[:z]),
      Geom::Point3d.new(piece_bounds[:min_x], piece_bounds[:max_y], piece_bounds[:z]),
      Geom::Point3d.new((piece_bounds[:min_x] + piece_bounds[:max_x])/2, (piece_bounds[:min_y] + piece_bounds[:max_y])/2, piece_bounds[:z])
    ]
    
    # If any test point is inside faces, keep the piece
    test_points.each do |point|
      return true if point_inside_faces?(point, faces)
    end
    
    false
  end
  
  # Show advanced configuration dialog for multi-face processing
  def self.show_configuration_dialog
    model = Sketchup.active_model
    selection = model.selection
    
    if selection.empty?
      UI.messagebox("Please select one or more faces to apply the Enhanced Burger Pattern to!")
      return
    end
    
    # Find all faces in selection
    faces = []
    selection.each do |entity|
      if entity.is_a?(Sketchup::Face)
        faces << entity
      end
    end
    
    if faces.empty?
      UI.messagebox("Please select one or more faces to apply the Enhanced Burger Pattern to!")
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
    
    # ADVANCED CONFIGURATION DIALOG WITH MULTI-FACE SUPPORT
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
    
    input = UI.inputbox(prompts, defaults, list, "🍔 Enhanced Burger Generator V4 (#{VERSION}) - True Face Trimming")
    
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
    show_summary_dialog(layout_position, starting_corner, first_row_height, extensions, thickness, joint_length, joint_width, material_name, unit_name, faces, unit_conversion)
  end
  
  # Show summary dialog for multi-face processing
  def self.show_summary_dialog(layout_position, starting_corner, first_row_height, extensions, thickness, joint_length, joint_width, material_name, unit_name, faces, unit_conversion)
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
    
    # Calculate combined bounds for display
    bounds = calculate_multi_face_bounds(faces)
    total_area_mm2 = (bounds[:width] / unit_conversion) * (bounds[:height] / unit_conversion)
    
    # Summary dialog with multi-face info
    result = UI.messagebox(
      "🍔 NEW PATTERN===ENHANCED BURGER GENERATOR V4 (#{VERSION}) - TRUE FACE TRIMMING:\n\n" +
      "🎯 Selected Faces: #{faces.length} faces\n" +
      "📐 Combined Area: #{total_area_mm2.round(0)} mm²\n" +
      "✂️ True Trimming: Pattern pieces cut to exact face boundaries\n\n" +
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
      "Generate true face-trimmed pattern?",
      MB_YESNO
    )
    
    return unless result == 6  # Yes
    
    # Generate with configuration
    generate_multi_face_pattern(faces, layout_position, starting_corner, first_row_height, extensions, thickness, joint_length, joint_width, material_name, unit_conversion)
  end
  
  # Generate pattern for multiple faces with true face boundary trimming
  def self.generate_multi_face_pattern(faces, layout_position, starting_corner, first_row_height, extensions, thickness, joint_length, joint_width, material_name, unit_conversion)
    model = Sketchup.active_model
    
    model.start_operation("Enhanced Burger Generator V4 True Trimming (#{VERSION})", true)
    
    begin
      # Calculate combined bounding box
      bounds = calculate_multi_face_bounds(faces)
      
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
      
      # Generate the layout with true face boundary trimming
      result_group = generate_true_trimmed_layout(
        faces,
        bounds,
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
        puts "ENHANCED BURGER GENERATOR V4 (#{VERSION}): Error generating true trimmed pattern"
      end
      
    rescue => e
      puts "ENHANCED BURGER GENERATOR V4 (#{VERSION}): Error: #{e.message}"
      model.abort_operation
    end
  end
  
  # Calculate starting position and generation direction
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
  
  # NEW: Generate layout with true face boundary trimming
  def self.generate_true_trimmed_layout(faces, bounds, layout_position, starting_corner, length_bun, height_pattern, extensions, thickness, joint_length, joint_width, material_name, unit_conversion, first_row_height)
    
    # Create main group
    main_group = faces.first.parent.entities.add_group
    main_group.name = "Enhanced-Burger-True-Trimmed-V4-#{VERSION}"
    
    # Get face normal (use first face as reference)
    normal = faces.first.normal
    normal.normalize!
    
    # Always use world coordinate system for horizontal rows
    vect_x = Geom::Vector3d.new(1, 0, 0)  # Always X direction (horizontal)
    vect_y = Geom::Vector3d.new(0, 1, 0)  # Always Y direction (vertical)
    vect_z = normal
    
    # Handle "On Face" layout position
    if layout_position == "On Face"
      offset_vector = Geom::Vector3d.new(normal.x * 0.001, normal.y * 0.001, normal.z * 0.001)
      vect_z = offset_vector
    elsif layout_position == "Below Face"
      vect_z = normal.reverse
    end
    
    # Apply extensions to overall bounding box
    extended_min_x = bounds[:min_x] - extensions[:left]
    extended_max_x = bounds[:max_x] + extensions[:right]
    extended_min_y = bounds[:min_y] - extensions[:bottom]
    extended_max_y = bounds[:max_y] + extensions[:top]
    
    # Calculate extended dimensions
    face_width = extended_max_x - extended_min_x
    face_height = extended_max_y - extended_min_y
    
    # Get starting configuration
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
    puts "🍔 NEW PATTERN===ENHANCED BURGER GENERATOR V4 (#{VERSION}) - TRUE FACE TRIMMING:"
    puts "🎯 Selected Faces: #{faces.length} faces"
    puts "✂️ True Trimming: Pattern pieces cut to exact face boundaries"
    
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
    puts "⇱± Extension (Overall): #{ext_text}"
    
    puts "|| Joint Length: #{(joint_length/unit_conversion).round(1)} #{unit_name}"
    puts "== Joint Width: #{(joint_width/unit_conversion).round(1)} #{unit_name}"
    puts "Layout Position: #{layout_position}"
    
    # Create transformation matrix using extended bounds
    corner_point = Geom::Point3d.new(extended_min_x + start_x, extended_min_y + start_y, bounds[:mean_z])
    mat_corner = Geom::Transformation.new(vect_x, vect_y, vect_z, corner_point)
    
    # Create material
    material = create_materials(material_name)
    
    # Generate pattern over entire bounding box with TRUE TRIMMING
    pos_x = 0.0
    pos_y = 0.0
    height_index = 0
    
    created_faces = []
    trimmed_pieces = 0
    skipped_pieces = 0
    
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
        
        # Check if piece intersects with selected faces
        piece_bounds = {
          min_x: extended_min_x + start_x + element_x,
          max_x: extended_min_x + start_x + element_x + current_length,
          min_y: extended_min_y + start_y + element_y,
          max_y: extended_min_y + start_y + element_y + current_height,
          z: bounds[:mean_z]
        }
        
        if pattern_piece_intersects_faces?(piece_bounds, faces)
          # Create temporary pattern piece
          temp_face = add_face(element_x, element_y, current_length, current_height, mat_corner, main_group.entities)
          
          if temp_face
            # TRUE TRIMMING: Cut pattern piece to exact face boundaries
            trimmed_faces = trim_pattern_piece_to_faces(temp_face, faces, main_group)
            
            # Remove the temporary full piece
            temp_face.erase! if temp_face.valid?
            
            if trimmed_faces && !trimmed_faces.empty?
              # Apply material and thickness to trimmed pieces
              trimmed_faces.each do |trimmed_face|
                if trimmed_face && trimmed_face.valid?
                  trimmed_face.material = material
                  trimmed_face.back_material = material
                  created_faces << trimmed_face
                  
                  # Add thickness
                  if thickness > 0.001
                    begin
                      trimmed_face.pushpull(thickness)
                    rescue => e
                      # Silent error handling
                    end
                  end
                end
              end
              trimmed_pieces += 1
            else
              skipped_pieces += 1
            end
          end
        else
          skipped_pieces += 1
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
    
    puts "ENHANCED BURGER GENERATOR V4 (#{VERSION}): Generated #{created_faces.length} trimmed faces (#{trimmed_pieces} pieces trimmed to face boundaries, #{skipped_pieces} pieces outside faces)"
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
    puts "ENHANCED BURGER GENERATOR V4 (#{VERSION}): True face boundary trimming complete"
    return cut_count
  end
  
  # Create toolbar and menu items
  def self.create_ui
    # Create toolbar
    toolbar = UI::Toolbar.new("Enhanced Burger Generator V4")
    
    # Create command
    cmd = UI::Command.new("Enhanced Burger Generator V4 (#{VERSION})") {
      show_configuration_dialog
    }
    cmd.menu_text = "Enhanced Burger Generator V4 (#{VERSION})"
    cmd.tooltip = "Generate multi-face burger patterns with true face boundary trimming"
    cmd.status_bar_text = "Enhanced Burger Generator V4 (#{VERSION}) - True face boundary trimming"
    
    # Try to set icon (will use default if icon file doesn't exist)
    begin
      cmd.small_icon = File.join(__dir__, "burger_icon_16.png")
      cmd.large_icon = File.join(__dir__, "burger_icon_24.png")
    rescue
      # Use default icon if custom icons not found
    end
    
    # Add command to toolbar
    toolbar.add_item(cmd)
    
    # Add to Extensions menu
    extensions_menu = UI.menu("Extensions")
    extensions_menu.add_item(cmd)
    
    # Show toolbar
    toolbar.show
    
    puts "🍔 Enhanced Burger Generator V4 (#{VERSION}) toolbar created and shown"
  end
  
end

# Initialize UI when SketchUp starts
if defined?(Sketchup)
  # Create UI elements
  EnhancedBurgerGeneratorV4_1645.create_ui
  
  puts "🍔 ENHANCED BURGER GENERATOR V4 LOADED - Version: #{EnhancedBurgerGeneratorV4_1645::VERSION}"
  puts "   FIXED: True face boundary trimming - pieces cut to exact face shapes"
  puts "   NEW: Intersection-based trimming using SketchUp's intersect_with method"
end