require 'sketchup.rb'

module CladzPro
  module Core

    #===========================================================================
    # 1. Core Layout Generation & 2. Robust Unit Handling
    # Version: v001
    # Unique Tag: CLADZPRO_V001_20250118_1200
    #===========================================================================

    def self.run
      model = Sketchup.active_model
      selection = model.selection

      face = selection.grep(Sketchup::Face).first
      unless face
        UI.messagebox('Please select a face to apply the Cladz layout to.')
        return
      end

      # Create and show the HTML Dialog
      dialog = UI::HtmlDialog.new({
        :dialog_title => "Cladz Pro [TAG: CLADZPRO_V001_20250118_1200]",
        :preferences_key => "com.cladspro.dialog",
        :scrollable => true,
        :resizable => true,
        :width => 300,
        :height => 400,
        :style => UI::HtmlDialog::STYLE_DIALOG
      })

      dialog.set_file(File.join(__dir__, 'dialog.html'))

      dialog.add_action_callback("apply_parameters") do |_, params|
        self.create_layout_from_parameters(face, params)
        dialog.close
      end

      dialog.add_action_callback("save_preset") do |_, params|
        load File.join(__dir__, 'presets.rb')
        CladzPro::Presets.save(params)
      end

      dialog.add_action_callback("load_preset") do |_, params|
        load File.join(__dir__, 'presets.rb')
        parameters = CladzPro::Presets.load
        dialog.execute_script("window.update_dialog(#{parameters.to_json})") if parameters
      end

      dialog.add_action_callback("cancel") do |_, params|
        dialog.close
      end

      dialog.show
    end

    def self.create_layout_from_parameters(face, parameters)
      # FIX: Use string keys ('key') to access params from JavaScript, not symbols (:key).
      length = parameters['length'].to_l
      height = parameters['height'].to_l
      thickness = parameters['thickness'].to_l
      joint_length = parameters['joint_length'].to_l
      joint_width = parameters['joint_width'].to_l
      row_offset = parameters['row_offset'].to_l
      material_name = parameters['material_name'].to_s

      # Start the operation for undo/redo
      model = Sketchup.active_model
      model.start_operation('Cladz Pro Layout [TAG: CLADZPRO_V001_20250118_1200]', true)

      # Create the layout
      self.create_geometry(face, length, height, thickness, joint_length, joint_width, row_offset, material_name)

      # Commit the operation
      model.commit_operation
    end

    def self.create_geometry(face, length, height, thickness, joint_length, joint_width, row_offset, material_name)
      # This is where the core layout generation logic from the old file will go.
      puts "✅ CladzPro v001 loaded — ID: CLADZPRO_V001_20250118_1200"
      puts "Creating geometry with the following parameters:"
      puts "Length: #{length}"
      puts "Height: #{height}"
      puts "Thickness: #{thickness}"

      model = face.model
      entities = model.entities

      # Create a group for the new layout
      clad_group = entities.add_group
      clad_group.name = "Cladz Pro Layout [TAG: CLADZPRO_V001_20250118_1200]"

      # Get the transformation of the face
      transform = face.transformation

      # Get the face's vertices and transform them to the global coordinate system
      vertices = face.vertices.map { |v| v.position.transform(transform) }

      # Get the face's normal vector
      normal = face.normal.transform(transform)

      # Find the longest edge to determine the main direction
      longest_edge = face.edges.max_by { |e| e.length }
      direction = longest_edge.line[1]

      # Create a transformation to align the grid with the face
      z_axis = normal
      y_axis = z_axis * direction
      x_axis = y_axis * z_axis
      origin = vertices.first
      grid_transform = Geom::Transformation.new(origin, x_axis, y_axis, z_axis)

      # Get the bounds of the face in its own coordinate system
      bounds = Geom::BoundingBox.new
      face.vertices.each { |v| bounds.add(v.position) }

      # Start creating the cladding pattern
      current_y = bounds.min.y
      row_index = 0

      while current_y < bounds.max.y
        current_x = bounds.min.x + (row_index * row_offset)

        while current_x < bounds.max.x
          # Define the points for the new face
          p1 = Geom::Point3d.new(current_x, current_y, 0)
          p2 = Geom::Point3d.new(current_x + length, current_y, 0)
          p3 = Geom::Point3d.new(current_x + length, current_y + height, 0)
          p4 = Geom::Point3d.new(current_x, current_y + height, 0)

          # Transform the points to the face's coordinate system
          points = [p1, p2, p3, p4].map { |p| p.transform(grid_transform) }

          # Add the face to the group
          new_face = clad_group.entities.add_face(points)

          # Apply thickness (pushpull)
          if thickness > 0
            new_face.pushpull(thickness)
          end

          current_x += length + joint_length
        end

        current_y += height + joint_width
        row_index += 1
      end
      
      puts "✅ CladzPro v001 loaded — ID: CLADZPRO_V001_20250118_1200 - Layout created successfully"
    end

    #===========================================================================
    # Unit Handling Logic (from cladz_core.rb)
    #===========================================================================

    def self.get_unit_name
      unit = Sketchup.active_model.options["UnitsOptions"]["LengthUnit"]
      unit_names = ["inches", "feet", "mm", "cm", "m"]
      unit_names[unit] || "cm"
    end

  end # module Core
end # module CladzPro

puts "✅ CladzPro v001 loaded — ID: CLADZPRO_V001_20250118_1200"