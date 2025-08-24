# ENHANCED BURGER GENERATOR V5 - ADVANCED PREVIEW DIALOG
# Version: v002 (Advanced Preview Edition)
# Unique Tag: BURGGEN_V002_20250118_1400
# NEW: Center starting position, Advanced dialog with preview, Navigation support
# NEW: Separate Preview and Generate buttons with interactive workflow

require 'sketchup.rb'

module EnhancedBurgerGeneratorV5_Advanced
  
  VERSION = "v002"
  
  # Copy of essential OOB geometry tools
  module GeomTools
    def self.copyFace(face, vec, dist, ents, mater)
      ov = []
      vec.length = dist if dist != 0
      face.outer_loop.vertices.each do |v|
        if dist != 0
          ov.push(v.position.offset(vec))
        else
          ov.push(v.position)
        end
      end
      
      outer_face = ents.add_face ov
      
      inner_faces = []
      if face.loops.length > 1
        il = face.loops
        il.shift
        il.each do |loop|
          ov = []
          loop.vertices.each do |v|
            if dist != 0
              ov.push(v.position.offset(vec))
            else
              ov.push(v.position)
            end
          end
          inner_face = ents.add_face ov
          inner_faces.push(inner_face)
        end
        inner_faces.each do |f|
          f.erase!
        end
      end
      outer_face.material = mater if mater
      return outer_face
    end
    
    def self.getLongestEdge(face)
      oloop = face.outer_loop
      lmax = 0.0
      edgemax = nil
      oloop.edges.each do |edge|
        if edge.length > lmax
          lmax = edge.length
          edgemax = edge
        end
      end
      return edgemax
    end
    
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
  
  # Add a face at specific position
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
  
  # Check if face is a 610mm width AND 800mm height piece (patty piece only)
  def self.is_patty_piece?(face, unit_conversion)
    return false unless face && face.valid?
    
    begin
      bounds = face.bounds
      face_width_mm = (bounds.max.x - bounds.min.x) / unit_conversion
      face_height_mm = (bounds.max.y - bounds.min.y) / unit_conversion
      
      # Check for 610mm width (605-615mm tolerance)
      width_match = face_width_mm >= 605 && face_width_mm <= 615
      
      # Check for 800mm height (795-805mm tolerance) - ONLY patty pieces
      height_match = face_height_mm >= 795 && face_height_mm <= 805
      
      return width_match && height_match
      
    rescue => e
      return false
    end
  end
  
  # Cut 610mm piece into exactly 300mm + 300mm pieces
  def self.cut_bun_into_patties(face, unit_conversion)
    return false unless face && face.valid?
    
    begin
      bounds = face.bounds
      face_width = bounds.max.x - bounds.min.x
      
      # Calculate exact 300mm pieces
      patty_width_su = 300.0 * unit_conversion  # Exactly 300mm
      spacer_distance_su = 10.0 * unit_conversion  # Fixed 10mm spacer
      
      # Position the two 300mm pieces with 10mm spacer
      left_start = bounds.min.x
      left_end = left_start + patty_width_su
      
      right_start = left_end + spacer_distance_su
      right_end = right_start + patty_width_su
      
      # Get face boundaries
      min_y = bounds.min.y
      max_y = bounds.max.y
      min_z = bounds.min.z
      max_z = bounds.max.z
      
      # Validate dimensions to prevent duplicate points
      if (left_end - left_start).abs < 0.001 || (right_end - right_start).abs < 0.001 || (max_y - min_y).abs < 0.001
        return false
      end
      
      # Create left piece (exactly 300mm)
      left_points = [
        Geom::Point3d.new(left_start, min_y, min_z),
        Geom::Point3d.new(left_end, min_y, min_z),
        Geom::Point3d.new(left_end, max_y, min_z),
        Geom::Point3d.new(left_start, max_y, min_z)
      ]
      
      # Create right piece (exactly 300mm)
      right_points = [
        Geom::Point3d.new(right_start, min_y, min_z),
        Geom::Point3d.new(right_end, min_y, min_z),
        Geom::Point3d.new(right_end, max_y, min_z),
        Geom::Point3d.new(right_start, max_y, min_z)
      ]
      
      # Validate points are not duplicates
      left_points.each_with_index do |point, i|
        next_point = left_points[(i + 1) % left_points.length]
        if point.distance(next_point) < 0.001
          return false
        end
      end
      
      right_points.each_with_index do |point, i|
        next_point = right_points[(i + 1) % right_points.length]
        if point.distance(next_point) < 0.001
          return false
        end
      end
      
      # Get original properties
      original_material = face.material
      original_back_material = face.back_material
      face_thickness = max_z - min_z
      entities = face.parent.entities
      
      # Remove original face
      entities.erase_entities(face)
      
      # Create left piece
      begin
        left_face = entities.add_face(left_points)
        if left_face
          left_face.material = original_material
          left_face.back_material = original_back_material
          
          if face_thickness > 0.001
            left_face.pushpull(face_thickness)
          end
        end
      rescue => e
        # Silent error handling
      end
      
      # Create right piece
      begin
        right_face = entities.add_face(right_points)
        if right_face
          right_face.material = original_material
          right_face.back_material = original_back_material
          
          if face_thickness > 0.001
            right_face.pushpull(face_thickness)
          end
        end
      rescue => e
        # Silent error handling
      end
      
      return true
      
    rescue => e
      return false
    end
  end
  
  # FIXED: Calculate combined bounding box for multiple faces (no individual extensions)
  def self.calculate_multi_face_bounds(faces)
    return nil if faces.empty?
    
    # Initialize bounds with first face
    first_face = faces.first
    vertices = first_face.vertices
    
    min_x = vertices.map { |v| v.position.x }.min
    max_x = vertices.map { |v| v.position.x }.max
    min_y = vertices.map { |v| v.position.y }.min
    max_y = vertices.map { |v| v.position.y }.max
    min_z = vertices.map { |v| v.position.z }.min
    max_z = vertices.map { |v| v.position.z }.max
    
    # Expand bounds to include all other faces (NO INDIVIDUAL EXTENSIONS)
    faces[1..-1].each do |face|
      face.vertices.each do |vertex|
        pos = vertex.position
        min_x = pos.x if pos.x < min_x
        max_x = pos.x if pos.x > max_x
        min_y = pos.y if pos.y < min_y
        max_y = pos.y if pos.y > max_y
        min_z = pos.z if pos.z < min_z
        max_z = pos.z if pos.z > max_z
      end
    end
    
    {
      min_x: min_x, max_x: max_x,
      min_y: min_y, max_y: max_y,
      min_z: min_z, max_z: max_z,
      width: max_x - min_x,
      height: max_y - min_y,
      mean_z: (min_z + max_z) / 2.0
    }
  end
  
  # Check if a point is inside any of the selected faces
  def self.point_inside_faces?(point, faces)
    faces.each do |face|
      # Project point onto face plane and check if inside
      begin
        result = face.classify_point(point)
        if result == Sketchup::Face::PointInside || result == Sketchup::Face::PointOnEdge || result == Sketchup::Face::PointOnVertex
          return true
        end
      rescue
        # If classify_point fails, use alternative method
        # Check if point is roughly at same Z level and within face bounds
        face_bounds = face.bounds
        if point.z.between?(face_bounds.min.z - 0.1, face_bounds.max.z + 0.1) &&
           point.x.between?(face_bounds.min.x, face_bounds.max.x) &&
           point.y.between?(face_bounds.min.y, face_bounds.max.y)
          return true
        end
      end
    end
    false
  end
  
  # Check if a rectangular pattern piece intersects with any selected face
  def self.pattern_piece_intersects_faces?(piece_bounds, faces)
    # Check corners and center of pattern piece
    test_points = [
      Geom::Point3d.new(piece_bounds[:min_x], piece_bounds[:min_y], piece_bounds[:z]),
      Geom::Point3d.new(piece_bounds[:max_x], piece_bounds[:min_y], piece_bounds[:z]),
      Geom::Point3d.new(piece_bounds[:max_x], piece_bounds[:max_y], piece_bounds[:z]),
      Geom::Point3d.new(piece_bounds[:min_x], piece_bounds[:max_y], piece_bounds[:z]),
      Geom::Point3d.new((piece_bounds[:min_x] + piece_bounds[:max_x])/2, (piece_bounds[:min_y] + piece_bounds[:max_y])/2, piece_bounds[:z])
    ]
    
    # If any test point is inside faces, keep the piece
    test_points.each do |point|
      return true if point_inside_faces?(point, faces)
    end
    
    false
  end
  
  # Store current configuration for preview/generate workflow
  @@current_config = nil
  @@preview_group = nil
  
  # Show advanced configuration dialog with preview functionality
  def self.show_advanced_configuration_dialog
    model = Sketchup.active_model
    selection = model.selection
    
    if selection.empty?
      UI.messagebox("Please select one or more faces to apply the Enhanced Burger Pattern to!")
      return
    end
    
    # Find all faces in selection
    faces = []
    selection.each do |entity|
      if entity.is_a?(Sketchup::Face)
        faces << entity
      end
    end
    
    if faces.empty?
      UI.messagebox("Please select one or more faces to apply the Enhanced Burger Pattern to!")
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
    
    # Create advanced HTML dialog
    create_advanced_dialog(faces, unit_conversion, unit_name)
  end
  
  # Create advanced HTML dialog with preview functionality
  def self.create_advanced_dialog(faces, unit_conversion, unit_name)
    # Create dialog
    dialog = UI::HtmlDialog.new(
      {
        :dialog_title => "🍔 Enhanced Burger Generator V5 Advanced (#{VERSION}) [TAG: BURGGEN_V002_20250118_1400]",
        :preferences_key => "BurgerGeneratorV5Advanced",
        :scrollable => true,
        :resizable => true,
        :width => 600,
        :height => 800,
        :left => 200,
        :top => 200,
        :min_width => 500,
        :min_height => 600,
        :max_width => 1000,
        :max_height => 1200,
        :style => UI::HtmlDialog::STYLE_DIALOG
      }
    )
    
    # Store faces for later use
    @@current_faces = faces
    @@current_unit_conversion = unit_conversion
    @@current_unit_name = unit_name
    
    # Calculate bounds for display
    bounds = calculate_multi_face_bounds(faces)
    total_area_mm2 = (bounds[:width] / unit_conversion) * (bounds[:height] / unit_conversion)
    
    # Create HTML content
    html_content = create_dialog_html(faces.length, total_area_mm2.round(0), unit_name)
    
    dialog.set_html(html_content)
    
    # Add callbacks for dialog interactions
    setup_dialog_callbacks(dialog)
    
    # Show dialog
    dialog.show
    
    # Store dialog reference
    @@current_dialog = dialog
  end
  
  # Create HTML content for the advanced dialog
  def self.create_dialog_html(face_count, total_area, unit_name)
    html = <<-HTML
<!DOCTYPE html>
<html>
<head>
    <meta charset="UTF-8">
    <title>Enhanced Burger Generator V5 Advanced</title>
    <style>
        body {
            font-family: 'Segoe UI', Tahoma, Geneva, Verdana, sans-serif;
            margin: 0;
            padding: 20px;
            background: linear-gradient(135deg, #667eea 0%, #764ba2 100%);
            color: #333;
            min-height: 100vh;
        }
        
        .container {
            background: white;
            border-radius: 15px;
            padding: 25px;
            box-shadow: 0 10px 30px rgba(0,0,0,0.2);
            max-width: 100%;
        }
        
        .header {
            text-align: center;
            margin-bottom: 25px;
            padding-bottom: 15px;
            border-bottom: 2px solid #667eea;
        }
        
        .header h1 {
            color: #667eea;
            margin: 0;
            font-size: 24px;
        }
        
        .header .version {
            color: #666;
            font-size: 12px;
            margin-top: 5px;
        }
        
        .info-panel {
            background: #f8f9fa;
            border-radius: 10px;
            padding: 15px;
            margin-bottom: 20px;
            border-left: 4px solid #28a745;
        }
        
        .form-group {
            margin-bottom: 20px;
        }
        
        .form-group label {
            display: block;
            margin-bottom: 5px;
            font-weight: 600;
            color: #555;
        }
        
        .form-group select,
        .form-group input {
            width: 100%;
            padding: 10px;
            border: 2px solid #ddd;
            border-radius: 8px;
            font-size: 14px;
            transition: border-color 0.3s;
        }
        
        .form-group select:focus,
        .form-group input:focus {
            outline: none;
            border-color: #667eea;
        }
        
        .form-row {
            display: flex;
            gap: 15px;
        }
        
        .form-row .form-group {
            flex: 1;
        }
        
        .button-group {
            display: flex;
            gap: 15px;
            margin-top: 30px;
        }
        
        .btn {
            flex: 1;
            padding: 15px 20px;
            border: none;
            border-radius: 8px;
            font-size: 16px;
            font-weight: 600;
            cursor: pointer;
            transition: all 0.3s;
        }
        
        .btn-preview {
            background: #17a2b8;
            color: white;
        }
        
        .btn-preview:hover {
            background: #138496;
            transform: translateY(-2px);
        }
        
        .btn-generate {
            background: #28a745;
            color: white;
        }
        
        .btn-generate:hover {
            background: #218838;
            transform: translateY(-2px);
        }
        
        .btn-clear {
            background: #dc3545;
            color: white;
        }
        
        .btn-clear:hover {
            background: #c82333;
            transform: translateY(-2px);
        }
        
        .preview-info {
            background: #e7f3ff;
            border: 1px solid #b3d9ff;
            border-radius: 8px;
            padding: 15px;
            margin-top: 20px;
            display: none;
        }
        
        .preview-info.show {
            display: block;
        }
        
        .help-text {
            font-size: 12px;
            color: #666;
            margin-top: 5px;
        }
        
        .pattern-preview {
            background: #f8f9fa;
            border: 1px solid #dee2e6;
            border-radius: 8px;
            padding: 15px;
            margin-top: 15px;
            font-family: monospace;
            font-size: 12px;
        }
    </style>
</head>
<body>
    <div class="container">
        <div class="header">
            <h1>🍔 Enhanced Burger Generator V5 Advanced</h1>
            <div class="version">Version: v002 | Tag: BURGGEN_V002_20250118_1400</div>
        </div>
        
        <div class="info-panel">
            <strong>🎯 Selected Faces:</strong> #{face_count} faces<br>
            <strong>📐 Combined Area:</strong> #{total_area} mm²<br>
            <strong>🍪 Mode:</strong> Cookie Cutter Pattern (trimmed to face shapes)<br>
            <strong>✨ New:</strong> Center starting position, Live preview, Navigation support
        </div>
        
        <form id="burgerForm">
            <div class="form-group">
                <label for="layoutPosition">Layout Position:</label>
                <select id="layoutPosition">
                    <option value="Above Face">Above Face</option>
                    <option value="Below Face">Below Face</option>
                    <option value="On Face">On Face</option>
                </select>
            </div>
            
            <div class="form-group">
                <label for="startingCorner">Starting Corner:</label>
                <select id="startingCorner">
                    <option value="Bottom-Left">Bottom-Left</option>
                    <option value="Bottom-Right">Bottom-Right</option>
                    <option value="Top-Left">Top-Left</option>
                    <option value="Top-Right">Top-Right</option>
                    <option value="Center">🎯 Center (NEW)</option>
                </select>
                <div class="help-text">NEW: Center option starts layout from the center of the face</div>
            </div>
            
            <div class="form-row">
                <div class="form-group">
                    <label for="heightPattern">Height Pattern (#{unit_name}):</label>
                    <input type="text" id="heightPattern" value="800;300;800;300;100" placeholder="800;300;800">
                    <div class="help-text">Semicolon or comma separated values</div>
                </div>
                <div class="form-group">
                    <label for="lengthPattern">Length Pattern (#{unit_name}):</label>
                    <input type="text" id="lengthPattern" value="605" placeholder="605;300;605">
                    <div class="help-text">Semicolon or comma separated values</div>
                </div>
            </div>
            
            <div class="form-row">
                <div class="form-group">
                    <label for="extLeft">Extension Left (#{unit_name}):</label>
                    <input type="number" id="extLeft" value="0" step="0.1">
                </div>
                <div class="form-group">
                    <label for="extRight">Extension Right (#{unit_name}):</label>
                    <input type="number" id="extRight" value="0" step="0.1">
                </div>
            </div>
            
            <div class="form-row">
                <div class="form-group">
                    <label for="extTop">Extension Top (#{unit_name}):</label>
                    <input type="number" id="extTop" value="0" step="0.1">
                </div>
                <div class="form-group">
                    <label for="extBottom">Extension Bottom (#{unit_name}):</label>
                    <input type="number" id="extBottom" value="0" step="0.1">
                </div>
            </div>
            
            <div class="form-row">
                <div class="form-group">
                    <label for="thickness">Thickness (#{unit_name}):</label>
                    <input type="number" id="thickness" value="30" step="0.1">
                </div>
                <div class="form-group">
                    <label for="materialName">Material Name:</label>
                    <input type="text" id="materialName" value="Enhanced-Burger-V5">
                </div>
            </div>
            
            <div class="form-row">
                <div class="form-group">
                    <label for="jointLength">Joint Length (#{unit_name}):</label>
                    <input type="number" id="jointLength" value="3" step="0.1">
                </div>
                <div class="form-group">
                    <label for="jointWidth">Joint Width (#{unit_name}):</label>
                    <input type="number" id="jointWidth" value="3" step="0.1">
                </div>
            </div>
            
            <div class="pattern-preview" id="patternPreview">
                Pattern preview will appear here...
            </div>
            
            <div class="button-group">
                <button type="button" class="btn btn-preview" onclick="generatePreview()">
                    🔍 Generate Preview
                </button>
                <button type="button" class="btn btn-generate" onclick="generateLayout()">
                    🚀 Generate Layout
                </button>
                <button type="button" class="btn btn-clear" onclick="clearPreview()">
                    🗑️ Clear Preview
                </button>
            </div>
            
            <div class="preview-info" id="previewInfo">
                <strong>Preview Mode Active:</strong><br>
                • You can navigate around the model while this dialog is open<br>
                • Use the preview to test your settings before final generation<br>
                • Click "Generate Layout" when you're satisfied with the preview
            </div>
        </form>
    </div>
    
    <script>
        // Update pattern preview when inputs change
        function updatePatternPreview() {
            const heightPattern = document.getElementById('heightPattern').value;
            const lengthPattern = document.getElementById('lengthPattern').value;
            const startingCorner = document.getElementById('startingCorner').value;
            const layoutPosition = document.getElementById('layoutPosition').value;
            
            const preview = document.getElementById('patternPreview');
            preview.innerHTML = `
                <strong>Configuration Preview:</strong><br>
                Starting Corner: ${startingCorner}<br>
                Layout Position: ${layoutPosition}<br>
                Height Pattern: [${heightPattern.replace(/[;,]/g, ', ')}]<br>
                Length Pattern: [${lengthPattern.replace(/[;,]/g, ', ')}]<br>
                <br>
                <em>Click "Generate Preview" to see the actual layout in SketchUp</em>
            `;
        }
        
        // Add event listeners to update preview
        document.addEventListener('DOMContentLoaded', function() {
            const inputs = ['heightPattern', 'lengthPattern', 'startingCorner', 'layoutPosition'];
            inputs.forEach(id => {
                document.getElementById(id).addEventListener('change', updatePatternPreview);
                document.getElementById(id).addEventListener('input', updatePatternPreview);
            });
            updatePatternPreview();
        });
        
        function generatePreview() {
            const config = getFormData();
            sketchup.generatePreview(JSON.stringify(config));
            document.getElementById('previewInfo').classList.add('show');
        }
        
        function generateLayout() {
            const config = getFormData();
            sketchup.generateLayout(JSON.stringify(config));
        }
        
        function clearPreview() {
            sketchup.clearPreview();
            document.getElementById('previewInfo').classList.remove('show');
        }
        
        function getFormData() {
            return {
                layoutPosition: document.getElementById('layoutPosition').value,
                startingCorner: document.getElementById('startingCorner').value,
                heightPattern: document.getElementById('heightPattern').value,
                lengthPattern: document.getElementById('lengthPattern').value,
                extLeft: parseFloat(document.getElementById('extLeft').value) || 0,
                extRight: parseFloat(document.getElementById('extRight').value) || 0,
                extTop: parseFloat(document.getElementById('extTop').value) || 0,
                extBottom: parseFloat(document.getElementById('extBottom').value) || 0,
                thickness: parseFloat(document.getElementById('thickness').value) || 30,
                jointLength: parseFloat(document.getElementById('jointLength').value) || 3,
                jointWidth: parseFloat(document.getElementById('jointWidth').value) || 3,
                materialName: document.getElementById('materialName').value || 'Enhanced-Burger-V5'
            };
        }
    </script>
</body>
</html>
HTML
    
    return html
  end
  
  # Setup dialog callbacks
  def self.setup_dialog_callbacks(dialog)
    # Generate preview callback
    dialog.add_action_callback("generatePreview") do |action_context, config_json|
      begin
        config = JSON.parse(config_json)
        generate_preview_layout(config)
      rescue => e
        puts "Error generating preview: #{e.message}"
        UI.messagebox("Error generating preview: #{e.message}")
      end
    end
    
    # Generate final layout callback
    dialog.add_action_callback("generateLayout") do |action_context, config_json|
      begin
        config = JSON.parse(config_json)
        generate_final_layout(config)
        dialog.close
      rescue => e
        puts "Error generating layout: #{e.message}"
        UI.messagebox("Error generating layout: #{e.message}")
      end
    end
    
    # Clear preview callback
    dialog.add_action_callback("clearPreview") do |action_context|
      clear_preview_layout
    end
  end
  
  # Generate preview layout (temporary, with different material)
  def self.generate_preview_layout(config)
    # Clear any existing preview
    clear_preview_layout
    
    # Parse configuration
    layout_position = config['layoutPosition']
    starting_corner = config['startingCorner']
    height_pattern_input = config['heightPattern']
    length_pattern_input = config['lengthPattern']
    ext_left = config['extLeft']
    ext_right = config['extRight']
    ext_top = config['extTop']
    ext_bottom = config['extBottom']
    thickness = config['thickness']
    joint_length = config['jointLength']
    joint_width = config['jointWidth']
    material_name = config['materialName'] + "-PREVIEW"
    
    # Parse patterns
    height_pattern = height_pattern_input.split(/[;,]/).map { |v| v.strip.to_f }.reject { |v| v <= 0 }
    length_pattern = length_pattern_input.split(/[;,]/).map { |v| v.strip.to_f }.reject { |v| v <= 0 }
    
    if height_pattern.empty? || length_pattern.empty?
      UI.messagebox("Please enter at least one valid value for both height and length patterns.")
      return
    end
    
    # Create extensions hash
    extensions = {
      left: ext_left,
      right: ext_right,
      top: ext_top,
      bottom: ext_bottom
    }
    
    # Generate preview with special material
    model = Sketchup.active_model
    model.start_operation("Enhanced Burger Generator V5 Preview", true)
    
    begin
      @@preview_group = generate_multi_face_pattern(
        @@current_faces, 
        layout_position, 
        starting_corner, 
        height_pattern, 
        length_pattern, 
        extensions, 
        thickness, 
        joint_length, 
        joint_width, 
        material_name, 
        @@current_unit_conversion,
        true  # Preview mode
      )
      
      model.commit_operation
      puts "🔍 Preview generated successfully"
      
    rescue => e
      model.abort_operation
      puts "Error generating preview: #{e.message}"
    end
  end
  
  # Generate final layout
  def self.generate_final_layout(config)
    # Clear preview first
    clear_preview_layout
    
    # Parse configuration
    layout_position = config['layoutPosition']
    starting_corner = config['startingCorner']
    height_pattern_input = config['heightPattern']
    length_pattern_input = config['lengthPattern']
    ext_left = config['extLeft']
    ext_right = config['extRight']
    ext_top = config['extTop']
    ext_bottom = config['extBottom']
    thickness = config['thickness']
    joint_length = config['jointLength']
    joint_width = config['jointWidth']
    material_name = config['materialName']
    
    # Parse patterns
    height_pattern = height_pattern_input.split(/[;,]/).map { |v| v.strip.to_f }.reject { |v| v <= 0 }
    length_pattern = length_pattern_input.split(/[;,]/).map { |v| v.strip.to_f }.reject { |v| v <= 0 }
    
    if height_pattern.empty? || length_pattern.empty?
      UI.messagebox("Please enter at least one valid value for both height and length patterns.")
      return
    end
    
    # Create extensions hash
    extensions = {
      left: ext_left,
      right: ext_right,
      top: ext_top,
      bottom: ext_bottom
    }
    
    # Generate final layout
    model = Sketchup.active_model
    model.start_operation("Enhanced Burger Generator V5 Final Layout (#{VERSION}) [TAG: BURGGEN_V002_20250118_1400]", true)
    
    begin
      result_group = generate_multi_face_pattern(
        @@current_faces, 
        layout_position, 
        starting_corner, 
        height_pattern, 
        length_pattern, 
        extensions, 
        thickness, 
        joint_length, 
        joint_width, 
        material_name, 
        @@current_unit_conversion,
        false  # Final mode
      )
      
      if result_group
        # Auto-cut patty pieces
        cut_count = auto_cut_bun_pieces(result_group, @@current_unit_conversion)
        
        model.commit_operation
        puts "🚀 Final layout generated successfully"
        UI.messagebox("Layout generated successfully!\n#{cut_count} patty pieces were automatically cut.")
      else
        model.abort_operation
        UI.messagebox("Error generating final layout")
      end
      
    rescue => e
      model.abort_operation
      puts "Error generating final layout: #{e.message}"
      UI.messagebox("Error generating final layout: #{e.message}")
    end
  end
  
  # Clear preview layout
  def self.clear_preview_layout
    if @@preview_group && @@preview_group.valid?
      model = Sketchup.active_model
      model.start_operation("Clear Preview", true)
      @@preview_group.erase!
      @@preview_group = nil
      model.commit_operation
      puts "🗑️ Preview cleared"
    end
  end
  
  # Calculate starting position and generation direction (ENHANCED with Center option)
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
    when "Center"
      return { offset: [face_width/2.0, face_height/2.0], x_dir: 1, y_dir: 1, center_mode: true }
    else
      return { offset: [0.0, 0.0], x_dir: 1, y_dir: 1 }  # Default to bottom-left
    end
  end
  
  # Generate pattern for multiple faces with cookie cutter trimming (ENHANCED)
  def self.generate_multi_face_pattern(faces, layout_position, starting_corner, height_pattern, length_pattern, extensions, thickness, joint_length, joint_width, material_name, unit_conversion, preview_mode = false)
    
    # Create main group
    main_group = faces.first.parent.entities.add_group
    group_name = preview_mode ? "PREVIEW-Enhanced-Burger-V5-#{VERSION}" : "Enhanced-Burger-V5-#{VERSION} [TAG: BURGGEN_V002_20250118_1400]"
    main_group.name = group_name
    
    # Get face normal (use first face as reference)
    normal = faces.first.normal
    normal.normalize!
    
    # Always use world coordinate system for horizontal rows
    vect_x = Geom::Vector3d.new(1, 0, 0)  # Always X direction (horizontal)
    vect_y = Geom::Vector3d.new(0, 1, 0)  # Always Y direction (vertical)
    vect_z = normal
    
    # Handle "On Face" layout position
    if layout_position == "On Face"
      offset_vector = Geom::Vector3d.new(normal.x * 0.001, normal.y * 0.001, normal.z * 0.001)
      vect_z = offset_vector
    elsif layout_position == "Below Face"
      vect_z = normal.reverse
    end
    
    # Calculate combined bounding box
    bounds = calculate_multi_face_bounds(faces)
    
    # Apply extensions to OVERALL bounding box only
    extended_min_x = bounds[:min_x] - extensions[:left] * unit_conversion
    extended_max_x = bounds[:max_x] + extensions[:right] * unit_conversion
    extended_min_y = bounds[:min_y] - extensions[:bottom] * unit_conversion
    extended_max_y = bounds[:max_y] + extensions[:top] * unit_conversion
    
    # Calculate extended dimensions
    face_width = extended_max_x - extended_min_x
    face_height = extended_max_y - extended_min_y
    
    # Get starting configuration (ENHANCED with Center support)
    start_config = calculate_starting_config(starting_corner, face_width, face_height)
    start_x = start_config[:offset][0]
    start_y = start_config[:offset][1]
    x_direction = start_config[:x_dir]
    y_direction = start_config[:y_dir]
    center_mode = start_config[:center_mode] || false
    
    # Convert patterns to SketchUp units
    height_pattern_su = height_pattern.map { |h| h * unit_conversion }
    length_pattern_su = length_pattern.map { |l| l * unit_conversion }
    thickness_su = thickness * unit_conversion
    joint_length_su = joint_length * unit_conversion
    joint_width_su = joint_width * unit_conversion
    
    # Create transformation matrix
    corner_point = Geom::Point3d.new(extended_min_x + start_x, extended_min_y + start_y, bounds[:mean_z])
    mat_corner = Geom::Transformation.new(vect_x, vect_y, vect_z, corner_point)
    
    # Create material (with preview indicator)
    material = create_materials(material_name)
    if preview_mode
      # Make preview material semi-transparent
      material.alpha = 0.7
    end
    
    # Enhanced console log
    puts "||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||"
    puts "===============------------START-----------============="
    puts "🍔 ENHANCED BURGER GENERATOR V5 ADVANCED (#{VERSION}) [TAG: BURGGEN_V002_20250118_1400]:"
    puts "🎯 Selected Faces: #{faces.length} faces"
    puts "🍪 Cookie Cutter Mode: Pattern trimmed to face shapes"
    puts "✨ NEW: Center starting position support"
    puts "🔍 Mode: #{preview_mode ? 'PREVIEW' : 'FINAL GENERATION'}"
    
    height_pattern_mm = height_pattern.map { |h| h.round(0) }
    length_pattern_mm = length_pattern.map { |l| l.round(0) }
    puts "🦒 Height Pattern: #{height_pattern_mm.join(';')} mm"
    puts "📏 Length Pattern: #{length_pattern_mm.join(';')} mm"
    puts "📍 Starting Corner: #{starting_corner}#{center_mode ? ' (CENTER MODE)' : ''}"
    puts "↔️ Generation Direction: X=#{x_direction > 0 ? 'Right' : 'Left'}, Y=#{y_direction > 0 ? 'Up' : 'Down'}"
    
    # Generate pattern
    created_faces = []
    trimmed_faces = 0
    
    if center_mode
      # CENTER MODE: Generate pattern radiating from center
      created_faces, trimmed_faces = generate_center_pattern(
        main_group, faces, extended_min_x, extended_min_y, start_x, start_y,
        face_width, face_height, length_pattern_su, height_pattern_su,
        joint_length_su, joint_width_su, mat_corner, material, thickness_su, bounds
      )
    else
      # CORNER MODE: Generate pattern from corner
      created_faces, trimmed_faces = generate_corner_pattern(
        main_group, faces, extended_min_x, extended_min_y, start_x, start_y,
        face_width, face_height, length_pattern_su, height_pattern_su,
        joint_length_su, joint_width_su, mat_corner, material, thickness_su,
        x_direction, y_direction, bounds
      )
    end
    
    puts "ENHANCED BURGER GENERATOR V5 (#{VERSION}): Generated #{created_faces.length} faces (#{trimmed_faces} pieces trimmed by cookie cutter)"
    puts "===============------------END-----------============="
    
    return main_group
  end
  
  # Generate pattern from center (FIXED - now fills entire area like corner mode)
  def self.generate_center_pattern(main_group, faces, extended_min_x, extended_min_y, start_x, start_y, face_width, face_height, length_pattern_su, height_pattern_su, joint_length_su, joint_width_su, mat_corner, material, thickness_su, bounds)
    created_faces = []
    trimmed_faces = 0
    
    # FIXED: Use the same algorithm as corner mode but adjust starting position to center the pattern
    # Calculate total pattern dimensions for one complete cycle
    total_pattern_width = length_pattern_su.sum + (length_pattern_su.length - 1) * joint_length_su
    total_pattern_height = height_pattern_su.sum + (height_pattern_su.length - 1) * joint_width_su
    
    # Calculate how many complete pattern cycles fit in each direction
    cycles_x = (face_width / total_pattern_width).floor
    cycles_y = (face_height / total_pattern_height).floor
    
    # Calculate actual used dimensions
    used_width = cycles_x * total_pattern_width
    used_height = cycles_y * total_pattern_height
    
    # Center the pattern by adjusting start position
    center_offset_x = (face_width - used_width) / 2.0
    center_offset_y = (face_height - used_height) / 2.0
    
    # Generate pattern using corner algorithm but with center offset
    row_index = 0
    pos_y = center_offset_y
    
    while pos_y < face_height
      current_height = height_pattern_su[row_index % height_pattern_su.length]
      
      # Check bounds
      if (pos_y + current_height) > face_height
        current_height = face_height - pos_y
        if current_height < (10.0 * get_unit_conversion)
          break
        end
      end
      
      col_index = 0
      pos_x = center_offset_x
      
      while pos_x < face_width
        current_length = length_pattern_su[col_index % length_pattern_su.length]
        
        # Check bounds
        if (pos_x + current_length) > face_width
          current_length = face_width - pos_x
          if current_length < (10.0 * get_unit_conversion)
            break
          end
        end
        
        # COOKIE CUTTER CHECK
        piece_bounds = {
          min_x: extended_min_x + start_x + pos_x,
          max_x: extended_min_x + start_x + pos_x + current_length,
          min_y: extended_min_y + start_y + pos_y,
          max_y: extended_min_y + start_y + pos_y + current_height,
          z: bounds[:mean_z]
        }
        
        if pattern_piece_intersects_faces?(piece_bounds, faces)
          # Create face element
          new_face = add_face(pos_x, pos_y, current_length, current_height, mat_corner, main_group.entities)
          
          if new_face
            new_face.material = material
            new_face.back_material = material
            created_faces << new_face
            
            # Add thickness
            if thickness_su > 0.001
              begin
                new_face.pushpull(thickness_su)
              rescue => e
                # Silent error handling
              end
            end
          end
        else
          trimmed_faces += 1
        end
        
        pos_x += current_length + joint_length_su
        col_index += 1
        
        # Stop if we've reached the boundary
        if pos_x >= face_width
          break
        end
      end
      
      pos_y += current_height + joint_width_su
      row_index += 1
      
      # Stop if we've reached the boundary
      if pos_y >= face_height
        break
      end
    end
    
    return [created_faces, trimmed_faces]
  end
  
  # Generate pattern from corner (EXISTING)
  def self.generate_corner_pattern(main_group, faces, extended_min_x, extended_min_y, start_x, start_y, face_width, face_height, length_pattern_su, height_pattern_su, joint_length_su, joint_width_su, mat_corner, material, thickness_su, x_direction, y_direction, bounds)
    created_faces = []
    trimmed_faces = 0
    
    # Generate rows based on direction
    row_index = 0
    pos_y = 0.0
    while (y_direction > 0 ? pos_y < face_height : pos_y > -face_height)
      current_height = height_pattern_su[row_index % height_pattern_su.length]
      
      # Check bounds based on direction
      if y_direction > 0
        if (pos_y + current_height) > face_height
          current_height = face_height - pos_y
          if current_height < (10.0 * get_unit_conversion)
            break
          end
        end
      else
        if (pos_y - current_height) < -face_height
          current_height = face_height + pos_y
          if current_height < (10.0 * get_unit_conversion)
            break
          end
        end
      end
      
      col_index = 0
      row_pos_x = 0.0
      while (x_direction > 0 ? row_pos_x < face_width : row_pos_x > -face_width)
        current_length = length_pattern_su[col_index % length_pattern_su.length]
        
        # Check bounds based on direction
        if x_direction > 0
          if (row_pos_x + current_length) > face_width
            current_length = face_width - row_pos_x
            if current_length < (10.0 * get_unit_conversion)
              break
            end
          end
        else
          if (row_pos_x - current_length) < -face_width
            current_length = face_width + row_pos_x
            if current_length < (10.0 * get_unit_conversion)
              break
            end
          end
        end
        
        # Calculate element position based on direction
        element_x = x_direction > 0 ? row_pos_x : row_pos_x - current_length
        element_y = y_direction > 0 ? pos_y : pos_y - current_height
        
        # COOKIE CUTTER CHECK
        piece_bounds = {
          min_x: extended_min_x + start_x + element_x,
          max_x: extended_min_x + start_x + element_x + current_length,
          min_y: extended_min_y + start_y + element_y,
          max_y: extended_min_y + start_y + element_y + current_height,
          z: bounds[:mean_z]
        }
        
        if pattern_piece_intersects_faces?(piece_bounds, faces)
          # Create face element
          new_face = add_face(element_x, element_y, current_length, current_height, mat_corner, main_group.entities)
          
          if new_face
            new_face.material = material
            new_face.back_material = material
            created_faces << new_face
            
            # Add thickness
            if thickness_su > 0.001
              begin
                new_face.pushpull(thickness_su)
              rescue => e
                # Silent error handling
              end
            end
          end
        else
          trimmed_faces += 1
        end
        
        row_pos_x += (current_length + joint_length_su) * x_direction
        col_index += 1
        
        # Stop if we've reached the boundary
        if (x_direction > 0 && row_pos_x >= face_width) || (x_direction < 0 && row_pos_x <= -face_width)
          break
        end
      end
      
      pos_y += (current_height + joint_width_su) * y_direction
      row_index += 1
      
      # Stop if we've reached the boundary
      if (y_direction > 0 && pos_y >= face_height) || (y_direction < 0 && pos_y <= -face_height)
        break
      end
    end
    
    return [created_faces, trimmed_faces]
  end
  
  # Automatically cut only 605mm×800mm patty pieces in the result
  def self.auto_cut_bun_pieces(result_group, unit_conversion)
    cut_count = 0
    gap_mm = 5.0
    patty_width = 605.0
    patty_height = 800.0
    target_width = 300.0
    gap_su = gap_mm * unit_conversion
    target_width_su = target_width * unit_conversion
    patty_height_su = patty_height * unit_conversion
    patty_width_su = patty_width * unit_conversion
    
    # Find only 605mm×800mm patty pieces in the group
    patty_faces = []
    result_group.entities.each do |entity|
      if entity.is_a?(Sketchup::Face) && is_patty_piece_custom?(entity, patty_width, patty_height, unit_conversion)
        patty_faces << entity
      elsif entity.is_a?(Sketchup::Group)
        entity.entities.each do |sub_entity|
          if sub_entity.is_a?(Sketchup::Face) && is_patty_piece_custom?(sub_entity, patty_width, patty_height, unit_conversion)
            patty_faces << sub_entity
          end
        end
      end
    end
    
    puts "🍔 Found #{patty_faces.length} patty pieces (#{patty_width}×#{patty_height}mm) to cut with 5mm gap"
    
    patty_faces.each do |face|
      if cut_bun_into_two_boxes_with_gap(face, target_width_su, patty_height_su, gap_su)
        cut_count += 1
      end
    end
    
    puts "🍔 Cut #{cut_count} patty pieces into 2 boxes with 5mm gap"
    return cut_count
  end

  # Custom patty piece check for 605x800mm
  def self.is_patty_piece_custom?(face, width_mm, height_mm, unit_conversion)
    return false unless face && face.valid?
    begin
      bounds = face.bounds
      face_width_mm = (bounds.max.x - bounds.min.x) / unit_conversion
      face_height_mm = (bounds.max.y - bounds.min.y) / unit_conversion
      width_match = face_width_mm >= (width_mm-2) && face_width_mm <= (width_mm+2)
      height_match = face_height_mm >= (height_mm-2) && face_height_mm <= (height_mm+2)
      return width_match && height_match
    rescue => e
      return false
    end
  end

  # Cut a 605x800 box into two 300x800xTHICKNESS boxes with a 5mm gap, fully independent solids
  def self.cut_bun_into_two_boxes_with_gap(face, target_width_su, patty_height_su, gap_su)
    return false unless face && face.valid?
    begin
      bounds = face.bounds
      min_x = bounds.min.x
      min_y = bounds.min.y
      min_z = bounds.min.z
      max_x = bounds.max.x
      max_y = bounds.max.y
      max_z = bounds.max.z
      thickness = max_z - min_z
      parent_entities = face.parent.entities
      
      # Try to find the group/component instance containing this face (for box deletion)
      box_group = nil
      if face.parent.respond_to?(:entities) && face.parent.respond_to?(:definition)
        # It's a group or component instance
        box_group = face.parent
      end
      
      # Remove the entire box (group/component or just the face)
      if box_group && box_group.respond_to?(:erase!)
        box_group.erase!
      else
        parent_entities.erase_entities(face)
      end
      
      # Create two new independent boxes (groups) with 300x800xTHICKNESS, separated by 5mm gap
      left_box_group = parent_entities.add_group
      right_box_group = parent_entities.add_group
      
      # Left box
      left_points = [
        Geom::Point3d.new(min_x, min_y, min_z),
        Geom::Point3d.new(min_x + target_width_su, min_y, min_z),
        Geom::Point3d.new(min_x + target_width_su, max_y, min_z),
        Geom::Point3d.new(min_x, max_y, min_z)
      ]
      left_face = left_box_group.entities.add_face(left_points)
      left_face.reverse! if left_face.normal.z < 0
      left_face.pushpull(thickness)
      
      # Right box
      right_x = min_x + target_width_su + gap_su
      right_points = [
        Geom::Point3d.new(right_x, min_y, min_z),
        Geom::Point3d.new(right_x + target_width_su, min_y, min_z),
        Geom::Point3d.new(right_x + target_width_su, max_y, min_z),
        Geom::Point3d.new(right_x, max_y, min_z)
      ]
      right_face = right_box_group.entities.add_face(right_points)
      right_face.reverse! if right_face.normal.z < 0
      right_face.pushpull(thickness)
      
      puts "🍔 Created two independent 300x800x#{thickness.round(2)}mm boxes with 5mm gap, fully closed."
      return true
    rescue => e
      puts "🍔 Error in cutting patty: #{e.message}"
      return false
    end
  end
  
  # Create toolbar and menu items
  def self.create_ui
    # Add to Extensions menu
    extensions_menu = UI.menu("Extensions")
    extensions_menu.add_item("🍔 Enhanced Burger Generator V5 Advanced (#{VERSION}) [TAG: BURGGEN_V002_20250118_1400]") {
      show_advanced_configuration_dialog
    }
    
    puts "🍔 Enhanced Burger Generator V5 Advanced (#{VERSION}) [TAG: BURGGEN_V002_20250118_1400] menu item created"
  end
  
end

# Initialize UI when SketchUp starts
if defined?(Sketchup)
  # Create UI elements
  EnhancedBurgerGeneratorV5_Advanced.create_ui
  
  puts "✅ BurgerGenerator v002 loaded — ID: BURGGEN_V002_20250118_1400"
  puts "🍔 ENHANCED BURGER GENERATOR V5 ADVANCED LOADED - Version: #{EnhancedBurgerGeneratorV5_Advanced::VERSION}"
  puts "   NEW: Center starting position option"
  puts "   NEW: Advanced HTML dialog with live preview"
  puts "   NEW: Navigation support while dialog is active"
  puts "   NEW: Separate Preview and Generate Layout buttons"
  puts "   NEW: Interactive workflow with preview testing"
  puts "🍔 BURGER ADVANCED PREVIEW EXTENSION V5 LOADED"
  puts "   This version includes center positioning, advanced dialog, and preview functionality."
end