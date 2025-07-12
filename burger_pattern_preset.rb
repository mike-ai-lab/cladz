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
    
    # Set up the burger pattern parameters
    # IMPORTANT: We need to create this as ROWS, not columns
    
    # Your pattern analysis:
    # Row 1 (Bottom): Height 0.3m, 3 pieces of 0.6m each
    # Row 2 (Patty):  Height 0.8m, 6 pieces of 0.3m each  
    # Row 3 (Cheese): Height 0.3m, 3 pieces of 0.6m each
    # Row 4 (Top):    Height 0.1m, 3 pieces of 0.6m each
    
    # For the multi-value system to work, we need to think differently:
    # Heights cycle through: 0.3, 0.8, 0.3, 0.1 (then repeat)
    # Lengths need to match the row pattern
    
    # Set burger pattern parameters
    BR_CLADZFINAL_V9_STANDALONE.class_variable_set(:@@height, "0.3;0.8;0.3;0.1")  # 4 different heights
    BR_CLADZFINAL_V9_STANDALONE.class_variable_set(:@@length, "0.6;0.3")  # Will cycle between 0.6 and 0.3
    BR_CLADZFINAL_V9_STANDALONE.class_variable_set(:@@thickness, 0.05)  # 5cm thickness for visibility
    BR_CLADZFINAL_V9_STANDALONE.class_variable_set(:@@joint_length, 0.01)  # 1cm joint
    BR_CLADZFINAL_V9_STANDALONE.class_variable_set(:@@joint_width, 0.01)   # 1cm joint
    BR_CLADZFINAL_V9_STANDALONE.class_variable_set(:@@color_name, "Burger-Pattern")
    BR_CLADZFINAL_V9_STANDALONE.class_variable_set(:@@pattern_type, "stack_bond")  # No offset for clean layers
    
    puts "Burger Pattern Parameters Set:"
    puts "  Heights: 0.3;0.8;0.3;0.1 (Bottom Bun, Patty, Cheese, Top Bun)"
    puts "  Lengths: 0.6;0.3 (Will cycle to create the pattern)"
    puts "  Thickness: 0.05m (5cm for visibility)"
    
    # Ask for preview or commit
    result = UI.messagebox(
      "🍔 BURGER PATTERN READY 🍔\n\n" +
      "Row 1 (Bottom): 0.3m high, 0.6m pieces\n" +
      "Row 2 (Patty):  0.8m high, 0.3m pieces\n" +
      "Row 3 (Cheese): 0.3m high, 0.6m pieces\n" +
      "Row 4 (Top):    0.1m high, 0.6m pieces\n\n" +
      "Pattern will repeat vertically.\n\n" +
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
    
    # Default to your exact burger pattern
    defaults = [
      "0.3;0.8;0.3;0.1",  # Your exact heights
      "0.6;0.3",          # Will cycle to create your pattern
      "0.05",             # 5cm thickness
      "0.01",             # 1cm joints
      "Burger-Layers"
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