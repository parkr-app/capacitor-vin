import UIKit
import VinKit

private func number(_ value: Any?) -> Double? { (value as? NSNumber)?.doubleValue }

func rect(_ object: [String: Any]) -> CGRect {
  CGRect(x: number(object["x"]) ?? 0, y: number(object["y"]) ?? 0, width: number(object["width"]) ?? 0, height: number(object["height"]) ?? 0)
}

func color(_ value: Any?) -> UIColor? {
  guard var hex = value as? String, hex.hasPrefix("#") else { return nil }
  hex.removeFirst()
  if hex.count == 6 { hex += "FF" }
  guard hex.count == 8, let rgba = UInt32(hex, radix: 16) else { return nil }
  return UIColor(
    red: CGFloat((rgba >> 24) & 0xFF) / 255,
    green: CGFloat((rgba >> 16) & 0xFF) / 255,
    blue: CGFloat((rgba >> 8) & 0xFF) / 255,
    alpha: CGFloat(rgba & 0xFF) / 255
  )
}

func overlayStyle(_ object: [String: Any]) -> VinOverlayStyle {
  var style = VinOverlayStyle()
  func size(_ key: String) -> CGFloat? { number(object[key]).map { CGFloat($0) } }
  style.boxColor = color(object["boxColor"]) ?? style.boxColor
  style.boxBorderWidth = size("boxBorderWidth") ?? style.boxBorderWidth
  style.boxCornerRadius = size("boxCornerRadius") ?? style.boxCornerRadius
  style.labelBackgroundColor = color(object["labelBackgroundColor"])
  style.labelTextColor = color(object["labelTextColor"]) ?? style.labelTextColor
  style.labelFontSize = size("labelFontSize") ?? style.labelFontSize
  style.showLabel = object["showLabel"] as? Bool ?? style.showLabel
  return style
}
