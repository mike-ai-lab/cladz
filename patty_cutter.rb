# PATTY CUTTER SCRIPT
# Divides selected faces horizontally with a gap in the middle
# Perfect for creating burger patty effect from thick pieces

module PattyCutter
  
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
  
  def self.cut_patties
    model = Sketchup.active_model
    selection = model.selection
    
    if selection.empty?
      UI.messagebox("Please select the faces/groups you want to cut (the 800mm patty pieces)")
      return
    end
    
    unit_conversion = get_unit_conversion
    unit_name = get_unit_name
    
    # Get cut parameters
    prompts = [
      "Cut gap size (mm):",
      "Cut position (0.5 = middle):"
    ]
    
    defaults = ["3", "0.5"]  # 3mm gap, middle position
    
    input = UI.inputbox(prompts, defaults, ["", ""], "Patty Cutter Settings")
    return unless input
    
    gap_size_mm = input[0].to_f
    cut_position = input[1].to_f  # 0.5 = middle, 0.3 = 30% from bottom
    
    gap_size_su = gap_size_mm * unit_conversion
    
    puts "PATTY CUTTER: Gap = #{gap_size_mm}mm, Position = #{(cut_position * 100).round(1)}%"
    
    # Confirm action
    result = UI.messagebox(
      "🍔 PATTY CUTTER READY 🍔\n\n" +
      "Will cut selected pieces horizontally:\n" +
      "• Gap size: #{gap_size_mm}mm\n" +
      "• Cut position: #{(cut_position * 100).round(1)}% from bottom\n" +
      "• Selected items: #{selection.length}\n\n" +
      "This will divide thick pieces into burger patties.\n\n" +
      "Continue?",
      MB_YESNO
    )
    
    return unless result == 6  # Yes
    
    model.start_operation("Patty Cutter - Horizontal Division", true)
    
    begin
      cut_count = 0
      
      selection.each do |entity|
        if entity.is_a?(Sketchup::Group) || entity.is_a?(Sketchup::ComponentInstance)
          # Handle groups and components
          cut_count += cut_group_or_component(entity, gap_size_su, cut_position)
        elsif entity.is_a?(Sketchup::Face)
          # Handle individual faces
          cut_count += cut_face(entity, gap_size_su, cut_position)
        end
      end
      
      model.commit_operation
      
      puts "PATTY CUTTER: SUCCESS! Cut #{cut_count} pieces"
      UI.messagebox("🍔 PATTY CUTTING COMPLETE! 🍔\n\n#{cut_count} pieces were horizontally divided\n\nYour burger patties are ready!")
      
    rescue => e
      puts "PATTY CUTTER: Error: #{e.message}"
      puts e.backtrace.join("\n")
      model.abort_operation
      UI.messagebox("Error during patty cutting: #{e.message}")
    end
  end
  
  def self.cut_group_or_component(entity, gap_size_su, cut_position)
    cut_count = 0
    
    # Get the entities inside the group/component
    if entity.is_a?(Sketchup::Group)
      entities = entity.entities
    elsif entity.is_a?(Sketchup::ComponentInstance)
      entities = entity.definition.entities
    else
      return 0
    end
    
    # Find faces to cut
    entities.each do |sub_entity|
      if sub_entity.is_a?(Sketchup::Face)
        cut_count += cut_face(sub_entity, gap_size_su, cut_position)
      end
    end
    
    cut_count
  end
  
  def self.cut_face(face, gap_size_su, cut_position)
    return 0 unless face && face.valid?
    
    begin
      # Get face bounds
      bounds = face.bounds
      face_height = bounds.max.y - bounds.min.y
      face_width = bounds.max.x - bounds.min.x
      
      unit_conversion = get_unit_conversion
      face_height_mm = face_height / unit_conversion
      
      puts "PATTY CUTTER: Processing face: #{face_width/unit_conversion}×#{face_height_mm} mm"
      
      # Only cut faces that are tall enough (like 800mm patty pieces)
      if face_height_mm < 200  # Skip small faces
        puts "PATTY CUTTER: Skipping small face (#{face_height_mm}mm height)"
        return 0
      end
      
      # Calculate cut position
      cut_y = bounds.min.y + (face_height * cut_position)
      
      # Calculate gap boundaries
      gap_half = gap_size_su / 2.0
      gap_bottom = cut_y - gap_half
      gap_top = cut_y + gap_half
      
      puts "PATTY CUTTER: Cutting at #{(cut_y/unit_conversion).round(1)}mm, gap: #{gap_bottom/unit_conversion}mm to #{gap_top/unit_conversion}mm"
      
      # Get face vertices
      vertices = face.vertices
      if vertices.length < 4
        puts "PATTY CUTTER: Face has insufficient vertices"
        return 0
      end
      
      # Find the face's X boundaries
      min_x = vertices.map { |v| v.position.x }.min
      max_x = vertices.map { |v| v.position.x }.max
      min_z = vertices.map { |v| v.position.z }.min
      max_z = vertices.map { |v| v.position.z }.max
      
      # Create cutting planes
      entities = face.parent.entities
      
      # Create bottom piece (from bottom to gap_bottom)
      bottom_points = [
        Geom::Point3d.new(min_x, bounds.min.y, min_z),
        Geom::Point3d.new(max_x, bounds.min.y, min_z),
        Geom::Point3d.new(max_x, gap_bottom, min_z),
        Geom::Point3d.new(min_x, gap_bottom, min_z)
      ]
      
      # Create top piece (from gap_top to top)
      top_points = [
        Geom::Point3d.new(min_x, gap_top, min_z),
        Geom::Point3d.new(max_x, gap_top, min_z),
        Geom::Point3d.new(max_x, bounds.max.y, min_z),
        Geom::Point3d.new(min_x, bounds.max.y, min_z)
      ]
      
      # Get original face material and thickness
      original_material = face.material
      original_back_material = face.back_material
      
      # Check if face has thickness (is it extruded?)
      face_thickness = max_z - min_z
      
      # Remove original face
      entities.erase_entities(face)
      
      # Create bottom piece
      bottom_face = entities.add_face(bottom_points)
      if bottom_face
        bottom_face.material = original_material
        bottom_face.back_material = original_back_material
        
        # Add thickness if original had it
        if face_thickness > 0.001  # If there was significant thickness
          begin
            bottom_face.pushpull(face_thickness)
          rescue => e
            puts "PATTY CUTTER: Could not add thickness to bottom piece: #{e.message}"
          end
        end
      end
      
      # Create top piece
      top_face = entities.add_face(top_points)
      if top_face
        top_face.material = original_material
        top_face.back_material = original_back_material
        
        # Add thickness if original had it
        if face_thickness > 0.001  # If there was significant thickness
          begin
            top_face.pushpull(face_thickness)
          rescue => e
            puts "PATTY CUTTER: Could not add thickness to top piece: #{e.message}"
          end
        end
      end
      
      puts "PATTY CUTTER: Successfully cut face into 2 pieces with #{gap_size_su/unit_conversion}mm gap"
      return 1
      
    rescue => e
      puts "PATTY CUTTER: Error cutting face: #{e.message}"
      return 0
    end
  end
  
  def self.auto_cut_tall_pieces
    model = Sketchup.active_model
    selection = model.selection
    
    if selection.empty?
      UI.messagebox("Please select the burger pattern group/elements first")
      return
    end
    
    unit_conversion = get_unit_conversion
    
    # Auto-detect and cut pieces taller than 500mm
    result = UI.messagebox(
      "🍔 AUTO PATTY CUTTER 🍔\n\n" +
      "This will automatically find and cut all pieces\n" +
      "taller than 500mm (like your 800mm patty pieces)\n\n" +
      "Cut settings:\n" +
      "• Gap: 3mm\n" +
      "• Position: Middle (50%)\n\n" +
      "Continue?",
      MB_YESNO
    )
    
    return unless result == 6  # Yes
    
    model.start_operation("Auto Patty Cutter", true)
    
    begin
      cut_count = 0
      gap_size_su = 3 * unit_conversion  # 3mm gap
      cut_position = 0.5  # Middle
      
      # Process all selected entities
      selection.each do |entity|
        if entity.is_a?(Sketchup::Group)
          entity.entities.each do |sub_entity|
            if sub_entity.is_a?(Sketchup::Face)
              bounds = sub_entity.bounds
              height_mm = (bounds.max.y - bounds.min.y) / unit_conversion
              
              if height_mm > 500  # Cut tall pieces (like 800mm patties)
                cut_count += cut_face(sub_entity, gap_size_su, cut_position)
              end
            end
          end
        elsif entity.is_a?(Sketchup::Face)
          bounds = entity.bounds
          height_mm = (bounds.max.y - bounds.min.y) / unit_conversion
          
          if height_mm > 500  # Cut tall pieces
            cut_count += cut_face(entity, gap_size_su, cut_position)
          end
        end
      end
      
      model.commit_operation
      
      puts "AUTO PATTY CUTTER: Cut #{cut_count} tall pieces"
      UI.messagebox("🍔 AUTO PATTY CUTTING COMPLETE! 🍔\n\n#{cut_count} tall pieces were automatically cut\n\nYour burger is ready!")
      
    rescue => e
      puts "AUTO PATTY CUTTER: Error: #{e.message}"
      model.abort_operation
      UI.messagebox("Error: #{e.message}")
    end
  end
  
end

# Add menu items
unless file_loaded?(__FILE__)
  extensions_menu = UI.menu("Extensions")
  extensions_menu.add_separator
  extensions_menu.add_item("🍔 Patty Cutter (Manual)") { PattyCutter.cut_patties }
  extensions_menu.add_item("🍔 Auto Patty Cutter") { PattyCutter.auto_cut_tall_pieces }
  file_loaded(__FILE__)
  puts "PATTY CUTTER: Menu added - Ready to cut burger patties!"
end

puts "PATTY CUTTER: Loaded - Horizontal cutting tool for burger patterns!"