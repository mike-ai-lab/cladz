# LOAD CladzFinal V8 ULTIMATE with PRECISION CUTTING FIX
# This applies the precision cutting fix and loads the extension

puts "Applying PRECISION CUTTING FIX to V8 Ultimate..."

# First, load the existing core
load File.join(File.dirname(__FILE__), '..', 'cladzfinal', 'cladzfinal_core_v8_ultimate.rb')

# Now override the create_layout method with precision cutting
module BR_CLADZFINAL
  
  # Override create_layout with TRUE PRECISION CUTTING
  def self.create_layout_with_precision(face_position, redo_mode = 0, options = {})
    return 0 unless face_position && face_position.face
    
    is_preview = options[:preview] || false
    
    begin
      model = Sketchup.active_model
      
      if is_preview
        puts "[CladzFinal] Creating PRECISION CUTTING preview..."
        remove_preview
      else
        model.start_operation("CladzFinal V8 PRECISION Layout", true)
        puts "[CladzFinal] Creating PRECISION CUTTING permanent layout..."
        remove_preview
      end
      
      # Get unit conversion
      unit_conversion = get_unit_conversion
      unit_name = get_unit_name
      
      # Convert to SketchUp units
      length_su = @@length * unit_conversion
      height_su = @@height * unit_conversion
      thickness_su = @@thickness * unit_conversion
      joint_length_su = @@joint_length * unit_conversion
      joint_width_su = @@joint_width * unit_conversion
      
      face = face_position.face
      original_bounds = face.bounds
      extended_bounds = calculate_extended_bounds(original_bounds, unit_conversion)
      
      # Determine cutting bounds
      cutting_bounds = if @@extension_uniform == 0.0 && @@extension_top == 0.0 && 
                          @@extension_right == 0.0 && @@extension_bottom == 0.0 && @@extension_left == 0.0
                         original_bounds
                       else
                         extended_bounds
                       end
      
      # Calculate layout area with extra elements for trimming
      layout_width = cutting_bounds.max.x - cutting_bounds.min.x
      layout_height = cutting_bounds.max.y - cutting_bounds.min.y
      
      # Calculate number of elements (with extra for edge trimming)
      elements_x = ((layout_width + joint_length_su) / (length_su + joint_length_su)).ceil + 2
      elements_y = ((layout_height + joint_width_su) / (height_su + joint_width_su)).ceil + 2
      
      # Calculate centered start position
      total_layout_width = elements_x * length_su + (elements_x - 1) * joint_length_su
      total_layout_height = elements_y * height_su + (elements_y - 1) * joint_width_su
      
      start_x = cutting_bounds.min.x - (total_layout_width - layout_width) / 2.0
      start_y = cutting_bounds.min.y - (total_layout_height - layout_height) / 2.0
      
      # Create materials
      materials = create_materials(@@color_name)
      base_material = materials.first
      
      # Create main group
      if is_preview
        main_group = model.entities.add_group
        main_group.name = "CladzFinal PRECISION CUTTING Preview"
        @@preview_group = main_group
      else
        main_group = model.entities.add_group
        main_group.name = "CladzFinal PRECISION CUTTING Layout"
      end
      
      # Generate layout with TRUE PRECISION CUTTING
      element_count = 0
      trimmed_count = 0
      
      pos_y = start_y
      
      for row in 0...elements_y
        # Calculate pattern offset
        pattern_offset = case @@pattern_type
        when "running_bond"
          (row % 2) * (length_su + joint_length_su) * 0.5
        when "stack_bond"
          0.0
        else
          (row % 2) * (length_su + joint_length_su) * 0.5
        end
        
        pos_x = start_x + pattern_offset
        
        for col in 0...elements_x
          element_right = pos_x + length_su
          element_top = pos_y + height_su
          
          # Calculate intersection with cutting bounds - TRUE PRECISION CUTTING
          intersect_left = [pos_x, cutting_bounds.min.x].max
          intersect_right = [element_right, cutting_bounds.max.x].min
          intersect_bottom = [pos_y, cutting_bounds.min.y].max
          intersect_top = [element_top, cutting_bounds.max.y].min
          
          # Create trimmed element if there's overlap
          if intersect_left < intersect_right && intersect_bottom < intersect_top
            trimmed_width = intersect_right - intersect_left
            trimmed_height = intersect_top - intersect_bottom
            
            # Only create if meaningful size
            if trimmed_width > 0.001 && trimmed_height > 0.001
              # Create trimmed face - THIS IS TRUE PRECISION CUTTING!
              points = [
                Geom::Point3d.new(intersect_left, intersect_bottom, 0),
                Geom::Point3d.new(intersect_right, intersect_bottom, 0),
                Geom::Point3d.new(intersect_right, intersect_top, 0),
                Geom::Point3d.new(intersect_left, intersect_top, 0)
              ]
              
              begin
                face = main_group.entities.add_face(points)
                if face
                  face.material = base_material
                  face.back_material = base_material
                  
                  # Add thickness
                  if thickness_su != 0
                    begin
                      face.pushpull(-thickness_su.abs)
                    rescue => e
                      puts "[CladzFinal] Warning: Could not add thickness: #{e.message}"
                    end
                  end
                  
                  element_count += 1
                  
                  # Check if element was trimmed
                  if trimmed_width < length_su - 0.001 || trimmed_height < height_su - 0.001
                    trimmed_count += 1
                  end
                end
              rescue => e
                puts "[CladzFinal] Warning: Could not create element: #{e.message}"
              end
            end
          end
          
          pos_x += length_su + joint_length_su
        end
        
        pos_y += height_su + joint_width_su
      end
      
      if !is_preview
        model.commit_operation
        UI.messagebox("PRECISION CUTTING Layout completed!\n\n#{element_count} elements created\n#{trimmed_count} elements precisely trimmed at boundaries\n\nPattern: #{@@pattern_type.gsub('_', ' ').capitalize}")
      end
      
      puts "[CladzFinal] PRECISION CUTTING: #{element_count} elements (#{trimmed_count} trimmed)"
      return 1
      
    rescue => e
      puts "[CladzFinal] Error in precision cutting: #{e.message}"
      if !is_preview
        model.abort_operation if model
      end
      return 0
    end
  end
  
  # Override the original create_layout method
  alias_method :create_layout_original, :create_layout
  alias_method :create_layout, :create_layout_with_precision
  
end

# Load the loader
load File.join(File.dirname(__FILE__), '..', 'cladzfinal', 'cladzfinal_loader_v8_ultimate.rb')

puts "✅ PRECISION CUTTING FIX applied and loaded!"
puts "   → Check Extensions menu for 'CladzFinal V8 ULTIMATE'"
puts "   → Now with TRUE precision cutting that trims elements at boundaries"