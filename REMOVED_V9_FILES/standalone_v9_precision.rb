# CladzFinal V9 PRECISION - STANDALONE VERSION
# Multi-value support with semicolon separation
# This version is isolated and won't conflict with other versions

class CladzFinalV9FacePosition
  attr_accessor :face, :matrix
  def initialize
    @face = nil
    @matrix = Geom::Transformation.new
  end
end

module BR_CLADZFINAL_V9_STANDALONE
  
  # Layout parameters (stored in model units)
  @@length = "0.6"    # Can be multi-value: "0.6;0.8;0.4"
  @@height = "0.3"    # Can be multi-value: "0.3;0.25;0.35"
  @@thickness = 0.02  # Single value
  @@joint_length = 0.005
  @@joint_width = 0.005
  @@row_offset = 0.3
  @@color_name = "CladzFinal-V9-Standalone"
  
  # V9 PRECISION: Advanced Controls
  @@pattern_rotation = "auto"      # auto, horizontal, vertical
  @@boundary_method = "partial"    # boolean, precise_cut, partial, full_only
  @@extension_uniform = 0.0
  
  # V9 Pattern control
  @@pattern_type = "running_bond"  # running_bond, stack_bond
  
  # Store current dialog context
  @@current_dialog = nil
  @@current_face_position = nil
  @@preview_group = nil
  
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
  
  def self.get_unit_precision
    unit_name = get_unit_name
    case unit_name
    when "mm"
      0
    when "cm"
      1
    when "m"
      3
    when "inches"
      2
    when "feet"
      3
    else
      2
    end
  end
  
  # V9 PRECISION: Parse multi-value strings (semicolon-separated)
  def self.parse_multi_values(value_string)
    if value_string.is_a?(String) && value_string.include?(';')
      value_string.split(';').map { |v| v.strip.to_f }.reject { |v| v <= 0 }
    else
      [value_string.to_f].reject { |v| v <= 0 }
    end
  end
  
  # V9 PRECISION: Get value from cycling array
  def self.get_cycling_value(values_array, index)
    return 0.6 if values_array.empty?  # Default fallback
    values_array[index % values_array.size]
  end
  
  def self.create_materials(color_name)
    materials_array = []
    model = Sketchup.active_model
    materials = model.materials
    
    base_material = materials[color_name]
    unless base_material
      base_material = materials.add(color_name)
      base_material.color = Sketchup::Color.new(180, 120, 80)  # Brown color for visibility
    end
    materials_array << base_material
    
    materials_array
  end
  
  # V9 PRECISION: Create component with specific dimensions
  def self.create_cladding_component(length_su, height_su, thickness_su, material, color_name, index = 0)
    model = Sketchup.active_model
    definitions = model.definitions
    
    # Create unique component name with index for multi-values
    component_name = "CladzFinal_V9_#{(length_su * 1000).to_i}x#{(height_su * 1000).to_i}x#{(thickness_su * 1000).to_i}_#{index}"
    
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
      face.material = material
      face.back_material = material
      
      if thickness_su > 0
        begin
          face.pushpull(thickness_su)  # Positive for visibility
        rescue => e
          puts "[CladzFinal V9] Warning: Could not add thickness: #{e.message}"
        end
      end
    end
    
    puts "[CladzFinal V9] Created component: #{component_name}"
    return component_def
  end
  
  def self.remove_preview
    if @@preview_group && @@preview_group.valid?
      model = Sketchup.active_model
      model.entities.erase_entities(@@preview_group)
      puts "[CladzFinal V9] Previous preview removed"
    end
    @@preview_group = nil
  end
  
  # V9 PRECISION: Calculate working bounds
  def self.calculate_working_bounds(original_bounds, unit_conversion)
    # Simple approach - use face bounds with small extension
    ext_su = @@extension_uniform * unit_conversion
    
    working_bounds = Geom::BoundingBox.new
    working_bounds.add([
      original_bounds.min.x - ext_su,
      original_bounds.min.y - ext_su,
      original_bounds.min.z
    ])
    working_bounds.add([
      original_bounds.max.x + ext_su,
      original_bounds.max.y + ext_su,
      original_bounds.max.z
    ])
    
    puts "[CladzFinal V9] Working bounds: #{((working_bounds.max.x - working_bounds.min.x)/unit_conversion).round(2)} × #{((working_bounds.max.y - working_bounds.min.y)/unit_conversion).round(2)} #{get_unit_name}"
    
    working_bounds
  end
  
  # V9 PRECISION: Calculate pattern offset
  def self.calculate_pattern_offset(row_index, element_length_su, joint_length_su)
    case @@pattern_type
    when "running_bond"
      (row_index % 2) * (element_length_su + joint_length_su) * 0.5
    when "stack_bond"
      0.0
    else
      (row_index % 2) * (element_length_su + joint_length_su) * 0.5
    end
  end
  
  # Create layout with V9 PRECISION multi-value features
  def self.create_layout(face_position, redo_mode = 0, options = {})
    return 0 unless face_position && face_position.face
    
    is_preview = options[:preview] || false
    
    begin
      model = Sketchup.active_model
      
      if is_preview
        puts "[CladzFinal V9] Creating multi-value preview layout..."
        remove_preview
      else
        model.start_operation("Create CladzFinal V9 Multi-Value Layout", true)
        puts "[CladzFinal V9] Creating multi-value permanent layout..."
        remove_preview
      end
      
      # Get unit conversion factor
      unit_conversion = get_unit_conversion
      unit_name = get_unit_name
      
      # V9 PRECISION: Parse multi-value dimensions
      length_values = parse_multi_values(@@length)
      height_values = parse_multi_values(@@height)
      
      puts "[CladzFinal V9] Multi-values: Lengths=#{length_values}, Heights=#{height_values}"
      
      # Convert to SketchUp units
      thickness_su = @@thickness * unit_conversion
      joint_length_su = @@joint_length * unit_conversion
      joint_width_su = @@joint_width * unit_conversion
      
      # Validation
      if length_values.empty? || height_values.empty?
        if !is_preview
          UI.messagebox("Invalid dimensions: Please provide valid length and height values")
          model.abort_operation
        end
        return 0
      end
      
      face = face_position.face
      original_bounds = face.bounds
      
      # Calculate working bounds
      working_bounds = calculate_working_bounds(original_bounds, unit_conversion)
      
      # Use working bounds for generation
      min_x = working_bounds.min.x
      max_x = working_bounds.max.x
      min_y = working_bounds.min.y
      max_y = working_bounds.max.y
      
      # Performance estimation
      avg_length = length_values.sum / length_values.size
      avg_height = height_values.sum / height_values.size
      avg_length_su = avg_length * unit_conversion
      avg_height_su = avg_height * unit_conversion
      
      face_width_su = max_x - min_x
      face_height_su = max_y - min_y
      estimated_elements = ((face_width_su * face_height_su) / (avg_length_su * avg_height_su)).to_i
      
      puts "[CladzFinal V9] PERFORMANCE CHECK:"
      puts "  Working area: #{(face_width_su/unit_conversion).round(2)} × #{(face_height_su/unit_conversion).round(2)} #{unit_name}"
      puts "  Average element: #{avg_length} × #{avg_height} #{unit_name}"
      puts "  Estimated elements: #{estimated_elements}"
      
      # Create materials
      materials = create_materials(@@color_name)
      base_material = materials.first
      
      # Create main group
      if is_preview
        main_group = model.entities.add_group
        main_group.name = "CladzFinal V9 Multi-Value Preview"
        @@preview_group = main_group
      else
        main_group = model.entities.add_group
        main_group.name = "CladzFinal V9 Multi-Value Layout"
      end
      
      # V9 PRECISION: Generate layout with multi-value cycling
      element_count = 0
      max_elements = 500  # Reasonable limit
      component_cache = {}
      
      pos_y = min_y
      row_index = 0
      
      while pos_y < max_y && element_count < max_elements
        # V9 PRECISION: Get cycling height for this row
        current_height = get_cycling_value(height_values, row_index)
        current_height_su = current_height * unit_conversion
        
        # Calculate pattern offset for this row
        avg_length_su_for_offset = (length_values.sum / length_values.size) * unit_conversion
        pattern_offset = calculate_pattern_offset(row_index, avg_length_su_for_offset, joint_length_su)
        pos_x = min_x + pattern_offset
        
        col_index = 0
        while pos_x < max_x && element_count < max_elements
          # V9 PRECISION: Get cycling length for this column
          current_length = get_cycling_value(length_values, col_index)
          current_length_su = current_length * unit_conversion
          
          # Create or get cached component definition
          component_key = "#{current_length_su}_#{current_height_su}_#{thickness_su}"
          unless component_cache[component_key]
            component_cache[component_key] = create_cladding_component(
              current_length_su, current_height_su, thickness_su, 
              base_material, @@color_name, component_cache.size
            )
          end
          
          component_def = component_cache[component_key]
          
          # Create component instance
          transformation = Geom::Transformation.new([pos_x, pos_y, 0])
          instance = main_group.entities.add_instance(component_def, transformation)
          
          if instance
            element_count += 1
            if element_count % 50 == 0
              puts "[CladzFinal V9] Created #{element_count} elements..."
            end
          end
          
          pos_x += current_length_su + joint_length_su
          col_index += 1
        end
        
        pos_y += current_height_su + joint_width_su
        row_index += 1
      end
      
      if !is_preview
        model.commit_operation
        puts "[CladzFinal V9] Multi-value layout created with #{element_count} elements"
        
        UI.messagebox("V9 Multi-Value Layout committed!\n\n#{element_count} elements created\nLengths: #{length_values.size} values\nHeights: #{height_values.size} values\nGroup: #{main_group.name}")
      else
        puts "[CladzFinal V9] Multi-value preview created with #{element_count} elements"
      end
      
      return 1
      
    rescue => e
      puts "[CladzFinal V9] Error in create_layout: #{e.message}"
      puts e.backtrace.join("\n")
      if !is_preview
        model.abort_operation if model
      end
      return 0
    end
  end
  
  # Simple dialog for multi-value input
  def self.display_simple_dialog(face_position)
    @@current_face_position = face_position
    
    # Get current unit
    unit_name = get_unit_name
    
    # Create simple input dialog
    prompts = [
      "Lengths (semicolon-separated):",
      "Heights (semicolon-separated):",
      "Thickness:",
      "Joint Length:",
      "Joint Width:",
      "Material Name:"
    ]
    
    defaults = [
      @@length,
      @@height,
      @@thickness.to_s,
      @@joint_length.to_s,
      @@joint_width.to_s,
      @@color_name
    ]
    
    list = ["", "", "", "", "", ""]
    
    input = UI.inputbox(prompts, defaults, list, "CladzFinal V9 Multi-Value (#{unit_name})")
    
    if input
      # Store values
      @@length = input[0].to_s
      @@height = input[1].to_s
      @@thickness = input[2].to_f
      @@joint_length = input[3].to_f
      @@joint_width = input[4].to_f
      @@color_name = input[5].to_s
      
      puts "[CladzFinal V9] Parameters set:"
      puts "  Lengths: #{@@length}"
      puts "  Heights: #{@@height}"
      puts "  Thickness: #{@@thickness} #{unit_name}"
      
      # Ask for preview or commit
      result = UI.messagebox(
        "CladzFinal V9 Multi-Value Layout\n\n" +
        "Lengths: #{@@length}\n" +
        "Heights: #{@@height}\n" +
        "Thickness: #{@@thickness} #{unit_name}\n\n" +
        "Choose action:",
        MB_YESNOCANCEL,
        "Preview | Commit | Cancel"
      )
      
      case result
      when 6  # Yes - Preview
        create_layout(face_position, 0, { preview: true })
      when 7  # No - Commit
        create_layout(face_position, 0, { preview: false })
      else
        puts "[CladzFinal V9] Cancelled"
      end
    end
  end
  
  # Menu integration
  def self.execute
    model = Sketchup.active_model
    selection = model.selection
    
    if selection.empty?
      UI.messagebox("Please select a face to apply the CladzFinal V9 Multi-Value layout to.")
      return
    end
    
    # Find first face in selection
    face = nil
    selection.each do |entity|
      if entity.is_a?(Sketchup::Face)
        face = entity
        break
      end
    end
    
    unless face
      UI.messagebox("Please select a face to apply the CladzFinal V9 Multi-Value layout to.")
      return
    end
    
    # Create face position object
    face_position = CladzFinalV9FacePosition.new
    face_position.face = face
    face_position.matrix = Geom::Transformation.new
    
    # Display simple dialog
    display_simple_dialog(face_position)
  end
  
end

# Add menu item for standalone V9
unless file_loaded?(__FILE__)
  extensions_menu = UI.menu("Extensions")
  extensions_menu.add_item("CladzFinal V9 Multi-Value (Standalone)") { BR_CLADZFINAL_V9_STANDALONE.execute }
  file_loaded(__FILE__)
  puts "[CladzFinal V9 Standalone] Menu added successfully"
end

puts "[CladzFinal V9 Standalone] Multi-value module loaded - ISOLATED VERSION!"