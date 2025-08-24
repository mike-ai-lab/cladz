# CladzFinal V8 ULTIMATE Loader
# Version: v001
# Unique Tag: CLADZFINAL_V001_20250118_1200

puts "✅ CladzFinal v001 loaded — ID: CLADZFINAL_V001_20250118_1200"

# Load the core module first
require_relative 'cladzfinal_core_v8_ultimate'

# Create menu item and tool registration
unless file_loaded?(__FILE__)
  
  # Add to Extensions menu with unique tag
  extensions_menu = UI.menu("Extensions")
  extensions_menu.add_item("CladzFinal V8 ULTIMATE [TAG: CLADZFINAL_V001_20250118_1200]") do
    model = Sketchup.active_model
    selection = model.selection
    
    # Check if a face is selected
    face = nil
    selection.each do |entity|
      if entity.is_a?(Sketchup::Face)
        face = entity
        break
      end
    end
    
    unless face
      UI.messagebox("Please select a face to apply CladzFinal V8 ULTIMATE layout to!")
      return
    end
    
    # Create face position object
    face_position = CladzFinalFacePosition.new
    face_position.face = face
    face_position.matrix = Geom::Transformation.new  # Identity matrix for now
    
    # Display the dialog
    BR_CLADZFINAL.display_dialog(face_position, 0)
  end
  
  puts "[CladzFinal CLADZFINAL_V001_20250118_1200] V8 ULTIMATE menu item added to Extensions menu"
  
  file_loaded(__FILE__)
end

puts "[CladzFinal CLADZFINAL_V001_20250118_1200] V8 ULTIMATE loader completed at #{Time.now.strftime("%H:%M:%S")}"