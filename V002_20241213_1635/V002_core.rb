# CladzFinal V002 Core Module - FIXED: Preset Sync + True Precise Cutting
# Release: 2024-12-13 16:35
# ALL FILES PREFIXED WITH: V002_
# FIXES: 1) Preset directory sync, 2) True precise edge cutting

class CladzFinalFacePosition
  attr_accessor :face, :matrix
  def initialize
    @face = nil
    @matrix = Geom::Transformation.new
  end
end

module BR_CLADZFINAL_V002
  
  # Layout parameters (stored in model units)
  @@length = 0.6      # Default 60cm for realistic cladding
  @@height = 0.3      # Default 30cm for realistic cladding
  @@thickness = 0.02  # Default 2cm thickness
  @@joint_length = 0.005
  @@joint_width = 0.005
  @@row_offset = 0.3
  @@color_name = "CladzFinal-V002"
  
  # V002: Perfect Edge Control
  @@edge_handling = "precise_cut"  # precise_cut, partial, full_only, center
  @@extension_top = 0.0           # Extension beyond bounds (top)
  @@extension_right = 0.0         # Extension beyond bounds (right)
  @@extension_bottom = 0.0        # Extension beyond bounds (bottom)
  @@extension_left = 0.0          # Extension beyond bounds (left)
  @@extension_uniform = 0.0       # Uniform extension (all sides)
  
  # V002: Perfect Centering
  @@layout_alignment = "center"    # center, top_left, custom
  
  # V002 Pattern control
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
    component_name = "CladzFinal_V002_#{(length_su * 1000).to_i}x#{(height_su * 1000).to_i}x#{(thickness_su * 1000).to_i}_#{color_name}"
    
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
          puts "[V002] Warning: Could not add thickness to component: #{e.message}"
        end
      end
    end
    
    puts "[V002] Created component: #{component_name}"
    return component_def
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
  
  # V002: Calculate extended bounds based on extension settings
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
  
end

puts "[V002] Core module loaded: 2024-12-13 16:35 - PRESET SYNC + TRUE PRECISE CUTTING FIXED!"