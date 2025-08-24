require 'sketchup.rb'

module CladzPro
  module Presets

    def self.save(parameters)
      # Get the path to the presets folder
      presets_folder = File.join(Sketchup.find_support_file('Plugins'), 'cladz_pro_presets')
      Dir.mkdir(presets_folder) unless File.directory?(presets_folder)

      # Get a name for the preset from the user
      preset_name = UI.inputbox(["Preset Name:"], ["My Preset"], "Save Preset").first
      return unless preset_name

      # Create the file path
      file_path = File.join(presets_folder, "#{preset_name}.cladz_pro")

      # Write the parameters to the file
      File.open(file_path, 'w') do |file|
        parameters.each do |key, value|
          file.puts("#{key}=#{value}")
        end
      end

      UI.messagebox("Preset '#{preset_name}' saved successfully!")
    end

    def self.load
      # Get the path to the presets folder
      presets_folder = File.join(Sketchup.find_support_file('Plugins'), 'cladz_pro_presets')
      return unless File.directory?(presets_folder)

      # Get a list of available presets
      preset_files = Dir.glob(File.join(presets_folder, '*.cladz_pro'))
      return if preset_files.empty?

      # Let the user choose a preset
      preset_path = UI.openpanel("Load Preset", presets_folder, "*.cladz_pro")
      return unless preset_path

      # Read the parameters from the file
      parameters = {}
      File.foreach(preset_path) do |line|
        key, value = line.chomp.split('=')
        parameters[key.to_sym] = value
      end

      return parameters
    end

  end # module Presets
end # module CladzPro
