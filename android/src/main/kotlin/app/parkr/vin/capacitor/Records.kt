package app.parkr.vin.capacitor

import android.graphics.Color
import android.graphics.RectF
import app.parkr.vin.VinOverlayStyle
import org.json.JSONObject

private fun JSONObject.float(key: String): Float? = if (has(key) && !isNull(key)) getDouble(key).toFloat() else null

internal fun rect(json: JSONObject): RectF {
  val x = json.float("x") ?: 0f
  val y = json.float("y") ?: 0f
  return RectF(x, y, x + (json.float("width") ?: 0f), y + (json.float("height") ?: 0f))
}

internal fun color(value: String?): Int? {
  if (value == null || !value.startsWith("#")) return null
  val hex = value.substring(1)
  return when (hex.length) {
    6 -> Color.parseColor(value)
    8 -> hex.toLongOrNull(16)?.let { rgba -> ((rgba and 0xFF) shl 24 or (rgba ushr 8)).toInt() }
    else -> null
  }
}

internal fun overlayStyle(json: JSONObject): VinOverlayStyle {
  val defaults = VinOverlayStyle()
  fun text(key: String) = if (json.has(key) && !json.isNull(key)) json.getString(key) else null
  return VinOverlayStyle(
    boxColor = color(text("boxColor")) ?: defaults.boxColor,
    boxBorderWidth = json.float("boxBorderWidth") ?: defaults.boxBorderWidth,
    boxCornerRadius = json.float("boxCornerRadius") ?: defaults.boxCornerRadius,
    labelBackgroundColor = color(text("labelBackgroundColor")),
    labelTextColor = color(text("labelTextColor")) ?: defaults.labelTextColor,
    labelFontSize = json.float("labelFontSize") ?: defaults.labelFontSize,
    showLabel = if (json.has("showLabel") && !json.isNull("showLabel")) json.getBoolean("showLabel") else defaults.showLabel,
  )
}
