# Cladz Core Module - FINAL WORKING VERSION
# Handles  preset format and proper units

module CladzConfig
  PLUGIN_DIR = 'Plugins/cladz/'
  VERSION = "Cladz 1.0"
  DEFAULT_THICKNESS = 0.02
  DEFAULT_HEIGHT = 1.0
  DEFAULT_LENGTH = 4.5
  DEFAULT_JOINT_LENGTH = 0.005
  DEFAULT_JOINT_WIDTH = 0.005
  DEFAULT_ROW_OFFSET = 1.50
  MAX_ELEMENTS = 1500
end

class CladzFacePosition
  attr_accessor :face, :matrix
  def initialize
    @face = nil
    @matrix = Geom::Transformation.new
  end
end

module CladzGeomTools
  def self.get_longest_edge(face)
    return nil unless face
    max_length = 0.0
    longest_edge = nil
    face.outer_loop.edges.each do |edge|
      if edge.length > max_length
        max_length = edge.length
        longest_edge = edge
      end
    end
    longest_edge
  end
  
  def self.get_mean_point(vertices)
    return nil if vertices.empty?
    x_sum = y_sum = z_sum = 0.0
    vertices.each do |vertex|
      pos = vertex.position
      x_sum += pos.x
      y_sum += pos.y
      z_sum += pos.z
    end
    count = vertices.size
    Geom::Point3d.new(x_sum / count, y_sum / count, z_sum / count)
  end
end

module BR_CLAZ
  @@plugin_dir = CladzConfig::PLUGIN_DIR
  @@version = CladzConfig::VERSION
  @@strings_table = {}
  
  # Layout parameters - using  variable names for compatibility
  @@f_epaisseurBardage = CladzConfig::DEFAULT_THICKNESS
  @@f_hauteurBardage = CladzConfig::DEFAULT_HEIGHT
  @@f_longueurBardage = CladzConfig::DEFAULT_LENGTH
  @@f_jointLongueur = CladzConfig::DEFAULT_JOINT_LENGTH
  @@f_jointLargeur = CladzConfig::DEFAULT_JOINT_WIDTH
  @@f_jointProfondeur = 0.0
  @@f_decalageRangees = CladzConfig::DEFAULT_ROW_OFFSET
  @@s_colorname = "Cladz-1"
  @@i_startpoint = 1
  @@f_randomlongueurBardage = 0.0
  @@f_randomhauteurBardage = 0.0
  @@f_randomepaisseurBardage = 0.0
  @@f_randomColor = 0.0
  @@f_layeroffset = 0.0
  @@f_heightoffset = 0.0
  @@f_lengthoffset = 0.0
  @@i_unit = 3 # cm by default
  
  # Multi-value arrays
  @@length_array = []
  @@height_array = []
  
  # Store current dialog context
  @@current_dialog = nil
  @@current_face_position = nil
  @@current_redo_mode = 0
  
  def self.get_unit_conversion
    unit = Sketchup.active_model.options["UnitsOptions"]["LengthUnit"]
    conversions = [1.0, 12.0, 0.1/2.54, 1.0/2.54, 100.0/2.54]
    return conversions[unit] if unit >= 0 && unit <= 4
    1.0/2.54
  end
  
  def self.get_unit_name
    unit = Sketchup.active_model.options["UnitsOptions"]["LengthUnit"]
    unit_names = ["inches", "feet", "mm", "cm", "m"]
    unit_names[unit] || "cm"
  end
  
  def self.load_strings
    @@strings_table["Length (cm)"] = "Length (#{get_unit_name})"
    @@strings_table["Height(cm)"] = "Height (#{get_unit_name})"
    @@strings_table["Thickness (cm)"] = "Thickness (#{get_unit_name})"
    @@strings_table["Cladz : parameters"] = "Cladz : Parameters"
    @@strings_table["Apply"] = "Apply"
    @@strings_table["Cancel"] = "Cancel"
    @@strings_table["Create Layout"] = "Create Layout"
  end
  
  def self.get_string(key)
    @@strings_table[key] || key
  end
  
  def self.create_materials(color_name)
    materials_array = []
    model = Sketchup.active_model
    materials = model.materials
    
    base_material = materials[color_name]
    unless base_material
      rgb_parts = color_name.split(',')
      if rgb_parts.size >= 3
        red = rgb_parts[0].to_i
        green = rgb_parts[1].to_i
        blue = rgb_parts[2].to_i
        color = Sketchup::Color.new(red, green, blue)
        base_material = materials.add(color_name)
        base_material.color = color
      else
        base_material = materials.add(color_name)
        base_material.color = Sketchup::Color.new(122, 122, 122)
      end
    end
    
    materials_array << base_material
    materials_array
  end
  
  def self.add_face(pos_x, pos_y, length_x, length_y, matrix, entities)
    points = [
      Geom::Point3d.new(pos_x, pos_y, 0),
      Geom::Point3d.new(pos_x + length_x, pos_y, 0),
      Geom::Point3d.new(pos_x + length_x, pos_y + length_y, 0),
      Geom::Point3d.new(pos_x, pos_y + length_y, 0)
    ]
    
    transformed_points = points.map { |pt| pt.transform(matrix) }
    entities.add_face(transformed_points)
  rescue => e
    puts "[Cladz] Error adding face: #{e.message}"
    nil
  end
  
  def self.create_layout(face_position, redo_mode = 0, options = {})
    return 0 unless face_position && face_position.face
    
    begin
      model = Sketchup.active_model
      model.start_operation(get_string("Create Layout"), true)
      
      unit_conversion = get_unit_conversion
      
      # Use current values from variables
      length = @@f_longueurBardage * unit_conversion
      height = @@f_hauteurBardage * unit_conversion
      thickness = @@f_epaisseurBardage * unit_conversion
      joint_length = @@f_jointLongueur * unit_conversion
      joint_width = @@f_jointLargeur * unit_conversion
      row_offset = @@f_decalageRangees * unit_conversion
      
      if length <= 0 || height <= 0
        UI.messagebox("Invalid dimensions: length and height must be positive")
        model.abort_operation
        return 0
      end
      
      face = face_position.face
      face_matrix = face_position.matrix
      normal = face.normal.transform(face_matrix)
      normal.normalize!
      
      vertices = face.vertices
      mean_point = CladzGeomTools.get_mean_point(vertices)
      mean_point.transform!(face_matrix)
      
      longest_edge = CladzGeomTools.get_longest_edge(face)
      direction_vector = longest_edge ? longest_edge.line[1] : Geom::Vector3d.new(1, 0, 0)
      
      vector_x = direction_vector
      vector_z = normal
      vector_y = vector_z.cross(vector_x)
      
      face_transform = Geom::Transformation.new(vector_x, vector_y, vector_z, mean_point)
      face_transform_inv = face_transform.inverse
      
      bounds = calculate_layout_bounds(face, face_transform_inv, face_matrix)
      materials = create_materials(@@s_colorname)
      
      main_group = model.entities.add_group
      main_group.name = "Cladz Layout"
      
      success = generate_layout(
        main_group.entities,
        face_transform,
        bounds,
        length,
        height,
        thickness,
        joint_length,
        joint_width,
        row_offset,
        materials
      )
      
      if success
        model.commit_operation
        puts "[Cladz] Layout created successfully at #{Time.now.strftime("%H:%M:%S")}"
        return 1
      else
        model.abort_operation
        return 0
      end
      
    rescue => e
      puts "[Cladz] Error in create_layout: #{e.message}"
      puts e.backtrace
      model.abort_operation if model
      return 0
    end
  end
  
  def self.calculate_layout_bounds(face, face_transform_inv, face_matrix)
    vertices = face.vertices
    min_x = min_y = Float::INFINITY
    max_x = max_y = -Float::INFINITY
    
    vertices.each do |vertex|
      world_pos = vertex.position.transform(face_matrix)
      local_pos = world_pos.transform(face_transform_inv)
      min_x = [min_x, local_pos.x].min
      max_x = [max_x, local_pos.x].max
      min_y = [min_y, local_pos.y].min
      max_y = [max_y, local_pos.y].max
    end
    
    {
      min_x: min_x, min_y: min_y, max_x: max_x, max_y: max_y,
      width: max_x - min_x, height: max_y - min_y
    }
  end
  
  def self.generate_layout(entities, face_transform, bounds, length, height, 
                          thickness, joint_length, joint_width, row_offset, materials)
    
    pos_y = bounds[:min_y] + @@f_heightoffset
    row_index = 0
    
    while pos_y < bounds[:max_y]
      current_offset = (row_index * row_offset) % (length + joint_length)
      pos_x = bounds[:min_x] + current_offset + @@f_lengthoffset
      
      while pos_x < bounds[:max_x]
        # Handle multi-value arrays
        current_length = length
        current_height = height
        
        if !@@length_array.empty?
          current_length = @@length_array[rand(@@length_array.size)] * get_unit_conversion
        end
        
        if !@@height_array.empty?
          current_height = @@height_array[rand(@@height_array.size)] * get_unit_conversion
        end
        
        face = add_face(pos_x, pos_y, current_length, current_height, face_transform, entities)
        
        if face
          material = materials.first
          face.material = material
          face.back_material = material
          
          if thickness != 0
            begin
              face.pushpull(thickness.abs) # FIXED: Positive for upward/visible extrusion
            rescue => e
              puts "[Cladz] Warning: Could not add thickness: #{e.message}"
            end
          end
        end
        
        pos_x += current_length + joint_length
      end
      
      pos_y += current_height + joint_width
      row_index += 1
    end
    
    true
  rescue => e
    puts "[Cladz] Error generating layout: #{e.message}"
    false
  end
  
  def self.display_dialog(face_position, redo_mode = 0)
    load_strings
    
    @@current_face_position = face_position
    @@current_redo_mode = redo_mode
    
    dialog_options = {
      :dialog_title => get_string("Cladz : parameters"),
      :preferences_key => "CladzLayout",
      :scrollable => true,
      :resizable => true,
      :width => 520,
      :height => 700,
      :style => UI::HtmlDialog::STYLE_DIALOG
    }
    
    @@current_dialog = UI::HtmlDialog.new(dialog_options)
    
    html_path = Sketchup.find_support_file('dialogs/CladzONE.html', @@plugin_dir)
    
    if html_path && File.exist?(html_path)
      @@current_dialog.set_file(html_path)
    else
      UI.messagebox("Error: Could not find Cladz dialog file")
      return
    end
    
    setup_dialog_callbacks(@@current_dialog, face_position, redo_mode)
    @@current_dialog.show
    
    UI.start_timer(0.5, false) do
      initialize_dialog_values(@@current_dialog)
    end
    
    puts "[Cladz] Dialog displayed at #{Time.now.strftime("%H:%M:%S")}"
  end
  
  def self.setup_dialog_callbacks(dialog, face_position, redo_mode)
    dialog.add_action_callback("cladz_calcul") do |action_context, message|
      action = message.to_i
      puts "[Cladz] Button clicked: #{action}"
      
      case action
      when 1, 2 # Apply or OK
        puts "[Cladz] Requesting values via JavaScript..."
        dialog.execute_script("
          var values = {
            length: document.getElementById('cladz-input2').value,
            height: document.getElementById('cladz-input3').value,
            thickness: document.getElementById('cladz-input4').value,
            joint_length: document.getElementById('cladz-input5').value,
            joint_width: document.getElementById('cladz-input6').value,
            row_offset: document.getElementById('cladz-input8').value,
            color_name: document.getElementById('cladz-input9').value
          };
          
          console.log('[Cladz] Sending values to Ruby:', values);
          
          if (typeof sketchup !== 'undefined') {
            sketchup.cladz_apply_with_values(JSON.stringify(values));
          } else {
            window.location.href = 'skp:cladz_apply_with_values@' + JSON.stringify(values);
          }
        ")
        
        dialog.close if action == 2
        
      when 3 # Cancel
        dialog.close
      end
    end
    
    dialog.add_action_callback("cladz_apply_with_values") do |action_context, values_json|
      puts "[Cladz] Received values from dialog: #{values_json}"
      process_layout_with_values(values_json, face_position, redo_mode)
    end
    
    dialog.add_action_callback("cladz_get_model_units") do |action_context, message|
      unit_name = get_unit_name
      puts "[Cladz] Sending model units to dialog: #{unit_name}"
      dialog.execute_script("cladzSetModelUnits('#{unit_name}');")
    end
    
    # Preset callbacks
    dialog.add_action_callback("cladz_selectpreset") do |action_context, preset_name|
      load_preset(dialog, preset_name)
    end
    
    dialog.add_action_callback("cladz_savepreset") do |action_context, message|
      save_current_preset(dialog)
    end
    
    dialog.add_action_callback("cladz_deletepreset") do |action_context, preset_name|
      delete_preset(dialog, preset_name)
    end
  end
  
  def self.process_layout_with_values(values_json, face_position, redo_mode)
    begin
      values = JSON.parse(values_json)
      puts "[Cladz] Processing values: #{values}"
      
      # Update variables using  naming
      @@f_longueurBardage = values['length'].to_f
      @@f_hauteurBardage = values['height'].to_f
      @@f_epaisseurBardage = values['thickness'].to_f
      @@f_jointLongueur = values['joint_length'].to_f
      @@f_jointLargeur = values['joint_width'].to_f
      @@f_decalageRangees = values['row_offset'].to_f
      @@s_colorname = values['color_name'].to_s
      
      puts "[Cladz] Set values: L=#{@@f_longueurBardage}, H=#{@@f_hauteurBardage}, T=#{@@f_epaisseurBardage}"
      
      result = create_layout(face_position, redo_mode, {})
      
      if result == 0
        UI.messagebox("Cladz layout creation failed. Please check your parameters.")
      else
        puts "[Cladz] Layout created successfully!"
      end
      
    rescue => e
      puts "[Cladz] Error processing layout values: #{e.message}"
      UI.messagebox("Error processing layout parameters: #{e.message}")
    end
  end
  
  def self.initialize_dialog_values(dialog)
    unit_name = get_unit_name
    
    dialog.execute_script("setLabel('cladz-label2;Length (#{unit_name})')")
    dialog.execute_script("setLabel('cladz-label3;Height (#{unit_name})')")
    dialog.execute_script("setLabel('cladz-label4;Thickness (#{unit_name})')")
    
    dialog.execute_script("setValue('cladz-input2;#{@@f_longueurBardage}')")
    dialog.execute_script("setValue('cladz-input3;#{@@f_hauteurBardage}')")
    dialog.execute_script("setValue('cladz-input4;#{@@f_epaisseurBardage}')")
    dialog.execute_script("setValue('cladz-input5;#{@@f_jointLongueur}')")
    dialog.execute_script("setValue('cladz-input6;#{@@f_jointLargeur}')")
    dialog.execute_script("setValue('cladz-input8;#{@@f_decalageRangees}')")
    dialog.execute_script("setValue('cladz-input9;#{@@s_colorname}')")
    
    dialog.execute_script("document.getElementById('cladz-version-tag').innerText = 'FINAL: #{Time.now.strftime("%H:%M-%d")}';")
    
    # Load presets
    load_preset_list(dialog)
  end
  
  def self.load_preset_list(dialog)
    preset_dir = File.join(Sketchup.find_support_file('Plugins'), 'cladz', 'presets')
    return unless File.directory?(preset_dir)
    
    dialog.execute_script("clearPresetOption()")
    Dir.glob(File.join(preset_dir, '*.cladz')).each do |file|
      preset_name = File.basename(file, '.cladz')
      dialog.execute_script("addPresetOption('#{preset_name}')")
    end
  end
  
  def self.load_preset(dialog, preset_name)
    preset_file = File.join(
      Sketchup.find_support_file('Plugins'), 
      'cladz', 
      'presets', 
      "#{preset_name}.cladz"
    )
    
    return unless File.exist?(preset_file)
    
    puts "[Cladz] Loading preset: #{preset_name}"
    
    File.open(preset_file, 'r').each_line do |line|
      parts = line.split(';')
      next if parts.size < 2
      
      key = parts[0]
      value = parts[1]
      
      case key
      when "@@f_longueurBardage"
        if value.include?(';') # Multi-value
          @@length_array = parts[1..-1].map(&:to_f).reject(&:zero?)
          @@f_longueurBardage = @@length_array.first
        else
          @@f_longueurBardage = value.to_f
          @@length_array = []
        end
        dialog.execute_script("setValue('cladz-input2;#{@@f_longueurBardage}')")
        
      when "@@f_hauteurBardage"
        if value.include?(';') # Multi-value
          @@height_array = parts[1..-1].map(&:to_f).reject(&:zero?)
          @@f_hauteurBardage = @@height_array.first
        else
          @@f_hauteurBardage = value.to_f
          @@height_array = []
        end
        dialog.execute_script("setValue('cladz-input3;#{@@f_hauteurBardage}')")
        
      when "@@f_epaisseurBardage"
        @@f_epaisseurBardage = value.to_f
        dialog.execute_script("setValue('cladz-input4;#{@@f_epaisseurBardage}')")
        
      when "@@f_jointLongueur"
        @@f_jointLongueur = value.to_f
        dialog.execute_script("setValue('cladz-input5;#{@@f_jointLongueur}')")
        
      when "@@f_jointLargeur"
        @@f_jointLargeur = value.to_f
        dialog.execute_script("setValue('cladz-input6;#{@@f_jointLargeur}')")
        
      when "@@f_decalageRangees"
        @@f_decalageRangees = value.to_f
        dialog.execute_script("setValue('cladz-input8;#{@@f_decalageRangees}')")
        
      when "@@s_colorname"
        @@s_colorname = value
        dialog.execute_script("setValue('cladz-input9;#{@@s_colorname}')")
        
      when "@@f_heightoffset"
        @@f_heightoffset = value.to_f
        
      when "@@f_lengthoffset"
        @@f_lengthoffset = value.to_f
        
      when "@@i_startpoint"
        @@i_startpoint = value.to_i
      end
    end
    
    puts "[Cladz] Preset loaded successfully"
  end
  
  def self.save_current_preset(dialog)
    result = UI.inputbox(["Preset name:"], [""], "Save Cladz Preset")
    return unless result
    
    preset_name = result[0]
    return if preset_name.empty?
    
    preset_dir = File.join(Sketchup.find_support_file('Plugins'), 'cladz', 'presets')
    Dir.mkdir(preset_dir) unless File.directory?(preset_dir)
    
    preset_file = File.join(preset_dir, "A-#{preset_name}.cladz")
    
    File.open(preset_file, 'w') do |file|
      file.puts "Cladz preset parameters;#{preset_name};"
      file.puts "@@f_longueurBardage;#{@@f_longueurBardage};"
      file.puts "@@f_hauteurBardage;#{@@f_hauteurBardage};"
      file.puts "@@f_epaisseurBardage;#{@@f_epaisseurBardage};"
      file.puts "@@f_jointLongueur;#{@@f_jointLongueur};"
      file.puts "@@f_jointLargeur;#{@@f_jointLargeur};"
      file.puts "@@f_decalageRangees;#{@@f_decalageRangees};"
      file.puts "@@s_colorname;#{@@s_colorname};"
      file.puts "@@f_heightoffset;#{@@f_heightoffset};"
      file.puts "@@f_lengthoffset;#{@@f_lengthoffset};"
      file.puts "@@i_startpoint;#{@@i_startpoint};"
    end
    
    load_preset_list(dialog)
    UI.messagebox("Cladz preset '#{preset_name}' saved successfully!")
  end
  
  def self.delete_preset(dialog, preset_name)
    result = UI.messagebox("Delete Cladz preset '#{preset_name}'?", MB_YESNO)
    return unless result == 6
    
    preset_file = File.join(
      Sketchup.find_support_file('Plugins'), 
      'cladz', 
      'presets', 
      "#{preset_name}.cladz"
    )
    
    if File.exist?(preset_file)
      File.delete(preset_file)
      load_preset_list(dialog)
      UI.messagebox("Cladz preset deleted successfully!")
    else
      UI.messagebox("Cladz preset file not found!")
    end
  end
  
end

puts "[Cladz] FINAL core module loaded at #{Time.now.strftime("%H:%M-%d")} -  compatible!"