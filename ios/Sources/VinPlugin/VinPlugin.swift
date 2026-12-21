import AVFoundation
import Capacitor
import UIKit
import VinKit

@objc(VinPlugin)
public class VinPlugin: CAPPlugin, CAPBridgedPlugin {
  public let identifier = "VinPlugin"
  public let jsName = "Vin"
  public let pluginMethods: [CAPPluginMethod] = [
    CAPPluginMethod(name: "isValid", returnType: CAPPluginReturnPromise),
    CAPPluginMethod(name: "decode", returnType: CAPPluginReturnPromise),
    CAPPluginMethod(name: "findInText", returnType: CAPPluginReturnPromise),
    CAPPluginMethod(name: "scanImage", returnType: CAPPluginReturnPromise),
    CAPPluginMethod(name: "startCamera", returnType: CAPPluginReturnPromise),
    CAPPluginMethod(name: "updateCamera", returnType: CAPPluginReturnPromise),
    CAPPluginMethod(name: "stopCamera", returnType: CAPPluginReturnPromise),
    CAPPluginMethod(name: "setTelemetryEnabled", returnType: CAPPluginReturnPromise),
    CAPPluginMethod(name: "checkPermissions", returnType: CAPPluginReturnPromise),
    CAPPluginMethod(name: "requestPermissions", returnType: CAPPluginReturnPromise),
  ]

  private let queue = DispatchQueue(label: "app.parkr.vin.capacitor", qos: .userInitiated)
  private var camera: VinCameraView?

  override public func load() {
    Vin.framework = "capacitor"
    if let database = Bundle.main.url(forResource: "vin-db", withExtension: "bin", subdirectory: "public") {
      Vin.useDatabase(at: database)
    }
  }

  @objc func isValid(_ call: CAPPluginCall) {
    call.resolve(["valid": Vin.isValid(call.getString("vin") ?? "")])
  }

  @objc func decode(_ call: CAPPluginCall) {
    call.resolve(["info": Vin.decode(call.getString("vin") ?? "")?.dictionary ?? NSNull()])
  }

  @objc func findInText(_ call: CAPPluginCall) {
    call.resolve(["vins": Vin.find(inText: call.getString("text") ?? "")])
  }

  @objc func scanImage(_ call: CAPPluginCall) {
    guard let path = call.getString("path"), let url = path.hasPrefix("/") ? URL(fileURLWithPath: path) : URL(string: path) else {
      return call.reject("Missing or invalid path", VinError.Code.file.rawValue)
    }
    queue.async {
      do {
        call.resolve(["results": try Vin.scanImage(contentsOf: url).map(\.dictionary)])
      } catch let error as VinError {
        call.reject(error.message, error.code.rawValue)
      } catch {
        call.reject(error.localizedDescription, VinError.Code.file.rawValue)
      }
    }
  }

  @objc func startCamera(_ call: CAPPluginCall) {
    DispatchQueue.main.async {
      guard let webView = self.bridge?.webView, let container = webView.superview else {
        return call.reject("No web view to attach the camera to", VinError.Code.camera.rawValue)
      }
      let camera = self.camera ?? self.makeCamera(frame: container.bounds)
      if camera.superview == nil {
        camera.frame = container.bounds
        camera.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        container.insertSubview(camera, belowSubview: webView)
        webView.isOpaque = false
        webView.backgroundColor = .clear
        webView.scrollView.backgroundColor = .clear
      }
      self.camera = camera
      self.apply(call, starting: true)
      call.resolve()
    }
  }

  private func makeCamera(frame: CGRect) -> VinCameraView {
    let camera = VinCameraView(frame: frame)
    camera.clipsToBounds = true
    camera.onVin = { [weak self] in self?.notifyListeners("vin", data: $0.dictionary) }
    camera.onError = { [weak self] in self?.notifyListeners("error", data: ["code": $0.code.rawValue, "message": $0.message]) }
    return camera
  }

  @objc func updateCamera(_ call: CAPPluginCall) {
    DispatchQueue.main.async {
      guard self.camera != nil else { return call.reject("The camera is not started", VinError.Code.camera.rawValue) }
      self.apply(call, starting: false)
      call.resolve()
    }
  }

  @objc func stopCamera(_ call: CAPPluginCall) {
    DispatchQueue.main.async {
      self.camera?.isActive = false
      self.camera?.removeFromSuperview()
      self.camera = nil
      call.resolve()
    }
  }

  @objc func setTelemetryEnabled(_ call: CAPPluginCall) {
    Vin.setTelemetryEnabled(call.getBool("enabled") ?? true)
    call.resolve()
  }

  @objc override public func checkPermissions(_ call: CAPPluginCall) {
    call.resolve(["camera": permissionState()])
  }

  @objc override public func requestPermissions(_ call: CAPPluginCall) {
    AVCaptureDevice.requestAccess(for: .video) { _ in
      call.resolve(["camera": self.permissionState()])
    }
  }

  private func permissionState() -> String {
    switch AVCaptureDevice.authorizationStatus(for: .video) {
    case .authorized: return "granted"
    case .notDetermined: return "prompt"
    default: return "denied"
    }
  }

  private func apply(_ call: CAPPluginCall, starting: Bool) {
    guard let camera, let webView = bridge?.webView else { return }
    if let frame = call.getObject("frame") {
      camera.autoresizingMask = []
      camera.frame = webView.convert(rect(frame), to: camera.superview)
    }
    let options = call.options ?? [:]
    func has(_ key: String) -> Bool { options[key] != nil }
    if has("torch") { camera.torch = call.getBool("torch") ?? false }
    if has("zoom") { camera.zoom = call.getDouble("zoom") ?? 1 }
    if has("throttle") { camera.throttle = call.getDouble("throttle") ?? VinCameraView.defaultThrottle }
    if has("showOverlay") { camera.showOverlay = call.getBool("showOverlay") ?? true }
    if has("overlayStyle") { camera.overlayStyle = call.getObject("overlayStyle").map(overlayStyle) ?? VinOverlayStyle() }
    if has("region") { camera.region = call.getObject("region").map(rect) }
    if has("showRegion") { camera.showRegion = call.getBool("showRegion") ?? true }
    if has("showFps") { camera.showFps = call.getBool("showFps") ?? false }
    if has("mockImage") { camera.mockImage = call.getString("mockImage").map(resolveAsset) }
    if has("scansBarcodes") { camera.scansBarcodes = call.getBool("scansBarcodes") ?? true }
    if has("scansText") { camera.scansText = call.getBool("scansText") ?? true }
    if has("isActive") {
      camera.isActive = call.getBool("isActive") ?? true
    } else if starting {
      camera.isActive = true
    }
  }

  private func resolveAsset(_ path: String) -> String {
    if path.hasPrefix("/") || path.contains("://") { return path }
    guard let root = bridge?.config.appLocation else { return path }
    return root.appendingPathComponent(path).path
  }
}
