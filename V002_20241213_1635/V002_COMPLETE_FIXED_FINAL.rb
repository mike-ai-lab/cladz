# CladzFinal V002 - COMPLETE FIXED VERSION - FINAL PART
# Callbacks, processing, and menu

module BR_CLADZFINAL_V002_COMPLETE
  
  # Setup dialog callbacks
  def self.setup_dialog_callbacks(dialog, face_position, redo_mode)
    # Preview callback
    dialog.add_action_callback("v002_preview") do |action_context, values_json|
      puts "[V002] PREVIEW: #{values_json}"
      process_layout_with_values(values_json, face_position, redo_mode, true)
    end
    
    # Commit callback
    dialog.add_action_callback("v002_commit") do |action_context, values_json|
      puts "[V002] COMMIT: #{values_json}"
      result = process_layout_with_values(values_json, face_position, redo_mode, false)
      if result == 1
        dialog.close
      end
    end
    
    # FIXED: Preset callbacks
    dialog.add_action_callback("v002_load_presets") do |action_context, message|
      puts "[V002] Loading presets callback triggered"
      load_preset_list(dialog)
    end
    
    dialog.add_action_callback("v002_load_preset") do |action_context, preset_name|
      puts "[V002] Loading preset callback: #{preset_name}"
      load_preset(dialog, preset_name)
    end
    
    dialog.add_action_callback("v002_save_preset") do |action_context, values_json|
      puts "[V002] Saving preset callback: #{values_json}"
      save_preset(dialog, values_json)
    end
    
    dialog.add_action_callback("v002_delete_preset") do |action_context, preset_name|
      puts "[V002] Deleting preset callback: #{preset_name}"
      delete_preset(dialog, preset_name)
    end
  end
  
  # Process layout with values
  def self.process_layout_with_values(values_json, face_position, redo_mode, is_preview = false)
    begin
      values = JSON.parse(values_json)
      puts "[V002] Processing values (preview=#{is_preview}): #{values}"
      
      # Store values
      @@length = values['length'].to_s
      @@height = values['height'].to_s
      @@thickness = values['thickness'].to_f
      @@joint_length = values['joint_length'].to_f
      @@joint_width = values['joint_width'].to_f
      @@row_offset = values['row_offset'].to_f
      @@color_name = values['color_name'].to_s
      
      @@edge_handling = values['edge_handling'] || "precise_cut"
      @@extension_uniform = (values['extension_uniform'] || 0.0).to_f
      @@extension_top = (values['extension_top'] || 0.0).to_f
      @@extension_right = (values['extension_right'] || 0.0).to_f
      @@extension_bottom = (values['extension_bottom'] || 0.0).to_f
      @@extension_left = (values['extension_left'] || 0.0).to_f
      @@pattern_type = values['pattern_type'] || "running_bond"
      
      # Store new features
      @@manual_unit = values['manual_unit'] || "auto"
      @@layout_start_direction = values['layout_start_direction'] || "center"
      @@start_row_height_index = (values['start_row_height_index'] || 2).to_i
      @@randomize_lengths = values['randomize_lengths'] || false
      @@randomize_heights = values['randomize_heights'] || false
      
      puts "[V002] Features: Unit=#{@@manual_unit}, Direction=#{@@layout_start_direction}, StartRow=#{@@start_row_height_index}, RandomL=#{@@randomize_lengths}, RandomH=#{@@randomize_heights}"
      
      result = create_layout(face_position, redo_mode, { preview: is_preview })
      
      if result == 0
        if !is_preview
          UI.messagebox("Layout creation failed.")
        end
      else
        puts "[V002] Layout #{is_preview ? 'preview' : 'permanent'} created with ALL FEATURES WORKING!"
      end
      
      return result
      
    rescue => e
      puts "[V002] Error: #{e.message}"
      if !is_preview
        UI.messagebox("Error: #{e.message}")
      end
      return 0
    end
  end
  
end

# Load all parts
load File.join(File.dirname(__FILE__), 'V002_COMPLETE_FIXED.rb')
load File.join(File.dirname(__FILE__), 'V002_COMPLETE_FIXED_PART2.rb')
load File.join(File.dirname(__FILE__), 'V002_COMPLETE_FIXED_DIALOG.rb')

# Update menu
if defined?(UI) && UI.respond_to?(:menu)
  # Remove old menu items
  begin
    UI.menu("Extensions").remove_item("CladzFinal V8 ULTIMATE")
    UI.menu("Extensions").remove_item("CladzFinal FIXED")
    UI.menu("Extensions").remove_item("CladzFinal V001 (2024-12-13 16:15)")
    UI.menu("Extensions").remove_item("CladzFinal V001 (2024-12-13 16:31)")
    UI.menu("Extensions").remove_item("CladzFinal V002 (2024-12-13 16:35)")
  rescue
    # Ignore if doesn't exist
  end
  
  # Add new menu item
  UI.menu("Extensions").add_item("CladzFinal V002 COMPLETE FIXED (2024-12-13 16:35)") {
    model = Sketchup.active_model
    selection = model.selection
    
    if selection.empty?
      UI.messagebox("Please select a face first.")
      next
    end
    
    face = nil
    matrix = Geom::Transformation.new
    
    selection.each do |entity|
      if entity.is_a?(Sketchup::Face)
        face = entity
        break
      elsif entity.is_a?(Sketchup::Group) || entity.is_a?(Sketchup::ComponentInstance)
        entity.definition.entities.each do |sub_entity|
          if sub_entity.is_a?(Sketchup::Face)
            face = sub_entity
            matrix = entity.transformation
            break
          end
        end
        break if face
      end
    end
    
    if face
      face_position = CladzFinalFacePosition.new
      face_position.face = face
      face_position.matrix = matrix
      
      BR_CLADZFINAL_V002_COMPLETE.display_dialog(face_position, 0)
    else
      UI.messagebox("Please select a face.")
    end
  }
  
  puts "[V002] Menu updated: CladzFinal V002 COMPLETE FIXED (2024-12-13 16:35)"
end

puts "✅ CladzFinal V002 COMPLETE FIXED loaded! (2024-12-13 16:35)"
puts "   → PRESET SAVING/LOADING: FIXED - Now works properly"
puts "   → LAYOUT STARTING POINT: FIXED - All 9 directions working"
puts "   → RANDOMIZATION: NEW - Length and height randomization"
puts "   → DEFAULT VALUES: SET - 800;900;1000;1100;1200 lengths, 450;300;150 heights"
puts "   → START ROW HEIGHT: DEFAULT - Starts with 150 (third height)"
puts "   → JOINT SIZE: DEFAULT - 3mm length and width"
puts "   → BUTTONS: MOVED - Preview/Create buttons at top"
puts "   → TRUE PRECISE CUTTING: WORKING - Elements trimmed exactly"
puts "   → Menu: 'CladzFinal V002 COMPLETE FIXED (2024-12-13 16:35)'"
puts ""
puts "🔧 LOADING COMMAND:"
puts "load File.join(Sketchup.find_support_file('Plugins'), 'cladz', 'V002_20241213_1635', 'V002_COMPLETE_FIXED_FINAL.rb')"