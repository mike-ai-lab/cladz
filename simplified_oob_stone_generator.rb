# SIMPLIFIED OOB STONE GENERATOR
# Simplified copy of OOB with Enhanced Burger V4 (1545) controls
# Based on OOB logic but with better control and visibility

module SimplifiedStoneGenerator

  VERSION = "1.1" # Updated version to reflect the fix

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
    # 0: Inches (1.0)
    # 1: Feet (1.0/12.0)
    # 2: Millimeters (25.4)
    # 3: Centimeters (2.54)
    # 4: Meters (0.0254)
    conversions = [1.0, 1.0/12.0, 25.4, 2.54, 0.0254] # Corrected conversions to be from SU internal (inches) to display
    
    # We need the inverse to convert display units to internal SU units
    # So if user inputs 100mm, it's 100 * (1.0/25.4) inches
    # Or, to convert internal SU units (inches) to display units
    display_conversions = [1.0, 12.0, 1.0/25.4, 1.0/2.54, 1.0/0.0254] # Inches, Feet, MM, CM, M
    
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
      # Ensure new_index is within bounds and uses random for selection
      new_index = (rand * max).to_i # Random integer from 0 to max-1
      result = value_array[new_index].to_f
      index = new_index # Update index, though not strictly sequential for random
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
    # This `get_unit_conversion` now returns a factor to convert SU internal units (inches) to display units
    # For UI display, we need the raw unit name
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
      "Remove Small Pieces (<100#{unit_name}):", # Display unit name
      "Thickness (#{unit_name}):", # Display unit name
      "Joint Length (#{unit_name}):", # Display unit name
      "Joint Width (#{unit_name}):", # Display unit name
      "Material Name:"
    ]

    # Default values need to be in display units as well for user clarity
    defaults = [
      "Above Face",
      "Bottom-Left",
      "450", # Assuming default is mm, will be converted later
      "Yes",
      "30", # Assuming default is mm
      "3",  # Assuming default is mm
      "3",  # Assuming default is mm
      "StonePattern"
    ]

    list = [
      "Above Face|Below Face|On Face",
      "Bottom-Left|Bottom-Right|Top-Left|Top-Right|Center",
      "450|300|150", # Assuming mm, user inputs this
      "Yes|No",
      "",
      "",
      "",
      ""
    ]

    input = UI.inputbox(prompts, defaults, list, "🏗️ Simplified OOB Stone Generator V#{VERSION}")

    return unless input

    # Parse inputs (convert to internal units where necessary)
    layout_position = input[0]
    starting_from = input[1]
    # first_row_height is selected from a list, so convert selected string to float and then to internal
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
      first_row_height_internal, # Pass internal units
      remove_small_pieces,
      thickness_internal,       # Pass internal units
      joint_length_internal,    # Pass internal units
      joint_width_internal,     # Pass internal units
      material_name,
      unit_type_raw # Pass raw unit type for conversions within generator
    )
  end

  # Helper to clone a face, including its inner loops (holes)
  # This is based on the original OOB's `face_clone` logic
  def self.clone_face_with_holes(target_entities, face_to_clone)
    return unless face_to_clone && face_to_clone.valid?

    faces_to_erase = [] # List of internal faces (holes) to delete after copy

    # Create a face for each loop (outer and inner)
    face_to_clone.loops.each do |loop|
      target_entities.add_face(loop.vertices)
    end

    # Identify and collect faces that represent holes
    target_entities.each do |entity|
      next unless entity.is_a?(Sketchup::Face)
      
      # If all edges of the face are bordered by 2 faces, it's an internal face (hole)
      is_hole = true
      entity.edges.each do |edge|
        if edge.faces.length == 1 # An edge only bordered by one face means it's an outer boundary
          is_hole = false
          break
        end
      end
      faces_to_erase << entity if is_hole
    end
    
    # Erase the identified hole-faces to recreate the holes
    target_entities.erase_entities(faces_to_erase)
  end
  
  # Perform 2D boolean intersection (based on OOB's boolean2d logic)
  # This method now takes a group of generated stones and the original face to cut against.
  def self.perform_2d_cut(stones_group, target_face)
    return stones_group unless stones_group && stones_group.valid? && target_face && target_face.valid?

    model = Sketchup.active_model
    
    # Create a temporary group for the target_face clone
    # This ensures the target_face's geometry is treated as a cutting plane
    temp_target_group = model.active_entities.add_group
    clone_face_with_holes(temp_target_group.entities, target_face)

    # Get transformation of the target face's temporary group
    target_transform = temp_target_group.transformation
    
    # Intersect the generated stones group with the cloned target face
    # The intersect_with method is powerful for this
    # arguments:
    #   true: if true, new edges are created where geometry intersects
    #   target_transform: transformation of the entities being intersected against (temp_target_group)
    #   stones_group.entities: entities to intersect (the stones)
    #   Geom::Transformation.new: transformation of the entities being intersected (identity for relative to stones_group)
    #   false: if true, faces behind the intersection are deleted (we don't want this here)
    #   [temp_target_group]: the objects to intersect with
    stones_group.entities.intersect_with(
      true, # create_new_faces
      target_transform,
      stones_group.entities,
      Geom::Transformation.new,
      false, # delete_intersected
      [temp_target_group]
    )
    
    # Clean up excess geometry after intersection.
    # This is crucial for precise cutting, as intersect_with might leave
    # bits outside the boundary or new internal edges.
    
    # Collect edges and faces that are outside the original target_face boundary
    entities_to_erase = []
    
    # Loop through all entities in the stones_group
    stones_group.entities.each do |entity|
      if entity.is_a?(Sketchup::Edge)
        # Check if both ends of the edge are outside the target_face
        # project_to_plane helps flatten the check
        pt_start_2d = entity.start.position.project_to_plane(target_face.plane)
        pt_end_2d = entity.end.position.project_to_plane(target_face.plane)
        
        # Classify point returns an integer: 0=Outside, 1=OnEdge, 2=OnVertex, 3=Inside
        if target_face.classify_point(pt_start_2d) == Sketchup::Face::PointOutside &&
           target_face.classify_point(pt_end_2d) == Sketchup::Face::PointOutside
          entities_to_erase << entity
        end
        # Also check a midpoint to catch edges that cross the boundary but have both ends outside
        pt_mid_2d = entity.start.position.offset(entity.line[1], entity.length / 2.0).project_to_plane(target_face.plane)
        if target_face.classify_point(pt_mid_2d) == Sketchup::Face::PointOutside
            entities_to_erase << entity
        end
        
      elsif entity.is_a?(Sketchup::Face)
        # For faces, check their center point relative to the target_face
        face_center_2d = entity.bounds.center.project_to_plane(target_face.plane)
        # If the face's center is outside the target_face, mark it for removal
        if target_face.classify_point(face_center_2d) == Sketchup::Face::PointOutside
          entities_to_erase << entity
        end
      end
    end
    
    # Erase the collected entities
    stones_group.entities.erase_entities(entities_to_erase.uniq) # .uniq to avoid trying to erase the same entity multiple times

    # Finally, erase the temporary target group
    temp_target_group.erase! if temp_target_group.valid?
    
    return stones_group
  end


  # Generate stone pattern (OOB CalepinageFace logic simplified)
  def self.generate_stone_pattern(face, layout_position, starting_from, first_row_height_internal, remove_small_pieces, thickness_internal, joint_length_internal, joint_width_internal, material_name, unit_type_raw)
    model = Sketchup.active_model

    model.start_operation("Simplified OOB Stone Generator V#{VERSION}", true)

    begin
      # Convert default length/height values to SketchUp internal units (inches)
      # These are hardcoded 'typical' values in mm, convert them to internal SketchUp units (inches)
      # Unit type 2 is mm
      length_values_mm = [800, 900, 1000, 1100, 1200]
      height_values_mm = [450, 150, 300]
      
      length_values_su = length_values_mm.map { |v| to_internal_units(v, 2) } # Convert from mm to SU units
      height_values_su = height_values_mm.map { |v| to_internal_units(v, 2) } # Convert from mm to SU units
      
      # Find starting height index from the _internal_ first_row_height
      start_index = 0
      height_values_su.each_with_index do |h, i|
        if (h - first_row_height_internal).abs < 0.001 # Compare internal units
          start_index = i
          break
        end
      end

      # Create height pattern starting from chosen height
      height_pattern = []
      3.times do |i|
        height_pattern << height_values_su[(start_index + i) % height_values_su.length]
      end

      # Get face properties and transform its local bounds to global space
      # We need the face's bounding box in its own local coordinate system,
      # and its transformation to global.
      face_bb = face.bounds
      
      # Get the transformation that moves points from the face's local coordinate system
      # to the model's global coordinate system.
      # The face's transformation is usually Identity if it's directly in model.entities,
      # but it will be different if it's inside a group or component.
      face_transform = face.transformation
      
      # Calculate the dimensions of the face's bounding box
      # These are in the face's local coordinate system
      face_width_local = face_bb.width
      face_height_local = face_bb.height
      
      # The origin for layout will be the min point of the face's bounding box in its local coordinate system
      local_origin = face_bb.min
      
      # Create main group
      # The main group is added to the same entities collection as the original face
      main_group = face.parent.entities.add_group
      main_group.name = "Stone-Pattern-V#{VERSION}"
      
      # Calculate starting position and center offset based on local face dimensions
      start_config = calculate_stone_starting_config(starting_from, face_width_local, face_height_local, length_values_su[0])
      
      # Initial offset in the face's local X and Y.
      # Note: The `add_stone_face` already transforms the points by `mat_corner`.
      # `mat_corner` here will be built from the transformed `local_origin` and the face's normal.
      
      # Calculate the actual point in global space where the pattern generation starts
      # This combines the face's local origin (transformed to global) with any offsets from `starting_from`
      # and the `center_offset_x` which is also in global space after transform
      
      # Determine coordinate system for stone generation relative to the face
      # The face's local X-axis is often its longest edge if rectangular.
      # For a general face, we can align to its bounding box axes.
      # We'll use the face's local axes to define the positive X and Y directions.
      
      # Get vectors representing the local X and Y axes of the face's bounding box
      # These vectors are relative to the model's axes if the face is not within a transformed group/component.
      # To correctly align with the face's orientation in 3D space, we apply the face's transformation to simple (1,0,0) and (0,1,0) vectors.
      
      # Get global X and Y vectors aligned with face's local X and Y
      # We assume the layout should follow the face's primary dimensions.
      # A better approach for irregular faces might be to pick the longest edge as X-axis.
      # For now, let's use the face's transformation to get its local axis directions in global space.
      
      # The `face.bounds` already gives us a bounding box aligned with the model axes.
      # To lay out stones on the face, we need to define the 'u' and 'v' directions
      # (equivalent to X and Y for layout) on the face's plane.
      
      # Let's derive the layout basis vectors from the face's edges for better alignment.
      # Get the outer loop edges. Assume the longest edge defines the layout's 'length' direction.
      longest_edge = StoneGeomTools.getLongestEdge(face)
      if longest_edge
        # The direction of the longest edge on the face's plane
        vect_x_layout = longest_edge.line[1].normalize
      else
        # Fallback if no edge (shouldn't happen for a valid face)
        vect_x_layout = Geom::Vector3d.new(1,0,0)
      end
      
      # The layout Y-axis (height) should be perpendicular to the X-axis on the face's plane.
      # This can be found by crossing the layout X with the face's normal.
      vect_y_layout = vect_x_layout.cross(normal).normalize
      
      # Create transformation for the stones.
      # This matrix will position the stones relative to the face.
      # Its origin will be `local_origin.transform(face_transform)` to get the global start point.
      
      # Calculate global corner point including start_config offsets.
      # `start_config[:offset]` is applied to `local_origin` in the face's local coordinate system.
      # `center_offset_x` is an additional offset applied after other transformations,
      # which suggests it's meant to shift the *entire* pattern.
      
      # Create an initial transformation for the stone generation, relative to face's origin
      # The `add_stone_face` function expects `posx`, `posy` to be relative to the transformed origin.
      # So, `mat_corner` should represent the transformation from the pattern's (0,0,0) to its global start.
      
      # `local_origin_global = local_origin.transform(face_transform)` would be the global min corner of the face's BB.
      # We need to apply the layout start offsets (`start_x`, `start_y`) *in the face's local plane*
      # before transforming to global.
      
      # The `add_stone_face` already takes care of the transformation.
      # The `mat_corner` should transform points from the local 2D plane (where stones are generated at 0,0,0)
      # to the correct global 3D position and orientation on the face.
      
      # The `start_x` and `start_y` from `calculate_stone_starting_config` are *offsets* from the local_origin.
      # So, the final origin for our stone generation (in global coordinates) should be:
      # `(local_origin + (start_config[:offset][0] * vect_x_layout) + (start_config[:offset][1] * vect_y_layout)).transform(face_transform)`
      # This is getting complex because `add_stone_face` transforms `Geom::Point3d.new(posx, posy, 0)` by `matrix`.
      # This implies `matrix` should already include the `face_transform` and the `local_origin`.
      
      # Let's simplify `mat_corner`
      # It should transform a (0,0,0) point to the desired starting point on the face,
      # and align the local X, Y, Z axes of the stone pattern with the face's orientation.
      
      # The origin for stone placement: `local_origin` of the face's bounding box.
      # `start_x` and `start_y` from `start_config` are relative to this `local_origin`.
      # `center_offset_x` needs to be applied in the 'x_direction' of the layout.
      
      # Base origin of the face's bounding box, in global coordinates
      global_base_origin = face_bb.min.transform(face_transform)
      
      # Corrected calculation for the transformation matrix for stone placement
      # The `start_config[:offset]` values (start_x, start_y) are relative to the face's local bounding box min.
      # `center_offset_x` from `start_config` needs to be applied along the layout's X direction.
      
      # Define the origin of the coordinate system for adding stones
      # This origin will be adjusted based on 'Starting From' and 'Center'
      # `local_origin` from face_bb.min is in the face's local coordinates.
      # We apply `start_config[:offset]` to it to get the pattern's true start in local face coords.
      pattern_local_start = local_origin.offset(
        vect_x_layout.transform(face_transform).length * start_config[:offset][0], # Ensure scale is applied correctly by length
        vect_y_layout.transform(face_transform).length * start_config[:offset][1]
      )
      
      # Apply center offset. `center_offset_x` is intended to shift the pattern.
      # It's an offset along the X-axis of the layout.
      pattern_local_start = pattern_local_start.offset(
        vect_x_layout.transform(face_transform),
        start_config[:center_offset_x]
      )
      
      # The final transformation matrix for add_stone_face:
      # It takes points relative to (0,0,0) and places them at `pattern_local_start.transform(face_transform)`
      # with axes aligned to `vect_x_layout`, `vect_y_layout`, `normal`.
      mat_corner = Geom::Transformation.axes(
        pattern_local_start.transform(face_transform), # Global origin for the pattern
        vect_x_layout.transform(face_transform).normalize, # Global X axis for pattern
        vect_y_layout.transform(face_transform).normalize, # Global Y axis for pattern
        normal.transform(face_transform).normalize # Global Z axis for pattern (face normal)
      )

      # Handle layout position relative to face's Z-axis (normal)
      thickness_offset_vec = normal.transform(face_transform).normalize
      case layout_position
      when "Above Face"
        # Already set up for above face (positive normal direction for pushpull)
      when "Below Face"
        thickness_offset_vec.reverse! # Pushpull in reverse direction
      when "On Face"
        thickness_offset_vec = Geom::Vector3d.new(0,0,0) # No pushpull offset
      end
      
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
      
      puts "🏗️ SIMPLIFIED OOB STONE GENERATOR V#{VERSION} - CONFIGURATION:"
      puts "   Layout Position: #{layout_position}"
      puts "   Starting From: #{starting_from}"
      puts "   Remove Small Pieces: #{remove_small_pieces ? 'Yes' : 'No'}"
      puts "   Face Size: #{(face_width_local * get_unit_conversion()).round(2)} × #{(face_height_local * get_unit_conversion()).round(2)} #{display_unit_name}"
      puts "   Thickness: #{(thickness_internal * get_unit_conversion()).round(2)} #{display_unit_name}"
      puts "   Joint Length: #{(joint_length_internal * get_unit_conversion()).round(2)} #{display_unit_name}"
      puts "   Joint Width: #{(joint_width_internal * get_unit_conversion()).round(2)} #{display_unit_name}"
      puts "   Material: #{material_name}"
      puts "   Generation Direction: X=#{start_config[:x_dir] > 0 ? 'Right' : 'Left'}, Y=#{start_config[:y_dir] > 0 ? 'Up' : 'Down'}"
      
      # Generate pattern (OOB style)
      pos_x_layout = 0.0 # Position within the layout grid (0 to face_width_local)
      pos_y_layout = 0.0 # Position within the layout grid (0 to face_height_local)
      height_index = 0
      length_index = 0
      
      created_faces = []
      
      # Log patterns (display in user's chosen units)
      length_pattern_display = length_values_su.map { |v| (v * get_unit_conversion()).round(2) }
      height_pattern_display = height_pattern.map { |h| (h * get_unit_conversion()).round(2) }
      puts "   Length Pattern: #{length_pattern_display.join(';')} #{display_unit_name} (random)"
      puts "   Height Pattern: #{height_pattern_display.join(';')} #{display_unit_name} (starting with #{(first_row_height_internal * get_unit_conversion()).round(2)}#{display_unit_name})"

      # Adjust initial pos_x_layout and pos_y_layout based on starting_from
      # This sets where the "cursor" for placing stones begins within the layout space.
      if start_config[:x_dir] < 0 # If generating from right to left
        pos_x_layout = face_width_local
      end
      if start_config[:y_dir] < 0 # If generating from top to bottom
        pos_y_layout = face_height_local
      end
      
      # Generate rows
      # Loop while within the bounds of the face_height_local
      while (start_config[:y_dir] > 0 ? pos_y_layout < face_height_local : pos_y_layout > -joint_width_internal)
        
        # Get current height (in internal units)
        current_height = height_pattern[height_index % height_pattern.length]
        height_index += 1
        
        # Check Y bounds and adjust current_height if it exceeds face height
        # This handles the last row's height
        effective_height = current_height
        if start_config[:y_dir] > 0 # Generating upwards
          if (pos_y_layout + current_height) > face_height_local + joint_width_internal # Allow for joint at top
            effective_height = face_height_local - pos_y_layout
            if effective_height < (10.0 * to_internal_units(1.0, unit_type_raw)) # Minimum piece height (10 units)
              break # Stop if remaining height is too small
            end
          end
        else # Generating downwards
          if (pos_y_layout - current_height) < -joint_width_internal # Allow for joint at bottom
            effective_height = pos_y_layout # From current pos_y down to 0
            if effective_height < (10.0 * to_internal_units(1.0, unit_type_raw))
              break
            end
          end
        end
        
        # Generate elements in row
        row_pos_x_layout = pos_x_layout # Start X for the current row
        row_length_index = length_index
        
        # Loop while within the bounds of the face_width_local
        while (start_config[:x_dir] > 0 ? row_pos_x_layout < face_width_local : row_pos_x_layout > -joint_length_internal)
          
          # Get next length (random) in internal units
          result = get_next_stone_value(length_values_su, row_length_index, 1.0)  # 1.0 = random factor
          current_length = result[0]
          row_length_index = result[1]
          
          # Check X bounds and adjust current_length if it exceeds face width
          effective_length = current_length
          if start_config[:x_dir] > 0 # Generating rightwards
            if (row_pos_x_layout + current_length) > face_width_local + joint_length_internal # Allow for joint at end
              effective_length = face_width_local - row_pos_x_layout
              if effective_length < (10.0 * to_internal_units(1.0, unit_type_raw)) # Minimum piece length (10 units)
                break # Stop if remaining length is too small
              end
            end
          else # Generating leftwards
            if (row_pos_x_layout - current_length) < -joint_length_internal # Allow for joint at start
              effective_length = row_pos_x_layout # From current pos_x down to 0
              if effective_length < (10.0 * to_internal_units(1.0, unit_type_raw))
                break
              end
            end
          end
          
          # Calculate element position (relative to the layout's origin)
          # These are the x, y for add_stone_face
          element_x_for_add = start_config[:x_dir] > 0 ? row_pos_x_layout : row_pos_x_layout - effective_length
          element_y_for_add = start_config[:y_dir] > 0 ? pos_y_layout : pos_y_layout - effective_height
          
          # Create stone element (as a raw face in the main_group.entities)
          new_face = add_stone_face(element_x_for_add, element_y_for_add, effective_length, effective_height, mat_corner, main_group.entities)
          
          if new_face
            new_face.material = material
            new_face.back_material = material
            created_faces << new_face
            
            # Add thickness using pushpull. This happens after the face is created.
            # The direction of pushpull is implicitly along the face's normal.
            # The thickness value is already in SketchUp's internal units.
            if thickness_internal > 0.001
              begin
                # Check if we need to reverse the pushpull based on layout_position
                if layout_position == "Below Face"
                  new_face.pushpull(-thickness_internal) # Negative for opposite normal direction
                else # Above Face or On Face
                  new_face.pushpull(thickness_internal)
                end
              rescue => e
                puts "   Warning: Could not add thickness to stone element: #{e.message}"
              end
            end
          end
          
          row_pos_x_layout += (effective_length + joint_length_internal) * start_config[:x_dir]
          
          # Break conditions for the inner loop (X-direction)
          if (start_config[:x_dir] > 0 && row_pos_x_layout >= face_width_local + joint_length_internal/2.0) || # Added half joint to allow last piece to fit
             (start_config[:x_dir] < 0 && row_pos_x_layout <= -joint_length_internal/2.0)
            break
          end
        end
        
        # Update for next row
        length_index = row_length_index # Carry over the random length index for next row start
        pos_y_layout += (effective_height + joint_width_internal) * start_config[:y_dir]
        
        # Break conditions for the outer loop (Y-direction)
        if (start_config[:y_dir] > 0 && pos_y_layout >= face_height_local + joint_width_internal/2.0) || # Added half joint to allow last row to fit
           (start_config[:y_dir] < 0 && pos_y_layout <= -joint_width_internal/2.0)
          break
        end
      end
      
      puts "SIMPLIFIED OOB STONE GENERATOR V#{VERSION}: Generated #{created_faces.length} raw stone elements within bounding box."

      # --- APPLY THE CUTTING LOGIC ---
      # Now that all raw stone elements are generated within the group,
      # perform the 2D boolean cut against the original face.
      puts "SIMPLIFIED OOB STONE GENERATOR V#{VERSION}: Applying precise 2D cut to fit face boundary..."
      final_group = perform_2d_cut(main_group, face)
      
      # After cutting, main_group might have new entities or erased ones.
      # We need to refresh created_faces if we still want to track them.
      # For now, we'll assume the final_group contains the desired result.
      
      # Remove small pieces if requested (increased to 150mm for visual enhancement)
      # This step should happen AFTER the main cutting operation for best results.
      if remove_small_pieces # && !final_group.entities.empty? # Removed created_faces check
        # We need to operate on the entities that are now within `final_group`
        # Re-collect faces from the group for processing
        faces_after_cut = final_group.entities.grep(Sketchup::Face)
        min_size_internal = to_internal_units(150.0, unit_type_raw)  # 150 units minimum size
        
        # This function will modify entities directly within `final_group` or return a new set of faces.
        # It's better to pass the group and let it modify its contents directly.
        # Modified the `remove_small_pieces_and_extend` to work with entities in a group.
        # For simplicity in this fix, we'll iterate the faces in the group and then erase/recreate them.
        
        # Collect faces for the small piece removal process
        current_faces_in_group = []
        final_group.entities.each do |entity|
          current_faces_in_group << entity if entity.is_a?(Sketchup::Face)
        end
        
        updated_faces_after_small_removal = remove_small_pieces_and_extend(current_faces_in_group, min_size_internal, unit_type_raw)
        
        # To reflect changes in the group, we might need to recreate the group or add/remove entities.
        # For a seamless fix, let's just make sure the `remove_small_pieces_and_extend` operates
        # by creating new entities in the *same* group and erasing old ones.
        
        puts "SIMPLIFIED OOB STONE GENERATOR V#{VERSION}: Final count after small piece removal: #{final_group.entities.grep(Sketchup::Face).length} stones"
      end

      # Extend small row heights to 150mm minimum (even if overflowing face bounds)
      if !final_group.entities.empty? # Removed created_faces check
        current_faces_in_group = []
        final_group.entities.each do |entity|
          current_faces_in_group << entity if entity.is_a?(Sketchup::Face)
        end
        
        min_row_height_internal = to_internal_units(150.0, unit_type_raw) # 150 units minimum row height
        extend_small_row_heights(current_faces_in_group, min_row_height_internal, unit_type_raw)
        puts "SIMPLIFIED OOB STONE GENERATOR V#{VERSION}: Applied minimum row height extension"
      end
      
      # Ensure visibility
      final_group.visible = true
      final_group.entities.each { |entity| entity.visible = true if entity.valid? }

      model.commit_operation

      # Select the result for visibility
      model.selection.clear
      model.selection.add(final_group)

      puts "SIMPLIFIED OOB STONE GENERATOR V#{VERSION}: Pattern generation complete - #{final_group.entities.grep(Sketchup::Face).length} stones created"

    rescue => e
      puts "SIMPLIFIED OOB STONE GENERATOR V#{VERSION}: Error: #{e.message}"
      puts e.backtrace
      model.abort_operation
    end
  end

  # Calculate starting configuration (including proper Center option like OOB)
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
      # OOB style center: offset by half stone length to center the pattern
      # This offset should be applied to the starting X of the layout.
      # It effectively shifts the entire generated pattern left by half of the first stone's length.
      center_offset = -0.5 * first_stone_length
      return { offset: [0.0, 0.0], x_dir: 1, y_dir: 1, center_offset_x: center_offset }
    else
      return { offset: [0.0, 0.0], x_dir: 1, y_dir: 1, center_offset_x: 0.0 }
    end
  end

  # Extend small row heights to minimum 150mm (even if overflowing face bounds)
  def self.extend_small_row_heights(created_faces_array, min_row_height_su, unit_type_raw)
    return created_faces_array unless created_faces_array && !created_faces_array.empty?
    
    extended_count = 0
    
    # Group faces by rows (similar Y positions)
    # The tolerance should also be converted to internal units
    tolerance = to_internal_units(10.0, unit_type_raw)  # 10 unit tolerance for grouping rows
    rows = []
    
    created_faces_array.each do |face|
      next unless face && face.valid?
      
      bounds = face.bounds
      # We need the Y position in the local plane of the parent group (main_group)
      # Or, more simply, group by the Y coordinate of their min point.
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
      
      # Sort faces by X position within the row
      row[:faces].sort! { |a, b| a.bounds.min.x <=> b.bounds.min.x }
      
      # Check row height - get height from first face in row (they should be same height)
      first_face_in_row = row[:faces].first
      next unless first_face_in_row && first_face_in_row.valid?
      
      bounds = first_face_in_row.bounds
      current_height = bounds.height # bounds.max.y - bounds.min.y
      
      # If row height is less than minimum, extend it to minimum
      if current_height < min_row_height_su
        row[:faces].each do |face_to_extend|
          next unless face_to_extend && face_to_extend.valid?
          
          begin
            face_bounds = face_to_extend.bounds
            
            # The face might be pushpulled into a solid.
            # We need to get its original 2D face from which it was formed, or its bottom face if it's a solid.
            # Then we need to extend that 2D face's height and pushpull it again.
            
            # Simple approach: If it's a solid group, extract the bottom face.
            # If it's just a face, use it directly.
            
            original_face_for_recreation = face_to_extend
            thickness_value = 0.0
            
            if face_to_extend.parent.is_a?(Sketchup::Group) && face_to_extend.parent.is_a?(Sketchup::ComponentInstance) == false # Check if it's a group, but not a component
              # This means the "face" is actually inside a group and potentially has thickness.
              # Find the bottom face (smallest Z value) within this group.
              parent_group_entities = face_to_extend.parent.entities
              bottom_face = nil
              min_z = 1_000_000_000.0 # Arbitrarily large number
              
              parent_group_entities.each do |ent|
                if ent.is_a?(Sketchup::Face)
                  if ent.bounds.min.z < min_z
                    min_z = ent.bounds.min.z
                    bottom_face = ent
                  end
                end
              end
              
              if bottom_face
                original_face_for_recreation = bottom_face
                thickness_value = face_to_extend.parent.bounds.depth # Use depth of the whole group
              end
            end
            
            # Get material
            material = original_face_for_recreation.material
            back_material = original_face_for_recreation.back_material
            
            # Get transformation of the face's containing group/component for context
            # If face_to_extend is directly in model entities, its parent is model.active_entities
            # If it's in main_group, its parent is main_group.entities
            face_container_entities = face_to_extend.parent
            
            # Get the position of the face relative to its container's origin
            # This is critical because the new face will be added to `face_container_entities`
            # and needs to be positioned correctly relative to that container.
            
            # Transform the bounding box of the face_to_extend to the coordinate system of its parent's entities
            # If face_to_extend is directly in the model, its transform is Identity.
            # If it's in main_group, its transform is main_group.transformation.inverse * face_to_extend.transformation
            
            # Let's get the world coordinates of the face's base points and recreate it from there.
            # This accounts for any rotation/translation from the pattern generation matrix.
            face_min_x_world = original_face_for_recreation.bounds.min.x
            face_min_y_world = original_face_for_recreation.bounds.min.y
            face_min_z_world = original_face_for_recreation.bounds.min.z
            face_width_world = original_face_for_recreation.bounds.width
            
            # These points are in WORLD coordinates. We need to create the new face in the
            # coordinates of `face_container_entities`.
            # If `face_container_entities` is the `main_group.entities`, then we need to transform
            # these world points by `main_group.transformation.inverse` to get them relative to the group's origin.
            
            group_transform_inverse = Geom::Transformation.identity # Default for model entities
            if face_container_entities.parent.is_a?(Sketchup::Group)
              group_transform_inverse = face_container_entities.parent.transformation.inverse
            elsif face_container_entities.parent.is_a?(Sketchup::ComponentInstance)
              group_transform_inverse = face_container_entities.parent.transformation.inverse
            end
            
            # Define points for the new face in the coordinate system of its container
            points = [
              Geom::Point3d.new(face_min_x_world, face_min_y_world, face_min_z_world).transform(group_transform_inverse),
              Geom::Point3d.new(face_min_x_world + face_width_world, face_min_y_world, face_min_z_world).transform(group_transform_inverse),
              Geom::Point3d.new(face_min_x_world + face_width_world, face_min_y_world + min_row_height_su, face_min_z_world).transform(group_transform_inverse),
              Geom::Point3d.new(face_min_x_world, face_min_y_world + min_row_height_su, face_min_z_world).transform(group_transform_inverse)
            ]
            
            # Erase original face (or group containing it)
            if face_to_extend.parent.is_a?(Sketchup::Group) && face_to_extend.parent.is_a?(Sketchup::ComponentInstance) == false
                face_container_entities.parent.erase! # Erase the whole group if it exists
            else
                face_container_entities.erase_entities([face_to_extend]) # Just erase the face
            end

            new_face = face_container_entities.add_face(points)
            
            if new_face
              new_face.material = material
              new_face.back_material = back_material
              
              # Add thickness if original had it
              if thickness_value > 0.001
                begin
                  new_face.pushpull(thickness_value)
                rescue => e
                  # Silent error handling
                end
              end
              
              extended_count += 1
            end
            
          rescue => e
            puts "   Warning: Could not extend row height for stone: #{e.message}"
            puts e.backtrace
          end
        end
      end
    end
    
    if extended_count > 0
      puts "   Row Height Extension: Extended #{extended_count} stones to minimum height (150#{to_internal_units(1.0, unit_type_raw) == 1.0 ? 'in' : display_unit_name})"
    end
    
    # This method is now meant to operate on the entities in place within the group,
    # so returning the original `created_faces_array` is not strictly necessary as it's
    # an array of the *original* faces. The group itself is modified.
    # However, for consistency, we can return a refreshed list of faces from the group.
    
    # Get the parent group from any of the faces (or the first one)
    if !created_faces_array.empty? && created_faces_array.first.valid?
      parent_group_or_model = created_faces_array.first.parent.parent # If faces are directly in main_group.entities
      if parent_group_or_model.is_a?(Sketchup::Group) || parent_group_or_model.is_a?(Sketchup::ComponentInstance)
        return parent_group_or_model.entities.grep(Sketchup::Face)
      else # Likely in model entities directly
        return Sketchup.active_model.active_entities.grep(Sketchup::Face)
      end
    end
    created_faces_array.compact # Return original list if no changes
  end
  
  # Remove small pieces and extend previous stones
  def self.remove_small_pieces_and_extend(created_faces_array, min_size_su, unit_type_raw)
    return created_faces_array unless created_faces_array && !created_faces_array.empty?
    
    removed_count = 0
    extended_count = 0
    
    # Group faces by rows (similar Y positions)
    tolerance = to_internal_units(10.0, unit_type_raw) # 10 unit tolerance for grouping rows
    rows = []
    
    created_faces_array.each do |face|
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
      faces_to_remove_indices_in_row = []
      
      row[:faces].each_with_index do |face, index|
        next unless face && face.valid?
        
        bounds = face.bounds
        face_width = bounds.max.x - bounds.min.x
        
        # If this piece is too small and there's a previous piece to extend
        if face_width < min_size_su && index > 0
          previous_face = row[:faces][index - 1]
          
          if previous_face && previous_face.valid?
            begin
              # Get dimensions
              prev_bounds = previous_face.bounds
              small_bounds = face.bounds # The small piece's bounds
              
              # Calculate new width for the extended previous piece.
              # It goes from the start of the previous piece to the end of the small piece.
              new_width = (small_bounds.max.x - prev_bounds.min.x)
              height = prev_bounds.max.y - prev_bounds.min.y
              
              # Get material and thickness
              material = previous_face.material
              back_material = previous_face.back_material
              
              # Determine if the previous face had thickness and its value
              thickness_value = 0.0
              
              # If the previous_face is actually inside a group/component (solid)
              # find its containing group and get its depth.
              if previous_face.parent.is_a?(Sketchup::Group) && previous_face.parent.is_a?(Sketchup::ComponentInstance) == false
                thickness_value = previous_face.parent.bounds.depth
              elsif previous_face.is_a?(Sketchup::Face) && previous_face.edges.all? { |e| e.faces.length == 2 } # Check if part of a solid
                  # This is a bit tricky, if it's a face that's part of a solid, its 'parent' is the solid group/component.
                  # We need to get the depth of the parent solid.
                  if previous_face.parent.parent.is_a?(Sketchup::Group) || previous_face.parent.parent.is_a?(Sketchup::ComponentInstance)
                      thickness_value = previous_face.parent.parent.bounds.depth
                  end
              end
              
              # Get the parent entities collection where both faces reside
              face_container_entities = previous_face.parent # This should be main_group.entities
              
              # Get the inverse transform of the containing group, if any, to work in its local coordinates
              group_transform_inverse = Geom::Transformation.identity
              if face_container_entities.parent.is_a?(Sketchup::Group)
                group_transform_inverse = face_container_entities.parent.transformation.inverse
              elsif face_container_entities.parent.is_a?(Sketchup::ComponentInstance)
                group_transform_inverse = face_container_entities.parent.transformation.inverse
              end
              
              # Points for the new extended face, transformed to the container's local coordinates
              points = [
                prev_bounds.min.transform(group_transform_inverse),
                Geom::Point3d.new(prev_bounds.min.x + new_width, prev_bounds.min.y, prev_bounds.min.z).transform(group_transform_inverse),
                Geom::Point3d.new(prev_bounds.min.x + new_width, prev_bounds.max.y, prev_bounds.min.z).transform(group_transform_inverse),
                Geom::Point3d.new(prev_bounds.min.x, prev_bounds.max.y, prev_bounds.min.z).transform(group_transform_inverse)
              ]
              
              # Erase both original elements (face or group containing face if it's a solid)
              elements_to_erase = []
              if previous_face.parent.is_a?(Sketchup::Group) && previous_face.parent.is_a?(Sketchup::ComponentInstance) == false
                elements_to_erase << previous_face.parent # Erase the group
              else
                elements_to_erase << previous_face # Erase the face
              end
              
              if face.parent.is_a?(Sketchup::Group) && face.parent.is_a?(Sketchup::ComponentInstance) == false
                elements_to_erase << face.parent # Erase the group
              else
                elements_to_erase << face # Erase the face
              end
              
              face_container_entities.erase_entities(elements_to_erase.uniq.compact) # Ensure no nils and unique
              
              # Create extended face
              new_face = face_container_entities.add_face(points)
              
              if new_face
                new_face.material = material
                new_face.back_material = back_material
                
                # Add thickness if original had it
                if thickness_value > 0.001
                  begin
                    new_face.pushpull(thickness_value)
                  rescue => e
                    # Silent error handling
                  end
                end
                
                # Update the row array: replace the previous_face with the new_face
                # The small_face is simply removed from the processing by not adding it back.
                row[:faces][index - 1] = new_face
                faces_to_remove_indices_in_row << index # Mark the small face's original index for removal
                
                extended_count += 1
              end
              
              removed_count += 1
              
            rescue => e
              puts "   Warning: Could not extend stone to remove small piece: #{e.message}"
              puts e.backtrace
            end
          end
        end
      end
      
      # Remove processed small faces from the row array by iterating backwards through indices
      faces_to_remove_indices_in_row.sort.reverse.each { |i| row[:faces].delete_at(i) }
    end
    
    if removed_count > 0
      puts "   Small Piece Removal: Removed #{removed_count} small pieces, extended #{extended_count} stones"
    end
    
    # Return updated faces list, which means collecting all valid faces from the modified groups.
    # This function is now designed to modify the entities within the group directly.
    # So we should return the current faces inside the main_group.
    
    # Get the parent group from any of the faces (or the first one)
    if !created_faces_array.empty? && created_faces_array.first.valid?
        parent_group_or_model = created_faces_array.first.parent.parent # If faces are directly in main_group.entities
        if parent_group_or_model.is_a?(Sketchup::Group) || parent_group_or_model.is_a?(Sketchup::ComponentInstance)
            return parent_group_or_model.entities.grep(Sketchup::Face)
        else # Likely in model entities directly
            return Sketchup.active_model.active_entities.grep(Sketchup::Face)
        end
    end
    created_faces_array.compact # Return original list if no changes
  end
  
end

# Add menu item
unless file_loaded?(__FILE__)
  extensions_menu = UI.menu("Extensions")
  extensions_menu.add_item("🏗️ Simplified OOB Stone Generator V#{SimplifiedStoneGenerator::VERSION}") { SimplifiedStoneGenerator.show_stone_configuration_dialog }
  file_loaded(__FILE__)
end

puts "🏗️ SIMPLIFIED OOB STONE GENERATOR LOADED - Version: #{SimplifiedStoneGenerator::VERSION}"
puts "   Based on: OOB layout logic (simplified with proper cutting)"
puts "   Controls: Enhanced Burger Generator V4 (1545) style"
puts "   Lengths: 800;900;1000;1100;1200 (units auto-detected)"
puts "   Heights: 450;150;300 (units auto-detected, controllable start)"
puts "   Fixed: Unit conversion, visibility issues, AND PRECISION CUTTING!"