require 'sketchup.rb'

module CladzPro
  module Presets

    def self.save(parameters)
      puts "✅ CladzPro v001 loaded — ID: CLADZPRO_V001_20250118_1200"
      
      # Get the path to the presets folder
      presets_folder = File.join(Sketchup.find_support_file('Plugins'), 'cladz_pro_presets_v001')
      Dir.mkdir(presets_folder) unless File.directory?(presets_folder)

      # Get a name for the preset from the user
      preset_name = UI.inputbox(["Preset Name:"], ["My Preset"], "Save Preset [TAG: CLADZPRO_V001_20250118_1200]").first
      return unless preset_name

      # Create the file path
      file_path = File.join(presets_folder, "#{preset_name}.cladz_pro")

      # Write the parameters to the file
      File.open(file_path, 'w') do |file|
        file.puts("# CladzPro v001 Preset - CLADZPRO_V001_20250118_1200")
        file.puts("# Created: #{Time.now}")
        parameters.each do |key, value|
          file.puts("#{key}=#{value}")
        end
      end

      UI.messagebox("Preset '#{preset_name}' saved successfully!\n[TAG: CLADZPRO_V001_20250118_1200]")
    end

    def self.load
      puts "✅ CladzPro v001 loaded — ID: CLADZPRO_V001_20250118_1200"
      
      # Get the path to the presets folder
      presets_folder = File.join(Sketchup.find_support_file('Plugins'), 'cladz_pro_presets_v001')
      return unless File.directory?(presets_folder)

      # Get a list of available presets
      preset_files = Dir.glob(File.join(presets_folder, '*.cladz_pro'))
      return if preset_files.empty?

      # Let the user choose a preset
      preset_path = UI.openpanel("Load Preset [TAG: CLADZPRO_V001_20250118_1200]", presets_folder, "*.cladz_pro")
      return unless preset_path

      # Read the parameters from the file
      parameters = {}
      File.foreach(preset_path) do |line|
        next if line.start_with?('#') # Skip comment lines
        key, value = line.chomp.split('=')
        parameters[key.to_sym] = value if key && value
      end

      return parameters
    end

  end # module Presets
end # module CladzPro

puts "✅ CladzPro v001 loaded — ID: CLADZPRO_V001_20250118_1200"