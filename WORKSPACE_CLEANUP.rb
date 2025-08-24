# WORKSPACE CLEANUP SCRIPT
# This script helps organize the cladz workspace by identifying and categorizing files

puts "🧹 CLADZ WORKSPACE CLEANUP STARTING..."

# Define the workspace directory
workspace_dir = File.dirname(__FILE__)
puts "📁 Workspace: #{workspace_dir}"

# Categories for file organization
categories = {
  master_solution: [],
  working_versions: [],
  backup_files: [],
  test_files: [],
  documentation: [],
  dialogs: [],
  presets: [],
  obsolete_versions: [],
  independent_scripts: []
}

# Scan all files in the workspace
Dir.entries(workspace_dir).each do |file|
  next if file == '.' || file == '..'
  
  file_path = File.join(workspace_dir, file)
  
  # Skip directories for now
  next if File.directory?(file_path)
  
  # Categorize files based on naming patterns
  case file
  when /MASTER_CLADZ_SOLUTION/
    categories[:master_solution] << file
  when /\.bak$/
    categories[:backup_files] << file
  when /test_/
    categories[:test_files] << file
  when /\.md$/, /\.txt$/, /README/, /COMMANDS/, /INSTRUCTIONS/
    categories[:documentation] << file
  when /burger_/, /patty_/, /bulletproof_/, /camera_/
    categories[:independent_scripts] << file
  when /v[0-9]+/, /V[0-9]+/, /enhanced/, /fixed/, /ultimate/, /precision/
    if file.include?('loader') || file.include?('core')
      categories[:working_versions] << file
    else
      categories[:obsolete_versions] << file
    end
  else
    # Check if it's a main working file
    if file.include?('cladz') && file.end_with?('.rb')
      categories[:working_versions] << file
    else
      categories[:obsolete_versions] << file
    end
  end
end

# Check for directories
Dir.entries(workspace_dir).each do |item|
  next if item == '.' || item == '..'
  
  item_path = File.join(workspace_dir, item)
  
  if File.directory?(item_path)
    case item
    when /dialog/
      categories[:dialogs] << "#{item}/ (directory)"
    when /preset/
      categories[:presets] << "#{item}/ (directory)"
    else
      categories[:backup_files] << "#{item}/ (directory)"
    end
  end
end

# Display categorization results
puts "\n📊 WORKSPACE ANALYSIS RESULTS:"
puts "=" * 50

categories.each do |category, files|
  next if files.empty?
  
  puts "\n#{category.to_s.upcase.gsub('_', ' ')}:"
  files.sort.each do |file|
    puts "  📄 #{file}"
  end
end

# Provide recommendations
puts "\n💡 CLEANUP RECOMMENDATIONS:"
puts "=" * 50

if categories[:master_solution].any?
  puts "✅ MASTER SOLUTION FOUND:"
  categories[:master_solution].each do |file|
    puts "   → #{file} (USE THIS ONE)"
  end
end

if categories[:obsolete_versions].length > 5
  puts "\n🗑️  OBSOLETE FILES (Consider archiving):"
  puts "   → #{categories[:obsolete_versions].length} old version files found"
  puts "   → Consider moving to an 'archive' folder"
end

if categories[:working_versions].length > 3
  puts "\n⚠️  MULTIPLE WORKING VERSIONS:"
  puts "   → #{categories[:working_versions].length} working versions found"
  puts "   → Consider keeping only the master solution"
end

puts "\n🎯 RECOMMENDED ACTIONS:"
puts "1. Use MASTER_CLADZ_SOLUTION.rb as your main file"
puts "2. Archive old versions to reduce clutter"
puts "3. Keep backup files (.bak) for safety"
puts "4. Preserve independent scripts (burger, patty, etc.)"
puts "5. Maintain dialog and preset directories"

puts "\n✅ CLEANUP ANALYSIS COMPLETE!"
puts "   → Review the categorization above"
puts "   → Follow the recommendations to organize your workspace"
puts "   → The MASTER solution should handle all your needs"