require "json"

package = JSON.parse(File.read(File.join(__dir__, "package.json")))

Pod::Spec.new do |s|
  s.name            = "RNPinwheelSDK"
  s.version         = package["version"]
  s.summary         = package["description"]
  s.description     = package["description"]
  s.homepage        = package["homepage"]
  s.license         = package["license"]
  s.platforms       = { :ios => "13.0" }
  s.author          = package["author"]
  s.source          = { :git => package["repository"], :tag => "#{s.version}" }

  # Non-recursive on purpose: do not use **/* + exclude_files, because CocoaPods
  # applies exclude_files to vendored_frameworks too and drops PinwheelSDK.xcframework.
  s.source_files        = "ios/*.{h,m,mm,swift}"
  s.vendored_frameworks = "ios/Frameworks/PinwheelSDK.xcframework"

  s.pod_target_xcconfig = { 'DEFINES_MODULE' => 'YES' }

  install_modules_dependencies(s)
end
