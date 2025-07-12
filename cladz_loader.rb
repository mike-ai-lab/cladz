# Cladz Loader - RESTORED STABLE VERSION
# This integrates the working simple version with the full Cladz extension

puts "=== LOADING CLADZ STABLE VERSION ==="

# Force reload core module to clear any cached versions
load File.join(__dir__, 'cladz_core.rb')

# Enhanced Cladz Menu Module with working functionality
module CladzMenuModule

  def self.execute
    # Get current selection
    model = Sketchup.active_model
    selection = model.selection
    
    if selection.empty?
      UI.messagebox("Please select a face to apply the Cladz layout to.")
      return
    end
    
    # Find first face in selection
    face = nil
    matrix = Geom::Transformation.new
    
    selection.each do |entity|
      if entity.is_a?(Sketchup::Face)
        face = entity
        break
      end
    end
    
    unless face
      UI.messagebox("Please select a face to apply the Cladz layout to.")
      return
    end
    
    # Create face position object
    face_position = CladzFacePosition.new
    face_position.face = face
    face_position.matrix = matrix
    
    # Try to display full dialog, fallback to simple input if dialog fails
    begin
      BR_CLAZ.display_dialog(face_position, 0)
    rescue => e
      puts "[Cladz] Dialog failed, using simple input: #{e.message}"
      execute_simple_input(face_position)
    end
  end
  
  def self.execute_simple_input(face_position)
    # Fallback simple input dialog
    unit_conversion = BR_CLAZ.get_unit_conversion
    unit_name = BR_CLAZ.get_unit_name
    
    prompts = [
      "Length (#{unit_name}):",
      "Height (#{unit_name}):",
      "Thickness (#{unit_name}):",
      "Joint Length (#{unit_name}):",
      "Joint Width (#{unit_name}):",
      "Row Offset (#{unit_name}):",
      "Material Name:"
    ]
    
    defaults = [
      BR_CLAZ.class_variable_get(:@@f_longueurBardage).to_s,
      BR_CLAZ.class_variable_get(:@@f_hauteurBardage).to_s,
      BR_CLAZ.class_variable_get(:@@f_epaisseurBardage).to_s,
      BR_CLAZ.class_variable_get(:@@f_jointLongueur).to_s,
      BR_CLAZ.class_variable_get(:@@f_jointLargeur).to_s,
      BR_CLAZ.class_variable_get(:@@f_decalageRangees).to_s,
      BR_CLAZ.class_variable_get(:@@s_colorname)
    ]
    
    input = UI.inputbox(prompts, defaults, "Cladz Layout Parameters")
    return unless input
    
    # Update BR_CLAZ variables
    BR_CLAZ.class_variable_set(:@@f_longueurBardage, input[0].to_f)
    BR_CLAZ.class_variable_set(:@@f_hauteurBardage, input[1].to_f)
    BR_CLAZ.class_variable_set(:@@f_epaisseurBardage, input[2].to_f)
    BR_CLAZ.class_variable_set(:@@f_jointLongueur, input[3].to_f)
    BR_CLAZ.class_variable_set(:@@f_jointLargeur, input[4].to_f)
    BR_CLAZ.class_variable_set(:@@f_decalageRangees, input[5].to_f)
    BR_CLAZ.class_variable_set(:@@s_colorname, input[6].to_s)
    
    # Create layout using BR_CLAZ
    result = BR_CLAZ.create_layout(face_position, 0, {})
    
    if result == 0
      UI.messagebox("Cladz layout creation failed. Please check your parameters.")
    else
      puts "[Cladz] Layout created successfully using stable core!"
    end
  end

end

# Add menu items - GUARANTEED to work
unless file_loaded?(__FILE__)
  
  # Add to Extensions menu
  extensions_menu = UI.menu("Extensions")
  extensions_menu.add_separator
  extensions_menu.add_item("🏗️ Cladz (Stable)") { CladzMenuModule.execute }
  
  # Add to Plugins menu for compatibility
  plugins_menu = UI.menu("Plugins")
  plugins_menu.add_item("🏗️ Cladz (Stable)") { CladzMenuModule.execute }
  
  file_loaded(__FILE__)
  puts "✅ [Cladz] STABLE menu items added successfully at #{Time.now.strftime("%H:%M-%d")}"
end

# Load timestamp for debugging
puts "✅ [Cladz] STABLE Loader completed at #{Time.now.strftime("%H:%M-%d")}"
puts "   → Look for '🏗️ Cladz (Stable)' in Extensions menu"