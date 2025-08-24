# Cladz Pro - A new, clean, and stable version
#
# This extension is built from the ground up using only the features
# that were confirmed to be working in previous versions.

require 'sketchup.rb'

module CladzPro

  # Load the core functionalities
  load 'cladz_pro/core.rb'

  # Add the menu item
  unless file_loaded?(__FILE__)
    UI.menu('Extensions').add_item('Cladz Pro') do
      CladzPro::Core.run
    end
    file_loaded(__FILE__)
  end

end
