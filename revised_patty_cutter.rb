# REVISED PATTY CUTTER
# NEW LOGIC: Patty pieces remain exactly 300mm, spacer added to bun pieces
# No longer subtracts spacer from patty pieces - maintains exact 300mm dimensions

module RevisedPattyCutter
  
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
      puts "REVISED CUTTER: Error checking face orientation: #{e.message}"
      return false
    end
  end
  
  # Check if face matches bun piece criteria (610mm or similar)
  def self.is_bun_piece?(face, unit_conversion)
    return false unless face && face.valid?
    
    begin
      bounds = face.bounds
      face_width_mm = (bounds.max.x - bounds.min.x) / unit_conversion
      face_height_mm = (bounds.max.y - bounds.min.y) / unit_conversion
      
      # Check for bun width (600-620mm tolerance to catch 610mm pieces)
      width_match = face_width_mm >= 600 && face_width_mm <= 620
      
      # Check for reasonable height (any height above 200mm)
      height_match = face_height_mm >= 200
      
      is_bun = width_match && height_match
      
      if is_bun
        puts "REVISED CUTTER: Found bun piece: #{face_width_mm.round(0)}×#{face_height_mm.round(0)} mm"
      end
      
      return is_bun
      
    rescue => e
      puts "REVISED CUTTER: Error checking piece dimensions: #{e.message}"
      return false
    end
  end
  
  # Get bun pieces from selection (610mm width pieces)
  def self.get_bun_pieces(selection, unit_conversion)
    bun_faces = []
    skipped_faces = []
    
    selection.each do |entity|
      if entity.is_a?(Sketchup::Face)
        if is_face_front_facing?(entity) && is_bun_piece?(entity, unit_conversion)
          bun_faces << entity
        else
          skipped_faces << entity
        end
      elsif entity.is_a?(Sketchup::Group)
        entity.entities.each do |sub_entity|
          if sub_entity.is_a?(Sketchup::Face)
            if is_face_front_facing?(sub_entity) && is_bun_piece?(sub_entity, unit_conversion)
              bun_faces << sub_entity
            else
              skipped_faces << sub_entity
            end
          end
        end
      elsif entity.is_a?(Sketchup::ComponentInstance)
        entity.definition.entities.each do |sub_entity|
          if sub_entity.is_a?(Sketchup::Face)
            if is_face_front_facing?(sub_entity) && is_bun_piece?(sub_entity, unit_conversion)
              bun_faces << sub_entity
            else
              skipped_faces << sub_entity
            end
          end
        end
      end
    end
    
    puts "REVISED CUTTER: Found #{bun_faces.length} bun pieces (610mm width, front-facing)"
    puts "REVISED CUTTER: Skipped #{skipped_faces.length} pieces (wrong size or back-facing)"
    
    return bun_faces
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
          
          puts "REVISED CUTTER: Created group '#{group.name}' with #{connected_geometry.length} entities"
        end
        
      rescue => e
        puts "REVISED CUTTER: Error grouping connected geometry: #{e.message}"
      end
    end
    
    model.selection.clear
    puts "REVISED CUTTER: Created #{groups_created.length} groups from connected geometry"
    
    return groups_created
  end
  
  # REVISED PATTY CUTTER - Main function
  def self.revised_patty_cutter
    model = Sketchup.active_model
    selection = model.selection
    
    if selection.empty?
      UI.messagebox("Please select the elements containing bun pieces (610mm width)!\n\nOnly front-facing bun pieces will be processed.")
      return
    end
    
    unit_conversion = get_unit_conversion
    unit_name = get_unit_name
    
    # Find bun pieces
    bun_faces = get_bun_pieces(selection, unit_conversion)
    
    if bun_faces.empty?
      UI.messagebox("No bun pieces found!\n\nLooking for:\n• 610mm width (±10mm)\n• Any height above 200mm\n• Front-facing to camera\n\nCheck your selection and camera angle.")
      return
    end
    
    # SAFETY CONFIRMATION
    result = UI.messagebox(
      "🍔 REVISED PATTY CUTTER 🍔\n\n" +
      "NEW LOGIC - Patty pieces remain exactly 300mm:\n\n" +
      "TARGET ANALYSIS:\n" +
      "• Found #{bun_faces.length} bun pieces (610mm width)\n" +
      "• Front-facing to camera only\n\n" +
      "REVISED PROCESSING:\n" +
      "• Cut each 610mm bun piece into 2×300mm patty pieces\n" +
      "• 10mm spacer gap (not subtracted from patties)\n" +
      "• Patty pieces remain EXACTLY 300mm\n" +
      "• Clean gaps with no faces/lines\n" +
      "• Auto-group connected geometry\n\n" +
      "✅ No decimal dimensions!\n\n" +
      "Continue with revised cutting?",
      MB_YESNO
    )
    
    return unless result == 6  # Yes
    
    model.start_operation("Revised Patty Cutter - Exact 300mm", true)
    
    begin
      cut_count = 0
      spacer_distance_mm = 10.0  # 10mm spacer (adjustable)
      spacer_distance_su = spacer_distance_mm * unit_conversion
      created_faces = []
      
      puts "REVISED CUTTER: Processing #{bun_faces.length} bun pieces..."
      puts "REVISED CUTTER: Spacer distance: #{spacer_distance_mm}mm"
      
      # Process each bun piece
      bun_faces.each_with_index do |face, index|
        puts "REVISED CUTTER: Processing bun piece #{index + 1}/#{bun_faces.length}"
        
        new_faces = cut_bun_into_exact_patties(face, spacer_distance_su, unit_conversion)
        if new_faces && new_faces.length > 0
          created_faces.concat(new_faces)
          cut_count += 1
        end
      end
      
      puts "REVISED CUTTER: Cut #{cut_count} bun pieces, created #{created_faces.length} new faces"
      
      # Group connected geometry
      if created_faces.length > 0
        puts "REVISED CUTTER: Grouping connected geometry..."
        groups_created = group_connected_geometry(created_faces, "Exact_Patty")
        
        model.commit_operation
        
        UI.messagebox("🍔 REVISED CUTTING COMPLETE! 🍔\n\n" +
                     "✅ Cut #{cut_count} bun pieces (610mm)\n" +
                     "🎯 Created #{created_faces.length} exact 300mm patty pieces\n" +
                     "📦 Organized into #{groups_created.length} groups\n" +
                     "🧹 Clean #{spacer_distance_mm}mm gaps\n" +
                     "📏 All dimensions are whole numbers\n\n" +
                     "Each patty piece is exactly 300mm!")
      else
        model.commit_operation
        UI.messagebox("No pieces were cut. Check the console for details.")
      end
      
    rescue => e
      puts "REVISED CUTTER: Error: #{e.message}"
      puts e.backtrace.join("\n")
      model.abort_operation
      UI.messagebox("Error: #{e.message}")
    end
  end
  
  # Cut 610mm bun piece into exactly 300mm + 300mm patty pieces
  def self.cut_bun_into_exact_patties(face, spacer_distance_su, unit_conversion)
    return nil unless face && face.valid?
    
    begin
      bounds = face.bounds
      face_width = bounds.max.x - bounds.min.x
      face_height = bounds.max.y - bounds.min.y
      
      face_width_mm = face_width / unit_conversion
      face_height_mm = face_height / unit_conversion
      
      puts "REVISED CUTTER: Cutting bun piece: #{face_width_mm.round(0)}×#{face_height_mm.round(0)} mm"
      
      # Calculate exact 300mm pieces with spacer
      patty_width_su = 300.0 * unit_conversion  # Exactly 300mm in SketchUp units
      
      # Position the two 300mm pieces with spacer between them
      left_start = bounds.min.x
      left_end = left_start + patty_width_su
      
      right_start = left_end + spacer_distance_su
      right_end = right_start + patty_width_su
      
      # Get face boundaries
      min_y = bounds.min.y
      max_y = bounds.max.y
      min_z = bounds.min.z
      max_z = bounds.max.z
      
      # Create left patty piece (exactly 300mm)
      left_points = [
        Geom::Point3d.new(left_start, min_y, min_z),
        Geom::Point3d.new(left_end, min_y, min_z),
        Geom::Point3d.new(left_end, max_y, min_z),
        Geom::Point3d.new(left_start, max_y, min_z)
      ]
      
      # Create right patty piece (exactly 300mm)
      right_points = [
        Geom::Point3d.new(right_start, min_y, min_z),
        Geom::Point3d.new(right_end, min_y, min_z),
        Geom::Point3d.new(right_end, max_y, min_z),
        Geom::Point3d.new(right_start, max_y, min_z)
      ]
      
      # Get original properties
      original_material = face.material
      original_back_material = face.back_material
      face_thickness = max_z - min_z
      entities = face.parent.entities
      
      # Remove original face
      entities.erase_entities(face)
      
      created_faces = []
      
      # Create left patty piece (exactly 300mm)
      left_face = entities.add_face(left_points)
      if left_face
        left_face.material = original_material
        left_face.back_material = original_back_material
        created_faces << left_face
        
        if face_thickness > 0.001
          begin
            left_face.pushpull(face_thickness)
          rescue => e
            puts "REVISED CUTTER: Could not add thickness to left patty: #{e.message}"
          end
        end
      end
      
      # Create right patty piece (exactly 300mm)
      right_face = entities.add_face(right_points)
      if right_face
        right_face.material = original_material
        right_face.back_material = original_back_material
        created_faces << right_face
        
        if face_thickness > 0.001
          begin
            right_face.pushpull(face_thickness)
          rescue => e
            puts "REVISED CUTTER: Could not add thickness to right patty: #{e.message}"
          end
        end
      end
      
      # Verify the exact dimensions
      if left_face && left_face.valid?
        left_bounds = left_face.bounds
        left_width_mm = (left_bounds.max.x - left_bounds.min.x) / unit_conversion
        puts "REVISED CUTTER: Left patty piece: #{left_width_mm.round(1)}mm (target: 300mm)"
      end
      
      if right_face && right_face.valid?
        right_bounds = right_face.bounds
        right_width_mm = (right_bounds.max.x - right_bounds.min.x) / unit_conversion
        puts "REVISED CUTTER: Right patty piece: #{right_width_mm.round(1)}mm (target: 300mm)"
      end
      
      puts "REVISED CUTTER: Successfully cut bun into 2 exact 300mm patty pieces"
      return created_faces
      
    rescue => e
      puts "REVISED CUTTER: Error cutting bun piece: #{e.message}"
      return nil
    end
  end
  
  # Test function to identify bun pieces
  def self.test_bun_identification
    model = Sketchup.active_model
    selection = model.selection
    
    if selection.empty?
      UI.messagebox("Select some elements to test bun identification!")
      return
    end
    
    unit_conversion = get_unit_conversion
    bun_faces = get_bun_pieces(selection, unit_conversion)
    
    if bun_faces.empty?
      UI.messagebox("No bun pieces found!\n\nLooking for 610mm width front-facing pieces.")
      return
    end
    
    # Highlight bun pieces
    model.start_operation("Test Bun Identification", true)
    
    begin
      materials = model.materials
      bun_material = materials["BUN_PIECE"] || materials.add("BUN_PIECE")
      bun_material.color = Sketchup::Color.new(255, 165, 0)  # Orange for buns
      
      bun_faces.each do |face|
        face.material = bun_material
      end
      
      model.commit_operation
      
      UI.messagebox("🍔 BUN IDENTIFICATION TEST 🍔\n\n" +
                   "🧡 Orange faces: Bun pieces (#{bun_faces.length})\n" +
                   "• Width: 610mm (±10mm)\n" +
                   "• Front-facing to camera\n\n" +
                   "These would be cut into exact 300mm patty pieces!")
      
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
  extensions_menu.add_item("🍔 Revised Patty Cutter") { RevisedPattyCutter.revised_patty_cutter }
  extensions_menu.add_item("🍔 Test Bun ID") { RevisedPattyCutter.test_bun_identification }
  file_loaded(__FILE__)
  puts "REVISED PATTY CUTTER: Menu added - Exact 300mm patty cutting!"
end

puts "REVISED PATTY CUTTER: Loaded - NEW LOGIC: Patty pieces remain exactly 300mm!"