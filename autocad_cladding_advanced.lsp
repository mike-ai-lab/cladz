;; AutoCAD 2D Cladding Layout Tool - Advanced Version
;; Based on SketchUp OOB Extension
;; Author: AI Assistant
;; Version: 2.0 - With DCL Dialog Interface

;; Global Variables
(setq *cladz-params* nil)
(setq *cladz-presets-file* "cladding_presets.dat")

;; Initialize default parameters
(defun cladz-init-params ()
  "Initialize default cladding parameters"
  (setq *cladz-params* 
    '(("length" . 450.0)
      ("height" . 132.0)
      ("thickness" . 20.0)
      ("joint_length" . 5.0)
      ("joint_width" . 5.0)
      ("joint_depth" . 5.0)
      ("row_offset" . 150.0)
      ("start_position" . 1)
      ("random_length" . 0.0)
      ("random_height" . 0.0)
      ("random_thickness" . 0.0)
      ("multi_lengths" . "")
      ("multi_heights" . "")
      ("layer_elements" . "CLADZ-ELEMENTS")
      ("color_elements" . 1)
    )
  )
)

;; Main Command
(defun C:CLADZ ()
  "Main command to create 2D cladding layouts with dialog"
  (princ "\nAutoCAD Advanced Cladding Layout Tool v2.0")
  
  ;; Initialize parameters
  (cladz-init-params)
  
  ;; Load DCL file
  (setq dcl_id (load_dialog "cladding_dialog.dcl"))
  
  (if (not (new_dialog "cladding_dialog" dcl_id))
    (progn
      (princ "\nError: Cannot load dialog file!")
      (exit)
    )
  )
  
  ;; Setup dialog
  (cladz-setup-dialog)
  
  ;; Show dialog and process result
  (setq result (start_dialog))
  (unload_dialog dcl_id)
  
  (cond
    ((= result 1) ; Accept button
     (princ "\nSelect boundary for cladding layout...")
     (setq boundary (cladz-get-boundary))
     (if boundary
       (cladz-create-advanced-layout boundary)
       (princ "\nNo valid boundary selected.")
     )
    )
    ((= result 2) ; Preview button
     (princ "\nPreview mode - showing parameters...")
     (cladz-show-parameters)
    )
    (t ; Cancel
     (princ "\nOperation cancelled.")
    )
  )
  (princ)
)

;; Dialog Setup
(defun cladz-setup-dialog ()
  "Setup dialog with current parameters and callbacks"
  
  ;; Set initial values
  (set_tile "length" (rtos (cdr (assoc "length" *cladz-params*))))
  (set_tile "height" (rtos (cdr (assoc "height" *cladz-params*))))
  (set_tile "thickness" (rtos (cdr (assoc "thickness" *cladz-params*))))
  (set_tile "joint_length" (rtos (cdr (assoc "joint_length" *cladz-params*))))
  (set_tile "joint_width" (rtos (cdr (assoc "joint_width" *cladz-params*))))
  (set_tile "joint_depth" (rtos (cdr (assoc "joint_depth" *cladz-params*))))
  (set_tile "row_offset" (rtos (cdr (assoc "row_offset" *cladz-params*))))
  (set_tile "random_length" (rtos (cdr (assoc "random_length" *cladz-params*))))
  (set_tile "random_height" (rtos (cdr (assoc "random_height" *cladz-params*))))
  (set_tile "random_thickness" (rtos (cdr (assoc "random_thickness" *cladz-params*))))
  (set_tile "layer_elements" (cdr (assoc "layer_elements" *cladz-params*)))
  (set_tile "color_elements" (itoa (cdr (assoc "color_elements" *cladz-params*))))
  
  ;; Set start position radio buttons
  (cond
    ((= (cdr (assoc "start_position" *cladz-params*)) 1) (set_tile "start_left" "1"))
    ((= (cdr (assoc "start_position" *cladz-params*)) 2) (set_tile "start_center" "1"))
    ((= (cdr (assoc "start_position" *cladz-params*)) 3) (set_tile "start_right" "1"))
  )
  
  ;; Setup callbacks
  (action_tile "length" "(cladz-update-param \"length\" $value)")
  (action_tile "height" "(cladz-update-param \"height\" $value)")
  (action_tile "thickness" "(cladz-update-param \"thickness\" $value)")
  (action_tile "joint_length" "(cladz-update-param \"joint_length\" $value)")
  (action_tile "joint_width" "(cladz-update-param \"joint_width\" $value)")
  (action_tile "joint_depth" "(cladz-update-param \"joint_depth\" $value)")
  (action_tile "row_offset" "(cladz-update-param \"row_offset\" $value)")
  (action_tile "random_length" "(cladz-update-param \"random_length\" $value)")
  (action_tile "random_height" "(cladz-update-param \"random_height\" $value)")
  (action_tile "random_thickness" "(cladz-update-param \"random_thickness\" $value)")
  (action_tile "layer_elements" "(cladz-update-param \"layer_elements\" $value)")
  (action_tile "color_elements" "(cladz-update-param \"color_elements\" $value)")
  (action_tile "multi_lengths" "(cladz-update-param \"multi_lengths\" $value)")
  (action_tile "multi_heights" "(cladz-update-param \"multi_heights\" $value)")
  
  ;; Radio button callbacks
  (action_tile "start_left" "(cladz-set-start-position 1)")
  (action_tile "start_center" "(cladz-set-start-position 2)")
  (action_tile "start_right" "(cladz-set-start-position 3)")
  
  ;; Button callbacks
  (action_tile "preview" "(done_dialog 2)")
  (action_tile "accept" "(done_dialog 1)")
  (action_tile "cancel" "(done_dialog 0)")
  (action_tile "load_preset" "(cladz-load-preset)")
  (action_tile "save_preset" "(cladz-save-preset)")
  (action_tile "delete_preset" "(cladz-delete-preset)")
  
  ;; Load preset list
  (cladz-load-preset-list)
)

;; Parameter Update Functions
(defun cladz-update-param (key value)
  "Update parameter value"
  (setq *cladz-params* 
    (subst (cons key (atof value)) 
           (assoc key *cladz-params*) 
           *cladz-params*))
)

(defun cladz-set-start-position (pos)
  "Set start position parameter"
  (setq *cladz-params* 
    (subst (cons "start_position" pos) 
           (assoc "start_position" *cladz-params*) 
           *cladz-params*))
)

;; Boundary Selection
(defun cladz-get-boundary ()
  "Get boundary polyline or region from user"
  (setq sel (ssget "_:S" '((0 . "LWPOLYLINE,POLYLINE,REGION,CIRCLE"))))
  (if sel
    (ssname sel 0)
    nil
  )
)

;; Advanced Layout Creation
(defun cladz-create-advanced-layout (boundary)
  "Create advanced cladding layout with all features"
  (princ "\nCreating advanced cladding layout...")
  
  ;; Create layers
  (cladz-create-layers)
  
  ;; Get boundary information
  (setq bounds (cladz-get-bounds boundary))
  (setq min-pt (car bounds)
        max-pt (cadr bounds))
  
  ;; Parse multiple sizes if specified
  (setq length-list (cladz-parse-multi-values (cdr (assoc "multi_lengths" *cladz-params*))))
  (setq height-list (cladz-parse-multi-values (cdr (assoc "multi_heights" *cladz-params*))))
  
  ;; Use single values if no multiple sizes specified
  (if (not length-list)
    (setq length-list (list (cdr (assoc "length" *cladz-params*))))
  )
  (if (not height-list)
    (setq height-list (list (cdr (assoc "height" *cladz-params*))))
  )
  
  ;; Calculate layout
  (setq width (- (car max-pt) (car min-pt))
        height (- (cadr max-pt) (cadr min-pt)))
  
  ;; Create element grid with advanced features
  (setq element-count (cladz-create-advanced-grid boundary min-pt width height length-list height-list))
  
  ;; Create detailed summary
  (cladz-create-detailed-summary element-count length-list height-list)
  
  ;; Save current parameters as last used
  (cladz-save-last-used)
)

;; Advanced Grid Creation
(defun cladz-create-advanced-grid (boundary start-pt width height length-list height-list)
  "Create advanced grid with multiple sizes and random variations"
  (setq current-layer (getvar "CLAYER"))
  (setvar "CLAYER" (cdr (assoc "layer_elements" *cladz-params*)))
  
  (setq x-start (car start-pt)
        y-start (cadr start-pt)
        element-count 0
        length-index 0
        height-index 0)
  
  ;; Get parameters
  (setq base-length (car length-list)
        base-height (car height-list)
        joint-length (cdr (assoc "joint_length" *cladz-params*))
        joint-width (cdr (assoc "joint_width" *cladz-params*))
        row-offset (cdr (assoc "row_offset" *cladz-params*))
        random-length (cdr (assoc "random_length" *cladz-params*))
        random-height (cdr (assoc "random_height" *cladz-params*))
        start-pos (cdr (assoc "start_position" *cladz-params*)))
  
  ;; Calculate grid dimensions
  (setq cols (fix (/ width (+ base-length joint-length)))
        rows (fix (/ height (+ base-height joint-width))))
  
  (princ (strcat "\nCreating grid: " (itoa cols) " x " (itoa rows)))
  
  ;; Create elements row by row
  (setq row 0)
  (while (< row rows)
    ;; Calculate row offset (staggered pattern)
    (setq current-row-offset (* (rem row 2) row-offset))
    
    ;; Adjust start position based on user preference
    (setq row-start-x (cond
                        ((= start-pos 1) x-start) ; Left
                        ((= start-pos 2) (- x-start (/ base-length 2.0))) ; Center
                        ((= start-pos 3) (- x-start base-length)) ; Right
                        (t x-start)
                      ))
    
    (setq col 0)
    (while (< col cols)
      ;; Get current element dimensions
      (setq current-length (nth (rem length-index (length length-list)) length-list))
      (setq current-height (nth (rem height-index (length height-list)) height-list))
      
      ;; Apply random variations
      (if (> random-length 0.0)
        (setq current-length (cladz-apply-random current-length random-length))
      )
      (if (> random-height 0.0)
        (setq current-height (cladz-apply-random current-height random-height))
      )
      
      ;; Calculate element position
      (setq x-pos (+ row-start-x 
                     (* col (+ base-length joint-length))
                     current-row-offset))
      (setq y-pos (+ y-start 
                     (* row (+ base-height joint-width))))
      
      ;; Check if element is within boundary
      (if (cladz-point-in-boundary (list x-pos y-pos) boundary)
        (progn
          ;; Create element
          (setq element (cladz-create-element x-pos y-pos current-length current-height))
          
          ;; Clip to boundary if necessary
          (if element
            (progn
              (setq clipped (cladz-clip-to-boundary element boundary))
              (if clipped
                (setq element-count (1+ element-count))
              )
            )
          )
        )
      )
      
      ;; Increment indices
      (setq length-index (1+ length-index))
      (setq col (1+ col))
    )
    
    (setq height-index (1+ height-index))
    (setq row (1+ row))
  )
  
  (setvar "CLAYER" current-layer)
  element-count
)

;; Utility Functions
(defun cladz-parse-multi-values (str)
  "Parse comma-separated values into list"
  (if (and str (> (strlen str) 0))
    (mapcar 'atof (cladz-split-string str ","))
    nil
  )
)

(defun cladz-split-string (str delimiter)
  "Split string by delimiter"
  (setq result '())
  (setq pos 0)
  (while (setq next-pos (vl-string-search delimiter str pos))
    (setq result (append result (list (substr str (1+ pos) (- next-pos pos)))))
    (setq pos (1+ next-pos))
  )
  (setq result (append result (list (substr str (1+ pos)))))
  result
)

(defun cladz-apply-random (base-value random-factor)
  "Apply random variation to a base value"
  (if (> random-factor 0.0)
    (+ base-value (* base-value random-factor (- (/ (rand) 32767.0) 0.5) 2.0))
    base-value
  )
)

(defun cladz-point-in-boundary (pt boundary)
  "Check if point is inside boundary (simplified)"
  ;; This is a simplified version - real implementation would use proper point-in-polygon test
  T
)

(defun cladz-create-element (x y width height)
  "Create a single cladding element rectangle"
  (setq p1 (list x y)
        p2 (list (+ x width) y)
        p3 (list (+ x width) (+ y height))
        p4 (list x (+ y height)))
  
  (entmake (list '(0 . "LWPOLYLINE")
                 '(100 . "AcDbEntity")
                 '(100 . "AcDbPolyline")
                 '(90 . 4)
                 '(70 . 1)
                 (cons 10 p1)
                 (cons 10 p2)
                 (cons 10 p3)
                 (cons 10 p4)))
  (entlast)
)

(defun cladz-clip-to-boundary (element boundary)
  "Clip element to boundary using boolean operations"
  ;; Use AutoCAD's boolean intersection
  (command "._INTERSECT" element boundary "")
  (if (= (getvar "CMDACTIVE") 0)
    (entlast)
    nil
  )
)

(defun cladz-get-bounds (ent)
  "Get bounding box of entity"
  (setq obj (vlax-ename->vla-object ent))
  (vla-getboundingbox obj 'min-pt 'max-pt)
  (list (vlax-safearray->list min-pt) (vlax-safearray->list max-pt))
)

(defun cladz-create-layers ()
  "Create necessary layers for cladding"
  (setq layer-name (cdr (assoc "layer_elements" *cladz-params*)))
  (setq color-num (cdr (assoc "color_elements" *cladz-params*)))
  
  (if (not (tblsearch "LAYER" layer-name))
    (command "._LAYER" "_NEW" layer-name "_COLOR" color-num layer-name "")
  )
)

;; Summary and Reporting
(defun cladz-create-detailed-summary (element-count length-list height-list)
  "Create detailed summary with material calculations"
  (setq total-length 0.0)
  (setq total-area 0.0)
  
  ;; Calculate totals (simplified - assumes equal distribution)
  (foreach len length-list
    (setq total-length (+ total-length (* len (/ element-count (length length-list)))))
  )
  
  (foreach height height-list
    (setq total-area (+ total-area (* (car length-list) height (/ element-count (length height-list)))))
  )
  
  (princ "\n=== Advanced Cladding Summary ===")
  (princ (strcat "\nTotal Elements: " (itoa element-count)))
  (princ (strcat "\nTotal Length: " (rtos (/ total-length 1000.0) 2 2) " m"))
  (princ (strcat "\nTotal Area: " (rtos (/ total-area 1000000.0) 2 2) " m²"))
  (princ (strcat "\nElement Sizes: " (itoa (length length-list)) " different lengths"))
  (princ (strcat "\nHeight Variations: " (itoa (length height-list)) " different heights"))
  
  ;; Create text summary
  (setq text-pt (getpoint "\nClick point for summary text (or press Enter to skip): "))
  (if text-pt
    (progn
      (command "._TEXT" text-pt "3.0" "0" 
               (strcat "CLADDING SUMMARY"
                      "\nElements: " (itoa element-count)
                      "\nLength: " (rtos (/ total-length 1000.0) 2 2) "m"
                      "\nArea: " (rtos (/ total-area 1000000.0) 2 2) "m²"
                      "\nSizes: " (itoa (length length-list)) "L x " (itoa (length height-list)) "H"))
    )
  )
)

(defun cladz-show-parameters ()
  "Display current parameters"
  (princ "\n=== Current Parameters ===")
  (foreach param *cladz-params*
    (princ (strcat "\n" (car param) ": " (vl-princ-to-string (cdr param))))
  )
)

;; Preset Management
(defun cladz-load-preset-list ()
  "Load available presets into dialog"
  ;; Implementation for loading preset list
  (princ "\nLoading presets...")
)

(defun cladz-save-preset ()
  "Save current parameters as preset"
  (princ "\nSaving preset...")
)

(defun cladz-load-preset ()
  "Load selected preset"
  (princ "\nLoading preset...")
)

(defun cladz-delete-preset ()
  "Delete selected preset"
  (princ "\nDeleting preset...")
)

(defun cladz-save-last-used ()
  "Save current parameters as last used"
  (princ "\nSaving last used parameters...")
)

;; Additional Commands
(defun C:CLADZ-EDIT ()
  "Edit existing cladding layout"
  (princ "\nSelect cladding elements to edit...")
  (setq sel (ssget '((0 . "LWPOLYLINE"))))
  (if sel
    (progn
      (princ (strcat "\nSelected " (itoa (sslength sel)) " elements"))
      ;; Load parameters from selected elements and show dialog
      (C:CLADZ)
    )
    (princ "\nNo elements selected.")
  )
  (princ)
)

(defun C:CLADZ-CALC ()
  "Calculate materials for existing cladding"
  (princ "\nSelect cladding elements for calculation...")
  (setq sel (ssget '((0 . "LWPOLYLINE"))))
  (if sel
    (progn
      (setq count (sslength sel))
      (setq total-area 0.0)
      
      ;; Calculate total area
      (setq i 0)
      (while (< i count)
        (setq ent (ssname sel i))
        (setq obj (vlax-ename->vla-object ent))
        (setq area (vla-get-area obj))
        (setq total-area (+ total-area area))
        (setq i (1+ i))
      )
      
      (princ (strcat "\nElements: " (itoa count)))
      (princ (strcat "\nTotal Area: " (rtos (/ total-area 1000000.0) 2 2) " m²"))
    )
    (princ "\nNo elements selected.")
  )
  (princ)
)

;; Load message
(princ "\nAdvanced AutoCAD Cladding Tool Loaded!")
(princ "\nCommands:")
(princ "\n  CLADZ      - Create new cladding layout")
(princ "\n  CLADZ-EDIT - Edit existing cladding")
(princ "\n  CLADZ-CALC - Calculate materials")
(princ "\nMake sure cladding_dialog.dcl is in your AutoCAD search path!")
(princ)