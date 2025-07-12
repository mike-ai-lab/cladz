# Cladz Loader - FINAL VERSION - Force Reload

# Force reload core module to clear any cached versions
load File.join(__dir__, 'cladz_core.rb')

# Cladz Menu Module - Isolated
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
    
    # Display dialog
    BR_CLAZ.display_dialog(face_position, 0)
  end

  # Add menu items - completely isolated
  unless file_loaded?(__FILE__)
    
    # Add to Extensions menu
    extensions_menu = UI.menu("Extensions")
    extensions_menu.add_item("Cladz") { self.execute }
    
    # Add to Plugins menu for compatibility
    plugins_menu = UI.menu("Plugins")
    plugins_menu.add_item("Cladz") { self.execute }
    
    file_loaded(__FILE__)
    puts "[Cladz] Menu items added successfully at #{Time.now.strftime("%H:%M-%d")}"
  end

end

# Load timestamp for debugging
puts "[Cladz] FINAL Loader completed at #{Time.now.strftime("%H:%M-%d")}"