Pod::Spec.new do |s|
  s.name             = 'bilibeats_bridge'
  s.version          = '1.0.1'
  s.summary          = 'Rust audio engine and Bilibili protocol FFI bridge for BiliBeats.'
  s.description      = <<-DESC
Rust audio engine, bounded HTTP Range streaming, and Bilibili protocol FFI bridge for BiliBeats.
                       DESC
  s.homepage         = 'https://github.com/sh1j13/bilibeats'
  s.license          = { :file => '../LICENSE' }
  s.author           = { 'sh1j13' => 'https://github.com/sh1j13' }

  s.source           = { :path => '.' }
  s.source_files     = 'Classes/**/*'
  s.dependency 'FlutterMacOS'

  s.platform = :osx, '12.0'
  s.swift_version = '5.0'
  s.frameworks = [
    'AVFAudio',
    'AVFoundation',
    'AudioToolbox',
    'AudioUnit',
    'CoreAudio',
    'CoreFoundation',
    'Foundation',
  ]

  s.script_phase = {
    :name => 'Build Rust library',
    :script => 'sh "$PODS_TARGET_SRCROOT/../cargokit/build_pod.sh" ../../rust/crates/bridge bilibeats_bridge',
    :execution_position => :before_compile,
    :input_files => ['${BUILT_PRODUCTS_DIR}/cargokit_phony'],
    :output_files => ["${BUILT_PRODUCTS_DIR}/libbilibeats_bridge.a"],
  }
  s.pod_target_xcconfig = {
    'DEFINES_MODULE' => 'YES',
    'EXCLUDED_ARCHS[sdk=iphonesimulator*]' => 'i386',
    'OTHER_LDFLAGS' => '-force_load ${BUILT_PRODUCTS_DIR}/libbilibeats_bridge.a',
  }
end
