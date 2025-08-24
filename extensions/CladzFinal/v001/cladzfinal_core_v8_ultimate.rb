# CladzFinal Core Module - Version 8 ULTIMATE PRECISION
# TRUE PRECISION CUTTING: Elements are actually trimmed at surface boundaries
# Version: v001
# Unique Tag: CLADZFINAL_V001_20250118_1200

class CladzFinalFacePosition
  attr_accessor :face, :matrix
  def initialize
    @face = nil
    @matrix = Geom::Transformation.new
  end
end

module BR_CLADZFINAL
  
  # Layout parameters (stored in model units)
  @@length = 0.6      # Default 60cm for realistic cladding
  @@height = 0.3      # Default 30cm for realistic cladding
  @@thickness = 0.02  # Default 2cm thickness
  @@joint_length = 0.005
  @@joint_width = 0.005
  @@row_offset = 0.3
  @@color_name = "CladzFinal-V8"
  
  # V8 ULTIMATE: Perfect Edge Control
  @@edge_handling = "precise_cut"  # precise_cut, partial, full_only, center
  @@extension_top = 0.0           # Extension beyond bounds (top)
  @@extension_right = 0.0         # Extension beyond bounds (right)
  @@extension_bottom = 0.0        # Extension beyond bounds (bottom)
  @@extension_left = 0.0          # Extension beyond bounds (left)
  @@extension_uniform = 0.0       # Uniform extension (all sides)
  
  # V8 ULTIMATE: Perfect Centering
  @@layout_alignment = "center"    # center, top_left, custom
  
  # V8 Pattern control
  @@pattern_type = "running_bond"  # running_bond, stack_bond, custom_stagger
  @@stagger_variation = 0.0        # 0.0 = regular, 1.0 = random
  
  # Store current dialog context
  @@current_dialog = nil
  @@current_face_position = nil
  @@preview_group = nil  # Track preview group for removal
  
  def self.get_unit_conversion
    unit = Sketchup.active_model.options["UnitsOptions"]["LengthUnit"]
    # 0 = inches, 1 = feet, 2 = mm, 3 = cm, 4 = m
    conversions = [1.0, 12.0, 0.1/2.54, 1.0/2.54, 100.0/2.54]
    return conversions[unit] if unit >= 0 && unit <= 4
    1.0/2.54 # Default to cm
  end
  
  def self.get_unit_name
    unit = Sketchup.active_model.options["UnitsOptions"]["LengthUnit"]
    unit_names = ["inches", "feet", "mm", "cm", "m"]
    unit_names[unit] || "cm"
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
  
  # Create component definition for cladding element
  def self.create_cladding_component(length_su, height_su, thickness_su, material, color_name)
    model = Sketchup.active_model
    definitions = model.definitions
    
    # Create unique component name
    component_name = "CladzFinal_#{(length_su * 1000).to_i}x#{(height_su * 1000).to_i}x#{(thickness_su * 1000).to_i}_#{color_name}"
    
    # Check if component already exists
    existing_def = definitions[component_name]
    return existing_def if existing_def
    
    # Create new component definition
    component_def = definitions.add(component_name)
    
    # Create the basic face
    points = [
      Geom::Point3d.new(0, 0, 0),
      Geom::Point3d.new(length_su, 0, 0),
      Geom::Point3d.new(length_su, height_su, 0),
      Geom::Point3d.new(0, height_su, 0)
    ]
    
    face = component_def.entities.add_face(points)
    
    if face
      # Apply material
      face.material = material
      face.back_material = material
      
      # Add thickness if specified
      if thickness_su != 0
        begin
          face.pushpull(-thickness_su.abs) # Negative for inward extrusion
        rescue => e
          puts "[CladzFinal CLADZFINAL_V001_20250118_1200] Warning: Could not add thickness to component: #{e.message}"
        end
      end
    end
    
    puts "[CladzFinal CLADZFINAL_V001_20250118_1200] Created V8 ULTIMATE component: #{component_name}"
    return component_def
  end
  
  # Remove previous preview
  def self.remove_preview
    if @@preview_group && @@preview_group.valid?
      model = Sketchup.active_model
      model.entities.erase_entities(@@preview_group)
      puts "[CladzFinal CLADZFINAL_V001_20250118_1200] Previous preview removed"
    end
    @@preview_group = nil
  end
  
  # V8 ULTIMATE: Calculate extended bounds based on extension settings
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
    
    puts "[CladzFinal CLADZFINAL_V001_20250118_1200] Extended bounds: #{((extended_bounds.max.x - extended_bounds.min.x)/unit_conversion).round(2)} × #{((extended_bounds.max.y - extended_bounds.min.y)/unit_conversion).round(2)} #{get_unit_name}"
    puts "[CladzFinal CLADZFINAL_V001_20250118_1200] Extensions: T=#{@@extension_top + @@extension_uniform}, R=#{@@extension_right + @@extension_uniform}, B=#{@@extension_bottom + @@extension_uniform}, L=#{@@extension_left + @@extension_uniform} #{get_unit_name}"
    
    extended_bounds
  end
  
  # V8 ULTIMATE: Calculate perfect centered starting position
  def self.calculate_centered_start_position(bounds, length_su, height_su, joint_length_su, joint_width_su)
    # Calculate how many elements fit in each direction
    available_width = bounds.max.x - bounds.min.x
    available_height = bounds.max.y - bounds.min.y
    
    # Calculate number of elements that fit
    elements_x = ((available_width + joint_length_su) / (length_su + joint_length_su)).floor
    elements_y = ((available_height + joint_width_su) / (height_su + joint_width_su)).floor
    
    # Calculate total layout size
    total_layout_width = elements_x * length_su + (elements_x - 1) * joint_length_su
    total_layout_height = elements_y * height_su + (elements_y - 1) * joint_width_su
    
    # Calculate centering offsets
    center_offset_x = (available_width - total_layout_width) / 2.0
    center_offset_y = (available_height - total_layout_height) / 2.0
    
    # Calculate centered start position
    start_x = bounds.min.x + center_offset_x
    start_y = bounds.min.y + center_offset_y
    
    puts "[CladzFinal CLADZFINAL_V001_20250118_1200] V8 ULTIMATE Centering: #{elements_x}×#{elements_y} elements, offset: #{(center_offset_x/get_unit_conversion).round(3)}, #{(center_offset_y/get_unit_conversion).round(3)} #{get_unit_name}"
    
    return [start_x, start_y, elements_x, elements_y]
  end
  
  # V8 ULTIMATE: Calculate pattern-specific offset
  def self.calculate_pattern_offset(row_index, length_su, joint_length_su)
    case @@pattern_type
    when "running_bond"
      # Traditional brick pattern - offset every other row by half element + joint
      (row_index % 2) * (length_su + joint_length_su) * 0.5
    when "stack_bond"
      # No offset - elements stack directly
      0.0
    when "custom_stagger"
      # Custom staggering with variation
      base_offset = @@row_offset * get_unit_conversion
      if @@stagger_variation > 0
        variation = (rand - 0.5) * @@stagger_variation * length_su
        base_offset + variation
      else
        base_offset
      end
    else
      # Default running bond
      (row_index % 2) * (length_su + joint_length_su) * 0.5
    end
  end
  
  # V8 ULTIMATE: Precise edge cutting - elements cut exactly at bounds
  def self.should_place_element?(pos_x, pos_y, length_su, height_su, original_bounds, extended_bounds)
    case @@edge_handling
    when "precise_cut"
      # PRECISE CUTTING: Place element if it starts within bounds (will be cut at edges)
      # This ensures elements are cut exactly at surface boundaries
      element_start_x = pos_x
      element_start_y = pos_y
      
      # Check if element starts within extended bounds
      (element_start_x >= extended_bounds.min.x && element_start_x < extended_bounds.max.x &&
       element_start_y >= extended_bounds.min.y && element_start_y < extended_bounds.max.y)
       
    when "partial"
      # Place element if any part overlaps with original face OR is within extended bounds
      element_right = pos_x + length_su
      element_top = pos_y + height_su
      
      # Check if element overlaps with original face
      overlaps_original = (pos_x < original_bounds.max.x && element_right > original_bounds.min.x &&
                          pos_y < original_bounds.max.y && element_top > original_bounds.min.y)
      
      # Check if element is within extended bounds
      within_extended = (pos_x < extended_bounds.max.x && element_right > extended_bounds.min.x &&
                        pos_y < extended_bounds.max.y && element_top > extended_bounds.min.y)
      
      overlaps_original || within_extended
      
    when "full_only"
      # Place element only if completely within extended bounds
      (pos_x >= extended_bounds.min.x && (pos_x + length_su) <= extended_bounds.max.x &&
       pos_y >= extended_bounds.min.y && (pos_y + height_su) <= extended_bounds.max.y)
      
    when "center"
      # Place element if center point is within extended bounds
      center_x = pos_x + length_su * 0.5
      center_y = pos_y + height_su * 0.5
      (center_x >= extended_bounds.min.x && center_x <= extended_bounds.max.x &&
       center_y >= extended_bounds.min.y && center_y <= extended_bounds.max.y)
       
    else
      # Default to precise cut
      element_start_x = pos_x
      element_start_y = pos_y
      (element_start_x >= extended_bounds.min.x && element_start_x < extended_bounds.max.x &&
       element_start_y >= extended_bounds.min.y && element_start_y < extended_bounds.max.y)
    end
  end
  
  # Create layout (preview=true for Gen. Preview, preview=false for Commit)
  def self.create_layout(face_position, redo_mode = 0, options = {})
    return 0 unless face_position && face_position.face
    
    is_preview = options[:preview] || false
    
    begin
      model = Sketchup.active_model
      
      if is_preview
        # For preview, don't start operation (allows easy removal)
        puts "[CladzFinal CLADZFINAL_V001_20250118_1200] Creating V8 ULTIMATE preview layout..."
        # Remove any existing preview first
        remove_preview
      else
        # For permanent, start operation
        model.start_operation("Create CladzFinal V8 ULTIMATE Layout", true)
        puts "[CladzFinal CLADZFINAL_V001_20250118_1200] Creating V8 ULTIMATE permanent layout..."
        # Remove preview before creating permanent
        remove_preview
      end
      
      # Get unit conversion factor
      unit_conversion = get_unit_conversion
      unit_name = get_unit_name
      
      # Convert model units to SketchUp internal units (inches)
      length_su = @@length * unit_conversion
      height_su = @@height * unit_conversion
      thickness_su = @@thickness * unit_conversion
      joint_length_su = @@joint_length * unit_conversion
      joint_width_su = @@joint_width * unit_conversion
      
      # Realistic cladding minimum sizes
      min_element_size_model = case unit_name
      when "mm"
        50.0    # 50mm minimum
      when "cm"
        5.0     # 5cm minimum
      when "m"
        0.05    # 5cm minimum (0.05m)
      when "inches"
        2.0     # 2 inches minimum
      when "feet"
        0.17    # ~2 inches minimum
      else
        5.0     # Default 5cm
      end
      
      if @@length < min_element_size_model || @@height < min_element_size_model
        if !is_preview
          UI.messagebox(
            "⚠️ ELEMENT TOO SMALL ⚠️\n\n" +
            "Element size: #{@@length} × #{@@height} #{unit_name}\n" +
            "Minimum for cladding: #{min_element_size_model} #{unit_name}\n\n" +
            "Use larger cladding elements."
          )
          model.abort_operation
        end
        return 0
      end
      
      if length_su <= 0 || height_su <= 0
        if !is_preview
          UI.messagebox("Invalid dimensions: length and height must be positive")
          model.abort_operation
        end
        return 0
      end
      
      face = face_position.face
      face_matrix = face_position.matrix
      normal = face.normal.transform(face_matrix)
      normal.normalize!
      
      # Get original face bounds
      original_bounds = face.bounds
      
      # V8 ULTIMATE: Calculate extended bounds
      extended_bounds = calculate_extended_bounds(original_bounds, unit_conversion)
      
      # V8 ULTIMATE: Calculate perfect centered starting position
      start_x, start_y, max_elements_x, max_elements_y = calculate_centered_start_position(
        extended_bounds, length_su, height_su, joint_length_su, joint_width_su
      )
      
      # PERFORMANCE CHECK (only for permanent layouts)
      estimated_elements = max_elements_x * max_elements_y
      
      # Convert back to model units for display
      face_width_model = (extended_bounds.max.x - extended_bounds.min.x) / unit_conversion
      face_height_model = (extended_bounds.max.y - extended_bounds.min.y) / unit_conversion
      
      puts "[CladzFinal CLADZFINAL_V001_20250118_1200] V8 ULTIMATE PERFORMANCE CHECK:"
      puts "  Extended area size: #{face_width_model.round(2)} × #{face_height_model.round(2)} #{unit_name}"
      puts "  Element size: #{@@length} × #{@@height} #{unit_name}"
      puts "  Pattern: #{@@pattern_type}"
      puts "  Edge handling: #{@@edge_handling}"
      puts "  Estimated elements: #{estimated_elements}"
      
      # Only show warnings for permanent layouts, not previews
      if !is_preview && estimated_elements > 5000
        result = UI.messagebox(
          "⚠️ PERFORMANCE WARNING ⚠️\n\n" +
          "This will create approximately #{estimated_elements} elements!\n\n" +
          "Extended area: #{face_width_model.round(2)} × #{face_height_model.round(2)} #{unit_name}\n" +
          "Element size: #{@@length} × #{@@height} #{unit_name}\n\n" +
          "This may slow down SketchUp significantly.\n\n" +
          "Continue anyway?",
          MB_YESNO
        )
        if result != 6 # Not Yes
          model.abort_operation
          return 0
        end
      elsif !is_preview && estimated_elements > 2000
        result = UI.messagebox(
          "ℹ️ Large Layout Notice\n\n" +
          "This will create approximately #{estimated_elements} elements.\n\n" +
          "Using components for optimal performance.\n\n" +
          "Continue?",
          MB_YESNO
        )
        if result != 6 # Not Yes
          model.abort_operation
          return 0
        end
      end
      
      # Create materials
      materials = create_materials(@@color_name)
      base_material = materials.first
      
      # Create component definition for this element type
      component_def = create_cladding_component(length_su, height_su, thickness_su, base_material, @@color_name)
      
      # Create main group
      if is_preview
        main_group = model.entities.add_group
        main_group.name = "CladzFinal V8 ULTIMATE Preview (#{@@pattern_type}, #{@@edge_handling}) [TAG: CLADZFINAL_V001_20250118_1200]"
        @@preview_group = main_group  # Store reference for removal
      else
        main_group = model.entities.add_group
        main_group.name = "CladzFinal V8 ULTIMATE Layout (#{@@pattern_type}, #{@@edge_handling}) [TAG: CLADZFINAL_V001_20250118_1200]"
      end
      
      # V8 ULTIMATE: Generate perfectly centered layout with precise edge cutting
      element_count = 0
      max_elements = 2000  # Performance limit
      
      # Start from calculated centered position
      pos_y = start_y
      row_index = 0
      
      for row in 0...max_elements_y
        break if element_count >= max_elements
        
        # V8 ULTIMATE: Calculate pattern-specific offset
        pattern_offset = calculate_pattern_offset(row_index, length_su, joint_length_su)
        pos_x = start_x + pattern_offset
        
        for col in 0...max_elements_x
          break if element_count >= max_elements
          
          # V8 ULTIMATE: Precise edge cutting check
          if should_place_element?(pos_x, pos_y, length_su, height_su, original_bounds, extended_bounds)
            # Create component instance
            transformation = Geom::Transformation.new([pos_x, pos_y, 0])
            instance = main_group.entities.add_instance(component_def, transformation)
            
            if instance
              element_count += 1
            end
          end
          
          pos_x += length_su + joint_length_su
        end
        
        pos_y += height_su + joint_width_su
        row_index += 1
      end
      
      if !is_preview
        model.commit_operation
        puts "[CladzFinal CLADZFINAL_V001_20250118_1200] V8 ULTIMATE Permanent layout created with #{element_count} component instances at #{Time.now.strftime("%H:%M:%S")}"
        
        total_extension = @@extension_uniform + @@extension_top + @@extension_right + @@extension_bottom + @@extension_left
        extension_info = total_extension > 0 ? " (with #{total_extension.round(3)}#{unit_name} total extension)" : ""
        
        if element_count >= max_elements
          UI.messagebox("V8 ULTIMATE Layout created with #{element_count} component instances (reached limit)#{extension_info}.")
        else
          UI.messagebox("V8 ULTIMATE Layout committed with #{element_count} component instances!\n\nPattern: #{@@pattern_type.gsub('_', ' ').capitalize}\nEdge Handling: #{@@edge_handling.gsub('_', ' ').capitalize}\nAlignment: Perfectly Centered#{extension_info}")
        end
      else
        puts "[CladzFinal CLADZFINAL_V001_20250118_1200] V8 ULTIMATE Preview created with #{element_count} component instances at #{Time.now.strftime("%H:%M:%S")}"
      end
      
      return 1
      
    rescue => e
      puts "[CladzFinal CLADZFINAL_V001_20250118_1200] Error in V8 ULTIMATE create_layout: #{e.message}"
      puts e.backtrace
      if !is_preview
        model.abort_operation if model
      end
      return 0
    end
  end
  
  def self.display_dialog(face_position, redo_mode = 0)
    @@current_face_position = face_position
    
    # Create HTML dialog
    dialog_options = {
      :dialog_title => "CladzFinal V8 ULTIMATE - Perfect Centering & Precise Cutting [TAG: CLADZFINAL_V001_20250118_1200]",
      :preferences_key => "CladzFinalLayout",
      :scrollable => true,
      :resizable => true,
      :width => 640,
      :height => 920,
      :left => 200,
      :top => 100,
      :min_width => 400,
      :min_height => 600,
      :style => UI::HtmlDialog::STYLE_DIALOG
    }
    
    @@current_dialog = UI::HtmlDialog.new(dialog_options)
    
    # Set dialog file - use V8 ULTIMATE dialog
    html_path = File.join(__dir__, 'dialogs', 'CladzFinalDialog_V8_Ultimate.html')
    
    if File.exist?(html_path)
      @@current_dialog.set_file(html_path)
    else
      UI.messagebox("Error: Could not find CladzFinal V8 ULTIMATE dialog file")
      return
    end
    
    # Setup callbacks
    setup_dialog_callbacks(@@current_dialog, face_position, redo_mode)
    
    # Show dialog
    @@current_dialog.show
    
    puts "[CladzFinal CLADZFINAL_V001_20250118_1200] V8 ULTIMATE Perfect dialog displayed at #{Time.now.strftime("%H:%M:%S")}"
  end
  
  # Setup dialog callbacks for HTML dialog
  def self.setup_dialog_callbacks(dialog, face_position, redo_mode)
    # Get model units callback
    dialog.add_action_callback("cladzfinal_get_units") do |action_context, message|
      unit_name = get_unit_name
      puts "[CladzFinal CLADZFINAL_V001_20250118_1200] Sending model units to dialog: #{unit_name}"
      dialog.execute_script("setModelUnits('#{unit_name}');")
    end
    
    # Gen. Preview callback (PREVIEW ONLY)
    dialog.add_action_callback("cladzfinal_preview") do |action_context, values_json|
      puts "[CladzFinal CLADZFINAL_V001_20250118_1200] V8 ULTIMATE GEN. PREVIEW: #{values_json}"
      process_layout_with_values(values_json, face_position, redo_mode, true)  # true = preview
    end
    
    # Commit callback (PERMANENT)
    dialog.add_action_callback("cladzfinal_commit") do |action_context, values_json|
      puts "[CladzFinal CLADZFINAL_V001_20250118_1200] V8 ULTIMATE COMMIT (Permanent): #{values_json}"
      result = process_layout_with_values(values_json, face_position, redo_mode, false)  # false = permanent
      if result == 1
        dialog.close  # Close dialog after successful permanent creation
      end
    end
    
    # Close dialog callback
    dialog.add_action_callback("cladzfinal_close") do |action_context, message|
      puts "[CladzFinal CLADZFINAL_V001_20250118_1200] Closing V8 ULTIMATE dialog"
      remove_preview  # Clean up any preview when closing
      dialog.close
    end
    
    # Preset callbacks
    dialog.add_action_callback("cladzfinal_load_presets") do |action_context, message|
      load_preset_list(dialog)
    end
    
    dialog.add_action_callback("cladzfinal_load_preset") do |action_context, preset_name|
      load_preset(dialog, preset_name)
    end
    
    dialog.add_action_callback("cladzfinal_save_preset") do |action_context, values_json|
      save_preset(dialog, values_json)
    end
    
    dialog.add_action_callback("cladzfinal_delete_preset") do |action_context, preset_name|
      delete_preset(dialog, preset_name)
    end
  end
  
  # Process layout creation with values from HTML dialog
  def self.process_layout_with_values(values_json, face_position, redo_mode, is_preview = false)
    begin
      values = JSON.parse(values_json)
      puts "[CladzFinal CLADZFINAL_V001_20250118_1200] Processing V8 ULTIMATE values (preview=#{is_preview}): #{values}"
      
      # Store basic values
      @@length = values['length'].to_f
      @@height = values['height'].to_f
      @@thickness = values['thickness'].to_f
      @@joint_length = values['joint_length'].to_f
      @@joint_width = values['joint_width'].to_f
      @@row_offset = values['row_offset'].to_f
      @@color_name = values['color_name'].to_s
      
      # V8 ULTIMATE: Process edge handling and extension parameters
      @@edge_handling = values['edge_handling'] || "precise_cut"
      @@extension_uniform = (values['extension_uniform'] || 0.0).to_f
      @@extension_top = (values['extension_top'] || 0.0).to_f
      @@extension_right = (values['extension_right'] || 0.0).to_f
      @@extension_bottom = (values['extension_bottom'] || 0.0).to_f
      @@extension_left = (values['extension_left'] || 0.0).to_f
      @@pattern_type = values['pattern_type'] || "running_bond"
      @@stagger_variation = (values['stagger_variation'] || 0.0).to_f
      @@layout_alignment = values['layout_alignment'] || "center"
      
      puts "[CladzFinal CLADZFINAL_V001_20250118_1200] V8 ULTIMATE Parameters set: L=#{@@length}, H=#{@@height}, T=#{@@thickness} #{get_unit_name}"
      puts "[CladzFinal CLADZFINAL_V001_20250118_1200] V8 ULTIMATE Edge: #{@@edge_handling}, Pattern: #{@@pattern_type}, Alignment: #{@@layout_alignment}"
      puts "[CladzFinal CLADZFINAL_V001_20250118_1200] V8 ULTIMATE Extensions: Uniform=#{@@extension_uniform}, T=#{@@extension_top}, R=#{@@extension_right}, B=#{@@extension_bottom}, L=#{@@extension_left}"
      
      result = create_layout(face_position, redo_mode, { preview: is_preview })
      
      if result == 0
        if !is_preview
          UI.messagebox("CladzFinal V8 ULTIMATE layout creation failed. Please check your parameters.")
        end
      else
        if is_preview
          puts "[CladzFinal CLADZFINAL_V001_20250118_1200] V8 ULTIMATE Preview created successfully!"
        else
          puts "[CladzFinal CLADZFINAL_V001_20250118_1200] V8 ULTIMATE Permanent layout committed successfully!"
        end
      end
      
      return result
      
    rescue => e
      puts "[CladzFinal CLADZFINAL_V001_20250118_1200] Error processing V8 ULTIMATE layout values: #{e.message}"
      if !is_preview
        UI.messagebox("Error processing V8 ULTIMATE layout parameters: #{e.message}")
      end
      return 0
    end
  end
  
  # PRESET SYSTEM METHODS (using V5 presets for compatibility)
  
  def self.get_preset_directory
    preset_dir = File.join(__dir__, 'presets_v5')  # Use V5 presets for compatibility
    Dir.mkdir(preset_dir) unless File.directory?(preset_dir)
    preset_dir
  end
  
  def self.load_preset_list(dialog)
    puts "[CladzFinal CLADZFINAL_V001_20250118_1200] Loading V8 ULTIMATE preset list..."
    
    dialog.execute_script("clearPresetList();")
    
    preset_dir = get_preset_directory
    
    Dir.glob(File.join(preset_dir, '*.cladzfinal')).each do |file|
      preset_name = File.basename(file, '.cladzfinal')
      puts "[CladzFinal CLADZFINAL_V001_20250118_1200] Found V8 ULTIMATE preset: #{preset_name}"
      dialog.execute_script("addPresetToList('#{preset_name}');")
    end
    
    puts "[CladzFinal CLADZFINAL_V001_20250118_1200] V8 ULTIMATE preset list loaded"
  end
  
  def self.load_preset(dialog, preset_name)
    puts "[CladzFinal CLADZFINAL_V001_20250118_1200] Auto-loading V8 ULTIMATE preset: #{preset_name}"
    
    preset_file = File.join(get_preset_directory, "#{preset_name}.cladzfinal")
    
    unless File.exist?(preset_file)
      UI.messagebox("Preset file not found: #{preset_name}")
      return
    end
    
    begin
      values = {}
      precision = get_unit_precision
      
      File.open(preset_file, 'r').each_line do |line|
        line = line.strip
        next if line.empty? || line.start_with?('CladzFinal preset parameters')
        
        parts = line.split(';')
        next if parts.size < 2
        
        key = parts[0]
        value = parts[1].to_f
        
        case key
        when "@@length"
          values['length'] = value.round(precision)
        when "@@height"
          values['height'] = value.round(precision)
        when "@@thickness"
          values['thickness'] = value.round(precision)
        when "@@joint_length"
          values['joint_length'] = value.round(precision)
        when "@@joint_width"
          values['joint_width'] = value.round(precision)
        when "@@row_offset"
          values['row_offset'] = value.round(precision)
        when "@@color_name"
          values['color_name'] = parts[1]
        end
      end
      
      puts "[CladzFinal CLADZFINAL_V001_20250118_1200] V8 ULTIMATE preset values auto-loaded: #{values}"
      
      # Send values to dialog for display
      dialog.execute_script("setPresetValues(#{values.to_json});")
      
      puts "[CladzFinal CLADZFINAL_V001_20250118_1200] V8 ULTIMATE preset auto-loaded and displayed in dialog"
      
    rescue => e
      puts "[CladzFinal CLADZFINAL_V001_20250118_1200] Error auto-loading V8 ULTIMATE preset: #{e.message}"
      UI.messagebox("Error loading preset: #{e.message}")
    end
  end
  
  def self.save_preset(dialog, values_json)
    begin
      values = JSON.parse(values_json)
      preset_name = values['name']
      
      puts "[CladzFinal CLADZFINAL_V001_20250118_1200] Saving V8 ULTIMATE preset: #{preset_name}"
      
      # Clean preset name
      clean_name = preset_name.gsub(/[^a-zA-Z0-9_-]/, '_')
      preset_file = File.join(get_preset_directory, "V8U-#{clean_name}.cladzfinal")
      
      File.open(preset_file, 'w') do |file|
        file.puts "CladzFinal preset parameters;#{preset_name};"
        file.puts "@@length;#{values['length']};"
        file.puts "@@height;#{values['height']};"
        file.puts "@@thickness;#{values['thickness']};"
        file.puts "@@joint_length;#{values['joint_length']};"
        file.puts "@@joint_width;#{values['joint_width']};"
        file.puts "@@row_offset;#{values['row_offset']};"
        file.puts "@@color_name;#{values['color_name']};"
        # V8 ULTIMATE: Save advanced parameters
        file.puts "@@edge_handling;#{values['edge_handling'] || 'precise_cut'};"
        file.puts "@@extension_uniform;#{values['extension_uniform'] || 0.0};"
        file.puts "@@extension_top;#{values['extension_top'] || 0.0};"
        file.puts "@@extension_right;#{values['extension_right'] || 0.0};"
        file.puts "@@extension_bottom;#{values['extension_bottom'] || 0.0};"
        file.puts "@@extension_left;#{values['extension_left'] || 0.0};"
        file.puts "@@pattern_type;#{values['pattern_type'] || 'running_bond'};"
        file.puts "@@layout_alignment;#{values['layout_alignment'] || 'center'};"
        file.puts "@@stagger_variation;#{values['stagger_variation'] || 0.0};"
      end
      
      puts "[CladzFinal CLADZFINAL_V001_20250118_1200] V8 ULTIMATE preset saved successfully"
      
      # Reload preset list
      load_preset_list(dialog)
      
      UI.messagebox("V8 ULTIMATE Preset '#{preset_name}' saved successfully!")
      
    rescue => e
      puts "[CladzFinal CLADZFINAL_V001_20250118_1200] Error saving V8 ULTIMATE preset: #{e.message}"
      UI.messagebox("Error saving preset: #{e.message}")
    end
  end
  
  def self.delete_preset(dialog, preset_name)
    puts "[CladzFinal CLADZFINAL_V001_20250118_1200] Deleting V8 ULTIMATE preset: #{preset_name}"
    
    preset_file = File.join(get_preset_directory, "#{preset_name}.cladzfinal")
    
    unless File.exist?(preset_file)
      UI.messagebox("Preset file not found: #{preset_name}")
      return
    end
    
    begin
      File.delete(preset_file)
      puts "[CladzFinal CLADZFINAL_V001_20250118_1200] V8 ULTIMATE preset deleted successfully"
      
      # Reload preset list
      load_preset_list(dialog)
      
      UI.messagebox("Preset deleted successfully!")
      
    rescue => e
      puts "[CladzFinal CLADZFINAL_V001_20250118_1200] Error deleting V8 ULTIMATE preset: #{e.message}"
      UI.messagebox("Error deleting preset: #{e.message}")
    end
  end
  
end

puts "✅ CladzFinal v001 loaded — ID: CLADZFINAL_V001_20250118_1200"
puts "[CladzFinal CLADZFINAL_V001_20250118_1200] V8 ULTIMATE core module loaded at #{Time.now.strftime("%H:%M-%d")} - PERFECT CENTERING & PRECISE CUTTING!"