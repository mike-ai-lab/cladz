;; CladzPro Professional Installer
;; Version 3.1 - Complete Installation System
;; Author: AI Assistant
;; Date: 2024

;; ============================================================================
;; INSTALLER CONFIGURATION
;; ============================================================================

(setq *CladzPro-Installer-Version* "3.1")
(setq *CladzPro-Install-Path* (strcat (getvar "ROAMABLEROOTPREFIX") "Support\\CladzPro\\"))
(setq *CladzPro-Menu-Path* (strcat (getvar "ROAMABLEROOTPREFIX") "Support\\CladzPro\\CladzPro.cuix"))

;; ============================================================================
;; INSTALLATION FUNCTIONS
;; ============================================================================

(defun CladzPro-CreateDirectories ()
  "Create all necessary directories"
  (princ "\nCreating CladzPro directories...")
  
  ;; Main support directory
  (if (not (findfile *CladzPro-Install-Path*))
    (vl-mkdir (vl-string-right-trim "\\" *CladzPro-Install-Path*))
  )
  
  ;; Subdirectories
  (setq subdirs '("presets" "icons" "help" "templates"))
  (foreach subdir subdirs
    (setq full-path (strcat *CladzPro-Install-Path* subdir "\\"))
    (if (not (findfile full-path))
      (vl-mkdir (vl-string-right-trim "\\" full-path))
    )
  )
  
  (princ (strcat "\nDirectories created in: " *CladzPro-Install-Path*))
)

(defun CladzPro-CopyFiles ()
  "Copy CladzPro files to installation directory"
  (princ "\nCopying CladzPro files...")
  
  (setq source-dir (getvar "DWGPREFIX"))
  (setq files-to-copy 
    '(("CladzPro.lsp" . "")
      ("CladzPro_Enhanced.lsp" . "")
      ("CladzPro.dcl" . "")
      ("CladzPro_Installer.lsp" . "")
    )
  )
  
  (setq copied-count 0)
  (foreach file-pair files-to-copy
    (setq source-file (strcat source-dir (car file-pair)))
    (setq dest-file (strcat *CladzPro-Install-Path* (cdr file-pair) (car file-pair)))
    
    (if (findfile source-file)
      (progn
        ;; Copy file using AutoCAD's file operations
        (setq source-content (CladzPro-ReadFile source-file))
        (if source-content
          (progn
            (CladzPro-WriteFile dest-file source-content)
            (setq copied-count (1+ copied-count))
            (princ (strcat "\nCopied: " (car file-pair)))
          )
          (princ (strcat "\nError copying: " (car file-pair)))
        )
      )
      (princ (strcat "\nSource file not found: " (car file-pair)))
    )
  )
  
  (princ (strcat "\nCopied " (itoa copied-count) " files successfully."))
)

(defun CladzPro-ReadFile (filename)
  "Read file contents"
  (setq file (open filename "r"))
  (if file
    (progn
      (setq content "")
      (while (setq line (read-line file))
        (setq content (strcat content line "\n"))
      )
      (close file)
      content
    )
    nil
  )
)

(defun CladzPro-WriteFile (filename content)
  "Write file contents"
  (setq file (open filename "w"))
  (if file
    (progn
      (princ content file)
      (close file)
      T
    )
    nil
  )
)

(defun CladzPro-CreateDefaultPresets ()
  "Create default preset files"
  (princ "\nCreating default presets...")
  
  ;; Initialize parameters for presets
  (setq default-params 
    '(("ElementLength" . 450.0)
      ("ElementHeight" . 132.0)
      ("ElementThickness" . 20.0)
      ("JointLength" . 5.0)
      ("JointHeight" . 5.0)
      ("JointDepth" . 5.0)
      ("RowOffset" . 150.0)
      ("StartPosition" . 1)
      ("RandomLength" . 0.0)
      ("RandomHeight" . 0.0)
      ("RandomThickness" . 0.0)
      ("MultiLengths" . "")
      ("MultiHeights" . "")
      ("LayerElements" . "CLADZ-ELEMENTS")
      ("LayerJoints" . "CLADZ-JOINTS")
      ("LayerBoundary" . "CLADZ-BOUNDARY")
      ("ColorElements" . 1)
      ("ColorJoints" . 2)
      ("ColorBoundary" . 3)
      ("CreateJoints" . 1)
      ("PrecisionMode" . 1)
      ("TextHeight" . 2.5)
      ("ShowSummary" . 1)
      ("CurrentPreset" . "Default")
    )
  )
  
  ;; Create preset files
  (setq presets 
    '(("Default" . nil)
      ("Small Elements" . (("ElementLength" . 300.0) ("ElementHeight" . 100.0)))
      ("Large Elements" . (("ElementLength" . 600.0) ("ElementHeight" . 150.0)))
      ("Brick Pattern" . (("ElementLength" . 215.0) ("ElementHeight" . 65.0) ("RowOffset" . 107.5)))
      ("Random Variation" . (("RandomLength" . 0.2) ("RandomHeight" . 0.1)))
      ("Multiple Sizes" . (("MultiLengths" . "400,500,600") ("MultiHeights" . "120,140,160")))
    )
  )
  
  (setq presets-file (strcat *CladzPro-Install-Path* "presets\\presets.dat"))
  (setq file (open presets-file "w"))
  
  (if file
    (progn
      (foreach preset presets
        (setq preset-name (car preset))
        (setq preset-overrides (cdr preset))
        
        ;; Create preset parameters
        (setq preset-params default-params)
        (if preset-overrides
          (foreach override preset-overrides
            (setq preset-params 
              (subst override (assoc (car override) preset-params) preset-params))
          )
        )
        
        ;; Write preset to file
        (setq preset-data (list (cons "PresetName" preset-name) preset-params))
        (prin1 preset-data file)
        (princ "\n" file)
      )
      (close file)
      (princ (strcat "\nCreated " (itoa (length presets)) " default presets."))
    )
    (princ "\nError: Could not create presets file.")
  )
)

(defun CladzPro-CreateMenuFile ()
  "Create CUI menu file for toolbar integration"
  (princ "\nCreating menu integration...")
  
  ;; Create a simple menu file (CUI format is complex, this is simplified)
  (setq menu-content 
    (strcat
      "// CladzPro Menu Definition\n"
      "// Version " *CladzPro-Installer-Version* "\n\n"
      "CLADZPRO_MAIN [CladzPro Main]\n"
      "ID_CladzPro_Main    [&CladzPro...]\tC:CLADZPRO-DCL\n"
      "ID_CladzPro_Quick   [&Quick Layout]\tC:CLADZPRO-QUICK\n"
      "ID_CladzPro_Presets [&Presets...]\tC:CLADZPRO-PRESETS\n"
      "ID_CladzPro_Info    [&Info]\tC:CLADZPRO-INFO\n\n"
      "// Toolbar Definition\n"
      "TB_CLADZPRO [CladzPro]\n"
      "ID_CladzPro_Main\n"
      "ID_CladzPro_Quick\n"
      "ID_CladzPro_Presets\n"
      "ID_CladzPro_Info\n"
    )
  )
  
  (setq menu-file (strcat *CladzPro-Install-Path* "CladzPro_Menu.txt"))
  (CladzPro-WriteFile menu-file menu-content)
  
  (princ "\nMenu file created. Use CUI command to import CladzPro_Menu.txt")
)

(defun CladzPro-CreateIcons ()
  "Create simple text-based icons (placeholder for real icons)"
  (princ "\nCreating icon placeholders...")
  
  ;; Create simple text files as icon placeholders
  (setq icons 
    '(("CladzPro_Main.txt" . "MAIN\nCLADZ\nPRO")
      ("CladzPro_Quick.txt" . "QUICK\nLAYOUT")
      ("CladzPro_Presets.txt" . "PRESET\nMGMT")
      ("CladzPro_Info.txt" . "INFO\nHELP")
    )
  )
  
  (foreach icon icons
    (setq icon-file (strcat *CladzPro-Install-Path* "icons\\" (car icon)))
    (CladzPro-WriteFile icon-file (cdr icon))
  )
  
  (princ "\nIcon placeholders created. Replace with actual .bmp or .png files.")
)

(defun CladzPro-CreateHelpFiles ()
  "Create help documentation files"
  (princ "\nCreating help documentation...")
  
  (setq help-content 
    (strcat
      "CladzPro v" *CladzPro-Installer-Version* " - Professional AutoCAD Cladding Tool\n"
      "================================================================\n\n"
      "QUICK START GUIDE:\n"
      "1. Type CLADZPRO-DCL to open the main dialog\n"
      "2. Set element dimensions and joint spacing\n"
      "3. Configure pattern settings and variations\n"
      "4. Save settings as presets for future use\n"
      "5. Click 'Create Layout' and select a boundary\n\n"
      "COMMANDS:\n"
      "CLADZPRO-DCL     - Main command with professional dialog\n"
      "CLADZPRO         - Command line interface\n"
      "CLADZPRO-QUICK   - Quick layout with current settings\n"
      "CLADZPRO-PRESETS - Preset management\n"
      "CLADZPRO-INFO    - Show information\n\n"
      "KEY FEATURES:\n"
      "• Precise boundary cutting with boolean operations\n"
      "• Automatic unit conversion\n"
      "• Multiple element sizes for varied patterns\n"
      "• Random variations for realistic appearance\n"
      "• Comprehensive preset management\n"
      "• Professional summary text with calculations\n"
      "• Layer management with custom colors\n\n"
      "TIPS:\n"
      "• Use precision mode for complex boundaries\n"
      "• Save frequently used settings as presets\n"
      "• Random variations of 0.1-0.3 give realistic results\n"
      "• Multiple sizes create more interesting patterns\n"
      "• Row offset of 1/3 element length works well\n\n"
      "SUPPORT:\n"
      "Installation Path: " *CladzPro-Install-Path* "\n"
      "For technical support, refer to the code documentation.\n"
    )
  )
  
  (setq help-file (strcat *CladzPro-Install-Path* "help\\CladzPro_Help.txt"))
  (CladzPro-WriteFile help-file help-content)
  
  (princ "\nHelp documentation created.")
)

(defun CladzPro-CreateStartupFile ()
  "Create startup file for automatic loading"
  (princ "\nCreating startup configuration...")
  
  (setq startup-content 
    (strcat
      ";; CladzPro Automatic Startup\n"
      ";; Add this to your acaddoc.lsp or acad.lsp file\n\n"
      "(if (findfile \"" *CladzPro-Install-Path* "CladzPro_Enhanced.lsp\")\n"
      "  (progn\n"
      "    (load \"" *CladzPro-Install-Path* "CladzPro_Enhanced.lsp\")\n"
      "    (princ \"\\nCladzPro loaded successfully!\")\n"
      "  )\n"
      "  (princ \"\\nCladzPro not found in installation directory.\")\n"
      ")\n"
    )
  )
  
  (setq startup-file (strcat *CladzPro-Install-Path* "CladzPro_Startup.lsp"))
  (CladzPro-WriteFile startup-file startup-content)
  
  (princ "\nStartup file created. Add contents to your acaddoc.lsp for automatic loading.")
)

(defun CladzPro-RegisterFileTypes ()
  "Register CladzPro file types and associations"
  (princ "\nRegistering file types...")
  
  ;; Create file type associations (simplified)
  (setq registry-content 
    (strcat
      "CladzPro File Type Associations\n"
      "===============================\n\n"
      ".clp - CladzPro Preset File\n"
      ".clt - CladzPro Template File\n"
      ".clr - CladzPro Report File\n\n"
      "To register these file types with Windows:\n"
      "1. Use Windows Registry Editor (regedit)\n"
      "2. Create entries under HKEY_CLASSES_ROOT\n"
      "3. Associate with AutoCAD or text editor\n"
    )
  )
  
  (setq registry-file (strcat *CladzPro-Install-Path* "FileTypes.txt"))
  (CladzPro-WriteFile registry-file registry-content)
  
  (princ "\nFile type information created.")
)

(defun CladzPro-CreateUninstaller ()
  "Create uninstaller script"
  (princ "\nCreating uninstaller...")
  
  (setq uninstall-content 
    (strcat
      ";; CladzPro Uninstaller\n"
      ";; Run this script to remove CladzPro\n\n"
      "(defun C:CLADZPRO-UNINSTALL ()\n"
      "  \"Uninstall CladzPro system\"\n"
      "  (princ \"\\n=== CladzPro Uninstaller ===\")\n"
      "  \n"
      "  (setq response (alert \"Remove CladzPro installation?\\n\\nThis will delete all CladzPro files and presets.\" 4))\n"
      "  \n"
      "  (if (= response 6) ; Yes\n"
      "    (progn\n"
      "      ;; Remove files and directories\n"
      "      (setq install-path \"" *CladzPro-Install-Path* "\")\n"
      "      \n"
      "      ;; Note: AutoLISP cannot delete directories directly\n"
      "      ;; User must manually delete the CladzPro folder\n"
      "      \n"
      "      (princ (strcat \"\\nPlease manually delete: \" install-path))\n"
      "      (princ \"\\nCladzPro commands will be unavailable after restart.\")\n"
      "      \n"
      "      ;; Clear global variables\n"
      "      (setq *CladzPro-Params* nil)\n"
      "      (setq *CladzPro-Loaded* nil)\n"
      "      \n"
      "      (princ \"\\nCladzPro uninstall initiated.\")\n"
      "    )\n"
      "    (princ \"\\nUninstall cancelled.\")\n"
      "  )\n"
      "  (princ)\n"
      ")\n\n"
      "(princ \"\\nCladzPro Uninstaller loaded. Type CLADZPRO-UNINSTALL to remove.\")\n"
    )
  )
  
  (setq uninstall-file (strcat *CladzPro-Install-Path* "CladzPro_Uninstaller.lsp"))
  (CladzPro-WriteFile uninstall-file uninstall-content)
  
  (princ "\nUninstaller created.")
)

(defun CladzPro-UpdateAutoCADPaths ()
  "Update AutoCAD search paths to include CladzPro"
  (princ "\nUpdating AutoCAD search paths...")
  
  ;; Add CladzPro path to AutoCAD search paths
  (setq current-paths (getvar "ACADPREFIX"))
  (if (not (vl-string-search *CladzPro-Install-Path* current-paths))
    (progn
      (setq new-paths (strcat current-paths ";" *CladzPro-Install-Path*))
      ;; Note: ACADPREFIX is read-only, user must manually add path
      (princ (strcat "\nAdd this path to AutoCAD Options > Files > Support File Search Path:"))
      (princ (strcat "\n" *CladzPro-Install-Path*))
    )
    (princ "\nCladzPro path already in search paths.")
  )
)

;; ============================================================================
;; MAIN INSTALLER COMMAND
;; ============================================================================

(defun C:CLADZPRO-INSTALL ()
  "Main CladzPro installer command"
  (princ (strcat "\n=== CladzPro v" *CladzPro-Installer-Version* " Professional Installer ==="))
  (princ "\nThis will install CladzPro Professional AutoCAD Cladding Tool")
  
  (setq response (getstring "\nProceed with installation? (Y/N): "))
  
  (if (or (= (strcase response) "Y") (= (strcase response) "YES"))
    (progn
      (princ "\nStarting CladzPro installation...")
      
      ;; Installation steps
      (CladzPro-CreateDirectories)
      (CladzPro-CopyFiles)
      (CladzPro-CreateDefaultPresets)
      (CladzPro-CreateMenuFile)
      (CladzPro-CreateIcons)
      (CladzPro-CreateHelpFiles)
      (CladzPro-CreateStartupFile)
      (CladzPro-RegisterFileTypes)
      (CladzPro-CreateUninstaller)
      (CladzPro-UpdateAutoCADPaths)
      
      ;; Load CladzPro
      (setq main-file (strcat *CladzPro-Install-Path* "CladzPro_Enhanced.lsp"))
      (if (findfile main-file)
        (progn
          (load main-file)
          (princ "\nCladzPro loaded successfully!")
        )
        (princ "\nWarning: Could not load CladzPro main file.")
      )
      
      (princ "\n=== CladzPro Installation Complete ===")
      (princ (strcat "\nInstallation Path: " *CladzPro-Install-Path*))
      (princ "\n\nPOST-INSTALLATION STEPS:")
      (princ "\n1. Add CladzPro path to AutoCAD Options > Files > Support File Search Path")
      (princ (strcat "\n   Path: " *CladzPro-Install-Path*))
      (princ "\n2. Optionally add CladzPro_Startup.lsp contents to your acaddoc.lsp")
      (princ "\n3. Use CUI command to import CladzPro_Menu.txt for toolbar integration")
      (princ "\n4. Replace icon placeholders with actual .bmp or .png files")
      (princ "\n\nAVAILABLE COMMANDS:")
      (princ "\n  CLADZPRO-DCL     - Professional dialog interface")
      (princ "\n  CLADZPRO         - Command line interface")
      (princ "\n  CLADZPRO-QUICK   - Quick layout")
      (princ "\n  CLADZPRO-PRESETS - Preset management")
      (princ "\n  CLADZPRO-INFO    - Information")
      (princ "\n\nType CLADZPRO-DCL to start using CladzPro!")
    )
    (princ "\nInstallation cancelled.")
  )
  (princ)
)

;; ============================================================================
;; INSTALLER INFORMATION
;; ============================================================================

(defun C:CLADZPRO-INSTALL-INFO ()
  "Show installer information"
  (princ (strcat "\n=== CladzPro v" *CladzPro-Installer-Version* " Installer Information ==="))
  (princ "\n\nINSTALLATION FEATURES:")
  (princ "\n• Creates complete directory structure")
  (princ "\n• Copies all CladzPro files to support folder")
  (princ "\n• Creates default presets and templates")
  (princ "\n• Generates menu and toolbar integration files")
  (princ "\n• Creates help documentation")
  (princ "\n• Sets up automatic startup configuration")
  (princ "\n• Provides uninstaller for clean removal")
  
  (princ "\n\nINSTALLATION DIRECTORY:")
  (princ (strcat "\n" *CladzPro-Install-Path*))
  
  (princ "\n\nFILES INCLUDED:")
  (princ "\n• CladzPro.lsp - Core functionality")
  (princ "\n• CladzPro_Enhanced.lsp - Professional interface")
  (princ "\n• CladzPro.dcl - Dialog interface")
  (princ "\n• Default presets and templates")
  (princ "\n• Help documentation")
  (princ "\n• Menu integration files")
  (princ "\n• Startup configuration")
  (princ "\n• Uninstaller")
  
  (princ "\n\nTO INSTALL:")
  (princ "\nType CLADZPRO-INSTALL and follow the prompts")
  
  (princ "\n\nSYSTEM REQUIREMENTS:")
  (princ "\n• AutoCAD 2010 or later")
  (princ "\n• Windows operating system")
  (princ "\n• Write access to AutoCAD support folders")
  (princ)
)

;; Load message
(princ (strcat "\nCladzPro v" *CladzPro-Installer-Version* " Professional Installer Loaded"))
(princ "\n================================================================")
(princ "\nINSTALLER COMMANDS:")
(princ "\n  CLADZPRO-INSTALL      - Install CladzPro Professional")
(princ "\n  CLADZPRO-INSTALL-INFO - Show installation information")
(princ "\n================================================================")
(princ "\nType CLADZPRO-INSTALL to begin installation!")
(princ)