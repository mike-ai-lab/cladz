document.addEventListener('DOMContentLoaded', function() {
  console.log('CladzPro v001 dialog loaded - CLADZPRO_V001_20250118_1200');

  // Get the button elements
  const applyButton = document.getElementById('apply');
  const savePresetButton = document.getElementById('save_preset');
  const loadPresetButton = document.getElementById('load_preset');
  const cancelButton = document.getElementById('cancel');

  // Add event listeners
  applyButton.addEventListener('click', function() {
    const parameters = {
      length: document.getElementById('length').value,
      height: document.getElementById('height').value,
      thickness: document.getElementById('thickness').value,
      joint_length: document.getElementById('joint_length').value,
      joint_width: document.getElementById('joint_width').value,
      row_offset: document.getElementById('row_offset').value,
      material_name: document.getElementById('material_name').value
    };
    console.log('CladzPro v001 applying parameters:', parameters);
    sketchup.apply_parameters(parameters);
  });

  savePresetButton.addEventListener('click', function() {
    const parameters = {
      length: document.getElementById('length').value,
      height: document.getElementById('height').value,
      thickness: document.getElementById('thickness').value,
      joint_length: document.getElementById('joint_length').value,
      joint_width: document.getElementById('joint_width').value,
      row_offset: document.getElementById('row_offset').value,
      material_name: document.getElementById('material_name').value
    };
    console.log('CladzPro v001 saving preset:', parameters);
    sketchup.save_preset(parameters);
  });

  loadPresetButton.addEventListener('click', function() {
    console.log('CladzPro v001 loading preset');
    sketchup.load_preset();
  });

  cancelButton.addEventListener('click', function() {
    console.log('CladzPro v001 canceling');
    sketchup.cancel();
  });

  // Function to update the dialog with loaded preset values
  window.update_dialog = function(parameters) {
    console.log('CladzPro v001 updating dialog with:', parameters);
    document.getElementById('length').value = parameters.length;
    document.getElementById('height').value = parameters.height;
    document.getElementById('thickness').value = parameters.thickness;
    document.getElementById('joint_length').value = parameters.joint_length;
    document.getElementById('joint_width').value = parameters.joint_width;
    document.getElementById('row_offset').value = parameters.row_offset;
    document.getElementById('material_name').value = parameters.material_name;
  }

});

console.log('CladzPro v001 dialog script loaded - CLADZPRO_V001_20250118_1200');