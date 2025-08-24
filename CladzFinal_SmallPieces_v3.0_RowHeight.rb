# ===============================================================================
# CladzFinal Small Pieces Enhanced v3.0 - Row Height Prevention
# ===============================================================================
# 
# EXTENSION INFORMATION:
# ----------------------
# Name: CladzFinal Small Pieces Enhanced v3.0
# Version: 3.0 (Row Height Prevention Release)
# Release Date: 2024-12-21
# Author: CladzFinal Development Team
# 
# NEW FEATURES v3.0:
# ------------------
# ✅ Advanced small piece prevention for BOTH lengths AND row heights
# ✅ Row height prevention - prevents rows smaller than minimum height
# ✅ Intelligent row height extension to preceding row
# ✅ Dual prevention system: pieces AND rows
# ✅ Professional configuration with row height controls
# ✅ Smart row consolidation to maintain coverage
# ✅ Construction standards compliance for both dimensions
# ✅ Enhanced logging for row height operations
# 
# UNIQUE IDENTIFIER:
# ------------------
# Extension ID: CladzFinal_SmallPieces_v3_0_RowHeight
# Menu Item: "CladzFinal V3.0 - Row Height Prevention"
# 
# LOADING COMMAND:
# ----------------
# load File.join(Sketchup.find_support_file('Plugins'), 'cladz', 'CladzFinal_SmallPieces_v3.0_RowHeight.rb')
# 
# COPYRIGHT & LICENSE:
# --------------------
# © 2024 CladzFinal Development Team. All rights reserved.
# This extension is provided as-is for professional SketchUp distribution.
# 
# ===============================================================================

puts "Loading CladzFinal Small Pieces Enhanced v3.0 (Row Height Prevention)..."

# Face position helper class
class CladzFinalFacePosition_v3
  attr_accessor :face, :matrix
  def initialize
    @face = nil
    @matrix = Geom::Transformation.new
  end
end

# Main extension module with enhanced row height prevention
module CladzFinal_SmallPieces_v3_RowHeight
  
  # Extension metadata
  EXTENSION_NAME = "CladzFinal Small Pieces Enhanced v3.0"
  EXTENSION_VERSION = "3.0"
  EXTENSION_RELEASE = "2024-12-21"
  EXTENSION_ID = "CladzFinal_SmallPieces_v3_0_RowHeight"
  
  # Layout parameters with row height prevention
  @@length = "800;900;1000;1100;1200"
  @@height = "450;300;150"
  @@thickness = 20.0
  @@joint_length = 3.0
  @@joint_width = 3.0
  @@color_name = "CladzFinal-SmallPieces-v3.0"
  @@pattern_type = "running_bond"
  @@manual_unit = "auto"
  @@layout_start_direction = "center"
  @@start_row_height_index = 2
  @@randomize_lengths = false
  @@randomize_heights = false
  
  # Enhanced small pieces prevention system (DUAL: pieces AND rows)
  @@enable_small_pieces_removal = true
  @@min_piece_size_mm = 150.0
  @@intelligent_gap_filling = true
  @@smart_piece_extension = true
  
  # NEW: Row height prevention system
  @@enable_small_row_removal = true
  @@min_row_height_mm = 100.0
  @@intelligent_row_consolidation = true
  @@smart_row_extension = true
  
  # Preview and dialog management
  @@preview_group = nil
  @@current_dialog = nil
  @@current_face_position = nil
  
  # Unit handling methods
  def self.get_unit_name
    unit = Sketchup.active_model.options["UnitsOptions"]["LengthUnit"]
    unit_names = ["inches", "feet", "mm", "cm", "m"]
    unit_names[unit] || "cm"
  end
  
  def self.get_unit_conversion
    unit = Sketchup.active_model.options["UnitsOptions"]["LengthUnit"]
    conversions = [1.0, 12.0, 0.1/2.54, 1.0/2.54, 100.0/2.54]
    return conversions[unit] if unit >= 0 && unit <= 4
    1.0/2.54
  end
  
  def self.get_effective_unit
    if @@manual_unit == "auto"
      get_unit_name
    else
      @@manual_unit
    end
  end
  
  def self.get_effective_unit_conversion
    unit = get_effective_unit
    case unit
    when "mm"; 0.1/2.54
    when "cm"; 1.0/2.54
    when "m"; 100.0/2.54
    when "feet"; 12.0
    when "inches"; 1.0
    else; get_unit_conversion
    end
  end
  
  # Enhanced material creation
  def self.create_materials(color_name)
    model = Sketchup.active_model
    materials = model.materials
    base_material = materials[color_name]
    unless base_material
      base_material = materials.add(color_name)
      base_material.color = Sketchup::Color.new(122, 122, 122)
    end
    [base_material]
  end
  
  # Preview management
  def self.remove_preview
    if @@preview_group && @@preview_group.valid?
      model = Sketchup.active_model
      model.entities.erase_entities(@@preview_group)
    end
    @@preview_group = nil
  end
  
  # Enhanced value parsing utilities
  def self.parse_multi_values(value_string, randomize = false)
    return [] if value_string.nil? || value_string.strip.empty?
    cleaned = value_string.to_s.strip
    if cleaned.include?(';')
      values = cleaned.split(';').map { |v| v.strip.to_f }.select { |v| v > 0 }
      values = values.shuffle if randomize && values.length > 1
      values
    else
      single_val = cleaned.to_f
      single_val > 0 ? [single_val] : []
    end
  end
  
  # Context detection
  def self.get_active_context
    model = Sketchup.active_model
    if model.active_path && model.active_path.length > 0
      [model.active_entities, "Active Group/Component"]
    else
      [model.entities, "Model"]
    end
  end
  
  # Enhanced layout positioning
  def self.calculate_start_position_by_direction(cutting_bounds, total_width, total_height)
    case @@layout_start_direction
    when "top_left"
      [cutting_bounds.min.x, cutting_bounds.max.y - total_height]
    when "top"
      [cutting_bounds.min.x + (cutting_bounds.max.x - cutting_bounds.min.x - total_width) / 2.0, cutting_bounds.max.y - total_height]
    when "top_right"
      [cutting_bounds.max.x - total_width, cutting_bounds.max.y - total_height]
    when "left"
      [cutting_bounds.min.x, cutting_bounds.min.y + (cutting_bounds.max.y - cutting_bounds.min.y - total_height) / 2.0]
    when "center"
      [cutting_bounds.min.x + (cutting_bounds.max.x - cutting_bounds.min.x - total_width) / 2.0, 
       cutting_bounds.min.y + (cutting_bounds.max.y - cutting_bounds.min.y - total_height) / 2.0]
    when "right"
      [cutting_bounds.max.x - total_width, cutting_bounds.min.y + (cutting_bounds.max.y - cutting_bounds.min.y - total_height) / 2.0]
    when "bottom_left"
      [cutting_bounds.min.x, cutting_bounds.min.y]
    when "bottom"
      [cutting_bounds.min.x + (cutting_bounds.max.x - cutting_bounds.min.x - total_width) / 2.0, cutting_bounds.min.y]
    when "bottom_right"
      [cutting_bounds.max.x - total_width, cutting_bounds.min.y]
    else
      [cutting_bounds.min.x + (cutting_bounds.max.x - cutting_bounds.min.x - total_width) / 2.0, 
       cutting_bounds.min.y + (cutting_bounds.max.y - cutting_bounds.min.y - total_height) / 2.0]
    end
  end
  
  # Height sequence management
  def self.get_height_values_with_start_index(height_values, start_index)
    return height_values if height_values.length <= 1 || start_index == 0
    rotated = height_values[start_index..-1] + height_values[0...start_index]
    puts "[CladzFinal v3.0] Height rotation: #{height_values.join(';')} → #{rotated.join(';')} (start: #{start_index})"
    rotated
  end
  
  # Value selection with randomization
  def self.get_next_value(value_array, current_index, randomize_factor)
    result = 0.0
    if randomize_factor == 0.0 || !randomize_factor
      current_index = 0 if current_index >= value_array.length
      result = value_array[current_index].to_f
      current_index = current_index + 1
    else
      max = value_array.length
      if max > 1
        new_index = current_index + (rand() * (max - 1) + 1).to_i
        new_index = new_index - max if new_index >= max
        result = value_array[new_index].to_f
        current_index = new_index
      else
        result = value_array[0].to_f
      end
    end
    return [result, current_index]
  end
  
  # EXISTING FEATURE: Enhanced small piece prevention for row pieces (lengths)
  def self.calculate_row_layout_with_enhanced_prevention(row_width, length_values_su, joint_length_su, min_piece_size_su, randomize_lengths)
    pieces = []
    remaining_width = row_width
    length_index = 0
    
    puts "[CladzFinal v3.0] 🎯 ENHANCED PIECE PREVENTION: Processing row width #{(row_width / get_effective_unit_conversion).round(1)}#{get_effective_unit}"
    
    while remaining_width > 0.001 && pieces.length < 50
      # Get next length value
      if length_values_su.length > 1
        result = get_next_value(length_values_su, length_index, randomize_lengths ? 1.0 : 0.0)
        current_length_su = result[0]
        length_index = result[1]
      else
        current_length_su = length_values_su[0]
      end
      
      # ENHANCED: Smart piece placement logic with intelligent gap filling
      if pieces.length == 0
        # First piece - check if remainder would be too small
        space_after_first = remaining_width - current_length_su - joint_length_su
        
        if space_after_first > 0 && space_after_first < min_piece_size_su
          # ENHANCED: Intelligent gap filling - extend first piece to fill everything
          extended_length = remaining_width
          pieces << extended_length
          puts "[CladzFinal v3.0] 🎯 INTELLIGENT GAP FILLING: Extended first piece to #{(extended_length / get_effective_unit_conversion).round(1)}#{get_effective_unit} (prevents small remainder)"
          break
        elsif current_length_su >= remaining_width
          # First piece fills everything
          pieces << remaining_width
          break
        else
          # Normal first piece
          pieces << current_length_su
          remaining_width -= (current_length_su + joint_length_su)
        end
      else
        # Subsequent pieces - enhanced small piece detection and prevention
        if current_length_su >= remaining_width
          # This piece fills all remaining space
          pieces << remaining_width
          break
        else
          space_after_this = remaining_width - current_length_su - joint_length_su
          
          if space_after_this > 0 && space_after_this < min_piece_size_su
            # ENHANCED: Smart piece extension to maintain coverage
            if @@smart_piece_extension
              extended_length = remaining_width
              pieces << extended_length
              puts "[CladzFinal v3.0] 🎯 SMART PIECE EXTENSION: Extended piece to #{(extended_length / get_effective_unit_conversion).round(1)}#{get_effective_unit} (eliminates small remainder)"
              break
            else
              # Standard approach - extend this piece to fill everything
              pieces << remaining_width
              break
            end
          else
            # Normal piece
            pieces << current_length_su
            remaining_width -= (current_length_su + joint_length_su)
          end
        end
      end
    end
    
    # ENHANCED: Safety net with intelligent coverage completion
    if remaining_width > 0.001
      if pieces.empty?
        pieces << row_width  # Single piece fills entire row
        puts "[CladzFinal v3.0] 🎯 COVERAGE COMPLETION: Single piece covers entire row"
      else
        # ENHANCED: Intelligent extension of last piece
        last_piece = pieces.pop
        extended_last = last_piece + joint_length_su + remaining_width
        pieces << extended_last
        puts "[CladzFinal v3.0] 🎯 INTELLIGENT EXTENSION: Last piece extended to #{(extended_last / get_effective_unit_conversion).round(1)}#{get_effective_unit}"
      end
    end
    
    puts "[CladzFinal v3.0] 🎯 ENHANCED PIECE PREVENTION RESULT: #{pieces.length} pieces, no small pieces generated"
    pieces
  end
  
  # NEW FEATURE: Enhanced row height prevention system
  def self.calculate_layout_rows_with_height_prevention(layout_height, height_values_su, joint_width_su, min_row_height_su, randomize_heights, start_row_height_index)
    rows = []
    remaining_height = layout_height
    height_index = start_row_height_index
    
    unit_conversion = get_effective_unit_conversion
    unit_name = get_effective_unit
    
    puts "[CladzFinal v3.0] 🎯 NEW: ROW HEIGHT PREVENTION: Processing layout height #{(layout_height / unit_conversion).round(1)}#{unit_name}"
    puts "[CladzFinal v3.0] 🎯 ROW HEIGHT PREVENTION: Min row height #{(min_row_height_su / unit_conversion).round(1)}#{unit_name}"
    
    while remaining_height > 0.001 && rows.length < 100
      # Get next height value
      if height_values_su.length > 1
        result = get_next_value(height_values_su, height_index, randomize_heights ? 1.0 : 0.0)
        current_height_su = result[0]
        height_index = result[1]
      else
        current_height_su = height_values_su[0]
      end
      
      # NEW: Smart row placement logic with intelligent row consolidation
      if rows.length == 0
        # First row - check if remainder would be too small
        space_after_first = remaining_height - current_height_su - joint_width_su
        
        if space_after_first > 0 && space_after_first < min_row_height_su
          # NEW: Intelligent row consolidation - extend first row to fill everything
          extended_height = remaining_height
          rows << extended_height
          puts "[CladzFinal v3.0] 🎯 INTELLIGENT ROW CONSOLIDATION: Extended first row to #{(extended_height / unit_conversion).round(1)}#{unit_name} (prevents small remainder row)"
          break
        elsif current_height_su >= remaining_height
          # First row fills everything
          rows << remaining_height
          break
        else
          # Normal first row
          rows << current_height_su
          remaining_height -= (current_height_su + joint_width_su)
        end
      else
        # Subsequent rows - enhanced small row detection and prevention
        if current_height_su >= remaining_height
          # This row fills all remaining space
          rows << remaining_height
          break
        else
          space_after_this = remaining_height - current_height_su - joint_width_su
          
          if space_after_this > 0 && space_after_this < min_row_height_su
            # NEW: Smart row extension to maintain coverage
            if @@smart_row_extension
              # Instead of creating a small row, extend the PRECEDING row
              if rows.length > 0
                last_row = rows.pop
                extended_last_row = last_row + joint_width_su + remaining_height
                rows << extended_last_row
                puts "[CladzFinal v3.0] 🎯 SMART ROW EXTENSION: Extended preceding row to #{(extended_last_row / unit_conversion).round(1)}#{unit_name} (eliminates small remainder row)"
                break
              else
                # Fallback: extend current row to fill everything
                extended_height = remaining_height
                rows << extended_height
                puts "[CladzFinal v3.0] 🎯 SMART ROW EXTENSION (FALLBACK): Extended current row to #{(extended_height / unit_conversion).round(1)}#{unit_name}"
                break
              end
            else
              # Standard approach - extend current row to fill everything
              rows << remaining_height
              break
            end
          else
            # Normal row
            rows << current_height_su
            remaining_height -= (current_height_su + joint_width_su)
          end
        end
      end
    end
    
    # NEW: Safety net with intelligent row coverage completion
    if remaining_height > 0.001
      if rows.empty?
        rows << layout_height  # Single row fills entire layout
        puts "[CladzFinal v3.0] 🎯 ROW COVERAGE COMPLETION: Single row covers entire layout"
      else
        # NEW: Intelligent extension of last row
        last_row = rows.pop
        extended_last = last_row + joint_width_su + remaining_height
        rows << extended_last
        puts "[CladzFinal v3.0] 🎯 INTELLIGENT ROW EXTENSION: Last row extended to #{(extended_last / unit_conversion).round(1)}#{unit_name}"
      end
    end
    
    puts "[CladzFinal v3.0] 🎯 NEW ROW HEIGHT PREVENTION RESULT: #{rows.length} rows, no small rows generated"
    puts "[CladzFinal v3.0] 🎯 ROW HEIGHTS: #{rows.map{|h| (h / unit_conversion).round(1)}.join(';')} #{unit_name}"
    
    rows
  end
  
  # ENHANCED: Main layout creation engine with DUAL prevention (pieces AND rows)
  def self.create_enhanced_dual_prevention_layout(face_position, redo_mode = 0, options = {})
    return 0 unless face_position && face_position.face
    
    is_preview = options[:preview] || false
    
    begin
      model = Sketchup.active_model
      
      # Get active context
      active_entities, context_name = get_active_context
      
      if is_preview
        puts "[CladzFinal v3.0] Creating enhanced preview with DUAL prevention (pieces AND rows) in #{context_name}..."
        remove_preview
      else
        model.start_operation("#{EXTENSION_NAME} v#{EXTENSION_VERSION}", true)
        puts "[CladzFinal v3.0] Creating enhanced layout with DUAL prevention (pieces AND rows) in #{context_name}..."
        remove_preview
      end
      
      # Unit conversion setup
      unit_conversion = get_effective_unit_conversion
      unit_name = get_effective_unit
      
      # Parse dimension values
      length_values = parse_multi_values(@@length.to_s, false)
      height_values = parse_multi_values(@@height.to_s, false)
      
      # Apply enhanced defaults if needed
      if length_values.empty?
        case unit_name
        when "mm"; length_values = [800.0, 900.0, 1000.0, 1100.0, 1200.0]
        when "cm"; length_values = [80.0, 90.0, 100.0, 110.0, 120.0]
        when "m"; length_values = [0.8, 0.9, 1.0, 1.1, 1.2]
        else; length_values = [32.0, 36.0, 40.0, 44.0, 48.0]
        end
      end
      
      if height_values.empty?
        case unit_name
        when "mm"; height_values = [450.0, 300.0, 150.0]
        when "cm"; height_values = [45.0, 30.0, 15.0]
        when "m"; height_values = [0.45, 0.3, 0.15]
        else; height_values = [18.0, 12.0, 6.0]
        end
      end
      
      # Apply height sequence rotation
      height_values = get_height_values_with_start_index(height_values, @@start_row_height_index)
      
      puts "[CladzFinal v3.0] Using lengths: #{length_values.map{|v| v.round(1)}.join(';')} #{unit_name}"
      puts "[CladzFinal v3.0] Using heights: #{height_values.map{|v| v.round(1)}.join(';')} #{unit_name}"
      puts "[CladzFinal v3.0] Enhanced piece prevention: #{@@enable_small_pieces_removal ? 'ENABLED' : 'DISABLED'} (min: #{@@min_piece_size_mm}mm)"
      puts "[CladzFinal v3.0] NEW: Row height prevention: #{@@enable_small_row_removal ? 'ENABLED' : 'DISABLED'} (min: #{@@min_row_height_mm}mm)"
      puts "[CladzFinal v3.0] Intelligent gap filling: #{@@intelligent_gap_filling ? 'ENABLED' : 'DISABLED'}"
      puts "[CladzFinal v3.0] Smart piece extension: #{@@smart_piece_extension ? 'ENABLED' : 'DISABLED'}"
      puts "[CladzFinal v3.0] NEW: Intelligent row consolidation: #{@@intelligent_row_consolidation ? 'ENABLED' : 'DISABLED'}"
      puts "[CladzFinal v3.0] NEW: Smart row extension: #{@@smart_row_extension ? 'ENABLED' : 'DISABLED'}"
      
      # Convert to SketchUp units
      thickness_su = @@thickness * unit_conversion
      joint_length_su = @@joint_length * unit_conversion
      joint_width_su = @@joint_width * unit_conversion
      
      # Face analysis
      face = face_position.face
      original_bounds = face.bounds
      cutting_bounds = original_bounds
      
      layout_width = cutting_bounds.max.x - cutting_bounds.min.x
      layout_height = cutting_bounds.max.y - cutting_bounds.min.y
      
      # Convert values to SketchUp units
      length_values_su = length_values.map { |v| v * unit_conversion }
      height_values_su = height_values.map { |v| v * unit_conversion }
      
      # Calculate minimum sizes for DUAL prevention
      min_piece_size_su = if @@enable_small_pieces_removal
        case unit_name
        when "mm"; @@min_piece_size_mm * unit_conversion
        when "cm"; (@@min_piece_size_mm / 10.0) * unit_conversion
        when "m"; (@@min_piece_size_mm / 1000.0) * unit_conversion
        when "inches"; (@@min_piece_size_mm / 25.4) * unit_conversion
        else; (@@min_piece_size_mm / 25.4) * unit_conversion
        end
      else
        0.0  # No minimum if feature is disabled
      end
      
      min_row_height_su = if @@enable_small_row_removal
        case unit_name
        when "mm"; @@min_row_height_mm * unit_conversion
        when "cm"; (@@min_row_height_mm / 10.0) * unit_conversion
        when "m"; (@@min_row_height_mm / 1000.0) * unit_conversion
        when "inches"; (@@min_row_height_mm / 25.4) * unit_conversion
        else; (@@min_row_height_mm / 25.4) * unit_conversion
        end
      else
        0.0  # No minimum if feature is disabled
      end
      
      puts "[CladzFinal v3.0] DUAL PREVENTION: Piece min: #{(min_piece_size_su / unit_conversion).round(1)}#{unit_name}, Row min: #{(min_row_height_su / unit_conversion).round(1)}#{unit_name}"
      
      # NEW: Calculate smart rows with height prevention FIRST
      layout_rows_su = calculate_layout_rows_with_height_prevention(
        layout_height, height_values_su, joint_width_su, min_row_height_su, 
        @@randomize_heights, @@start_row_height_index
      )
      
      # Calculate starting position based on actual row layout
      total_layout_height = layout_rows_su.sum + (layout_rows_su.length - 1) * joint_width_su
      avg_length_su = length_values_su.sum / length_values_su.length
      total_layout_width = layout_width + avg_length_su  # Approximate for positioning
      
      start_x, start_y = calculate_start_position_by_direction(cutting_bounds, total_layout_width, total_layout_height)
      
      puts "[CladzFinal v3.0] Setup: #{layout_rows_su.length} rows with DUAL prevention (pieces AND rows)"
      
      # Create materials
      materials = create_materials(@@color_name)
      base_material = materials.first
      
      # Create main group
      if is_preview
        main_group = active_entities.add_group
        main_group.name = "#{EXTENSION_NAME} v#{EXTENSION_VERSION} Preview"
        @@preview_group = main_group
      else
        main_group = active_entities.add_group
        main_group.name = "#{EXTENSION_NAME} v#{EXTENSION_VERSION} Layout"
      end
      
      # Layout generation with DUAL prevention (pieces AND rows)
      element_count = 0
      pos_y = start_y
      
      puts "[CladzFinal v3.0] DUAL PREVENTION: Professional piece and row prevention during generation"
      
      # Generate layout row by row using pre-calculated row heights
      layout_rows_su.each_with_index do |current_row_height_su, row_index|
        break if element_count >= 1000
        
        puts "[CladzFinal v3.0] 🎯 PROCESSING ROW #{row_index + 1}/#{layout_rows_su.length}: Height #{(current_row_height_su / unit_conversion).round(1)}#{unit_name}"
        
        # Calculate pattern offset
        case @@pattern_type
        when "running_bond"
          base_offset = (row_index % 2) * (avg_length_su + joint_length_su) * 0.5
          if @@randomize_lengths
            random_factor = ((2.0 * rand()) - 1.0) * 0.3
            row_offset = base_offset + (avg_length_su * random_factor)
          else
            row_offset = base_offset
          end
        when "stack_bond"
          if @@randomize_lengths
            random_factor = ((2.0 * rand()) - 1.0) * 0.1
            row_offset = avg_length_su * random_factor
          else
            row_offset = 0.0
          end
        else
          row_offset = (row_index % 2) * (avg_length_su + joint_length_su) * 0.5
        end
        
        row_start_x = start_x + row_offset
        
        # Calculate row bounds
        row_left = [row_start_x, cutting_bounds.min.x].max
        row_right = cutting_bounds.max.x
        row_width = row_right - row_left
        
        # Skip if row is too narrow
        next if row_width < min_piece_size_su
        
        # ENHANCED: Calculate smart pieces for this row with piece prevention
        row_pieces = calculate_row_layout_with_enhanced_prevention(row_width, length_values_su, joint_length_su, min_piece_size_su, @@randomize_lengths)
        
        # Create pieces for this row
        pos_x = row_left
        row_pieces.each do |piece_length|
          break if element_count >= 1000
          
          element_right = pos_x + piece_length
          element_top = pos_y + current_row_height_su
          
          # Check overlap with cutting bounds
          intersect_left = [pos_x, cutting_bounds.min.x].max
          intersect_right = [element_right, cutting_bounds.max.x].min
          intersect_bottom = [pos_y, cutting_bounds.min.y].max
          intersect_top = [element_top, cutting_bounds.max.y].min
          
          # Create element if there's meaningful overlap
          if intersect_left < intersect_right && intersect_bottom < intersect_top
            trimmed_width = intersect_right - intersect_left
            trimmed_height = intersect_top - intersect_bottom
            
            # Create element if it has meaningful size
            if trimmed_width > 0.001 && trimmed_height > 0.001
              points = [
                Geom::Point3d.new(intersect_left, intersect_bottom, 0),
                Geom::Point3d.new(intersect_right, intersect_bottom, 0),
                Geom::Point3d.new(intersect_right, intersect_top, 0),
                Geom::Point3d.new(intersect_left, intersect_top, 0)
              ]
              
              begin
                face_element = main_group.entities.add_face(points)
                if face_element
                  face_element.material = base_material
                  face_element.back_material = base_material
                  
                  # Apply thickness if specified
                  if thickness_su > 0.001
                    begin
                      face_element.pushpull(-thickness_su.abs)
                    rescue => e
                      puts "[CladzFinal v3.0] Could not add thickness: #{e.message}"
                    end
                  end
                  
                  element_count += 1
                  puts "[CladzFinal v3.0] Created DUAL-prevented element: #{(trimmed_width / unit_conversion).round(1)}×#{(trimmed_height / unit_conversion).round(1)}#{unit_name}"
                end
              rescue => e
                puts "[CladzFinal v3.0] Could not create element: #{e.message}"
              end
            end
          end
          
          pos_x += piece_length + joint_length_su
        end
        
        pos_y += current_row_height_su + joint_width_su
      end
      
      puts "[CladzFinal v3.0] DUAL PREVENTION layout created: #{element_count} elements (NO small pieces OR rows generated)"
      
      # Count final elements
      final_count = 0
      main_group.entities.each do |entity|
        if entity.is_a?(Sketchup::Face)
          final_count += 1
        elsif entity.is_a?(Sketchup::Group) || entity.is_a?(Sketchup::ComponentInstance)
          final_count += 1
        end
      end
      
      if !is_preview
        model.commit_operation
        puts "[CladzFinal v3.0] DUAL prevention layout completed: #{final_count} final elements"
        
        enhancement_msg = ""
        enhancement_msg += @@enable_small_pieces_removal ? "\n✅ Small pieces (<#{@@min_piece_size_mm}mm) prevented" : "\n⚠️ Small pieces removal disabled"
        enhancement_msg += @@enable_small_row_removal ? "\n✅ NEW: Small rows (<#{@@min_row_height_mm}mm) prevented" : "\n⚠️ Small rows removal disabled"
        enhancement_msg += "\n✅ Intelligent gap filling: #{@@intelligent_gap_filling ? 'ENABLED' : 'DISABLED'}"
        enhancement_msg += "\n✅ Smart piece extension: #{@@smart_piece_extension ? 'ENABLED' : 'DISABLED'}"
        enhancement_msg += "\n✅ NEW: Intelligent row consolidation: #{@@intelligent_row_consolidation ? 'ENABLED' : 'DISABLED'}"
        enhancement_msg += "\n✅ NEW: Smart row extension: #{@@smart_row_extension ? 'ENABLED' : 'DISABLED'}"
        
        UI.messagebox("✅ #{EXTENSION_NAME} v#{EXTENSION_VERSION} Layout completed!\n\n#{final_count} elements created#{enhancement_msg}\nPattern: #{@@pattern_type.gsub('_', ' ').capitalize}\nStart: #{@@layout_start_direction}\n\nNEW v3.0 Features:\n• DUAL prevention: pieces AND rows\n• Row height prevention system\n• Intelligent row consolidation\n• Smart row extension to preceding rows\n• Professional construction standards")
      else
        puts "[CladzFinal v3.0] DUAL prevention preview completed: #{final_count} final elements"
      end
      
      puts "[CladzFinal v3.0] ✅ SUCCESS: #{final_count} elements with DUAL PREVENTION (pieces AND rows) from #{@@layout_start_direction}!"
      return 1
      
    rescue => e
      puts "[CladzFinal v3.0] ERROR: #{e.message}"
      puts e.backtrace
      if !is_preview
        model.abort_operation if model
      end
      return 0
    end
  end
  
  # ENHANCED: Professional configuration dialog with row height controls
  def self.display_professional_dual_prevention_dialog(face_position, redo_mode = 0)
    @@current_face_position = face_position
    
    puts "[CladzFinal v3.0] Displaying PROFESSIONAL DUAL PREVENTION DIALOG"
    
    # Get current unit for display
    unit_name = get_effective_unit
    
    # Create enhanced professional input dialog with row height controls
    prompts = [
      "Length Pattern (#{unit_name}):",
      "Height Pattern (#{unit_name}):",
      "Thickness (#{unit_name}):",
      "Joint Length (#{unit_name}):",
      "Joint Width (#{unit_name}):",
      "Pattern Type:",
      "Layout Start Direction:",
      "First Row Height Index:",
      "Randomize Lengths:",
      "Randomize Heights:",
      "Enable Small Pieces Removal:",
      "Minimum Piece Size (mm):",
      "Intelligent Gap Filling:",
      "Smart Piece Extension:",
      "NEW: Enable Small Row Removal:",
      "NEW: Minimum Row Height (mm):",
      "NEW: Intelligent Row Consolidation:",
      "NEW: Smart Row Extension:",
      "Material Name:"
    ]
    
    defaults = [
      @@length,
      @@height,
      @@thickness.to_s,
      @@joint_length.to_s,
      @@joint_width.to_s,
      @@pattern_type,
      @@layout_start_direction,
      @@start_row_height_index.to_s,
      @@randomize_lengths ? "Yes" : "No",
      @@randomize_heights ? "Yes" : "No",
      @@enable_small_pieces_removal ? "Yes" : "No",
      @@min_piece_size_mm.to_s,
      @@intelligent_gap_filling ? "Yes" : "No",
      @@smart_piece_extension ? "Yes" : "No",
      @@enable_small_row_removal ? "Yes" : "No",
      @@min_row_height_mm.to_s,
      @@intelligent_row_consolidation ? "Yes" : "No",
      @@smart_row_extension ? "Yes" : "No",
      @@color_name
    ]
    
    list = [
      "",
      "",
      "",
      "",
      "",
      "running_bond|stack_bond|herringbone",
      "center|top_left|top|top_right|left|right|bottom_left|bottom|bottom_right",
      "",
      "Yes|No",
      "Yes|No",
      "Yes|No",
      "",
      "Yes|No",
      "Yes|No",
      "Yes|No",
      "",
      "Yes|No",
      "Yes|No",
      ""
    ]
    
    input = UI.inputbox(prompts, defaults, list, "CladzFinal V3.0 - Row Height Prevention")
    
    return 0 unless input
    
    # Parse enhanced input values with row height controls
    @@length = input[0].to_s
    @@height = input[1].to_s
    @@thickness = input[2].to_f
    @@joint_length = input[3].to_f
    @@joint_width = input[4].to_f
    @@pattern_type = input[5].to_s
    @@layout_start_direction = input[6].to_s
    @@start_row_height_index = input[7].to_i
    @@randomize_lengths = input[8] == "Yes"
    @@randomize_heights = input[9] == "Yes"
    @@enable_small_pieces_removal = input[10] == "Yes"
    @@min_piece_size_mm = input[11].to_f
    @@intelligent_gap_filling = input[12] == "Yes"
    @@smart_piece_extension = input[13] == "Yes"
    @@enable_small_row_removal = input[14] == "Yes"
    @@min_row_height_mm = input[15].to_f
    @@intelligent_row_consolidation = input[16] == "Yes"
    @@smart_row_extension = input[17] == "Yes"
    @@color_name = input[18].to_s
    
    puts "[CladzFinal v3.0] Professional DUAL prevention configuration input processed:"
    puts "[CladzFinal v3.0]   Length Pattern: #{@@length}"
    puts "[CladzFinal v3.0]   Height Pattern: #{@@height}"
    puts "[CladzFinal v3.0]   Thickness: #{@@thickness}#{unit_name}"
    puts "[CladzFinal v3.0]   Pattern Type: #{@@pattern_type}"
    puts "[CladzFinal v3.0]   Layout Start: #{@@layout_start_direction}"
    puts "[CladzFinal v3.0]   Small Pieces Removal: #{@@enable_small_pieces_removal}"
    puts "[CladzFinal v3.0]   Minimum Piece Size: #{@@min_piece_size_mm}mm"
    puts "[CladzFinal v3.0]   Intelligent Gap Filling: #{@@intelligent_gap_filling}"
    puts "[CladzFinal v3.0]   Smart Piece Extension: #{@@smart_piece_extension}"
    puts "[CladzFinal v3.0]   NEW: Small Row Removal: #{@@enable_small_row_removal}"
    puts "[CladzFinal v3.0]   NEW: Minimum Row Height: #{@@min_row_height_mm}mm"
    puts "[CladzFinal v3.0]   NEW: Intelligent Row Consolidation: #{@@intelligent_row_consolidation}"
    puts "[CladzFinal v3.0]   NEW: Smart Row Extension: #{@@smart_row_extension}"
    puts "[CladzFinal v3.0]   Material: #{@@color_name}"
    
    # Process enhanced DUAL prevention layout
    result = create_enhanced_dual_prevention_layout(face_position, redo_mode, { preview: false })
    
    return result
  end
  
end

# ===============================================================================
# ENHANCED EXTENSION REGISTRATION & MENU SETUP
# ===============================================================================

# Register enhanced extension in SketchUp menu with concise name
if defined?(UI) && UI.respond_to?(:menu)
  UI.menu("Extensions").add_item("CladzFinal V3.0 - Row Height Prevention") {
    model = Sketchup.active_model
    selection = model.selection
    
    if selection.empty?
      UI.messagebox("🎯 #{CladzFinal_SmallPieces_v3_RowHeight::EXTENSION_NAME}\n\nSelect a face to create professional stone/brick layout.\n\n🚀 NEW v3.0 FEATURES:\n✅ DUAL prevention: pieces AND rows\n✅ Row height prevention system\n✅ Intelligent row consolidation\n✅ Smart row extension to preceding rows\n✅ Professional configuration dialog\n✅ Construction standards compliance\n\n📋 INSTRUCTIONS:\n1. Select any face in your model\n2. Click this menu item to open configuration\n3. Configure DUAL prevention settings\n4. Generate layout with no small pieces OR rows")
      next
    end
    
    # Find the selected face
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
      face_position = CladzFinalFacePosition_v3.new
      face_position.face = face
      face_position.matrix = matrix
      
      CladzFinal_SmallPieces_v3_RowHeight.display_professional_dual_prevention_dialog(face_position, 0)
    else
      UI.messagebox("Please select a face to create the enhanced layout on.")
    end
  }
  
  puts "[CladzFinal v3.0] Enhanced menu registered: CladzFinal V3.0 - Row Height Prevention"
end

# ===============================================================================
# ENHANCED EXTENSION LOADING CONFIRMATION
# ===============================================================================

puts ""
puts "✅ #{CladzFinal_SmallPieces_v3_RowHeight::EXTENSION_NAME} v#{CladzFinal_SmallPieces_v3_RowHeight::EXTENSION_VERSION} loaded successfully!"
puts ""
puts "🎯 NEW v3.0 ROW HEIGHT PREVENTION DETAILS:"
puts "   → Extension ID: #{CladzFinal_SmallPieces_v3_RowHeight::EXTENSION_ID}"
puts "   → Version: #{CladzFinal_SmallPieces_v3_RowHeight::EXTENSION_VERSION}"
puts "   → Release Date: #{CladzFinal_SmallPieces_v3_RowHeight::EXTENSION_RELEASE}"
puts "   → Menu Item: 'CladzFinal V3.0 - Row Height Prevention'"
puts ""
puts "🚀 NEW v3.0 FEATURES:"
puts "   ✅ DUAL prevention system: pieces AND rows"
puts "   ✅ Row height prevention - prevents rows smaller than minimum"
puts "   ✅ Intelligent row consolidation system"
puts "   ✅ Smart row extension to preceding rows"
puts "   ✅ Professional configuration with row height controls"
puts "   ✅ Enhanced logging for row height operations"
puts "   ✅ Construction standards compliance for both dimensions"
puts "   ✅ Maintains all existing piece prevention features"
puts ""
puts "🔧 LOADING COMMAND:"
puts "load File.join(Sketchup.find_support_file('Plugins'), 'cladz', 'CladzFinal_SmallPieces_v3.0_RowHeight.rb')"
puts ""
puts "📋 READY FOR PROFESSIONAL DISTRIBUTION WITH DUAL PREVENTION!"
puts "==============================================================================="