# RESTORE ORIGINAL STATE
# This will restore the workspace to what was working before I messed it up

puts "=== RESTORING ORIGINAL WORKING STATE ==="

# Step 1: Remove all the files I created that are causing menu chaos
files_to_remove = [
  'LOAD_WORKING_CLADZ.rb',
  'EMERGENCY_CLEANUP.rb',
  'WORKSPACE_ANALYSIS.md',
  'INDEPENDENT_SCRIPTS/README.md',
  'INDEPENDENT_SCRIPTS/bulletproof_v9.rb',
  'INDEPENDENT_SCRIPTS/burger_complete_automation.rb',
  'INDEPENDENT_SCRIPTS/camera_aware_safe_cutter.rb'
]

puts "Removing files I created that caused the mess:"
files_to_remove.each do |file|
  file_path = File.join(__dir__, file)
  if File.exist?(file_path)
    begin
      File.delete(file_path)
      puts "✓ Removed: #{file}"
    rescue => e
      puts "✗ Could not remove #{file}: #{e.message}"
    end
  end
end

# Step 2: Remove the INDEPENDENT_SCRIPTS directory if empty
independent_scripts_dir = File.join(__dir__, 'INDEPENDENT_SCRIPTS')
if Dir.exist?(independent_scripts_dir)
  begin
    Dir.rmdir(independent_scripts_dir) if Dir.empty?(independent_scripts_dir)
    puts "✓ Removed empty INDEPENDENT_SCRIPTS directory"
  rescue => e
    puts "✗ Could not remove INDEPENDENT_SCRIPTS directory: #{e.message}"
  end
end

puts ""
puts "=== RESTORATION COMPLETE ==="
puts ""
puts "🔄 NEXT STEPS:"
puts "1. RESTART SKETCHUP to clear all menu items"
puts "2. After restart, tell me what was ACTUALLY working before"
puts "3. We'll identify the ONE file that was working and use only that"
puts ""
puts "⚠️  DO NOT LOAD ANY .RB FILES until after restart and analysis"

UI.messagebox(
  "RESTORATION COMPLETE\n\n" +
  "Removed the files I created that caused the menu chaos.\n\n" +
  "🔄 RESTART SKETCHUP NOW\n\n" +
  "After restart:\n" +
  "1. Tell me what was working before I interfered\n" +
  "2. We'll identify the ONE working file\n" +
  "3. Use only that file going forward\n\n" +
  "DO NOT load any .rb files until we identify the working one."
)