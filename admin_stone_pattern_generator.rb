# ADMIN STONE PATTERN GENERATOR
# Standalone version using OOB layout logic with Enhanced Burger Generator V4 (1545) controls
# Based on preset: "1- ADMIN STONE PATTERN."

module AdminStonePatternGenerator
  
  VERSION = "1.0"
  
  # Copy of essential geometry tools
  module GeomTools
    def self.getMeanPoint(verticelist)
      xm = 0.0
      ym = 0.0
      zm = 0.0
      
      verticelist.each do |vertex|
        xm += vertex.position[0]
        ym += vertex.position[1]
        zm += vertex.position[2]
      end
      
      if verticelist.size() > 0
        meanPt = Geom::Point3d.new xm/verticelist.size(), ym/verticelist.size(), zm/verticelist.size()
        return meanPt
      end
    end
  end
  
  # Face position class
  class FacePosition
    attr_accessor :face
    attr_accessor :matrix
    def initialize
    end
  end
  
  def self.get_unit_conversion
    unit = Sketchup.active_model.options["UnitsOptions"]["LengthUnit"]
    conversions = [1.0, 12.0, 0.1/2.54, 1.0/2.54, 100.0/2.54]
    return conversions[unit] if unit >= 0 && unit <= 4
    1.0/2.54
  end
  
  # Add a face at specific position (OOB style)
  def self.add_face(posx, posy, lengthx, lengthy, matrix, entities)
    points = []
    points[0] = Geom::Point3d.new(posx, posy, 0)
    points[1] = Geom::Point3d.new(posx + lengthx, posy, 0)
    points[2] = Geom::Point3d.new(posx + lengthx, posy + lengthy, 0)
    points[3] = Geom::Point3d.new(posx, posy + lengthy, 0)
    
    pointsT = []
    pointsT[0] = points[0].transform! matrix
    pointsT[1] = points[1].transform! matrix
    pointsT[2] = points[2].transform! matrix
    pointsT[3] = points[3].transform! matrix
    
    newface = entities.add_face pointsT[0], pointsT[1], pointsT[2], pointsT[3]
    return newface
  end
  
  # Create materials
  def self.create_materials(color_name)
    model = Sketchup.active_model
    materials = model.materials
    
    if materials[color_name]
      return materials[color_name]
    end
    
    # Create new material
    red = 122
    green = 122
    blue = 122
    
    # Parse color if in format "122,250,0"
    splittab = color_name.split(',')
    if splittab.size >= 3
      red = splittab[0].to_i
      green = splittab[1].to_i
      blue = splittab[2].to_i
      color_name = red.to_s + green.to_s + blue.to_s
    end
    
    icolor = Sketchup::Color.new(red, green, blue)
    m = materials.add color_name
    m.color = icolor
    
    return m
  end
  
  # Get next value from array (OOB multi-value logic)
  def self.get_next_value(value_array, index, random_factor)
    result = 0.0
    
    if random_factor == 0.0  # No random, take next value in sequence
      # Reset if at end of array
      index = 0 if index >= value_array.length
      
      result = value_array[index].to_f
      index = index + 1  # For next iteration
    else
      # Random selection with different index than previous
      max = value_array.length
      new_index = index + (rand() * (max - 1) + 1).to_i
      new_index = new_index - max if new_index >= max
      result = value_array[new_index].to_f
      index = new_index
    end
    
    return [result, index]
  end
  
  # Show configuration dialog (Enhanced Burger Generator V4 style)
  def self.show_configuration_dialog
    model = Sketchup.active_model
    selection = model.selection
    
    if selection.empty?
      UI.messagebox("Please select a face to apply the Admin Stone Pattern to!")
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
      UI.messagebox("Please select a face to apply the Admin Stone Pattern to!")
      return
    end
    
    # Get unit name for display
    unit_conversion = get_unit_conversion
    unit_name = case Sketchup.active_model.options["UnitsOptions"]["LengthUnit"]
                when 0 then "inches"
                when 1 then "feet"
                when 2 then "mm"
                when 3 then "cm"
                when 4 then "m"
                else "mm"
                end
    
    # Configuration dialog - Enhanced Burger Generator V4 (1545) style
    prompts = [
      "Layout Position:",
      "Starting Corner:",
      "First Row Height:",
      "Thickness (#{unit_name}):",
      "Joint Length (#{unit_name}):",
      "Joint Width (#{unit_name}):",
      "Material Name:"
    ]
    
    defaults = [
      "Above Face",
      "Bottom-Left",
      "450",  # 0.45m from preset
      "30",   # 0.03m from preset
      "3",    # 0.003m from preset
      "3",    # 0.003m from preset
      "AdminStone"
    ]
    
    list = [
      "Above Face|Below Face|On Face",
      "Bottom-Left|Bottom-Right|Top-Left|Top-Right",
      "450|300|150",  # Heights from preset: 0.45, 0.3, 0.15
      "",
      "",
      "",
      ""
    ]
    
    input = UI.inputbox(prompts, defaults, list, "🏗️ Admin Stone Pattern Generator V#{VERSION}")
    
    return unless input
    
    # Parse inputs
    layout_position = input[0]
    starting_corner = input[1]
    first_row_height = input[2].to_i
    thickness = input[3].to_f
    joint_length = input[4].to_f
    joint_width = input[5].to_f
    material_name = input[6]
    
    # Generate directly (no confirmation dialog)
    generate_stone_pattern_with_config(face, layout_position, starting_corner, first_row_height, thickness, joint_length, joint_width, material_name, unit_conversion)
  end
  
  # Generate pattern with configuration
  def self.generate_stone_pattern_with_config(face, layout_position, starting_corner, first_row_height, thickness, joint_length, joint_width, material_name, unit_conversion)
    model = Sketchup.active_model
    
    model.start_operation("Admin Stone Pattern Generator V#{VERSION}", true)
    
    begin
      # Create face position object
      face_position = FacePosition.new
      face_position.face = face
      face_position.matrix = Geom::Transformation.new
      
      # ADMIN STONE PATTERN PRESET VALUES (from 1- ADMIN STONE PATTERN.)
      # Convert from meters (preset unit=4) to current units
      preset_unit_conversion = 100.0/2.54  # Preset is in meters
      current_unit_conversion = unit_conversion
      conversion_factor = preset_unit_conversion / current_unit_conversion
      
      # Length pattern: 0.8;0.9;1.0;1.1;1.2 meters
      length_values_m = [0.8, 0.9, 1.0, 1.1, 1.2]
      length_values = length_values_m.map { |v| v * conversion_factor }
      
      # Height pattern: 0.45;0.3;0.15 meters  
      height_values_m = [0.45, 0.3, 0.15]
      height_values = height_values_m.map { |v| v * conversion_factor }
      
      # Find starting index based on first row height
      first_row_height_m = first_row_height / 1000.0  # Convert mm to meters for comparison
      start_index = height_values_m.index(first_row_height_m) || 0
      
      # Create height pattern starting from chosen height
      height_pattern = []
      3.times do |i|
        height_pattern << height_values[(start_index + i) % height_values.length]
      end
      
      # Random factors from preset
      length_random = 1.0  # @@f_randomlongueurBardage;1;
      height_random = 0.0  # @@f_randomhauteurBardage;0;
      
      thickness_su = thickness * unit_conversion
      joint_length_su = joint_length * unit_conversion
      joint_width_su = joint_width * unit_conversion
      
      # Generate the layout
      result_group = generate_stone_layout(
        face_position, 
        layout_position, 
        starting_corner, 
        length_values,
        height_pattern, 
        length_random,
        height_random,
        thickness_su, 
        joint_length_su, 
        joint_width_su, 
        material_name, 
        unit_conversion
      )
      
      if result_group
        model.commit_operation
        puts "ADMIN STONE PATTERN GENERATOR V#{VERSION}: Pattern generation complete"
      else
        model.abort_operation
        puts "ADMIN STONE PATTERN GENERATOR V#{VERSION}: Error generating pattern"
      end
      
    rescue => e
      puts "ADMIN STONE PATTERN GENERATOR V#{VERSION}: Error: #{e.message}"
      model.abort_operation
    end
  end
  
  # Calculate starting position and generation direction
  def self.calculate_starting_config(starting_corner, face_width, face_height)
    case starting_corner
    when "Bottom-Left"
      return { offset: [0.0, 0.0], x_dir: 1, y_dir: 1 }
    when "Bottom-Right"
      return { offset: [face_width, 0.0], x_dir: -1, y_dir: 1 }
    when "Top-Left"
      return { offset: [0.0, face_height], x_dir: 1, y_dir: -1 }
    when "Top-Right"
      return { offset: [face_width, face_height], x_dir: -1, y_dir: -1 }
    else
      return { offset: [0.0, 0.0], x_dir: 1, y_dir: 1 }  # Default to bottom-left
    end
  end
  
  # Generate stone layout using OOB logic with Enhanced Burger controls
  def self.generate_stone_layout(face_position, layout_position, starting_corner, length_values, height_pattern, length_random, height_random, thickness, joint_length, joint_width, material_name, unit_conversion)
    face = face_position.face
    
    # Get face properties
    normal = face.normal
    normal.normalize!
    
    # Create main group
    main_group = face.parent.entities.add_group
    main_group.name = "Admin-Stone-Pattern-V#{VERSION}"
    
    # Get face geometry
    vertices = face.vertices
    mean_point = GeomTools.getMeanPoint(vertices)
    
    # Always use world coordinate system for horizontal rows
    vect_x = Geom::Vector3d.new(1, 0, 0)  # Always X direction (horizontal)
    vect_y = Geom::Vector3d.new(0, 1, 0)  # Always Y direction (vertical)
    vect_z = normal
    
    # Handle layout position
    if layout_position == "On Face"
      offset_vector = Geom::Vector3d.new(normal.x * 0.001, normal.y * 0.001, normal.z * 0.001)
      vect_z = offset_vector
    elsif layout_position == "Below Face"
      vect_z = normal.reverse
    end
    
    # Calculate face bounds in world coordinate system
    min_x = nil
    max_x = nil
    min_y = nil
    max_y = nil
    
    vertices.each do |vertex|
      pos = vertex.position
      
      min_x = pos.x if min_x.nil? || pos.x < min_x
      max_x = pos.x if max_x.nil? || pos.x > max_x
      min_y = pos.y if min_y.nil? || pos.y < min_y
      max_y = pos.y if max_y.nil? || pos.y > max_y
    end
    
    # Calculate dimensions
    face_width = max_x - min_x
    face_height = max_y - min_y
    
    # Get starting configuration
    start_config = calculate_starting_config(starting_corner, face_width, face_height)
    start_x = start_config[:offset][0]
    start_y = start_config[:offset][1]
    x_direction = start_config[:x_dir]
    y_direction = start_config[:y_dir]
    
    # Get unit name for logging
    unit_name = case Sketchup.active_model.options["UnitsOptions"]["LengthUnit"]
                when 0 then "inches"
                when 1 then "feet"
                when 2 then "mm"
                when 3 then "cm"
                when 4 then "m"
                else "mm"
                end
    
    # Log configuration
    puts "🏗️ ADMIN STONE PATTERN GENERATOR V#{VERSION} - CONFIGURATION:"
    puts "   Layout Position: #{layout_position}"
    puts "   Starting Corner: #{starting_corner}"
    puts "   Thickness: #{(thickness/unit_conversion).round(1)} #{unit_name}"
    puts "   Joint Length: #{(joint_length/unit_conversion).round(1)} #{unit_name}"
    puts "   Joint Width: #{(joint_width/unit_conversion).round(1)} #{unit_name}"
    puts "   Material: #{material_name}"
    puts "   Generation Direction: X=#{x_direction > 0 ? 'Right' : 'Left'}, Y=#{y_direction > 0 ? 'Up' : 'Down'}"
    
    # Create transformation matrix
    corner_point = Geom::Point3d.new(min_x + start_x, min_y + start_y, mean_point.z)
    mat_corner = Geom::Transformation.new(vect_x, vect_y, vect_z, corner_point)
    
    # Create material
    material = create_materials(material_name)
    
    # Generate pattern using OOB multi-value logic
    pos_x = 0.0
    pos_y = 0.0
    height_index = 0
    length_index = 0
    
    created_faces = []
    
    # Log the patterns
    length_pattern_mm = length_values.map { |v| (v/unit_conversion).round(0) }
    height_pattern_mm = height_pattern.map { |h| (h/unit_conversion).round(0) }
    puts "   Length Pattern: #{length_pattern_mm.join(';')} mm (random: #{length_random})"
    puts "   Height Pattern: #{height_pattern_mm.join(';')} mm (starting with #{height_pattern_mm[0]}mm)"
    
    # Generate rows (Y direction) - OOB style
    while (y_direction > 0 ? pos_y < face_height : pos_y > -face_height)
      
      # Get next height value using OOB logic
      result = get_next_value(height_pattern, height_index, height_random)
      current_height = result[0]
      height_index = result[1]
      
      # Check bounds based on direction
      if y_direction > 0
        if (pos_y + current_height) > face_height
          current_height = face_height - pos_y
          if current_height < (10.0 * unit_conversion)
            break
          end
        end
      else
        if (pos_y - current_height) < -face_height
          current_height = face_height + pos_y
          if current_height < (10.0 * unit_conversion)
            break
          end
        end
      end
      
      # Generate elements in current row (X direction)
      row_pos_x = 0.0
      row_length_index = length_index  # Start each row with current length index
      
      while (x_direction > 0 ? row_pos_x < face_width : row_pos_x > -face_width)
        
        # Get next length value using OOB logic
        result = get_next_value(length_values, row_length_index, length_random)
        current_length = result[0]
        row_length_index = result[1]
        
        # Check bounds based on direction
        if x_direction > 0
          if (row_pos_x + current_length) > face_width
            current_length = face_width - row_pos_x
            if current_length < (10.0 * unit_conversion)
              break
            end
          end
        else
          if (row_pos_x - current_length) < -face_width
            current_length = face_width + row_pos_x
            if current_length < (10.0 * unit_conversion)
              break
            end
          end
        end
        
        # Calculate element position based on direction
        element_x = x_direction > 0 ? row_pos_x : row_pos_x - current_length
        element_y = y_direction > 0 ? pos_y : pos_y - current_height
        
        # Create face element
        new_face = add_face(element_x, element_y, current_length, current_height, mat_corner, main_group.entities)
        
        if new_face
          new_face.material = material
          new_face.back_material = material
          created_faces << new_face
          
          # Add thickness
          if thickness > 0.001
            begin
              new_face.pushpull(thickness)
            rescue => e
              # Silent error handling
            end
          end
        end
        
        row_pos_x += (current_length + joint_length) * x_direction
        
        # Stop if we've reached the boundary
        if (x_direction > 0 && row_pos_x >= face_width) || (x_direction < 0 && row_pos_x <= -face_width)
          break
        end
      end
      
      # Update length index for next row (creates staggered pattern)
      length_index = row_length_index
      
      pos_y += (current_height + joint_width) * y_direction
      
      # Stop if we've reached the boundary
      if (y_direction > 0 && pos_y >= face_height) || (y_direction < 0 && pos_y <= -face_height)
        break
      end
    end
    
    puts "ADMIN STONE PATTERN GENERATOR V#{VERSION}: Generated #{created_faces.length} stone elements"
    return main_group
  end
  
end

# Add menu item
unless file_loaded?(__FILE__)
  extensions_menu = UI.menu("Extensions")
  extensions_menu.add_item("🏗️ Admin Stone Pattern Generator V#{AdminStonePatternGenerator::VERSION}") { AdminStonePatternGenerator.show_configuration_dialog }
  file_loaded(__FILE__)
end

puts "🏗️ ADMIN STONE PATTERN GENERATOR LOADED - Version: #{AdminStonePatternGenerator::VERSION}"
puts "   Based on: 1- ADMIN STONE PATTERN. preset"
puts "   Controls: Enhanced Burger Generator V4 (1545) style"
puts "   Lengths: 800;900;1000;1100;1200 mm (random)"
puts "   Heights: 450;300;150 mm (sequential, controllable start)"