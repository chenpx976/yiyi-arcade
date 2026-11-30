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

# Render textures in physical pixels, after both layout scaling and viewport stretch.
# A shared ceiling bounds allocations on large tablets/desktop windows (RGBA + depth + MSAA).
const MAX_RENDER_EDGE := 4096
const MAX_RENDER_PIXELS := 8388608

static func render_size(item: CanvasItem, logical: Vector2) -> Vector2i:
	var transform := item.get_viewport().get_final_transform() * item.get_global_transform_with_canvas()
	return bounded_render_size(logical * Vector2(transform.x.length(), transform.y.length()))

static func bounded_render_size(pixels: Vector2) -> Vector2i:
	if not pixels.is_finite() or pixels.x <= 0 or pixels.y <= 0:
		return Vector2i(2, 2)
	var factor := minf(1.0, minf(MAX_RENDER_EDGE / maxf(pixels.x, pixels.y), sqrt(MAX_RENDER_PIXELS / (pixels.x * pixels.y))))
	var rounded := pixels.ceil() if factor == 1.0 else (pixels * factor).floor()
	var result := Vector2i(rounded).clamp(Vector2i(2, 2), Vector2i(MAX_RENDER_EDGE, MAX_RENDER_EDGE))
	if result.x * result.y > MAX_RENDER_PIXELS:
		result.y = floori(float(MAX_RENDER_PIXELS) / result.x)
	return result
