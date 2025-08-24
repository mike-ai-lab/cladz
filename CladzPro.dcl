// CladzPro Professional Dialog Interface
// Version 3.0 - Complete Professional Implementation

CladzPro_Main : dialog {
    label = "CladzPro - Professional Cladding Layout Tool";
    initial_focus = "elem_length";
    
    // Header with version info
    : text {
        label = "CladzPro v3.0 - Professional AutoCAD Cladding Tool";
        alignment = centered;
    }
    
    : spacer { height = 0.5; }
    
    // Main content in tabs-like layout
    : row {
        // Left column - Main parameters
        : boxed_column {
            label = "Element Dimensions";
            width = 25;
            
            : row {
                : edit_box {
                    key = "elem_length";
                    label = "Length:";
                    edit_width = 8;
                    value = "450";
                }
                : text {
                    key = "length_units";
                    label = "mm";
                    width = 3;
                }
            }
            
            : row {
                : edit_box {
                    key = "elem_height";
                    label = "Height:";
                    edit_width = 8;
                    value = "132";
                }
                : text {
                    key = "height_units";
                    label = "mm";
                    width = 3;
                }
            }
            
            : row {
                : edit_box {
                    key = "elem_thickness";
                    label = "Thickness:";
                    edit_width = 8;
                    value = "20";
                }
                : text {
                    key = "thickness_units";
                    label = "mm";
                    width = 3;
                }
            }
        }
        
        // Middle column - Joint and Pattern settings
        : column {
            : boxed_column {
                label = "Joint Settings";
                width = 25;
                
                : row {
                    : edit_box {
                        key = "joint_length";
                        label = "Length Gap:";
                        edit_width = 8;
                        value = "5";
                    }
                    : text {
                        key = "joint_length_units";
                        label = "mm";
                        width = 3;
                    }
                }
                
                : row {
                    : edit_box {
                        key = "joint_height";
                        label = "Height Gap:";
                        edit_width = 8;
                        value = "5";
                    }
                    : text {
                        key = "joint_height_units";
                        label = "mm";
                        width = 3;
                    }
                }
                
                : row {
                    : edit_box {
                        key = "joint_depth";
                        label = "Joint Depth:";
                        edit_width = 8;
                        value = "5";
                    }
                    : text {
                        key = "joint_depth_units";
                        label = "mm";
                        width = 3;
                    }
                }
            }
            
            : boxed_column {
                label = "Pattern Settings";
                width = 25;
                
                : row {
                    : edit_box {
                        key = "row_offset";
                        label = "Row Offset:";
                        edit_width = 8;
                        value = "150";
                    }
                    : text {
                        key = "row_offset_units";
                        label = "mm";
                        width = 3;
                    }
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
        }
        
        // Right column - Advanced settings
        : column {
            : boxed_column {
                label = "Random Variations";
                width = 25;
                
                : edit_box {
                    key = "random_length";
                    label = "Length (0.0-1.0):";
                    edit_width = 8;
                    value = "0.0";
                }
                
                : edit_box {
                    key = "random_height";
                    label = "Height (0.0-1.0):";
                    edit_width = 8;
                    value = "0.0";
                }
                
                : edit_box {
                    key = "random_thickness";
                    label = "Thickness (0.0-1.0):";
                    edit_width = 8;
                    value = "0.0";
                }
            }
            
            : boxed_column {
                label = "Options";
                width = 25;
                
                : toggle {
                    key = "create_joints";
                    label = "Create Joint Lines";
                    value = "1";
                }
                
                : toggle {
                    key = "precision_mode";
                    label = "Precision Boundary Cutting";
                    value = "1";
                }
                
                : toggle {
                    key = "show_summary";
                    label = "Show Summary Text";
                    value = "1";
                }
                
                : row {
                    : edit_box {
                        key = "text_height";
                        label = "Text Height:";
                        edit_width = 6;
                        value = "2.5";
                    }
                    : text {
                        key = "text_height_units";
                        label = "mm";
                        width = 3;
                    }
                }
            }
        }
    }
    
    : spacer { height = 0.5; }
    
    // Multiple sizes section
    : boxed_column {
        label = "Multiple Element Sizes (Optional - Comma Separated Values)";
        
        : row {
            : edit_box {
                key = "multi_lengths";
                label = "Multiple Lengths:";
                edit_width = 30;
                value = "";
            }
            : text {
                label = "Example: 450,600,750";
                width = 20;
            }
        }
        
        : row {
            : edit_box {
                key = "multi_heights";
                label = "Multiple Heights:";
                edit_width = 30;
                value = "";
            }
            : text {
                label = "Example: 132,150,180";
                width = 20;
            }
        }
    }
    
    : spacer { height = 0.5; }
    
    // Layer settings
    : boxed_row {
        label = "Layer Settings";
        
        : column {
            : row {
                : edit_box {
                    key = "layer_elements";
                    label = "Elements Layer:";
                    edit_width = 15;
                    value = "CLADZ-ELEMENTS";
                }
                : popup_list {
                    key = "color_elements";
                    label = "Color:";
                    edit_width = 8;
                    value = "1";
                    list = "1\n2\n3\n4\n5\n6\n7\n8\n9\n10\n11\n12\n13\n14\n15";
                }
            }
            
            : row {
                : edit_box {
                    key = "layer_joints";
                    label = "Joints Layer:";
                    edit_width = 15;
                    value = "CLADZ-JOINTS";
                }
                : popup_list {
                    key = "color_joints";
                    label = "Color:";
                    edit_width = 8;
                    value = "2";
                    list = "1\n2\n3\n4\n5\n6\n7\n8\n9\n10\n11\n12\n13\n14\n15";
                }
            }
        }
    }
    
    : spacer { height = 0.5; }
    
    // Preset management
    : boxed_row {
        label = "Preset Management";
        
        : popup_list {
            key = "preset_list";
            label = "Presets:";
            edit_width = 20;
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
        
        : edit_box {
            key = "new_preset_name";
            label = "New Preset Name:";
            edit_width = 15;
            value = "";
        }
    }
    
    : spacer { height = 0.5; }
    
    // Current settings display
    : boxed_column {
        label = "Current Settings";
        
        : row {
            : text {
                key = "current_units";
                label = "Drawing Units: mm";
                width = 20;
            }
            : text {
                key = "current_preset";
                label = "Current Preset: Default";
                width = 20;
            }
            : text {
                key = "estimated_elements";
                label = "Estimated Elements: 0";
                width = 20;
            }
        }
    }
    
    : spacer { height = 0.5; }
    
    // Action buttons
    : row {
        : button {
            key = "preview";
            label = "Preview Settings";
            width = 15;
        }
        
        : spacer { width = 2; }
        
        : button {
            key = "help";
            label = "Help";
            width = 10;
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

// Help dialog
CladzPro_Help : dialog {
    label = "CladzPro Help";
    width = 60;
    height = 30;
    
    : text {
        label = "CladzPro v3.0 - Professional AutoCAD Cladding Layout Tool";
        alignment = centered;
    }
    
    : spacer { height = 0.5; }
    
    : boxed_column {
        label = "Quick Start Guide";
        
        : text {
            label = "1. Set element dimensions (length, height, thickness)";
        }
        : text {
            label = "2. Configure joint spacing and pattern settings";
        }
        : text {
            label = "3. Optionally add random variations for realistic appearance";
        }
        : text {
            label = "4. Set multiple sizes for varied layouts (comma separated)";
        }
        : text {
            label = "5. Choose precision mode for accurate boundary cutting";
        }
        : text {
            label = "6. Save settings as presets for future use";
        }
        : text {
            label = "7. Click 'Create Layout' and select a boundary";
        }
    }
    
    : spacer { height = 0.5; }
    
    : boxed_column {
        label = "Key Features";
        
        : text {
            label = "• Precise boundary cutting with boolean operations";
        }
        : text {
            label = "• Automatic unit conversion based on drawing settings";
        }
        : text {
            label = "• Multiple element sizes for varied patterns";
        }
        : text {
            label = "• Random variations for realistic appearance";
        }
        : text {
            label = "• Staggered row patterns with configurable offset";
        }
        : text {
            label = "• Comprehensive preset management system";
        }
        : text {
            label = "• Professional summary text with calculations";
        }
        : text {
            label = "• Layer management with customizable colors";
        }
    }
    
    : spacer { height = 0.5; }
    
    : boxed_column {
        label = "Tips";
        
        : text {
            label = "• Use precision mode for complex boundaries";
        }
        : text {
            label = "• Save frequently used settings as presets";
        }
        : text {
            label = "• Random variations of 0.1-0.3 give realistic results";
        }
        : text {
            label = "• Multiple sizes create more interesting patterns";
        }
        : text {
            label = "• Row offset of 1/3 element length works well";
        }
    }
    
    : spacer { height = 1.0; }
    
    : button {
        key = "close_help";
        label = "Close";
        width = 12;
        alignment = centered;
        is_default = true;
    }
}

// Preview dialog
CladzPro_Preview : dialog {
    label = "CladzPro Layout Preview";
    width = 50;
    height = 25;
    
    : text {
        label = "Layout Preview and Calculations";
        alignment = centered;
    }
    
    : spacer { height = 0.5; }
    
    : boxed_column {
        label = "Current Parameters";
        
        : row {
            : text {
                key = "preview_length";
                label = "Element Length: 450 mm";
                width = 20;
            }
            : text {
                key = "preview_height";
                label = "Element Height: 132 mm";
                width = 20;
            }
        }
        
        : row {
            : text {
                key = "preview_joint_l";
                label = "Joint Length: 5 mm";
                width = 20;
            }
            : text {
                key = "preview_joint_h";
                label = "Joint Height: 5 mm";
                width = 20;
            }
        }
        
        : row {
            : text {
                key = "preview_offset";
                label = "Row Offset: 150 mm";
                width = 20;
            }
            : text {
                key = "preview_start";
                label = "Start Position: Left";
                width = 20;
            }
        }
    }
    
    : spacer { height = 0.5; }
    
    : boxed_column {
        label = "Estimated Results (Based on 10m x 3m boundary)";
        
        : text {
            key = "preview_elements";
            label = "Estimated Elements: 0";
        }
        : text {
            key = "preview_area";
            label = "Total Element Area: 0.00 m²";
        }
        : text {
            key = "preview_length_total";
            label = "Total Element Length: 0.00 m";
        }
        : text {
            key = "preview_coverage";
            label = "Boundary Coverage: 0%";
        }
    }
    
    : spacer { height = 0.5; }
    
    : boxed_column {
        label = "Variations";
        
        : text {
            key = "preview_random";
            label = "Random Variations: None";
        }
        : text {
            key = "preview_multi";
            label = "Multiple Sizes: None";
        }
    }
    
    : spacer { height = 1.0; }
    
    : row {
        : button {
            key = "update_preview";
            label = "Update";
            width = 12;
        }
        
        : spacer { width = 2; }
        
        : button {
            key = "close_preview";
            label = "Close";
            width = 12;
            is_default = true;
        }
    }
}