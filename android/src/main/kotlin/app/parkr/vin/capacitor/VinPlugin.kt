package app.parkr.vin.capacitor

import android.Manifest
import android.graphics.Color
import android.view.ViewGroup
import android.widget.FrameLayout
import app.parkr.vin.Vin
import app.parkr.vin.VinCameraView
import app.parkr.vin.VinError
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
import java.util.concurrent.Executors
import org.json.JSONObject

@CapacitorPlugin(
  name = "Vin",
  permissions = [Permission(alias = "camera", strings = [Manifest.permission.CAMERA])],
)
class VinPlugin : Plugin() {
  private val executor = Executors.newSingleThreadExecutor()
  private var camera: VinCameraView? = null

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
        cam.onError = { notifyListeners("error", JSObject().put("code", it.code.value).put("message", it.message)) }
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
      apply(call, view)
      view.isActive = true
      call.resolve()
    }
  }

  @PluginMethod
  fun updateCamera(call: PluginCall) {
    activity.runOnUiThread {
      val view = camera ?: return@runOnUiThread call.reject("The camera is not started", VinError.Code.CAMERA.value)
      apply(call, view)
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
  fun requestCameraPermission(call: PluginCall) {
    if (getPermissionState("camera") == PermissionState.GRANTED) {
      return call.resolve(JSObject().put("granted", true))
    }
    requestPermissionForAlias("camera", call, "cameraPermissionCallback")
  }

  @PermissionCallback
  private fun cameraPermissionCallback(call: PluginCall) {
    call.resolve(JSObject().put("granted", getPermissionState("camera") == PermissionState.GRANTED))
  }

  private fun apply(call: PluginCall, view: VinCameraView) {
    call.getBoolean("torch")?.let { view.torch = it }
    call.getBoolean("scansBarcodes")?.let { view.scansBarcodes = it }
    call.getBoolean("scansText")?.let { view.scansText = it }
  }
}
