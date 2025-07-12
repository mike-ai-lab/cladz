// Function to set default values based on model units - called from Ruby
function cladzSetModelUnits(unitName) {
console.log('[Cladz] Setting values for unit:', unitName);

var defaults = {
'inches': {
length: '1.77', height: '0.39', thickness: '0.008', 
joint_length: '0.002', joint_width: '0.002', row_offset: '0.59'
},
'feet': {
length: '0.148', height: '0.033', thickness: '0.0007', 
joint_length: '0.0002', joint_width: '0.0002', row_offset: '0.049'
},
'mm': {
length: '45', height: '10', thickness: '0.2', 
joint_length: '0.05', joint_width: '0.05', row_offset: '15'
},
'cm': {
length: '4.5', height: '1.0', thickness: '0.02', 
joint_length: '0.005', joint_width: '0.005', row_offset: '1.5'
},
'm': {
length: '0.045', height: '0.01', thickness: '0.0002', 
joint_length: '0.00005', joint_width: '0.00005', row_offset: '0.015'
}
};

var unitDefaults = defaults[unitName] || defaults['cm'];

// Set default values
document.getElementById('cladz-input2').value = unitDefaults.length;
document.getElementById('cladz-input3').value = unitDefaults.height;
document.getElementById('cladz-input4').value = unitDefaults.thickness;
document.getElementById('cladz-input5').value = unitDefaults.joint_length;
document.getElementById('cladz-input6').value = unitDefaults.joint_width;
document.getElementById('cladz-input8').value = unitDefaults.row_offset;
document.getElementById('cladz-input9').value = 'Cladz-1';

console.log('[Cladz] Unit defaults set for:', unitName);
}

// Export the unit function globally
window.cladzSetModelUnits = cladzSetModelUnits;