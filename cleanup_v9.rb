# Cleanup V9 Files - Remove problematic pattern rotation versions
# This script removes the V9 files that contain the pattern rotation feature

puts "=== Cleaning up V9 files with pattern rotation ==="

current_dir = __dir__
files_to_remove = [
  'standalone_v9_precision.rb',
  'standalone_v9_fixed.rb'
]

files_to_remove.each do |filename|
  file_path = File.join(current_dir, filename)
  if File.exist?(file_path)
    begin
      File.delete(file_path)
      puts "✓ Removed: #{filename}"
    rescue => e
      puts "✗ Failed to remove #{filename}: #{e.message}"
    end
  else
    puts "- File not found: #{filename}"
  end
end

puts ""
puts "=== Cleanup Complete ==="
puts "The problematic V9 files with pattern rotation have been removed."
puts "Backup copies are available in REMOVED_V9_FILES/ directory."
puts ""
puts "The workspace now uses the stable core files:"
puts "- cladz_core.rb (main stable version)"
puts "- cladz_loader.rb (loader)"
puts "- Independent scripts (bulletproof, burger, camera) remain available"