# CAMERA-AWARE SAFE CUTTER
# Only processes faces that are front-facing to the camera
# Excludes hidden/back faces from processing

module CameraAwareSafeCutter
  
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
      
      # Get camera direction (normalized)
      camera_direction = camera.direction
      camera_direction.normalize!
      
      # Get face normal (in world coordinates)
      face_normal = face.normal
      
      # If face is in a group/component, transform the normal to world coordinates
      if face.parent.is_a?(Sketchup::ComponentDefinition)
        # Find the component instance that contains this face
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
      
      # Calculate dot product between camera direction and face normal
      # If dot product is negative, face is front-facing to camera
      dot_product = camera_direction.dot(face_normal)
      
      # Face is front-facing if the angle between camera direction and face normal is > 90 degrees
      is_front_facing = dot_product < 0
      
      puts "CAMERA CHECK: Face normal: #{face_normal}, Camera dir: #{camera_direction}, Dot: #{dot_product.round(3)}, Front-facing: #{is_front_facing}"
      
      return is_front_facing
      
    rescue => e
      puts "CAMERA CHECK: Error checking face orientation: #{e.message}"
      return false  # If we can't determine, don't process
    end
  end
  
  # Get all front-facing faces from selection
  def self.get_front_facing_faces(selection)
    front_faces = []
    back_faces = []
    
    selection.each do |entity|
      if entity.is_a?(Sketchup::Face)
        if is_face_front_facing?(entity)
          front_faces << entity
        else
          back_faces << entity
        end
      elsif entity.is_a?(Sketchup::Group)
        entity.entities.each do |sub_entity|
          if sub_entity.is_a?(Sketchup::Face)
            if is_face_front_facing?(sub_entity)
              front_faces << sub_entity
            else
              back_faces << sub_entity
            end
          end
        end
      elsif entity.is_a?(Sketchup::ComponentInstance)
        entity.definition.entities.each do |sub_entity|
          if sub_entity.is_a?(Sketchup::Face)
            if is_face_front_facing?(sub_entity)
              front_faces << sub_entity
            else
              back_faces << sub_entity
            end
          end
        end
      end
    end
    
    puts "CAMERA FILTER: Found #{front_faces.length} front-facing faces, #{back_faces.length} back faces"
    
    return front_faces, back_faces
  end
  
  # CAMERA-AWARE SAFE PATTY CUTTER
  def self.camera_aware_patty_cutter
    model = Sketchup.active_model
    selection = model.selection
    
    if selection.empty?
      UI.messagebox("Please select the elements you want to cut!\n\nOnly front-facing faces will be processed.")
      return
    end
    
    unit_conversion = get_unit_conversion
    
    # Get front-facing and back faces
    front_faces, back_faces = get_front_facing_faces(selection)
    
    if front_faces.empty?
      UI.messagebox("No front-facing faces found in selection!\n\nMake sure you're viewing the faces you want to cut.")
      return
    end
    
    # SAFETY CONFIRMATION with camera awareness
    result = UI.messagebox(
      "🎥 CAMERA-AWARE SAFE CUTTER 🎥\n\n" +
      "CAMERA ANALYSIS:\n" +
      "• Front-facing faces: #{front_faces.length}\n" +
      "• Back/hidden faces: #{back_faces.length}\n\n" +
      "SAFETY FEATURES:\n" +
      "• Only front-facing faces will be processed\n" +
      "• Back/hidden faces will be ignored\n" +
      "• 600mm pieces → 300mm + 300mm pairs\n" +
      "• 3mm gap between pieces\n\n" +
      "This ensures only visible faces are cut.\n\n" +
      "Continue with front-facing faces only?",
      MB_YESNO
    )
    
    return unless result == 6  # Yes
    
    model.start_operation("Camera-Aware Safe Patty Cutter", true)
    
    begin
      cut_count = 0
      skipped_count = 0
      gap_size_su = 3 * unit_conversion  # 3mm gap
      
      puts "CAMERA CUTTER: Processing #{front_faces.length} front-facing faces..."
      
      # Process ONLY front-facing faces
      front_faces.each do |face|
        if cut_600mm_piece_lengthwise(face, gap_size_su, unit_conversion)
          cut_count += 1
        else
          skipped_count += 1
        end
      end
      
      model.commit_operation
      
      puts "CAMERA CUTTER: Cut #{cut_count} pieces, skipped #{skipped_count} (not 600mm), ignored #{back_faces.length} back faces"
      UI.messagebox("🎥 CAMERA-AWARE CUTTING COMPLETE! 🎥\n\n" +
                   "✅ Cut #{cut_count} front-facing pieces\n" +
                   "⏭️ Skipped #{skipped_count} pieces (not 600mm)\n" +
                   "🚫 Ignored #{back_faces.length} back/hidden faces\n\n" +
                   "Only visible faces were processed!")
      
    rescue => e
      puts "CAMERA CUTTER: Error: #{e.message}"
      model.abort_operation
      UI.messagebox("Error: #{e.message}")
    end
  end
  
  # Cut 600mm pieces lengthwise into 300mm + 300mm pairs
  def self.cut_600mm_piece_lengthwise(face, gap_size_su, unit_conversion)
    return false unless face && face.valid?
    
    begin
      # Get face bounds
      bounds = face.bounds
      face_width = bounds.max.x - bounds.min.x
      face_width_mm = face_width / unit_conversion
      
      # Only cut pieces that are approximately 600mm wide
      if face_width_mm < 580 || face_width_mm > 620  # Allow tolerance
        return false  # Not a 600mm piece
      end
      
      puts "CAMERA CUTTER: Cutting front-facing 600mm piece (#{face_width_mm.round(0)}mm wide)"
      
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
      
      # Create left piece
      left_face = entities.add_face(left_points)
      if left_face
        left_face.material = original_material
        left_face.back_material = original_back_material
        
        if face_thickness > 0.001
          begin
            left_face.pushpull(face_thickness)
          rescue => e
            puts "CAMERA CUTTER: Could not add thickness to left piece: #{e.message}"
          end
        end
      end
      
      # Create right piece
      right_face = entities.add_face(right_points)
      if right_face
        right_face.material = original_material
        right_face.back_material = original_back_material
        
        if face_thickness > 0.001
          begin
            right_face.pushpull(face_thickness)
          rescue => e
            puts "CAMERA CUTTER: Could not add thickness to right piece: #{e.message}"
          end
        end
      end
      
      return true
      
    rescue => e
      puts "CAMERA CUTTER: Error cutting piece: #{e.message}"
      return false
    end
  end
  
  # Test camera awareness - shows which faces are front-facing
  def self.test_camera_awareness
    model = Sketchup.active_model
    selection = model.selection
    
    if selection.empty?
      UI.messagebox("Select some faces to test camera awareness!")
      return
    end
    
    front_faces, back_faces = get_front_facing_faces(selection)
    
    # Highlight front-facing faces
    model.start_operation("Test Camera Awareness", true)
    
    begin
      materials = model.materials
      front_material = materials["FRONT_FACING"] || materials.add("FRONT_FACING")
      front_material.color = Sketchup::Color.new(0, 255, 0)  # Green for front
      
      back_material = materials["BACK_FACING"] || materials.add("BACK_FACING")
      back_material.color = Sketchup::Color.new(255, 0, 0)  # Red for back
      
      # Color front faces green
      front_faces.each do |face|
        face.material = front_material
      end
      
      # Color back faces red
      back_faces.each do |face|
        face.material = back_material
      end
      
      model.commit_operation
      
      UI.messagebox("🎥 CAMERA AWARENESS TEST 🎥\n\n" +
                   "✅ Green faces: Front-facing (#{front_faces.length})\n" +
                   "🚫 Red faces: Back/hidden (#{back_faces.length})\n\n" +
                   "Only green faces would be processed by the cutter!")
      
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
  extensions_menu.add_item("🎥 Camera-Aware Safe Cutter") { CameraAwareSafeCutter.camera_aware_patty_cutter }
  extensions_menu.add_item("🎥 Test Camera Awareness") { CameraAwareSafeCutter.test_camera_awareness }
  file_loaded(__FILE__)
  puts "CAMERA-AWARE SAFE CUTTER: Menu added - Only cuts front-facing faces!"
end

puts "CAMERA-AWARE SAFE CUTTER: Loaded - Camera-aware face detection!"