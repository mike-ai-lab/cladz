# PRECISE PATTY CUTTER
# Only processes 600mm x 800mm pieces, cuts them, and auto-groups the results
# Camera-aware and super precise targeting

module PrecisePattyCutter
  
  def self.get_unit_conversion
    unit = Sketchup.active_model.options["UnitsOptions"]["LengthUnit"]
    conversions = [1.0, 12.0, 0.1/2.54, 1.0/2.54, 100.0/2.54]
    return conversions[unit] if unit >= 0 && unit <= 4
    1.0/2.54
  end
  
  def self.get_unit_name
    unit = Sketchup.active_model.options["UnitsOptions"]["LengthUnit"]
    unit_names = ["inches", "feet", "mm", "cm", "m"]
    unit_names[unit] || "mm"
  end
  
  # Check if a face is front-facing to the camera
  def self.is_face_front_facing?(face)
    return false unless face && face.valid?
    
    begin
      model = Sketchup.active_model
      view = model.active_view
      camera = view.camera
      
      camera_direction = camera.direction
      camera_direction.normalize!
      
      face_normal = face.normal
      
      # Transform normal to world coordinates if in group/component
      if face.parent.is_a?(Sketchup::ComponentDefinition)
        model.entities.each do |entity|
          if entity.is_a?(Sketchup::ComponentInstance) && entity.definition == face.parent
            face_normal = face_normal.transform(entity.transformation)
            break
          end
        end
      elsif face.parent.is_a?(Sketchup::Group)
        face_normal = face_normal.transform(face.parent.transformation)
      end
      
      face_normal.normalize!
      dot_product = camera_direction.dot(face_normal)
      
      return dot_product < 0  # Front-facing if angle > 90 degrees
      
    rescue => e
      puts "PRECISE CUTTER: Error checking face orientation: #{e.message}"
      return false
    end
  end
  
  # Check if face matches 600mm x 800mm criteria
  def self.is_target_piece?(face, unit_conversion)
    return false unless face && face.valid?
    
    begin
      bounds = face.bounds
      face_width_mm = (bounds.max.x - bounds.min.x) / unit_conversion
      face_height_mm = (bounds.max.y - bounds.min.y) / unit_conversion
      
      # Check for 600mm width (580-620mm tolerance)
      width_match = face_width_mm >= 580 && face_width_mm <= 620
      
      # Check for 800mm height (799-801mm tolerance as requested)
      height_match = face_height_mm >= 799 && face_height_mm <= 801
      
      is_target = width_match && height_match
      
      if is_target
        puts "PRECISE CUTTER: Found target piece: #{face_width_mm.round(0)}×#{face_height_mm.round(0)} mm"
      end
      
      return is_target
      
    rescue => e
      puts "PRECISE CUTTER: Error checking piece dimensions: #{e.message}"
      return false
    end
  end
  
  # Get target pieces from selection (600x800mm, front-facing)
  def self.get_target_pieces(selection, unit_conversion)
    target_faces = []
    skipped_faces = []
    
    selection.each do |entity|
      if entity.is_a?(Sketchup::Face)
        if is_face_front_facing?(entity) && is_target_piece?(entity, unit_conversion)
          target_faces << entity
        else
          skipped_faces << entity
        end
      elsif entity.is_a?(Sketchup::Group)
        entity.entities.each do |sub_entity|
          if sub_entity.is_a?(Sketchup::Face)
            if is_face_front_facing?(sub_entity) && is_target_piece?(sub_entity, unit_conversion)
              target_faces << sub_entity
            else
              skipped_faces << sub_entity
            end
          end
        end
      elsif entity.is_a?(Sketchup::ComponentInstance)
        entity.definition.entities.each do |sub_entity|
          if sub_entity.is_a?(Sketchup::Face)
            if is_face_front_facing?(sub_entity) && is_target_piece?(sub_entity, unit_conversion)
              target_faces << sub_entity
            else
              skipped_faces << sub_entity
            end
          end
        end
      end
    end
    
    puts "PRECISE CUTTER: Found #{target_faces.length} target pieces (600×800mm, front-facing)"
    puts "PRECISE CUTTER: Skipped #{skipped_faces.length} pieces (wrong size or back-facing)"
    
    return target_faces
  end
  
  # Group connected geometry
  def self.group_connected_geometry(entities_list, base_name = "Patty_Piece")
    return [] if entities_list.empty?
    
    model = Sketchup.active_model
    groups_created = []
    processed_entities = []
    
    entities_list.each_with_index do |entity, index|
      next if processed_entities.include?(entity)
      next unless entity && entity.valid?
      
      begin
        # Select the entity and connected geometry
        model.selection.clear
        model.selection.add(entity)
        
        # Use SketchUp's "Select Connected" functionality
        # This is equivalent to right-click > Select > Connected
        connected_entities = []
        
        # Get all connected entities by traversing edges and faces
        to_process = [entity]
        processed_in_group = []
        
        while !to_process.empty?
          current = to_process.shift
          next if processed_in_group.include?(current)
          processed_in_group << current
          
          if current.is_a?(Sketchup::Face)
            # Add connected edges and their other faces
            current.edges.each do |edge|
              edge.faces.each do |connected_face|
                if !processed_in_group.include?(connected_face) && !to_process.include?(connected_face)
                  to_process << connected_face
                end
              end
            end
          elsif current.is_a?(Sketchup::Edge)
            # Add connected faces
            current.faces.each do |connected_face|
              if !processed_in_group.include?(connected_face) && !to_process.include?(connected_face)
                to_process << connected_face
              end
            end
          end
        end
        
        # Filter to only include faces and edges
        connected_geometry = processed_in_group.select { |e| e.is_a?(Sketchup::Face) || e.is_a?(Sketchup::Edge) }
        
        if connected_geometry.length > 0
          # Create group from connected geometry
          group = model.entities.add_group(connected_geometry)
          group.name = "#{base_name}_#{index + 1}"
          groups_created << group
          processed_entities.concat(connected_geometry)
          
          puts "PRECISE CUTTER: Created group '#{group.name}' with #{connected_geometry.length} entities"
        end
        
      rescue => e
        puts "PRECISE CUTTER: Error grouping connected geometry: #{e.message}"
      end
    end
    
    model.selection.clear
    puts "PRECISE CUTTER: Created #{groups_created.length} groups from connected geometry"
    
    return groups_created
  end
  
  # PRECISE PATTY CUTTER - Main function
  def self.precise_patty_cutter
    model = Sketchup.active_model
    selection = model.selection
    
    if selection.empty?
      UI.messagebox("Please select the elements containing 600×800mm pieces!\n\nOnly front-facing 600×800mm pieces will be processed.")
      return
    end
    
    unit_conversion = get_unit_conversion
    unit_name = get_unit_name
    
    # Find target pieces
    target_faces = get_target_pieces(selection, unit_conversion)
    
    if target_faces.empty?
      UI.messagebox("No target pieces found!\n\nLooking for:\n• 600mm width (±20mm)\n• 800mm height (±1mm)\n• Front-facing to camera\n\nCheck your selection and camera angle.")
      return
    end
    
    # SAFETY CONFIRMATION
    result = UI.messagebox(
      "🎯 PRECISE PATTY CUTTER 🎯\n\n" +
      "TARGET ANALYSIS:\n" +
      "• Found #{target_faces.length} pieces matching criteria\n" +
      "• Size: 600×800mm (±tolerance)\n" +
      "• Front-facing to camera only\n\n" +
      "PROCESSING:\n" +
      "• Cut each piece into 300mm + 300mm pairs\n" +
      "• 3mm gap between pieces\n" +
      "• Auto-group connected geometry\n" +
      "• Clean gaps (no faces/lines)\n\n" +
      "Continue with precise cutting?",
      MB_YESNO
    )
    
    return unless result == 6  # Yes
    
    model.start_operation("Precise Patty Cutter - 600×800mm", true)
    
    begin
      cut_count = 0
      gap_size_su = 3 * unit_conversion  # 3mm gap
      created_faces = []
      
      puts "PRECISE CUTTER: Processing #{target_faces.length} target pieces..."
      
      # Process each target piece
      target_faces.each_with_index do |face, index|
        puts "PRECISE CUTTER: Processing piece #{index + 1}/#{target_faces.length}"
        
        new_faces = cut_600x800_piece_precisely(face, gap_size_su, unit_conversion)
        if new_faces && new_faces.length > 0
          created_faces.concat(new_faces)
          cut_count += 1
        end
      end
      
      puts "PRECISE CUTTER: Cut #{cut_count} pieces, created #{created_faces.length} new faces"
      
      # Group connected geometry
      if created_faces.length > 0
        puts "PRECISE CUTTER: Grouping connected geometry..."
        groups_created = group_connected_geometry(created_faces, "Patty_Piece")
        
        model.commit_operation
        
        UI.messagebox("🎯 PRECISE CUTTING COMPLETE! 🎯\n\n" +
                     "✅ Cut #{cut_count} pieces (600×800mm)\n" +
                     "🔧 Created #{created_faces.length} new faces\n" +
                     "📦 Organized into #{groups_created.length} groups\n" +
                     "🧹 Clean gaps with no faces/lines\n\n" +
                     "Each piece is now individually grouped!")
      else
        model.commit_operation
        UI.messagebox("No pieces were cut. Check the console for details.")
      end
      
    rescue => e
      puts "PRECISE CUTTER: Error: #{e.message}"
      puts e.backtrace.join("\n")
      model.abort_operation
      UI.messagebox("Error: #{e.message}")
    end
  end
  
  # Cut 600×800mm piece precisely into 300mm + 300mm pairs
  def self.cut_600x800_piece_precisely(face, gap_size_su, unit_conversion)
    return nil unless face && face.valid?
    
    begin
      bounds = face.bounds
      face_width = bounds.max.x - bounds.min.x
      face_height = bounds.max.y - bounds.min.y
      
      face_width_mm = face_width / unit_conversion
      face_height_mm = face_height / unit_conversion
      
      puts "PRECISE CUTTER: Cutting piece: #{face_width_mm.round(0)}×#{face_height_mm.round(0)} mm"
      
      # Calculate cut position (middle of width)
      cut_x = bounds.min.x + (face_width * 0.5)
      
      # Calculate gap boundaries
      gap_half = gap_size_su / 2.0
      gap_left = cut_x - gap_half
      gap_right = cut_x + gap_half
      
      # Get face boundaries
      min_y = bounds.min.y
      max_y = bounds.max.y
      min_z = bounds.min.z
      max_z = bounds.max.z
      
      # Create left piece (300mm)
      left_points = [
        Geom::Point3d.new(bounds.min.x, min_y, min_z),
        Geom::Point3d.new(gap_left, min_y, min_z),
        Geom::Point3d.new(gap_left, max_y, min_z),
        Geom::Point3d.new(bounds.min.x, max_y, min_z)
      ]
      
      # Create right piece (300mm)
      right_points = [
        Geom::Point3d.new(gap_right, min_y, min_z),
        Geom::Point3d.new(bounds.max.x, min_y, min_z),
        Geom::Point3d.new(bounds.max.x, max_y, min_z),
        Geom::Point3d.new(gap_right, max_y, min_z)
      ]
      
      # Get original properties
      original_material = face.material
      original_back_material = face.back_material
      face_thickness = max_z - min_z
      entities = face.parent.entities
      
      # Remove original face
      entities.erase_entities(face)
      
      created_faces = []
      
      # Create left piece
      left_face = entities.add_face(left_points)
      if left_face
        left_face.material = original_material
        left_face.back_material = original_back_material
        created_faces << left_face
        
        if face_thickness > 0.001
          begin
            left_face.pushpull(face_thickness)
          rescue => e
            puts "PRECISE CUTTER: Could not add thickness to left piece: #{e.message}"
          end
        end
      end
      
      # Create right piece
      right_face = entities.add_face(right_points)
      if right_face
        right_face.material = original_material
        right_face.back_material = original_back_material
        created_faces << right_face
        
        if face_thickness > 0.001
          begin
            right_face.pushpull(face_thickness)
          rescue => e
            puts "PRECISE CUTTER: Could not add thickness to right piece: #{e.message}"
          end
        end
      end
      
      puts "PRECISE CUTTER: Successfully cut piece into 2 parts with clean gap"
      return created_faces
      
    rescue => e
      puts "PRECISE CUTTER: Error cutting piece: #{e.message}"
      return nil
    end
  end
  
  # Test function to identify target pieces
  def self.test_target_identification
    model = Sketchup.active_model
    selection = model.selection
    
    if selection.empty?
      UI.messagebox("Select some elements to test target identification!")
      return
    end
    
    unit_conversion = get_unit_conversion
    target_faces = get_target_pieces(selection, unit_conversion)
    
    if target_faces.empty?
      UI.messagebox("No target pieces found!\n\nLooking for 600×800mm front-facing pieces.")
      return
    end
    
    # Highlight target pieces
    model.start_operation("Test Target Identification", true)
    
    begin
      materials = model.materials
      target_material = materials["TARGET_PIECE"] || materials.add("TARGET_PIECE")
      target_material.color = Sketchup::Color.new(255, 255, 0)  # Yellow for targets
      
      target_faces.each do |face|
        face.material = target_material
      end
      
      model.commit_operation
      
      UI.messagebox("🎯 TARGET IDENTIFICATION TEST 🎯\n\n" +
                   "💛 Yellow faces: Target pieces (#{target_faces.length})\n" +
                   "• Size: 600×800mm (±tolerance)\n" +
                   "• Front-facing to camera\n\n" +
                   "These would be processed by the cutter!")
      
    rescue => e
      model.abort_operation
      UI.messagebox("Error: #{e.message}")
    end
  end
  
end

# Add menu items
unless file_loaded?(__FILE__)
  extensions_menu = UI.menu("Extensions")
  extensions_menu.add_separator
  extensions_menu.add_item("🎯 Precise Patty Cutter") { PrecisePattyCutter.precise_patty_cutter }
  extensions_menu.add_item("🎯 Test Target ID") { PrecisePattyCutter.test_target_identification }
  file_loaded(__FILE__)
  puts "PRECISE PATTY CUTTER: Menu added - 600×800mm targeting with auto-grouping!"
end

puts "PRECISE PATTY CUTTER: Loaded - Precise targeting + auto-grouping!"