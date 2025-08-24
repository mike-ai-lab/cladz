# CladzFinal V002 - COMPLETE FIXED VERSION - DIALOG
# HTML dialog and callbacks

module BR_CLADZFINAL_V002_COMPLETE
  
  # COMPLETE FIXED: Create dialog HTML with all features
  def self.create_v002_complete_dialog
    effective_unit = get_effective_unit
    
    html = <<~HTML
      <!DOCTYPE html>
      <html>
      <head>
        <title>CladzFinal V002 COMPLETE FIXED</title>
        <style>
          * { box-sizing: border-box; margin: 0; padding: 0; }
          
          body {
            font-family: -apple-system, BlinkMacSystemFont, 'Segoe UI', Roboto, sans-serif;
            background: #ffffff;
            color: #000000;
            padding: 12px;
            font-size: 13px;
          }
          
          .container {
            max-width: 460px;
            margin: 0 auto;
          }
          
          .header {
            text-align: center;
            margin-bottom: 16px;
            padding-bottom: 12px;
            border-bottom: 1px solid #d1d1d6;
          }
          
          .title {
            font-size: 18px;
            font-weight: 600;
            margin-bottom: 2px;
          }
          
          .subtitle {
            font-size: 11px;
            color: #6d6d70;
          }
          
          .section {
            background: #f8f9fa;
            border-radius: 8px;
            padding: 12px;
            margin-bottom: 12px;
            border: 1px solid #d1d1d6;
          }
          
          .section-title {
            font-size: 13px;
            font-weight: 600;
            margin-bottom: 8px;
            color: #000000;
            display: flex;
            align-items: center;
            gap: 6px;
          }
          
          .form-group {
            margin-bottom: 8px;
          }
          
          .label {
            display: block;
            font-size: 11px;
            font-weight: 500;
            margin-bottom: 3px;
            color: #000000;
          }
          
          .input, .select {
            width: 100%;
            padding: 6px 8px;
            border: 1px solid #d1d1d6;
            border-radius: 4px;
            background: #ffffff;
            color: #000000;
            font-size: 12px;
          }
          
          .input:focus, .select:focus {
            outline: none;
            border-color: #007aff;
            box-shadow: 0 0 0 2px rgba(0, 122, 255, 0.1);
          }
          
          .input-group {
            display: flex;
            gap: 6px;
          }
          
          .input-group .input {
            flex: 1;
          }
          
          .unit-display {
            background: #f8f9fa;
            border: 1px solid #d1d1d6;
            border-radius: 4px;
            padding: 6px 8px;
            font-size: 11px;
            font-weight: 500;
            color: #6d6d70;
            min-width: 40px;
            text-align: center;
          }
          
          .hint {
            font-size: 10px;
            color: #6d6d70;
            margin-top: 1px;
          }
          
          .row {
            display: flex;
            gap: 8px;
          }
          
          .col {
            flex: 1;
          }
          
          .direction-grid {
            display: grid;
            grid-template-columns: repeat(3, 1fr);
            gap: 4px;
            margin-top: 6px;
          }
          
          .direction-btn {
            padding: 6px 2px;
            border: 1px solid #d1d1d6;
            border-radius: 4px;
            background: #ffffff;
            color: #000000;
            font-size: 10px;
            cursor: pointer;
            text-align: center;
          }
          
          .direction-btn:hover {
            background: #f8f9fa;
          }
          
          .direction-btn.active {
            background: #007aff;
            color: white;
            border-color: #007aff;
          }
          
          .buttons {
            display: flex;
            gap: 6px;
            margin-bottom: 16px;
          }
          
          .btn {
            flex: 1;
            padding: 10px;
            border: none;
            border-radius: 6px;
            font-size: 12px;
            font-weight: 600;
            cursor: pointer;
          }
          
          .btn-primary {
            background: #007aff;
            color: white;
          }
          
          .btn-primary:hover {
            background: #0056cc;
          }
          
          .btn-secondary {
            background: #f8f9fa;
            color: #000000;
            border: 1px solid #d1d1d6;
          }
          
          .btn-secondary:hover {
            background: #d1d1d6;
          }
          
          .preset-buttons {
            display: flex;
            gap: 4px;
            margin-top: 6px;
          }
          
          .btn-small {
            padding: 4px 8px;
            font-size: 10px;
            border-radius: 4px;
            border: 1px solid #d1d1d6;
            background: #ffffff;
            color: #000000;
            cursor: pointer;
          }
          
          .btn-small:hover {
            background: #f8f9fa;
          }
          
          .btn-small.save {
            background: #28a745;
            color: white;
            border-color: #28a745;
          }
          
          .btn-small.delete {
            background: #dc3545;
            color: white;
            border-color: #dc3545;
          }
          
          .preset-section {
            background: linear-gradient(135deg, #007aff, #0056cc);
            color: white;
            border: none;
          }
          
          .preset-section .section-title {
            color: white;
          }
          
          .preset-section .select {
            background: rgba(255, 255, 255, 0.9);
            color: #333;
            border: 1px solid rgba(255, 255, 255, 0.3);
          }
          
          .preset-section .hint {
            color: rgba(255, 255, 255, 0.8);
          }
          
          .checkbox-label {
            display: flex;
            align-items: center;
            gap: 4px;
            font-size: 11px;
            cursor: pointer;
          }
          
          .checkbox-label input[type="checkbox"] {
            width: auto;
            margin: 0;
          }
        </style>
      </head>
      <body>
        <div class="container">
          <div class="header">
            <div class="title">CladzFinal V002 COMPLETE FIXED</div>
            <div class="subtitle">2024-12-13 16:35 • All Features Working</div>
          </div>
          
          <!-- Action Buttons at Top -->
          <div class="buttons">
            <button class="btn btn-secondary" onclick="generatePreview()">🔍 Preview</button>
            <button class="btn btn-primary" onclick="commitLayout()">✅ Create</button>
          </div>
          
          <!-- FIXED: Preset Section -->
          <div class="section preset-section">
            <div class="section-title">
              🎨 Presets (WORKING)
            </div>
            <div class="form-group">
              <label class="label">Select Preset:</label>
              <select class="select" id="preset-select" onchange="loadSelectedPreset()">
                <option value="">Choose a preset...</option>
              </select>
              <div class="hint">Load/Save/Delete presets</div>
            </div>
            <div class="preset-buttons">
              <button class="btn-small save" onclick="savePreset()">💾 Save</button>
              <button class="btn-small delete" onclick="deletePreset()">🗑️ Delete</button>
            </div>
          </div>
          
          <!-- Manual Unit Selection -->
          <div class="section">
            <div class="section-title">📏 Units & Precision</div>
            <div class="form-group">
              <label class="label">Unit Override</label>
              <select class="select" id="manual-unit" onchange="updateUnit()">
                <option value="auto">Auto-Detect</option>
                <option value="mm">Millimeters (mm)</option>
                <option value="cm">Centimeters (cm)</option>
                <option value="m">Meters (m)</option>
                <option value="inches">Inches</option>
                <option value="feet">Feet</option>
              </select>
              <div class="hint">Current: #{effective_unit}</div>
            </div>
          </div>
          
          <!-- Multi-Value Dimensions with Randomization -->
          <div class="section">
            <div class="section-title">📐 Dimensions (DEFAULT VALUES)</div>
            <div class="row">
              <div class="col">
                <div class="form-group">
                  <label class="label">Length</label>
                  <div class="input-group">
                    <input type="text" class="input" id="length" value="800;900;1000;1100;1200" placeholder="800;900;1000;1100;1200">
                    <div class="unit-display" id="length-unit">#{effective_unit}</div>
                  </div>
                  <div class="hint">Multi: 800;900;1000;1100;1200</div>
                </div>
                <div class="form-group">
                  <label class="checkbox-label">
                    <input type="checkbox" id="randomize-lengths">
                    🎲 Randomize Lengths
                  </label>
                  <div class="hint">Shuffle length values randomly</div>
                </div>
              </div>
              <div class="col">
                <div class="form-group">
                  <label class="label">Height</label>
                  <div class="input-group">
                    <input type="text" class="input" id="height" value="450;300;150" placeholder="450;300;150" onchange="updateStartRowOptions()">
                    <div class="unit-display" id="height-unit">#{effective_unit}</div>
                  </div>
                  <div class="hint">Multi: 450;300;150</div>
                </div>
                <div class="form-group">
                  <label class="checkbox-label">
                    <input type="checkbox" id="randomize-heights">
                    🎲 Randomize Heights
                  </label>
                  <div class="hint">Shuffle height values randomly</div>
                </div>
              </div>
            </div>
            
            <!-- Start Row Height -->
            <div class="form-group">
              <label class="label">Start Row Height</label>
              <select class="select" id="start-row-height">
                <option value="0">Start with 450 (1/3)</option>
                <option value="1">Start with 300 (2/3)</option>
                <option value="2" selected>Start with 150 (3/3)</option>
              </select>
              <div class="hint">Starting height for multi-value layouts</div>
            </div>
          </div>
          
          <!-- FIXED: Layout Direction -->
          <div class="section">
            <div class="section-title">🎯 Layout Starting Point (WORKING)</div>
            <div class="direction-grid">
              <div class="direction-btn" data-direction="top_left" onclick="selectDirection('top_left')">↖ TL</div>
              <div class="direction-btn" data-direction="top" onclick="selectDirection('top')">↑ Top</div>
              <div class="direction-btn" data-direction="top_right" onclick="selectDirection('top_right')">↗ TR</div>
              <div class="direction-btn" data-direction="left" onclick="selectDirection('left')">← Left</div>
              <div class="direction-btn active" data-direction="center" onclick="selectDirection('center')">⊙ Center</div>
              <div class="direction-btn" data-direction="right" onclick="selectDirection('right')">Right →</div>
              <div class="direction-btn" data-direction="bottom_left" onclick="selectDirection('bottom_left')">↙ BL</div>
              <div class="direction-btn" data-direction="bottom" onclick="selectDirection('bottom')">↓ Bottom</div>
              <div class="direction-btn" data-direction="bottom_right" onclick="selectDirection('bottom_right')">↘ BR</div>
            </div>
            <div class="hint">Layout will start from selected position</div>
          </div>
          
          <!-- Settings -->
          <div class="section">
            <div class="section-title">⚙️ Settings (DEFAULT VALUES)</div>
            <div class="row">
              <div class="col">
                <div class="form-group">
                  <label class="label">Thickness</label>
                  <div class="input-group">
                    <input type="number" class="input" id="thickness" value="20" min="1">
                    <div class="unit-display" id="thickness-unit">#{effective_unit}</div>
                  </div>
                </div>
              </div>
              <div class="col">
                <div class="form-group">
                  <label class="label">Pattern</label>
                  <select class="select" id="pattern-type">
                    <option value="running_bond">Running Bond</option>
                    <option value="stack_bond">Stack Bond</option>
                  </select>
                </div>
              </div>
            </div>
            
            <div class="row">
              <div class="col">
                <div class="form-group">
                  <label class="label">Joint Length</label>
                  <div class="input-group">
                    <input type="number" class="input" id="joint-length" value="3" min="0">
                    <div class="unit-display" id="joint-length-unit">#{effective_unit}</div>
                  </div>
                </div>
              </div>
              <div class="col">
                <div class="form-group">
                  <label class="label">Joint Width</label>
                  <div class="input-group">
                    <input type="number" class="input" id="joint-width" value="3" min="0">
                    <div class="unit-display" id="joint-width-unit">#{effective_unit}</div>
                  </div>
                </div>
              </div>
            </div>
            
            <div class="form-group">
              <label class="label">Material Name</label>
              <input type="text" class="input" id="color-name" value="CladzFinal-V002">
            </div>
          </div>
        </div>
        
        <script>
          let currentDirection = 'center';
          
          document.addEventListener('DOMContentLoaded', function() {
            console.log('V002 COMPLETE FIXED Dialog loaded - initializing...');
            loadPresetList();
            updateStartRowOptions();
          });
          
          // FIXED: Preset functions
          function loadPresetList() {
            console.log('Loading preset list...');
            try {
              if (typeof sketchup !== 'undefined') {
                sketchup.v002_load_presets();
              } else {
                window.location.href = 'skp:v002_load_presets@request';
              }
            } catch (error) {
              console.error('Error loading presets:', error);
            }
          }
          
          function addPresetToList(presetName) {
            console.log('Adding preset to list:', presetName);
            const select = document.getElementById('preset-select');
            const option = document.createElement('option');
            option.value = presetName;
            option.textContent = presetName.replace(/^V\\d+[A-Z]*-/, '').replace(/_/g, ' ');
            select.appendChild(option);
          }
          
          function clearPresetList() {
            console.log('Clearing preset list...');
            const select = document.getElementById('preset-select');
            select.innerHTML = '<option value="">Choose a preset...</option>';
          }
          
          function loadSelectedPreset() {
            const select = document.getElementById('preset-select');
            const presetName = select.value;
            
            if (!presetName) return;
            
            console.log('Loading preset:', presetName);
            
            try {
              if (typeof sketchup !== 'undefined') {
                sketchup.v002_load_preset(presetName);
              } else {
                window.location.href = 'skp:v002_load_preset@' + presetName;
              }
            } catch (error) {
              console.error('Error loading preset:', error);
            }
          }
          
          function setPresetValues(values) {
            console.log('Setting preset values:', values);
            
            if (values.length) document.getElementById('length').value = values.length;
            if (values.height) document.getElementById('height').value = values.height;
            if (values.thickness) document.getElementById('thickness').value = values.thickness;
            if (values.joint_length) document.getElementById('joint-length').value = values.joint_length;
            if (values.joint_width) document.getElementById('joint-width').value = values.joint_width;
            if (values.color_name) document.getElementById('color-name').value = values.color_name;
            
            updateStartRowOptions();
          }
          
          function savePreset() {
            const name = prompt('Enter preset name:');
            if (!name) return;
            
            const values = {
              name: name,
              length: document.getElementById('length').value,
              height: document.getElementById('height').value,
              thickness: document.getElementById('thickness').value,
              joint_length: document.getElementById('joint-length').value,
              joint_width: document.getElementById('joint-width').value,
              color_name: document.getElementById('color-name').value
            };
            
            try {
              if (typeof sketchup !== 'undefined') {
                sketchup.v002_save_preset(JSON.stringify(values));
              } else {
                window.location.href = 'skp:v002_save_preset@' + JSON.stringify(values);
              }
            } catch (error) {
              console.error('Error saving preset:', error);
            }
          }
          
          function deletePreset() {
            const select = document.getElementById('preset-select');
            const presetName = select.value;
            
            if (!presetName) {
              alert('Please select a preset to delete.');
              return;
            }
            
            if (!confirm('Delete preset "' + presetName + '"?')) return;
            
            try {
              if (typeof sketchup !== 'undefined') {
                sketchup.v002_delete_preset(presetName);
              } else {
                window.location.href = 'skp:v002_delete_preset@' + presetName;
              }
            } catch (error) {
              console.error('Error deleting preset:', error);
            }
          }
          
          function updateUnit() {
            const unit = document.getElementById('manual-unit').value;
            const displayUnit = unit === 'auto' ? '#{effective_unit}' : unit;
            
            document.querySelectorAll('.unit-display').forEach(el => {
              el.textContent = displayUnit;
            });
            
            if (unit !== 'auto') {
              setDefaultValues(displayUnit);
            }
          }
          
          function setDefaultValues(unit) {
            const defaults = {
              'mm': { length: '800;900;1000;1100;1200', height: '450;300;150', thickness: 20, joint: 3 },
              'cm': { length: '80;90;100;110;120', height: '45;30;15', thickness: 2, joint: 0.3 },
              'm': { length: '0.8;0.9;1.0;1.1;1.2', height: '0.45;0.3;0.15', thickness: 0.02, joint: 0.003 },
              'inches': { length: '32;36;40;44;48', height: '18;12;6', thickness: 0.8, joint: 0.12 },
              'feet': { length: '2.7;3.0;3.3;3.7;4.0', height: '1.5;1.0;0.5', thickness: 0.07, joint: 0.01 }
            };
            
            const values = defaults[unit] || defaults['mm'];
            
            document.getElementById('length').value = values.length;
            document.getElementById('height').value = values.height;
            document.getElementById('thickness').value = values.thickness;
            document.getElementById('joint-length').value = values.joint;
            document.getElementById('joint-width').value = values.joint;
            
            updateStartRowOptions();
          }
          
          function selectDirection(direction) {
            currentDirection = direction;
            
            document.querySelectorAll('.direction-btn').forEach(btn => {
              btn.classList.remove('active');
            });
            
            document.querySelector(`[data-direction="${direction}"]`).classList.add('active');
          }
          
          function updateStartRowOptions() {
            const heightInput = document.getElementById('height').value;
            const select = document.getElementById('start-row-height');
            
            select.innerHTML = '';
            
            if (heightInput.includes(';')) {
              const heights = heightInput.split(';').map(h => h.trim()).filter(h => h);
              heights.forEach((height, index) => {
                const option = document.createElement('option');
                option.value = index;
                option.textContent = `Start with ${height} (${index + 1}/${heights.length})`;
                if (index === 2) option.selected = true; // Default to third height (150)
                select.appendChild(option);
              });
            } else {
              const option = document.createElement('option');
              option.value = '0';
              option.textContent = `Single Height (${heightInput})`;
              select.appendChild(option);
            }
          }
          
          function generatePreview() {
            const values = {
              length: document.getElementById('length').value,
              height: document.getElementById('height').value,
              thickness: document.getElementById('thickness').value,
              joint_length: document.getElementById('joint-length').value,
              joint_width: document.getElementById('joint-width').value,
              color_name: document.getElementById('color-name').value,
              edge_handling: 'precise_cut',
              pattern_type: document.getElementById('pattern-type').value,
              layout_alignment: 'center',
              manual_unit: document.getElementById('manual-unit').value,
              layout_start_direction: currentDirection,
              start_row_height_index: document.getElementById('start-row-height').value,
              randomize_lengths: document.getElementById('randomize-lengths').checked,
              randomize_heights: document.getElementById('randomize-heights').checked,
              extension_uniform: '0.000',
              extension_top: '0.000',
              extension_right: '0.000',
              extension_bottom: '0.000',
              extension_left: '0.000'
            };
            
            try {
              if (typeof sketchup !== 'undefined') {
                sketchup.v002_preview(JSON.stringify(values));
              } else {
                window.location.href = 'skp:v002_preview@' + JSON.stringify(values);
              }
            } catch (error) {
              console.error('Error:', error);
            }
          }
          
          function commitLayout() {
            const values = {
              length: document.getElementById('length').value,
              height: document.getElementById('height').value,
              thickness: document.getElementById('thickness').value,
              joint_length: document.getElementById('joint-length').value,
              joint_width: document.getElementById('joint-width').value,
              color_name: document.getElementById('color-name').value,
              edge_handling: 'precise_cut',
              pattern_type: document.getElementById('pattern-type').value,
              layout_alignment: 'center',
              manual_unit: document.getElementById('manual-unit').value,
              layout_start_direction: currentDirection,
              start_row_height_index: document.getElementById('start-row-height').value,
              randomize_lengths: document.getElementById('randomize-lengths').checked,
              randomize_heights: document.getElementById('randomize-heights').checked,
              extension_uniform: '0.000',
              extension_top: '0.000',
              extension_right: '0.000',
              extension_bottom: '0.000',
              extension_left: '0.000'
            };
            
            try {
              if (typeof sketchup !== 'undefined') {
                sketchup.v002_commit(JSON.stringify(values));
              } else {
                window.location.href = 'skp:v002_commit@' + JSON.stringify(values);
              }
            } catch (error) {
              console.error('Error:', error);
            }
          }
          
          console.log('CladzFinal V002 COMPLETE FIXED loaded: 2024-12-13 16:35');
        </script>
      </body>
      </html>
    HTML
    
    html
  end
  
end

puts "✅ CladzFinal V002 COMPLETE FIXED - Dialog loaded!"