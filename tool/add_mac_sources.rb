# Adds macos/Runner/Mac/*.swift (PRD_v18: menu bar, notch panel, global
# shortcut, Handoff, widget data) to the Runner target of
# macos/Runner.xcodeproj. Safe to run again: files already in the project
# are skipped. From the repo root:
#
#   GEM_HOME=/opt/homebrew/Cellar/cocoapods/<version>/libexec \
#     ruby tool/add_mac_sources.rb
require 'xcodeproj'

project = Xcodeproj::Project.open('macos/Runner.xcodeproj')
runner = project.targets.find { |t| t.name == 'Runner' } or abort 'No Runner target'
group = project.main_group.find_subpath('Runner', false) or abort 'No Runner group'
mac = group.find_subpath('Mac', false) || group.new_group('Mac', 'Mac')
existing = runner.source_build_phase.files_references.map(&:real_path).map(&:to_s)
Dir['macos/Runner/Mac/*.swift'].sort.each do |path|
  full = File.expand_path(path)
  next if existing.include?(full)
  ref = mac.new_reference(File.basename(path))
  runner.add_file_references([ref])
  puts "added #{path}"
end
project.save
