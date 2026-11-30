class_name DeviceLayout
extends RefCounted

# Use UIKit-style logical points rather than guessing a device from aspect ratio.
# A Retina iPad full screen and a narrow multitasking window share the same scale.
static func logical_size(pixels: Vector2i, display_scale: float) -> Vector2i:
	var points := Vector2(pixels) / maxf(1.0, display_scale)
	return Vector2i(maxi(1, roundi(points.x)), maxi(1, roundi(points.y)))

static func safe_insets(safe: Rect2i, pixels: Vector2i, logical: Vector2) -> Vector4i:
	if pixels.x <= 0 or pixels.y <= 0 or safe.size.x <= 0 or safe.size.y <= 0:
		return Vector4i.ZERO
	var clipped := safe.intersection(Rect2i(Vector2i.ZERO, pixels))
	if not clipped.has_area():
		return Vector4i.ZERO
	var factor := logical / Vector2(pixels)
	return Vector4i(ceili(clipped.position.x * factor.x - 0.0001), ceili(clipped.position.y * factor.y - 0.0001),
		ceili((pixels.x - clipped.end.x) * factor.x - 0.0001), ceili((pixels.y - clipped.end.y) * factor.y - 0.0001))
