;; AutoCAD 2D Cladding Layout Tool
;; Based on SketchUp OOB Extension
;; Author: AI Assistant
;; Version: 1.0

(defun C:CLADZ ()
  "Main command to create 2D cladding layouts"
  (princ "\nAutoCAD Cladding Layout Tool v1.0")
  (princ "\nSelect a closed polyline or region to apply cladding...")
  
  ;; Initialize global variables
  (cladz-init-variables)
  
  ;; Get user selection
  (setq boundary (cladz-get-boundary))
  
  (if boundary
    (progn
      ;; Show parameter dialog
      (if (cladz-show-dialog)
        (progn
          ;; Create the cladding layout
          (cladz-create-layout boundary)
          (princ "\nCladding layout created successfully!")
        )
        (princ "\nOperation cancelled.")
      )
    )
    (princ "\nNo valid boundary selected.")
  )
  (princ)
)

;; Global Variables (similar to SketchUp OOB class variables)
(defun cladz-init-variables ()
  "Initialize global variables for cladding parameters"
  (setq 
    ;; Element dimensions
    *cladz-length* 450.0        ; Element length in mm
    *cladz-height* 132.0        ; Element height in mm
    *cladz-thickness* 20.0      ; Element thickness in mm
    
    ;; Joint parameters
    *cladz-joint-length* 5.0    ; Joint spacing along length
    *cladz-joint-width* 5.0     ; Joint spacing along height
    *cladz-joint-depth* 5.0     ; Joint depth
    
    ;; Pattern parameters
    *cladz-row-offset* 150.0    ; Row offset distance
    *cladz-start-point* 1       ; 1=left, 2=center, 3=right
    
    ;; Random variations (0.0 to 1.0)
    *cladz-random-length* 0.0
    *cladz-random-height* 0.0
    *cladz-random-thickness* 0.0
    
    ;; Layer settings
    *cladz-layer-elements* "CLADZ-ELEMENTS"
    *cladz-layer-joints* "CLADZ-JOINTS"
    *cladz-layer-boundary* "CLADZ-BOUNDARY"
    
    ;; Colors
    *cladz-color-elements* 1    ; Red
    *cladz-color-joints* 2      ; Yellow
    
    ;; Multiple sizes support
    *cladz-multi-lengths* nil   ; List of lengths
    *cladz-multi-heights* nil   ; List of heights
  )
)

;; Boundary Selection
(defun cladz-get-boundary ()
  "Get boundary polyline or region from user"
  (setq sel (ssget "_:S" '((0 . "LWPOLYLINE,POLYLINE,REGION"))))
  (if sel
    (ssname sel 0)
    nil
  )
)

;; Parameter Dialog (simplified - in real implementation would use DCL)
(defun cladz-show-dialog ()
  "Show parameter input dialog (simplified version)"
  (princ "\n=== Cladding Parameters ===")
  
  ;; Get element dimensions
  (setq temp (getreal (strcat "\nElement Length <" (rtos *cladz-length*) ">: ")))
  (if temp (setq *cladz-length* temp))
  
  (setq temp (getreal (strcat "\nElement Height <" (rtos *cladz-height*) ">: ")))
  (if temp (setq *cladz-height* temp))
  
  ;; Get joint spacing
  (setq temp (getreal (strcat "\nJoint Length Spacing <" (rtos *cladz-joint-length*) ">: ")))
  (if temp (setq *cladz-joint-length* temp))
  
  (setq temp (getreal (strcat "\nJoint Height Spacing <" (rtos *cladz-joint-width*) ">: ")))
  (if temp (setq *cladz-joint-width* temp))
  
  ;; Get row offset
  (setq temp (getreal (strcat "\nRow Offset <" (rtos *cladz-row-offset*) ">: ")))
  (if temp (setq *cladz-row-offset* temp))
  
  ;; Get start point option
  (setq temp (getint "\nStart Point (1=Left, 2=Center, 3=Right) <1>: "))
  (if temp (setq *cladz-start-point* temp))
  
  T ; Return success
)

;; Main Layout Creation
(defun cladz-create-layout (boundary)
  "Create the cladding layout within the boundary"
  (princ "\nCreating cladding layout...")
  
  ;; Create layers
  (cladz-create-layers)
  
  ;; Get boundary extents
  (setq bounds (cladz-get-bounds boundary))
  (setq min-pt (car bounds)
        max-pt (cadr bounds))
  
  ;; Calculate layout parameters
  (setq width (- (car max-pt) (car min-pt))
        height (- (cadr max-pt) (cadr min-pt)))
  
  ;; Calculate number of elements
  (setq cols (fix (/ width (+ *cladz-length* *cladz-joint-length*)))
        rows (fix (/ height (+ *cladz-height* *cladz-joint-width*))))
  
  (princ (strcat "\nLayout: " (itoa cols) " columns x " (itoa rows) " rows"))
  
  ;; Create element grid
  (cladz-create-grid boundary min-pt cols rows)
  
  ;; Create summary
  (cladz-create-summary cols rows)
)

;; Layer Creation
(defun cladz-create-layers ()
  "Create necessary layers for cladding"
  (cladz-make-layer *cladz-layer-elements* *cladz-color-elements*)
  (cladz-make-layer *cladz-layer-joints* *cladz-color-joints*)
  (cladz-make-layer *cladz-layer-boundary* 3)
)

(defun cladz-make-layer (name color)
  "Create a layer with specified name and color"
  (if (not (tblsearch "LAYER" name))
    (progn
      (command "._LAYER" "_NEW" name "_COLOR" color name "")
    )
  )
)

;; Boundary Analysis
(defun cladz-get-bounds (ent)
  "Get bounding box of entity"
  (setq bbox (acad_strlsort (list (vlax-ename->vla-object ent))))
  (setq obj (vlax-ename->vla-object ent))
  (vla-getboundingbox obj 'min-pt 'max-pt)
  (list (vlax-safearray->list min-pt) (vlax-safearray->list max-pt))
)

;; Grid Creation
(defun cladz-create-grid (boundary start-pt cols rows)
  "Create the grid of cladding elements"
  (setq current-layer (getvar "CLAYER"))
  (setvar "CLAYER" *cladz-layer-elements*)
  
  (setq x-start (car start-pt)
        y-start (cadr start-pt)
        element-count 0)
  
  ;; Loop through rows
  (setq row 0)
  (while (< row rows)
    ;; Calculate row offset
    (setq row-offset (* (rem row 2) *cladz-row-offset*))
    
    ;; Loop through columns
    (setq col 0)
    (while (< col cols)
      ;; Calculate element position
      (setq x-pos (+ x-start 
                     (* col (+ *cladz-length* *cladz-joint-length*))
                     row-offset))
      (setq y-pos (+ y-start 
                     (* row (+ *cladz-height* *cladz-joint-width*))))
      
      ;; Apply random variations if specified
      (setq elem-length (cladz-apply-random *cladz-length* *cladz-random-length*))
      (setq elem-height (cladz-apply-random *cladz-height* *cladz-random-height*))
      
      ;; Create element rectangle
      (setq element (cladz-create-element x-pos y-pos elem-length elem-height))
      
      ;; Clip element to boundary
      (if (cladz-intersects-boundary element boundary)
        (progn
          (setq clipped (cladz-clip-to-boundary element boundary))
          (if clipped
            (setq element-count (1+ element-count))
          )
        )
      )
      
      (setq col (1+ col))
    )
    (setq row (1+ row))
  )
  
  (setvar "CLAYER" current-layer)
  (princ (strcat "\nCreated " (itoa element-count) " elements"))
)

;; Element Creation
(defun cladz-create-element (x y width height)
  "Create a single cladding element rectangle"
  (setq p1 (list x y)
        p2 (list (+ x width) y)
        p3 (list (+ x width) (+ y height))
        p4 (list x (+ y height)))
  
  (command "._PLINE" p1 p2 p3 p4 "_CLOSE")
  (entlast)
)

;; Random Variation
(defun cladz-apply-random (base-value random-factor)
  "Apply random variation to a base value"
  (if (> random-factor 0.0)
    (+ base-value (* base-value random-factor (- (/ (rand) 32767.0) 0.5) 2.0))
    base-value
  )
)

;; Boundary Intersection
(defun cladz-intersects-boundary (element boundary)
  "Check if element intersects with boundary"
  ;; Simplified - in real implementation would use proper intersection
  T
)

(defun cladz-clip-to-boundary (element boundary)
  "Clip element to boundary using boolean operations"
  ;; Use AutoCAD's INTERSECT command
  (command "._INTERSECT" element boundary "")
  (entlast)
)

;; Summary Creation
(defun cladz-create-summary (cols rows)
  "Create summary text with element count and material calculations"
  (setq total-elements (* cols rows))
  (setq total-length (* total-elements *cladz-length*))
  (setq total-area (* total-elements *cladz-length* *cladz-height*))
  
  (princ "\n=== Cladding Summary ===")
  (princ (strcat "\nTotal Elements: " (itoa total-elements)))
  (princ (strcat "\nTotal Length: " (rtos (/ total-length 1000.0) 2 2) " m"))
  (princ (strcat "\nTotal Area: " (rtos (/ total-area 1000000.0) 2 2) " m²"))
  
  ;; Create text entity with summary
  (setq text-pt (getpoint "\nClick point for summary text: "))
  (if text-pt
    (progn
      (command "._TEXT" text-pt "2.5" "0" 
               (strcat "Cladding Summary:\nElements: " (itoa total-elements)
                      "\nLength: " (rtos (/ total-length 1000.0) 2 2) "m"
                      "\nArea: " (rtos (/ total-area 1000000.0) 2 2) "m²"))
    )
  )
)

;; Advanced Features
(defun C:CLADZ-PRESET ()
  "Save/Load presets"
  (princ "\nPreset management - To be implemented")
  (princ)
)

(defun C:CLADZ-MULTI ()
  "Multiple element sizes"
  (princ "\nMultiple element sizes - To be implemented")
  (princ)
)

(defun C:CLADZ-EDIT ()
  "Edit existing cladding"
  (princ "\nEdit existing cladding - To be implemented")
  (princ)
)

;; Utility Functions
(defun cladz-degrees-to-radians (degrees)
  "Convert degrees to radians"
  (* degrees (/ pi 180.0))
)

(defun cladz-distance-2d (pt1 pt2)
  "Calculate 2D distance between two points"
  (sqrt (+ (expt (- (car pt2) (car pt1)) 2)
           (expt (- (cadr pt2) (cadr pt1)) 2)))
)

;; Load message
(princ "\nAutoCAD Cladding Tool Loaded!")
(princ "\nCommands: CLADZ, CLADZ-PRESET, CLADZ-MULTI, CLADZ-EDIT")
(princ)