import Flutter
import UIKit
import AVFoundation

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)

    // Register a mic-permission channel using AVAudioSession, which works on iOS 26
    // (AVCaptureDevice.requestAccessForMediaType(.audio) is broken on iOS 26 simulator)
    guard let registrar = engineBridge.pluginRegistry.registrar(forPlugin: "MicPermission") else {
      return
    }
    let channel = FlutterMethodChannel(
      name: "com.harptuner/mic_permission",
      binaryMessenger: registrar.messenger()
    )
    channel.setMethodCallHandler { call, result in
      switch call.method {
      case "checkPermission":
        result(AVAudioSession.sharedInstance().recordPermission == .granted)
      case "requestPermission":
        AVAudioSession.sharedInstance().requestRecordPermission { granted in
          DispatchQueue.main.async { result(granted) }
        }
      default:
        result(FlutterMethodNotImplemented)
      }
    }

    // Media volume (0…1) so a reference-mode string tap can warn when the
    // tone would be silent. See lib/services/audio_output_service.dart.
    guard let audioRegistrar = engineBridge.pluginRegistry.registrar(forPlugin: "AudioOutput") else {
      return
    }
    let audioChannel = FlutterMethodChannel(
      name: "com.harptuner/audio_output",
      binaryMessenger: audioRegistrar.messenger()
    )
    audioChannel.setMethodCallHandler { call, result in
      switch call.method {
      case "getVolume":
        // outputVolume can be stale while the session is inactive (reference
        // mode with the mic off). The tap is about to play a tone, which
        // activates the session anyway; activating first gives a fresh value.
        let session = AVAudioSession.sharedInstance()
        try? session.setActive(true)
        result(Double(session.outputVolume))
      case "isOtherAudioPlaying":
        // Asked before listening starts by itself: our audio session would
        // stop the other app's music.
        result(AVAudioSession.sharedInstance().isOtherAudioPlaying)
      default:
        result(FlutterMethodNotImplemented)
      }
    }
  }
}
