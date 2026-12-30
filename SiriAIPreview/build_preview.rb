#!/usr/bin/env ruby
# Run with Xcode 27.3+ selected. Generates an isolated project next to the normal
# one, so source paths stay identical and public archives cannot inherit flags.
require 'fileutils'
require 'json'
require 'open3'
require 'xcodeproj'
require_relative '../scripts/verify_intent_authentication'
root = File.expand_path('..', __dir__)
Dir.chdir(root)
version, status = Open3.capture2('xcodebuild', '-version')
abort 'Xcode is unavailable.' unless status.success?
match = version.match(/Xcode (\d+)\.(\d+)/)
abort 'Siri preview requires Xcode 27.3 or newer. The normal release configuration is unchanged.' unless match && ([match[1].to_i, match[2].to_i] <=> [27, 3]) >= 0
sdk, status = Open3.capture2('xcrun', '--sdk', 'iphoneos', '--show-sdk-version')
abort 'Select an iOS 27.3+ SDK before building preview tools.' unless status.success? && Gem::Version.new(sdk.strip) >= Gem::Version.new('27.3')
abort 'Usage: build_preview.rb DEVICE_UDID|simulator DERIVED_DATA_PATH [xcodebuild signing settings...]' if ARGV.length < 2
udid, derived, *settings = ARGV
simulator = udid == 'simulator'
abort 'The compile-only simulator check accepts no signing overrides.' if simulator && !settings.empty?
abort 'Preview requires a physical device UDID or simulator.' unless simulator || udid.match?(/\A[0-9A-Fa-f-]+\z/)
abort 'Derived data must be an absolute path.' unless derived.start_with?('/')

# Validate Apple's restricted app-skill format before asking Xcode to compile it.
skills = Dir.glob('SiriAIPreview/Skills.skillsbundle/Skills/*/SKILL.md')
abort 'No app skills found.' if skills.empty?
skills.each do |path|
  text = File.read(path)
  frontmatter, body = text.match(/\A---\n(.*?)\n---\n(.*)\z/m)&.captures
  abort "Invalid frontmatter: #{path}" unless frontmatter
  name = frontmatter[/^name: (.+)$/, 1]
  description = frontmatter[/^description: (.+)$/, 1]
  abort "Invalid skill name: #{path}" unless name && name.length <= 64 && name.match?(/\A[a-z0-9]+(?:-[a-z0-9]+)*\z/) && name == File.basename(File.dirname(path))
  abort "Invalid description: #{path}" unless description && !description.empty? && description.length <= 1024
  abort "Skill too long: #{path}" unless body.length <= 10_000
  abort "Unsupported skill metadata: #{path}" unless frontmatter.lines.length == 2
end

generated = '.MarbleSiriPreview.xcodeproj'
FileUtils.rm_rf(generated)
FileUtils.cp_r('marble.xcodeproj', generated)
Dir.glob("#{generated}/**/*.xcscheme").each do |path|
  File.write(path, File.read(path).gsub('container:marble.xcodeproj', "container:#{generated}"))
end
Dir.glob("#{generated}/**/*.xctestplan").each do |path|
  File.write(path, File.read(path).gsub('container:marble.xcodeproj', "container:#{generated}"))
end
project = Xcodeproj::Project.open(generated)
app = project.targets.find { |target| target.name == 'marble' }
preview = project.main_group.new_group('Siri Preview')
ref = preview.new_file('SiriAIPreview/Skills.skillsbundle')
# Let the selected preview SDK infer its skills-bundle type from the extension.
# Do not mark this as a generic folder, which would merely copy raw Markdown.
ref.last_known_file_type = nil
app.resources_build_phase.add_file_reference(ref)
app.build_configurations.each do |config|
  next unless config.name == 'Debug'
  config.build_settings['IPHONEOS_DEPLOYMENT_TARGET'] = '27.3'
  flags = config.build_settings['SWIFT_ACTIVE_COMPILATION_CONDITIONS'] || '$(inherited) DEBUG'
  config.build_settings['SWIFT_ACTIVE_COMPILATION_CONDITIONS'] = "#{flags} SIRI_AI_PREVIEW"
end
project.save

log = File.join(derived, 'siri-preview-build.log')
FileUtils.mkdir_p(derived)
destination = simulator ? 'generic/platform=iOS Simulator' : "platform=iOS,id=#{udid}"
settings = ['CODE_SIGNING_ALLOWED=NO', 'ARCHS=arm64'] if simulator
command = ['xcodebuild', 'build', '-project', generated, '-scheme', 'marble', '-configuration', 'Debug',
  '-destination', destination, '-derivedDataPath', derived, *settings]
File.open(log, 'w') do |output|
  pid = Process.spawn(*command, out: output, err: [:child, :out])
  Process.wait(pid)
  abort "Preview build failed. Inspect #{log}" unless $?.success?
end
platform = simulator ? 'iphonesimulator' : 'iphoneos'
bundle = File.join(derived, 'Build', 'Products', "Debug-#{platform}", 'marble.app')
compiled = File.join(bundle, 'Metadata.appintents', 'Skills.skillsc')
abort "Missing compiled skills. Inspect #{log}" unless File.exist?(compiled)
abort 'Unexpected uncompiled app skills.' unless Dir.glob(File.join(bundle, '**', 'SKILL.md')).empty?
metadata = JSON.parse(File.read(File.join(bundle, 'Metadata.appintents', 'extract.actionsdata')))
MarbleIntentAuthentication.verify(metadata)
MarbleIntentAuthentication::TRAINING_QUERIES.each do |name|
  action = metadata.fetch('actions').fetch(name)
  abort "Missing Siri tool for #{name}" unless action.fetch('systemProtocols').include?('com.apple.link.systemProtocol.ToolIntent')
  abort "Missing structured answer for #{name}" unless action.dig('outputType', 'entity', 'wrapper', 'typeName') == 'TrainingAnswer'
end
abort 'Could not analyze preview metadata.' unless system('xcrun', 'sirimetadataanalyzer', bundle, '--skip-embedded-apps', '--format', 'text')
puts "Compiled preview skills at #{compiled}"
puts 'Run conversation scenarios on a supported iOS 27.3+ device. This script does not install, upload or submit a build.'
