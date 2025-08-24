// AutoCAD Dialog Control Language file for Cladding Tool
// Based on SketchUp OOB Extension interface

cladding_dialog : dialog {
    label = "Cladding Layout Parameters";
    initial_focus = "length";
    
    // Main parameter group
    : boxed_column {
        label = "Element Dimensions";
        
        : row {
            : edit_box {
                key = "length";
                label = "Length (mm):";
                edit_width = 8;
                value = "450";
            }
            : edit_box {
                key = "height";
                label = "Height (mm):";
                edit_width = 8;
                value = "132";
            }
        }
        
        : edit_box {
            key = "thickness";
            label = "Thickness (mm):";
            edit_width = 8;
            value = "20";
        }
    }
    
    // Joint parameters
    : boxed_column {
        label = "Joint Settings";
        
        : row {
            : edit_box {
                key = "joint_length";
                label = "Length Gap (mm):";
                edit_width = 8;
                value = "5";
            }
            : edit_box {
                key = "joint_width";
                label = "Height Gap (mm):";
                edit_width = 8;
                value = "5";
            }
        }
        
        : edit_box {
            key = "joint_depth";
            label = "Joint Depth (mm):";
            edit_width = 8;
            value = "5";
        }
    }
    
    // Pattern settings
    : boxed_column {
        label = "Pattern Settings";
        
        : edit_box {
            key = "row_offset";
            label = "Row Offset (mm):";
            edit_width = 8;
            value = "150";
        }
        
        : radio_column {
            label = "Start Position";
            : radio_button {
                key = "start_left";
                label = "Left";
                value = "1";
            }
            : radio_button {
                key = "start_center";
                label = "Center";
            }
            : radio_button {
                key = "start_right";
                label = "Right";
            }
        }
    }
    
    // Random variations
    : boxed_column {
        label = "Random Variations (0.0 - 1.0)";
        
        : row {
            : edit_box {
                key = "random_length";
                label = "Length:";
                edit_width = 6;
                value = "0.0";
            }
            : edit_box {
                key = "random_height";
                label = "Height:";
                edit_width = 6;
                value = "0.0";
            }
        }
        
        : edit_box {
            key = "random_thickness";
            label = "Thickness:";
            edit_width = 6;
            value = "0.0";
        }
    }
    
    // Multiple sizes
    : boxed_column {
        label = "Multiple Sizes (Optional)";
        
        : edit_box {
            key = "multi_lengths";
            label = "Lengths (comma separated):";
            edit_width = 20;
            value = "";
        }
        
        : edit_box {
            key = "multi_heights";
            label = "Heights (comma separated):";
            edit_width = 20;
            value = "";
        }
    }
    
    // Layer settings
    : boxed_column {
        label = "Layer Settings";
        
        : row {
            : edit_box {
                key = "layer_elements";
                label = "Elements Layer:";
                edit_width = 12;
                value = "CLADZ-ELEMENTS";
            }
            : edit_box {
                key = "color_elements";
                label = "Color:";
                edit_width = 4;
                value = "1";
            }
        }
    }
    
    // Preset management
    : boxed_row {
        label = "Presets";
        
        : popup_list {
            key = "preset_list";
            edit_width = 15;
            value = "";
        }
        
        : button {
            key = "load_preset";
            label = "Load";
            width = 8;
        }
        
        : button {
            key = "save_preset";
            label = "Save";
            width = 8;
        }
        
        : button {
            key = "delete_preset";
            label = "Delete";
            width = 8;
        }
    }
    
    // Action buttons
    : row {
        : button {
            key = "preview";
            label = "Preview";
            width = 12;
        }
        
        : spacer { width = 2; }
        
        : button {
            key = "accept";
            label = "Create Layout";
            width = 15;
            is_default = true;
        }
        
        : button {
            key = "cancel";
            label = "Cancel";
            width = 12;
            is_cancel = true;
        }
    }
}