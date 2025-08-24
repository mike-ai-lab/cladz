# BACKUP: CladzFinal V8 ULTIMATE - Before Precision Cutting Fix
# This is a backup of the working V8 Ultimate version before implementing true precision cutting

puts "=== CREATING BACKUP OF V8 ULTIMATE ==="

require 'fileutils'

# Create backup directory
backup_dir = File.join(__dir__, 'BACKUP_V8_ULTIMATE_WORKING')
Dir.mkdir(backup_dir) unless File.directory?(backup_dir)

# Files to backup
files_to_backup = [
  '../cladzfinal_v8_ultimate.rb',
  '../cladzfinal/cladzfinal_loader_v8_ultimate.rb',
  '../cladzfinal/cladzfinal_core_v8_ultimate.rb',
  '../cladzfinal/dialogs/CladzFinalDialog_V8_Ultimate.html',
  'cladz_loader.rb'
]

puts "Backing up V8 Ultimate files..."

files_to_backup.each do |file|
  source = File.join(__dir__, file)
  if File.exist?(source)
    filename = File.basename(file)
    destination = File.join(backup_dir, filename)
    FileUtils.copy(source, destination)
    puts "✅ Backed up: #{filename}"
  else
    puts "⚠️  File not found: #{file}"
  end
end

# Create backup info file
backup_info = <<~INFO
  BACKUP CREATED: #{Time.now.strftime("%Y-%m-%d %H:%M:%S")}
  
  This backup contains the working V8 Ultimate version before implementing
  true precision cutting functionality.
  
  BACKED UP FILES:
  - cladzfinal_v8_ultimate.rb (main entry point)
  - cladzfinal_loader_v8_ultimate.rb (loader)
  - cladzfinal_core_v8_ultimate.rb (core logic)
  - CladzFinalDialog_V8_Ultimate.html (dialog)
  - cladz_loader.rb (main loader)
  
  FEATURES IN THIS BACKUP:
  - Perfect centering of layouts
  - Element placement with boundary checking
  - Extension controls
  - Pattern types (Running Bond, Stack Bond, Custom)
  - Preset system
  - Real-time preview
  
  KNOWN ISSUE:
  - "Precise cutting" only places whole elements, doesn't actually trim
  - Elements extend beyond surface boundaries without proper cutting
  
  TO RESTORE THIS VERSION:
  Copy all files from this backup directory back to their original locations.
INFO

File.write(File.join(backup_dir, 'BACKUP_INFO.txt'), backup_info)

puts "✅ Backup completed in: #{backup_dir}"
puts "✅ Backup info saved"
puts ""
puts "Now proceeding to fix precision cutting in the original files..."