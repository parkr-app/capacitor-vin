package app.parkr.vin.capacitor

import android.Manifest
import android.graphics.Color
import android.view.ViewGroup
import android.widget.FrameLayout
import app.parkr.vin.DEFAULT_THROTTLE
import app.parkr.vin.Vin
import app.parkr.vin.VinCameraView
import app.parkr.vin.VinError
import app.parkr.vin.VinOverlayStyle
import app.parkr.vin.toMap
import com.getcapacitor.JSArray
import com.getcapacitor.JSObject
import com.getcapacitor.PermissionState
import com.getcapacitor.Plugin
import com.getcapacitor.PluginCall
import com.getcapacitor.PluginMethod
import com.getcapacitor.annotation.CapacitorPlugin
import com.getcapacitor.annotation.Permission
import com.getcapacitor.annotation.PermissionCallback
import java.io.File
import java.util.concurrent.Executors
import org.json.JSONObject

@CapacitorPlugin(
  name = "Vin",
  permissions = [Permission(alias = "camera", strings = [Manifest.permission.CAMERA])],
)
class VinPlugin : Plugin() {
  private val executor = Executors.newSingleThreadExecutor()
  private var camera: VinCameraView? = null

  override fun load() {
    Vin.framework = "capacitor"
    Vin.init(context)
    Vin.useDatabaseAsset("public/vin-db.bin")
  }

  @PluginMethod
  fun isValid(call: PluginCall) {
    call.resolve(JSObject().put("valid", Vin.isValid(call.getString("vin") ?: "")))
  }

  @PluginMethod
  fun decode(call: PluginCall) {
    val info = Vin.decode(call.getString("vin") ?: "")
    call.resolve(JSObject().put("info", info?.let { JSONObject(it.toMap()) } ?: JSONObject.NULL))
  }

  @PluginMethod
  fun findInText(call: PluginCall) {
    call.resolve(JSObject().put("vins", JSArray(Vin.findInText(call.getString("text") ?: ""))))
  }

  @PluginMethod
  fun scanImage(call: PluginCall) {
    val path = call.getString("path") ?: return call.reject("Missing path", VinError.Code.FILE.value)
    executor.execute {
      try {
        val results = Vin.scanImage(context, path).map { JSONObject(it.toMap()) }
        call.resolve(JSObject().put("results", JSArray(results)))
      } catch (error: VinError) {
        call.reject(error.message, error.code.value)
      } catch (error: Exception) {
        call.reject(error.message, VinError.Code.FILE.value)
      }
    }
  }

  @PluginMethod
  fun startCamera(call: PluginCall) {
    activity.runOnUiThread {
      val webView = bridge.webView
      val container = webView.parent as? ViewGroup
        ?: return@runOnUiThread call.reject("No web view to attach the camera to", VinError.Code.CAMERA.value)
      val view = camera ?: VinCameraView(context).also { cam ->
        cam.onVin = { notifyListeners("vin", JSObject.fromJSONObject(JSONObject(it.toMap()))) }
        cam.onError = { notifyListeners("error", JSObject().put("code", it.code.value).put("message", it.message ?: "")) }
      }
      if (view.parent == null) {
        container.addView(
          view,
          container.indexOfChild(webView),
          FrameLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.MATCH_PARENT),
        )
        webView.setBackgroundColor(Color.TRANSPARENT)
      }
      camera = view
      apply(call, starting = true)
      call.resolve()
    }
  }

  @PluginMethod
  fun updateCamera(call: PluginCall) {
    activity.runOnUiThread {
      if (camera == null) return@runOnUiThread call.reject("The camera is not started", VinError.Code.CAMERA.value)
      apply(call, starting = false)
      call.resolve()
    }
  }

  @PluginMethod
  fun stopCamera(call: PluginCall) {
    activity.runOnUiThread {
      camera?.let {
        it.isActive = false
        (it.parent as? ViewGroup)?.removeView(it)
      }
      camera = null
      call.resolve()
    }
  }

  @PluginMethod
  fun setTelemetryEnabled(call: PluginCall) {
    Vin.setTelemetryEnabled(call.getBoolean("enabled", true) ?: true)
    call.resolve()
  }

  @PluginMethod
  override fun requestPermissions(call: PluginCall) {
    if (getPermissionState("camera") == PermissionState.GRANTED) return checkPermissions(call)
    requestPermissionForAlias("camera", call, "cameraPermissionCallback")
  }

  @PermissionCallback
  private fun cameraPermissionCallback(call: PluginCall) = checkPermissions(call)

  private fun apply(call: PluginCall, starting: Boolean) {
    val view = camera ?: return
    val data = call.data
    call.getObject("frame")?.let { frame ->
      val density = context.resources.displayMetrics.density
      val webView = bridge.webView
      view.layoutParams = view.layoutParams.apply {
        width = (frame.getDouble("width") * density).toInt()
        height = (frame.getDouble("height") * density).toInt()
      }
      view.x = webView.x + (frame.getDouble("x") * density).toFloat()
      view.y = webView.y + (frame.getDouble("y") * density).toFloat()
    }
    if (data.has("torch")) view.torch = data.getBoolean("torch")
    if (data.has("zoom")) view.zoom = data.getDouble("zoom")
    if (data.has("throttle")) view.throttle = data.optLong("throttle", DEFAULT_THROTTLE)
    if (data.has("showOverlay")) view.showOverlay = data.getBoolean("showOverlay")
    if (data.has("overlayStyle")) view.overlayStyle = call.getObject("overlayStyle")?.let(::overlayStyle) ?: VinOverlayStyle()
    if (data.has("region")) view.region = call.getObject("region")?.let(::rect)
    if (data.has("showRegion")) view.showRegion = data.getBoolean("showRegion")
    if (data.has("showFps")) view.showFps = data.getBoolean("showFps")
    if (data.has("mockImage")) view.mockImage = call.getString("mockImage")?.let(::resolveAsset)
    if (data.has("scansBarcodes")) view.scansBarcodes = data.getBoolean("scansBarcodes")
    if (data.has("scansText")) view.scansText = data.getBoolean("scansText")
    if (data.has("isActive")) view.isActive = data.getBoolean("isActive") else if (starting) view.isActive = true
  }

  private fun resolveAsset(path: String): String {
    if (path.startsWith("/") || path.contains("://")) return path
    val target = File(context.cacheDir, "vin-assets/$path")
    if (!target.exists()) {
      target.parentFile?.mkdirs()
      context.assets.open("public/$path").use { input -> target.outputStream().use { input.copyTo(it) } }
    }
    return target.absolutePath
  }

  override fun handleOnDestroy() {
    camera?.isActive = false
    executor.shutdown()
  }
}
