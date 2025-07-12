# BULLETPROOF V9 - NO GROUP DELETION ISSUES
# This version creates elements directly in model without groups to avoid deletion

module BULLETPROOF_V9
  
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
  
  def self.parse_multi_values(value_string)
    if value_string.is_a?(String) && value_string.include?(';')
      value_string.split(';').map { |v| v.strip.to_f }.reject { |v| v <= 0 }
    else
      [value_string.to_f].reject { |v| v <= 0 }
    end
  end
  
  def self.get_cycling_value(values_array, index)
    return 600 if values_array.empty?
    values_array[index % values_array.size]
  end
  
  def self.create_burger_layout
    model = Sketchup.active_model
    selection = model.selection
    
    if selection.empty?
      UI.messagebox("Select a face first!")
      return
    end
    
    face = nil
    selection.each do |entity|
      if entity.is_a?(Sketchup::Face)
        face = entity
        break
      end
    end
    
    unless face
      UI.messagebox("Select a face first!")
      return
    end
    
    # Get unit info
    unit_conversion = get_unit_conversion
    unit_name = get_unit_name
    
    # Get input
    prompts = ["Lengths (;-separated):", "Heights (;-separated):", "Thickness:"]
    
    case unit_name
    when "mm"
      defaults = ["600;300", "300;800;300;100", "50"]
    when "cm"
      defaults = ["60;30", "30;80;30;10", "5"]
    when "m"
      defaults = ["0.6;0.3", "0.3;0.8;0.3;0.1", "0.05"]
    else
      defaults = ["600;300", "300;800;300;100", "50"]
    end
    
    input = UI.inputbox(prompts, defaults, ["", "", ""], "Bulletproof Burger Pattern (#{unit_name})")
    return unless input
    
    # Parse values
    length_values = parse_multi_values(input[0])
    height_values = parse_multi_values(input[1])
    thickness = input[2].to_f
    
    puts "BULLETPROOF: Lengths=#{length_values}, Heights=#{height_values}, Thickness=#{thickness}"
    
    # Convert to SU units
    thickness_su = thickness * unit_conversion
    joint_su = 10 * unit_conversion  # 10mm joints
    
    # Get face bounds
    bounds = face.bounds
    min_x = bounds.min.x
    min_y = bounds.min.y
    max_x = bounds.max.x
    max_y = bounds.max.y
    
    puts "BULLETPROOF: Face bounds: #{((max_x-min_x)/unit_conversion).round(1)} × #{((max_y-min_y)/unit_conversion).round(1)} #{unit_name}"
    
    # Create material
    materials = model.materials
    material = materials["BurgerPattern"] || materials.add("BurgerPattern")
    material.color = Sketchup::Color.new(200, 150, 100)
    
    # Start operation
    model.start_operation("Bulletproof Burger Pattern", true)
    
    begin
      element_count = 0
      pos_y = min_y
      row_index = 0
      max_elements = 50  # SMALL LIMIT FOR TESTING
      
      puts "BULLETPROOF: Starting generation..."
      
      while pos_y < max_y && element_count < max_elements
        # Get height for this row
        current_height = get_cycling_value(height_values, row_index)
        current_height_su = current_height * unit_conversion
        
        puts "BULLETPROOF: Row #{row_index}: height=#{current_height}#{unit_name}"
        
        pos_x = min_x
        col_index = 0
        
        while pos_x < max_x && element_count < max_elements
          # Get length for this column
          current_length = get_cycling_value(length_values, col_index)
          current_length_su = current_length * unit_conversion
          
          # CREATE ELEMENT DIRECTLY IN MODEL (NO GROUPS!)
          points = [
            Geom::Point3d.new(pos_x, pos_y, 0),
            Geom::Point3d.new(pos_x + current_length_su, pos_y, 0),
            Geom::Point3d.new(pos_x + current_length_su, pos_y + current_height_su, 0),
            Geom::Point3d.new(pos_x, pos_y + current_height_su, 0)
          ]
          
          # Add face directly to model
          new_face = model.entities.add_face(points)
          
          if new_face
            new_face.material = material
            new_face.back_material = material
            
            # Add thickness
            if thickness_su > 0
              begin
                new_face.pushpull(thickness_su)
              rescue => e
                puts "BULLETPROOF: Could not add thickness: #{e.message}"
              end
            end
            
            element_count += 1
            puts "BULLETPROOF: Created element #{element_count}: #{current_length}×#{current_height}#{unit_name}"
          end
          
          pos_x += current_length_su + joint_su
          col_index += 1
        end
        
        pos_y += current_height_su + joint_su
        row_index += 1
      end
      
      model.commit_operation
      
      puts "BULLETPROOF: SUCCESS! Created #{element_count} elements"
      UI.messagebox("BULLETPROOF SUCCESS!\n\n#{element_count} burger pattern elements created\nNo group deletion issues!")
      
    rescue => e
      puts "BULLETPROOF: Error: #{e.message}"
      model.abort_operation
      UI.messagebox("Error: #{e.message}")
    end
  end
  
end

# Add menu
unless file_loaded?(__FILE__)
  extensions_menu = UI.menu("Extensions")
  extensions_menu.add_item("🍔 BULLETPROOF Burger Pattern") { BULLETPROOF_V9.create_burger_layout }
  file_loaded(__FILE__)
  puts "BULLETPROOF V9: Menu added - NO GROUP ISSUES!"
end

puts "BULLETPROOF V9: Loaded - Creates elements directly, no group deletion!"