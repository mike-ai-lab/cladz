# CladzFinal V003 FINAL FACE NORMAL LOGIC + Enhanced Burger Generator V5 Small Pieces Control
# Based on CladzFinal V003 FINAL FACE NORMAL LOGIC with Enhanced Burger Generator V5 Small Pieces Control
# Release: 2025-07-20 (Updated with UI Dialog and Piece Filling Fix)
# Features: Face.normal relative calculations, locked-down logic + Smart small piece removal
#           Interactive UI Dialog for parameter input
#           Fixed issue with missing last pieces in rows

puts "Loading CladzFinal V003 FINAL FACE NORMAL LOGIC + Smart Small Pieces Control (with UI)..."

# Multi-face position class for handling multiple faces.
# This class stores references to SketchUp::Face objects and their
# respective transformation matrices, allowing the plugin to process
# faces regardless of whether they are directly selected or nested
# within groups/components.
class CladzFinalMultiFacePosition
  attr_accessor :faces, :matrices, :face_count

  def initialize
    @faces = [] # Array to store Sketchup::Face objects
    @matrices = [] # Array to store Geom::Transformation objects for each face
    @face_count = 0 # Counter for the number of faces added
  end

  # Adds a face and its transformation matrix to the collection.
  # @param face [Sketchup::Face] The face to add.
  # @param matrix [Geom::Transformation] The transformation matrix of the face's parent group/component.
  def add_face(face, matrix = Geom::Transformation.new)
    @faces << face
    @matrices << matrix
    @face_count += 1
  end

  # Checks if the multi-face position is valid (contains at least one valid face).
  # @return [Boolean] True if valid, false otherwise.
  def valid?
    @face_count > 0 && @faces.all? { |face| face && face.valid? }
  end

  # Retrieves the face data (face object and its matrix) for a given index.
  # @param index [Integer] The index of the face to retrieve.
  # @return [Hash, nil] A hash containing the face and matrix, or nil if index is out of bounds.
  def get_face_data(index)
    return nil if index >= @face_count
    { face: @faces[index], matrix: @matrices[index] }
  end
end

# Main module for the CladzFinal V003 plugin.
# Contains all the logic for generating cladding layouts on selected faces.
module BR_CLADZFINAL_V003_FINAL_SMALL_PIECES

  # Layout parameters (default values).
  # These are class variables (@@) to allow easy access and modification throughout the module.
  @@length = "800;900;1000;1100;1200" # Semicolon-separated string of possible cladding lengths in mm.
  @@height = "450;300;150" # Semicolon-separated string of possible cladding heights in mm.
  @@thickness = 20.0 # Thickness of the cladding pieces in mm.
  @@joint_length = 3.0 # Gap length between cladding pieces horizontally in mm.
  @@joint_width = 3.0 # Gap width between cladding pieces vertically in mm.
  @@row_offset = 0.0 # Initial row offset (not fully utilized in current logic, but preserved).
  @@color_name = "CladzFinal-V003-SmallPieces" # Name for the material applied to cladding.
  @@edge_handling = "precise_cut" # How edges are handled (e.g., precise cuts at boundaries).

  # Extension settings (default values).
  # These define how the cladding layout might extend beyond the original face boundaries.
  @@extension_uniform = 0.0
  @@extension_top = 0.0
  @@extension_right = 0.0
  @@extension_bottom = 0.0
  @@extension_left = 0.0
  @@pattern_type = "running_bond" # Type of cladding pattern (e.g., "running_bond", "stack_bond").

  # Manual unit selection and starting point control.
  @@manual_unit = "auto" # "auto" to detect SketchUp units, or "mm", "cm", "m", "inches", "feet".
  @@layout_start_direction = "center" # Defines where the layout starts (e.g., "center", "top_left").
  @@start_row_height_index = 2 # Index for the starting height in the height pattern.

  # Randomization features.
  @@randomize_lengths = false # Whether to randomize cladding piece lengths.
  @@randomize_heights = false # Whether to randomize cladding piece heights.

  # Small pieces control (from Enhanced Burger Generator V5).
  # This logic prevents the creation of very small, impractical cladding pieces.
  @@enable_small_pieces_removal = true # Enable/disable the smart small piece removal.
  @@min_piece_size_mm = 150.0 # Minimum allowed piece size in mm.

  # FINAL: Face normal logic settings.
  # These settings control how the plugin interacts with face orientations and material application.
  @@multi_face_mode = true # Enable/disable processing of multiple faces.
  @@synchronize_patterns = true # Synchronize random patterns across multiple faces.
  @@unified_material = true # Use a single material for all cladding pieces.
  @@cavity_distance = 50.0 # Distance from the original face to the front of the cladding in mm.
  @@force_horizontal_layout = true # Forces the layout to align horizontally relative to world axes.
  @@preserve_corners = true # Attempts to extend cladding at corners for better intersections.

  # Preview group tracking.
  @@preview_group = nil # Stores the last generated cladding group for easy removal.
  @@current_dialog = nil # Reference to the current UI dialog.
  @@current_multi_face_position = nil # Stores the current multi-face selection data.

  # Retrieves the current unit name from SketchUp's active model options.
  # @return [String] The name of the current length unit (e.g., "mm", "inches").
  def self.get_unit_name
    unit = Sketchup.active_model.options["UnitsOptions"]["LengthUnit"]
    unit_names = ["inches", "feet", "mm", "cm", "m"]
    # SketchUp unit indices: 0=inches, 1=feet, 2=mm, 3=cm, 4=m
    unit_names[unit] || "cm" # Default to "cm" if unit is unknown.
  end

  # Retrieves the conversion factor from SketchUp's internal units (inches) to the active model's unit.
  # @return [Float] The conversion factor.
  def self.get_unit_conversion
    unit = Sketchup.active_model.options["UnitsOptions"]["LengthUnit"]
    # Conversion factors to SketchUp's internal units (inches)
    # 0: inches (1.0)
    # 1: feet (12.0 inches/foot)
    # 2: mm (0.1/2.54 inches/mm)
    # 3: cm (1.0/2.54 inches/cm)
    # 4: m (100.0/2.54 inches/m)
    conversions = [1.0, 12.0, 0.1/2.54, 1.0/2.54, 100.0/2.54]
    return conversions[unit] if unit >= 0 && unit <= 4
    1.0/2.54 # Default to cm conversion if unit is out of range.
  end

  # Determines the effective unit based on manual override or auto-detection.
  # @return [String] The effective unit name.
  def self.get_effective_unit
    if @@manual_unit == "auto"
      get_unit_name
    else
      @@manual_unit
    end
  end

  # Determines the effective unit conversion factor based on manual override or auto-detection.
  # @return [Float] The effective unit conversion factor.
  def self.get_effective_unit_conversion
    unit = get_effective_unit
    case unit
    when "mm"
      0.1/2.54 # 1 mm = 0.1/2.54 inches
    when "cm"
      1.0/2.54 # 1 cm = 1.0/2.54 inches
    when "m"
      100.0/2.54 # 1 m = 100.0/2.54 inches
    when "feet"
      12.0 # 1 foot = 12.0 inches
    when "inches"
      1.0 # 1 inch = 1.0 inches
    else
      get_unit_conversion # Fallback to SketchUp's active unit conversion
    end
  end

  # SMART SMALL PIECES REMOVAL: Calculates the layout for a single row,
  # ensuring that no pieces fall below a minimum size by extending adjacent pieces.
  # This logic is adapted from the "Enhanced Burger Generator V5" and refined.
  # @param row_width [Float] The total width of the row in SketchUp units.
  # @param length_pattern_su [Array<Float>] An array of possible piece lengths in SketchUp units.
  # @param joint_length_su [Float] The length of the joint (gap) between pieces in SketchUp units.
  # @param min_piece_size_su [Float] The minimum allowed piece size in SketchUp units.
  # @return [Array<Float>] An array of calculated piece lengths for the row.
  def self.calculate_row_layout_with_min_size(row_width, length_pattern_su, joint_length_su, min_piece_size_su)
    pieces = []
    current_x = 0.0 # Tracks the current position along the row where the next piece starts
    pattern_index = 0

    # Loop as long as there's significant remaining width to fill.
    # Use a small tolerance (0.001) for floating point comparisons.
    while current_x < row_width - 0.001 && pieces.length < 50 # Safety break for max pieces
      # Get the next length from the provided pattern, cycling through it.
      nominal_piece_length = length_pattern_su[pattern_index % length_pattern_su.length]

      # Calculate the space available from current_x to the end of the row.
      remaining_space_in_row = row_width - current_x

      # Determine the actual length of the piece to add.
      # Start by assuming it's the nominal length.
      actual_piece_length = nominal_piece_length

      # Check if placing the nominal piece and its joint would exceed the row width.
      # This indicates we are at or near the end of the row.
      if (nominal_piece_length + joint_length_su) >= remaining_space_in_row - 0.001
        # This piece needs to fill the remaining space.
        actual_piece_length = remaining_space_in_row

        # Now, apply the small piece removal logic for this potential final piece.
        if @@enable_small_pieces_removal && actual_piece_length < min_piece_size_su
          if pieces.empty?
            # If this is the first piece and it's too small, it must fill the whole row.
            actual_piece_length = row_width
          else
            # If a subsequent piece would be too small, absorb it into the previous piece.
            # The previous piece needs to extend to cover this small piece and the joint before it.
            last_piece = pieces.pop # Get the last piece
            # Extend the last piece to cover its own length, the joint after it, and the small piece.
            pieces << (last_piece + joint_length_su + actual_piece_length)
            break # Row is now considered filled.
          end
        end
      else
        # Normal piece placement. Apply small piece removal logic for the *next* potential remainder.
        # Calculate what the remaining space would be *after* this piece and its joint.
        potential_remainder = row_width - (current_x + nominal_piece_length + joint_length_su)

        if @@enable_small_pieces_removal && potential_remainder > 0 && potential_remainder < min_piece_size_su
          # If the remainder would be too small, extend the current piece to fill it.
          # The current piece absorbs its nominal length, its joint, and the small remainder.
          actual_piece_length = remaining_space_in_row
          break # Row is now considered filled.
        end
      end

      # Add the determined actual piece length to the list.
      pieces << actual_piece_length
      # Advance the current position for the next piece.
      # Only add joint_length_su if it's not the very last piece filling the row.
      if (current_x + actual_piece_length) < row_width - 0.001
        current_x += (actual_piece_length + joint_length_su)
      else
        current_x += actual_piece_length # No joint after the very last piece
      end

      pattern_index += 1
    end

    # Fallback to ensure the row is always filled if there's a tiny floating point gap
    # This specifically handles cases where the loop might exit due to current_x being very close to row_width
    # but not exactly equal due to floating point precision, leaving a tiny gap.
    if current_x < row_width - 0.001 && pieces.length > 0
      pieces[-1] += (row_width - current_x)
    elsif pieces.empty? && row_width > 0.001
      # If for some reason no pieces were added (e.g., row_width too small for min_piece_size_su
      # and no pattern lengths could satisfy), add one piece that fills the row.
      pieces << row_width
    end

    pieces # Return the array of calculated piece lengths.
  end

  # FINAL: Analyzes the current SketchUp selection to identify all suitable faces
  # for cladding, including those nested within groups or components.
  # @param selection [Sketchup::Selection] The current SketchUp selection.
  # @return [Array<Hash>] An array of hashes, each containing a face object, its transformation matrix, and source.
  def self.analyze_multi_face_selection(selection)
    faces_data = []

    puts "[V003-SMALL-PIECES] Analyzing selection for multi-face processing..."

    selection.each do |entity|
      if entity.is_a?(Sketchup::Face)
        # Directly selected face. No transformation needed relative to its parent.
        faces_data << { face: entity, matrix: Geom::Transformation.new, source: "direct" }
        puts "[V003-SMALL-PIECES] Found direct face: #{entity.entityID}"
      elsif entity.is_a?(Sketchup::Group) || entity.is_a?(Sketchup::ComponentInstance)
        # If a group or component is selected, iterate through its definition's entities
        # to find faces and apply the group/component's transformation.
        entity.definition.entities.each do |sub_entity|
          if sub_entity.is_a?(Sketchup::Face)
            faces_data << { face: sub_entity, matrix: entity.transformation, source: "group/component" }
            puts "[V003-SMALL-PIECES] Found face in #{entity.class}: #{sub_entity.entityID}"
          end
        end
      end
    end

    puts "[V003-SMALL-PIECES] Analysis complete: #{faces_data.length} faces found"

    return faces_data
  end

  # FINAL: Validates the collected faces for suitability for cladding processing.
  # Checks if faces are valid SketchUp objects and if their area is sufficient.
  # @param faces_data [Array<Hash>] Array of face data from `analyze_multi_face_selection`.
  # @return [Boolean] True if all faces are valid and suitable, false otherwise.
  def self.validate_faces_for_processing(faces_data)
    return false if faces_data.empty?

    # Filter out any invalid face objects.
    valid_faces = faces_data.select { |data| data[:face] && data[:face].valid? }

    if valid_faces.length != faces_data.length
      puts "[V003-SMALL-PIECES] Warning: Some faces are invalid or no longer exist."
      return false
    end

    # Check if faces are suitable for cladding (e.g., minimum area).
    unit_conversion = get_effective_unit_conversion
    # Define a minimum area (e.g., 100mm x 100mm converted to SketchUp units squared).
    min_area = (100.0 * unit_conversion) ** 2

    valid_faces.each_with_index do |data, index|
      face = data[:face]
      area = face.area # Face area in SketchUp's internal units (square inches).

      if area < min_area
        # Log a warning if a face is too small.
        puts "[V003-SMALL-PIECES] Warning: Face #{index + 1} is too small (#{(area / unit_conversion**2).round(1)} sq #{get_effective_unit}). Minimum area required."
        return false # Return false if any face is too small.
      end
    end

    puts "[V003-SMALL-PIECES] All faces validated successfully."
    return true
  end

  # FINAL: Gets the proper active context for adding new entities.
  # This ensures new geometry is added to the correct group, component, or model level.
  # @return [Array<Sketchup::Entities, String>] An array containing the Entities collection
  #   and a descriptive name of the active context.
  def self.get_proper_active_context
    model = Sketchup.active_model

    if model.active_path && model.active_path.length > 0
      # If inside a group or component, return its entities collection.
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
      puts "[V003-SMALL-PIECES] Active context: #{context_name} (depth: #{model.active_path.length})"

      return [active_entities, context_name]
    else
      # If at the top level, return the model's entities collection.
      puts "[V003-SMALL-PIECES] Active context: Model (top level)"
      return [model.entities, "Model"]
    end
  end

  # FIXED: CAVITY LOGIC - Calculates the cavity offset vector.
  # This function ensures the offset is always OUTWARD from the original face,
  # using the face's normal direction.
  # @param original_face [Sketchup::Face] The original SketchUp face.
  # @param face_matrix [Geom::Transformation] The transformation matrix of the face's parent.
  # @param cavity_distance_su [Float] The desired cavity distance in SketchUp units.
  # @param face_index [Integer] The index of the current face being processed for logging.
  # @return [Hash] Contains the cavity offset vector, original normal, and outward normal.
  def self.calculate_cavity_offset_face_normal_relative(original_face, face_matrix, cavity_distance_su, face_index)
    # Get the ORIGINAL face normal. If the face is nested, transform its normal by its parent's matrix.
    original_face_normal = original_face.normal
    if face_matrix && face_matrix != Geom::Transformation.new
      original_face_normal = original_face_normal.transform(face_matrix)
    end

    # FIXED: Always offset OUTWARD using face.normal.
    # The normal is cloned and normalized to ensure it's a unit vector pointing outward.
    outward_normal = original_face_normal.clone
    outward_normal.normalize!

    # Create the cavity offset vector by scaling the outward normal by the cavity distance.
    cavity_offset = outward_normal.clone
    cavity_offset.length = cavity_distance_su

    # ENHANCED LOGGING for clarity.
    unit_conversion = get_effective_unit_conversion
    unit_name = get_effective_unit
    cavity_distance_display = (cavity_distance_su / unit_conversion).round(2)

    puts "[V003-SMALL-PIECES] \u{1F3AF} FACE #{face_index + 1} CAVITY LOGIC (FIXED):"
    puts "[V003-SMALL-PIECES] \u{251C}\u{2500} Input cavity distance: #{(@@cavity_distance).round(1)}#{unit_name}"
    puts "[V003-SMALL-PIECES] \u{251C}\u{2500} Original face normal: #{original_face_normal}"
    puts "[V003-SMALL-PIECES] \u{251C}\u{2500} Outward direction (face.normal): #{outward_normal}"
    puts "[V003-SMALL-PIECES] \u{251C}\u{2500} Cavity offset vector: #{cavity_offset}"
    puts "[V003-SMALL-PIECES] \u{251C}\u{2500} Actual cavity distance: #{cavity_distance_display}#{unit_name}"
    puts "[V003-SMALL-PIECES] \u{2514}\u{2500} Logic: FIXED - OUTWARD using face.normal (NOT reverse)"

    return { cavity_offset: cavity_offset, original_normal: original_face_normal, outward_normal: outward_normal }
  end

  # FINAL: USER-SPECIFIED BOUNDS LOGIC - Creates a "virtual extended bounding box"
  # by shifting the face's center by the cavity distance. This establishes the
  # origin for the cladding layout.
  # @param face [Sketchup::Face] The original SketchUp face.
  # @param face_matrix [Geom::Transformation] The transformation matrix of the face's parent.
  # @param cavity_distance_su [Float] The desired cavity distance in SketchUp units.
  # @param face_index [Integer] The index of the current face being processed for logging.
  # @return [Hash] Contains the new face center with cavity, original normal, and cavity offset.
  def self.create_virtual_extended_bounds(face, face_matrix, cavity_distance_su, face_index)
    # Get original face bounds and calculate its center.
    face_bounds = face.bounds
    if face_matrix && face_matrix != Geom::Transformation.new
      # If face is nested, transform its min/max points and then calculate center.
      min_pt = face_bounds.min.transform(face_matrix)
      max_pt = face_bounds.max.transform(face_matrix)
      face_center = Geom::Point3d.new(
        (min_pt.x + max_pt.x) / 2.0,
        (min_pt.y + max_pt.y) / 2.0,
        (min_pt.z + max_pt.z) / 2.0
      )
    else
      # If direct face, use its direct center.
      face_center = face_bounds.center
    end

    # USER LOGIC: Calculate cavity offset using the fixed face.normal relative logic.
    cavity_data = calculate_cavity_offset_face_normal_relative(face, face_matrix, cavity_distance_su, face_index)
    cavity_offset = cavity_data[:cavity_offset] # This is the outward offset vector.
    original_normal = cavity_data[:original_normal]
    outward_normal = cavity_data[:outward_normal] # Renamed from inward_normal for clarity based on calc.

    # USER LOGIC: Shift the face center by the calculated cavity offset.
    # This positions the origin of the cladding layout.
    face_center_with_cavity = face_center.offset(cavity_offset)

    # ENHANCED LOGGING for virtual bounds creation.
    unit_conversion = get_effective_unit_conversion
    unit_name = get_effective_unit

    puts "[V003-SMALL-PIECES] \u{1F3AF} FACE #{face_index + 1} VIRTUAL BOUNDS (USER-SPECIFIED):"
    puts "[V003-SMALL-PIECES] \u{251C}\u{2500} Original face center: #{face_center}"
    puts "[V003-SMALL-PIECES] \u{251C}\u{2500} Cavity offset applied: #{cavity_offset}"
    puts "[V003-SMALL-PIECES] \u{251C}\u{2500} New center with cavity: #{face_center_with_cavity}"
    puts "[V003-SMALL-PIECES] \u{251C}\u{2500} Distance from wall: #{(cavity_distance_su/unit_conversion).round(2)}#{unit_name} (PRESERVED)"
    puts "[V003-SMALL-PIECES] \u{2514}\u{2500} Logic: Shift outward using face.normal * cavity_distance"

    return {
      face_center_with_cavity: face_center_with_cavity,
      original_normal: original_normal,
      outward_normal: outward_normal, # Changed from inward_normal for consistency
      cavity_offset: cavity_offset
    }
  end

  # FINAL: Gets the transformation matrix for the cladding layout on a given face.
  # This matrix defines the local coordinate system for placing cladding pieces.
  # It incorporates the cavity offset and handles forced horizontal layout.
  # @param face [Sketchup::Face] The original SketchUp face.
  # @param face_matrix [Geom::Transformation] The transformation matrix of the face's parent.
  # @param cavity_distance_su [Float] The desired cavity distance in SketchUp units.
  # @param face_index [Integer] The index of the current face being processed for logging.
  # @return [Hash] Contains the transformation matrix and original normal data.
  def self.get_face_transformation_matrix_user_logic(face, face_matrix, cavity_distance_su, face_index)
    # Get the face's normal, transformed if it's nested.
    face_normal = face.normal
    if face_matrix && face_matrix != Geom::Transformation.new
      face_normal = face_normal.transform(face_matrix)
    end

    # USER LOGIC: Create virtual extended bounds to get the cladding layout origin.
    bounds_data = create_virtual_extended_bounds(face, face_matrix, cavity_distance_su, face_index)
    face_center_with_cavity = bounds_data[:face_center_with_cavity]
    original_normal = bounds_data[:original_normal] # The normal of the original face in world coordinates.

    # FINAL: PROPER HORIZONTAL LAYOUT FOR ALL FACE ORIENTATIONS.
    # This logic determines the X and Y axes for the cladding layout.
    # If `@@force_horizontal_layout` is true, it tries to align cladding
    # horizontally relative to the world axes regardless of face orientation.
    if @@force_horizontal_layout
      # Determine the best horizontal and vertical axes based on face orientation.
      # Use absolute values of normal components to determine primary alignment.
      face_normal_abs = Geom::Vector3d.new(face_normal.x.abs, face_normal.y.abs, face_normal.z.abs)

      # Find the most horizontal direction for this face.
      if face_normal_abs.z > 0.8 # If Z component is dominant (face is mostly horizontal - floor/ceiling)
        x_axis = Geom::Vector3d.new(1, 0, 0) # World X as horizontal axis
        y_axis = Geom::Vector3d.new(0, 1, 0) # World Y as vertical axis
        orientation = "HORIZONTAL"
      elsif face_normal_abs.y > 0.8 # If Y component is dominant (face is mostly facing Y direction - front/back wall)
        x_axis = Geom::Vector3d.new(1, 0, 0) # World X as horizontal axis
        y_axis = Geom::Vector3d.new(0, 0, 1) # World Z as vertical axis
        orientation = "FRONT/BACK WALL"
      elsif face_normal_abs.x > 0.8 # If X component is dominant (face is mostly facing X direction - left/right wall)
        x_axis = Geom::Vector3d.new(0, 1, 0) # World Y as horizontal axis
        y_axis = Geom::Vector3d.new(0, 0, 1) # World Z as vertical axis
        orientation = "LEFT/RIGHT WALL"
      else
        # Angled face - use best approximation for horizontal and vertical.
        # Project face normal onto XY plane to find horizontal direction.
        horizontal_normal = Geom::Vector3d.new(face_normal.x, face_normal.y, 0)
        if horizontal_normal.length > 0.001
          horizontal_normal.normalize!
          x_axis = horizontal_normal.cross(Geom::Vector3d.new(0, 0, 1)) # Cross with world Z to get a horizontal vector perpendicular to horizontal_normal
          y_axis = Geom::Vector3d.new(0, 0, 1) # Always vertical (world Z)
        else
          # Fallback for near-vertical faces where horizontal_normal is tiny
          x_axis = Geom::Vector3d.new(1, 0, 0)
          y_axis = Geom::Vector3d.new(0, 0, 1)
        end
        orientation = "ANGLED"
      end

      puts "[V003-SMALL-PIECES] \u{1F3AF} FACE #{face_index + 1} ORIENTATION: #{orientation}"
      puts "[V003-SMALL-PIECES] \u{251C}\u{2500} X-axis (horizontal): #{x_axis}"
      puts "[V003-SMALL-PIECES] \u{2514}\u{2500} Y-axis (vertical): #{y_axis}"
    else
      # Original face-oriented layout: X-axis along the longest edge, Y-axis perpendicular to X and normal.
      longest_edge = nil
      max_length = 0.0

      face.outer_loop.edges.each do |edge|
        if edge.length > max_length
          max_length = edge.length
          longest_edge = edge
        end
      end

      if longest_edge
        x_axis = longest_edge.line[1].normalize # Direction of the longest edge.
        if face_matrix && face_matrix != Geom::Transformation.new
          x_axis = x_axis.transform(face_matrix) # Transform if nested.
        end
      else
        # Fallback if no longest edge (e.g., circular face, though not typical for cladding).
        if face_normal.parallel?(Geom::Vector3d.new(0, 0, 1)) # If face is horizontal
          x_axis = Geom::Vector3d.new(1, 0, 0) # Use world X
        else
          # Cross with world Z to get a horizontal vector in the face's plane.
          x_axis = face_normal.cross(Geom::Vector3d.new(0, 0, 1)).normalize
        end
      end

      y_axis = face_normal.cross(x_axis).normalize # Y-axis is perpendicular to normal and X-axis.
      orientation = "FACE-ORIENTED"

      puts "[V003-SMALL-PIECES] \u{1F3AF} FACE #{face_index + 1} ORIENTATION: #{orientation}"
    end

    # Create the transformation matrix using the calculated origin and axes.
    # The Z-axis of this transformation is `face_normal`, meaning the cladding pieces
    # will be laid out on the XY plane of this local coordinate system.
    face_transform = Geom::Transformation.axes(face_center_with_cavity, x_axis, y_axis, face_normal)

    # Return the transformation and original normal data for thickness logic.
    return {
      transform: face_transform,
      original_normal: original_normal,
    }
  end

  # FINAL: USER-SPECIFIED BOUNDS EXTENSION - Extends the local bounding box
  # of the face slightly to account for corner intersections, especially when
  # a cavity distance is applied.
  # @param face [Sketchup::Face] The original SketchUp face.
  # @param face_matrix [Geom::Transformation] The transformation matrix of the face's parent.
  # @param face_transform [Geom::Transformation] The transformation matrix for the cladding layout.
  # @param cavity_distance_su [Float] The desired cavity distance in SketchUp units.
  # @param face_index [Integer] The index of the current face being processed for logging.
  # @return [Geom::BoundingBox] The extended local bounding box.
  def self.get_face_local_bounds_with_user_extension(face, face_matrix, face_transform, cavity_distance_su, face_index)
    vertices = []
    # Get all vertices of the outer loop of the face.
    face.outer_loop.vertices.each do |vertex|
      pt = vertex.position
      # Transform vertex position to world coordinates if face is nested.
      if face_matrix && face_matrix != Geom::Transformation.new
        pt = pt.transform(face_matrix)
      end
      # Transform world point to the local coordinate system of the cladding layout.
      local_pt = pt.transform(face_transform.inverse)
      vertices << local_pt
    end

    # Create a bounding box from the local vertices.
    local_bounds = Geom::BoundingBox.new
    vertices.each { |pt| local_bounds.add(pt) }

    # ENHANCED LOGGING: Original bounds.
    unit_conversion = get_effective_unit_conversion
    unit_name = get_effective_unit

    puts "[V003-SMALL-PIECES] \u{1F3AF} FACE #{face_index + 1} BOUNDS EXTENSION (USER-SPECIFIED):"
    puts "[V003-SMALL-PIECES] \u{251C}\u{2500} Original bounds: #{(local_bounds.width/unit_conversion).round(2)} \u{00D7} #{(local_bounds.height/unit_conversion).round(2)} #{unit_name}"

    # FIXED: Proper corner extension - only when cavity > 0 and @@preserve_corners is true.
    if @@preserve_corners && cavity_distance_su > 0.001
      # FIXED: Minimal extension for corner connections (not over-extended).
      # This small extension helps ensure cladding pieces meet cleanly at corners.
      corner_extension = cavity_distance_su * 0.1 # Only 10% of cavity distance.

      # Extend the boundary ends along the wall axis.
      extended_bounds = Geom::BoundingBox.new
      extended_bounds.add([
        local_bounds.min.x - corner_extension,
        local_bounds.min.y - corner_extension,
        local_bounds.min.z # Z-component remains unchanged as extension is in XY plane.
      ])
      extended_bounds.add([
        local_bounds.max.x + corner_extension,
        local_bounds.max.y + corner_extension,
        local_bounds.max.z
      ])

      puts "[V003-SMALL-PIECES] \u{251C}\u{2500} Corner extension: #{(corner_extension/unit_conversion).round(2)}#{unit_name} (10% of cavity)"
      puts "[V003-SMALL-PIECES] \u{251C}\u{2500} Extended bounds: #{(extended_bounds.width/unit_conversion).round(2)} \u{00D7} #{(extended_bounds.height/unit_conversion).round(2)} #{unit_name}"
      puts "[V003-SMALL-PIECES] \u{2514}\u{2500} Logic: FIXED minimal extension for corner connections"

      return extended_bounds
    else
      puts "[V003-SMALL-PIECES] \u{2514}\u{2500} No corner extension applied (cavity = 0 or preserve_corners disabled)"
      return local_bounds # Return original bounds if no extension is needed.
    end
  end

  # FINAL: Calculates the starting position for the cladding layout grid
  # and the number of elements needed to cover the extended bounds.
  # @param local_bounds [Geom::BoundingBox] The local bounding box of the face (potentially extended).
  # @param avg_length_su [Float] Average cladding length in SketchUp units.
  # @param avg_height_su [Float] Average cladding height in SketchUp units.
  # @param joint_length_su [Float] Joint length in SketchUp units.
  # @param joint_width_su [Float] Joint width in SketchUp units.
  # @param face_index [Integer] The index of the current face being processed for logging.
  # @return [Array<Float, Float, Integer, Integer>] [start_x, start_y, elements_x, elements_y]
  def self.calculate_start_position_with_coverage_and_corners(local_bounds, avg_length_su, avg_height_su, joint_length_su, joint_width_su, face_index)
    layout_width = local_bounds.width
    layout_height = local_bounds.height

    # Calculate the number of elements needed to cover the layout area.
    # Add 2 to ensure full coverage even with offsets and randomized starts.
    elements_x = ((layout_width + joint_length_su) / (avg_length_su + joint_length_su)).ceil + 2
    elements_y = ((layout_height + joint_width_su) / (avg_height_su + joint_width_su)).ceil + 2

    # Calculate the total theoretical pattern size based on the number of elements.
    total_pattern_width = elements_x * avg_length_su + (elements_x - 1) * joint_length_su
    total_pattern_height = elements_y * avg_height_su + (elements_y - 1) * joint_width_su

    # Determine the starting X and Y coordinates based on the layout start direction.
    case @@layout_start_direction
    when "top_left"
      start_x = local_bounds.min.x
      start_y = local_bounds.max.y - total_pattern_height
    when "top"
      center_offset_x = (total_pattern_width - layout_width) / 2.0
      start_x = local_bounds.min.x - center_offset_x
      start_y = local_bounds.max.y - total_pattern_height
    when "top_right"
      start_x = local_bounds.max.x - total_pattern_width
      start_y = local_bounds.max.y - total_pattern_height
    when "left"
      center_offset_y = (total_pattern_height - layout_height) / 2.0
      start_x = local_bounds.min.x
      start_y = local_bounds.min.y - center_offset_y
    when "center"
      center_offset_x = (total_pattern_width - layout_width) / 2.0
      center_offset_y = (total_pattern_height - layout_height) / 2.0
      start_x = local_bounds.min.x - center_offset_x
      start_y = local_bounds.min.y - center_offset_y
    when "right"
      center_offset_y = (total_pattern_height - layout_height) / 2.0
      start_x = local_bounds.max.x - total_pattern_width
      start_y = local_bounds.min.y - center_offset_y
    when "bottom_left"
      start_x = local_bounds.min.x
      start_y = local_bounds.min.y
    when "bottom"
      center_offset_x = (total_pattern_width - layout_width) / 2.0
      start_x = local_bounds.min.x - center_offset_x
      start_y = local_bounds.min.y
    when "bottom_right"
      start_x = local_bounds.max.x - total_pattern_width
      start_y = local_bounds.min.y
    else # Default to center if unknown
      center_offset_x = (total_pattern_width - layout_width) / 2.0
      center_offset_y = (total_pattern_height - layout_height) / 2.0
      start_x = local_bounds.min.x - center_offset_x
      start_y = local_bounds.min.y - center_offset_y
    end

    # ENHANCED LOGGING for coverage calculation.
    unit_conversion = get_effective_unit_conversion
    unit_name = get_effective_unit

    puts "[V003-SMALL-PIECES] \u{1F3AF} FACE #{face_index + 1} COVERAGE:"
    puts "[V003-SMALL-PIECES] \u{251C}\u{2500} Elements: #{elements_x} \u{00D7} #{elements_y}"
    puts "[V003-SMALL-PIECES] \u{251C}\u{2500} Pattern size: #{(total_pattern_width/unit_conversion).round(2)} \u{00D7} #{(total_pattern_height/unit_conversion).round(2)} #{unit_name}"
    puts "[V003-SMALL-PIECES] \u{251C}\u{2500} Start position: #{(start_x/unit_conversion).round(2)}, #{(start_y/unit_conversion).round(2)} #{unit_name}"
    puts "[V003-SMALL-PIECES] \u{2514}\u{2500} Layout direction: #{@@layout_start_direction}"

    return [start_x, start_y, elements_x, elements_y]
  end

  # FINAL: Helper function to get the next value from an array,
  # with optional randomization.
  # @param value_array [Array<Float>] The array of values (lengths or heights).
  # @param current_index [Integer] The current index in the array.
  # @param randomize_factor [Float] A factor (e.g., 1.0 for randomization, 0.0 for sequential).
  # @return [Array<Float, Integer>] The next value and the updated index.
  def self.get_next_value(value_array, current_index, randomize_factor)
    result = 0.0

    if randomize_factor == 0.0 || !randomize_factor
      # Sequential access: cycle through the array.
      current_index = 0 if current_index >= value_array.length
      result = value_array[current_index].to_f
      current_index = current_index + 1
    else
      # Random access: pick a random index, ensuring it's different if possible.
      max = value_array.length
      if max > 1
        # Generate a random index different from current_index.
        new_index = current_index + (rand() * (max - 1) + 1).to_i
        new_index = new_index - max if new_index >= max
        result = value_array[new_index].to_f
        current_index = new_index
      else
        # Only one value, so just use it.
        result = value_array[0].to_f
      end
    end

    return [result, current_index]
  end

  # FINAL: Parses a semicolon-separated string of values into an array of floats.
  # Optionally shuffles the array if randomization is enabled.
  # @param value_string [String] The input string (e.g., "100;200;300").
  # @param randomize [Boolean] Whether to randomize the order of values.
  # @return [Array<Float>] An array of parsed float values.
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

  # FINAL: Adjusts the order of height values based on a starting index.
  # This allows for different vertical pattern starts.
  # @param height_values [Array<Float>] The array of height values.
  # @param start_index [Integer] The index from which to start the pattern.
  # @return [Array<Float>] The rotated array of height values.
  def self.get_height_values_with_start_index(height_values, start_index)
    return height_values if height_values.length <= 1 || start_index == 0

    # Rotate the array to start from the specified index.
    rotated = height_values[start_index..-1] + height_values[0...start_index]
    puts "[V003-SMALL-PIECES] Height rotation: #{height_values.join(';')} \u{2192} #{rotated.join(';')} (start: #{start_index})"
    rotated
  end

  # FINAL: Creates or retrieves SketchUp materials for the cladding.
  # @param color_name [String] The base name for the material.
  # @return [Array<Sketchup::Material>] An array containing the created/retrieved materials.
  def self.create_materials(color_name)
    materials_array = []
    model = Sketchup.active_model
    materials = model.materials

    # Get or create the base material.
    base_material = materials[color_name]
    unless base_material
      base_material = materials.add(color_name)
      base_material.color = Sketchup::Color.new(122, 122, 122) # Default grey color.
    end
    materials_array << base_material

    # If @@unified_material is false, one might add logic here to create
    # additional materials or variations. For now, only one material is used.
    materials_array
  end

  # FINAL: Removes the previously generated preview group from the model.
  def self.remove_preview
    if @@preview_group && @@preview_group.valid?
      model = Sketchup.active_model
      model.entities.erase_entities(@@preview_group)
      puts "[V003-SMALL-PIECES] Previous preview removed."
    end
    @@preview_group = nil # Reset the preview group reference.
  end

  # FINAL: Creates the cladding layout for a single face, incorporating
  # user-specified logic for cavity/thickness and smart small piece removal.
  # This is the core function for generating the geometry.
  # @param face_data [Hash] Data for the face (face object and its transformation matrix).
  # @param main_group [Sketchup::Group] The main group to add all cladding pieces to.
  # @param materials [Array<Sketchup::Material>] Array of materials to apply.
  # @param unit_conversion [Float] Conversion factor to SketchUp units.
  # @param length_values [Array<Float>] Array of parsed cladding lengths.
  # @param height_values [Array<Float>] Array of parsed cladding heights.
  # @param face_index [Integer] The index of the current face (for logging).
  # @param total_faces [Integer] Total number of faces being processed.
  # @param cavity_distance_su [Float] Cavity distance in SketchUp units.
  # @return [Hash] Contains counts of elements created and trimmed.
  def self.create_layout_for_face_user_logic(face_data, main_group, materials, unit_conversion, length_values, height_values, face_index, total_faces, cavity_distance_su)
    face = face_data[:face]
    face_matrix = face_data[:matrix]

    puts "[V003-SMALL-PIECES] \u{2550}\u{2550}\u{2550}\u{2550}\u{2550}\u{2550}\u{2550}\u{2550}\u{2550}\u{2550}\u{2550}\u{2550}\u{2550}\u{2550}\u{2550}\u{2550}\u{2550}\u{2550}\u{2550}\u{2550}\u{2550}\u{2550}\u{2550}\u{2550}\u{2550}\u{2550}\u{2550}\u{2550}\u{2550}\u{2550}\u{2550}\u{2550}\u{2550}\u{2550}\u{2550}\u{2550}\u{2550}\u{2550}\u{2550}\u{2550}\u{2550}\u{2550}\u{2550}\u{2550}\u{2550}\u{2550}\u{2550}\u{2550}\u{2550}\u{2550}\u{2550}\u{2550}\u{2550}\u{2550}\u{2550}\u{2550}\u{2550}\u{2550}\u{2550}\u{2550}\u{2550}\u{2550}"
    puts "[V003-SMALL-PIECES] \u{1F3AF} PROCESSING FACE #{face_index + 1}/#{total_faces} (USER LOGIC + SMART SMALL PIECES)"
    puts "[V003-SMALL-PIECES] \u{2550}\u{2550}\u{2550}\u{2550}\u{2550}\u{2550}\u{2550}\u{2550}\u{2550}\u{2550}\u{2550}\u{2550}\u{2550}\u{2550}\u{2550}\u{2550}\u{2550}\u{2550}\u{2550}\u{2550}\u{2550}\u{2550}\u{2550}\u{2550}\u{2550}\u{2550}\u{2550}\u{2550}\u{2550}\u{2550}\u{2550}\u{2550}\u{2550}\u{2550}\u{2550}\u{2550}\u{2550}\u{2550}\u{2550}\u{2550}\u{2550}\u{2550}\u{2550}\u{2550}\u{2550}\u{2550}\u{2550}\u{2550}\u{2550}\u{2550}\u{2550}\u{2550}\u{2550}\u{2550}\u{2550}\u{2550}\u{2550}\u{2550}\u{2550}\u{2550}\u{2550}\u{2550}"

    # FINAL: Get face transformation with user-specified logic for cavity and orientation.
    transform_data = get_face_transformation_matrix_user_logic(face, face_matrix, cavity_distance_su, face_index)
    face_transform = transform_data[:transform]
    original_normal = transform_data[:original_normal] # The normal of the original face in world coordinates.

    # FINAL: Get bounds with user-specified extension for corner preservation.
    local_bounds = get_face_local_bounds_with_user_extension(face, face_matrix, face_transform, cavity_distance_su, face_index)

    # Check if bounds are valid (e.g., not zero width/height).
    if local_bounds.width < 0.001 || local_bounds.height < 0.001
      puts "[V003-SMALL-PIECES] \u{274C} WARNING: Face #{face_index + 1} has invalid bounds: #{local_bounds.width.round(3)} \u{00D7} #{local_bounds.height.round(3)}. Skipping this face."
      return { elements: 0, trimmed: 0, group: nil }
    end

    # Convert global parameters to SketchUp units.
    thickness_su = @@thickness * unit_conversion
    joint_length_su = @@joint_length * unit_conversion
    joint_width_su = @@joint_width * unit_conversion

    # Calculate average length and height for layout calculations.
    avg_length = length_values.sum / length_values.length
    avg_height = height_values.sum / height_values.length
    avg_length_su = avg_length * unit_conversion
    avg_height_su = avg_height * unit_conversion

    # FINAL: Calculate starting position and required elements for full coverage.
    start_x, start_y, elements_x, elements_y = calculate_start_position_with_coverage_and_corners(
      local_bounds, avg_length_su, avg_height_su, joint_length_su, joint_width_su, face_index
    )

    # Performance limits: Cap the number of elements to prevent excessively large models.
    elements_x = [elements_x, 150].min
    elements_y = [elements_y, 150].min

    # Create a sub-group for all cladding pieces on this specific face.
    face_group = main_group.entities.add_group
    face_group.name = "Cladding_Face_#{face_index + 1}_SmartPieces"

    element_count = 0 # Counter for total cladding elements created.
    trimmed_count = 0 # Counter for elements that were trimmed by face boundaries.

    # Initialize randomization seed (synchronized across faces if enabled).
    if @@synchronize_patterns
      srand(12345 + face_index * 100) # Use a consistent seed for reproducibility across faces.
    end

    # Initialize position variables for layout iteration.
    pos_y = start_y
    row_offset = 0.0
    length_index = 0
    height_index = 0

    # SMART SMALL PIECES LOGGING.
    unit_name = get_effective_unit
    puts "[V003-SMALL-PIECES] \u{1F3AF} SMART SMALL PIECES CONTROL:"
    puts "[V003-SMALL-PIECES] \u{251C}\u{2500} Enabled: #{@@enable_small_pieces_removal ? 'YES' : 'NO'}"
    puts "[V003-SMALL-PIECES] \u{251C}\u{2500} Min piece size: #{@@min_piece_size_mm}mm"
    puts "[V003-SMALL-PIECES] \u{2514}\u{2500} Logic: Automatic gap filling to prevent small pieces"

    # Generate layout for this face, row by row.
    for row in 0...elements_y
      break if element_count >= 2000 # Safety break to prevent infinite loops or huge models.

      # Get current height for the row with optional randomization.
      if height_values.length > 1
        result = get_next_value(height_values, height_index, @@randomize_heights ? 1.0 : 0.0)
        current_height = result[0]
        height_index = result[1]
      else
        current_height = height_values[0]
      end
      current_height_su = current_height * unit_conversion

      # Calculate pattern offset for the row (e.g., for running bond).
      case @@pattern_type
      when "running_bond"
        base_offset = (row % 2) * (avg_length_su + joint_length_su) * 0.5
        if @@randomize_lengths
          random_factor = ((2.0 * rand()) - 1.0) * 0.3 # Add some randomness to the offset.
          row_offset = base_offset + (avg_length_su * random_factor)
        else
          row_offset = base_offset
        end
      when "stack_bond"
        if @@randomize_lengths
          random_factor = ((2.0 * rand()) - 1.0) * 0.1
          row_offset = avg_length_su * random_factor
        else
          row_offset = 0.0
        end
      else # Default to running bond if pattern type is unknown.
        row_offset = (row % 2) * (avg_length_su + joint_length_su) * 0.5
      end

      # SMART SMALL PIECES REMOVAL: Calculate optimal pieces for this row.
      row_width = local_bounds.width
      min_piece_size_su = if @@enable_small_pieces_removal
        @@min_piece_size_mm * unit_conversion # Convert min piece size to SketchUp units.
      else
        0.0 # If disabled, effectively no minimum size.
      end

      # Convert length values to SketchUp units for smart calculation.
      length_values_su = length_values.map { |l| l * unit_conversion }

      if @@enable_small_pieces_removal && min_piece_size_su > 0.001
        # Use the smart small pieces removal algorithm.
        row_pieces = calculate_row_layout_with_min_size(row_width, length_values_su, joint_length_su, min_piece_size_su)
        puts "[V003-SMALL-PIECES] \u{1F3AF} Row #{row + 1}: Smart layout calculated #{row_pieces.length} pieces (no small pieces < #{@@min_piece_size_mm}mm)"
      else
        # Standard pattern generation without smart removal.
        row_pieces = []
        current_row_x = 0.0 # Track progress within the row
        pattern_idx_local = 0
        while current_row_x < row_width - 0.001 && row_pieces.length < elements_x
          piece_length_candidate = length_values_su[pattern_idx_local % length_values_su.length]
          
          # Calculate remaining space in the row for this piece
          space_remaining_for_piece = row_width - current_row_x
          
          # Determine the actual length to add, ensuring it doesn't overshoot
          if (piece_length_candidate + joint_length_su) > space_remaining_for_piece + 0.001 # Check if nominal + joint would exceed
            actual_piece_length = space_remaining_for_piece # Fill the rest of the row
          else
            actual_piece_length = piece_length_candidate # Use nominal length
          end
          
          row_pieces << actual_piece_length
          current_row_x += (actual_piece_length + joint_length_su)
          pattern_idx_local += 1
        end
        # Ensure the last piece fills any tiny remaining gap due to floating point precision
        if current_row_x < row_width - 0.001 && row_pieces.length > 0
          row_pieces[-1] += (row_width - current_row_x)
        elsif row_pieces.empty? && row_width > 0.001
          row_pieces << row_width # Fallback for very small rows where no pieces fit
        end
      end

      pos_x = start_x + row_offset # Starting X position for the current row.

      # Create pieces for this row using the calculated layout.
      row_pieces.each_with_index do |piece_length_su, piece_index|
        break if element_count >= 2000 # Safety break.

        current_length_su = piece_length_su

        # Add random variation to length if enabled.
        if @@randomize_lengths
          length_variation = ((2.0 * rand()) - 1.0) * 0.05 # +/- 5% variation.
          current_length_su *= (1.0 + length_variation)
        end

        # Add random variation to height if enabled.
        if @@randomize_heights
          height_variation = ((2.0 * rand()) - 1.0) * 0.05 # +/- 5% variation.
          current_height_su *= (1.0 + height_variation)
        end

        element_right = pos_x + current_length_su
        element_top = pos_y + current_height_su

        # Check overlap with face bounds (extended for corners).
        # This trims cladding pieces that extend beyond the original face's boundaries.
        intersect_left = [pos_x, local_bounds.min.x].max
        intersect_right = [element_right, local_bounds.max.x].min
        intersect_bottom = [pos_y, local_bounds.min.y].max
        intersect_top = [element_top, local_bounds.max.y].min

        # Only create a piece if it has valid dimensions after trimming.
        if intersect_left < intersect_right && intersect_bottom < intersect_top
          trimmed_width = intersect_right - intersect_left
          trimmed_height = intersect_top - intersect_bottom

          if trimmed_width > 0.001 && trimmed_height > 0.001
            # Create points for the cladding piece in its local coordinate system (XY plane at Z=0).
            local_points = [
              Geom::Point3d.new(intersect_left, intersect_bottom, 0),
              Geom::Point3d.new(intersect_right, intersect_bottom, 0),
              Geom::Point3d.new(intersect_right, intersect_top, 0),
              Geom::Point3d.new(intersect_left, intersect_top, 0)
            ]

            # Transform local points to world coordinates using the face_transform.
            # This applies the cavity offset and correct orientation.
            world_points = local_points.map { |pt| pt.transform(face_transform) }

            begin
              # Add the face for the cladding piece to the current face's group.
              face_element = face_group.entities.add_face(world_points)
              if face_element
                # Apply material to both front and back faces.
                face_element.material = materials.first
                face_element.back_material = materials.first

                # USER-SPECIFIED THICKNESS LOGIC: Extrude the face to give it thickness.
                # The pushpull direction is `face_element.normal` because the cladding
                # is placed *outward* from the original face (due to cavity offset),
                # and we want to extrude it further *outward* to give it thickness.
                if thickness_su > 0.001
                  begin
                    face_element.pushpull(thickness_su, true) # `true` creates new faces for the extrusion.
                  rescue => pushpull_error
                    puts "[V003-SMALL-PIECES] \u{274C} Error during pushpull for piece at (#{pos_x.round(2)}, #{pos_y.round(2)}): #{pushpull_error.message}"
                    puts pushpull_error.backtrace.join("\n")
                  end
                end
                element_count += 1
                # Increment trimmed count if the piece was cut by the face boundaries.
                trimmed_count += 1 if trimmed_width < current_length_su || trimmed_height < current_height_su
              end
            rescue => e
              puts "[V003-SMALL-PIECES] \u{274C} Error creating face for piece at (#{pos_x.round(2)}, #{pos_y.round(2)}): #{e.message}"
              puts e.backtrace.join("\n")
            end
          end
        end
        pos_x += (current_length_su + joint_length_su) # Move to the next horizontal position.
      end
      pos_y += (current_height_su + joint_width_su) # Move to the next vertical row.
    end

    puts "[V003-SMALL-PIECES] \u{2514}\u{2500} Face #{face_index + 1} processed. Elements created: #{element_count}, Trimmed: #{trimmed_count}"
    return { elements: element_count, trimmed: trimmed_count, group: face_group }
  end

  # Displays a UI dialog to allow the user to input cladding parameters.
  def self.show_settings_dialog
    # Create the HTML content for the dialog.
    html = <<-HTML
    <!DOCTYPE html>
    <html>
    <head>
    <title>CladzFinal V003 Settings</title>
    <style>
      body { font-family: 'Inter', sans-serif; margin: 15px; background-color: #f0f0f0; color: #333; }
      h2 { color: #2c3e50; border-bottom: 2px solid #3498db; padding-bottom: 8px; margin-bottom: 20px; }
      .form-group { margin-bottom: 15px; display: flex; align-items: center; }
      .form-group label { flex: 0 0 150px; font-weight: bold; margin-right: 10px; color: #555; }
      .form-group input[type="text"],
      .form-group input[type="number"],
      .form-group select {
        flex: 1;
        padding: 8px;
        border: 1px solid #ccc;
        border-radius: 5px;
        font-size: 14px;
        box-shadow: inset 0 1px 3px rgba(0,0,0,0.1);
      }
      .form-group input[type="checkbox"] {
        margin-left: 10px;
        transform: scale(1.2);
      }
      .button-group { text-align: right; margin-top: 30px; }
      .button-group button {
        padding: 10px 20px;
        border: none;
        border-radius: 5px;
        cursor: pointer;
        font-size: 16px;
        font-weight: bold;
        transition: background-color 0.3s ease, transform 0.1s ease;
        box-shadow: 0 4px 6px rgba(0,0,0,0.1);
      }
      .button-group button.generate { background-color: #28a745; color: white; }
      .button-group button.generate:hover { background-color: #218838; transform: translateY(-1px); }
      .button-group button.cancel { background-color: #dc3545; color: white; margin-left: 10px; }
      .button-group button.cancel:hover { background-color: #c82333; transform: translateY(-1px); }
      .section-title { font-weight: bold; margin-top: 25px; margin-bottom: 10px; color: #3498db; }
      hr { border: 0; border-top: 1px solid #eee; margin: 20px 0; }
    </style>
    </head>
    <body>
      <h2>CladzFinal V003 Settings</h2>

      <div class="section-title">General Layout</div>
      <div class="form-group">
        <label for="length">Lengths (mm, semi-colon separated):</label>
        <input type="text" id="length" value="#{@@length}">
      </div>
      <div class="form-group">
        <label for="height">Heights (mm, semi-colon separated):</label>
        <input type="text" id="height" value="#{@@height}">
      </div>
      <div class="form-group">
        <label for="thickness">Thickness (mm):</label>
        <input type="number" id="thickness" value="#{@@thickness}" step="0.1">
      </div>
      <div class="form-group">
        <label for="joint_length">Joint Length (mm):</label>
        <input type="number" id="joint_length" value="#{@@joint_length}" step="0.1">
      </div>
      <div class="form-group">
        <label for="joint_width">Joint Width (mm):</label>
        <input type="number" id="joint_width" value="#{@@joint_width}" step="0.1">
      </div>
      <div class="form-group">
        <label for="cavity_distance">Cavity Distance (mm):</label>
        <input type="number" id="cavity_distance" value="#{@@cavity_distance}" step="0.1">
      </div>
      <div class="form-group">
        <label for="pattern_type">Pattern Type:</label>
        <select id="pattern_type">
          <option value="running_bond" #{@@pattern_type == "running_bond" ? "selected" : ""}>Running Bond</option>
          <option value="stack_bond" #{@@pattern_type == "stack_bond" ? "selected" : ""}>Stack Bond</option>
        </select>
      </div>
      <div class="form-group">
        <label for="layout_start_direction">Layout Start Direction:</label>
        <select id="layout_start_direction">
          <option value="center" #{@@layout_start_direction == "center" ? "selected" : ""}>Center</option>
          <option value="top_left" #{@@layout_start_direction == "top_left" ? "selected" : ""}>Top Left</option>
          <option value="top" #{@@layout_start_direction == "top" ? "selected" : ""}>Top</option>
          <option value="top_right" #{@@layout_start_direction == "top_right" ? "selected" : ""}>Top Right</option>
          <option value="left" #{@@layout_start_direction == "left" ? "selected" : ""}>Left</option>
          <option value="right" #{@@layout_start_direction == "right" ? "selected" : ""}>Right</option>
          <option value="bottom_left" #{@@layout_start_direction == "bottom_left" ? "selected" : ""}>Bottom Left</option>
          <option value="bottom" #{@@layout_start_direction == "bottom" ? "selected" : ""}>Bottom</option>
          <option value="bottom_right" #{@@layout_start_direction == "bottom_right" ? "selected" : ""}>Bottom Right</option>
        </select>
      </div>
      <div class="form-group">
        <label for="start_row_height_index">Start Row Height Index:</label>
        <input type="number" id="start_row_height_index" value="#{@@start_row_height_index}" min="0" step="1">
      </div>

      <hr>
      <div class="section-title">Randomization & Smart Control</div>
      <div class="form-group">
        <label for="randomize_lengths">Randomize Lengths:</label>
        <input type="checkbox" id="randomize_lengths" #{@@randomize_lengths ? "checked" : ""}>
      </div>
      <div class="form-group">
        <label for="randomize_heights">Randomize Heights:</label>
        <input type="checkbox" id="randomize_heights" #{@@randomize_heights ? "checked" : ""}>
      </div>
      <div class="form-group">
        <label for="enable_small_pieces_removal">Enable Small Pieces Removal:</label>
        <input type="checkbox" id="enable_small_pieces_removal" #{@@enable_small_pieces_removal ? "checked" : ""}>
      </div>
      <div class="form-group">
        <label for="min_piece_size_mm">Min Piece Size (mm):</label>
        <input type="number" id="min_piece_size_mm" value="#{@@min_piece_size_mm}" step="1">
      </div>

      <hr>
      <div class="section-title">Advanced Settings</div>
      <div class="form-group">
        <label for="force_horizontal_layout">Force Horizontal Layout:</label>
        <input type="checkbox" id="force_horizontal_layout" #{@@force_horizontal_layout ? "checked" : ""}>
      </div>
      <div class="form-group">
        <label for="preserve_corners">Preserve Corners:</label>
        <input type="checkbox" id="preserve_corners" #{@@preserve_corners ? "checked" : ""}>
      </div>
      <div class="form-group">
        <label for="synchronize_patterns">Synchronize Patterns (Multi-Face):</label>
        <input type="checkbox" id="synchronize_patterns" #{@@synchronize_patterns ? "checked" : ""}>
      </div>
      <div class="form-group">
        <label for="unified_material">Unified Material:</label>
        <input type="checkbox" id="unified_material" #{@@unified_material ? "checked" : ""}>
      </div>
      <div class="form-group">
        <label for="manual_unit">Manual Unit (auto for model unit):</label>
        <select id="manual_unit">
          <option value="auto" #{@@manual_unit == "auto" ? "selected" : ""}>Auto (Model Unit)</option>
          <option value="mm" #{@@manual_unit == "mm" ? "selected" : ""}>Millimeters</option>
          <option value="cm" #{@@manual_unit == "cm" ? "selected" : ""}>Centimeters</option>
          <option value="m" #{@@manual_unit == "m" ? "selected" : ""}>Meters</option>
          <option value="inches" #{@@manual_unit == "inches" ? "selected" : ""}>Inches</option>
          <option value="feet" #{@@manual_unit == "feet" ? "selected" : ""}>Feet</option>
        </select>
      </div>

      <div class="button-group">
        <button class="cancel" onclick="sketchup.cancel_dialog()">Cancel</button>
        <button class="generate" onclick="generateCladding()">Generate Cladding</button>
      </div>

      <script>
        function generateCladding() {
          const params = {
            length: document.getElementById('length').value,
            height: document.getElementById('height').value,
            thickness: parseFloat(document.getElementById('thickness').value) || 0.0, // Default to 0.0 if NaN
            joint_length: parseFloat(document.getElementById('joint_length').value) || 0.0, // Default to 0.0 if NaN
            joint_width: parseFloat(document.getElementById('joint_width').value) || 0.0,   // Default to 0.0 if NaN
            cavity_distance: parseFloat(document.getElementById('cavity_distance').value) || 0.0, // Default to 0.0 if NaN
            pattern_type: document.getElementById('pattern_type').value,
            layout_start_direction: document.getElementById('layout_start_direction').value,
            start_row_height_index: parseInt(document.getElementById('start_row_height_index').value) || 0, // Default to 0 if NaN
            randomize_lengths: document.getElementById('randomize_lengths').checked,
            randomize_heights: document.getElementById('randomize_heights').checked,
            enable_small_pieces_removal: document.getElementById('enable_small_pieces_removal').checked,
            min_piece_size_mm: parseFloat(document.getElementById('min_piece_size_mm').value) || 0.0, // Default to 0.0 if NaN
            force_horizontal_layout: document.getElementById('force_horizontal_layout').checked,
            preserve_corners: document.getElementById('preserve_corners').checked,
            synchronize_patterns: document.getElementById('synchronize_patterns').checked,
            unified_material: document.getElementById('unified_material').checked,
            manual_unit: document.getElementById('manual_unit').value
          };
          // Call a Ruby method with the collected parameters
          sketchup.generate_cladding_with_params(JSON.stringify(params));
        }
      </script>
    </body>
    </html>
    HTML

    # Create the dialog instance.
    dialog = UI::HtmlDialog.new(
      {
        :dialog_title => "CladzFinal V003 Settings",
        :preferences_key => "com.muhamadshkeir.cladzfinal_v003",
        :scrollable => true,
        :resizable => true,
        :width => 500,
        :height => 700,
        :left => 100,
        :top => 100,
        :min_width => 400,
        :min_height => 500
      })

    # Set up Ruby callbacks for the dialog.
    dialog.add_action_callback("generate_cladding_with_params") do |action_context, params_json|
      begin
        params = JSON.parse(params_json)
        # Update class variables with user inputs
        @@length = params["length"]
        @@height = params["height"]
        @@thickness = params["thickness"]
        @@joint_length = params["joint_length"]
        @@joint_width = params["joint_width"]
        @@cavity_distance = params["cavity_distance"]
        @@pattern_type = params["pattern_type"]
        @@layout_start_direction = params["layout_start_direction"]
        @@start_row_height_index = params["start_row_height_index"]
        @@randomize_lengths = params["randomize_lengths"]
        @@randomize_heights = params["randomize_heights"]
        @@enable_small_pieces_removal = params["enable_small_pieces_removal"]
        @@min_piece_size_mm = params["min_piece_size_mm"]
        @@force_horizontal_layout = params["force_horizontal_layout"]
        @@preserve_corners = params["preserve_corners"]
        @@synchronize_patterns = params["synchronize_patterns"]
        @@unified_material = params["unified_material"]
        @@manual_unit = params["manual_unit"]

        dialog.close # Close the dialog after getting parameters
        run_cladding_generator_internal # Call the internal generator method
      rescue => e
        UI.messagebox("An error occurred: #{e.to_s}\nCheck Ruby Console for details.", "CladzFinal V003 Error") # Changed e.message to e.to_s
        puts "[V003-SMALL-PIECES] \u{274C} Error in dialog callback: #{e.to_s}" # Changed e.message to e.to_s
        puts e.backtrace.join("\n")
      end
    end

    dialog.add_action_callback("cancel_dialog") do |action_context|
      dialog.close
      UI.messagebox("Cladding generation cancelled.", "CladzFinal V003")
    end

    dialog.set_html(html)
    dialog.show
    @@current_dialog = dialog # Store reference to the dialog
  end

  # Internal method to run the cladding generator once parameters are set.
  # This method is called by the UI dialog's callback.
  def self.run_cladding_generator_internal
    model = Sketchup.active_model
    selection = model.selection

    # 1. Analyze selection for faces.
    faces_data = analyze_multi_face_selection(selection)

    # 2. Validate selected faces.
    unless validate_faces_for_processing(faces_data)
      UI.messagebox("No valid faces selected or some faces are too small for cladding. Please select one or more suitable faces.")
      return # Exit if no valid faces.
    end

    # 3. Remove any previous preview to avoid clutter.
    remove_preview

    # 4. Start an undo operation for SketchUp.
    # This allows the user to undo the entire cladding generation process with a single action.
    model.start_operation("Generate Cladding (CladzFinal V003)", true) # true for undoable

    begin
      # Get the active context to add the main group to.
      active_entities, context_name = get_proper_active_context
      main_cladding_group = active_entities.add_group
      main_cladding_group.name = "CladzFinal_V003_Cladding_#{Time.now.strftime("%Y%m%d_%H%M%S")}"
      @@preview_group = main_cladding_group # Store for future removal.

      # Parse user-defined length and height values.
      length_values = parse_multi_values(@@length, @@randomize_lengths)
      height_values_raw = parse_multi_values(@@height, @@randomize_heights)

      # Adjust height values based on start index.
      height_values = get_height_values_with_start_index(height_values_raw, @@start_row_height_index)

      # Create materials.
      materials = create_materials(@@color_name)

      # Convert cavity distance to SketchUp units.
      cavity_distance_su = @@cavity_distance * get_effective_unit_conversion

      total_elements_created = 0
      total_elements_trimmed = 0

      # Iterate through each face and generate its cladding layout.
      faces_data.each_with_index do |data, index|
        result = create_layout_for_face_user_logic(
          data, main_cladding_group, materials, get_effective_unit_conversion,
          length_values, height_values, index, faces_data.length, cavity_distance_su
        )
        total_elements_created += result[:elements]
        total_elements_trimmed += result[:trimmed]
      end

      # 5. Commit the undo operation.
      model.commit_operation
      UI.messagebox("Cladding generation complete!\nTotal elements created: #{total_elements_created}\nElements trimmed by boundary: #{total_elements_trimmed}", "CladzFinal V003 Report")
      puts "[V003-SMALL-PIECES] Cladding generation finished. Total elements: #{total_elements_created}, Trimmed: #{total_elements_trimmed}"

    rescue => e
      # If an error occurs, abort the operation to prevent partial changes.
      model.abort_operation
      # Changed e.message to e.to_s for more robust error reporting.
      UI.messagebox("An error occurred during cladding generation: #{e.to_s}\nCheck Ruby Console for details.", "CladzFinal V003 Error")
      puts "[V003-SMALL-PIECES] \u{274C} FATAL ERROR: #{e.to_s}"
      puts e.backtrace.join("\n")
    end
  end

  # Main entry point for the plugin, which now shows the settings dialog.
  def self.run_cladding_generator
    show_settings_dialog
  end

  # Add a menu item to trigger the plugin.
  # This makes the plugin accessible from SketchUp's Extensions menu.
  unless file_loaded?(__FILE__)
    menu = UI.menu("Extensions")
    menu.add_item("CladzFinal V003: Generate Cladding (with UI)") { self.run_cladding_generator }
    file_loaded(__FILE__)
  end

end # End of module BR_CLADZFINAL_V003_FINAL_SMALL_PIECES

puts "CladzFinal V003 FINAL FACE NORMAL LOGIC + Smart Small Pieces Control Loaded."
