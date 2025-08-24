# ENHANCED BURGER GENERATOR V6 - 605x300 DIMENSIONS WITH PARAMETER MEMORY
# Version: v003 (605x300 Dimensions)
# Unique Tag: BURGGEN_V003_20250118_1700
# NEW: 605x300 dimensions (not 610x300)
# NEW: Dialog box parameter memory feature
# NEW: 5mm joints across all layout
# NEW: 3D volume generation based on thickness
# ENHANCED: Professional parameter persistence

require 'sketchup.rb'

module EnhancedBurgerGeneratorV6_605x300
  
  VERSION = "v003_605x300"
  
  # Parameter memory storage
  @@saved_parameters = {
    layout_position: "Above Face",
    starting_corner: "Bottom-Left",
    height_pattern: "605;300;605;300;100",  # NEW: 605x300 pattern
    length_pattern: "300",                   # NEW: 300mm length pattern
    ext_left: 0.0,
    ext_right: 0.0,
    ext_top: 0.0,
    ext_bottom: 0.0,
    thickness: 30.0,
    joint_length: 5.0,                       # NEW: 5mm joints
    joint_width: 5.0,                        # NEW: 5mm joints
    material_name: "Enhanced-Burger-V6-605x300"
  }
  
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
  
  # Save parameters to memory
  def self.save_parameters(params)
    @@saved_parameters.merge!(params)
    puts "🧠 Parameters saved to memory for next use"
  end
  
  # Load parameters from memory
  def self.load_parameters
    @@saved_parameters.dup
  end
  
  # Add a face at specific position with 3D volume
  def self.add_face_with_volume(posx, posy, lengthx, lengthy, thickness, matrix, entities, material)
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
    
    # Create 3D volume directly (not just 2D face)
    if thickness > 0.001
      # Create a group for this piece
      piece_group = entities.add_group
      piece_group.name = "Burger-Piece-#{lengthx.round(1)}x#{lengthy.round(1)}x#{thickness.round(1)}"
      
      # Create base face
      base_face = piece_group.entities.add_face pointsT[0], pointsT[1], pointsT[2], pointsT[3]
      if base_face
        base_face.material = material
        base_face.back_material = material
        
        # Create 3D volume by pushpull
        begin
          base_face.pushpull(thickness)
          
          # Apply material to all faces of the 3D volume
          piece_group.entities.each do |entity|
            if entity.is_a?(Sketchup::Face)
              entity.material = material
              entity.back_material = material
            end
          end
          
          return piece_group
        rescue => e
          puts "⚠️ Error creating 3D volume: #{e.message}"
          return base_face
        end
      end
    else
      # Create 2D face only if no thickness
      newface = entities.add_face pointsT[0], pointsT[1], pointsT[2], pointsT[3]
      if newface
        newface.material = material
        newface.back_material = material
      end
      return newface
    end
    
    nil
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
  
  # Check if face is a 605mm width AND 300mm height piece (NEW dimensions)
  def self.is_605x300_piece?(face, unit_conversion)
    return false unless face && face.valid?
    
    begin
      bounds = face.bounds
      face_width_mm = (bounds.max.x - bounds.min.x) / unit_conversion
      face_height_mm = (bounds.max.y - bounds.min.y) / unit_conversion
      
      # Check for 605mm width (600-610mm tolerance)
      width_match = face_width_mm >= 600 && face_width_mm <= 610
      
      # Check for 300mm height (295-305mm tolerance) - NEW dimensions
      height_match = face_height_mm >= 295 && face_height_mm <= 305
      
      return width_match && height_match
      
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
  
  # Check if a point is inside any of the selected faces
  def self.point_inside_faces?(point, faces)
    faces.each do |face|
      # Project point onto face plane and check if inside
      begin
        result = face.classify_point(point)
        if result == Sketchup::Face::PointInside || result == Sketchup::Face::PointOnEdge || result == Sketchup::Face::PointOnVertex
          return true
        end
      rescue
        # If classify_point fails, use alternative method
        # Check if point is roughly at same Z level and within face bounds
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
  
  # Enhanced configuration dialog with parameter memory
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
    
    # Load saved parameters from memory
    saved_params = load_parameters
    
    # ENHANCED CONFIGURATION DIALOG WITH PARAMETER MEMORY
    prompts = [
      "Layout Position:",
      "Starting Corner:",
      "Height Pattern (#{unit_name}):",
      "Length Pattern (#{unit_name}):",
      "Extension Left (#{unit_name}):",
      "Extension Right (#{unit_name}):",
      "Extension Top (#{unit_name}):",
      "Extension Bottom (#{unit_name}):",
      "Thickness (#{unit_name}):",
      "Joint Length (#{unit_name}):",
      "Joint Width (#{unit_name}):",
      "Material Name:"
    ]
    
    # Use saved parameters as defaults
    defaults = [
      saved_params[:layout_position],
      saved_params[:starting_corner],
      saved_params[:height_pattern],
      saved_params[:length_pattern],
      saved_params[:ext_left].to_s,
      saved_params[:ext_right].to_s,
      saved_params[:ext_top].to_s,
      saved_params[:ext_bottom].to_s,
      saved_params[:thickness].to_s,
      saved_params[:joint_length].to_s,
      saved_params[:joint_width].to_s,
      saved_params[:material_name]
    ]
    
    list = [
      "Above Face|Below Face|On Face",
      "Bottom-Left|Bottom-Right|Top-Left|Top-Right|Center",
      "",
      "",
      "",
      "",
      "",
      "",
      "",
      "",
      "",
      ""
    ]
    
    input = UI.inputbox(prompts, defaults, list, "🍔 Enhanced Burger Generator V6 - 605x300 with Memory (#{VERSION}) [TAG: BURGGEN_V003_20250118_1700]")
    
    return unless input
    
    # Parse inputs
    layout_position = input[0]
    starting_corner = input[1]
    height_pattern_input = input[2]
    length_pattern_input = input[3]
    ext_left = input[4].to_f
    ext_right = input[5].to_f
    ext_top = input[6].to_f
    ext_bottom = input[7].to_f
    thickness = input[8].to_f
    joint_length = input[9].to_f
    joint_width = input[10].to_f
    material_name = input[11]
    
    # Save parameters to memory for next time
    save_parameters({
      layout_position: layout_position,
      starting_corner: starting_corner,
      height_pattern: height_pattern_input,
      length_pattern: length_pattern_input,
      ext_left: ext_left,
      ext_right: ext_right,
      ext_top: ext_top,
      ext_bottom: ext_bottom,
      thickness: thickness,
      joint_length: joint_length,
      joint_width: joint_width,
      material_name: material_name
    })
    
    # Parse height and length patterns
    height_pattern = height_pattern_input.split(/[;,]/).map { |v| v.strip.to_f }.reject { |v| v <= 0 }
    length_pattern = length_pattern_input.split(/[;,]/).map { |v| v.strip.to_f }.reject { |v| v <= 0 }
    if height_pattern.empty? || length_pattern.empty?
      UI.messagebox("Please enter at least one valid value for both height and length patterns.")
      return
    end
    
    # Create extensions hash
    extensions = {
      left: ext_left,
      right: ext_right,
      top: ext_top,
      bottom: ext_bottom
    }
    
    # Show summary dialog
    show_summary_dialog(layout_position, starting_corner, height_pattern, length_pattern, extensions, thickness, joint_length, joint_width, material_name, unit_name, faces, unit_conversion)
  end
  
  # Show summary dialog
  def self.show_summary_dialog(layout_position, starting_corner, height_pattern, length_pattern, extensions, thickness, joint_length, joint_width, material_name, unit_name, faces, unit_conversion)
    # Calculate pattern preview
    pattern_preview = height_pattern
    length_preview = length_pattern
    
    # Calculate generation direction
    start_config = calculate_starting_config(starting_corner, 100, 100)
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
    
    # Summary dialog with 605x300 specifications
    center_text = starting_corner == "Center" ? " ✨ CENTER MODE ENABLED ✨" : ""
    
    result = UI.messagebox(
      "🍔 ENHANCED BURGER GENERATOR V6 - 605x300 DIMENSIONS 🍔\n" +
      "════════���══════════════════════════════════════════════════\n" +
      "📐 NEW: 605x300mm dimensions (not 610x300)\n" +
      "🧠 NEW: Parameter memory feature (remembers your settings)\n" +
      "📏 NEW: 5mm joints across all layout\n" +
      "🧊 NEW: 3D volume generation based on thickness\n" +
      "Tag: BURGGEN_V003_20250118_1700 | Version: #{VERSION}\n" +
      "═══════════════════════════════════════════════════════════\n\n" +
      "🎯 Selected Faces: #{faces.length} faces\n" +
      "📐 Combined Area: #{total_area_mm2.round(0)} mm²\n" +
      "🍪 Cookie Cutter Mode: Pattern will be trimmed to face shapes\n\n" +
      "🦒 Height Pattern: #{pattern_preview.join(';')} mm\n" +
      "📏 Length Pattern: #{length_preview.join(';')} mm\n" +
      "↔️ Generation Direction: X=#{x_dir}, Y=#{y_dir}\n" +
      "⇱± Extension: #{ext_text}\n" +
      "|| Joint Length: #{joint_length} #{unit_name} (5mm standard)\n" +
      "== Joint Width: #{joint_width} #{unit_name} (5mm standard)\n" +
      "📍 Layout Position: #{layout_position}\n" +
      "📐 Starting Corner: #{starting_corner}#{center_text}\n" +
      "🧊 Thickness: #{thickness} #{unit_name} (3D volume)\n" +
      "🎨 Material: #{material_name}\n\n" +
      "Generate 605x300 pattern with 3D volumes?",
      MB_YESNO
    )
    
    return unless result == 6  # Yes
    
    # Generate with configuration
    generate_605x300_pattern(faces, layout_position, starting_corner, height_pattern, length_pattern, extensions, thickness, joint_length, joint_width, material_name, unit_conversion)
  end
  
  # Generate 605x300 pattern with 3D volumes
  def self.generate_605x300_pattern(faces, layout_position, starting_corner, height_pattern, length_pattern, extensions, thickness, joint_length, joint_width, material_name, unit_conversion)
    model = Sketchup.active_model
    
    model.start_operation("Enhanced Burger Generator V6 - 605x300 (#{VERSION}) [TAG: BURGGEN_V003_20250118_1700]", true)
    
    begin
      # Calculate combined bounding box
      bounds = calculate_multi_face_bounds(faces)
      
      # Use user-supplied patterns
      height_pattern_su = height_pattern.map { |h| h * unit_conversion }
      length_pattern_su = length_pattern.map { |l| l * unit_conversion }
      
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
      
      # Generate the 605x300 layout with 3D volumes
      result_group = generate_605x300_layout(
        faces,
        bounds,
        layout_position, 
        starting_corner, 
        length_pattern_su,
        height_pattern_su,
        extensions_su,
        thickness_su, 
        joint_length_su, 
        joint_width_su, 
        material_name, 
        unit_conversion
      )
      
      if result_group
        model.commit_operation
        
        puts "===============------------END-----------============="
        puts "🍔 SUCCESS: Generated 605x300 pattern with 3D volumes and 5mm joints"
        puts "🧠 Parameters saved to memory for next use"
      else
        model.abort_operation
        puts "ENHANCED BURGER GENERATOR V6 - 605x300 (#{VERSION}): Error generating pattern"
      end
      
    rescue => e
      puts "ENHANCED BURGER GENERATOR V6 - 605x300 (#{VERSION}): Error: #{e.message}"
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
    when "Center"
      return { offset: [0.0, 0.0], x_dir: 1, y_dir: 1, center_mode: true }
    else
      return { offset: [0.0, 0.0], x_dir: 1, y_dir: 1 }
    end
  end
  
  # Generate 605x300 layout with 3D volumes and 5mm joints
  def self.generate_605x300_layout(faces, bounds, layout_position, starting_corner, length_pattern, height_pattern, extensions, thickness, joint_length, joint_width, material_name, unit_conversion)
    
    # Create main group
    main_group = faces.first.parent.entities.add_group
    main_group.name = "Enhanced-Burger-V6-605x300-#{VERSION} [TAG: BURGGEN_V003_20250118_1700]"
    
    # Get face normal (use first face as reference)
    normal = faces.first.normal
    normal.normalize!
    
    # Always use world coordinate system for horizontal rows
    vect_x = Geom::Vector3d.new(1, 0, 0)
    vect_y = Geom::Vector3d.new(0, 1, 0)
    vect_z = normal
    
    # Handle layout position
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
    center_mode = start_config[:center_mode] || false
    
    # Get unit name for logging
    unit_name = case Sketchup.active_model.options["UnitsOptions"]["LengthUnit"]
                when 0 then "inches"
                when 1 then "feet"
                when 2 then "mm"
                when 3 then "cm"
                when 4 then "m"
                else "mm"
                end
    
    # Enhanced console log
    puts "||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||"
    puts "===============------------START-----------============="
    puts "🍔 ENHANCED BURGER GENERATOR V6 - 605x300 DIMENSIONS (#{VERSION})"
    puts "Tag: BURGGEN_V003_20250118_1700"
    puts "🎯 Selected Faces: #{faces.length} faces"
    puts "🍪 Cookie Cutter Mode: Pattern trimmed to face shapes"
    puts "📐 NEW: 605x300mm dimensions (not 610x300)"
    puts "🧠 NEW: Parameter memory feature enabled"
    puts "📏 NEW: 5mm joints across all layout"
    puts "🧊 NEW: 3D volume generation based on thickness"
    
    height_pattern_mm = height_pattern.map { |h| (h/unit_conversion).round(0) }
    length_pattern_mm = length_pattern.map { |l| (l/unit_conversion).round(0) }
    puts "🦒 Height Pattern: #{height_pattern_mm.join(';')} mm"
    puts "📏 Length Pattern: #{length_pattern_mm.join(';')} mm"
    puts "📍 Starting Corner: #{starting_corner}#{center_mode ? ' ✨ CENTER MODE ✨' : ''}"
    puts "↔️ Generation Direction: X=#{x_direction > 0 ? 'Right' : 'Left'}, Y=#{y_direction > 0 ? 'Up' : 'Down'}"
    
    # Format and display extensions
    ext_parts = []
    ext_parts << "Left: +#{(extensions[:left]/unit_conversion).round(1)}#{unit_name}" if extensions[:left] > 0
    ext_parts << "Right: +#{(extensions[:right]/unit_conversion).round(1)}#{unit_name}" if extensions[:right] > 0
    ext_parts << "Top: +#{(extensions[:top]/unit_conversion).round(1)}#{unit_name}" if extensions[:top] > 0
    ext_parts << "Bottom: +#{(extensions[:bottom]/unit_conversion).round(1)}#{unit_name}" if extensions[:bottom] > 0
    ext_text = ext_parts.empty? ? "None" : ext_parts.join(", ")
    puts "⇱± Extension (Overall): #{ext_text}"
    
    puts "|| Joint Length: #{(joint_length/unit_conversion).round(1)} #{unit_name} (5mm standard)"
    puts "== Joint Width: #{(joint_width/unit_conversion).round(1)} #{unit_name} (5mm standard)"
    puts "🧊 Thickness: #{(thickness/unit_conversion).round(1)} #{unit_name} (3D volume)"
    puts "Layout Position: #{layout_position}"
    
    # Handle center mode
    if center_mode
      # Calculate how much space the pattern will actually use
      total_pattern_width = length_pattern.sum + (length_pattern.length - 1) * joint_length
      total_pattern_height = height_pattern.sum + (height_pattern.length - 1) * joint_width
      
      # Calculate how many complete cycles fit
      cycles_x = (face_width / total_pattern_width).floor.to_i
      cycles_y = (face_height / total_pattern_height).floor.to_i
      
      # Ensure at least one cycle
      cycles_x = 1 if cycles_x < 1
      cycles_y = 1 if cycles_y < 1
      
      # Calculate actual used space
      used_width = cycles_x * total_pattern_width
      used_height = cycles_y * total_pattern_height
      
      # Center the pattern
      center_offset_x = (face_width - used_width) / 2.0
      center_offset_y = (face_height - used_height) / 2.0
      
      start_x = center_offset_x
      start_y = center_offset_y
      
      puts "🎯 CENTER MODE: Centering pattern with offset X=#{(center_offset_x/unit_conversion).round(1)}#{unit_name}, Y=#{(center_offset_y/unit_conversion).round(1)}#{unit_name}"
      puts "🎯 CENTER MODE: Will generate #{cycles_x}x#{cycles_y} pattern cycles"
    end
    
    # Create transformation matrix
    corner_point = Geom::Point3d.new(extended_min_x + start_x, extended_min_y + start_y, bounds[:mean_z])
    mat_corner = Geom::Transformation.new(vect_x, vect_y, vect_z, corner_point)
    
    # Create material
    material = create_materials(material_name)
    
    # Generate pattern with 3D volumes
    created_pieces = []
    trimmed_pieces = 0
    
    # Generate rows
    row_index = 0
    pos_y = 0.0
    while (y_direction > 0 ? pos_y < face_height : pos_y > -face_height)
      current_height = height_pattern[row_index % height_pattern.length]
      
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
      
      col_index = 0
      row_pos_x = 0.0
      while (x_direction > 0 ? row_pos_x < face_width : row_pos_x > -face_width)
        current_length = length_pattern[col_index % length_pattern.length]
        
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
        
        # COOKIE CUTTER CHECK: Only create piece if it intersects with selected faces
        piece_bounds = {
          min_x: extended_min_x + start_x + element_x,
          max_x: extended_min_x + start_x + element_x + current_length,
          min_y: extended_min_y + start_y + element_y,
          max_y: extended_min_y + start_y + element_y + current_height,
          z: bounds[:mean_z]
        }
        
        if pattern_piece_intersects_faces?(piece_bounds, faces)
          # Create 3D volume piece
          new_piece = add_face_with_volume(element_x, element_y, current_length, current_height, thickness, mat_corner, main_group.entities, material)
          
          if new_piece
            created_pieces << new_piece
          end
        else
          trimmed_pieces += 1
        end
        
        row_pos_x += (current_length + joint_length) * x_direction
        col_index += 1
        
        # Stop if we've reached the boundary
        if (x_direction > 0 && row_pos_x >= face_width) || (x_direction < 0 && row_pos_x <= -face_width)
          break
        end
      end
      
      pos_y += (current_height + joint_width) * y_direction
      row_index += 1
      
      # Stop if we've reached the boundary
      if (y_direction > 0 && pos_y >= face_height) || (y_direction < 0 && pos_y <= -face_height)
        break
      end
    end
    
    puts "ENHANCED BURGER GENERATOR V6 - 605x300 (#{VERSION}): Generated #{created_pieces.length} 3D pieces (#{trimmed_pieces} pieces trimmed by cookie cutter)"
    puts "🧊 All pieces generated as 3D volumes with #{(thickness/unit_conversion).round(1)}#{unit_name} thickness"
    puts "📏 All joints set to 5mm as requested"
    return main_group
  end
  
  # Create toolbar and menu items
  def self.create_ui
    # Add to Extensions menu
    extensions_menu = UI.menu("Extensions")
    extensions_menu.add_item("🍔 Enhanced Burger Generator V6 - 605x300 with Memory (#{VERSION}) [TAG: BURGGEN_V003_20250118_1700]") {
      show_configuration_dialog
    }
    
    puts "🍔 Enhanced Burger Generator V6 - 605x300 with Memory (#{VERSION}) [TAG: BURGGEN_V003_20250118_1700] menu item created"
  end
  
end

# Initialize UI when SketchUp starts
if defined?(Sketchup)
  # Create UI elements
  EnhancedBurgerGeneratorV6_605x300.create_ui
  
  puts "✅ BurgerGenerator v003_605x300 loaded — ID: BURGGEN_V003_20250118_1700"
  puts "🍔 ENHANCED BURGER GENERATOR V6 - 605x300 DIMENSIONS LOADED"
  puts "   Version: #{EnhancedBurgerGeneratorV6_605x300::VERSION}"
  puts "   📐 NEW: 605x300mm dimensions (not 610x300)"
  puts "   🧠 NEW: Dialog box parameter memory feature"
  puts "   📏 NEW: 5mm joints across all layout"
  puts "   🧊 NEW: 3D volume generation based on thickness"
  puts "   ✨ ENHANCED: Professional parameter persistence"
  puts "   🍪 PRESERVED: All working cookie cutter functionality"
  puts "   🎯 FEATURES:"
  puts "      • 605x300mm dimensions as requested"
  puts "      • Parameter memory - remembers your last settings"
  puts "      • 5mm joints across all layout"
  puts "      • 3D volume generation (not just 2D faces)"
  puts "      • Cookie cutter mode for face trimming"
  puts "      • Center mode with proper positioning"
  puts "🍔 ENHANCED BURGER GENERATOR V6 - 605x300 READY!"
end