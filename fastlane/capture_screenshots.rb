# This source file is part of the ENGAGE-HF iOS open-source project
#
# SPDX-FileCopyrightText: 2026 Stanford University
# SPDX-License-Identifier: MIT

require "fileutils"
require "json"
require "open3"
require "tmpdir"
require "tempfile"

ROOT = File.expand_path("..", __dir__)
SCREENS = %w[01-Home 02-Heart-Health 03-Medications 04-Education 05-Symptom-Survey 06-Bluetooth].freeze
DEVICES = {
  "pro" => ["iPhone 18 Pro", { nil => [[1206, 2622], SCREENS] }],
  "pro_max" => ["iPhone 18 Pro Max", { nil => [[1320, 2868], SCREENS] }],
  "ipad" => ["iPad Pro 13-inch (M5)", { nil => [[2064, 2752], SCREENS] }],
  "duo" => ["iPhone Duo", { "outer" => [[1398, 2034], SCREENS.values_at(0, 4, 5)],
                             "inner" => [[2853, 2007], SCREENS.values_at(1, 2, 3)] }],
  # The README shows the same scenes in a black iPhone 18 Pro frame, rendered by RocketSim.
  "readme" => ["iPhone 18 Pro", { "framed" => [nil, SCREENS] }]
}.freeze
README_IMAGES = File.join(ROOT, "docs", "screenshots")

def filename(model, name, display)
  [model, name, display&.capitalize].compact.join("-") + ".jpg"
end

def output(*args)
  stdout, stderr, status = Open3.capture3(*args)
  abort("#{args.first} failed: #{stderr.strip}") unless status.success?
  stdout.strip
end

def set_pose(device, display)
  pose, expected = display == "inner" ? %w[open openFlat] : %w[closed closed]
  stdout, stderr, status = Open3.capture3("rocketsim", "duo", "pose", pose, "--udid", device)
  result = JSON.parse(stdout.empty? ? stderr : stdout)
  unless status.success? && result["ok"] || result.dig("error", "context", "reason") == "pose_confirmation_timeout"
    abort("RocketSim could not set the #{pose} pose.")
  end
  20.times do
    hinge = JSON.parse(output("rocketsim", "duo", "hinge", "--udid", device))
    return if hinge.dig("data", "hinge_state") == expected
    sleep 0.25
  end
  abort("The Duo did not reach its #{pose} pose.")
end

# XCTest's main screen can refer to the inactive display on a Duo, and the README frame is
# rendered from the live simulator. The test holds each scene while the image is captured and
# the PNG is atomically renamed.
def capture(device, display, names, directory, test)
  env = { "TEST_RUNNER_ENGAGEHF_SCREENSHOT_DIRECTORY" => directory,
          "TEST_RUNNER_ENGAGEHF_SCREENSHOT_NAMES" => names.join(",") }
  env["TEST_RUNNER_ENGAGEHF_SCREENSHOT_DISPLAY"] = display if display
  pid = Process.spawn(env, *test, "-destination", "platform=iOS Simulator,id=#{device}", "test-without-building")
  task = Process.detach(pid)
  if display
    names.each do |name|
      base = File.join(directory, name)
      deadline = Process.clock_gettime(Process::CLOCK_MONOTONIC) + 240
      until File.exist?("#{base}.ready") || !task.alive?
        abort("Timed out waiting for #{name} on the #{display} display.") if Process.clock_gettime(Process::CLOCK_MONOTONIC) >= deadline
        sleep 0.1
      end
      break unless File.exist?("#{base}.ready")
      if display == "framed"
        image, error, status = Open3.capture3("rocketsim", "screenshot", "--udid", device, "--bezel", "device",
                                              "--frame-color", "black", "--background", "transparent", binmode: true)
        abort("RocketSim could not frame #{name}: #{error.strip}") unless status.success?
        File.binwrite("#{base}.partial", image)
      else
        system("xcrun", "simctl", "io", device, "screenshot", "--display", display == "inner" ? "primary-1" : "primary",
               "--type=png", "#{base}.partial", exception: true)
      end
      File.rename("#{base}.partial", "#{base}.png")
    end
  end
  abort("Screenshot walk failed for #{device}.") unless task.value.success?
ensure
  if task&.alive?
    Process.kill("TERM", pid)
    task.join(5) || Process.kill("KILL", pid)
    task.join
  end
end

derived_data = ARGV.fetch(0)
keys = ARGV.fetch(1, "all") == "all" ? DEVICES.keys : ARGV[1].split(",").uniq
requested = ARGV.fetch(2, "all") == "all" ? SCREENS : ARGV[2].split(",").uniq
abort("Choose one of #{DEVICES.keys.join(', ')}.") unless !keys.empty? && (keys - DEVICES.keys).empty?
abort("Choose screens from #{SCREENS.join(', ')}.") unless !requested.empty? && (requested - SCREENS).empty?
Dir.chdir(ROOT)
store = File.join(ROOT, "fastlane/screenshots/en-US")
if keys.sort == DEVICES.keys.sort && requested.sort == SCREENS.sort && Dir.exist?(store)
  expected = DEVICES.values.flat_map do |model, displays|
    displays.reject { |display, _| display == "framed" }
            .flat_map { |display, (_, names)| names.map { |name| filename(model, name, display) } }
  end
  unexpected = Dir.children(store).grep(/\.(?:png|jpe?g)\z/i) - expected
  abort("Review the additional images in #{store}: #{unexpected.sort.join(', ')}") unless unexpected.empty?
end

sdk = output("xcrun", "--sdk", "iphonesimulator", "--show-sdk-version")
runtimes = JSON.parse(output("xcrun", "simctl", "list", "runtimes", "--json")).fetch("runtimes")
project = ["xcodebuild", "-project", "ENGAGEHF.xcodeproj", "-scheme", "ENGAGEHF", "-testPlan", "ENGAGEHF UI Tests",
           "-configuration", "Debug", "-derivedDataPath", derived_data, "-skipPackagePluginValidation", "-skipMacroValidation",
           "-disableAutomaticPackageResolution", "-parallel-testing-enabled", "NO",
           "-jobs", "8", "COMPILER_INDEX_STORE_ENABLE=NO", "ONLY_ACTIVE_ARCH=YES", "ARCHS=arm64"]
system(*project, "-destination", "generic/platform=iOS Simulator", "build-for-testing", exception: true)
specification = Dir[File.join(derived_data, "Build/Products/ENGAGEHF_ENGAGEHF UI Tests_iphonesimulator#{sdk}-*.xctestrun")].fetch(0)
# Keep the copy next to the build products so Xcode resolves __TESTROOT__ the same way.
single_run = Tempfile.create(["ENGAGEHF-Screenshots-", ".xctestrun"], File.dirname(specification))
at_exit do
  single_run.close
  FileUtils.rm_f(single_run.path)
end
FileUtils.cp(specification, single_run.path)
settings = JSON.parse(output("plutil", "-convert", "json", "-o", "-", specification))
settings.fetch("TestConfigurations").each_with_index do |configuration, config_index|
  configuration.fetch("TestTargets").each_with_index do |target, target_index|
    if target.key?("TestRepetitionPolicy")
      output("plutil", "-remove", "TestConfigurations.#{config_index}.TestTargets.#{target_index}.TestRepetitionPolicy", single_run.path)
    end
  end
end
test = ["xcodebuild", "-xctestrun", single_run.path, "-parallel-testing-enabled", "NO",
        "-only-testing:ENGAGEHFUITests/StoreScreenshotTests", "-testLanguage", "en", "-testRegion", "US"]
Dir.mktmpdir("engagehf-screenshots") do |stage|
  generated = {}
  keys.each do |key|
    model, displays = DEVICES.fetch(key)
    runtime = runtimes.find do |entry|
      entry["isAvailable"] && entry["version"] == sdk && entry.fetch("supportedDeviceTypes", []).any? { |type| type["name"] == model }
    end
    abort("Install the #{model} simulator runtime for iOS #{sdk}.") unless runtime
    device = output("xcrun", "simctl", "create", "ENGAGE-HF Screenshots (#{model})", model, runtime.fetch("identifier"))
    begin
      system("xcrun", "simctl", "bootstatus", device, "-b", exception: true)
      system("xcrun", "simctl", "status_bar", device, "override", "--time", "09:41", "--dataNetwork", "wifi",
             "--wifiBars", "3", "--cellularBars", "4", "--batteryState", "discharging", "--batteryLevel", "100", exception: true)
      displays.each do |display, (size, names)|
        names &= requested
        next if names.empty?
        set_pose(device, display) if %w[inner outer].include?(display)
        label = [model, display&.capitalize].compact.join(" ")
        directory = File.join(stage, label)
        Dir.mkdir(directory)
        capture(device, display, names, directory, test)
        names.each do |name|
          png = File.join(directory, "#{name}.png")
          abort("Missing #{label} #{name}") unless File.file?(png)
          if display == "framed"
            # The frame adds a border around the 1206 by 2622 screen, so an image that is not larger in both
            # dimensions has no frame.
            framed = File.binread(png, 24).byteslice(16, 8).unpack("NN")
            unless framed[0] > 1206 && framed[1] > 2622
              abort("RocketSim returned #{name} at #{framed.join('×')}, without its frame.")
            end
            # Sharp at twice the size the README shows, at a fraction of the full resolution's weight.
            output("sips", "--resampleHeightWidthMax", "1200", png)
            generated[File.join(README_IMAGES, "#{name}.png")] = png
            next
          end
          dimensions = File.binread(png, 24).byteslice(16, 8).unpack("NN")
          abort("#{label} #{name} is #{dimensions.join('×')}, expected #{size.join('×')}.") unless dimensions == size
          jpg = File.join(directory, "#{name}.jpg")
          output("sips", "-s", "format", "jpeg", "-s", "formatOptions", "92", png, "--out", jpg)
          generated[File.join(store, filename(model, name, display))] = jpg
        end
      end
    ensure
      system("xcrun", "simctl", "delete", device, exception: true)
    end
  end
  generated.each do |destination, source|
    FileUtils.mkdir_p(File.dirname(destination))
    FileUtils.cp(source, destination)
  end
end
