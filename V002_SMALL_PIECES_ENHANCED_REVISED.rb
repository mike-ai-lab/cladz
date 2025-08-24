# CladzFinal V002 - SMALL PIECES ENHANCED - REVISED
# Version: V002_SMALL_PIECES_ENHANCED_REVISED
# Release: 2025-07-20 08:00
# Unique Identifier: V002_SPE_20250720_0800
# Menu Item: "CladzFinal V002 Small Pieces Enhanced REVISED (2025-07-20 08:00)"
# Loading Command: load File.join(Sketchup.find_support_file('Plugins'), 'cladz', 'V002_SMALL_PIECES_ENHANCED_REVISED.rb')

puts "Loading CladzFinal V002 Small Pieces Enhanced REVISED..."

# Defines a class to hold a SketchUp face and its transformation matrix.
# This helps in handling faces within groups or components.
class CladzFinalFacePosition
  attr_accessor :face, :matrix
  def initialize
    @face = nil
    @matrix = Geom::Transformation.new # Default to identity matrix
  end
end

module BR_CLADZFINAL_V002_SMALL_PIECES_ENHANCED

  # Class variables to store layout parameters, accessible throughout the module.
  # These are populated from the UI dialog or default values.
  @@length = "800;900;1000;1100;1200"
  @@height = "450;300;150"
  @@thickness = 20.0
  @@joint_length = 3.0
  @@joint_width = 3.0
  @@color_name = "CladzFinal-V002-SmallPiecesEnhanced" # Material color name
  @@pattern_type = "running_bond"
  @@manual_unit = "auto" # Auto-detects model units by default
  @@layout_start_direction = "center" # Where the layout pattern begins on the face
  @@start_row_height_index = 2 # Index for initial row height in sequence
  @@randomize_lengths = false
  @@randomize_heights = false
  @@enable_small_pieces_removal = true
  @@min_piece_size_mm = 150.0
  @@preview_group = nil # Stores the SketchUp group for preview objects
  @@current_dialog = nil # Reference to the active HTML dialog
  @@current_face_position = nil # Stores the selected face and its position

  # Helper method to get the current model's unit name as a string.
  def self.get_unit_name
    unit = Sketchup.active_model.options["UnitsOptions"]["LengthUnit"]
    unit_names = ["inches", "feet", "mm", "cm", "m"]
    unit_names[unit] || "cm" # Default to 'cm' if unit is unknown
  end

  # Helper method to get the conversion factor from input units to SketchUp's internal units (inches).
  def self.get_unit_conversion
    unit = Sketchup.active_model.options["UnitsOptions"]["LengthUnit"]
    # Conversion factors to inches:
    # 0: inches (1.0)
    # 1: feet (12.0)
    # 2: mm (0.1/2.54)
    # 3: cm (1.0/2.54)
    # 4: m (100.0/2.54)
    conversions = [1.0, 12.0, 0.1/2.54, 1.0/2.54, 100.0/2.54]
    return conversions[unit] if unit >= 0 && unit <= 4
    1.0/2.54 # Default to cm conversion if unknown
  end

  # Determines the effective unit based on user's manual selection or auto-detection.
  def self.get_effective_unit
    if @@manual_unit == "auto"
      get_unit_name
    else
      @@manual_unit
    end
  end

  # Gets the unit conversion factor based on the effective unit.
  def self.get_effective_unit_conversion
    unit = get_effective_unit
    case unit
    when "mm"; 0.1/2.54
    when "cm"; 1.0/2.54
    when "m"; 100.0/2.54
    when "feet"; 12.0
    when "inches"; 1.0
    else; get_unit_conversion # Fallback to model's unit conversion
    end
  end

  # Creates or retrieves materials in the SketchUp model.
  def self.create_materials(color_name)
    model = Sketchup.active_model
    materials = model.materials
    base_material = materials[color_name]
    unless base_material
      base_material = materials.add(color_name)
      base_material.color = Sketchup::Color.new(122, 122, 122) # Default grey color
    end
    [base_material]
  end

  # Removes the existing preview group from the model.
  def self.remove_preview
    if @@preview_group && @@preview_group.valid?
      model = Sketchup.active_model
      model.entities.erase_entities(@@preview_group)
    end
    @@preview_group = nil
  end

  # Parses a string of values (e.g., "800;900") into an array of floats.
  # Can randomize the order if requested.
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

  # Determines the current active entities context (model or inside a group/component).
  def self.get_active_context
    model = Sketchup.active_model
    if model.active_path && model.active_path.length > 0
      [model.active_entities, "Active Group/Component"]
    else
      [model.entities, "Model"]
    end
  end

  # Calculates the starting X,Y position of the layout pattern based on user's direction choice.
  def self.calculate_start_position_by_direction(cutting_bounds, total_width, total_height)
    # cutting_bounds: the bounding box of the selected face
    # total_width, total_height: the dimensions of the *entire grid* of pieces
    case @@layout_start_direction
    when "top_left"
      [cutting_bounds.min.x, cutting_bounds.max.y - total_height]
    when "top"
      [cutting_bounds.min.x + (cutting_bounds.width - total_width) / 2.0, cutting_bounds.max.y - total_height]
    when "top_right"
      [cutting_bounds.max.x - total_width, cutting_bounds.max.y - total_height]
    when "left"
      [cutting_bounds.min.x, cutting_bounds.min.y + (cutting_bounds.height - total_height) / 2.0]
    when "center"
      [cutting_bounds.min.x + (cutting_bounds.width - total_width) / 2.0,
       cutting_bounds.min.y + (cutting_bounds.height - total_height) / 2.0]
    when "right"
      [cutting_bounds.max.x - total_width, cutting_bounds.min.y + (cutting_bounds.height - total_height) / 2.0]
    when "bottom_left"
      [cutting_bounds.min.x, cutting_bounds.min.y]
    when "bottom"
      [cutting_bounds.min.x + (cutting_bounds.width - total_width) / 2.0, cutting_bounds.min.y]
    when "bottom_right"
      [cutting_bounds.max.x - total_width, cutting_bounds.min.y]
    else # Default to center
      [cutting_bounds.min.x + (cutting_bounds.width - total_width) / 2.0,
       cutting_bounds.min.y + (cutting_bounds.height - total_height) / 2.0]
    end
  end

  # Rotates height values based on a starting index for sequential patterns.
  def self.get_height_values_with_start_index(height_values, start_index)
    return height_values if height_values.length <= 1 || start_index == 0
    # Create a rotated array starting from the specified index
    rotated = height_values[start_index..-1] + height_values[0...start_index]
    puts "[V002_SPE] Height rotation: #{height_values.join(';')} -> #{rotated.join(';')} (start: #{start_index})"
    rotated
  end

  # Gets the next value from an array, with optional randomization.
  def self.get_next_value(value_array, current_index, randomize_factor)
    result = 0.0
    if randomize_factor == 0.0 || !randomize_factor # Sequential access
      current_index = 0 if current_index >= value_array.length # Loop back to start
      result = value_array[current_index].to_f
      current_index = current_index + 1
    else # Random access
      max = value_array.length
      if max > 1
        # Get a random index different from current, then update current_index
        new_index = current_index
        while new_index == current_index
          new_index = (rand * max).to_i
        end
        result = value_array[new_index].to_f
        current_index = new_index
      else # Only one value, no randomization needed
        result = value_array[0].to_f
      end
    end
    return [result, current_index]
  end

  # Calculates piece lengths for a single row, ensuring no pieces smaller than min_piece_size_su
  # and that the entire row_width is filled without gaps.
  # This function works on a *conceptual* row width, assuming ideal conditions.
  # Actual trimming to face bounds happens in `create_layout`.
  def self.calculate_row_layout_with_min_size(row_width, length_values_su, joint_length_su, min_piece_size_su, randomize_lengths)
    pieces = [] # Stores lengths of pieces for this row
    remaining_width = row_width # Current width left to fill in the row
    length_index = 0 # To track current position in length_values_su array

    # Loop until the row is filled or too many pieces are generated (safety)
    while remaining_width > Sketchup.precision && pieces.length < 50
      # Get the next preferred piece length from the array
      current_length_su, length_index = if length_values_su.length > 1
                                           get_next_value(length_values_su, length_index, randomize_lengths ? 1.0 : 0.0)
                                         else
                                           [length_values_su[0], 0]
                                         end

      # Calculate the space that would remain after placing this piece and a joint
      space_after_this_piece_and_joint = remaining_width - current_length_su - joint_length_su

      # Case 1: The current piece fills all or most of the remaining width.
      # This happens if current_length_su is very close to or greater than remaining_width.
      if current_length_su >= remaining_width - Sketchup.precision # Use precision for comparison
        pieces << remaining_width # Extend current piece to exactly fill remaining width
        remaining_width = 0.0 # Row is filled
        break
      # Case 2: Placing the current piece would leave a gap too small for a new piece.
      # This piece needs to be extended to absorb that small remaining space.
      elsif space_after_this_piece_and_joint > Sketchup.precision && space_after_this_piece_and_joint < min_piece_size_su
        # Extend the current piece to cover its length, the joint, and the small remainder.
        pieces << (current_length_su + joint_length_su + space_after_this_piece_and_joint)
        remaining_width = 0.0 # Row is filled
        break
      # Case 3: Normal scenario. Place the piece and continue.
      else
        pieces << current_length_su
        remaining_width -= (current_length_su + joint_length_su)
      end
    end

    # Safety Fallback: If any tiny remaining width exists after the loop, add it to the last piece.
    if remaining_width > Sketchup.precision
      if pieces.empty?
        pieces << row_width # If for some reason no pieces were added, make one large piece.
      else
        last_piece = pieces.pop # Get the last piece
        # Extend it to cover the remaining width and potentially the last joint.
        pieces << (last_piece + remaining_width + joint_length_su)
      end
    end

    pieces # Return the calculated list of piece lengths
  end


  # MAIN LAYOUT CREATION WITH ENHANCED SMALL PIECES REMOVAL AND GAP FILLING
  # This method generates the 3D geometry for the cladding layout on the selected face.
  def self.create_layout(face_position, redo_mode = 0, options = {})
    # Ensure a face position object and a valid face are provided.
    return 0 unless face_position && face_position.face

    is_preview = options[:preview] || false # Determine if this is a preview or final creation

    begin
      model = Sketchup.active_model # Get the active SketchUp model

      # Determine the context for adding entities (model root or active group/component)
      active_entities, context_name = get_active_context

      # Start an undo operation for final creation, or prepare for preview removal.
      if is_preview
        puts "[V002_SPE] Creating preview with enhanced small piece removal in #{context_name}..."
        remove_preview # Clear previous preview
      else
        model.start_operation("CladzFinal V002 Small Pieces Enhanced REVISED", true) # Start undo operation
        puts "[V002_SPE] Creating layout with enhanced small piece removal in #{context_name}..."
        remove_preview # Clear any lingering preview before final creation
      end

      # Get unit conversion factors based on user settings or model units.
      unit_conversion = get_effective_unit_conversion
      unit_name = get_effective_unit

      # Parse user-defined length and height values.
      length_values = parse_multi_values(@@length.to_s, false)
      height_values = parse_multi_values(@@height.to_s, false)

      # Apply safe default dimensions if user input is empty.
      if length_values.empty?
        case unit_name
        when "mm"; length_values = [800.0, 900.0, 1000.0, 1100.0, 1200.0]
        when "cm"; length_values = [80.0, 90.0, 100.0, 110.0, 120.0]
        when "m"; length_values = [0.8, 0.9, 1.0, 1.1, 1.2]
        else; length_values = [32.0, 36.0, 40.0, 44.0, 48.0]
        end
      end

      if height_values.empty?
        case unit_name
        when "mm"; height_values = [450.0, 300.0, 150.0]
        when "cm"; height_values = [45.0, 30.0, 15.0]
        when "m"; height_values = [0.45, 0.3, 0.15]
        else; height_values = [18.0, 12.0, 6.0]
        end
      end

      # Apply initial rotation to height values if a starting index is specified.
      height_values = get_height_values_with_start_index(height_values, @@start_row_height_index)

      puts "[V002_SPE] Using lengths: #{length_values.map{|v| v.round(1)}.join(';')} #{unit_name}"
      puts "[V002_SPE] Using heights: #{height_values.map{|v| v.round(1)}.join(';')} #{unit_name}"
      puts "[V002_SPE] Small pieces removal: #{@@enable_small_pieces_removal ? 'ENABLED' : 'DISABLED'} (min: #{@@min_piece_size_mm}mm)"

      # Convert all relevant dimensions to SketchUp's internal units (inches).
      thickness_su = @@thickness * unit_conversion
      joint_length_su = @@joint_length * unit_conversion
      joint_width_su = @@joint_width * unit_conversion

      face = face_position.face
      original_bounds = face.bounds # Original bounding box of the face (in its local space)
      # Transform face bounds to model space if the face is inside a group/component.
      # This ensures correct world-space coordinates for placement.
      cutting_bounds = original_bounds.transform(face_position.matrix)

      layout_width = cutting_bounds.max.x - cutting_bounds.min.x
      layout_height = cutting_bounds.max.y - cutting_bounds.min.y

      # Calculate average dimensions for estimating layout size.
      avg_length = length_values.sum / length_values.length
      avg_height = height_values.sum / height_values.length
      avg_length_su = avg_length * unit_conversion
      avg_height_su = avg_height * unit_conversion

      # Estimate number of elements to adequately cover the face, plus buffer for pattern offsets.
      estimated_elements_x = (layout_width / (avg_length_su + joint_length_su)).ceil + 3
      estimated_elements_y = (layout_height / (avg_height_su + joint_width_su)).ceil + 3

      # Apply performance limits to prevent excessive element generation.
      estimated_elements_x = [estimated_elements_x, 100].min
      estimated_elements_y = [estimated_elements_y, 100].min

      # Calculate the overall starting position for the pattern grid based on the chosen direction.
      total_pattern_grid_width = estimated_elements_x * avg_length_su + (estimated_elements_x - 1) * joint_length_su
      total_pattern_grid_height = estimated_elements_y * avg_height_su + (estimated_elements_y - 1) * joint_width_su

      start_x, start_y = calculate_start_position_by_direction(cutting_bounds, total_pattern_grid_width, total_pattern_grid_height)

      puts "[V002_SPE] Setup: Estimated #{estimated_elements_x}x#{estimated_elements_y} elements from #{@@layout_start_direction}."

      # Create or retrieve the material for the cladding pieces.
      materials = create_materials(@@color_name)
      base_material = materials.first

      # Create the main group that will contain all generated cladding pieces.
      if is_preview
        main_group = active_entities.add_group
        main_group.name = "CladzFinal V002 Small Pieces Enhanced Preview"
        @@preview_group = main_group
      else
        main_group = active_entities.add_group
        main_group.name = "CladzFinal V002 Small Pieces Enhanced Layout"
      end

      # Calculate the minimum piece size in SketchUp units.
      # Ensure it's not effectively zero, even if the user inputs 0.
      min_piece_size_su = if @@enable_small_pieces_removal
        [@@min_piece_size_mm * unit_conversion, Sketchup.precision * 10].max
      else
        0.0 # No minimum size if feature is disabled
      end

      puts "[V002_SPE] Effective minimum piece size for geometry creation: #{(min_piece_size_su / unit_conversion).round(2)}#{unit_name}"

      # Convert length values to SketchUp units for direct use in calculations.
      length_values_su = length_values.map { |v| v * unit_conversion }

      # --- Main Layout Generation Loop ---
      current_y = start_y # Start Y position for the first row
      row_counter = 0     # Counter for rows, used for pattern offsets
      element_count = 0   # Total count of generated elements

      # Loop through rows until we exceed the face's height or hit an element limit.
      while current_y < cutting_bounds.max.y - Sketchup.precision && element_count < 2000
        # Get the height for the current row.
        current_height_val, height_index = if height_values.length > 1
                                            get_next_value(height_values, height_index, @@randomize_heights ? 1.0 : 0.0)
                                          else
                                            [height_values[0], 0]
                                          end
        current_height_su = current_height_val * unit_conversion

        # Determine the actual vertical bounds for the current row, clamped by the face's top edge.
        row_bottom_y = current_y
        row_top_y = [current_y + current_height_su, cutting_bounds.max.y].min
        actual_row_height_su = row_top_y - row_bottom_y

        # If the effective row height is too small or this row is completely beyond the face, skip.
        if actual_row_height_su < min_piece_size_su || row_bottom_y >= cutting_bounds.max.y - Sketchup.precision
          current_y += current_height_su + joint_width_su # Advance Y to avoid infinite loop
          row_counter += 1
          next
        end

        # Calculate the horizontal offset for the current row based on the pattern type.
        row_offset = 0.0
        case @@pattern_type
        when "running_bond"
          base_offset = (row_counter % 2) * (avg_length_su + joint_length_su) * 0.5
          if @@randomize_lengths
            # Add a random shift to the running bond offset
            row_offset = base_offset + ((rand - 0.5) * avg_length_su * 0.6)
          else
            row_offset = base_offset
          end
        when "stack_bond"
          if @@randomize_lengths
            # Add a small random shift for stack bond (maintains vertical alignment but adds variance)
            row_offset = (rand - 0.5) * avg_length_su * 0.2
          else
            row_offset = 0.0
          end
        end

        # Determine the logical starting X for the very first piece of this pattern row.
        # This starting point can be before `cutting_bounds.min.x` due to the `row_offset`.
        logical_row_start_x = start_x + row_offset

        # Calculate a "virtual" width for `calculate_row_layout_with_min_size`.
        # This width must be large enough to guarantee that enough pieces are generated
        # to cover the *entire* `cutting_bounds.width`, even if the pattern starts off-face.
        # Adding `avg_length_su * 2` is a generous buffer.
        virtual_calc_width = cutting_bounds.width + row_offset.abs + (avg_length_su * 2)

        # Get the list of piece lengths from the pure layout logic (no boundary clipping here).
        potential_pieces_lengths = calculate_row_layout_with_min_size(virtual_calc_width, length_values_su, joint_length_su, min_piece_size_su, @@randomize_lengths)

        pieces_for_current_row = [] # This array will store final piece data for this row {start_x, end_x, length}
        current_x_pos_in_pattern = logical_row_start_x # Cursor tracking the theoretical pattern position

        # Process each potential piece length to trim it against the face boundaries and apply merging logic.
        potential_pieces_lengths.each do |piece_len_from_calc|
          # Theoretical start and end of this piece in the overall pattern.
          piece_theoretical_start_x = current_x_pos_in_pattern
          piece_theoretical_end_x = current_x_pos_in_pattern + piece_len_from_calc

          # Calculate the intersection of this piece with the face's horizontal bounds.
          intersect_left = [piece_theoretical_start_x, cutting_bounds.min.x].max
          intersect_right = [piece_theoretical_end_x, cutting_bounds.max.x].min

          # Check if there is a meaningful horizontal overlap.
          if intersect_left < intersect_right - Sketchup.precision # Ensure minimum positive width
            trimmed_piece_length = intersect_right - intersect_left

            # --- Small Piece Removal and Extension Logic (The core fix for the image issue) ---
            if @@enable_small_pieces_removal && trimmed_piece_length < min_piece_size_su
              # This piece, after being clipped by the face edge, is too small.
              # It must be merged with the *previous* piece in this row, if one exists.
              if pieces_for_current_row.last # Check if there's a previous piece to extend
                last_piece_info = pieces_for_current_row.pop # Remove the last piece to modify it
                new_extended_end_x = intersect_right # Extend to the right end of the current small piece's visible part

                # Calculate the new length for the extended previous piece.
                extended_length = new_extended_end_x - last_piece_info[:start_x]

                # Only add the extended piece if it's now large enough and doesn't overshoot
                # the face's right boundary excessively (small buffer for precision).
                if extended_length >= min_piece_size_su && new_extended_end_x <= cutting_bounds.max.x + Sketchup.precision
                  pieces_for_current_row << {
                    start_x: last_piece_info[:start_x],
                    end_x: new_extended_end_x,
                    length: extended_length
                  }
                  # puts "[V002_SPE] Merged small piece into previous. New length: #{(extended_length / unit_conversion).round(1)}#{unit_name}"
                else
                  # If extension fails or becomes invalid, re-add the original last piece if it was valid.
                  pieces_for_current_row << last_piece_info if last_piece_info[:length] >= min_piece_size_su
                  # The current small piece is effectively discarded.
                end
              else
                # If this is the very first piece in the row and it's too small after trimming,
                # it's simply skipped. The pattern will start from the next valid piece or later.
                # puts "[V002_SPE] First visible piece trimmed too small (#{(trimmed_piece_length / unit_conversion).round(1)}#{unit_name}) and skipped."
              end
            elsif trimmed_piece_length >= min_piece_size_su # If the piece is large enough after trimming
              pieces_for_current_row << {
                start_x: intersect_left,
                end_x: intersect_right,
                length: trimmed_piece_length
              }
            end
          end # end if intersect_left < intersect_right

          # Advance the cursor for the next piece in the logical pattern, regardless of trimming.
          current_x_pos_in_pattern += piece_len_from_calc + joint_length_su

          # Stop processing potential pieces for this row if we've covered the right face boundary
          # with enough buffer to ensure the last piece has been considered.
          break if current_x_pos_in_pattern > cutting_bounds.max.x + avg_length_su
        end # end of potential_pieces_lengths.each

        # --- Final Horizontal Gap Filling for the row ---
        # Ensure the last piece in the row extends precisely to cutting_bounds.max.x
        # if there's a small gap at the end.
        if pieces_for_current_row.last
          last_piece = pieces_for_current_row.last
          # Check if the last piece ends before the face's right edge (allowing for tiny precision differences)
          if last_piece[:end_x] < cutting_bounds.max.x - Sketchup.precision
            gap_at_end = cutting_bounds.max.x - last_piece[:end_x]
            # If there's a meaningful gap, extend the last piece to fill it.
            if gap_at_end > Sketchup.precision
              last_piece[:end_x] = cutting_bounds.max.x
              last_piece[:length] = last_piece[:end_x] - last_piece[:start_x]
              puts "[V002_SPE] Final extension of last piece in row to fill to face end. New length: #{(last_piece[:length] / unit_conversion).round(1)}#{unit_name}"
            end
          end
        # Handle the very rare case where no pieces were generated for a row but the row's width is substantial.
        elsif cutting_bounds.width >= min_piece_size_su
           # Create a single piece spanning the entire width to prevent a full row gap.
           pieces_for_current_row << {
             start_x: cutting_bounds.min.x,
             end_x: cutting_bounds.max.x,
             length: cutting_bounds.width
           }
           puts "[V002_SPE] No pieces generated for row #{row_counter}, created single spanning piece."
        end


        # --- Create Geometry for the Determined Pieces in this Row ---
        pieces_for_current_row.each do |piece_info|
          final_width = piece_info[:length]
          final_start_x = piece_info[:start_x]
          final_end_x = piece_info[:end_x]

          # Ensure the piece still meets minimum size after all adjustments before creating geometry.
          # Also check height against minimum size.
          if final_width >= min_piece_size_su && actual_row_height_su >= min_piece_size_su
            points = [
              Geom::Point3d.new(final_start_x, row_bottom_y, 0),
              Geom::Point3d.new(final_end_x, row_bottom_y, 0),
              Geom::Point3d.new(final_end_x, row_top_y, 0),
              Geom::Point3d.new(final_start_x, row_top_y, 0)
            ]

            begin
              # Add the face to the main group's entities.
              face_element = main_group.entities.add_face(points)
              if face_element
                # Apply material to both front and back faces.
                face_element.material = base_material
                face_element.back_material = base_material

                # Push/pull the face to create 3D thickness.
                if thickness_su > Sketchup.precision # Only pushpull if thickness is significant
                  begin
                    face_element.pushpull(-thickness_su.abs) # Push in the negative Z direction
                  rescue => e
                    puts "[V002_SPE] Could not add thickness to piece: #{e.message}"
                  end
                end
                element_count += 1 # Increment total element count
              end
            rescue => e
              puts "[V002_SPE] Error creating piece geometry: #{e.message}"
            end
          end
        end # end of pieces_for_current_row.each

        current_y += current_height_su + joint_width_su # Advance to the next row's starting Y
        row_counter += 1 # Increment row counter for pattern offset calculation for the next row
      end # end of while current_y loop

      puts "[V002_SPE] Layout generation complete. Total elements attempted: #{element_count}"

      # Final count of elements (faces/groups) within the main generated group.
      final_count = 0
      main_group.entities.each do |entity|
        if entity.is_a?(Sketchup::Face) || entity.is_a?(Sketchup::Group) || entity.is_a?(Sketchup::ComponentInstance)
          final_count += 1
        end
      end

      # Commit the undo operation for final creation, or just log for preview.
      if !is_preview
        model.commit_operation # Finalize the undoable operation
        puts "[V002_SPE] REVISED Small Pieces Enhanced layout completed: #{final_count} final elements"

        enhancement_msg = @@enable_small_pieces_removal ?
          "\n✅ Small pieces (<#{@@min_piece_size_mm}mm) removed and extended" :
          "\n⚠️ Small pieces removal disabled"

        # Show success message to the user.
        UI.messagebox("✅ V002 Small Pieces Enhanced REVISED Layout completed!\n\n#{final_count} elements created#{enhancement_msg}\nPattern: #{@@pattern_type.gsub('_', ' ').capitalize}\nStart: #{@@layout_start_direction}\n\nFeatures:\n• REVISED automatic small piece removal\n• Seamless layout enhancement\n• Construction standards compliance")
      else
        puts "[V002_SPE] REVISED Small Pieces Enhanced preview completed: #{final_count} final elements"
      end

      puts "[V002_SPE] ✅ SUCCESS: #{final_count} elements with REVISED SMALL PIECES ENHANCED from #{@@layout_start_direction}!"
      return 1 # Indicate success

    rescue => e
      # Error handling: Abort operation if in creation mode and display error.
      puts "[V002_SPE] ERROR: #{e.message}"
      puts e.backtrace # Print full backtrace to Ruby Console for debugging
      if !is_preview
        model.abort_operation if model # Abort current SketchUp operation
      end
      UI.messagebox("⛔ CladzFinal V002 Small Pieces Enhanced REVISED Error:\n#{e.message}\n\nPlease check Ruby Console for details.", MB_OK, "Layout Error")
      return 0 # Indicate failure
    end
  end

  # Displays the HTML dialog for user input.
  def self.display_dialog(face_position, redo_mode = 0)
    @@current_face_position = face_position # Store the face position for later use

    # Define options for the HTML dialog.
    dialog_options = {
      :dialog_title => "CladzFinal V002 Small Pieces Enhanced (2025-07-20 08:00)",
      :preferences_key => "CladzFinalV002SmallPiecesEnhanced",
      :scrollable => true,
      :resizable => true,
      :width => 500,
      :height => 600,
      :left => 200,
      :top => 100,
      :min_width => 400,
      :min_height => 500,
      :style => UI::HtmlDialog::STYLE_DIALOG
    }

    @@current_dialog = UI::HtmlDialog.new(dialog_options) # Create a new HTML dialog instance

    # Generate the HTML content for the dialog.
    html_content = create_dialog_html
    @@current_dialog.set_html(html_content)

    # Set up callbacks to allow communication between HTML and Ruby.
    setup_dialog_callbacks(@@current_dialog, face_position, redo_mode)

    @@current_dialog.show # Display the dialog

    puts "[V002_SPE] Dialog displayed: V002 Small Pieces Enhanced REVISED (2025-07-20 08:00)"
  end

  # Generates the HTML content for the dialog, dynamically setting initial values.
  def self.create_dialog_html
    effective_unit = get_effective_unit # Get the current effective unit for display

    # HTML structure and inline CSS for the dialog.
    html = <<~HTML
      <!DOCTYPE html>
      <html>
      <head>
        <title>CladzFinal V002 Small Pieces Enhanced</title>
        <style>
          * { box-sizing: border-box; margin: 0; padding: 0; }
          body {
            font-family: -apple-system, BlinkMacSystemFont, 'Segoe UI', Roboto, sans-serif;
            background: #ffffff;
            color: #000000;
            padding: 12px;
            font-size: 13px;
          }
          .container { max-width: 460px; margin: 0 auto; }
          .header {
            text-align: center;
            margin-bottom: 16px;
            padding-bottom: 12px;
            border-bottom: 1px solid #d1d1d6;
          }
          .title { font-size: 18px; font-weight: 600; margin-bottom: 2px; }
          .subtitle { font-size: 11px; color: #6d6d70; }
          .section {
            background: #f8f9fa;
            border-radius: 8px;
            padding: 12px;
            margin-bottom: 12px;
            border: 1px solid #d1d1d6;
          }
          .section-title {
            font-size: 13px;
            font-weight: 600;
            margin-bottom: 8px;
            color: #000000;
            display: flex;
            align-items: center;
            gap: 6px;
          }
          .form-group { margin-bottom: 8px; }
          .label {
            display: block;
            font-size: 11px;
            font-weight: 500;
            margin-bottom: 3px;
            color: #000000;
          }
          .input, .select {
            width: 100%;
            padding: 6px 8px;
            border: 1px solid #d1d1d6;
            border-radius: 4px;
            background: #ffffff;
            color: #000000;
            font-size: 12px;
          }
          .input:focus, .select:focus {
            outline: none;
            border-color: #007aff;
            box-shadow: 0 0 0 2px rgba(0, 122, 255, 0.1);
          }
          .input-group { display: flex; gap: 6px; }
          .input-group .input { flex: 1; }
          .unit-display {
            background: #f8f9fa;
            border: 1px solid #d1d1d6;
            border-radius: 4px;
            padding: 6px 8px;
            font-size: 11px;
            font-weight: 500;
            color: #6d6d70;
            min-width: 40px;
            text-align: center;
          }
          .hint { font-size: 10px; color: #6d6d70; margin-top: 1px; }
          .row { display: flex; gap: 8px; }
          .col { flex: 1; }
          .direction-grid {
            display: grid;
            grid-template-columns: repeat(3, 1fr);
            gap: 4px;
            margin-top: 6px;
          }
          .direction-btn {
            padding: 6px 2px;
            border: 1px solid #d1d1d6;
            border-radius: 4px;
            background: #ffffff;
            color: #000000;
            font-size: 10px;
            cursor: pointer;
            text-align: center;
          }
          .direction-btn:hover { background: #f8f9fa; }
          .direction-btn.active {
            background: #007aff;
            color: white;
            border-color: #007aff;
          }
          .buttons { display: flex; gap: 6px; margin-bottom: 16px; }
          .btn {
            flex: 1;
            padding: 10px;
            border: none;
            border-radius: 6px;
            font-size: 12px;
            font-weight: 600;
            cursor: pointer;
          }
          .btn-primary { background: #007aff; color: white; }
          .btn-primary:hover { background: #0056cc; }
          .btn-secondary {
            background: #f8f9fa;
            color: #000000;
            border: 1px solid #d1d1d6;
          }
          .btn-secondary:hover { background: #d1d1d6; }
          .checkbox-label {
            display: flex;
            align-items: center;
            gap: 4px;
            font-size: 11px;
            cursor: pointer;
          }
          .checkbox-label input[type="checkbox"] { width: auto; margin: 0; }
          .feature-section {
            background: linear-gradient(135deg, #28a745, #20c997);
            color: white;
            border: none;
          }
          .feature-section .section-title { color: white; }
          .feature-section .hint { color: rgba(255, 255, 255, 0.8); }
          .feature-section .input {
            background: rgba(255, 255, 255, 0.9);
            color: #333;
            border: 1px solid rgba(255, 255, 255, 0.3);
          }
        </style>
      </head>
      <body>
        <div class="container">
          <div class="header">
            <div class="title">CladzFinal V002 Small Pieces Enhanced</div>
            <div class="subtitle">2025-07-20 08:00 • REVISED Automatic Small Piece Removal & Gap Filling</div>
          </div>

          <div class="buttons">
            <button class="btn btn-secondary" onclick="generatePreview()">🔍 Preview</button>
            <button class="btn btn-primary" onclick="commitLayout()">✅ Create</button>
          </div>

          <div class="section feature-section">
            <div class="section-title">🎯 Small Pieces Enhancement (REVISED)</div>
            <div class="form-group">
              <label class="checkbox-label">
                <input type="checkbox" id="enable-small-pieces-removal" #{@@enable_small_pieces_removal ? 'checked' : ''}>
                Enable REVISED automatic small piece removal & gap filling
              </label>
              <div class="hint">Removes pieces smaller than minimum size and extends previous pieces to fill gaps</div>
            </div>
            <div class="form-group">
              <label class="label">Minimum Piece Size (mm)</label>
              <input type="number" class="input" id="min-piece-size" value="#{@@min_piece_size_mm}" min="50" max="500">
              <div class="hint">Pieces smaller than this will be merged or extended</div>
            </div>
          </div>

          <div class="section">
            <div class="section-title">📐 Dimensions</div>
            <div class="row">
              <div class="col">
                <div class="form-group">
                  <label class="label">Length</label>
                  <div class="input-group">
                    <input type="text" class="input" id="length" value="#{@@length}">
                    <div class="unit-display" id="length-unit">#{effective_unit}</div>
                  </div>
                  <div class="hint">Multi: 800;900;1000;1100;1200</div>
                </div>
                <div class="form-group">
                  <label class="checkbox-label">
                    <input type="checkbox" id="randomize-lengths" #{@@randomize_lengths ? 'checked' : ''}>
                    🎲 Randomize Lengths
                  </label>
                </div>
              </div>
              <div class="col">
                <div class="form-group">
                  <label class="label">Height</label>
                  <div class="input-group">
                    <input type="text" class="input" id="height" value="#{@@height}">
                    <div class="unit-display" id="height-unit">#{effective_unit}</div>
                  </div>
                  <div class="hint">Multi: 450;300;150</div>
                </div>
                <div class="form-group">
                  <label class="checkbox-label">
                    <input type="checkbox" id="randomize-heights" #{@@randomize_heights ? 'checked' : ''}>
                    🎲 Randomize Heights
                  </label>
                </div>
              </div>
            </div>

            <div class="form-group">
              <label class="label">Start Row Height</label>
              <select class="select" id="start-row-height">
                <option value="0" #{@@start_row_height_index == 0 ? 'selected' : ''}>Start with 450 (1/3)</option>
                <option value="1" #{@@start_row_height_index == 1 ? 'selected' : ''}>Start with 300 (2/3)</option>
                <option value="2" #{@@start_row_height_index == 2 ? 'selected' : ''}>Start with 150 (3/3)</option>
              </select>
            </div>
          </div>

          <div class="section">
            <div class="section-title">🎯 Layout Starting Point</div>
            <div class="direction-grid">
              <div class="direction-btn" data-direction="top_left" onclick="selectDirection('top_left')">↖ TL</div>
              <div class="direction-btn" data-direction="top" onclick="selectDirection('top')">↑ Top</div>
              <div class="direction-btn" data-direction="top_right" onclick="selectDirection('top_right')">↗ TR</div>
              <div class="direction-btn" data-direction="left" onclick="selectDirection('left')">← Left</div>
              <div class="direction-btn" data-direction="center" onclick="selectDirection('center')">⊙ Center</div>
              <div class="direction-btn" data-direction="right" onclick="selectDirection('right')">Right →</div>
              <div class="direction-btn" data-direction="bottom_left" onclick="selectDirection('bottom_left')">↙ BL</div>
              <div class="direction-btn" data-direction="bottom" onclick="selectDirection('bottom')">↓ Bottom</div>
              <div class="direction-btn" data-direction="bottom_right" onclick="selectDirection('bottom_right')">↘ BR</div>
            </div>
          </div>

          <div class="section">
            <div class="section-title">⚙️ Settings</div>
            <div class="row">
              <div class="col">
                <div class="form-group">
                  <label class="label">Thickness</label>
                  <div class="input-group">
                    <input type="number" class="input" id="thickness" value="#{@@thickness}" min="1">
                    <div class="unit-display" id="thickness-unit">#{effective_unit}</div>
                  </div>
                </div>
              </div>
              <div class="col">
                <div class="form-group">
                  <label class="label">Pattern</label>
                  <select class="select" id="pattern-type">
                    <option value="running_bond" #{@@pattern_type == "running_bond" ? 'selected' : ''}>Running Bond</option>
                    <option value="stack_bond" #{@@pattern_type == "stack_bond" ? 'selected' : ''}>Stack Bond</option>
                  </select>
                </div>
              </div>
            </div>

            <div class="row">
              <div class="col">
                <div class="form-group">
                  <label class="label">Joint Length</label>
                  <div class="input-group">
                    <input type="number" class="input" id="joint-length" value="#{@@joint_length}" step="0.1">
                    <div class="unit-display" id="joint-length-unit">#{effective_unit}</div>
                  </div>
                </div>
              </div>
              <div class="col">
                <div class="form-group">
                  <label class="label">Joint Width</label>
                  <div class="input-group">
                    <input type="number" class="input" id="joint-width" value="#{@@joint_width}" step="0.1">
                    <div class="unit-display" id="joint-width-unit">#{effective_unit}</div>
                  </div>
                </div>
              </div>
            </div>

            <div class="form-group">
              <label class="label">Manual Unit</label>
              <select class="select" id="manual-unit">
                <option value="auto" #{@@manual_unit == "auto" ? 'selected' : ''}>Auto-detect (Model Units)</option>
                <option value="mm" #{@@manual_unit == "mm" ? 'selected' : ''}>Millimeters (mm)</option>
                <option value="cm" #{@@manual_unit == "cm" ? 'selected' : ''}>Centimeters (cm)</option>
                <option value="m" #{@@manual_unit == "m" ? 'selected' : ''}>Meters (m)</option>
                <option value="inches" #{@@manual_unit == "inches" ? 'selected' : ''}>Inches</option>
                <option value="feet" #{@@manual_unit == "feet" ? 'selected' : ''}>Feet</option>
              </select>
            </div>
          </div>

          <div class="buttons">
            <button class="btn btn-secondary" onclick="generatePreview()">🔍 Preview</button>
            <button class="btn btn-primary" onclick="commitLayout()">✅ Create</button>
          </div>
        </div>

        <script>
          // Initializes dialog input fields with saved or default values when the HTML loads.
          document.addEventListener('DOMContentLoaded', () => {
            const savedValues = Sketchup.read_attribute('CladzFinalV002SmallPiecesEnhanced', 'settings', {});

            // Helper function to set values to various input types.
            function setValue(id, value, type = 'text') {
              const element = document.getElementById(id);
              if (element) {
                if (type === 'checkbox') {
                  element.checked = value;
                } else if (element.tagName === 'SELECT') {
                  element.value = value;
                } else {
                  element.value = value;
                }
                // Trigger change event for select elements to update unit displays immediately.
                if (type === 'select') element.dispatchEvent(new Event('change'));
              }
            }

            // Apply saved values for each setting, falling back to Ruby defaults if not found.
            setValue('length', savedValues.length || '#{@@length}');
            setValue('height', savedValues.height || '#{@@height}');
            setValue('thickness', savedValues.thickness || #{@@thickness});
            setValue('joint-length', savedValues.joint_length || #{@@joint_length});
            setValue('joint-width', savedValues.joint_width || #{@@joint_width});
            setValue('pattern-type', savedValues.pattern_type || '#{@@pattern_type}', 'select');
            setValue('manual-unit', savedValues.manual_unit || '#{@@manual_unit}', 'select');
            setValue('start-row-height', savedValues.start_row_height_index || #{@@start_row_height_index}, 'select');
            setValue('randomize-lengths', savedValues.randomize_lengths || #{@@randomize_lengths}, 'checkbox');
            setValue('randomize-heights', savedValues.randomize_heights || #{@@randomize_heights}, 'checkbox');
            setValue('enable-small-pieces-removal', savedValues.enable_small_pieces_removal || #{@@enable_small_pieces_removal}, 'checkbox');
            setValue('min-piece-size', savedValues.min_piece_size_mm || #{@@min_piece_size_mm});

            // Set the active state for direction buttons.
            const savedDirection = savedValues.layout_start_direction || '#{@@layout_start_direction}';
            document.querySelectorAll('.direction-btn').forEach(btn => {
              if (btn.dataset.direction === savedDirection) {
                btn.classList.add('active');
              } else {
                btn.classList.remove('active');
              }
            });

            updateUnitDisplays(); // Update unit labels based on the loaded manual unit setting.
          });


          // Updates the unit display labels (mm, cm, etc.) next to input fields.
          function updateUnitDisplays() {
            const manualUnitSelect = document.getElementById('manual-unit');
            let unit = manualUnitSelect.value;
            if (unit === 'auto') {
              // If 'auto' is selected, request the model's current unit from SketchUp.
              sketchup.getUnitName().then(modelUnit => {
                document.getElementById('length-unit').innerText = modelUnit;
                document.getElementById('height-unit').innerText = modelUnit;
                document.getElementById('thickness-unit').innerText = modelUnit;
                document.getElementById('joint-length-unit').innerText = modelUnit;
                document.getElementById('joint-width-unit').innerText = modelUnit;
              });
            } else {
              // Otherwise, use the manually selected unit.
              document.getElementById('length-unit').innerText = unit;
              document.getElementById('height-unit').innerText = unit;
              document.getElementById('thickness-unit').innerText = unit;
              document.getElementById('joint-length-unit').innerText = unit;
              document.getElementById('joint-width-unit').innerText = unit;
            }
          }

          // Attach event listener to update unit displays when the manual unit selection changes.
          document.getElementById('manual-unit').addEventListener('change', updateUnitDisplays);

          let selectedDirection = '#{@@layout_start_direction}'; // Tracks the currently selected layout direction.

          // Handles selection of layout starting direction buttons.
          function selectDirection(direction) {
            document.querySelectorAll('.direction-btn').forEach(btn => {
              btn.classList.remove('active'); // Deactivate all buttons
            });
            document.querySelector(`.direction-btn[data-direction="${direction}"]`).classList.add('active'); // Activate selected
            selectedDirection = direction; // Update the global variable
          }

          // Gathers all current input values from the dialog.
          function collectData() {
            return {
              length: document.getElementById('length').value,
              height: document.getElementById('height').value,
              thickness: parseFloat(document.getElementById('thickness').value),
              joint_length: parseFloat(document.getElementById('joint-length').value),
              joint_width: parseFloat(document.getElementById('joint-width').value),
              color_name: '#{@@color_name}', # This is a fixed value, not from input
              pattern_type: document.getElementById('pattern-type').value,
              manual_unit: document.getElementById('manual-unit').value,
              layout_start_direction: selectedDirection,
              start_row_height_index: parseInt(document.getElementById('start-row-height').value),
              randomize_lengths: document.getElementById('randomize-lengths').checked,
              randomize_heights: document.getElementById('randomize-heights').checked,
              enable_small_pieces_removal: document.getElementById('enable-small-pieces-removal').checked,
              min_piece_size_mm: parseFloat(document.getElementById('min-piece-size').value)
            };
          }

          // Triggers the Ruby method to generate a preview.
          function generatePreview() {
            const data = collectData();
            sketchup.generateLayoutPreview(JSON.stringify(data));
          }

          // Triggers the Ruby method to commit the final layout.
          function commitLayout() {
            const data = collectData();
            sketchup.commitLayout(JSON.stringify(data));
          }

          // JavaScript bridge for calling Ruby methods from the HTML dialog.
          // The `window.sketchup` object is provided by SketchUp's UI::HtmlDialog.
          const sketchup = {
            generateLayoutPreview: (json_data) => {
              window.sketchup.generateLayoutPreview(json_data);
            },
            commitLayout: (json_data) => {
              window.sketchup.commitLayout(json_data);
            },
            // Asynchronous call to get the current model unit name.
            getUnitName: () => {
              return new Promise((resolve, reject) => {
                window.sketchup.getUnitName().then(unit => resolve(unit));
              });
            }
          };

        </script>
      </body>
      </html>
    HTML
    html
  end

  # Sets up action callbacks for the HTML dialog, handling communication from JavaScript to Ruby.
  def self.setup_dialog_callbacks(dialog, face_position, redo_mode)
    # Callback for generating a layout preview.
    dialog.add_action_callback("generateLayoutPreview") do |dialog_obj, json_data|
      data = JSON.parse(json_data) # Parse JSON string into Ruby hash

      # Update module-level variables with values from the dialog.
      @@length = data["length"]
      @@height = data["height"]
      @@thickness = data["thickness"]
      @@joint_length = data["joint_length"]
      @@joint_width = data["joint_width"]
      @@pattern_type = data["pattern_type"]
      @@manual_unit = data["manual_unit"]
      @@layout_start_direction = data["layout_start_direction"]
      @@start_row_height_index = data["start_row_height_index"]
      @@randomize_lengths = data["randomize_lengths"]
      @@randomize_heights = data["randomize_heights"]
      @@enable_small_pieces_removal = data["enable_small_pieces_removal"]
      @@min_piece_size_mm = data["min_piece_size_mm"]

      # Save current preferences for next time the dialog is opened.
      Sketchup.write_attribute('CladzFinalV002SmallPiecesEnhanced', 'settings', data)

      # Create the layout as a preview.
      create_layout(face_position, redo_mode, :preview => true)
      nil # Return nil to JavaScript
    end

    # Callback for committing the final layout.
    dialog.add_action_callback("commitLayout") do |dialog_obj, json_data|
      data = JSON.parse(json_data)

      # Update module-level variables with values from the dialog.
      @@length = data["length"]
      @@height = data["height"]
      @@thickness = data["thickness"]
      @@joint_length = data["joint_length"]
      @@joint_width = data["joint_width"]
      @@pattern_type = data["pattern_type"]
      @@manual_unit = data["manual_unit"]
      @@layout_start_direction = data["layout_start_direction"]
      @@start_row_height_index = data["start_row_height_index"]
      @@randomize_lengths = data["randomize_lengths"]
      @@randomize_heights = data["randomize_heights"]
      @@enable_small_pieces_removal = data["enable_small_pieces_removal"]
      @@min_piece_size_mm = data["min_piece_size_mm"]

      # Save current preferences.
      Sketchup.write_attribute('CladzFinalV002SmallPiecesEnhanced', 'settings', data)

      # Create the final layout. Close dialog on success.
      result = create_layout(face_position, redo_mode, :preview => false)
      dialog_obj.close if result == 1
      nil
    end

    # Callback to send the current model unit name back to the HTML dialog.
    dialog.add_action_callback("getUnitName") do |dialog_obj|
      get_unit_name
    end
  end

  # Main entry point for the SketchUp extension, typically called from a menu.
  def self.run_cladz_final_v002_small_pieces_enhanced
    model = Sketchup.active_model
    selection = model.selection

    # Ensure a single face is selected.
    if selection.length == 1 && selection[0].is_a?(Sketchup::Face)
      face = selection[0]
      face_position = CladzFinalFacePosition.new
      face_position.face = face
      # Calculate the transformation from the face's local space to model space.
      path = model.active_path
      if path
        transform = Geom::Transformation.new
        # Accumulate transformations of all parent groups/components.
        path.each { |entity| transform = transform * entity.transformation }
        face_position.matrix = transform
      end
      display_dialog(face_position) # Show the dialog.
    else
      UI.messagebox("Please select a single face to apply the CladzFinal V002 Small Pieces Enhanced layout.", MB_OK)
    end
  end

  # Add a menu item for the extension if it hasn't been loaded already.
  unless file_loaded?(__FILE__)
    menu = UI.menu("Extensions")
    menu.add_item("CladzFinal V002 Small Pieces Enhanced REVISED (2025-07-20 08:00)") { self.run_cladz_final_v002_small_pieces_enhanced }
    file_loaded(__FILE__) # Mark this file as loaded.
  end

end # end module