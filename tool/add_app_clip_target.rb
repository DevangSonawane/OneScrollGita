# Adds the App Clip target (ios/GitaClip, docs/PRD_v17.md section 1) to
# ios/Runner.xcodeproj and embeds it in Runner. Run once, from the repo root,
# after the App Clip's App ID (com.onescrollgita.app.Clip) exists in the
# Apple developer account:
#
#   GEM_HOME=/opt/homebrew/Cellar/cocoapods/1.17.0_1/libexec \
#     ruby tool/add_app_clip_target.rb
#
# (CocoaPods ships the xcodeproj gem; GEM_HOME points Ruby at it.) Refuses
# to run twice. The clip shares the watch's verse file and loader instead of
# copying them, and the app's bundled fonts.
require 'xcodeproj'

PROJECT = 'ios/Runner.xcodeproj'
NAME = 'GitaClip'
BUNDLE_ID = 'com.onescrollgita.app.Clip'
TEAM = '5MU65B6U3F'
FONTS = %w[Literata.ttf Literata-Italic.ttf NotoSerifDevanagari.ttf TiroDevanagariSanskrit-Regular.ttf].freeze
LICENCES = %w[Literata-OFL.txt NotoSerifDevanagari-OFL.txt TiroDevanagariSanskrit-OFL.txt].freeze

project = Xcodeproj::Project.open(PROJECT)
abort "#{NAME} target already exists" if project.targets.any? { |t| t.name == NAME }
runner = project.targets.find { |t| t.name == 'Runner' } or abort 'No Runner target'

clip = project.new_target(:application, NAME, :ios, '17.0', nil, :swift)
clip.product_type = 'com.apple.product-type.application.on-demand-install-capable'

# Same configurations as the other targets: Debug, Release and Profile on
# Flutter's xcconfigs (they define FLUTTER_BUILD_NAME and _NUMBER).
runner.build_configurations.each do |rc|
  cfg = clip.build_configurations.find { |c| c.name == rc.name } ||
        clip.add_build_configuration(rc.name, rc.name == 'Debug' ? :debug : :release)
  cfg.base_configuration_reference = rc.base_configuration_reference
  cfg.build_settings.merge!(
    'ASSETCATALOG_COMPILER_APPICON_NAME' => 'AppIcon',
    'CODE_SIGN_ENTITLEMENTS' => "#{NAME}/#{NAME}.entitlements",
    'CODE_SIGN_STYLE' => 'Automatic',
    'CURRENT_PROJECT_VERSION' => '$(FLUTTER_BUILD_NUMBER)',
    'DEVELOPMENT_TEAM' => TEAM,
    'GENERATE_INFOPLIST_FILE' => 'NO',
    'INFOPLIST_FILE' => "#{NAME}/Info.plist",
    'IPHONEOS_DEPLOYMENT_TARGET' => '17.0',
    'LD_RUNPATH_SEARCH_PATHS' => ['$(inherited)', '@executable_path/Frameworks'],
    'MARKETING_VERSION' => '$(FLUTTER_BUILD_NAME)',
    'PRODUCT_BUNDLE_IDENTIFIER' => BUNDLE_ID,
    'PRODUCT_NAME' => '$(TARGET_NAME)',
    'SDKROOT' => 'iphoneos',
    'SWIFT_VERSION' => '5.0',
    'TARGETED_DEVICE_FAMILY' => '1'
  )
end
clip.build_configurations.each do |c|
  clip.build_configuration_list.build_configurations.delete(c) unless
    runner.build_configurations.any? { |rc| rc.name == c.name }
end

# Files.
group = project.main_group.new_group(NAME, NAME)
%w[GitaClipApp.swift ClipVerseView.swift].each do |f|
  clip.source_build_phase.add_file_reference(group.new_reference(f))
end
%w[Info.plist GitaClip.entitlements].each { |f| group.new_reference(f) }
%w[Assets.xcassets PrivacyInfo.xcprivacy].each do |f|
  clip.resources_build_phase.add_file_reference(group.new_reference(f))
end

shared = lambda do |name|
  project.files.find { |f| f.real_path.to_s.end_with?("GitaWatch/Shared/#{name}") } or
    abort "No project reference to GitaWatch/Shared/#{name}"
end
clip.source_build_phase.add_file_reference(shared.call('Scripture.swift'))
clip.source_build_phase.add_file_reference(shared.call('DailyVerse.swift'))
clip.resources_build_phase.add_file_reference(shared.call('gita_watch.json'))

fonts = group.new_group('Fonts', '../../assets/fonts')
FONTS.each { |f| clip.resources_build_phase.add_file_reference(fonts.new_reference(f)) }
licences = fonts.new_group('licences', 'licences')
LICENCES.each { |f| clip.resources_build_phase.add_file_reference(licences.new_reference(f)) }

# Embed in Runner.
runner.add_dependency(clip)
embed = runner.new_copy_files_build_phase('Embed App Clips')
embed.dst_subfolder_spec = '16'
embed.dst_path = '$(CONTENTS_FOLDER_PATH)/AppClips'
build_file = embed.add_file_reference(clip.product_reference)
build_file.settings = { 'ATTRIBUTES' => ['RemoveHeadersOnCopy'] }
# Before Flutter's "Thin Binary" script, like the other embed phases.
thin = runner.build_phases.find { |b| b.display_name == 'Thin Binary' }
if thin
  runner.build_phases.delete(embed)
  runner.build_phases.insert(runner.build_phases.index(thin), embed)
end

project.save

# A shared scheme, like GitaWatch's, to build and run the clip on its own.
scheme = Xcodeproj::XCScheme.new
scheme.configure_with_targets(clip, nil, launch_target: true)
scheme.save_as(PROJECT, NAME, true)
puts "Added #{NAME} (#{BUNDLE_ID}) and embedded it in Runner."
