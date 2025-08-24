# STANDALONE BURGER CUTTER
# NEW LOGIC: Patty pieces remain exactly 300mm, 10mm spacer fixed
# No dependencies, completely standalone

module StandaloneBurgerCutter
  
  def self.get_unit_conversion
    unit = Sketchup.active_model.options["UnitsOptions"]["LengthUnit"]
    conversions = [1.0, 12.0, 0.1/2.54, 1.0/2.54, 100.0/2.54]
    return conversions[unit] if unit >= 0 && unit <= 4
    1.0/2.54
  end
  
  # Check if face matches bun piece criteria (610mm width)
  def self.is_bun_piece?(face, unit_conversion)
    return false unless face && face.valid?
    
    begin
      bounds = face.bounds
      face_width_mm = (bounds.max.x - bounds.min.x) / unit_conversion
      face_height_mm = (bounds.max.y - bounds.min.y) / unit_conversion
      
      # Check for bun width (605-615mm tolerance for 610mm pieces)
      width_match = face_width_mm >= 605 && face_width_mm <= 615
      
      # Check for reasonable height (any height above 200mm)
      height_match = face_height_mm >= 200
      
      return width_match && height_match
      
    rescue => e
      puts "BURGER CUTTER: Error checking piece dimensions: #{e.message}"
      return false
    end
  end
  
  # Get bun pieces from selection
  def self.get_bun_pieces(selection, unit_conversion)
    bun_faces = []
    
    selection.each do |entity|
      if entity.is_a?(Sketchup::Face)
        if is_bun_piece?(entity, unit_conversion)
          bun_faces << entity
        end
      elsif entity.is_a?(Sketchup::Group)
        entity.entities.each do |sub_entity|
          if sub_entity.is_a?(Sketchup::Face) && is_bun_piece?(sub_entity, unit_conversion)
            bun_faces << sub_entity
          end
        end
      elsif entity.is_a?(Sketchup::ComponentInstance)
        entity.definition.entities.each do |sub_entity|
          if sub_entity.is_a?(Sketchup::Face) && is_bun_piece?(sub_entity, unit_conversion)
            bun_faces << sub_entity
          end
        end
      end
    end
    
    return bun_faces
  end
  
  # Main cutting function
  def self.cut_burger_pieces
    model = Sketchup.active_model
    selection = model.selection
    
    if selection.empty?
      UI.messagebox("Please select the 610mm bun pieces to cut!")
      return
    end
    
    unit_conversion = get_unit_conversion
    bun_faces = get_bun_pieces(selection, unit_conversion)
    
    if bun_faces.empty?
      UI.messagebox("No 610mm bun pieces found!\n\nLooking for pieces with 610mm width (±5mm tolerance).")
      return
    end
    
    # Confirmation
    result = UI.messagebox(
      "🍔 BURGER CUTTER 🍔\n\n" +
      "Found #{bun_faces.length} bun pieces (610mm width)\n\n" +
      "Will cut each into:\n" +
      "• 2 pieces of exactly 300mm each\n" +
      "• 10mm spacer gap (fixed)\n\n" +
      "Continue?",
      MB_YESNO
    )
    
    return unless result == 6  # Yes
    
    model.start_operation("Burger Cutter - 300mm Exact", true)
    
    begin
      cut_count = 0
      spacer_distance_su = 10.0 * unit_conversion  # Fixed 10mm spacer
      
      bun_faces.each do |face|
        if cut_bun_into_patties(face, spacer_distance_su, unit_conversion)
          cut_count += 1
        end
      end
      
      model.commit_operation
      
      UI.messagebox("🍔 CUTTING COMPLETE! 🍔\n\n" +
                   "Cut #{cut_count} bun pieces\n" +
                   "Each piece is now exactly 300mm\n" +
                   "10mm spacer gap maintained")
      
    rescue => e
      puts "BURGER CUTTER: Error: #{e.message}"
      model.abort_operation
      UI.messagebox("Error: #{e.message}")
    end
  end
  
  # Cut 610mm bun piece into exactly 300mm + 300mm pieces
  def self.cut_bun_into_patties(face, spacer_distance_su, unit_conversion)
    return false unless face && face.valid?
    
    begin
      bounds = face.bounds
      face_width = bounds.max.x - bounds.min.x
      
      # Calculate exact 300mm pieces
      patty_width_su = 300.0 * unit_conversion  # Exactly 300mm
      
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
      
      # Get original properties
      original_material = face.material
      original_back_material = face.back_material
      face_thickness = max_z - min_z
      entities = face.parent.entities
      
      # Remove original face
      entities.erase_entities(face)
      
      # Create left piece
      left_face = entities.add_face(left_points)
      if left_face
        left_face.material = original_material
        left_face.back_material = original_back_material
        
        if face_thickness > 0.001
          left_face.pushpull(face_thickness)
        end
      end
      
      # Create right piece
      right_face = entities.add_face(right_points)
      if right_face
        right_face.material = original_material
        right_face.back_material = original_back_material
        
        if face_thickness > 0.001
          right_face.pushpull(face_thickness)
        end
      end
      
      return true
      
    rescue => e
      puts "BURGER CUTTER: Error cutting piece: #{e.message}"
      return false
    end
  end
  
end

# Add menu item
unless file_loaded?(__FILE__)
  extensions_menu = UI.menu("Extensions")
  extensions_menu.add_item("🍔 Burger Cutter") { StandaloneBurgerCutter.cut_burger_pieces }
  file_loaded(__FILE__)
end

puts "🍔 STANDALONE BURGER CUTTER LOADED - Cut 610mm pieces into exact 300mm pairs!"