;; CladzPro - Professional AutoCAD Cladding Layout Tool
;; Version 3.0 - Complete Professional Implementation
;; Author: AI Assistant
;; Date: 2024

;; ============================================================================
;; GLOBAL VARIABLES AND INITIALIZATION
;; ============================================================================

(setq *CladzPro-Version* "3.0")
(setq *CladzPro-Loaded* nil)

;; Global parameter storage
(if (not *CladzPro-Params*)
  (setq *CladzPro-Params* (list))
)

;; File paths
(setq *CladzPro-Support-Path* (strcat (getvar "ROAMABLEROOTPREFIX") "Support\\CladzPro\\"))
(setq *CladzPro-Presets-File* (strcat *CladzPro-Support-Path* "presets.dat"))
(setq *CladzPro-Config-File* (strcat *CladzPro-Support-Path* "config.dat"))

;; ============================================================================
;; UTILITY FUNCTIONS
;; ============================================================================

(defun CladzPro-CreateSupportFolder ()
  "Create support folder structure"
  (if (not (findfile *CladzPro-Support-Path*))
    (progn
      (vl-mkdir (vl-string-right-trim "\\" *CladzPro-Support-Path*))
      (princ (strcat "\nCreated CladzPro support folder: " *CladzPro-Support-Path*))
    )
  )
)

(defun CladzPro-GetUnits ()
  "Get current drawing units and return conversion factor to mm"
  (setq units (getvar "LUNITS"))
  (setq insunits (getvar "INSUNITS"))
  
  (cond
    ((= insunits 1) 1.0)      ; Inches to mm (25.4)
    ((= insunits 2) 25.4)     ; Feet to mm
    ((= insunits 4) 1.0)      ; Millimeters
    ((= insunits 5) 10.0)     ; Centimeters to mm
    ((= insunits 6) 1000.0)   ; Meters to mm
    (t 1.0)                   ; Default to mm
  )
)

(defun CladzPro-UnitsToString ()
  "Get unit string for display"
  (setq insunits (getvar "INSUNITS"))
  (cond
    ((= insunits 1) "inches")
    ((= insunits 2) "feet")
    ((= insunits 4) "mm")
    ((= insunits 5) "cm")
    ((= insunits 6) "m")
    (t "units")
  )
)

(defun CladzPro-ConvertFromMM (value)
  "Convert from mm to current drawing units"
  (/ value (CladzPro-GetUnits))
)

(defun CladzPro-ConvertToMM (value)
  "Convert from current drawing units to mm"
  (* value (CladzPro-GetUnits))
)

;; ============================================================================
;; PARAMETER MANAGEMENT
;; ============================================================================

(defun CladzPro-InitParams ()
  "Initialize default parameters"
  (setq *CladzPro-Params* 
    (list
      (cons "ElementLength" 450.0)      ; mm
      (cons "ElementHeight" 132.0)      ; mm
      (cons "ElementThickness" 20.0)    ; mm
      (cons "JointLength" 5.0)          ; mm
      (cons "JointHeight" 5.0)          ; mm
      (cons "JointDepth" 5.0)           ; mm
      (cons "RowOffset" 150.0)          ; mm
      (cons "StartPosition" 1)          ; 1=Left, 2=Center, 3=Right
      (cons "RandomLength" 0.0)         ; 0.0-1.0
      (cons "RandomHeight" 0.0)         ; 0.0-1.0
      (cons "RandomThickness" 0.0)      ; 0.0-1.0
      (cons "MultiLengths" "")          ; Comma separated
      (cons "MultiHeights" "")          ; Comma separated
      (cons "LayerElements" "CLADZ-ELEMENTS")
      (cons "LayerJoints" "CLADZ-JOINTS")
      (cons "LayerBoundary" "CLADZ-BOUNDARY")
      (cons "ColorElements" 1)
      (cons "ColorJoints" 2)
      (cons "ColorBoundary" 3)
      (cons "CreateJoints" 1)           ; 0=No, 1=Yes
      (cons "PrecisionMode" 1)          ; 0=Fast, 1=Precise
      (cons "TextHeight" 2.5)           ; mm
      (cons "ShowSummary" 1)            ; 0=No, 1=Yes
      (cons "CurrentPreset" "Default")
    )
  )
)

(defun CladzPro-GetParam (key)
  "Get parameter value"
  (cdr (assoc key *CladzPro-Params*))
)

(defun CladzPro-SetParam (key value)
  "Set parameter value"
  (setq *CladzPro-Params* 
    (subst (cons key value) 
           (assoc key *CladzPro-Params*) 
           *CladzPro-Params*))
)

;; ============================================================================
;; PRESET MANAGEMENT
;; ============================================================================

(defun CladzPro-SavePreset (name)
  "Save current parameters as preset"
  (CladzPro-CreateSupportFolder)
  
  (setq preset-data (list (cons "PresetName" name) *CladzPro-Params*))
  
  ;; Read existing presets
  (setq all-presets (CladzPro-LoadAllPresets))
  
  ;; Remove existing preset with same name
  (setq all-presets 
    (vl-remove-if '(lambda (x) (equal (cdr (assoc "PresetName" (car x))) name)) all-presets))
  
  ;; Add new preset
  (setq all-presets (cons preset-data all-presets))
  
  ;; Save to file
  (setq file (open *CladzPro-Presets-File* "w"))
  (if file
    (progn
      (foreach preset all-presets
        (prin1 preset file)
        (princ "\n" file)
      )
      (close file)
      (princ (strcat "\nPreset '" name "' saved successfully."))
      T
    )
    (progn
      (princ "\nError: Could not save preset file.")
      nil
    )
  )
)

(defun CladzPro-LoadPreset (name)
  "Load preset by name"
  (setq all-presets (CladzPro-LoadAllPresets))
  (setq preset (car (vl-member-if '(lambda (x) (equal (cdr (assoc "PresetName" (car x))) name)) all-presets)))
  
  (if preset
    (progn
      (setq *CladzPro-Params* (cadr preset))
      (CladzPro-SetParam "CurrentPreset" name)
      (princ (strcat "\nPreset '" name "' loaded successfully."))
      T
    )
    (progn
      (princ (strcat "\nPreset '" name "' not found."))
      nil
    )
  )
)

(defun CladzPro-LoadAllPresets ()
  "Load all presets from file"
  (if (findfile *CladzPro-Presets-File*)
    (progn
      (setq file (open *CladzPro-Presets-File* "r"))
      (setq presets '())
      (if file
        (progn
          (while (setq line (read-line file))
            (if (> (strlen line) 0)
              (setq presets (cons (read line) presets))
            )
          )
          (close file)
          (reverse presets)
        )
        '()
      )
    )
    '()
  )
)

(defun CladzPro-GetPresetNames ()
  "Get list of preset names"
  (setq all-presets (CladzPro-LoadAllPresets))
  (mapcar '(lambda (x) (cdr (assoc "PresetName" (car x)))) all-presets)
)

(defun CladzPro-DeletePreset (name)
  "Delete preset by name"
  (setq all-presets (CladzPro-LoadAllPresets))
  (setq filtered-presets 
    (vl-remove-if '(lambda (x) (equal (cdr (assoc "PresetName" (car x))) name)) all-presets))
  
  (if (/= (length all-presets) (length filtered-presets))
    (progn
      ;; Save filtered list
      (setq file (open *CladzPro-Presets-File* "w"))
      (if file
        (progn
          (foreach preset filtered-presets
            (prin1 preset file)
            (princ "\n" file)
          )
          (close file)
          (princ (strcat "\nPreset '" name "' deleted successfully."))
          T
        )
        (progn
          (princ "\nError: Could not save preset file.")
          nil
        )
      )
    )
    (progn
      (princ (strcat "\nPreset '" name "' not found."))
      nil
    )
  )
)

;; ============================================================================
;; LAYER MANAGEMENT
;; ============================================================================

(defun CladzPro-CreateLayer (name color)
  "Create layer with specified name and color"
  (if (not (tblsearch "LAYER" name))
    (progn
      (command "._LAYER" "_NEW" name "_COLOR" color name "")
      (princ (strcat "\nCreated layer: " name))
    )
  )
)

(defun CladzPro-SetupLayers ()
  "Create all necessary layers"
  (CladzPro-CreateLayer (CladzPro-GetParam "LayerElements") (CladzPro-GetParam "ColorElements"))
  (CladzPro-CreateLayer (CladzPro-GetParam "LayerJoints") (CladzPro-GetParam "ColorJoints"))
  (CladzPro-CreateLayer (CladzPro-GetParam "LayerBoundary") (CladzPro-GetParam "ColorBoundary"))
)

;; ============================================================================
;; GEOMETRY FUNCTIONS
;; ============================================================================

(defun CladzPro-GetBoundingBox (ent)
  "Get precise bounding box of entity"
  (setq obj (vlax-ename->vla-object ent))
  (vla-getboundingbox obj 'minpt 'maxpt)
  (list (vlax-safearray->list minpt) (vlax-safearray->list maxpt))
)

(defun CladzPro-PointInPoly (pt poly-pts)
  "Test if point is inside polygon using ray casting algorithm"
  (setq x (car pt) y (cadr pt))
  (setq inside nil)
  (setq j (1- (length poly-pts)))
  
  (setq i 0)
  (while (< i (length poly-pts))
    (setq xi (car (nth i poly-pts)) yi (cadr (nth i poly-pts)))
    (setq xj (car (nth j poly-pts)) yj (cadr (nth j poly-pts)))
    
    (if (and (or (and (> yi y) (<= yj y)) (and (<= yi y) (> yj y)))
             (< x (+ xj (* (/ (- y yj) (- yi yj)) (- xi xj)))))
      (setq inside (not inside))
    )
    
    (setq j i)
    (setq i (1+ i))
  )
  inside
)

(defun CladzPro-GetPolylineVertices (ent)
  "Get vertices of polyline entity"
  (setq obj (vlax-ename->vla-object ent))
  (setq coords (vlax-safearray->list (vlax-variant-value (vla-get-coordinates obj))))
  
  ;; Convert flat list to point list
  (setq vertices '())
  (setq i 0)
  (while (< i (length coords))
    (setq vertices (append vertices (list (list (nth i coords) (nth (1+ i) coords)))))
    (setq i (+ i 2))
  )
  vertices
)

(defun CladzPro-CreateRectangle (x y width height layer)
  "Create rectangle with precise coordinates"
  (setq old-layer (getvar "CLAYER"))
  (setvar "CLAYER" layer)
  
  (setq p1 (list x y))
  (setq p2 (list (+ x width) y))
  (setq p3 (list (+ x width) (+ y height)))
  (setq p4 (list x (+ y height)))
  
  (setq ent (entmake (list
    '(0 . "LWPOLYLINE")
    '(100 . "AcDbEntity")
    '(100 . "AcDbPolyline")
    '(90 . 4)
    '(70 . 1)
    (cons 10 p1)
    (cons 10 p2)
    (cons 10 p3)
    (cons 10 p4)
  )))
  
  (setvar "CLAYER" old-layer)
  (entlast)
)

;; ============================================================================
;; PRECISE BOUNDARY CUTTING
;; ============================================================================

(defun CladzPro-ClipElementToBoundary (element boundary)
  "Precisely clip element to boundary using boolean intersection"
  (if (and element boundary)
    (progn
      ;; Create copies for boolean operation
      (command "._COPY" element "" "0,0" "0,0")
      (setq element-copy (entlast))
      
      ;; Perform intersection
      (command "._INTERSECT" element-copy boundary "")
      
      ;; Check if intersection was successful
      (if (and (entlast) (/= (entlast) element-copy))
        (progn
          ;; Delete original element
          (entdel element)
          (entlast)
        )
        (progn
          ;; Intersection failed, delete copy and keep original
          (if (entget element-copy) (entdel element-copy))
          element
        )
      )
    )
    element
  )
)

(defun CladzPro-ElementIntersectsBoundary (x y width height boundary)
  "Check if element rectangle intersects with boundary"
  (setq vertices (CladzPro-GetPolylineVertices boundary))
  
  ;; Check if any corner of rectangle is inside boundary
  (setq corners (list
    (list x y)
    (list (+ x width) y)
    (list (+ x width) (+ y height))
    (list x (+ y height))
  ))
  
  (setq intersects nil)
  (foreach corner corners
    (if (CladzPro-PointInPoly corner vertices)
      (setq intersects T)
    )
  )
  
  ;; Also check if boundary center is inside rectangle
  (if (not intersects)
    (progn
      (setq bbox (CladzPro-GetBoundingBox boundary))
      (setq center (list 
        (/ (+ (caar bbox) (caadr bbox)) 2.0)
        (/ (+ (cadar bbox) (cadadr bbox)) 2.0)
      ))
      
      (if (and (>= (car center) x) (<= (car center) (+ x width))
               (>= (cadr center) y) (<= (cadr center) (+ y height)))
        (setq intersects T)
      )
    )
  )
  
  intersects
)

;; ============================================================================
;; LAYOUT GENERATION
;; ============================================================================

(defun CladzPro-ParseMultiValues (str)
  "Parse comma-separated values into list"
  (if (and str (> (strlen str) 0))
    (progn
      (setq result '())
      (setq temp-str str)
      (while (vl-string-search "," temp-str)
        (setq pos (vl-string-search "," temp-str))
        (setq val (substr temp-str 1 pos))
        (setq result (append result (list (atof val))))
        (setq temp-str (substr temp-str (+ pos 2)))
      )
      (setq result (append result (list (atof temp-str))))
      result
    )
    nil
  )
)

(defun CladzPro-ApplyRandomVariation (base-value random-factor)
  "Apply random variation to base value"
  (if (> random-factor 0.0)
    (+ base-value (* base-value random-factor (- (* 2.0 (/ (rand) 32767.0)) 1.0)))
    base-value
  )
)

(defun CladzPro-CreateLayout (boundary)
  "Create complete cladding layout with precise boundary cutting"
  (princ "\nCreating professional cladding layout...")
  
  ;; Setup layers
  (CladzPro-SetupLayers)
  
  ;; Get boundary information
  (setq bbox (CladzPro-GetBoundingBox boundary))
  (setq min-pt (car bbox))
  (setq max-pt (cadr bbox))
  (setq boundary-width (- (car max-pt) (car min-pt)))
  (setq boundary-height (- (cadr max-pt) (cadr min-pt)))
  
  ;; Convert parameters to drawing units
  (setq elem-length (CladzPro-ConvertFromMM (CladzPro-GetParam "ElementLength")))
  (setq elem-height (CladzPro-ConvertFromMM (CladzPro-GetParam "ElementHeight")))
  (setq joint-length (CladzPro-ConvertFromMM (CladzPro-GetParam "JointLength")))
  (setq joint-height (CladzPro-ConvertFromMM (CladzPro-GetParam "JointHeight")))
  (setq row-offset (CladzPro-ConvertFromMM (CladzPro-GetParam "RowOffset")))
  
  ;; Parse multiple sizes
  (setq length-list (CladzPro-ParseMultiValues (CladzPro-GetParam "MultiLengths")))
  (setq height-list (CladzPro-ParseMultiValues (CladzPro-GetParam "MultiHeights")))
  
  (if (not length-list) (setq length-list (list elem-length)))
  (if (not height-list) (setq height-list (list elem-height)))
  
  ;; Convert multi-size lists to drawing units
  (setq length-list (mapcar 'CladzPro-ConvertFromMM length-list))
  (setq height-list (mapcar 'CladzPro-ConvertFromMM height-list))
  
  ;; Calculate grid parameters
  (setq base-length (car length-list))
  (setq base-height (car height-list))
  (setq cols (fix (/ boundary-width (+ base-length joint-length))))
  (setq rows (fix (/ boundary-height (+ base-height joint-height))))
  
  (princ (strcat "\nGrid: " (itoa cols) " x " (itoa rows) " elements"))
  
  ;; Create elements with precise boundary cutting
  (setq element-count 0)
  (setq total-area 0.0)
  (setq length-index 0)
  (setq height-index 0)
  
  ;; Calculate start position
  (setq start-x (car min-pt))
  (setq start-y (cadr min-pt))
  
  ;; Adjust start position based on alignment
  (setq start-pos (CladzPro-GetParam "StartPosition"))
  (cond
    ((= start-pos 2) ; Center
     (setq start-x (- start-x (/ base-length 2.0)))
    )
    ((= start-pos 3) ; Right
     (setq start-x (- start-x base-length))
    )
  )
  
  ;; Generate grid
  (setq row 0)
  (while (< row rows)
    ;; Calculate row offset for staggered pattern
    (setq current-offset (* (rem row 2) row-offset))
    
    (setq col 0)
    (while (< col cols)
      ;; Get current element dimensions
      (setq current-length (nth (rem length-index (length length-list)) length-list))
      (setq current-height (nth (rem height-index (length height-list)) height-list))
      
      ;; Apply random variations
      (setq current-length (CladzPro-ApplyRandomVariation current-length (CladzPro-GetParam "RandomLength")))
      (setq current-height (CladzPro-ApplyRandomVariation current-height (CladzPro-GetParam "RandomHeight")))
      
      ;; Calculate element position
      (setq x-pos (+ start-x (* col (+ base-length joint-length)) current-offset))
      (setq y-pos (+ start-y (* row (+ base-height joint-height))))
      
      ;; Check if element intersects boundary
      (if (CladzPro-ElementIntersectsBoundary x-pos y-pos current-length current-height boundary)
        (progn
          ;; Create element
          (setq element (CladzPro-CreateRectangle x-pos y-pos current-length current-height 
                                                  (CladzPro-GetParam "LayerElements")))
          
          ;; Precisely clip to boundary if precision mode is enabled
          (if (= (CladzPro-GetParam "PrecisionMode") 1)
            (progn
              (setq clipped-element (CladzPro-ClipElementToBoundary element boundary))
              (if clipped-element
                (progn
                  (setq element-count (1+ element-count))
                  ;; Calculate area of clipped element
                  (setq obj (vlax-ename->vla-object clipped-element))
                  (setq area (vla-get-area obj))
                  (setq total-area (+ total-area area))
                )
              )
            )
            (progn
              (setq element-count (1+ element-count))
              (setq total-area (+ total-area (* current-length current-height)))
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
  
  ;; Create joints if enabled
  (if (= (CladzPro-GetParam "CreateJoints") 1)
    (CladzPro-CreateJoints boundary min-pt max-pt)
  )
  
  ;; Create summary
  (if (= (CladzPro-GetParam "ShowSummary") 1)
    (CladzPro-CreateSummary element-count total-area boundary)
  )
  
  (princ (strcat "\nLayout complete: " (itoa element-count) " elements created"))
  element-count
)

;; ============================================================================
;; JOINT CREATION
;; ============================================================================

(defun CladzPro-CreateJoints (boundary min-pt max-pt)
  "Create joint lines"
  (princ "\nCreating joints...")
  
  ;; Convert parameters
  (setq elem-length (CladzPro-ConvertFromMM (CladzPro-GetParam "ElementLength")))
  (setq elem-height (CladzPro-ConvertFromMM (CladzPro-GetParam "ElementHeight")))
  (setq joint-length (CladzPro-ConvertFromMM (CladzPro-GetParam "JointLength")))
  (setq joint-height (CladzPro-ConvertFromMM (CladzPro-GetParam "JointHeight")))
  
  (setq old-layer (getvar "CLAYER"))
  (setvar "CLAYER" (CladzPro-GetParam "LayerJoints"))
  
  ;; Create horizontal joint lines
  (setq y (+ (cadr min-pt) elem-height))
  (while (< y (cadr max-pt))
    (command "._LINE" (list (car min-pt) y) (list (car max-pt) y) "")
    (setq y (+ y elem-height joint-height))
  )
  
  ;; Create vertical joint lines
  (setq x (+ (car min-pt) elem-length))
  (while (< x (car max-pt))
    (command "._LINE" (list x (cadr min-pt)) (list x (cadr max-pt)) "")
    (setq x (+ x elem-length joint-length))
  )
  
  (setvar "CLAYER" old-layer)
)

;; ============================================================================
;; SUMMARY AND TEXT
;; ============================================================================

(defun CladzPro-CreateSummary (element-count total-area boundary)
  "Create properly formatted summary text"
  (setq bbox (CladzPro-GetBoundingBox boundary))
  (setq summary-pt (list (+ (caadr bbox) (* 2.0 (CladzPro-ConvertFromMM (CladzPro-GetParam "TextHeight"))))
                          (cadadr bbox)))
  
  ;; Convert area to appropriate units
  (setq unit-factor (CladzPro-GetUnits))
  (setq area-in-units (/ total-area (* unit-factor unit-factor)))
  (setq unit-string (CladzPro-UnitsToString))
  
  ;; Calculate total length
  (setq total-length (* element-count (CladzPro-GetParam "ElementLength")))
  (setq length-in-units (/ total-length unit-factor))
  
  ;; Create text height in drawing units
  (setq text-height (CladzPro-ConvertFromMM (CladzPro-GetParam "TextHeight")))
  
  ;; Create summary text with proper line spacing
  (setq old-layer (getvar "CLAYER"))
  (setvar "CLAYER" (CladzPro-GetParam "LayerBoundary"))
  
  (setq line-spacing (* text-height 1.5))
  (setq current-y (cadr summary-pt))
  
  ;; Title
  (command "._TEXT" (list (car summary-pt) current-y) text-height "0" "CLADDING SUMMARY")
  (setq current-y (- current-y line-spacing))
  
  ;; Separator line
  (command "._TEXT" (list (car summary-pt) current-y) text-height "0" "================")
  (setq current-y (- current-y line-spacing))
  
  ;; Element count
  (command "._TEXT" (list (car summary-pt) current-y) text-height "0" 
           (strcat "Elements: " (itoa element-count)))
  (setq current-y (- current-y line-spacing))
  
  ;; Total area
  (command "._TEXT" (list (car summary-pt) current-y) text-height "0" 
           (strcat "Total Area: " (rtos area-in-units 2 2) " " unit-string "²"))
  (setq current-y (- current-y line-spacing))
  
  ;; Total length
  (command "._TEXT" (list (car summary-pt) current-y) text-height "0" 
           (strcat "Total Length: " (rtos length-in-units 2 2) " " unit-string))
  (setq current-y (- current-y line-spacing))
  
  ;; Current preset
  (command "._TEXT" (list (car summary-pt) current-y) text-height "0" 
           (strcat "Preset: " (CladzPro-GetParam "CurrentPreset")))
  (setq current-y (- current-y line-spacing))
  
  ;; Date/time
  (command "._TEXT" (list (car summary-pt) current-y) text-height "0" 
           (strcat "Created: " (menucmd "M=$(edtime,$(getvar,date),DD/MM/YYYY)")))
  
  (setvar "CLAYER" old-layer)
  (princ "\nSummary text created")
)

;; ============================================================================
;; MAIN COMMANDS
;; ============================================================================

(defun C:CLADZPRO ()
  "Main CladzPro command with parameter dialog"
  (princ (strcat "\nCladzPro v" *CladzPro-Version* " - Professional Cladding Layout Tool"))
  
  ;; Initialize if not already done
  (if (not *CladzPro-Params*)
    (CladzPro-InitParams)
  )
  
  ;; Show parameter dialog
  (if (CladzPro-ShowDialog)
    (progn
      ;; Get boundary selection
      (princ "\nSelect boundary (polyline, region, or circle): ")
      (setq boundary (CladzPro-SelectBoundary))
      
      (if boundary
        (progn
          ;; Create layout
          (CladzPro-CreateLayout boundary)
          (princ "\nCladding layout created successfully!")
        )
        (princ "\nNo valid boundary selected.")
      )
    )
    (princ "\nOperation cancelled.")
  )
  (princ)
)

(defun CladzPro-SelectBoundary ()
  "Select boundary entity"
  (setq sel (entsel "\nSelect boundary: "))
  (if sel
    (progn
      (setq ent (car sel))
      (setq ent-type (cdr (assoc 0 (entget ent))))
      (if (member ent-type '("LWPOLYLINE" "POLYLINE" "REGION" "CIRCLE"))
        ent
        (progn
          (princ "\nInvalid entity type. Please select a polyline, region, or circle.")
          nil
        )
      )
    )
    nil
  )
)

;; ============================================================================
;; DIALOG INTERFACE (Simplified for now - can be enhanced with DCL)
;; ============================================================================

(defun CladzPro-ShowDialog ()
  "Show parameter input dialog (simplified command-line version)"
  (princ "\n=== CladzPro Parameters ===")
  (princ (strcat "\nCurrent units: " (CladzPro-UnitsToString)))
  (princ (strcat "\nCurrent preset: " (CladzPro-GetParam "CurrentPreset")))
  
  ;; Element dimensions
  (princ "\n--- Element Dimensions ---")
  (CladzPro-PromptParam "ElementLength" "Element Length" (CladzPro-UnitsToString))
  (CladzPro-PromptParam "ElementHeight" "Element Height" (CladzPro-UnitsToString))
  (CladzPro-PromptParam "ElementThickness" "Element Thickness" (CladzPro-UnitsToString))
  
  ;; Joint settings
  (princ "\n--- Joint Settings ---")
  (CladzPro-PromptParam "JointLength" "Joint Length Gap" (CladzPro-UnitsToString))
  (CladzPro-PromptParam "JointHeight" "Joint Height Gap" (CladzPro-UnitsToString))
  
  ;; Pattern settings
  (princ "\n--- Pattern Settings ---")
  (CladzPro-PromptParam "RowOffset" "Row Offset" (CladzPro-UnitsToString))
  
  ;; Start position
  (setq start-pos (getint (strcat "\nStart Position (1=Left, 2=Center, 3=Right) <" 
                                  (itoa (CladzPro-GetParam "StartPosition")) ">: ")))
  (if start-pos (CladzPro-SetParam "StartPosition" start-pos))
  
  ;; Random variations
  (princ "\n--- Random Variations (0.0-1.0) ---")
  (CladzPro-PromptParam "RandomLength" "Length Variation" "")
  (CladzPro-PromptParam "RandomHeight" "Height Variation" "")
  
  ;; Multiple sizes
  (princ "\n--- Multiple Sizes (Optional) ---")
  (setq multi-lengths (getstring (strcat "\nMultiple Lengths (comma separated) <" 
                                         (CladzPro-GetParam "MultiLengths") ">: ")))
  (if (/= multi-lengths "") (CladzPro-SetParam "MultiLengths" multi-lengths))
  
  (setq multi-heights (getstring (strcat "\nMultiple Heights (comma separated) <" 
                                         (CladzPro-GetParam "MultiHeights") ">: ")))
  (if (/= multi-heights "") (CladzPro-SetParam "MultiHeights" multi-heights))
  
  ;; Options
  (princ "\n--- Options ---")
  (setq create-joints (getint (strcat "\nCreate Joints (0=No, 1=Yes) <" 
                                      (itoa (CladzPro-GetParam "CreateJoints")) ">: ")))
  (if create-joints (CladzPro-SetParam "CreateJoints" create-joints))
  
  (setq precision-mode (getint (strcat "\nPrecision Mode (0=Fast, 1=Precise) <" 
                                       (itoa (CladzPro-GetParam "PrecisionMode")) ">: ")))
  (if precision-mode (CladzPro-SetParam "PrecisionMode" precision-mode))
  
  ;; Preset management
  (princ "\n--- Preset Management ---")
  (setq preset-names (CladzPro-GetPresetNames))
  (if preset-names
    (progn
      (princ "\nAvailable presets:")
      (foreach name preset-names
        (princ (strcat "\n  " name))
      )
    )
  )
  
  (setq action (getstring "\nPreset action (L=Load, S=Save, D=Delete, Enter=Continue): "))
  (cond
    ((or (= action "L") (= action "l"))
     (setq preset-name (getstring "\nPreset name to load: "))
     (if preset-name (CladzPro-LoadPreset preset-name))
    )
    ((or (= action "S") (= action "s"))
     (setq preset-name (getstring "\nPreset name to save: "))
     (if preset-name (CladzPro-SavePreset preset-name))
    )
    ((or (= action "D") (= action "d"))
     (setq preset-name (getstring "\nPreset name to delete: "))
     (if preset-name (CladzPro-DeletePreset preset-name))
    )
  )
  
  T ; Return success
)

(defun CladzPro-PromptParam (key description units)
  "Prompt for parameter value with unit conversion"
  (setq current-val (CladzPro-GetParam key))
  (setq display-val (if (member key '("ElementLength" "ElementHeight" "ElementThickness" 
                                      "JointLength" "JointHeight" "JointDepth" 
                                      "RowOffset" "TextHeight"))
                      (CladzPro-ConvertFromMM current-val)
                      current-val))
  
  ;; Ensure units is a string - compatible with older AutoCAD versions
  (if (not (= (type units) 'STR))
    (setq units (if units (vl-princ-to-string units) ""))
  )
  
  (setq prompt-str (strcat "\n" description 
                          (if (> (strlen units) 0) (strcat " (" units ")") "")
                          " <" (rtos display-val 2 2) ">: "))
  
  (setq new-val (getreal prompt-str))
  (if new-val
    (progn
      (if (member key '("ElementLength" "ElementHeight" "ElementThickness" 
                        "JointLength" "JointHeight" "JointDepth" 
                        "RowOffset" "TextHeight"))
        (setq new-val (CladzPro-ConvertToMM new-val))
      )
      (CladzPro-SetParam key new-val)
    )
  )
)

;; ============================================================================
;; ADDITIONAL COMMANDS
;; ============================================================================

(defun C:CLADZPRO-QUICK ()
  "Quick cladding with current parameters"
  (princ "\nQuick Cladding Layout")
  
  (if (not *CladzPro-Params*)
    (CladzPro-InitParams)
  )
  
  (setq boundary (CladzPro-SelectBoundary))
  (if boundary
    (progn
      (CladzPro-CreateLayout boundary)
      (princ "\nQuick layout created!")
    )
    (princ "\nNo boundary selected.")
  )
  (princ)
)

(defun C:CLADZPRO-PRESETS ()
  "Preset management command"
  (princ "\n=== CladzPro Preset Manager ===")
  
  (if (not *CladzPro-Params*)
    (CladzPro-InitParams)
  )
  
  (setq preset-names (CladzPro-GetPresetNames))
  (if preset-names
    (progn
      (princ "\nAvailable presets:")
      (setq i 1)
      (foreach name preset-names
        (princ (strcat "\n  " (itoa i) ". " name))
        (setq i (1+ i))
      )
    )
    (princ "\nNo presets found.")
  )
  
  (setq action (getstring "\nAction (L=Load, S=Save, D=Delete, Q=Quit): "))
  (cond
    ((or (= action "L") (= action "l"))
     (setq preset-name (getstring "\nPreset name to load: "))
     (if preset-name (CladzPro-LoadPreset preset-name))
    )
    ((or (= action "S") (= action "s"))
     (setq preset-name (getstring "\nPreset name to save: "))
     (if preset-name (CladzPro-SavePreset preset-name))
    )
    ((or (= action "D") (= action "d"))
     (setq preset-name (getstring "\nPreset name to delete: "))
     (if preset-name (CladzPro-DeletePreset preset-name))
    )
  )
  (princ)
)

(defun C:CLADZPRO-INFO ()
  "Show CladzPro information and current settings"
  (princ (strcat "\n=== CladzPro v" *CladzPro-Version* " ==="))
  (princ "\nProfessional AutoCAD Cladding Layout Tool")
  (princ (strcat "\nSupport folder: " *CladzPro-Support-Path*))
  (princ (strcat "\nCurrent units: " (CladzPro-UnitsToString)))
  
  (if *CladzPro-Params*
    (progn
      (princ "\n\nCurrent Parameters:")
      (princ (strcat "\nElement Length: " (rtos (CladzPro-ConvertFromMM (CladzPro-GetParam "ElementLength")) 2 2) " " (CladzPro-UnitsToString)))
      (princ (strcat "\nElement Height: " (rtos (CladzPro-ConvertFromMM (CladzPro-GetParam "ElementHeight")) 2 2) " " (CladzPro-UnitsToString)))
      (princ (strcat "\nCurrent Preset: " (CladzPro-GetParam "CurrentPreset")))
      (princ (strcat "\nPrecision Mode: " (if (= (CladzPro-GetParam "PrecisionMode") 1) "Enabled" "Disabled")))
    )
  )
  
  (princ "\n\nAvailable Commands:")
  (princ "\n  CLADZPRO        - Main command with full dialog")
  (princ "\n  CLADZPRO-QUICK  - Quick layout with current settings")
  (princ "\n  CLADZPRO-PRESETS - Preset management")
  (princ "\n  CLADZPRO-SETUP  - Setup and initialize CladzPro")
  (princ "\n  CLADZPRO-INFO   - Show this information")
  (princ)
)

(defun C:CLADZPRO-SETUP ()
  "Setup and initialize CladzPro system"
  (princ "\n=== CladzPro Quick Setup ===")
  
  ;; Create directories
  (princ "\nCreating CladzPro directories...")
  (CladzPro-CreateSupportFolder)
  
  ;; Create presets directory
  (setq presets-dir (strcat *CladzPro-Support-Path* "presets\\"))
  (if (not (findfile presets-dir))
    (progn
      (vl-mkdir (vl-string-right-trim "\\" presets-dir))
      (princ (strcat "\nCreated: " presets-dir))
    )
  )
  
  ;; Create help directory
  (setq help-dir (strcat *CladzPro-Support-Path* "help\\"))
  (if (not (findfile help-dir))
    (progn
      (vl-mkdir (vl-string-right-trim "\\" help-dir))
      (princ (strcat "\nCreated: " help-dir))
    )
  )
  
  ;; Create default presets
  (princ "\nCreating default presets...")
  (CladzPro-InitParams)
  
  ;; Save default preset
  (CladzPro-SavePreset "Default")
  
  ;; Create additional presets
  (CladzPro-SetParam "ElementLength" 600.0)
  (CladzPro-SetParam "ElementHeight" 150.0)
  (CladzPro-SavePreset "Large")
  
  (CladzPro-SetParam "ElementLength" 300.0)
  (CladzPro-SetParam "ElementHeight" 100.0)
  (CladzPro-SavePreset "Small")
  
  ;; Reset to default
  (CladzPro-LoadPreset "Default")
  
  ;; Create preset file list
  (setq preset-file (strcat presets-dir "default.txt"))
  (setq file (open preset-file "w"))
  (if file
    (progn
      (princ "CladzPro Default Presets\n" file)
      (princ "

;; ============================================================================
;; INITIALIZATION
;; ============================================================================

(defun CladzPro-Initialize ()
  "Initialize CladzPro system"
  (if (not *CladzPro-Loaded*)
    (progn
      (CladzPro-CreateSupportFolder)
      (CladzPro-InitParams)
      
      ;; Load default preset if it exists
      (if (member "Default" (CladzPro-GetPresetNames))
        (CladzPro-LoadPreset "Default")
        (progn
          ;; Create default preset
          (CladzPro-SavePreset "Default")
          (princ "\nDefault preset created.")
        )
      )
      
      (setq *CladzPro-Loaded* T)
      (princ (strcat "\nCladzPro v" *CladzPro-Version* " initialized successfully!"))
    )
  )
)

;; Auto-initialize when loaded
(CladzPro-Initialize)

;; Load message
(princ (strcat "\nCladzPro v" *CladzPro-Version* " - Professional AutoCAD Cladding Tool"))
(princ "\n=================================================================")
(princ "\nCommands:")
(princ "\n  CLADZPRO        - Create cladding layout with full parameters")
(princ "\n  CLADZPRO-QUICK  - Quick layout with current settings")
(princ "\n  CLADZPRO-PRESETS - Manage presets")
(princ "\n  CLADZPRO-INFO   - Show information and current settings")
(princ "\n=================================================================")
(princ "\nType CLADZPRO to start!")
(princ)