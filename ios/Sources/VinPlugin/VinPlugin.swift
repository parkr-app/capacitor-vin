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
    CAPPluginMethod(name: "requestCameraPermission", returnType: CAPPluginReturnPromise),
  ]

  private let queue = DispatchQueue(label: "app.parkr.vin.capacitor", qos: .userInitiated)
  private var camera: VinCameraView?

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
      let camera = self.camera ?? VinCameraView(frame: container.bounds)
      camera.autoresizingMask = [.flexibleWidth, .flexibleHeight]
      camera.onVin = { [weak self] in self?.notifyListeners("vin", data: $0.dictionary) }
      camera.onError = { [weak self] in self?.notifyListeners("error", data: ["code": $0.code.rawValue, "message": $0.message]) }
      if camera.superview == nil {
        container.insertSubview(camera, belowSubview: webView)
        webView.isOpaque = false
        webView.backgroundColor = .clear
        webView.scrollView.backgroundColor = .clear
      }
      self.camera = camera
      self.apply(call, to: camera)
      camera.isActive = true
      call.resolve()
    }
  }

  @objc func updateCamera(_ call: CAPPluginCall) {
    DispatchQueue.main.async {
      guard let camera = self.camera else { return call.reject("The camera is not started", VinError.Code.camera.rawValue) }
      self.apply(call, to: camera)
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

  @objc func requestCameraPermission(_ call: CAPPluginCall) {
    AVCaptureDevice.requestAccess(for: .video) { granted in
      call.resolve(["granted": granted])
    }
  }

  private func apply(_ call: CAPPluginCall, to camera: VinCameraView) {
    if let torch = call.getBool("torch") { camera.torch = torch }
    if let barcodes = call.getBool("scansBarcodes") { camera.scansBarcodes = barcodes }
    if let text = call.getBool("scansText") { camera.scansText = text }
  }
}
