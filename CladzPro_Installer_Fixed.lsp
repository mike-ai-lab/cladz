;; CladzPro Professional Installer - FIXED VERSION
;; Version 3.2 - Corrected Installation System
;; Author: AI Assistant
;; Date: 2024

;; ============================================================================
;; INSTALLER CONFIGURATION
;; ============================================================================

(setq *CladzPro-Installer-Version* "3.2")
(setq *CladzPro-Install-Path* (strcat (getvar "ROAMABLEROOTPREFIX") "Support\\CladzPro\\"))

;; ============================================================================
;; SIMPLIFIED INSTALLATION FUNCTIONS
;; ============================================================================

(defun CladzPro-CreateDirectories ()
  "Create all necessary directories"
  (princ "\nCreating CladzPro directories...")
  
  ;; Main support directory
  (if (not (findfile *CladzPro-Install-Path*))
    (progn
      (vl-mkdir (vl-string-right-trim "\\" *CladzPro-Install-Path*))
      (princ (strcat "\nCreated: " *CladzPro-Install-Path*))
    )
    (princ (strcat "\nDirectory exists: " *CladzPro-Install-Path*))
  )
  
  ;; Subdirectories
  (setq subdirs '("presets" "help"))
  (foreach subdir subdirs
    (setq full-path (strcat *CladzPro-Install-Path* subdir "\\"))
    (if (not (findfile full-path))
      (progn
        (vl-mkdir (vl-string-right-trim "\\" full-path))
        (princ (strcat "\nCreated: " full-path))
      )
    )
  )
)

(defun CladzPro-CreateSimplePresets ()
  "Create simple default presets"
  (princ "\nCreating default presets...")
  
  (setq presets-file (strcat *CladzPro-Install-Path* "presets\\default.txt"))
  (setq preset-content 
    (strcat
      "CladzPro Default Presets\n"
      "========================\n\n"
      "Default:\n"
      "Length=450\n"
      "Height=132\n"
      "Thickness=20\n"
      "JointLength=5\n"
      "JointHeight=5\n\n"
      "Small Elements:\n"
      "Length=300\n"
      "Height=100\n"
      "Thickness=15\n\n"
      "Large Elements:\n"
      "Length=600\n"
      "Height=150\n"
      "Thickness=25\n"
    )
  )
  
  (setq file (open presets-file "w"))
  (if file
    (progn
      (princ preset-content file)
      (close file)
      (princ (strcat "\nCreated presets file: " presets-file))
    )
    (princ "\nError: Could not create presets file.")
  )
)

(defun CladzPro-CreateHelpFile ()
  "Create help documentation"
  (princ "\nCreating help documentation...")
  
  (setq help-file (strcat *CladzPro-Install-Path* "help\\CladzPro_Help.txt"))
  (setq help-content 
    (strcat
      "CladzPro v" *CladzPro-Installer-Version* " - Professional AutoCAD Cladding Tool\n"
      "================================================================\n\n"
      "QUICK START:\n"
      "1. Type CLADZPRO to start\n"
      "2. Set element dimensions\n"
      "3. Select boundary\n"
      "4. Review results\n\n"
      "COMMANDS:\n"
      "CLADZPRO         - Main command\n"
      "CLADZPRO-QUICK   - Quick layout\n"
      "CLADZPRO-INFO    - Information\n\n"
      "INSTALLATION PATH:\n"
      *CladzPro-Install-Path* "\n\n"
      "For support, refer to the documentation files.\n"
    )
  )
  
  (setq file (open help-file "w"))
  (if file
    (progn
      (princ help-content file)
      (close file)
      (princ (strcat "\nCreated help file: " help-file))
    )
    (princ "\nError: Could not create help file.")
  )
)

(defun CladzPro-LoadMainFiles ()
  "Load CladzPro main files if available"
  (princ "\nLoading CladzPro files...")
  
  ;; Try to load the main CladzPro file
  (setq main-files '("CladzPro_Enhanced.lsp" "CladzPro.lsp"))
  (setq loaded nil)
  
  (foreach filename main-files
    (if (not loaded)
      (progn
        (setq full-path (findfile filename))
        (if full-path
          (progn
            (load full-path)
            (princ (strcat "\nLoaded: " filename))
            (setq loaded T)
          )
        )
      )
    )
  )
  
  (if (not loaded)
    (princ "\nWarning: CladzPro main files not found in current directory.")
  )
)

;; ============================================================================
;; MAIN INSTALLER COMMAND - SIMPLIFIED
;; ============================================================================

(defun C:CLADZPRO-INSTALL ()
  "Main CladzPro installer command - FIXED VERSION"
  (princ (strcat "\n=== CladzPro v" *CladzPro-Installer-Version* " Professional Installer ==="))
  (princ "\nThis will install CladzPro Professional AutoCAD Cladding Tool")
  (princ "\n")
  
  ;; Simple confirmation
  (setq response (getstring "\nProceed with installation? (Y/N): "))
  
  (if (or (= (strcase response) "Y") (= (strcase response) "YES"))
    (progn
      (princ "\n=== Starting CladzPro Installation ===")
      
      ;; Installation steps
      (CladzPro-CreateDirectories)
      (CladzPro-CreateSimplePresets)
      (CladzPro-CreateHelpFile)
      (CladzPro-LoadMainFiles)
      
      (princ "\n=== CladzPro Installation Complete ===")
      (princ (strcat "\nInstallation Path: " *CladzPro-Install-Path*))
      (princ "\n")
      (princ "\nNEXT STEPS:")
      (princ "\n1. Add CladzPro path to AutoCAD support file search path:")
      (princ (strcat "\n   " *CladzPro-Install-Path*))
      (princ "\n2. Restart AutoCAD or reload CladzPro files")
      (princ "\n3. Type CLADZPRO to start using the tool")
      (princ "\n")
      (princ "\nAVAILABLE COMMANDS:")
      (princ "\n  CLADZPRO      - Main cladding tool")
      (princ "\n  CLADZPRO-INFO - Show information")
      (princ "\n")
      (princ "\nInstallation successful!")
    )
    (princ "\nInstallation cancelled.")
  )
  (princ)
)

;; ============================================================================
;; QUICK SETUP COMMAND
;; ============================================================================

(defun C:CLADZPRO-SETUP ()
  "Quick setup command for immediate use"
  (princ "\n=== CladzPro Quick Setup ===")
  
  ;; Create basic directory structure
  (CladzPro-CreateDirectories)
  (CladzPro-CreateSimplePresets)
  (CladzPro-CreateHelpFile)
  
  ;; Try to load main files
  (CladzPro-LoadMainFiles)
  
  (princ "\n=== Quick Setup Complete ===")
  (princ "\nCladzPro is ready to use!")
  (princ "\nType CLADZPRO to start.")
  (princ)
)

;; ============================================================================
;; INFORMATION COMMAND
;; ============================================================================

(defun C:CLADZPRO-INSTALL-INFO ()
  "Show installer information"
  (princ (strcat "\n=== CladzPro v" *CladzPro-Installer-Version* " Installer Information ==="))
  (princ "\n")
  (princ "\nINSTALLATION FEATURES:")
  (princ "\n• Creates directory structure")
  (princ "\n• Sets up default presets")
  (princ "\n• Creates help documentation")
  (princ "\n• Loads CladzPro main files")
  (princ "\n")
  (princ "\nINSTALLATION DIRECTORY:")
  (princ (strcat "\n" *CladzPro-Install-Path*))
  (princ "\n")
  (princ "\nCOMMANDS:")
  (princ "\n  CLADZPRO-INSTALL  - Full installation")
  (princ "\n  CLADZPRO-SETUP    - Quick setup")
  (princ "\n  CLADZPRO-INFO     - Show information")
  (princ "\n")
  (princ "\nSYSTEM REQUIREMENTS:")
  (princ "\n• AutoCAD 2010 or later")
  (princ "\n• Windows operating system")
  (princ "\n• Write access to support folders")
  (princ)
)

;; ============================================================================
;; LOAD MESSAGE
;; ============================================================================

(princ (strcat "\nCladzPro v" *CladzPro-Installer-Version* " Professional Installer - FIXED VERSION"))
(princ "\n================================================================")
(princ "\nINSTALLER COMMANDS:")
(princ "\n  CLADZPRO-INSTALL  - Install CladzPro Professional")
(princ "\n  CLADZPRO-SETUP    - Quick setup (recommended)")
(princ "\n  CLADZPRO-INSTALL-INFO - Show installation information")
(princ "\n================================================================")
(princ "\nType CLADZPRO-SETUP for quick installation!")
(princ)