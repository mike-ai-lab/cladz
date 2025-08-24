# Cladz Pro - A new, clean, and stable version
# This extension is built from the ground up using only the features
# that were confirmed to be working in previous versions.
# Version: v001
# Unique Tag: CLADZPRO_V001_20250118_1200

require 'sketchup.rb'

module CladzPro

  # Load the core functionalities
  load File.join(__dir__, 'core.rb')

  # Add the menu item
  unless file_loaded?(__FILE__)
    UI.menu('Extensions').add_item('Cladz Pro [TAG: CLADZPRO_V001_20250118_1200]') do
      CladzPro::Core.run
    end
    file_loaded(__FILE__)
  end

end

puts "✅ CladzPro v001 loaded — ID: CLADZPRO_V001_20250118_1200"