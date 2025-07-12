// Cladz JavaScript Application Logic
// Completely isolated from any other extension
// Version: Cladz 1.0

// Global Cladz namespace - completely isolated
var CladzApp = {
    initialized: false,
    currentPreset: null,
    validationRules: {}
};

// Initialize when DOM is ready
document.addEventListener('DOMContentLoaded', function() {
    console.log('[Cladz] Dialog initializing at ' + new Date().toLocaleTimeString());
    
    // Initialize validation
    initializeCladzValidation();
    
    // Setup event handlers
    setupCladzEventHandlers();
    
    // Initialize tooltips
    initializeCladzTooltips();
    
    // Set version timestamp
    updateCladzVersionDisplay();
    
    // Mark as initialized
    CladzApp.initialized = true;
    
    console.log('[Cladz] Dialog initialized successfully');
});

// Initialize validation rules
function initializeCladzValidation() {
    CladzApp.validationRules = {
        'cladz-input2': { min: 0.1, max: 1000, type: 'positive', name: 'Length' },
        'cladz-input3': { min: 0.1, max: 1000, type: 'positive', name: 'Height' },
        'cladz-input4': { min: -100, max: 100, type: 'number', name: 'Thickness' },
        'cladz-input5': { min: 0, max: 100, type: 'positive', name: 'Joint Length' },
        'cladz-input6': { min: 0, max: 100, type: 'positive', name: 'Joint Height' },
        'cladz-input7': { min: 0, max: 100, type: 'positive', name: 'Joint Depth' },
        'cladz-input8': { min: 0, max: 1000, type: 'positive', name: 'Row Offset' },
        'cladz-inputrand2': { min: 0, max: 1, type: 'factor', name: 'Random Length' },
        'cladz-inputrand3': { min: 0, max: 1, type: 'factor', name: 'Random Height' },
        'cladz-inputrand4': { min: 0, max: 1, type: 'factor', name: 'Random Thickness' },
        'cladz-inputrand5': { min: 0, max: 20, type: 'positive', name: 'Random Color' },
        'cladz-inputlayeroffset': { min: -1000, max: 1000, type: 'number', name: 'Layer Offset' },
        'cladz-inputheightoffset': { min: -1000, max: 1000, type: 'number', name: 'Height Offset' },
        'cladz-inputlengthoffset': { min: -1000, max: 1000, type: 'number', name: 'Length Offset' }
    };
}

// Setup all event handlers
function setupCladzEventHandlers() {
    // Preset selection handler
    var presetSelect = document.getElementById('cladz-selectPreset');
    if (presetSelect) {
        presetSelect.addEventListener('change', function() {
            var presetName = this.value;
            if (presetName && presetName !== '') {
                cladzLoadPreset(presetName);
            }
        });
    }
    
    // Input validation handlers
    var inputs = document.querySelectorAll('.cladz-input');
    inputs.forEach(function(input) {
        input.addEventListener('blur', cladzValidateInput);
        input.addEventListener('input', cladzClearValidationError);
        input.addEventListener('keypress', function(e) {
            if (e.which === 13) {
                e.preventDefault();
                cladzButtonClicked(1); // Apply
            }
        });
    });
    
    // Checkbox handlers
    var checkboxes = document.querySelectorAll('input[type="checkbox"]');
    checkboxes.forEach(function(checkbox) {
        checkbox.addEventListener('change', function() {
            this.value = this.checked ? 'true' : 'false';
        });
    });
    
    // Radio button handlers
    var radioButtons = document.querySelectorAll('input[name="cladz-startpoint"]');
    radioButtons.forEach(function(radio) {
        radio.addEventListener('change', function() {
            if (this.checked) {
                cladzSetRadioValue(this.value);
            }
        });
    });
}

// Initialize tooltips
function initializeCladzTooltips() {
    var tooltipElements = document.querySelectorAll('[data-tooltip]');
    tooltipElements.forEach(function(element) {
        element.classList.add('cladz-tooltip');
    });
}

// Update version display
function updateCladzVersionDisplay() {
    var versionTag = document.getElementById('cladz-version-tag');
    if (versionTag) {
        var now = new Date();
        var timeString = now.getHours().toString().padStart(2, '0') + ':' + 
                        now.getMinutes().toString().padStart(2, '0') + '-' + 
                        now.getDate().toString().padStart(2, '0');
        versionTag.innerText = 'Loaded: ' + timeString;
    }
}

// Button click handler - completely isolated
function cladzButtonClicked(action) {
    console.log('[Cladz] Button clicked:', action);
    
    // Validate inputs before proceeding
    if (action === 1 || action === 2) { // Apply or OK
        if (!cladzValidateAllInputs()) {
            alert('Please correct the validation errors before proceeding.');
            return;
        }
    }
    
    // Call Ruby backend with Cladz-specific callback
    try {
        if (typeof sketchup !== 'undefined') {
            sketchup.cladz_calcul(action);
        } else {
            // Fallback for testing
            window.location.href = 'skp:cladz_calcul@' + action;
        }
    } catch (error) {
        console.error('[Cladz] Error calling Ruby backend:', error);
        // Fallback
        window.location.href = 'skp:cladz_calcul@' + action;
    }
}

// Debug test function
function cladzTestDebug() {
    console.log('[Cladz] Debug test function called');
    
    try {
        if (typeof sketchup !== 'undefined') {
            sketchup.cladz_debug('Debug test message from JavaScript');
        } else {
            // Fallback for testing
            window.location.href = 'skp:cladz_debug@Debug test message from JavaScript';
        }
    } catch (error) {
        console.error('[Cladz] Error calling debug callback:', error);
        // Fallback
        window.location.href = 'skp:cladz_debug@Debug test message from JavaScript';
    }
}

// Validate individual input
function cladzValidateInput() {
    var input = this;
    var id = input.id;
    var value = input.value;
    var rules = CladzApp.validationRules[id];
    
    if (!rules) return true;
    
    // Clear previous validation state
    cladzClearValidationError.call(input);
    
    // Check if value is a number
    var numValue = parseFloat(value);
    if (isNaN(numValue)) {
        cladzShowValidationError(input, rules.name + ' must be a valid number');
        return false;
    }
    
    // Check range
    if (numValue < rules.min || numValue > rules.max) {
        cladzShowValidationError(input, rules.name + ' must be between ' + rules.min + ' and ' + rules.max);
        return false;
    }
    
    // Type-specific validation
    if (rules.type === 'positive' && numValue <= 0) {
        cladzShowValidationError(input, rules.name + ' must be positive');
        return false;
    }
    
    return true;
}

// Show validation error
function cladzShowValidationError(input, message) {
    input.classList.add('cladz-error');
    
    // Remove existing error message
    var existingMessage = input.parentNode.querySelector('.cladz-validation-message');
    if (existingMessage) {
        existingMessage.remove();
    }
    
    // Add error message
    var errorDiv = document.createElement('div');
    errorDiv.className = 'cladz-validation-message';
    errorDiv.textContent = message;
    input.parentNode.appendChild(errorDiv);
}

// Clear validation error
function cladzClearValidationError() {
    this.classList.remove('cladz-error');
    var errorMessage = this.parentNode.querySelector('.cladz-validation-message');
    if (errorMessage) {
        errorMessage.remove();
    }
}

// Validate all inputs
function cladzValidateAllInputs() {
    var isValid = true;
    var inputs = document.querySelectorAll('.cladz-input');
    
    inputs.forEach(function(input) {
        if (!cladzValidateInput.call(input)) {
            isValid = false;
        }
    });
    
    return isValid;
}

// Preset management functions - completely isolated
function cladzLoadPreset(presetName) {
    console.log('[Cladz] Loading preset:', presetName);
    CladzApp.currentPreset = presetName;
    
    try {
        if (typeof sketchup !== 'undefined') {
            sketchup.cladz_selectpreset(presetName);
        } else {
            window.location.href = 'skp:cladz_selectpreset@' + presetName;
        }
    } catch (error) {
        console.error('[Cladz] Error loading preset:', error);
        window.location.href = 'skp:cladz_selectpreset@' + presetName;
    }
}

function cladzSavePreset() {
    console.log('[Cladz] Saving current preset');
    
    try {
        if (typeof sketchup !== 'undefined') {
            sketchup.cladz_savepreset('true');
        } else {
            window.location.href = 'skp:cladz_savepreset@true';
        }
    } catch (error) {
        console.error('[Cladz] Error saving preset:', error);
        window.location.href = 'skp:cladz_savepreset@true';
    }
}

function cladzDeletePreset() {
    var presetSelect = document.getElementById('cladz-selectPreset');
    var presetName = presetSelect ? presetSelect.value : '';
    
    if (!presetName || presetName === '') {
        alert('Please select a preset to delete.');
        return;
    }
    
    if (confirm('Are you sure you want to delete the preset "' + presetName + '"?')) {
        console.log('[Cladz] Deleting preset:', presetName);
        
        try {
            if (typeof sketchup !== 'undefined') {
                sketchup.cladz_deletepreset(presetName);
            } else {
                window.location.href = 'skp:cladz_deletepreset@' + presetName;
            }
        } catch (error) {
            console.error('[Cladz] Error deleting preset:', error);
            window.location.href = 'skp:cladz_deletepreset@' + presetName;
        }
    }
}

// Preset list management - isolated
function cladzClearPresetOption() {
    var select = document.getElementById('cladz-selectPreset');
    if (select) {
        select.innerHTML = '<option value="">Select a preset...</option>';
        console.log('[Cladz] Preset options cleared');
    }
}

function cladzAddPresetOption(presetName) {
    var select = document.getElementById('cladz-selectPreset');
    if (select) {
        var option = document.createElement('option');
        option.value = presetName;
        option.textContent = presetName;
        select.appendChild(option);
        console.log('[Cladz] Added preset option:', presetName);
    }
}

function cladzSetPreset(presetName) {
    var select = document.getElementById('cladz-selectPreset');
    if (select) {
        select.value = presetName;
        console.log('[Cladz] Set current preset to:', presetName);
    }
}

// Radio button handler
function cladzSetRadioValue(value) {
    console.log('[Cladz] Setting radio value:', value);
    
    // Update hidden input
    var hiddenInput = document.getElementById('cladz-inputstartpoint');
    if (hiddenInput) {
        hiddenInput.value = value;
    }
    
    // Update radio button states
    var radioButtons = document.querySelectorAll('input[name="cladz-startpoint"]');
    radioButtons.forEach(function(radio) {
        radio.checked = (radio.value === value);
    });
}

// Value setting functions (called from Ruby) - isolated
function cladzSetValue(paramString) {
    var parts = paramString.split(';');
    if (parts.length >= 2) {
        var id = parts[0];
        var value = parts[1];
        
        var element = document.getElementById(id);
        if (element) {
            if (element.type === 'checkbox') {
                element.checked = (value === 'true');
                element.value = value;
            } else {
                element.value = value;
            }
            console.log('[Cladz] Set value for', id, ':', value);
        } else {
            console.warn('[Cladz] Element not found:', id);
        }
    }
}

function cladzSetLabel(paramString) {
    var parts = paramString.split(';');
    if (parts.length >= 2) {
        var id = parts[0];
        var label = parts[1];
        
        var element = document.getElementById(id);
        if (element) {
            element.textContent = label;
            console.log('[Cladz] Set label for', id, ':', label);
        } else {
            console.warn('[Cladz] Label element not found:', id);
        }
    }
}

// Compute function (called from Ruby)
function cladzCompute() {
    console.log('[Cladz] Compute function called from Ruby');
    // Trigger any necessary recalculations or updates
    cladzValidateAllInputs();
}

// Message handler for Ruby communication - isolated
function cladzMessageFromSketchUp(msg) {
    console.log('[Cladz] Message from SketchUp:', msg);
    
    try {
        var data = JSON.parse(msg);
        
        switch (data.action) {
            case 'setValue':
                cladzSetValue(data.params);
                break;
            case 'setLabel':
                cladzSetLabel(data.params);
                break;
            case 'addPreset':
                cladzAddPresetOption(data.params);
                break;
            case 'clearPresets':
                cladzClearPresetOption();
                break;
            case 'setPreset':
                cladzSetPreset(data.params);
                break;
            default:
                console.warn('[Cladz] Unknown action:', data.action);
        }
    } catch (error) {
        console.error('[Cladz] Error parsing message from SketchUp:', error);
    }
}

// Additional functions for enhanced dialog compatibility
function cladzOnCheckChange() {
    var checkbox = document.getElementById("cladz-input10");
    if (checkbox) {
        checkbox.value = checkbox.checked ? "true" : "false";
    }
}

function cladzSubmitEnter(field, event) {
    if (event.keyCode === 13) {
        event.preventDefault();
        cladzButtonClicked(1); // Apply
        return false;
    }
    return true;
}

// Enhanced validation function for new dialog
function cladzValidateAllInputs() {
    var isValid = true;
    var inputs = document.querySelectorAll('.form-control');
    
    inputs.forEach(function(input) {
        if (input.type === 'text' && input.id.includes('input')) {
            var value = parseFloat(input.value);
            if (isNaN(value) && input.value !== '') {
                input.classList.add('error');
                isValid = false;
            } else {
                input.classList.remove('error');
            }
        }
    });
    
    return isValid;
}

// Start Row Height Override System
function cladzUpdateStartRowHeightOptions() {
    var heightInput = document.getElementById('cladz-input3');
    var startRowSelect = document.getElementById('cladz-startRowHeight');
    
    if (!heightInput || !startRowSelect) return;
    
    var heightValue = heightInput.value.trim();
    var currentSelection = startRowSelect.value;
    
    // Clear existing options except Auto
    startRowSelect.innerHTML = '<option value="auto">Auto</option>';
    
    if (heightValue && heightValue.includes(';')) {
        // Parse multi-height values
        var heights = heightValue.split(';').map(function(h) {
            return parseFloat(h.trim());
        }).filter(function(h) {
            return !isNaN(h) && h > 0;
        });
        
        // Get unique heights to avoid duplicates in dropdown
        var uniqueHeights = [];
        heights.forEach(function(height) {
            if (uniqueHeights.indexOf(height) === -1) {
                uniqueHeights.push(height);
            }
        });
        
        // Add options for each unique height
        uniqueHeights.forEach(function(height) {
            var option = document.createElement('option');
            option.value = height.toString();
            option.textContent = height.toString();
            startRowSelect.appendChild(option);
        });
        
        // Restore previous selection if it's still valid
        if (currentSelection && currentSelection !== 'auto') {
            var found = uniqueHeights.some(function(h) {
                return h.toString() === currentSelection;
            });
            if (found) {
                startRowSelect.value = currentSelection;
            }
        }
    }
    
    console.log('[Cladz] Updated start row height options:', startRowSelect.options.length - 1, 'heights available');
}

function cladzReorderHeightSequence() {
    var heightInput = document.getElementById('cladz-input3');
    var startRowSelect = document.getElementById('cladz-startRowHeight');
    
    if (!heightInput || !startRowSelect) return;
    
    var selectedHeight = startRowSelect.value;
    var heightValue = heightInput.value.trim();
    
    // Only reorder if a specific height is selected and we have multi-values
    if (selectedHeight === 'auto' || !heightValue.includes(';')) return;
    
    var heights = heightValue.split(';').map(function(h) {
        return h.trim();
    }).filter(function(h) {
        return h !== '';
    });
    
    var selectedHeightStr = selectedHeight;
    var reorderedHeights = [];
    var remainingHeights = [];
    
    // Separate selected height from others
    heights.forEach(function(height) {
        if (height === selectedHeightStr && reorderedHeights.length === 0) {
            // Add selected height to start (only first occurrence)
            reorderedHeights.push(height);
        } else {
            remainingHeights.push(height);
        }
    });
    
    // If selected height wasn't found, add it to the beginning
    if (reorderedHeights.length === 0) {
        reorderedHeights.push(selectedHeightStr);
    }
    
    // Combine: selected height first, then remaining heights
    var finalSequence = reorderedHeights.concat(remainingHeights);
    
    // Update the input field
    heightInput.value = finalSequence.join(';');
    
    console.log('[Cladz] Reordered height sequence to start with:', selectedHeight);
    console.log('[Cladz] New sequence:', heightInput.value);
}

function cladzInitializeStartRowHeightSystem() {
    var heightInput = document.getElementById('cladz-input3');
    var startRowSelect = document.getElementById('cladz-startRowHeight');
    
    if (!heightInput || !startRowSelect) return;
    
    // Update options when height input changes
    heightInput.addEventListener('input', function() {
        // Debounce the update to avoid excessive calls
        clearTimeout(heightInput.updateTimer);
        heightInput.updateTimer = setTimeout(function() {
            cladzUpdateStartRowHeightOptions();
        }, 300);
    });
    
    heightInput.addEventListener('blur', function() {
        cladzUpdateStartRowHeightOptions();
    });
    
    // Reorder sequence when start row height selection changes
    startRowSelect.addEventListener('change', function() {
        cladzReorderHeightSequence();
    });
    
    // Initial update
    cladzUpdateStartRowHeightOptions();
    
    console.log('[Cladz] Start Row Height system initialized');
}

// Legacy function aliases for Ruby compatibility
function setValue(paramString) { cladzSetValue(paramString); }
function setLabel(paramString) { cladzSetLabel(paramString); }
function compute() { cladzCompute(); }
function clearPresetOption() { cladzClearPresetOption(); }
function addPresetOption(presetName) { cladzAddPresetOption(presetName); }
function setPreset(presetName) { cladzSetPreset(presetName); }

// Additional legacy aliases for enhanced dialog compatibility
function button_clicked(flag) { cladzButtonClicked(flag); }
function saveCurrentPreset() { cladzSavePreset(); }
function deleteCurrentPreset() { cladzDeletePreset(); }
function setRadioValue(value) { cladzSetRadioValue(value); }
function onCheckChange() { cladzOnCheckChange(); }
function submitenter(field, event) { cladzSubmitEnter(field, event); }
function messageFromSketchUp(msg) { cladzMessageFromSketchUp(msg); }

// Export functions for global access - isolated namespace
window.CladzApp = CladzApp;
window.cladzButtonClicked = cladzButtonClicked;
window.cladzTestDebug = cladzTestDebug;
window.cladzLoadPreset = cladzLoadPreset;
window.cladzSavePreset = cladzSavePreset;
window.cladzDeletePreset = cladzDeletePreset;
window.cladzSetRadioValue = cladzSetRadioValue;
window.cladzSetValue = cladzSetValue;
window.cladzSetLabel = cladzSetLabel;
window.cladzCompute = cladzCompute;
window.cladzMessageFromSketchUp = cladzMessageFromSketchUp;
window.cladzClearPresetOption = cladzClearPresetOption;
window.cladzAddPresetOption = cladzAddPresetOption;
window.cladzSetPreset = cladzSetPreset;
window.cladzOnCheckChange = cladzOnCheckChange;
window.cladzSubmitEnter = cladzSubmitEnter;
window.cladzValidateAllInputs = cladzValidateAllInputs;

console.log('[Cladz] JavaScript loaded at ' + new Date().toLocaleTimeString());/ /   F u n c t i o n   t o   s e t   d e f a u l t   v a l u e s   b a s e d   o n   m o d e l   u n i t s   -   c a l l e d   f r o m   R u b y  
 f u n c t i o n   c l a d z S e t M o d e l U n i t s ( u n i t N a m e )   {  
 c o n s o l e . l o g ( ' [ C l a d z ]   S e t t i n g   v a l u e s   f o r   u n i t : ' ,   u n i t N a m e ) ;  
  
 v a r   d e f a u l t s   =   {  
 ' i n c h e s ' :   {  
 l e n g t h :   ' 1 . 7 7 ' ,   h e i g h t :   ' 0 . 3 9 ' ,   t h i c k n e s s :   ' 0 . 0 0 8 ' ,    
 j o i n t _ l e n g t h :   ' 0 . 0 0 2 ' ,   j o i n t _ w i d t h :   ' 0 . 0 0 2 ' ,   r o w _ o f f s e t :   ' 0 . 5 9 '  
 } ,  
 ' f e e t ' :   {  
 l e n g t h :   ' 0 . 1 4 8 ' ,   h e i g h t :   ' 0 . 0 3 3 ' ,   t h i c k n e s s :   ' 0 . 0 0 0 7 ' ,    
 j o i n t _ l e n g t h :   ' 0 . 0 0 0 2 ' ,   j o i n t _ w i d t h :   ' 0 . 0 0 0 2 ' ,   r o w _ o f f s e t :   ' 0 . 0 4 9 '  
 } ,  
 ' m m ' :   {  
 l e n g t h :   ' 4 5 ' ,   h e i g h t :   ' 1 0 ' ,   t h i c k n e s s :   ' 0 . 2 ' ,    
 j o i n t _ l e n g t h :   ' 0 . 0 5 ' ,   j o i n t _ w i d t h :   ' 0 . 0 5 ' ,   r o w _ o f f s e t :   ' 1 5 '  
 } ,  
 ' c m ' :   {  
 l e n g t h :   ' 4 . 5 ' ,   h e i g h t :   ' 1 . 0 ' ,   t h i c k n e s s :   ' 0 . 0 2 ' ,    
 j o i n t _ l e n g t h :   ' 0 . 0 0 5 ' ,   j o i n t _ w i d t h :   ' 0 . 0 0 5 ' ,   r o w _ o f f s e t :   ' 1 . 5 '  
 } ,  
 ' m ' :   {  
 l e n g t h :   ' 0 . 0 4 5 ' ,   h e i g h t :   ' 0 . 0 1 ' ,   t h i c k n e s s :   ' 0 . 0 0 0 2 ' ,    
 j o i n t _ l e n g t h :   ' 0 . 0 0 0 0 5 ' ,   j o i n t _ w i d t h :   ' 0 . 0 0 0 0 5 ' ,   r o w _ o f f s e t :   ' 0 . 0 1 5 '  
 }  
 } ;  
  
 v a r   u n i t D e f a u l t s   =   d e f a u l t s [ u n i t N a m e ]   | |   d e f a u l t s [ ' c m ' ] ;  
  
 / /   S e t   d e f a u l t   v a l u e s  
 d o c u m e n t . g e t E l e m e n t B y I d ( ' c l a d z - i n p u t 2 ' ) . v a l u e   =   u n i t D e f a u l t s . l e n g t h ;  
 d o c u m e n t . g e t E l e m e n t B y I d ( ' c l a d z - i n p u t 3 ' ) . v a l u e   =   u n i t D e f a u l t s . h e i g h t ;  
 d o c u m e n t . g e t E l e m e n t B y I d ( ' c l a d z - i n p u t 4 ' ) . v a l u e   =   u n i t D e f a u l t s . t h i c k n e s s ;  
 d o c u m e n t . g e t E l e m e n t B y I d ( ' c l a d z - i n p u t 5 ' ) . v a l u e   =   u n i t D e f a u l t s . j o i n t _ l e n g t h ;  
 d o c u m e n t . g e t E l e m e n t B y I d ( ' c l a d z - i n p u t 6 ' ) . v a l u e   =   u n i t D e f a u l t s . j o i n t _ w i d t h ;  
 d o c u m e n t . g e t E l e m e n t B y I d ( ' c l a d z - i n p u t 8 ' ) . v a l u e   =   u n i t D e f a u l t s . r o w _ o f f s e t ;  
 d o c u m e n t . g e t E l e m e n t B y I d ( ' c l a d z - i n p u t 9 ' ) . v a l u e   =   ' C l a d z - 1 ' ;  
  
 c o n s o l e . l o g ( ' [ C l a d z ]   U n i t   d e f a u l t s   s e t   f o r : ' ,   u n i t N a m e ) ;  
 }  
  
 / /   E x p o r t   t h e   u n i t   f u n c t i o n   g l o b a l l y  
 w i n d o w . c l a d z S e t M o d e l U n i t s   =   c l a d z S e t M o d e l U n i t s ;  
 