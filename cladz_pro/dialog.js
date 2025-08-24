document.addEventListener('DOMContentLoaded', function() {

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
    sketchup.save_preset(parameters);
  });

  loadPresetButton.addEventListener('click', function() {
    sketchup.load_preset();
  });

  cancelButton.addEventListener('click', function() {
    sketchup.cancel();
  });

  // Function to update the dialog with loaded preset values
  window.update_dialog = function(parameters) {
    document.getElementById('length').value = parameters.length;
    document.getElementById('height').value = parameters.height;
    document.getElementById('thickness').value = parameters.thickness;
    document.getElementById('joint_length').value = parameters.joint_length;
    document.getElementById('joint_width').value = parameters.joint_width;
    document.getElementById('row_offset').value = parameters.row_offset;
    document.getElementById('material_name').value = parameters.material_name;
  }

});
