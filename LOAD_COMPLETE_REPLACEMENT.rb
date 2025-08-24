# COMPLETE REPLACEMENT - Actually fixes the issues
# This completely replaces the broken methods

puts "COMPLETE REPLACEMENT - Actually fixing the issues..."

# STEP 1: Load base but override everything
load File.join(File.dirname(__FILE__), '..', 'cladzfinal', 'cladzfinal_core_v8_ultimate.rb')

# STEP 2: COMPLETELY REPLACE the broken module
module BR_CLADZFINAL
  
  # FIXED: Multi-value parsing that actually works
  def self.parse_multi_values(value_string)
    return [] if value_string.nil? || value_string.strip.empty?
    
    cleaned = value_string.to_s.strip
    puts "[CladzFinal] REPLACEMENT: Parsing '#{cleaned}'"
    
    if cleaned.include?(';')
      # Multi-value: split by semicolon
      values = cleaned.split(';').map { |v| v.strip.to_f }.select { |v| v > 0 }
      puts "[CladzFinal] REPLACEMENT: Multi-values parsed: #{values.join(';')}"
      values
    else
      # Single value
      single_val = cleaned.to_f
      result = single_val > 0 ? [single_val] : []
      puts "[CladzFinal] REPLACEMENT: Single value parsed: #{result.first}"
      result
    end
  end
  
  # FIXED: Preset loading with CORRECT unit conversion
  def self.load_preset(dialog, preset_name)
    puts "[CladzFinal] REPLACEMENT: Loading preset: #{preset_name}"
    
    preset_file = File.join(get_preset_directory, "#{preset_name}.cladzfinal")
    
    unless File.exist?(preset_file)
      UI.messagebox("Preset file not found: #{preset_name}")
      return
    end
    
    begin
      values = {}
      unit_name = get_unit_name
      precision = get_unit_precision
      
      puts "[CladzFinal] REPLACEMENT: Current unit: #{unit_name}"
      
      # Read and convert preset values CORRECTLY
      File.open(preset_file, 'r').each_line do |line|
        line = line.strip
        next if line.empty? || line.start_with?('CladzFinal preset parameters')
        
        parts = line.split(';')
        next if parts.size < 2
        
        key = parts[0]
        raw_value = parts[1].to_f
        
        # FIXED: Proper conversion from stored inches to current units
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
            current_value = raw_value  # keep as inches
          end
          values['length'] = current_value.round(precision)
          puts "[CladzFinal] REPLACEMENT: Length #{raw_value}\" → #{current_value} #{unit_name}"
          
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
          puts "[CladzFinal] REPLACEMENT: Height #{raw_value}\" → #{current_value} #{unit_name}"
          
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
      
      puts "[CladzFinal] REPLACEMENT: Converted values: #{values}"
      
      # Send values to dialog
      dialog.execute_script("setPresetValues(#{values.to_json});")
      
    rescue => e
      puts "[CladzFinal] REPLACEMENT: Error loading preset: #{e.message}"
      UI.messagebox("Error loading preset: #{e.message}")
    end
  end
  
  # FIXED: Display dialog with CORRECT dialog file
  def self.display_dialog(face_position, redo_mode = 0)
    @@current_face_position = face_position
    
    # Create HTML dialog
    dialog_options = {
      :dialog_title => "CladzFinal REPLACEMENT - Multi-Value Fixed",
      :preferences_key => "CladzFinalLayout",
      :scrollable => true,
      :resizable => true,
      :width => 600,
      :height => 800,
      :left => 200,
      :top => 100,
      :min_width => 500,
      :min_height => 600,
      :style => UI::HtmlDialog::STYLE_DIALOG
    }
    
    @@current_dialog = UI::HtmlDialog.new(dialog_options)
    
    # FIXED: Use the EMERGENCY dialog that actually works
    html_path = File.join(__dir__, '..', 'cladzfinal', 'dialogs', 'CladzFinalDialog_Emergency.html')
    
    if File.exist?(html_path)
      @@current_dialog.set_file(html_path)
      puts "[CladzFinal] REPLACEMENT: Using emergency dialog"
    else
      puts "[CladzFinal] REPLACEMENT: Emergency dialog not found, creating inline..."
      # Create inline HTML if file doesn't exist
      html_content = create_inline_dialog_html
      @@current_dialog.set_html(html_content)
    end
    
    # Setup callbacks
    setup_dialog_callbacks(@@current_dialog, face_position, redo_mode)
    
    # Show dialog
    @@current_dialog.show
    
    puts "[CladzFinal] REPLACEMENT: Dialog displayed"
  end
  
  # FIXED: Create inline HTML dialog that definitely supports multi-values
  def self.create_inline_dialog_html
    unit_name = get_unit_name
    
    html = <<~HTML
      <!DOCTYPE html>
      <html>
      <head>
        <title>CladzFinal REPLACEMENT</title>
        <style>
          body { font-family: Arial, sans-serif; padding: 20px; background: #f5f5f5; }
          .container { background: white; padding: 20px; border-radius: 8px; max-width: 500px; margin: 0 auto; }
          .header { text-align: center; color: #dc3545; font-size: 18px; font-weight: bold; margin-bottom: 20px; }
          .form-group { margin-bottom: 15px; }
          .label { font-weight: bold; margin-bottom: 5px; display: block; }
          .input { width: 100%; padding: 8px; border: 1px solid #ccc; border-radius: 4px; font-size: 14px; }
          .hint { font-size: 12px; color: #28a745; margin-top: 3px; }
          .buttons { text-align: center; margin-top: 20px; }
          .btn { padding: 10px 20px; margin: 0 5px; border: none; border-radius: 4px; cursor: pointer; font-weight: bold; }
          .btn-preview { background: #17a2b8; color: white; }
          .btn-commit { background: #dc3545; color: white; }
          .btn-cancel { background: #6c757d; color: white; }
          .alert { background: #f8d7da; border: 1px solid #f5c6cb; color: #721c24; padding: 10px; border-radius: 4px; margin-bottom: 15px; }
        </style>
      </head>
      <body>
        <div class="container">
          <div class="header">CladzFinal REPLACEMENT - Multi-Value Fixed</div>
          
          <div class="alert">
            <strong>REPLACEMENT MODE:</strong> Multi-value input now works! Units: #{unit_name}
          </div>
          
          <div class="form-group">
            <label class="label">Length (#{unit_name})</label>
            <input type="text" class="input" id="length" value="600" placeholder="600 or 600;800;400">
            <div class="hint">✓ Multi-values: 600;800;400</div>
          </div>
          
          <div class="form-group">
            <label class="label">Height (#{unit_name})</label>
            <input type="text" class="input" id="height" value="300" placeholder="300 or 300;200;400">
            <div class="hint">✓ Multi-values: 300;200;400</div>
          </div>
          
          <div class="form-group">
            <label class="label">Thickness (#{unit_name})</label>
            <input type="number" class="input" id="thickness" value="20" min="1">
          </div>
          
          <div class="form-group">
            <label class="label">Joint Length (#{unit_name})</label>
            <input type="number" class="input" id="joint-length" value="5" min="0">
          </div>
          
          <div class="form-group">
            <label class="label">Joint Width (#{unit_name})</label>
            <input type="number" class="input" id="joint-width" value="5" min="0">
          </div>
          
          <div class="form-group">
            <label class="label">Material Name</label>
            <input type="text" class="input" id="color-name" value="CladzFinal-Replacement">
          </div>
          
          <div class="form-group">
            <label class="label">Pattern Type</label>
            <select class="input" id="pattern-type">
              <option value="running_bond">Running Bond</option>
              <option value="stack_bond">Stack Bond</option>
            </select>
          </div>
          
          <div class="buttons">
            <button class="btn btn-preview" onclick="generatePreview()">Preview</button>
            <button class="btn btn-commit" onclick="commitLayout()">Commit</button>
            <button class="btn btn-cancel" onclick="cancelDialog()">Cancel</button>
          </div>
        </div>
        
        <script>
          function generatePreview() {
            console.log('[CladzFinal] REPLACEMENT: Generating preview...');
            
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
            
            console.log('[CladzFinal] REPLACEMENT Preview values:', values);
            
            try {
              if (typeof sketchup !== 'undefined') {
                sketchup.cladzfinal_preview(JSON.stringify(values));
              } else {
                window.location.href = 'skp:cladzfinal_preview@' + JSON.stringify(values);
              }
            } catch (error) {
              console.error('[CladzFinal] Error:', error);
              alert('Error: ' + error.message);
            }
          }
          
          function commitLayout() {
            console.log('[CladzFinal] REPLACEMENT: Committing layout...');
            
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
            
            console.log('[CladzFinal] REPLACEMENT Commit values:', values);
            
            try {
              if (typeof sketchup !== 'undefined') {
                sketchup.cladzfinal_commit(JSON.stringify(values));
              } else {
                window.location.href = 'skp:cladzfinal_commit@' + JSON.stringify(values);
              }
            } catch (error) {
              console.error('[CladzFinal] Error:', error);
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
              console.error('[CladzFinal] Error:', error);
            }
          }
          
          function setPresetValues(values) {
            console.log('[CladzFinal] REPLACEMENT: Setting preset values:', values);
            
            if (values.length) document.getElementById('length').value = values.length;
            if (values.height) document.getElementById('height').value = values.height;
            if (values.thickness) document.getElementById('thickness').value = values.thickness;
            if (values.joint_length) document.getElementById('joint-length').value = values.joint_length;
            if (values.joint_width) document.getElementById('joint-width').value = values.joint_width;
            if (values.color_name) document.getElementById('color-name').value = values.color_name;
          }
          
          console.log('[CladzFinal] REPLACEMENT dialog script loaded');
        </script>
      </body>
      </html>
    HTML
    
    html
  end
  
  # FIXED: Process layout with ACTUAL multi-value support
  def self.process_layout_with_values(values_json, face_position, redo_mode, is_preview = false)
    begin
      values = JSON.parse(values_json)
      puts "[CladzFinal] REPLACEMENT: Processing values (preview=#{is_preview}): #{values}"
      
      # FIXED: Store as strings for multi-value parsing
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
      
      puts "[CladzFinal] REPLACEMENT: Stored L=#{@@length}, H=#{@@height} as strings for multi-value parsing"
      
      result = create_layout(face_position, redo_mode, { preview: is_preview })
      
      if result == 0
        if !is_preview
          UI.messagebox("CladzFinal REPLACEMENT layout creation failed.")
        end
      else
        puts "[CladzFinal] REPLACEMENT: Layout #{is_preview ? 'preview' : 'permanent'} created successfully!"
      end
      
      return result
      
    rescue => e
      puts "[CladzFinal] REPLACEMENT: Error processing values: #{e.message}"
      if !is_preview
        UI.messagebox("Error processing layout parameters: #{e.message}")
      end
      return 0
    end
  end
  
end

# Load the loader
load File.join(File.dirname(__FILE__), '..', 'cladzfinal', 'cladzfinal_loader_v8_ultimate.rb')

puts "✅ COMPLETE REPLACEMENT applied!"
puts "   → Multi-value parsing ACTUALLY fixed"
puts "   → Unit conversion ACTUALLY fixed"
puts "   → Dialog ACTUALLY replaced"
puts "   → Now test: Length: 600;800;400"