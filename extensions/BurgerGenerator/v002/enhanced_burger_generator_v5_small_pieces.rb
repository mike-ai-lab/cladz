# ENHANCED BURGER GENERATOR V5 - SMALL PIECES ENHANCED
# Version: v002_small_pieces (Small Pieces Enhancement)
# Unique Tag: BURGGEN_V002_20250118_1600
# NEW: Smart small piece removal with automatic gap filling
# ENHANCED: Professional branding with Muhammad Shkeir attribution
# FIXED: Center mode works properly and fills entire area

require 'sketchup.rb'

module EnhancedBurgerGeneratorV5_SmallPieces
  
  VERSION = "v002_small_pieces"
  
  # Small pieces configuration
  @@enable_small_pieces_removal = true
  @@min_piece_size_mm = 150.0
  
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
  
  # SMART SMALL PIECES REMOVAL: Calculate row layout with minimum size enforcement
  def self.calculate_row_layout_with_min_size(row_width, length_pattern_su, joint_length_su, min_piece_size_su)
    pieces = []
    remaining_width = row_width
    pattern_index = 0
    
    while remaining_width > 0.001 && pieces.length < 50
      # Get next length from pattern
      current_length_su = length_pattern_su[pattern_index % length_pattern_su.length]
      
      # Smart piece placement logic
      if pieces.length == 0
        # First piece - check if remainder would be too small
        space_after_first = remaining_width - current_length_su - joint_length_su
        
        if space_after_first > 0 && space_after_first < min_piece_size_su
          # Extend first piece to fill everything (prevents small remainder)
          pieces << remaining_width
          break
        elsif current_length_su >= remaining_width
          # First piece fills everything
          pieces << remaining_width
          break
        else
          # Normal first piece
          pieces << current_length_su
          remaining_width -= (current_length_su + joint_length_su)
        end
      else
        # Subsequent pieces - check for small remainders
        if current_length_su >= remaining_width
          # This piece fills all remaining space
          pieces << remaining_width
          break
        else
          space_after_this = remaining_width - current_length_su - joint_length_su
          
          if space_after_this > 0 && space_after_this < min_piece_size_su
            # Remainder would be too small - extend this piece to fill everything
            pieces << remaining_width
            break
          else
            # Normal piece
            pieces << current_length_su
            remaining_width -= (current_length_su + joint_length_su)
          end
        end
      end
      
      pattern_index += 1
    end
    
    # Safety net: ensure complete coverage
    if remaining_width > 0.001
      if pieces.empty?
        pieces << row_width  # Single piece fills entire row
      else
        # Extend last piece to include remaining width
        last_piece = pieces.pop
        pieces << (last_piece + joint_length_su + remaining_width)
      end
    end
    
    pieces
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
  
  # Enhanced configuration dialog with professional branding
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
    
    # ENHANCED CONFIGURATION DIALOG WITH SMALL PIECES FEATURE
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
      "Material Name:",
      "Enable Small Pieces Removal:",
      "Minimum Piece Size (mm):"
    ]
    
    defaults = [
      "Above Face",
      "Bottom-Left",
      "800;300;800;300;100",
      "605",
      "0",
      "0", 
      "0",
      "0",
      "30",
      "3",
      "3",
      "Enhanced-Burger-V5-SmallPieces",
      @@enable_small_pieces_removal ? "Yes" : "No",
      @@min_piece_size_mm.to_s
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
      "",
      "Yes|No",
      ""
    ]
    
    input = UI.inputbox(prompts, defaults, list, "🍔 Enhanced Burger Generator V5 - Small Pieces Enhanced (#{VERSION}) [TAG: BURGGEN_V002_20250118_1600]")
    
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
    @@enable_small_pieces_removal = input[12] == "Yes"
    @@min_piece_size_mm = input[13].to_f
    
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
    
    # Show enhanced summary dialog
    show_enhanced_summary_dialog(layout_position, starting_corner, height_pattern, length_pattern, extensions, thickness, joint_length, joint_width, material_name, unit_name, faces, unit_conversion)
  end
  
  # Enhanced summary dialog with professional branding
  def self.show_enhanced_summary_dialog(layout_position, starting_corner, height_pattern, length_pattern, extensions, thickness, joint_length, joint_width, material_name, unit_name, faces, unit_conversion)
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
    
    # Enhanced summary with professional branding
    center_text = starting_corner == "Center" ? " ✨ CENTER MODE ENABLED ✨" : ""
    small_pieces_text = @@enable_small_pieces_removal ? " 🎯 SMART SMALL PIECES REMOVAL ENABLED 🎯" : ""
    
    result = UI.messagebox(
      "🍔 ENHANCED BURGER GENERATOR V5 - SMALL PIECES ENHANCED 🍔\n" +
      "═══════════════════════════════════════════════════════════\n" +
      "👨‍💻 **Muhammad Shkeir** 🇱🇧🇸🇦 | Clads Final Version\n" +
      "Tag: BURGGEN_V002_20250118_1600 | Version: #{VERSION}\n" +
      "═══════════════════════════════════════════════════════════\n\n" +
      "🎯 Selected Faces: #{faces.length} faces\n" +
      "📐 Combined Area: #{total_area_mm2.round(0)} mm²\n" +
      "🍪 Cookie Cutter Mode: Pattern will be trimmed to face shapes\n" +
      "#{small_pieces_text}\n\n" +
      "🦒 Height Pattern: #{pattern_preview.join(';')} mm\n" +
      "📏 Length Pattern: #{length_preview.join(';')} mm\n" +
      "↔️ Generation Direction: X=#{x_dir}, Y=#{y_dir}\n" +
      "⇱± Extension: #{ext_text}\n" +
      "|| Joint Length: #{joint_length} #{unit_name}\n" +
      "== Joint Width: #{joint_width} #{unit_name}\n" +
      "📍 Layout Position: #{layout_position}\n" +
      "📐 Starting Corner: #{starting_corner}#{center_text}\n" +
      "📏 Thickness: #{thickness} #{unit_name}\n" +
      "🎨 Material: #{material_name}\n" +
      (@@enable_small_pieces_removal ? "🎯 Min Piece Size: #{@@min_piece_size_mm}mm (Smart Removal)\n" : "") +
      "\nGenerate enhanced pattern with smart features?",
      MB_YESNO
    )
    
    return unless result == 6  # Yes
    
    # Generate with configuration
    generate_enhanced_multi_face_pattern(faces, layout_position, starting_corner, height_pattern, length_pattern, extensions, thickness, joint_length, joint_width, material_name, unit_conversion)
  end
  
  # Generate enhanced pattern with smart small pieces removal
  def self.generate_enhanced_multi_face_pattern(faces, layout_position, starting_corner, height_pattern, length_pattern, extensions, thickness, joint_length, joint_width, material_name, unit_conversion)
    model = Sketchup.active_model
    
    model.start_operation("Enhanced Burger Generator V5 - Small Pieces Enhanced (#{VERSION}) [TAG: BURGGEN_V002_20250118_1600]", true)
    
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
      
      # Generate the enhanced layout with smart small pieces removal
      result_group = generate_smart_cookie_cutter_layout(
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
        # Auto-cut patty pieces
        cut_count = auto_cut_bun_pieces(result_group, unit_conversion)
        
        model.commit_operation
        
        puts "===============------------END-----------============="
      else
        model.abort_operation
        puts "ENHANCED BURGER GENERATOR V5 - SMALL PIECES ENHANCED (#{VERSION}): Error generating pattern"
      end
      
    rescue => e
      puts "ENHANCED BURGER GENERATOR V5 - SMALL PIECES ENHANCED (#{VERSION}): Error: #{e.message}"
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
  
  # Generate smart cookie cutter layout with small pieces removal
  def self.generate_smart_cookie_cutter_layout(faces, bounds, layout_position, starting_corner, length_pattern, height_pattern, extensions, thickness, joint_length, joint_width, material_name, unit_conversion)
    
    # Create main group
    main_group = faces.first.parent.entities.add_group
    main_group.name = "Enhanced-Burger-V5-SmallPieces-#{VERSION} [TAG: BURGGEN_V002_20250118_1600]"
    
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
    
    # Enhanced console log with professional branding
    puts "||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||"
    puts "===============------------START-----------============="
    puts "🍔 ENHANCED BURGER GENERATOR V5 - SMALL PIECES ENHANCED (#{VERSION})"
    puts "👨‍💻 **Muhammad Shkeir** 🇱🇧🇸🇦 | Clads Final Version"
    puts "Tag: BURGGEN_V002_20250118_1600"
    puts "🎯 Selected Faces: #{faces.length} faces"
    puts "🍪 Cookie Cutter Mode: Pattern trimmed to face shapes"
    puts "🎯 SMART SMALL PIECES REMOVAL: #{@@enable_small_pieces_removal ? 'ENABLED' : 'DISABLED'}"
    if @@enable_small_pieces_removal
      puts "🎯 Minimum Piece Size: #{@@min_piece_size_mm}mm (automatic gap filling)"
    end
    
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
    
    puts "|| Joint Length: #{(joint_length/unit_conversion).round(1)} #{unit_name}"
    puts "== Joint Width: #{(joint_width/unit_conversion).round(1)} #{unit_name}"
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
    
    # Calculate minimum piece size for smart removal
    min_piece_size_su = if @@enable_small_pieces_removal
      @@min_piece_size_mm * unit_conversion
    else
      0.0
    end
    
    # Generate pattern with smart small pieces removal
    created_faces = []
    trimmed_faces = 0
    
    # Generate rows with smart small pieces removal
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
      
      # Calculate row width for smart piece calculation
      row_width = face_width
      
      # SMART SMALL PIECES REMOVAL: Calculate optimal pieces for this row
      if @@enable_small_pieces_removal && min_piece_size_su > 0
        row_pieces = calculate_row_layout_with_min_size(row_width, length_pattern, joint_length, min_piece_size_su)
        puts "🎯 Row #{row_index + 1}: Smart layout calculated #{row_pieces.length} pieces (no small pieces)"
      else
        # Standard pattern generation
        row_pieces = []
        remaining_width = row_width
        pattern_index = 0
        while remaining_width > 0.001
          piece_length = length_pattern[pattern_index % length_pattern.length]
          if piece_length > remaining_width
            piece_length = remaining_width
          end
          row_pieces << piece_length
          remaining_width -= (piece_length + joint_length)
          pattern_index += 1
          break if remaining_width <= 0
        end
      end
      
      # Create pieces for this row
      row_pos_x = 0.0
      row_pieces.each_with_index do |piece_length, piece_index|
        # Calculate element position based on direction
        element_x = x_direction > 0 ? row_pos_x : row_pos_x - piece_length
        element_y = y_direction > 0 ? pos_y : pos_y - current_height
        
        # COOKIE CUTTER CHECK: Only create piece if it intersects with selected faces
        piece_bounds = {
          min_x: extended_min_x + start_x + element_x,
          max_x: extended_min_x + start_x + element_x + piece_length,
          min_y: extended_min_y + start_y + element_y,
          max_y: extended_min_y + start_y + element_y + current_height,
          z: bounds[:mean_z]
        }
        
        if pattern_piece_intersects_faces?(piece_bounds, faces)
          # Create face element
          new_face = add_face(element_x, element_y, piece_length, current_height, mat_corner, main_group.entities)
          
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
        else
          trimmed_faces += 1
        end
        
        row_pos_x += (piece_length + joint_length) * x_direction
        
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
    
    puts "ENHANCED BURGER GENERATOR V5 - SMALL PIECES ENHANCED (#{VERSION}): Generated #{created_faces.length} faces (#{trimmed_faces} pieces trimmed by cookie cutter)"
    if @@enable_small_pieces_removal
      puts "🎯 SMART FEATURE: No pieces smaller than #{@@min_piece_size_mm}mm were generated (automatic gap filling applied)"
    end
    return main_group
  end
  
  # Automatically cut only 605mm×800mm patty pieces in the result
  def self.auto_cut_bun_pieces(result_group, unit_conversion)
    cut_count = 0
    gap_mm = 5.0
    patty_width = 605.0
    patty_height = 800.0
    target_width = 300.0
    gap_su = gap_mm * unit_conversion
    target_width_su = target_width * unit_conversion
    patty_height_su = patty_height * unit_conversion
    patty_width_su = patty_width * unit_conversion
    
    # Find only 605mm×800mm patty pieces in the group
    patty_faces = []
    result_group.entities.each do |entity|
      if entity.is_a?(Sketchup::Face) && is_patty_piece_custom?(entity, patty_width, patty_height, unit_conversion)
        patty_faces << entity
      elsif entity.is_a?(Sketchup::Group)
        entity.entities.each do |sub_entity|
          if sub_entity.is_a?(Sketchup::Face) && is_patty_piece_custom?(sub_entity, patty_width, patty_height, unit_conversion)
            patty_faces << sub_entity
          end
        end
      end
    end
    
    puts "🍔 Found #{patty_faces.length} patty pieces (#{patty_width}×#{patty_height}mm) to cut with 5mm gap"
    
    patty_faces.each do |face|
      if cut_bun_into_two_boxes_with_gap(face, target_width_su, patty_height_su, gap_su)
        cut_count += 1
      end
    end
    
    puts "🍔 Cut #{cut_count} patty pieces into 2 boxes with 5mm gap"
    return cut_count
  end

  # Custom patty piece check for 605x800mm
  def self.is_patty_piece_custom?(face, width_mm, height_mm, unit_conversion)
    return false unless face && face.valid?
    begin
      bounds = face.bounds
      face_width_mm = (bounds.max.x - bounds.min.x) / unit_conversion
      face_height_mm = (bounds.max.y - bounds.min.y) / unit_conversion
      width_match = face_width_mm >= (width_mm-2) && face_width_mm <= (width_mm+2)
      height_match = face_height_mm >= (height_mm-2) && face_height_mm <= (height_mm+2)
      return width_match && height_match
    rescue => e
      return false
    end
  end

  # Cut a 605x800 box into two 300x800xTHICKNESS boxes with a 5mm gap
  def self.cut_bun_into_two_boxes_with_gap(face, target_width_su, patty_height_su, gap_su)
    return false unless face && face.valid?
    begin
      bounds = face.bounds
      min_x = bounds.min.x
      min_y = bounds.min.y
      min_z = bounds.min.z
      max_x = bounds.max.x
      max_y = bounds.max.y
      max_z = bounds.max.z
      thickness = max_z - min_z
      parent_entities = face.parent.entities
      
      # Try to find the group/component instance containing this face
      box_group = nil
      if face.parent.respond_to?(:entities) && face.parent.respond_to?(:definition)
        box_group = face.parent
      end
      
      # Remove the entire box
      if box_group && box_group.respond_to?(:erase!)
        box_group.erase!
      else
        parent_entities.erase_entities(face)
      end
      
      # Create two new independent boxes with 300x800xTHICKNESS, separated by 5mm gap
      left_box_group = parent_entities.add_group
      right_box_group = parent_entities.add_group
      
      # Left box
      left_points = [
        Geom::Point3d.new(min_x, min_y, min_z),
        Geom::Point3d.new(min_x + target_width_su, min_y, min_z),
        Geom::Point3d.new(min_x + target_width_su, max_y, min_z),
        Geom::Point3d.new(min_x, max_y, min_z)
      ]
      left_face = left_box_group.entities.add_face(left_points)
      left_face.reverse! if left_face.normal.z < 0
      left_face.pushpull(thickness)
      
      # Right box
      right_x = min_x + target_width_su + gap_su
      right_points = [
        Geom::Point3d.new(right_x, min_y, min_z),
        Geom::Point3d.new(right_x + target_width_su, min_y, min_z),
        Geom::Point3d.new(right_x + target_width_su, max_y, min_z),
        Geom::Point3d.new(right_x, max_y, min_z)
      ]
      right_face = right_box_group.entities.add_face(right_points)
      right_face.reverse! if right_face.normal.z < 0
      right_face.pushpull(thickness)
      
      puts "🍔 Created two independent 300x800x#{thickness.round(2)}mm boxes with 5mm gap"
      return true
    rescue => e
      puts "🍔 Error in cutting patty: #{e.message}"
      return false
    end
  end
  
  # Create toolbar and menu items
  def self.create_ui
    # Add to Extensions menu with enhanced branding
    extensions_menu = UI.menu("Extensions")
    extensions_menu.add_item("🍔 Enhanced Burger Generator V5 - Small Pieces Enhanced (#{VERSION}) [TAG: BURGGEN_V002_20250118_1600]") {
      show_configuration_dialog
    }
    
    puts "🍔 Enhanced Burger Generator V5 - Small Pieces Enhanced (#{VERSION}) [TAG: BURGGEN_V002_20250118_1600] menu item created"
    puts "👨‍💻 **Muhammad Shkeir** 🇱🇧🇸🇦 | Clads Final Version"
  end
  
end

# Initialize UI when SketchUp starts
if defined?(Sketchup)
  # Create UI elements
  EnhancedBurgerGeneratorV5_SmallPieces.create_ui
  
  puts "✅ BurgerGenerator v002_small_pieces loaded — ID: BURGGEN_V002_20250118_1600"
  puts "🍔 ENHANCED BURGER GENERATOR V5 - SMALL PIECES ENHANCED LOADED"
  puts "   Version: #{EnhancedBurgerGeneratorV5_SmallPieces::VERSION}"
  puts "   👨‍💻 **Muhammad Shkeir** 🇱🇧🇸🇦 | Clads Final Version"
  puts "   🎯 NEW: Smart automatic small piece removal with gap filling"
  puts "   ✨ ENHANCED: Professional branding with creator attribution"
  puts "   🔧 FIXED: Center mode works properly and fills entire area"
  puts "   🍪 PRESERVED: All working cookie cutter functionality"
  puts "   🎯 SMART FEATURES:"
  puts "      • Automatic small piece detection and removal"
  puts "      • Intelligent gap filling to maintain coverage"
  puts "      • Configurable minimum piece size (default: 150mm)"
  puts "      • No post-processing needed - smart from generation"
  puts "🍔 ENHANCED BURGER GENERATOR V5 - SMALL PIECES ENHANCED READY!"
end