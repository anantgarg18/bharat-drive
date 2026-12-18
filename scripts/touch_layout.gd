extends RefCounted

# Both HUDs draw and hit-test the same rectangles. These values are in
# stretched viewport units, with enough space above for navigation.
static func driving(view: Vector2, large: bool) -> Dictionary:
	var margin := 22.0
	var bottom_inset := margin
	if OS.has_feature("android"):
		var screen := DisplayServer.screen_get_size()
		var safe := DisplayServer.get_display_safe_area()
		if screen.x>0 and screen.y>0 and safe.has_area():
			var side_inset := maxf(float(safe.position.x),float(screen.x-safe.end.x))
			margin += clampf(side_inset*view.x/float(screen.x),0.0,view.x*0.12)
			bottom_inset += clampf(float(screen.y-safe.end.y)*view.y/float(screen.y),0.0,view.y*0.12)
	var gap := 14.0
	var wheel := minf(view.y * (0.44 if large else 0.32), view.x * 0.27)
	var pedal_width := minf(view.x * (0.145 if large else 0.11), 210.0)
	var gas_height := view.y * (0.40 if large else 0.30)
	var brake_height := gas_height * 0.87
	var bottom := view.y - bottom_inset
	var right := view.x - margin
	return {
		"wheel": Rect2(margin, bottom - wheel, wheel, wheel),
		"gas": Rect2(right - pedal_width, bottom - gas_height, pedal_width, gas_height),
		"brake": Rect2(right - pedal_width * 2.0 - gap, bottom - brake_height, pedal_width, brake_height)
	}
