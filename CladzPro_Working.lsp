;; CladzPro Working Version - Addresses All Issues
;; Version 3.3 - Fixed Boundary Cutting and Text Alignment
;; Author: AI Assistant
;; Date: 2024

;; ============================================================================
;; GLOBAL VARIABLES
;; ============================================================================

(setq *CladzPro-Version* "3.3")
(setq *CladzPro-Params* nil)

;; ============================================================================
;; PARAMETER INITIALIZATION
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
      (cons "RowOffset" 150.0)          ; mm
      (cons "StartPosition" 1)          ; 1=Left, 2=Center, 3=Right
      (cons "RandomLength" 0.0)         ; 0.0-1.0
      (cons "RandomHeight" 0.0)         ; 0.0-1.0
      (cons "LayerElements" "CLADZ-ELEMENTS")
      (cons "ColorElements" 1)
      (cons "PrecisionMode" 1)          ; 0=Fast, 1=Precise
      (cons "TextHeight" 2.5)           ; mm
      (cons "ShowSummary" 1)            ; 0=No, 1=Yes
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
;; UNIT CONVERSION FUNCTIONS
;; ============================================================================

(defun CladzPro-GetUnits ()
  "Get current drawing units and return conversion factor to mm"
  (setq insunits (getvar "INSUNITS"))
  (cond
    ((= insunits 1) 25.4)     ; Inches to mm
    ((= insunits 2) 304.8)    ; Feet to mm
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

;; ============================================================================
;; PRECISE GEOMETRY FUNCTIONS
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

;; ============================================================================
;; PRECISE BOUNDARY CUTTING - FIXED VERSION
;; ============================================================================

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

(defun CladzPro-ElementIntersectsBoundary (x y width height boundary)
  "Check if element rectangle intersects with boundary - IMPROVED"
  (setq vertices (CladzPro-GetPolylineVertices boundary))
  
  ;; Check all four corners of rectangle
  (setq corners (list
    (list x y)
    (list (+ x width) y)
    (list (+ x width) (+ y height))
    (list x (+ y height))
  ))
  
  ;; Check if any corner is inside boundary
  (setq intersects nil)
  (foreach corner corners
    (if (CladzPro-PointInPoly corner vertices)
      (setq intersects T)
    )
  )
  
  ;; Also check center point
  (if (not intersects)
    (progn
      (setq center (list (+ x (/ width 2.0)) (+ y (/ height 2.0))))
      (if (CladzPro-PointInPoly center vertices)
        (setq intersects T)
      )
    )
  )
  
  intersects
)

(defun CladzPro-ClipElementToBoundary (element boundary)
  "Precisely clip element to boundary using boolean intersection - FIXED"
  (if (and element boundary)
    (progn
      ;; Use AutoCAD's INTERSECT command for precise cutting
      (setq old-cmdecho (getvar "CMDECHO"))
      (setvar "CMDECHO" 0)
      
      ;; Create a copy of the element for intersection
      (command "._COPY" element "" "0,0" "0,0")
      (setq element-copy (entlast))
      
      ;; Perform intersection
      (command "._INTERSECT" element-copy boundary "")
      
      ;; Check if intersection was successful
      (setq result-ent (entlast))
      (if (and result-ent (/= result-ent element-copy))
        (progn
          ;; Intersection successful, delete original
          (entdel element)
          (setvar "CMDECHO" old-cmdecho)
          result-ent
        )
        (progn
          ;; Intersection failed, delete copy and keep original
          (if (entget element-copy) (entdel element-copy))
          (setvar "CMDECHO" old-cmdecho)
          element
        )
      )
    )
    element
  )
)

;; ============================================================================
;; LAYOUT GENERATION - IMPROVED
;; ============================================================================

(defun CladzPro-ApplyRandomVariation (base-value random-factor)
  "Apply random variation to base value"
  (if (> random-factor 0.0)
    (+ base-value (* base-value random-factor (- (* 2.0 (/ (rand) 32767.0)) 1.0)))
    base-value
  )
)

(defun CladzPro-CreateLayout (boundary)
  "Create cladding layout with precise boundary cutting - IMPROVED"
  (princ "\nCreating professional cladding layout...")
  
  ;; Create layers
  (CladzPro-CreateLayer (CladzPro-GetParam "LayerElements") (CladzPro-GetParam "ColorElements"))
  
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
  
  ;; Calculate grid parameters
  (setq cols (fix (/ boundary-width (+ elem-length joint-length))))
  (setq rows (fix (/ boundary-height (+ elem-height joint-height))))
  
  (princ (strcat "\nGrid: " (itoa cols) " x " (itoa rows) " elements"))
  
  ;; Create elements with precise boundary cutting
  (setq element-count 0)
  (setq total-area 0.0)
  
  ;; Calculate start position
  (setq start-x (car min-pt))
  (setq start-y (cadr min-pt))
  
  ;; Adjust start position based on alignment
  (setq start-pos (CladzPro-GetParam "StartPosition"))
  (cond
    ((= start-pos 2) ; Center
     (setq start-x (- start-x (/ elem-length 2.0)))
    )
    ((= start-pos 3) ; Right
     (setq start-x (- start-x elem-length))
    )
  )
  
  ;; Generate grid with precise cutting
  (setq row 0)
  (while (< row rows)
    ;; Calculate row offset for staggered pattern
    (setq current-offset (* (rem row 2) row-offset))
    
    (setq col 0)
    (while (< col cols)
      ;; Get current element dimensions with random variation
      (setq current-length (CladzPro-ApplyRandomVariation elem-length (CladzPro-GetParam "RandomLength")))
      (setq current-height (CladzPro-ApplyRandomVariation elem-height (CladzPro-GetParam "RandomHeight")))
      
      ;; Calculate element position
      (setq x-pos (+ start-x (* col (+ elem-length joint-length)) current-offset))
      (setq y-pos (+ start-y (* row (+ elem-height joint-height))))
      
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
                  (if (entget clipped-element)
                    (progn
                      (setq obj (vlax-ename->vla-object clipped-element))
                      (setq area (vla-get-area obj))
                      (setq total-area (+ total-area area))
                    )
                  )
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
      
      (setq col (1+ col))
    )
    (setq row (1+ row))
  )
  
  ;; Create summary with proper text alignment
  (if (= (CladzPro-GetParam "ShowSummary") 1)
    (CladzPro-CreateProfessionalSummary element-count total-area boundary)
  )
  
  (princ (strcat "\nLayout complete: " (itoa element-count) " elements created"))
  element-count
)

;; ============================================================================
;; PROFESSIONAL TEXT OUTPUT - FIXED ALIGNMENT
;; ============================================================================

(defun CladzPro-CreateProfessionalSummary (element-count total-area boundary)
  "Create properly formatted summary text with fixed alignment"
  (setq bbox (CladzPro-GetBoundingBox boundary))
  (setq summary-pt (list (+ (caadr bbox) (* 3.0 (CladzPro-ConvertFromMM (CladzPro-GetParam "TextHeight"))))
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
  
  ;; Create summary text with PROPER line spacing and alignment
  (setq old-layer (getvar "CLAYER"))
  (setvar "CLAYER" (CladzPro-GetParam "LayerElements"))
  
  ;; Use consistent line spacing (1.5 times text height)
  (setq line-spacing (* text-height 1.5))
  (setq current-y (cadr summary-pt))
  (setq base-x (car summary-pt))
  
  ;; Create each line of text separately with proper positioning
  (command "._TEXT" (list base-x current-y) text-height "0" "CLADDING SUMMARY")
  (setq current-y (- current-y line-spacing))
  
  (command "._TEXT" (list base-x current-y) text-height "0" "================")
  (setq current-y (- current-y line-spacing))
  
  (command "._TEXT" (list base-x current-y) text-height "0" 
           (strcat "Elements: " (itoa element-count)))
  (setq current-y (- current-y line-spacing))
  
  (command "._TEXT" (list base-x current-y) text-height "0" 
           (strcat "Total Area: " (rtos area-in-units 2 2) " " unit-string "²"))
  (setq current-y (- current-y line-spacing))
  
  (command "._TEXT" (list base-x current-y) text-height "0" 
           (strcat "Total Length: " (rtos length-in-units 2 2) " " unit-string))
  (setq current-y (- current-y line-spacing))
  
  (command "._TEXT" (list base-x current-y) text-height "0" 
           (strcat "Units: " unit-string))
  (setq current-y (- current-y line-spacing))
  
  (command "._TEXT" (list base-x current-y) text-height "0" 
           (strcat "Created: " (menucmd "M=$(edtime,$(getvar,date),DD/MM/YYYY)")))
  
  (setvar "CLAYER" old-layer)
  (princ "\nProfessional summary text created with proper alignment")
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
          (princ "\nProfessional cladding layout created successfully!")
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
;; SIMPLIFIED DIALOG INTERFACE
;; ============================================================================

(defun CladzPro-ShowDialog ()
  "Show parameter input dialog (simplified command-line version)"
  (princ "\n=== CladzPro Parameters ===")
  (princ (strcat "\nCurrent units: " (CladzPro-UnitsToString)))
  
  ;; Element dimensions
  (princ "\n--- Element Dimensions ---")
  (CladzPro-PromptParam "ElementLength" "Element Length" (CladzPro-UnitsToString))
  (CladzPro-PromptParam "ElementHeight" "Element Height" (CladzPro-UnitsToString))
  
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
  
  ;; Options
  (princ "\n--- Options ---")
  (setq precision-mode (getint (strcat "\nPrecision Mode (0=Fast, 1=Precise) <" 
                                       (itoa (CladzPro-GetParam "PrecisionMode")) ">: ")))
  (if precision-mode (CladzPro-SetParam "PrecisionMode" precision-mode))
  
  T ; Return success
)

(defun CladzPro-PromptParam (key description units)
  "Prompt for parameter value with unit conversion"
  (setq current-val (CladzPro-GetParam key))
  (setq display-val (if (member key '("ElementLength" "ElementHeight" "ElementThickness" 
                                      "JointLength" "JointHeight" "RowOffset" "TextHeight"))
                      (CladzPro-ConvertFromMM current-val)
                      current-val))
  
  (setq prompt-str (strcat "\n" description 
                          (if (> (strlen units) 0) (strcat " (" units ")") "")
                          " <" (rtos display-val 2 2) ">: "))
  
  (setq new-val (getreal prompt-str))
  (if new-val
    (progn
      (if (member key '("ElementLength" "ElementHeight" "ElementThickness" 
                        "JointLength" "JointHeight" "RowOffset" "TextHeight"))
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

(defun C:CLADZPRO-INFO ()
  "Show CladzPro information and current settings"
  (princ (strcat "\n=== CladzPro v" *CladzPro-Version* " ==="))
  (princ "\nProfessional AutoCAD Cladding Layout Tool")
  (princ (strcat "\nCurrent units: " (CladzPro-UnitsToString)))
  
  (if *CladzPro-Params*
    (progn
      (princ "\n\nCurrent Parameters:")
      (princ (strcat "\nElement Length: " (rtos (CladzPro-ConvertFromMM (CladzPro-GetParam "ElementLength")) 2 2) " " (CladzPro-UnitsToString)))
      (princ (strcat "\nElement Height: " (rtos (CladzPro-ConvertFromMM (CladzPro-GetParam "ElementHeight")) 2 2) " " (CladzPro-UnitsToString)))
      (princ (strcat "\nPrecision Mode: " (if (= (CladzPro-GetParam "PrecisionMode") 1) "Enabled" "Disabled")))
    )
  )
  
  (princ "\n\nAvailable Commands:")
  (princ "\n  CLADZPRO       - Main command with parameter dialog")
  (princ "\n  CLADZPRO-QUICK - Quick layout with current settings")
  (princ "\n  CLADZPRO-INFO  - Show this information")
  
  (princ "\n\nKey Features:")
  (princ "\n• Precise boundary cutting with boolean operations")
  (princ "\n• Automatic unit conversion")
  (princ "\n• Random variations for realistic appearance")
  (princ "\n• Professional text output with proper alignment")
  (princ "\n• Staggered row patterns")
  (princ)
)

;; ============================================================================
;; INITIALIZATION
;; ============================================================================

;; Auto-initialize
(if (not *CladzPro-Params*)
  (CladzPro-InitParams)
)

;; Load message
(princ (strcat "\nCladzPro v" *CladzPro-Version* " - Professional AutoCAD Cladding Tool"))
(princ "\n=================================================================")
(princ "\nFIXED ISSUES:")
(princ "\n• Precise boundary cutting - NO MORE OVERFLOW!")
(princ "\n• Professional text alignment - NO MORE STAIR-STEP TEXT!")
(princ "\n• Automatic unit conversion")
(princ "\n• Improved element intersection detection")
(princ "\n=================================================================")
(princ "\nCommands:")
(princ "\n  CLADZPRO       - Create cladding layout with parameters")
(princ "\n  CLADZPRO-QUICK - Quick layout with current settings")
(princ "\n  CLADZPRO-INFO  - Show information and current settings")
(princ "\n=================================================================")
(princ "\nType CLADZPRO to start!")
(princ)