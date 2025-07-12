# EMERGENCY FIX - Run this in SketchUp Ruby Console

puts "=== EMERGENCY CLADZ FIX ==="

# Completely redefine the BR_CLAZ module to bypass the corrupted cached version
Object.send(:remove_const, :BR_CLAZ) if defined?(BR_CLAZ)

module BR_CLAZ
  
  @@length = 4.5
  @@height = 1.0  
  @@thickness = 0.02
  @@joint_length = 0.005
  @@joint_width = 0.005
  @@row_offset = 1.5
  @@color_name = "Cladz-Emergency"
  
  def self.get_unit_name
    unit = Sketchup.active_model.options["UnitsOptions"]["LengthUnit"]
    unit_names = ["inches", "feet", "mm", "cm", "m"]
    unit_names[unit] || "cm"
  end
  
  def self.display_dialog(face_position, redo_mode = 0)
    unit_name = get_unit_name
    
    prompts = [
      "Length (#{unit_name}):",
      "Height (#{unit_name}):",
      "Thickness (#{unit_name}):",
      "Joint Length (#{unit_name}):",
      "Joint Width (#{unit_name}):",
      "Row Offset (#{unit_name}):",
      "Color Name:"
    ]
    
    defaults = [
      @@length.to_s,
      @@height.to_s,
      @@thickness.to_s,
      @@joint_length.to_s,
      @@joint_width.to_s,
      @@row_offset.to_s,
      @@color_name
    ]
    
    results = UI.inputbox(prompts, defaults, "Cladz Emergency Fix")
    
    if results
      @@length = results[0].to_f
      @@height = results[1].to_f
      @@thickness = results[2].to_f
      @@joint_length = results[3].to_f
      @@joint_width = results[4].to_f
      @@row_offset = results[5].to_f
      @@color_name = results[6].to_s
      
      create_simple_layout(face_position)
    end
  end
  
  def self.create_simple_layout(face_position)
    return unless face_position && face_position.face
    
    model = Sketchup.active_model
    model.start_operation("Emergency Cladz Layout", true)
    
    face = face_position.face
    bounds = face.bounds
    
    # Create simple grid
    main_group = model.entities.add_group
    main_group.name = "Emergency Cladz Layout"
    
    pos_y = bounds.min.y
    while pos_y < bounds.max.y
      pos_x = bounds.min.x
      while pos_x < bounds.max.x
        points = [
          Geom::Point3d.new(pos_x, pos_y, 0),
          Geom::Point3d.new(pos_x + @@length, pos_y, 0),
          Geom::Point3d.new(pos_x + @@length, pos_y + @@height, 0),
          Geom::Point3d.new(pos_x, pos_y + @@height, 0)
        ]
        
        face_elem = main_group.entities.add_face(points)
        if face_elem && @@thickness != 0
          face_elem.pushpull(-@@thickness.abs)
        end
        
        pos_x += @@length + @@joint_length
      end
      pos_y += @@height + @@joint_width
    end
    
    model.commit_operation
    UI.messagebox("Emergency Cladz layout created successfully!")
  end
  
end

puts "✓ Emergency fix loaded - BR_CLAZ module redefined"
puts "✓ Now try using Extensions > Cladz again"