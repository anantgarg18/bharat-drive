extends RefCounted
const FREE_LIMITS: Array[int] = [120,180,250,300,400,500]
const TOP_SPEED := 300.0 / 3.6
const LIMITS: Array[float] = [65.0, 110.0, 160.0, 210.0, 260.0, 300.0]
const PULL: Array[float] = [10.5, 10.0, 9.0, 8.2, 7.4, 6.5]
var automatic := true
var explicit_direction := false
var reverse_selected := false
var speed_factor := 1.0
var unlimited_limit := 0.0
var pull_scale := 1.0
var brake_scale := 1.0
var brake_grip := 1.0
var gear := 1
var rpm := 900.0
const REVERSE_HOLD_SECONDS := 0.22
var reverse_hold := 0.0

func effective_ratio() -> float:
	return unlimited_limit/300.0 if unlimited_limit>0.0 else speed_factor

func choose_gear(speed: float) -> int:
	var kmh := maxf(speed, 0.0) * 3.6 / effective_ratio()
	for i in range(LIMITS.size()):
		if kmh < LIMITS[i] * 0.88:
			return i + 1
	return 6

func toggle(speed: float) -> void:
	automatic = not automatic
	reverse_hold = 0.0
	reverse_selected=speed < -0.5
	gear = -1 if speed < -0.5 else choose_gear(speed)

func select_direction(speed: float) -> bool:
	if not automatic or not explicit_direction or absf(speed)>0.5:return false
	reverse_selected=not reverse_selected
	gear=-1 if reverse_selected else 1
	return true

func shift(direction: int, speed: float) -> void:
	if automatic:
		return
	var next := clampi(gear + signi(direction), -1, 6)
	if (next == -1 and speed > 0.25) or (next > 0 and speed < -0.25):
		return
	gear = next

func step(speed: float, dt: float, gas: bool, brake: bool) -> float:
	var v := speed
	var ratio:=effective_ratio()
	var boost:=1.65 if unlimited_limit>0.0 else 1.0
	var speed_ms:=absf(speed)
	# Ordinary service braking is traction-limited at road speeds.
	# Aerodynamic drag contributes increasingly as speed rises.
	var road_braking:=(7.55+5.5*smoothstep(16.0,56.0,speed_ms))*brake_grip
	var service_braking:=road_braking*brake_scale*dt
	if unlimited_limit>0.0:
		service_braking=(24.3 if speed_ms>30.0 else 18.0)*brake_scale*dt
	var directional_braking:=12.0*brake_scale*dt
	var reverse_pull := 4.0 * pull_scale * dt
	var forward_pull := (0.55 + 0.45 * ratio) * pull_scale * dt * boost
	if automatic and explicit_direction and reverse_selected:
		gear=-1
		if brake:
			v=move_toward(v,0.0,service_braking)
		elif gas:
			v=move_toward(v,-9.0,reverse_pull)
		else:
			v=move_toward(v,0.0,1.0*dt)
	elif automatic:
		if brake and not gas and not explicit_direction:
			if v > 0.0:
				reverse_hold = 0.0
				v = move_toward(v, 0.0, service_braking)
			elif v < 0.0 or reverse_hold >= REVERSE_HOLD_SECONDS:
				v = move_toward(v, -9.0, reverse_pull)
			else:
				reverse_hold += dt
		else:
			reverse_hold = 0.0
			if brake:
				v = move_toward(v, 0.0, service_braking)
			elif gas and v < 0.0:
				v = move_toward(v, 0.0, directional_braking)
			elif gas:
				var forward_gear := choose_gear(v)
				var cap := LIMITS[forward_gear - 1] * ratio / 3.6
				v = move_toward(v, cap, PULL[forward_gear - 1] * forward_pull)
			else:
				v = move_toward(v, 0.0, (0.8 + absf(v) * 0.014) * dt)
		reverse_selected = v < 0.0
		gear = -1 if reverse_selected else choose_gear(v)
	else:
		if brake:
			v = move_toward(v, 0.0, service_braking)
		elif gas and gear == -1:
			v = move_toward(v, 0.0, directional_braking) if v > 0.0 else move_toward(v, -9.0, reverse_pull)
		elif gas and gear > 0:
			var cap := LIMITS[gear - 1] * ratio / 3.6
			if v < 0.0:
				v = move_toward(v, 0.0, directional_braking)
			elif v <= cap:
				v = move_toward(v, cap, PULL[gear - 1] * forward_pull)
			else:
				v = move_toward(v, cap, 3.0 * dt)
		else:
			var drag := 0.35 if gear == 0 else 0.8 + absf(v) * 0.014 + 1.0 / maxf(1.0, absf(gear))
			v = move_toward(v, 0.0, drag * dt)
	var top:=TOP_SPEED*ratio
	# A saved cap can be lowered while paused. Rejoin it with bounded braking
	# on resume, even when the new ratio is much shorter.
	if speed>top:
		v=minf(v,move_toward(speed,top,20.0*dt))
	else:
		v=minf(v,top)
	v=maxf(v,-9.0)
	var target_rpm := 900.0
	if gear > 0:
		target_rpm = 900.0 + 6900.0 * clampf(absf(v) * 3.6 / (LIMITS[gear - 1]*ratio), 0.0, 1.0)
	elif gear == -1:
		target_rpm = 900.0 + absf(v) / 9.0 * 4200.0
	elif gas:
		target_rpm = 4000.0
	rpm = lerpf(rpm, target_rpm, minf(dt * 7.0, 1.0))
	return v
