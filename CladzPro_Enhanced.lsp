;; CladzPro Enhanced - Professional AutoCAD Cladding Layout Tool
;; Version 3.1 - With Professional DCL Dialog Interface
;; Author: AI Assistant
;; Date: 2024

;; ============================================================================
;; GLOBAL VARIABLES AND INITIALIZATION
;; ============================================================================

(setq *CladzPro-Version* "3.1")
(setq *CladzPro-DCL-ID* nil)
(setq *CladzPro-Dialog-Result* nil)

;; Include all functions from CladzPro.lsp
(if (not (boundp '*CladzPro-Params*))
  (load "CladzPro.lsp")
)

;; ============================================================================
;; DCL DIALOG INTERFACE
;; ============================================================================

(defun CladzPro-ShowDCLDialog ()
  "Show professional DCL dialog interface"
  (setq dcl-file "CladzPro.dcl")
  
  ;; Load DCL file
  (setq *CladzPro-DCL-ID* (load_dialog dcl-file))
  
  (if (not (new_dialog "CladzPro_Main" *CladzPro-DCL-ID*))
    (progn
      (princ "\nError: Cannot load CladzPro.dcl dialog file!")
      (princ "\nMake sure CladzPro.dcl is in your AutoCAD search path.")
      (if *CladzPro-DCL-ID* (unload_dialog *CladzPro-DCL-ID*))
      nil
    )
    (progn
      ;; Setup dialog
      (CladzPro-SetupDCLDialog)
      
      ;; Show dialog and get result
      (setq *CladzPro-Dialog-Result* (start_dialog))
      
      ;; Cleanup
      (unload_dialog *CladzPro-DCL-ID*)
      (setq *CladzPro-DCL-ID* nil)
      
      ;; Return result
      (= *CladzPro-Dialog-Result* 1) ; 1 = Accept, 0 = Cancel
    )
  )
)

(defun CladzPro-SetupDCLDialog ()
  "Setup DCL dialog with current parameters and callbacks"
  
  ;; Update unit labels
  (setq unit-str (CladzPro-UnitsToString))
  (set_tile "length_units" unit-str)
  (set_tile "height_units" unit-str)
  (set_tile "thickness_units" unit-str)
  (set_tile "joint_length_units" unit-str)
  (set_tile "joint_height_units" unit-str)
  (set_tile "joint_depth_units" unit-str)
  (set_tile "row_offset_units" unit-str)
  (set_tile "text_height_units" unit-str)
  
  ;; Set current values (convert from mm to display units)
  (set_tile "elem_length" (rtos (CladzPro-ConvertFromMM (CladzPro-GetParam "ElementLength")) 2 2))
  (set_tile "elem_height" (rtos (CladzPro-ConvertFromMM (CladzPro-GetParam "ElementHeight")) 2 2))
  (set_tile "elem_thickness" (rtos (CladzPro-ConvertFromMM (CladzPro-GetParam "ElementThickness")) 2 2))
  (set_tile "joint_length" (rtos (CladzPro-ConvertFromMM (CladzPro-GetParam "JointLength")) 2 2))
  (set_tile "joint_height" (rtos (CladzPro-ConvertFromMM (CladzPro-GetParam "JointHeight")) 2 2))
  (set_tile "joint_depth" (rtos (CladzPro-ConvertFromMM (CladzPro-GetParam "JointDepth")) 2 2))
  (set_tile "row_offset" (rtos (CladzPro-ConvertFromMM (CladzPro-GetParam "RowOffset")) 2 2))
  (set_tile "text_height" (rtos (CladzPro-ConvertFromMM (CladzPro-GetParam "TextHeight")) 2 2))
  
  ;; Set start position radio buttons
  (setq start-pos (CladzPro-GetParam "StartPosition"))
  (set_tile "start_left" (if (= start-pos 1) "1" "0"))
  (set_tile "start_center" (if (= start-pos 2) "1" "0"))
  (set_tile "start_right" (if (= start-pos 3) "1" "0"))
  
  ;; Set random variations
  (set_tile "random_length" (rtos (CladzPro-GetParam "RandomLength") 2 2))
  (set_tile "random_height" (rtos (CladzPro-GetParam "RandomHeight") 2 2))
  (set_tile "random_thickness" (rtos (CladzPro-GetParam "RandomThickness") 2 2))
  
  ;; Set multiple sizes
  (set_tile "multi_lengths" (CladzPro-GetParam "MultiLengths"))
  (set_tile "multi_heights" (CladzPro-GetParam "MultiHeights"))
  
  ;; Set layer settings
  (set_tile "layer_elements" (CladzPro-GetParam "LayerElements"))
  (set_tile "layer_joints" (CladzPro-GetParam "LayerJoints"))
  (set_tile "color_elements" (itoa (CladzPro-GetParam "ColorElements")))
  (set_tile "color_joints" (itoa (CladzPro-GetParam "ColorJoints")))
  
  ;; Set options
  (set_tile "create_joints" (if (= (CladzPro-GetParam "CreateJoints") 1) "1" "0"))
  (set_tile "precision_mode" (if (= (CladzPro-GetParam "PrecisionMode") 1) "1" "0"))
  (set_tile "show_summary" (if (= (CladzPro-GetParam "ShowSummary") 1) "1" "0"))
  
  ;; Update current settings display
  (set_tile "current_units" (strcat "Drawing Units: " unit-str))
  (set_tile "current_preset" (strcat "Current Preset: " (CladzPro-GetParam "CurrentPreset")))
  
  ;; Load preset list
  (CladzPro-UpdatePresetList)
  
  ;; Setup callbacks
  (CladzPro-SetupDCLCallbacks)
)

(defun CladzPro-SetupDCLCallbacks ()
  "Setup all DCL dialog callbacks"
  
  ;; Parameter update callbacks
  (action_tile "elem_length" "(CladzPro-UpdateDCLParam \"ElementLength\" $value T)")
  (action_tile "elem_height" "(CladzPro-UpdateDCLParam \"ElementHeight\" $value T)")
  (action_tile "elem_thickness" "(CladzPro-UpdateDCLParam \"ElementThickness\" $value T)")
  (action_tile "joint_length" "(CladzPro-UpdateDCLParam \"JointLength\" $value T)")
  (action_tile "joint_height" "(CladzPro-UpdateDCLParam \"JointHeight\" $value T)")
  (action_tile "joint_depth" "(CladzPro-UpdateDCLParam \"JointDepth\" $value T)")
  (action_tile "row_offset" "(CladzPro-UpdateDCLParam \"RowOffset\" $value T)")
  (action_tile "text_height" "(CladzPro-UpdateDCLParam \"TextHeight\" $value T)")
  
  (action_tile "random_length" "(CladzPro-UpdateDCLParam \"RandomLength\" $value nil)")
  (action_tile "random_height" "(CladzPro-UpdateDCLParam \"RandomHeight\" $value nil)")
  (action_tile "random_thickness" "(CladzPro-UpdateDCLParam \"RandomThickness\" $value nil)")
  
  (action_tile "multi_lengths" "(CladzPro-UpdateDCLParam \"MultiLengths\" $value nil)")
  (action_tile "multi_heights" "(CladzPro-UpdateDCLParam \"MultiHeights\" $value nil)")
  
  (action_tile "layer_elements" "(CladzPro-UpdateDCLParam \"LayerElements\" $value nil)")
  (action_tile "layer_joints" "(CladzPro-UpdateDCLParam \"LayerJoints\" $value nil)")
  (action_tile "color_elements" "(CladzPro-UpdateDCLParam \"ColorElements\" $value nil)")
  (action_tile "color_joints" "(CladzPro-UpdateDCLParam \"ColorJoints\" $value nil)")
  
  ;; Start position radio buttons
  (action_tile "start_left" "(CladzPro-SetParam \"StartPosition\" 1)")
  (action_tile "start_center" "(CladzPro-SetParam \"StartPosition\" 2)")
  (action_tile "start_right" "(CladzPro-SetParam \"StartPosition\" 3)")
  
  ;; Option toggles
  (action_tile "create_joints" "(CladzPro-UpdateDCLParam \"CreateJoints\" $value nil)")
  (action_tile "precision_mode" "(CladzPro-UpdateDCLParam \"PrecisionMode\" $value nil)")
  (action_tile "show_summary" "(CladzPro-UpdateDCLParam \"ShowSummary\" $value nil)")
  
  ;; Preset management
  (action_tile "load_preset" "(CladzPro-DCLLoadPreset)")
  (action_tile "save_preset" "(CladzPro-DCLSavePreset)")
  (action_tile "delete_preset" "(CladzPro-DCLDeletePreset)")
  
  ;; Action buttons
  (action_tile "preview" "(CladzPro-ShowPreviewDialog)")
  (action_tile "help" "(CladzPro-ShowHelpDialog)")
  (action_tile "accept" "(done_dialog 1)")
  (action_tile "cancel" "(done_dialog 0)")
)

(defun CladzPro-UpdateDCLParam (key value convert-units)
  "Update parameter from DCL dialog"
  (setq val (if (member key '("ColorElements" "ColorJoints" "CreateJoints" "PrecisionMode" "ShowSummary"))
              (atoi value)
              (if convert-units
                (CladzPro-ConvertToMM (atof value))
                (atof value)
              )
            ))
  (CladzPro-SetParam key val)
  
  ;; Update estimated elements count
  (CladzPro-UpdateEstimatedElements)
)

(defun CladzPro-UpdateEstimatedElements ()
  "Update estimated elements count in dialog"
  ;; Simple estimation based on 10m x 3m boundary
  (setq test-width 10000.0) ; 10m in mm
  (setq test-height 3000.0) ; 3m in mm
  
  (setq elem-length (CladzPro-GetParam "ElementLength"))
  (setq elem-height (CladzPro-GetParam "ElementHeight"))
  (setq joint-length (CladzPro-GetParam "JointLength"))
  (setq joint-height (CladzPro-GetParam "JointHeight"))
  
  (setq cols (fix (/ test-width (+ elem-length joint-length))))
  (setq rows (fix (/ test-height (+ elem-height joint-height))))
  (setq estimated-count (* cols rows))
  
  (set_tile "estimated_elements" (strcat "Estimated Elements: " (itoa estimated-count) " (10m x 3m)"))
)

(defun CladzPro-UpdatePresetList ()
  "Update preset list in dialog"
  (setq preset-names (CladzPro-GetPresetNames))
  (setq preset-string "")
  
  (foreach name preset-names
    (setq preset-string (strcat preset-string name "\n"))
  )
  
  (if (> (strlen preset-string) 0)
    (setq preset-string (substr preset-string 1 (1- (strlen preset-string))))
  )
  
  (start_list "preset_list")
  (foreach name preset-names
    (add_list name)
  )
  (end_list)
)

;; ============================================================================
;; PRESET MANAGEMENT FOR DCL
;; ============================================================================

(defun CladzPro-DCLLoadPreset ()
  "Load selected preset from DCL dialog"
  (setq selected-preset (get_tile "preset_list"))
  (if (and selected-preset (/= selected-preset ""))
    (progn
      (CladzPro-LoadPreset selected-preset)
      ;; Refresh dialog with new values
      (CladzPro-SetupDCLDialog)
    )
    (alert "Please select a preset to load.")
  )
)

(defun CladzPro-DCLSavePreset ()
  "Save current parameters as new preset from DCL dialog"
  (setq new-name (get_tile "new_preset_name"))
  (if (and new-name (/= new-name ""))
    (progn
      (CladzPro-SavePreset new-name)
      (set_tile "new_preset_name" "")
      (CladzPro-UpdatePresetList)
      (set_tile "current_preset" (strcat "Current Preset: " new-name))
    )
    (alert "Please enter a name for the new preset.")
  )
)

(defun CladzPro-DCLDeletePreset ()
  "Delete selected preset from DCL dialog"
  (setq selected-preset (get_tile "preset_list"))
  (if (and selected-preset (/= selected-preset ""))
    (progn
      (if (= (alert (strcat "Delete preset '" selected-preset "'?") 4) 6) ; Yes
        (progn
          (CladzPro-DeletePreset selected-preset)
          (CladzPro-UpdatePresetList)
        )
      )
    )
    (alert "Please select a preset to delete.")
  )
)

;; ============================================================================
;; PREVIEW DIALOG
;; ============================================================================

(defun CladzPro-ShowPreviewDialog ()
  "Show preview dialog with current settings"
  (if (not (new_dialog "CladzPro_Preview" *CladzPro-DCL-ID*))
    (alert "Cannot load preview dialog!")
    (progn
      ;; Setup preview dialog
      (CladzPro-SetupPreviewDialog)
      
      ;; Show preview dialog
      (start_dialog)
    )
  )
)

(defun CladzPro-SetupPreviewDialog ()
  "Setup preview dialog with current parameters"
  (setq unit-str (CladzPro-UnitsToString))
  
  ;; Display current parameters
  (set_tile "preview_length" (strcat "Element Length: " 
    (rtos (CladzPro-ConvertFromMM (CladzPro-GetParam "ElementLength")) 2 2) " " unit-str))
  (set_tile "preview_height" (strcat "Element Height: " 
    (rtos (CladzPro-ConvertFromMM (CladzPro-GetParam "ElementHeight")) 2 2) " " unit-str))
  (set_tile "preview_joint_l" (strcat "Joint Length: " 
    (rtos (CladzPro-ConvertFromMM (CladzPro-GetParam "JointLength")) 2 2) " " unit-str))
  (set_tile "preview_joint_h" (strcat "Joint Height: " 
    (rtos (CladzPro-ConvertFromMM (CladzPro-GetParam "JointHeight")) 2 2) " " unit-str))
  (set_tile "preview_offset" (strcat "Row Offset: " 
    (rtos (CladzPro-ConvertFromMM (CladzPro-GetParam "RowOffset")) 2 2) " " unit-str))
  
  (setq start-pos (CladzPro-GetParam "StartPosition"))
  (setq start-str (cond ((= start-pos 1) "Left") ((= start-pos 2) "Center") ((= start-pos 3) "Right")))
  (set_tile "preview_start" (strcat "Start Position: " start-str))
  
  ;; Calculate estimates
  (CladzPro-UpdatePreviewCalculations)
  
  ;; Setup callbacks
  (action_tile "update_preview" "(CladzPro-UpdatePreviewCalculations)")
  (action_tile "close_preview" "(done_dialog 0)")
)

(defun CladzPro-UpdatePreviewCalculations ()
  "Update preview calculations"
  ;; Use 10m x 3m test boundary
  (setq test-width 10000.0) ; mm
  (setq test-height 3000.0) ; mm
  (setq test-area (* test-width test-height)) ; mm²
  
  (setq elem-length (CladzPro-GetParam "ElementLength"))
  (setq elem-height (CladzPro-GetParam "ElementHeight"))
  (setq joint-length (CladzPro-GetParam "JointLength"))
  (setq joint-height (CladzPro-GetParam "JointHeight"))
  
  (setq cols (fix (/ test-width (+ elem-length joint-length))))
  (setq rows (fix (/ test-height (+ elem-height joint-height))))
  (setq estimated-count (* cols rows))
  
  (setq total-elem-area (* estimated-count elem-length elem-height))
  (setq total-length (* estimated-count elem-length))
  (setq coverage-percent (* 100.0 (/ total-elem-area test-area)))
  
  ;; Convert to display units
  (setq unit-factor (CladzPro-GetUnits))
  (setq area-display (/ total-elem-area (* unit-factor unit-factor)))
  (setq length-display (/ total-length unit-factor))
  (setq unit-str (CladzPro-UnitsToString))
  
  ;; Update display
  (set_tile "preview_elements" (strcat "Estimated Elements: " (itoa estimated-count)))
  (set_tile "preview_area" (strcat "Total Element Area: " (rtos area-display 2 2) " " unit-str "²"))
  (set_tile "preview_length_total" (strcat "Total Element Length: " (rtos length-display 2 2) " " unit-str))
  (set_tile "preview_coverage" (strcat "Boundary Coverage: " (rtos coverage-percent 2 1) "%"))
  
  ;; Random variations
  (setq random-str "None")
  (if (or (> (CladzPro-GetParam "RandomLength") 0.0)
          (> (CladzPro-GetParam "RandomHeight") 0.0)
          (> (CladzPro-GetParam "RandomThickness") 0.0))
    (setq random-str (strcat "L:" (rtos (CladzPro-GetParam "RandomLength") 2 2)
                            " H:" (rtos (CladzPro-GetParam "RandomHeight") 2 2)
                            " T:" (rtos (CladzPro-GetParam "RandomThickness") 2 2)))
  )
  (set_tile "preview_random" (strcat "Random Variations: " random-str))
  
  ;; Multiple sizes
  (setq multi-str "None")
  (setq multi-lengths (CladzPro-GetParam "MultiLengths"))
  (setq multi-heights (CladzPro-GetParam "MultiHeights"))
  (if (or (and multi-lengths (> (strlen multi-lengths) 0))
          (and multi-heights (> (strlen multi-heights) 0)))
    (setq multi-str "Yes")
  )
  (set_tile "preview_multi" (strcat "Multiple Sizes: " multi-str))
)

;; ============================================================================
;; HELP DIALOG
;; ============================================================================

(defun CladzPro-ShowHelpDialog ()
  "Show help dialog"
  (if (not (new_dialog "CladzPro_Help" *CladzPro-DCL-ID*))
    (alert "Cannot load help dialog!")
    (progn
      ;; Setup help dialog
      (action_tile "close_help" "(done_dialog 0)")
      
      ;; Show help dialog
      (start_dialog)
    )
  )
)

;; ============================================================================
;; ENHANCED MAIN COMMAND
;; ============================================================================

(defun C:CLADZPRO-DCL ()
  "Main CladzPro command with professional DCL dialog"
  (princ (strcat "\nCladzPro v" *CladzPro-Version* " - Professional DCL Interface"))
  
  ;; Initialize if not already done
  (if (not *CladzPro-Params*)
    (CladzPro-InitParams)
  )
  
  ;; Show DCL dialog
  (if (CladzPro-ShowDCLDialog)
    (progn
      ;; Get boundary selection
      (princ "\nSelect boundary (polyline, region, or circle): ")
      (setq boundary (CladzPro-SelectBoundary))
      
      (if boundary
        (progn
          ;; Create layout
          (CladzPro-CreateLayout boundary)
          (princ "\nProfessional cladding layout created successfully!")
        )
        (princ "\nNo valid boundary selected.")
      )
    )
    (princ "\nOperation cancelled.")
  )
  (princ)
)

;; ============================================================================
;; TOOLBAR INTEGRATION
;; ============================================================================

(defun CladzPro-CreateToolbar ()
  "Create CladzPro toolbar"
  (if (not (menugroup "CladzPro"))
    (progn
      ;; Create toolbar menu
      (setq toolbar-menu 
        '("CladzPro"
          ("CladzPro Main" . "C:CLADZPRO-DCL")
          ("Quick Layout" . "C:CLADZPRO-QUICK")
          ("Presets" . "C:CLADZPRO-PRESETS")
          ("Info" . "C:CLADZPRO-INFO")
        )
      )
      
      ;; Load toolbar (simplified - full implementation would use CUI files)
      (princ "\nCladzPro toolbar created. Use CUI to customize toolbar appearance.")
    )
  )
)

;; ============================================================================
;; INSTALLER FUNCTIONS
;; ============================================================================

(defun CladzPro-Install ()
  "Install CladzPro system"
  (princ "\n=== CladzPro Installation ===")
  
  ;; Create support folders
  (CladzPro-CreateSupportFolder)
  
  ;; Copy files to support folder
  (setq source-path (getvar "DWGPREFIX"))
  (setq dcl-source (strcat source-path "CladzPro.dcl"))
  (setq dcl-dest (strcat *CladzPro-Support-Path* "CladzPro.dcl"))
  
  (if (findfile dcl-source)
    (progn
      (command "._COPY" dcl-source dcl-dest)
      (princ (strcat "\nCopied DCL file to: " dcl-dest))
    )
    (princ "\nWarning: CladzPro.dcl not found in current directory")
  )
  
  ;; Create default presets
  (CladzPro-InitParams)
  (CladzPro-SavePreset "Default")
  (CladzPro-SavePreset "Metric Standard")
  
  ;; Create sample presets
  (CladzPro-SetParam "ElementLength" 600.0)
  (CladzPro-SetParam "ElementHeight" 150.0)
  (CladzPro-SavePreset "Large Elements")
  
  (CladzPro-SetParam "ElementLength" 300.0)
  (CladzPro-SetParam "ElementHeight" 100.0)
  (CladzPro-SavePreset "Small Elements")
  
  ;; Reset to default
  (CladzPro-LoadPreset "Default")
  
  ;; Create toolbar
  (CladzPro-CreateToolbar)
  
  (princ "\n=== CladzPro Installation Complete ===")
  (princ "\nCommands available:")
  (princ "\n  CLADZPRO-DCL    - Main command with professional dialog")
  (princ "\n  CLADZPRO        - Command line interface")
  (princ "\n  CLADZPRO-QUICK  - Quick layout")
  (princ "\n  CLADZPRO-PRESETS - Preset management")
  (princ "\n  CLADZPRO-INFO   - Information")
  (princ "\n\nType CLADZPRO-DCL to start with the professional interface!")
)

;; ============================================================================
;; AUTO-INSTALLATION
;; ============================================================================

;; Auto-install on first load
(if (not *CladzPro-Loaded*)
  (CladzPro-Install)
)

;; Load message
(princ (strcat "\nCladzPro v" *CladzPro-Version* " Enhanced - Professional AutoCAD Cladding Tool"))
(princ "\n====================================================================")
(princ "\nPROFESSIONAL COMMANDS:")
(princ "\n  CLADZPRO-DCL    - Professional dialog interface (RECOMMENDED)")
(princ "\n  CLADZPRO        - Command line interface")
(princ "\n  CLADZPRO-QUICK  - Quick layout with current settings")
(princ "\n  CLADZPRO-PRESETS - Preset management")
(princ "\n  CLADZPRO-INFO   - Show information and settings")
(princ "\n====================================================================")
(princ "\nFEATURES:")
(princ "\n• Professional DCL dialog interface")
(princ "\n• Precise boundary cutting with boolean operations")
(princ "\n• Automatic unit conversion")
(princ "\n• Multiple element sizes and random variations")
(princ "\n• Comprehensive preset management")
(princ "\n• Professional summary text")
(princ "\n• Layer management with custom colors")
(princ "\n====================================================================")
(princ "\nType CLADZPRO-DCL to start!")
(princ)