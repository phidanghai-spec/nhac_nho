import AVFoundation
import Flutter
import UIKit
import UserNotifications

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  private static let voicePreviewChannelName = "com.phidang.nhac_nho/voice_preview"
  private var voicePlayer: AVAudioPlayer?
  private var voicePreviewChannel: FlutterMethodChannel?

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    if #available(iOS 10.0, *) {
      UNUserNotificationCenter.current().delegate = self
    }
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)

    let channel = FlutterMethodChannel(
      name: Self.voicePreviewChannelName,
      binaryMessenger: engineBridge.applicationRegistrar.messenger()
    )
    channel.setMethodCallHandler { [weak self] (call: FlutterMethodCall, result: FlutterResult) in
      guard call.method == "playMedicationVoice" else {
        result(FlutterMethodNotImplemented)
        return
      }
      self?.playMedicationVoice(result: result)
    }
    self.voicePreviewChannel = channel
  }

  private func playMedicationVoice(result: FlutterResult) {
    try? AVAudioSession.sharedInstance().setCategory(
      .playback,
      mode: .default,
      options: [.duckOthers]
    )
    try? AVAudioSession.sharedInstance().setActive(true)

    guard let url = Bundle.main.url(forResource: "uong_thuoc_voice", withExtension: "wav") else {
      result(false)
      return
    }

    do {
      voicePlayer?.stop()
      self.voicePlayer = try AVAudioPlayer(contentsOf: url)
      self.voicePlayer?.volume = 1.0
      self.voicePlayer?.prepareToPlay()
      self.voicePlayer?.play()
      result(true)
    } catch {
      result(false)
    }
  }

  override func userNotificationCenter(
    _ center: UNUserNotificationCenter,
    willPresent notification: UNNotification,
    withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void
  ) {
    if #available(iOS 14.0, *) {
      completionHandler([.banner, .list, .sound, .badge])
    } else {
      completionHandler([.alert, .sound, .badge])
    }
  }
}
