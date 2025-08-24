# SIMPLIFIED OOB STONE GENERATOR
# Simplified copy of OOB with Enhanced Burger V4 (1545) controls
# Based on OOB logic but with better control and visibility
# Version: v001
# Unique Tag: SOOBSG_V001_20250118_1200

module SimplifiedStoneGenerator

  VERSION = "v001" # Updated version to reflect the organization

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

  # Face position class
  class StoneFacePosition
    attr_accessor :face
    attr_accessor :matrix
    def initialize
    end
  end

  def self.get_unit_conversion
    unit = Sketchup.active_model.options["UnitsOptions"]["LengthUnit"]
    # Conversions from inches (SketchUp internal unit) to target unit
    conversions = [1.0, 1.0/12.0, 25.4, 2.54, 0.0254]
    display_conversions = [1.0, 12.0, 1.0/25.4, 1.0/2.54, 1.0/0.0254]
    
    return display_conversions[unit] if unit >= 0 && unit <= 4
    1.0 # Default to inches if unit not found
  end
  
  # Helper to convert a value from display units to internal SketchUp units (inches)
  def self.to_internal_units(value, display_unit_type)
    case display_unit_type
    when 0 # Inches
      value
    when 1 # Feet
      value * 12.0
    when 2 # Millimeters
      value / 25.4
    when 3 # Centimeters
      value / 2.54
    when 4 # Meters
      value / 0.0254
    else
      value # Default to inches
    end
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
      new_index = (rand * max).to_i # Random integer from 0 to max-1
      result = value_array[new_index].to_f
      index = new_index
    end

    return [result, index]
  end

  # Show configuration dialog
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
    unit_type_raw = Sketchup.active_model.options["UnitsOptions"]["LengthUnit"]
    unit_name = case unit_type_raw
                when 0 then "in"
                when 1 then "ft"
                when 2 then "mm"
                when 3 then "cm"
                when 4 then "m"
                else "mm"
                end

    # Configuration dialog
    prompts = [
      "Layout Position:",
      "Starting From:",
      "First Row Height:",
      "Remove Small Pieces (<100#{unit_name}):",
      "Thickness (#{unit_name}):",
      "Joint Length (#{unit_name}):",
      "Joint Width (#{unit_name}):",
      "Material Name:"
    ]

    defaults = [
      "Above Face",
      "Bottom-Left",
      "450",
      "Yes",
      "30",
      "3",
      "3",
      "StonePattern"
    ]

    list = [
      "Above Face|Below Face|On Face",
      "Bottom-Left|Bottom-Right|Top-Left|Top-Right|Center",
      "450|300|150",
      "Yes|No",
      "",
      "",
      "",
      ""
    ]

    input = UI.inputbox(prompts, defaults, list, "🏗️ Simplified OOB Stone Generator #{VERSION} [TAG: SOOBSG_V001_20250118_1200]")

    return unless input

    # Parse inputs (convert to internal units where necessary)
    layout_position = input[0]
    starting_from = input[1]
    first_row_height_display = input[2].to_f
    remove_small_pieces = input[3] == "Yes"
    thickness_display = input[4].to_f
    joint_length_display = input[5].to_f
    joint_width_display = input[6].to_f
    material_name = input[7]
    
    # Convert all user-inputted dimensions from their display units to SketchUp's internal inches
    first_row_height_internal = to_internal_units(first_row_height_display, unit_type_raw)
    thickness_internal = to_internal_units(thickness_display, unit_type_raw)
    joint_length_internal = to_internal_units(joint_length_display, unit_type_raw)
    joint_width_internal = to_internal_units(joint_width_display, unit_type_raw)

    # Generate directly
    generate_stone_pattern(
      face,
      layout_position,
      starting_from,
      first_row_height_internal,
      remove_small_pieces,
      thickness_internal,
      joint_length_internal,
      joint_width_internal,
      material_name,
      unit_type_raw
    )
  end

  # Generate stone pattern (simplified version)
  def self.generate_stone_pattern(face, layout_position, starting_from, first_row_height_internal, remove_small_pieces, thickness_internal, joint_length_internal, joint_width_internal, material_name, unit_type_raw)
    model = Sketchup.active_model

    model.start_operation("Simplified OOB Stone Generator #{VERSION} [TAG: SOOBSG_V001_20250118_1200]", true)

    begin
      # Convert default length/height values to SketchUp internal units (inches)
      length_values_mm = [800, 900, 1000, 1100, 1200]
      height_values_mm = [450, 150, 300]
      
      length_values_su = length_values_mm.map { |v| to_internal_units(v, 2) }
      height_values_su = height_values_mm.map { |v| to_internal_units(v, 2) }
      
      # Find starting height index from the _internal_ first_row_height
      start_index = 0
      height_values_su.each_with_index do |h, i|
        if (h - first_row_height_internal).abs < 0.001
          start_index = i
          break
        end
      end

      # Create height pattern starting from chosen height
      height_pattern = []
      3.times do |i|
        height_pattern << height_values_su[(start_index + i) % height_values_su.length]
      end

      # Get face properties
      face_bb = face.bounds
      face_transform = face.transformation
      face_width_local = face_bb.width
      face_height_local = face_bb.height
      local_origin = face_bb.min
      
      # Create main group
      main_group = face.parent.entities.add_group
      main_group.name = "Stone-Pattern-#{VERSION} [TAG: SOOBSG_V001_20250118_1200]"
      
      # Calculate starting position
      start_config = calculate_stone_starting_config(starting_from, face_width_local, face_height_local, length_values_su[0])
      
      # Get face normal and create coordinate system
      longest_edge = StoneGeomTools.getLongestEdge(face)
      if longest_edge
        vect_x_layout = longest_edge.line[1].normalize
      else
        vect_x_layout = Geom::Vector3d.new(1,0,0)
      end
      
      normal = face.normal
      vect_y_layout = vect_x_layout.cross(normal).normalize
      
      # Create transformation matrix
      pattern_local_start = local_origin.offset(
        vect_x_layout.transform(face_transform).length * start_config[:offset][0],
        vect_y_layout.transform(face_transform).length * start_config[:offset][1]
      )
      
      pattern_local_start = pattern_local_start.offset(
        vect_x_layout.transform(face_transform),
        start_config[:center_offset_x]
      )
      
      mat_corner = Geom::Transformation.axes(
        pattern_local_start.transform(face_transform),
        vect_x_layout.transform(face_transform).normalize,
        vect_y_layout.transform(face_transform).normalize,
        normal.transform(face_transform).normalize
      )

      # Create material
      material = create_stone_materials(material_name)
      
      # Get current unit name for logging
      display_unit_name = case unit_type_raw
                          when 0 then "in"
                          when 1 then "ft"
                          when 2 then "mm"
                          when 3 then "cm"
                          when 4 then "m"
                          else "units"
                          end
      
      puts "🏗️ SIMPLIFIED OOB STONE GENERATOR #{VERSION} [TAG: SOOBSG_V001_20250118_1200] - CONFIGURATION:"
      puts "   Layout Position: #{layout_position}"
      puts "   Starting From: #{starting_from}"
      puts "   Remove Small Pieces: #{remove_small_pieces ? 'Yes' : 'No'}"
      puts "   Face Size: #{(face_width_local * get_unit_conversion()).round(2)} × #{(face_height_local * get_unit_conversion()).round(2)} #{display_unit_name}"
      puts "   Thickness: #{(thickness_internal * get_unit_conversion()).round(2)} #{display_unit_name}"
      puts "   Joint Length: #{(joint_length_internal * get_unit_conversion()).round(2)} #{display_unit_name}"
      puts "   Joint Width: #{(joint_width_internal * get_unit_conversion()).round(2)} #{display_unit_name}"
      puts "   Material: #{material_name}"
      
      # Generate pattern
      pos_x_layout = 0.0
      pos_y_layout = 0.0
      height_index = 0
      length_index = 0
      
      created_faces = []
      
      # Adjust initial positions based on starting_from
      if start_config[:x_dir] < 0
        pos_x_layout = face_width_local
      end
      if start_config[:y_dir] < 0
        pos_y_layout = face_height_local
      end
      
      # Generate rows
      while (start_config[:y_dir] > 0 ? pos_y_layout < face_height_local : pos_y_layout > -joint_width_internal)
        
        # Get current height
        current_height = height_pattern[height_index % height_pattern.length]
        height_index += 1
        
        # Check Y bounds and adjust current_height if it exceeds face height
        effective_height = current_height
        if start_config[:y_dir] > 0
          if (pos_y_layout + current_height) > face_height_local + joint_width_internal
            effective_height = face_height_local - pos_y_layout
            if effective_height < (10.0 * to_internal_units(1.0, unit_type_raw))
              break
            end
          end
        else
          if (pos_y_layout - current_height) < -joint_width_internal
            effective_height = pos_y_layout
            if effective_height < (10.0 * to_internal_units(1.0, unit_type_raw))
              break
            end
          end
        end
        
        # Generate elements in row
        row_pos_x_layout = pos_x_layout
        row_length_index = length_index
        
        while (start_config[:x_dir] > 0 ? row_pos_x_layout < face_width_local : row_pos_x_layout > -joint_length_internal)
          
          # Get next length (random)
          result = get_next_stone_value(length_values_su, row_length_index, 1.0)
          current_length = result[0]
          row_length_index = result[1]
          
          # Check X bounds and adjust current_length if it exceeds face width
          effective_length = current_length
          if start_config[:x_dir] > 0
            if (row_pos_x_layout + current_length) > face_width_local + joint_length_internal
              effective_length = face_width_local - row_pos_x_layout
              if effective_length < (10.0 * to_internal_units(1.0, unit_type_raw))
                break
              end
            end
          else
            if (row_pos_x_layout - current_length) < -joint_length_internal
              effective_length = row_pos_x_layout
              if effective_length < (10.0 * to_internal_units(1.0, unit_type_raw))
                break
              end
            end
          end
          
          # Calculate element position
          element_x_for_add = start_config[:x_dir] > 0 ? row_pos_x_layout : row_pos_x_layout - effective_length
          element_y_for_add = start_config[:y_dir] > 0 ? pos_y_layout : pos_y_layout - effective_height
          
          # Create stone element
          new_face = add_stone_face(element_x_for_add, element_y_for_add, effective_length, effective_height, mat_corner, main_group.entities)
          
          if new_face
            new_face.material = material
            new_face.back_material = material
            created_faces << new_face
            
            # Add thickness using pushpull
            if thickness_internal > 0.001
              begin
                if layout_position == "Below Face"
                  new_face.pushpull(-thickness_internal)
                else
                  new_face.pushpull(thickness_internal)
                end
              rescue => e
                puts "   Warning: Could not add thickness to stone element: #{e.message}"
              end
            end
          end
          
          row_pos_x_layout += (effective_length + joint_length_internal) * start_config[:x_dir]
          
          # Break conditions for the inner loop
          if (start_config[:x_dir] > 0 && row_pos_x_layout >= face_width_local + joint_length_internal/2.0) ||
             (start_config[:x_dir] < 0 && row_pos_x_layout <= -joint_length_internal/2.0)
            break
          end
        end
        
        # Update for next row
        length_index = row_length_index
        pos_y_layout += (effective_height + joint_width_internal) * start_config[:y_dir]
        
        # Break conditions for the outer loop
        if (start_config[:y_dir] > 0 && pos_y_layout >= face_height_local + joint_width_internal/2.0) ||
           (start_config[:y_dir] < 0 && pos_y_layout <= -joint_width_internal/2.0)
          break
        end
      end
      
      puts "SIMPLIFIED OOB STONE GENERATOR #{VERSION} [TAG: SOOBSG_V001_20250118_1200]: Generated #{created_faces.length} stone elements."

      # Ensure visibility
      main_group.visible = true
      main_group.entities.each { |entity| entity.visible = true if entity.valid? }

      model.commit_operation

      # Select the result for visibility
      model.selection.clear
      model.selection.add(main_group)

      puts "SIMPLIFIED OOB STONE GENERATOR #{VERSION} [TAG: SOOBSG_V001_20250118_1200]: Pattern generation complete - #{created_faces.length} stones created"

    rescue => e
      puts "SIMPLIFIED OOB STONE GENERATOR #{VERSION} [TAG: SOOBSG_V001_20250118_1200]: Error: #{e.message}"
      puts e.backtrace
      model.abort_operation
    end
  end

  # Calculate starting configuration
  def self.calculate_stone_starting_config(starting_from, face_width, face_height, first_stone_length)
    case starting_from
    when "Bottom-Left"
      return { offset: [0.0, 0.0], x_dir: 1, y_dir: 1, center_offset_x: 0.0 }
    when "Bottom-Right"
      return { offset: [face_width, 0.0], x_dir: -1, y_dir: 1, center_offset_x: 0.0 }
    when "Top-Left"
      return { offset: [0.0, face_height], x_dir: 1, y_dir: -1, center_offset_x: 0.0 }
    when "Top-Right"
      return { offset: [face_width, face_height], x_dir: -1, y_dir: -1, center_offset_x: 0.0 }
    when "Center"
      center_offset = -0.5 * first_stone_length
      return { offset: [0.0, 0.0], x_dir: 1, y_dir: 1, center_offset_x: center_offset }
    else
      return { offset: [0.0, 0.0], x_dir: 1, y_dir: 1, center_offset_x: 0.0 }
    end
  end
  
end

# Add menu item
unless file_loaded?(__FILE__)
  extensions_menu = UI.menu("Extensions")
  extensions_menu.add_item("��️ Simplified OOB Stone Generator #{SimplifiedStoneGenerator::VERSION} [TAG: SOOBSG_V001_20250118_1200]") { SimplifiedStoneGenerator.show_stone_configuration_dialog }
  file_loaded(__FILE__)
end

puts "✅ SimplifiedOOBStoneGenerator v001 loaded — ID: SOOBSG_V001_20250118_1200"
puts "🏗️ SIMPLIFIED OOB STONE GENERATOR LOADED - Version: #{SimplifiedStoneGenerator::VERSION}"
puts "   Based on: OOB layout logic (simplified with proper cutting)"
puts "   Controls: Enhanced Burger Generator V4 (1545) style"
puts "   Lengths: 800;900;1000;1100;1200 (units auto-detected)"
puts "   Heights: 450;150;300 (units auto-detected, controllable start)"
puts "   Fixed: Unit conversion, visibility issues, AND PRECISION CUTTING!"