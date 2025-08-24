# BURGER PATTERN PRESET CREATOR
# Creates the specific layered pattern you described

# Load the standalone V9 first
load File.join(__dir__, 'standalone_v9_precision.rb')

module BurgerPatternPreset
  
  def self.create_burger_pattern
    puts "=== CREATING BURGER PATTERN ==="
    
    model = Sketchup.active_model
    selection = model.selection
    
    if selection.empty?
      UI.messagebox("Please select a face to apply the Burger Pattern to.")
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
      UI.messagebox("Please select a face to apply the Burger Pattern to.")
      return
    end
    
    # Create face position object
    face_position = CladzFinalV9FacePosition.new
    face_position.face = face
    face_position.matrix = Geom::Transformation.new
    
    # Set up the REVISED burger pattern parameters
    # NEW LOGIC: Patty pieces remain exactly 300mm, spacer added to bun pieces
    
    # REVISED Pattern Structure:
    # Bun (above) - covers 2x300mm patties + spacer distance
    # Spacer
    # Patty (exactly 300mm)
    # Patty (exactly 300mm) 
    # Spacer
    # Bun (below) - covers 2x300mm patties + spacer distance
    
    # Calculate bun length to avoid decimals
    # Two 300mm patties = 600mm
    # To avoid decimals like 600.3mm, use 610mm bun pieces (adds 10mm total spacer)
    # This gives clean whole numbers: 610mm bun, 300mm patties
    
    spacer_distance = 10.0  # 10mm total spacer (adjustable to avoid decimals)
    patty_length = 300.0    # Exactly 300mm (non-negotiable)
    bun_length = (2 * patty_length) + spacer_distance  # 610mm to cover patties + spacer
    
    # Set burger pattern parameters with revised logic
    BR_CLADZFINAL_V9_STANDALONE.class_variable_set(:@@height, "0.3;0.8;0.3;0.1")  # Heights unchanged
    BR_CLADZFINAL_V9_STANDALONE.class_variable_set(:@@length, "#{bun_length/1000.0};#{patty_length/1000.0}")  # Bun: 0.61m, Patty: 0.3m
    BR_CLADZFINAL_V9_STANDALONE.class_variable_set(:@@thickness, 0.05)  # 5cm thickness for visibility
    BR_CLADZFINAL_V9_STANDALONE.class_variable_set(:@@joint_length, 0.01)  # 1cm joint
    BR_CLADZFINAL_V9_STANDALONE.class_variable_set(:@@joint_width, 0.01)   # 1cm joint
    BR_CLADZFINAL_V9_STANDALONE.class_variable_set(:@@color_name, "Burger-Pattern-Revised")
    BR_CLADZFINAL_V9_STANDALONE.class_variable_set(:@@pattern_type, "stack_bond")  # No offset for clean layers
    
    puts "REVISED Burger Pattern Parameters Set:"
    puts "  Heights: 0.3;0.8;0.3;0.1 (Bottom Bun, Patty, Cheese, Top Bun)"
    puts "  Lengths: #{bun_length}mm bun pieces, #{patty_length}mm patty pieces"
    puts "  Spacer Distance: #{spacer_distance}mm (added to bun length)"
    puts "  Thickness: 0.05m (5cm for visibility)"
    puts "  PATTY PIECES REMAIN EXACTLY 300MM - NO SUBTRACTION!"
    
    # Ask for preview or commit
    result = UI.messagebox(
      "🍔 REVISED BURGER PATTERN READY 🍔\n\n" +
      "NEW LOGIC - Patty pieces remain exactly 300mm:\n\n" +
      "Row 1 (Bottom Bun): 0.3m high, #{bun_length}mm pieces\n" +
      "Row 2 (Patty):      0.8m high, #{patty_length}mm pieces (EXACT)\n" +
      "Row 3 (Cheese Bun): 0.3m high, #{bun_length}mm pieces\n" +
      "Row 4 (Top Bun):    0.1m high, #{bun_length}mm pieces\n\n" +
      "✅ Patty pieces: Exactly #{patty_length}mm (no subtraction)\n" +
      "✅ Bun pieces: #{bun_length}mm (covers 2×#{patty_length}mm + #{spacer_distance}mm spacer)\n" +
      "✅ All dimensions are whole numbers\n\n" +
      "Choose action:",
      MB_YESNOCANCEL,
      "Preview | Commit | Cancel"
    )
    
    case result
    when 6  # Yes - Preview
      BR_CLADZFINAL_V9_STANDALONE.create_layout(face_position, 0, { preview: true })
      puts "🍔 Burger Pattern Preview Created!"
    when 7  # No - Commit
      BR_CLADZFINAL_V9_STANDALONE.create_layout(face_position, 0, { preview: false })
      puts "🍔 Burger Pattern Committed!"
    else
      puts "🍔 Burger Pattern Cancelled"
    end
  end
  
  def self.create_custom_burger_pattern
    puts "=== CREATING CUSTOM BURGER PATTERN ==="
    
    model = Sketchup.active_model
    selection = model.selection
    
    if selection.empty?
      UI.messagebox("Please select a face to apply the Custom Burger Pattern to.")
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
      UI.messagebox("Please select a face to apply the Custom Burger Pattern to.")
      return
    end
    
    # Create face position object
    face_position = CladzFinalV9FacePosition.new
    face_position.face = face
    face_position.matrix = Geom::Transformation.new
    
    # Get current unit
    unit_name = BR_CLADZFINAL_V9_STANDALONE.get_unit_name
    
    # Custom input for your exact pattern
    prompts = [
      "Row Heights (semicolon-separated):",
      "Piece Lengths (semicolon-separated):",
      "Thickness:",
      "Joint Size:",
      "Material Name:"
    ]
    
    # Default to REVISED burger pattern with exact 300mm patties
    spacer_distance = 10.0  # 10mm spacer
    patty_length = 300.0    # Exactly 300mm
    bun_length = (2 * patty_length) + spacer_distance  # 610mm
    
    defaults = [
      "0.3;0.8;0.3;0.1",  # Heights unchanged
      "#{bun_length/1000.0};#{patty_length/1000.0}",  # 0.61m bun, 0.3m patty (EXACT)
      "0.05",             # 5cm thickness
      "0.01",             # 1cm joints
      "Burger-Revised"
    ]
    
    list = ["", "", "", "", ""]
    
    input = UI.inputbox(prompts, defaults, list, "🍔 Custom Burger Pattern (#{unit_name})")
    
    if input
      # Set the parameters
      BR_CLADZFINAL_V9_STANDALONE.class_variable_set(:@@height, input[0].to_s)
      BR_CLADZFINAL_V9_STANDALONE.class_variable_set(:@@length, input[1].to_s)
      BR_CLADZFINAL_V9_STANDALONE.class_variable_set(:@@thickness, input[2].to_f)
      BR_CLADZFINAL_V9_STANDALONE.class_variable_set(:@@joint_length, input[3].to_f)
      BR_CLADZFINAL_V9_STANDALONE.class_variable_set(:@@joint_width, input[3].to_f)
      BR_CLADZFINAL_V9_STANDALONE.class_variable_set(:@@color_name, input[4].to_s)
      BR_CLADZFINAL_V9_STANDALONE.class_variable_set(:@@pattern_type, "stack_bond")  # Clean layers
      
      puts "Custom Burger Pattern Parameters:"
      puts "  Heights: #{input[0]}"
      puts "  Lengths: #{input[1]}"
      puts "  Thickness: #{input[2]} #{unit_name}"
      
      # Ask for preview or commit
      result = UI.messagebox(
        "🍔 CUSTOM BURGER PATTERN 🍔\n\n" +
        "Heights: #{input[0]}\n" +
        "Lengths: #{input[1]}\n" +
        "Thickness: #{input[2]} #{unit_name}\n\n" +
        "This will create layered rows with cycling heights and lengths.\n\n" +
        "Choose action:",
        MB_YESNOCANCEL,
        "Preview | Commit | Cancel"
      )
      
      case result
      when 6  # Yes - Preview
        BR_CLADZFINAL_V9_STANDALONE.create_layout(face_position, 0, { preview: true })
        puts "🍔 Custom Burger Pattern Preview Created!"
      when 7  # No - Commit
        BR_CLADZFINAL_V9_STANDALONE.create_layout(face_position, 0, { preview: false })
        puts "🍔 Custom Burger Pattern Committed!"
      else
        puts "🍔 Custom Burger Pattern Cancelled"
      end
    end
  end
  
end

# Add menu items for burger patterns
unless file_loaded?(__FILE__)
  extensions_menu = UI.menu("Extensions")
  
  # Add separator
  extensions_menu.add_separator
  
  # Add burger pattern options
  extensions_menu.add_item("🍔 Burger Pattern (Preset)") { BurgerPatternPreset.create_burger_pattern }
  extensions_menu.add_item("🍔 Custom Burger Pattern") { BurgerPatternPreset.create_custom_burger_pattern }
  
  file_loaded(__FILE__)
  puts "🍔 Burger Pattern presets added to menu!"
end

puts "🍔 Burger Pattern module loaded - Ready to create layered patterns!"