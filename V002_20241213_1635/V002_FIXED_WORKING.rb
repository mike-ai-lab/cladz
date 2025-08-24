# CladzFinal V002 - WORKING FIXED VERSION
# Release: 2024-12-13 16:35
# FIXES: All methods included, preset saving/loading, layout starting point, randomization

puts "Loading CladzFinal V002 WORKING FIXED..."

class CladzFinalFacePosition
  attr_accessor :face, :matrix
  def initialize
    @face = nil
    @matrix = Geom::Transformation.new
  end
end

module BR_CLADZFINAL_V002_WORKING
  
  # Layout parameters
  @@length = "800;900;1000;1100;1200"
  @@height = "450;300;150"
  @@thickness = 20.0
  @@joint_length = 3.0
  @@joint_width = 3.0
  @@row_offset = 0.0
  @@color_name = "CladzFinal-V002"
  @@edge_handling = "precise_cut"
  
  # Extension settings
  @@extension_uniform = 0.0
  @@extension_top = 0.0
  @@extension_right = 0.0
  @@extension_bottom = 0.0
  @@extension_left = 0.0
  @@pattern_type = "running_bond"
  
  # Manual unit selection and starting point control
  @@manual_unit = "auto"
  @@layout_start_direction = "center"
  @@start_row_height_index = 2  # Default to start with 150 (third height)
  
  # NEW: Randomization features
  @@randomize_lengths = false
  @@randomize_heights = false
  
  # Preview group tracking
  @@preview_group = nil
  @@current_dialog = nil
  @@current_face_position = nil
  
  # Get unit name from SketchUp
  def self.get_unit_name
    unit = Sketchup.active_model.options["UnitsOptions"]["LengthUnit"]
    unit_names = ["inches", "feet", "mm", "cm", "m"]
    unit_names[unit] || "cm"
  end
  
  # Get unit conversion factor
  def self.get_unit_conversion
    unit = Sketchup.active_model.options["UnitsOptions"]["LengthUnit"]
    # 0 = inches, 1 = feet, 2 = mm, 3 = cm, 4 = m
    conversions = [1.0, 12.0, 0.1/2.54, 1.0/2.54, 100.0/2.54]
    return conversions[unit] if unit >= 0 && unit <= 4
    1.0/2.54 # Default to cm
  end
  
  # Get appropriate precision for current units
  def self.get_unit_precision
    unit_name = get_unit_name
    case unit_name
    when "mm"
      0  # No decimals for mm
    when "cm"
      1  # 1 decimal for cm
    when "m"
      3  # 3 decimals for m (millimeter precision)
    when "inches"
      2  # 2 decimals for inches
    when "feet"
      3  # 3 decimals for feet
    else
      2  # Default
    end
  end
  
  # Get effective unit (manual override or auto-detect)
  def self.get_effective_unit
    if @@manual_unit == "auto"
      get_unit_name
    else
      @@manual_unit
    end
  end
  
  # Get effective unit conversion
  def self.get_effective_unit_conversion
    unit = get_effective_unit
    case unit
    when "mm"
      0.1/2.54
    when "cm"
      1.0/2.54
    when "m"
      100.0/2.54
    when "feet"
      12.0
    when "inches"
      1.0
    else
      get_unit_conversion
    end
  end
  
  # Create materials
  def self.create_materials(color_name)
    materials_array = []
    model = Sketchup.active_model
    materials = model.materials
    
    # Create base material
    base_material = materials[color_name]
    unless base_material
      base_material = materials.add(color_name)
      base_material.color = Sketchup::Color.new(122, 122, 122)
    end
    materials_array << base_material
    
    materials_array
  end
  
  # Remove previous preview
  def self.remove_preview
    if @@preview_group && @@preview_group.valid?
      model = Sketchup.active_model
      model.entities.erase_entities(@@preview_group)
      puts "[V002] Previous preview removed"
    end
    @@preview_group = nil
  end
  
  # Calculate extended bounds based on extension settings
  def self.calculate_extended_bounds(original_bounds, unit_conversion)
    # Convert extensions to SketchUp units
    ext_top_su = (@@extension_uniform + @@extension_top) * unit_conversion
    ext_right_su = (@@extension_uniform + @@extension_right) * unit_conversion
    ext_bottom_su = (@@extension_uniform + @@extension_bottom) * unit_conversion
    ext_left_su = (@@extension_uniform + @@extension_left) * unit_conversion
    
    # Create extended bounds
    extended_bounds = Geom::BoundingBox.new
    extended_bounds.add([
      original_bounds.min.x - ext_left_su,
      original_bounds.min.y - ext_bottom_su,
      original_bounds.min.z
    ])
    extended_bounds.add([
      original_bounds.max.x + ext_right_su,
      original_bounds.max.y + ext_top_su,
      original_bounds.max.z
    ])
    
    puts "[V002] Extended bounds: #{((extended_bounds.max.x - extended_bounds.min.x)/unit_conversion).round(2)} × #{((extended_bounds.max.y - extended_bounds.min.y)/unit_conversion).round(2)} #{get_unit_name}"
    puts "[V002] Extensions: T=#{@@extension_top + @@extension_uniform}, R=#{@@extension_right + @@extension_uniform}, B=#{@@extension_bottom + @@extension_uniform}, L=#{@@extension_left + @@extension_uniform} #{get_unit_name}"
    
    extended_bounds
  end
  
  # Multi-value parsing with randomization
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
  
  # Get active context for layout creation
  def self.get_active_context
    model = Sketchup.active_model
    
    if model.active_path && model.active_path.length > 0
      active_entities = model.active_entities
      context_name = "Active Group/Component"
      puts "[V002] Using active group/component context"
      return [active_entities, context_name]
    else
      return [model.entities, "Model"]
    end
  end
  
  # FIXED: Calculate starting position based on direction
  def self.calculate_start_position_by_direction(cutting_bounds, total_width, total_height)
    case @@layout_start_direction
    when "top_left"
      [cutting_bounds.min.x, cutting_bounds.max.y - total_height]
    when "top"
      [cutting_bounds.min.x + (cutting_bounds.max.x - cutting_bounds.min.x - total_width) / 2.0, cutting_bounds.max.y - total_height]
    when "top_right"
      [cutting_bounds.max.x - total_width, cutting_bounds.max.y - total_height]
    when "left"
      [cutting_bounds.min.x, cutting_bounds.min.y + (cutting_bounds.max.y - cutting_bounds.min.y - total_height) / 2.0]
    when "center"
      [cutting_bounds.min.x + (cutting_bounds.max.x - cutting_bounds.min.x - total_width) / 2.0, 
       cutting_bounds.min.y + (cutting_bounds.max.y - cutting_bounds.min.y - total_height) / 2.0]
    when "right"
      [cutting_bounds.max.x - total_width, cutting_bounds.min.y + (cutting_bounds.max.y - cutting_bounds.min.y - total_height) / 2.0]
    when "bottom_left"
      [cutting_bounds.min.x, cutting_bounds.min.y]
    when "bottom"
      [cutting_bounds.min.x + (cutting_bounds.max.x - cutting_bounds.min.x - total_width) / 2.0, cutting_bounds.min.y]
    when "bottom_right"
      [cutting_bounds.max.x - total_width, cutting_bounds.min.y]
    else
      [cutting_bounds.min.x + (cutting_bounds.max.x - cutting_bounds.min.x - total_width) / 2.0, 
       cutting_bounds.min.y + (cutting_bounds.max.y - cutting_bounds.min.y - total_height) / 2.0]
    end
  end
  
  # Get height values starting from specified index
  def self.get_height_values_with_start_index(height_values, start_index)
    return height_values if height_values.length <= 1 || start_index == 0
    
    rotated = height_values[start_index..-1] + height_values[0...start_index]
    puts "[V002] Height rotation: #{height_values.join(';')} → #{rotated.join(';')} (start: #{start_index})"
    rotated
  end
  
  # FIXED: PRESET SYSTEM
  def self.get_preset_directory
    preset_dirs = [
      File.join(File.dirname(__FILE__), '..', 'presets'),
      File.join(File.dirname(__FILE__), '..', 'presets_v5'),
      File.join(File.dirname(__FILE__), 'V002_presets_fresh'),
      File.join(File.dirname(__FILE__), 'V002_presets')
    ]
    
    preset_dir = preset_dirs.find { |dir| File.directory?(dir) }
    
    unless preset_dir
      preset_dir = File.join(File.dirname(__FILE__), 'V002_presets')
      Dir.mkdir(preset_dir) unless File.directory?(preset_dir)
    end
    
    puts "[V002] Using preset directory: #{preset_dir}"
    preset_dir
  end
  
  def self.load_preset_list(dialog)
    puts "[V002] Loading preset list..."
    
    dialog.execute_script("clearPresetList();")
    
    preset_dir = get_preset_directory
    puts "[V002] Scanning directory: #{preset_dir}"
    
    if File.directory?(preset_dir)
      preset_files = Dir.glob(File.join(preset_dir, '*.{cladzfinal,cladz}'))
      
      preset_files.each do |file|
        extension = File.extname(file)
        preset_name = File.basename(file, extension)
        puts "[V002] Found preset: #{preset_name} (#{extension})"
        dialog.execute_script("addPresetToList('#{preset_name}');")
      end
    else
      puts "[V002] Preset directory not found: #{preset_dir}"
    end
    
    puts "[V002] Preset list loaded"
  end
  
  def self.load_preset(dialog, preset_name)
    puts "[V002] Loading preset: #{preset_name}"
    
    preset_dir = get_preset_directory
    
    preset_file = File.join(preset_dir, "#{preset_name}.cladzfinal")
    unless File.exist?(preset_file)
      preset_file = File.join(preset_dir, "#{preset_name}.cladz")
    end
    
    unless File.exist?(preset_file)
      UI.messagebox("Preset file not found: #{preset_name}")
      return
    end
    
    puts "[V002] Loading preset file: #{preset_file}"
    
    begin
      values = {}
      
      File.open(preset_file, 'r').each_line do |line|
        line = line.strip
        next if line.empty? || line.start_with?('CladzFinal preset parameters')
        
        parts = line.split(';')
        next if parts.size < 2
        
        key = parts[0]
        raw_value = parts[1]
        
        case key
        when "@@length"
          values['length'] = raw_value
        when "@@height"
          values['height'] = raw_value
        when "@@thickness"
          values['thickness'] = raw_value.to_f
        when "@@joint_length"
          values['joint_length'] = raw_value.to_f
        when "@@joint_width"
          values['joint_width'] = raw_value.to_f
        when "@@color_name"
          values['color_name'] = raw_value
        end
      end
      
      puts "[V002] Loaded values: #{values}"
      
      dialog.execute_script("setPresetValues(#{values.to_json});")
      
    rescue => e
      puts "[V002] Error: #{e.message}"
      UI.messagebox("Error loading preset: #{e.message}")
    end
  end
  
  def self.save_preset(dialog, values_json)
    begin
      values = JSON.parse(values_json)
      preset_name = values['name']
      
      puts "[V002] Saving preset: #{preset_name}"
      
      clean_name = preset_name.gsub(/[^a-zA-Z0-9_-]/, '_')
      preset_file = File.join(get_preset_directory, "V002-#{clean_name}.cladzfinal")
      
      File.open(preset_file, 'w') do |file|
        file.puts "CladzFinal preset parameters;#{preset_name};"
        file.puts "@@length;#{values['length']};"
        file.puts "@@height;#{values['height']};"
        file.puts "@@thickness;#{values['thickness']};"
        file.puts "@@joint_length;#{values['joint_length']};"
        file.puts "@@joint_width;#{values['joint_width']};"
        file.puts "@@color_name;#{values['color_name']};"
      end
      
      puts "[V002] Preset saved successfully to: #{preset_file}"
      
      load_preset_list(dialog)
      
      UI.messagebox("V002 Preset '#{preset_name}' saved successfully!")
      
    rescue => e
      puts "[V002] Error saving preset: #{e.message}"
      UI.messagebox("Error saving preset: #{e.message}")
    end
  end
  
  def self.delete_preset(dialog, preset_name)
    puts "[V002] Deleting preset: #{preset_name}"
    
    preset_dir = get_preset_directory
    
    preset_file = File.join(preset_dir, "#{preset_name}.cladzfinal")
    unless File.exist?(preset_file)
      preset_file = File.join(preset_dir, "#{preset_name}.cladz")
    end
    
    unless File.exist?(preset_file)
      UI.messagebox("Preset file not found: #{preset_name}")
      return
    end
    
    begin
      File.delete(preset_file)
      puts "[V002] Preset deleted successfully"
      
      load_preset_list(dialog)
      
      UI.messagebox("Preset deleted successfully!")
      
    rescue => e
      puts "[V002] Error deleting preset: #{e.message}"
      UI.messagebox("Error deleting preset: #{e.message}")
    end
  end
  
  # Create default preset
  def self.create_default_preset
    preset_dir = get_preset_directory
    default_preset_file = File.join(preset_dir, "V002-Default_Layout.cladzfinal")
    
    unless File.exist?(default_preset_file)
      File.open(default_preset_file, 'w') do |file|
        file.puts "CladzFinal preset parameters;Default Layout;"
        file.puts "@@length;800;900;1000;1100;1200;"
        file.puts "@@height;450;300;150;"
        file.puts "@@thickness;20;"
        file.puts "@@joint_length;3;"
        file.puts "@@joint_width;3;"
        file.puts "@@color_name;CladzFinal-V002;"
      end
      puts "[V002] Created default preset"
    end
  end
  
end

puts "✅ CladzFinal V002 WORKING FIXED - Part 1 loaded!"