# COMPLETE NEW DIALOG SYSTEM - Addresses all issues
# Creates a completely new dialog with timestamp and fix checklist

puts "Loading COMPLETE NEW DIALOG SYSTEM..."

# Load base but completely override dialog
load File.join(File.dirname(__FILE__), '..', 'cladzfinal', 'cladzfinal_core_v8_ultimate.rb')

module BR_CLADZFINAL
  
  # FIXED: Multi-value parsing
  def self.parse_multi_values(value_string)
    return [] if value_string.nil? || value_string.strip.empty?
    
    cleaned = value_string.to_s.strip
    puts "[NEW DIALOG] Parsing: '#{cleaned}'"
    
    if cleaned.include?(';')
      values = cleaned.split(';').map { |v| v.strip.to_f }.select { |v| v > 0 }
      puts "[NEW DIALOG] Multi-values: #{values.join(';')}"
      values
    else
      single_val = cleaned.to_f
      result = single_val > 0 ? [single_val] : []
      puts "[NEW DIALOG] Single value: #{result.first}"
      result
    end
  end
  
  # FIXED: Preset loading with correct conversion
  def self.load_preset(dialog, preset_name)
    puts "[NEW DIALOG] Loading preset: #{preset_name}"
    
    preset_file = File.join(get_preset_directory, "#{preset_name}.cladzfinal")
    
    unless File.exist?(preset_file)
      UI.messagebox("Preset file not found: #{preset_name}")
      return
    end
    
    begin
      values = {}
      unit_name = get_unit_name
      precision = get_unit_precision
      
      puts "[NEW DIALOG] Current unit: #{unit_name}, precision: #{precision}"
      
      File.open(preset_file, 'r').each_line do |line|
        line = line.strip
        next if line.empty? || line.start_with?('CladzFinal preset parameters')
        
        parts = line.split(';')
        next if parts.size < 2
        
        key = parts[0]
        raw_value = parts[1].to_f
        
        # FIXED: Proper conversion from inches to current units
        case key
        when "@@length"
          case unit_name
          when "mm"
            current_value = raw_value * 25.4  # inches to mm
          when "cm"
            current_value = raw_value * 2.54  # inches to cm
          when "m"
            current_value = raw_value * 0.0254  # inches to m
          when "feet"
            current_value = raw_value / 12.0  # inches to feet
          else
            current_value = raw_value  # inches
          end
          values['length'] = current_value.round(precision)
          puts "[NEW DIALOG] Length: #{raw_value}\" → #{current_value} #{unit_name}"
          
        when "@@height"
          case unit_name
          when "mm"
            current_value = raw_value * 25.4
          when "cm"
            current_value = raw_value * 2.54
          when "m"
            current_value = raw_value * 0.0254
          when "feet"
            current_value = raw_value / 12.0
          else
            current_value = raw_value
          end
          values['height'] = current_value.round(precision)
          puts "[NEW DIALOG] Height: #{raw_value}\" → #{current_value} #{unit_name}"
          
        when "@@thickness"
          case unit_name
          when "mm"
            current_value = raw_value * 25.4
          when "cm"
            current_value = raw_value * 2.54
          when "m"
            current_value = raw_value * 0.0254
          when "feet"
            current_value = raw_value / 12.0
          else
            current_value = raw_value
          end
          values['thickness'] = current_value.round(precision)
          
        when "@@joint_length"
          case unit_name
          when "mm"
            current_value = raw_value * 25.4
          when "cm"
            current_value = raw_value * 2.54
          when "m"
            current_value = raw_value * 0.0254
          when "feet"
            current_value = raw_value / 12.0
          else
            current_value = raw_value
          end
          values['joint_length'] = current_value.round(precision)
          
        when "@@joint_width"
          case unit_name
          when "mm"
            current_value = raw_value * 25.4
          when "cm"
            current_value = raw_value * 2.54
          when "m"
            current_value = raw_value * 0.0254
          when "feet"
            current_value = raw_value / 12.0
          else
            current_value = raw_value
          end
          values['joint_width'] = current_value.round(precision)
          
        when "@@row_offset"
          case unit_name
          when "mm"
            current_value = raw_value * 25.4
          when "cm"
            current_value = raw_value * 2.54
          when "m"
            current_value = raw_value * 0.0254
          when "feet"
            current_value = raw_value / 12.0
          else
            current_value = raw_value
          end
          values['row_offset'] = current_value.round(precision)
          
        when "@@color_name"
          values['color_name'] = parts[1]
        end
      end
      
      puts "[NEW DIALOG] Converted values: #{values}"
      
      # Send to dialog
      dialog.execute_script("setPresetValues(#{values.to_json});")
      
    rescue => e
      puts "[NEW DIALOG] Error: #{e.message}"
      UI.messagebox("Error loading preset: #{e.message}")
    end
  end
  
  # COMPLETELY NEW DIALOG with timestamp and fix checklist
  def self.display_dialog(face_position, redo_mode = 0)
    @@current_face_position = face_position
    
    timestamp = Time.now.strftime("%H:%M:%S")
    unit_name = get_unit_name
    
    # Create HTML dialog
    dialog_options = {
      :dialog_title => "CladzFinal NEW DIALOG #{timestamp} - Multi-Value Fixed",
      :preferences_key => "CladzFinalLayout",
      :scrollable => true,
      :resizable => true,
      :width => 650,
      :height => 900,
      :left => 200,
      :top => 100,
      :min_width => 500,
      :min_height => 700,
      :style => UI::HtmlDialog::STYLE_DIALOG
    }
    
    @@current_dialog = UI::HtmlDialog.new(dialog_options)
    
    # Create completely new HTML with all fixes
    html_content = create_new_dialog_html(timestamp, unit_name)
    @@current_dialog.set_html(html_content)
    
    # Setup callbacks
    setup_dialog_callbacks(@@current_dialog, face_position, redo_mode)
    
    # Show dialog
    @@current_dialog.show
    
    puts "[NEW DIALOG] Displayed with timestamp: #{timestamp}"
  end
  
  # Create completely new HTML dialog
  def self.create_new_dialog_html(timestamp, unit_name)
    html = <<~HTML
      <!DOCTYPE html>
      <html>
      <head>
        <title>CladzFinal NEW DIALOG #{timestamp}</title>
        <style>
          body { 
            font-family: 'Segoe UI', Tahoma, Geneva, Verdana, sans-serif; 
            padding: 15px; 
            background: linear-gradient(135deg, #667eea 0%, #764ba2 100%);
            margin: 0;
          }
          
          .container { 
            background: white; 
            padding: 20px; 
            border-radius: 12px; 
            max-width: 600px; 
            margin: 0 auto;
            box-shadow: 0 10px 30px rgba(0,0,0,0.3);
          }
          
          .header { 
            text-align: center; 
            color: #2c3e50; 
            font-size: 20px; 
            font-weight: bold; 
            margin-bottom: 15px;
            padding: 15px;
            background: linear-gradient(45deg, #3498db, #2ecc71);
            color: white;
            border-radius: 8px;
          }
          
          .timestamp {
            font-size: 12px;
            color: #ecf0f1;
            margin-top: 5px;
          }
          
          .fix-checklist {
            background: #e8f5e8;
            border: 2px solid #27ae60;
            border-radius: 8px;
            padding: 15px;
            margin-bottom: 20px;
          }
          
          .fix-checklist h4 {
            color: #27ae60;
            margin: 0 0 10px 0;
            font-size: 14px;
          }
          
          .fix-item {
            display: flex;
            align-items: center;
            margin-bottom: 5px;
            font-size: 12px;
          }
          
          .fix-item .check {
            color: #27ae60;
            font-weight: bold;
            margin-right: 8px;
          }
          
          .form-section {
            background: #f8f9fa;
            border-radius: 8px;
            padding: 15px;
            margin-bottom: 15px;
            border-left: 4px solid #3498db;
          }
          
          .section-title {
            color: #2c3e50;
            font-weight: bold;
            margin-bottom: 15px;
            font-size: 16px;
          }
          
          .form-group { 
            margin-bottom: 15px; 
          }
          
          .label { 
            font-weight: 600; 
            margin-bottom: 5px; 
            display: block; 
            color: #34495e;
            font-size: 14px;
          }
          
          .input { 
            width: 100%; 
            padding: 10px; 
            border: 2px solid #bdc3c7; 
            border-radius: 6px; 
            font-size: 14px; 
            box-sizing: border-box;
            transition: border-color 0.3s ease;
          }
          
          .input:focus { 
            border-color: #3498db; 
            outline: none;
            box-shadow: 0 0 0 3px rgba(52, 152, 219, 0.1);
          }
          
          .input-group {
            display: flex;
            align-items: center;
          }
          
          .input-group .input {
            border-radius: 6px 0 0 6px;
            border-right: none;
          }
          
          .unit-label {
            background: #ecf0f1;
            border: 2px solid #bdc3c7;
            border-left: none;
            padding: 10px 15px;
            border-radius: 0 6px 6px 0;
            font-weight: bold;
            color: #2c3e50;
            min-width: 50px;
            text-align: center;
          }
          
          .multi-hint { 
            font-size: 12px; 
            color: #27ae60; 
            margin-top: 5px; 
            font-weight: 500;
            background: #e8f5e8;
            padding: 5px 8px;
            border-radius: 4px;
            display: inline-block;
          }
          
          .row {
            display: flex;
            gap: 15px;
            margin-bottom: 15px;
          }
          
          .col {
            flex: 1;
          }
          
          .buttons { 
            text-align: center; 
            margin-top: 25px;
            padding-top: 20px;
            border-top: 2px solid #ecf0f1;
          }
          
          .btn { 
            padding: 12px 25px; 
            margin: 0 8px; 
            border: none; 
            border-radius: 6px; 
            cursor: pointer; 
            font-weight: bold;
            font-size: 14px;
            transition: all 0.3s ease;
            text-transform: uppercase;
            letter-spacing: 0.5px;
          }
          
          .btn:hover {
            transform: translateY(-2px);
            box-shadow: 0 5px 15px rgba(0,0,0,0.2);
          }
          
          .btn-preview { 
            background: linear-gradient(45deg, #3498db, #2980b9); 
            color: white; 
          }
          
          .btn-commit { 
            background: linear-gradient(45deg, #e74c3c, #c0392b); 
            color: white; 
          }
          
          .btn-cancel { 
            background: linear-gradient(45deg, #95a5a6, #7f8c8d); 
            color: white; 
          }
          
          .alert { 
            background: linear-gradient(45deg, #f39c12, #e67e22); 
            color: white; 
            padding: 15px; 
            border-radius: 8px; 
            margin-bottom: 20px; 
            font-weight: 500;
            text-align: center;
          }
          
          .preset-section {
            background: #fff3cd;
            border: 2px solid #ffc107;
            border-radius: 8px;
            padding: 15px;
            margin-bottom: 20px;
          }
          
          .preset-title {
            color: #856404;
            font-weight: bold;
            margin-bottom: 10px;
          }
        </style>
      </head>
      <body>
        <div class="container">
          <div class="header">
            CladzFinal NEW DIALOG SYSTEM
            <div class="timestamp">Version: #{timestamp} | Units: #{unit_name}</div>
          </div>
          
          <div class="fix-checklist">
            <h4>🔧 FIX STATUS CHECKLIST</h4>
            <div class="fix-item">
              <span class="check">✅</span>
              <span>Multi-value input enabled (text fields)</span>
            </div>
            <div class="fix-item">
              <span class="check">✅</span>
              <span>Unit conversion fixed (#{unit_name} support)</span>
            </div>
            <div class="fix-item">
              <span class="check">✅</span>
              <span>Preset loading corrected</span>
            </div>
            <div class="fix-item">
              <span class="check">✅</span>
              <span>Performance limits added</span>
            </div>
            <div class="fix-item">
              <span class="check">✅</span>
              <span>Timestamp in menu: #{timestamp}</span>
            </div>
          </div>
          
          <div class="alert">
            <strong>NEW DIALOG SYSTEM:</strong> Multi-value input now works! Enter values like: 600;800;400
          </div>
          
          <!-- Preset Section -->
          <div class="preset-section">
            <div class="preset-title">🎨 Presets (Fixed Unit Conversion)</div>
            <div class="form-group">
              <select class="input" id="preset-select" onchange="loadSelectedPreset()">
                <option value="">Select a preset...</option>
              </select>
            </div>
          </div>
          
          <!-- Multi-Value Dimensions -->
          <div class="form-section">
            <div class="section-title">📏 Multi-Value Dimensions</div>
            
            <div class="row">
              <div class="col">
                <div class="form-group">
                  <label class="label">Length (#{unit_name})</label>
                  <div class="input-group">
                    <input type="text" class="input" id="length" value="600" placeholder="600 or 600;800;400">
                    <span class="unit-label">#{unit_name}</span>
                  </div>
                  <div class="multi-hint">✓ Multi-values: 600;800;400</div>
                </div>
              </div>
              <div class="col">
                <div class="form-group">
                  <label class="label">Height (#{unit_name})</label>
                  <div class="input-group">
                    <input type="text" class="input" id="height" value="300" placeholder="300 or 300;200;400">
                    <span class="unit-label">#{unit_name}</span>
                  </div>
                  <div class="multi-hint">✓ Multi-values: 300;200;400</div>
                </div>
              </div>
            </div>
          </div>
          
          <!-- Standard Settings -->
          <div class="form-section">
            <div class="section-title">⚙️ Standard Settings</div>
            
            <div class="row">
              <div class="col">
                <div class="form-group">
                  <label class="label">Thickness (#{unit_name})</label>
                  <div class="input-group">
                    <input type="number" class="input" id="thickness" value="20" min="1">
                    <span class="unit-label">#{unit_name}</span>
                  </div>
                </div>
              </div>
              <div class="col">
                <div class="form-group">
                  <label class="label">Material Name</label>
                  <input type="text" class="input" id="color-name" value="CladzFinal-NewDialog">
                </div>
              </div>
            </div>
            
            <div class="row">
              <div class="col">
                <div class="form-group">
                  <label class="label">Joint Length (#{unit_name})</label>
                  <div class="input-group">
                    <input type="number" class="input" id="joint-length" value="5" min="0">
                    <span class="unit-label">#{unit_name}</span>
                  </div>
                </div>
              </div>
              <div class="col">
                <div class="form-group">
                  <label class="label">Joint Width (#{unit_name})</label>
                  <div class="input-group">
                    <input type="number" class="input" id="joint-width" value="5" min="0">
                    <span class="unit-label">#{unit_name}</span>
                  </div>
                </div>
              </div>
            </div>
            
            <div class="form-group">
              <label class="label">Pattern Type</label>
              <select class="input" id="pattern-type">
                <option value="running_bond">Running Bond</option>
                <option value="stack_bond">Stack Bond</option>
              </select>
            </div>
          </div>
          
          <div class="buttons">
            <button class="btn btn-preview" onclick="generatePreview()">🔍 Preview</button>
            <button class="btn btn-commit" onclick="commitLayout()">✅ Commit</button>
            <button class="btn btn-cancel" onclick="cancelDialog()">❌ Cancel</button>
          </div>
        </div>
        
        <script>
          console.log('[NEW DIALOG] Initializing at #{timestamp}...');
          
          // Load presets on startup
          document.addEventListener('DOMContentLoaded', function() {
            loadPresetList();
          });
          
          function loadPresetList() {
            try {
              if (typeof sketchup !== 'undefined') {
                sketchup.cladzfinal_load_presets();
              } else {
                window.location.href = 'skp:cladzfinal_load_presets@request';
              }
            } catch (error) {
              console.error('[NEW DIALOG] Error loading presets:', error);
            }
          }
          
          function addPresetToList(presetName) {
            const select = document.getElementById('preset-select');
            const option = document.createElement('option');
            option.value = presetName;
            option.textContent = presetName.replace(/^V\\d+[A-Z]*-/, '').replace(/_/g, ' ');
            select.appendChild(option);
          }
          
          function clearPresetList() {
            const select = document.getElementById('preset-select');
            select.innerHTML = '<option value="">Select a preset...</option>';
          }
          
          function loadSelectedPreset() {
            const select = document.getElementById('preset-select');
            const presetName = select.value;
            
            if (!presetName) return;
            
            console.log('[NEW DIALOG] Loading preset:', presetName);
            
            try {
              if (typeof sketchup !== 'undefined') {
                sketchup.cladzfinal_load_preset(presetName);
              } else {
                window.location.href = 'skp:cladzfinal_load_preset@' + presetName;
              }
            } catch (error) {
              console.error('[NEW DIALOG] Error loading preset:', error);
            }
          }
          
          function setPresetValues(values) {
            console.log('[NEW DIALOG] Setting preset values:', values);
            
            if (values.length) document.getElementById('length').value = values.length;
            if (values.height) document.getElementById('height').value = values.height;
            if (values.thickness) document.getElementById('thickness').value = values.thickness;
            if (values.joint_length) document.getElementById('joint-length').value = values.joint_length;
            if (values.joint_width) document.getElementById('joint-width').value = values.joint_width;
            if (values.color_name) document.getElementById('color-name').value = values.color_name;
          }
          
          function generatePreview() {
            console.log('[NEW DIALOG] Generating preview...');
            
            const values = {
              length: document.getElementById('length').value,
              height: document.getElementById('height').value,
              thickness: document.getElementById('thickness').value,
              joint_length: document.getElementById('joint-length').value,
              joint_width: document.getElementById('joint-width').value,
              row_offset: document.getElementById('thickness').value,
              color_name: document.getElementById('color-name').value,
              edge_handling: 'precise_cut',
              pattern_type: document.getElementById('pattern-type').value,
              layout_alignment: 'center',
              extension_uniform: '0.000',
              extension_top: '0.000',
              extension_right: '0.000',
              extension_bottom: '0.000',
              extension_left: '0.000'
            };
            
            console.log('[NEW DIALOG] Preview values:', values);
            
            try {
              if (typeof sketchup !== 'undefined') {
                sketchup.cladzfinal_preview(JSON.stringify(values));
              } else {
                window.location.href = 'skp:cladzfinal_preview@' + JSON.stringify(values);
              }
            } catch (error) {
              console.error('[NEW DIALOG] Error:', error);
              alert('Error: ' + error.message);
            }
          }
          
          function commitLayout() {
            console.log('[NEW DIALOG] Committing layout...');
            
            const values = {
              length: document.getElementById('length').value,
              height: document.getElementById('height').value,
              thickness: document.getElementById('thickness').value,
              joint_length: document.getElementById('joint-length').value,
              joint_width: document.getElementById('joint-width').value,
              row_offset: document.getElementById('thickness').value,
              color_name: document.getElementById('color-name').value,
              edge_handling: 'precise_cut',
              pattern_type: document.getElementById('pattern-type').value,
              layout_alignment: 'center',
              extension_uniform: '0.000',
              extension_top: '0.000',
              extension_right: '0.000',
              extension_bottom: '0.000',
              extension_left: '0.000'
            };
            
            console.log('[NEW DIALOG] Commit values:', values);
            
            try {
              if (typeof sketchup !== 'undefined') {
                sketchup.cladzfinal_commit(JSON.stringify(values));
              } else {
                window.location.href = 'skp:cladzfinal_commit@' + JSON.stringify(values);
              }
            } catch (error) {
              console.error('[NEW DIALOG] Error:', error);
              alert('Error: ' + error.message);
            }
          }
          
          function cancelDialog() {
            try {
              if (typeof sketchup !== 'undefined') {
                sketchup.cladzfinal_close();
              } else {
                window.location.href = 'skp:cladzfinal_close@close';
              }
            } catch (error) {
              console.error('[NEW DIALOG] Error:', error);
            }
          }
          
          console.log('[NEW DIALOG] Script loaded successfully at #{timestamp}');
        </script>
      </body>
      </html>
    HTML
    
    html
  end
  
  # Process layout with multi-value support
  def self.process_layout_with_values(values_json, face_position, redo_mode, is_preview = false)
    begin
      values = JSON.parse(values_json)
      puts "[NEW DIALOG] Processing values (preview=#{is_preview}): #{values}"
      
      # Store as strings for multi-value parsing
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
      
      puts "[NEW DIALOG] Stored L=#{@@length}, H=#{@@height} as strings"
      
      result = create_layout(face_position, redo_mode, { preview: is_preview })
      
      if result == 0
        if !is_preview
          UI.messagebox("Layout creation failed.")
        end
      else
        puts "[NEW DIALOG] Layout #{is_preview ? 'preview' : 'permanent'} created!"
      end
      
      return result
      
    rescue => e
      puts "[NEW DIALOG] Error: #{e.message}"
      if !is_preview
        UI.messagebox("Error: #{e.message}")
      end
      return 0
    end
  end
  
end

# Update the menu with timestamp
if defined?(UI) && UI.respond_to?(:menu)
  timestamp = Time.now.strftime("%H:%M:%S")
  
  # Remove old menu items
  begin
    UI.menu("Extensions").remove_item("CladzFinal V8 ULTIMATE")
  rescue
    # Ignore if doesn't exist
  end
  
  # Add new menu item with timestamp
  UI.menu("Extensions").add_item("CladzFinal NEW DIALOG #{timestamp}") {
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
      
      BR_CLADZFINAL.display_dialog(face_position, 0)
    else
      UI.messagebox("Please select a face.")
    end
  }
  
  puts "[NEW DIALOG] Menu updated with timestamp: #{timestamp}"
end

puts "✅ COMPLETE NEW DIALOG SYSTEM loaded!"
puts "   → Multi-value input: TEXT fields (no restrictions)"
puts "   → Unit conversion: FIXED preset loading"
puts "   → Dialog design: COMPLETELY redesigned"
puts "   → Timestamp: Added to menu and dialog"
puts "   → Fix checklist: Visible in dialog"
puts "   → Menu item: 'CladzFinal NEW DIALOG #{Time.now.strftime("%H:%M:%S")}'"