extends RefCounted
const TOP_SPEED := 300.0 / 3.6
const LIMITS: Array[float] = [65.0, 110.0, 160.0, 210.0, 260.0, 300.0]
const PULL: Array[float] = [10.5, 10.0, 9.0, 8.2, 7.4, 6.5]
var automatic := true
var explicit_direction := false
var reverse_selected := false
var speed_factor := 1.0
var gear := 1
var rpm := 900.0

func choose_gear(speed: float) -> int:
	var kmh := maxf(speed, 0.0) * 3.6 / speed_factor
	for i in range(LIMITS.size()):
		if kmh < LIMITS[i] * 0.88:
			return i + 1
	return 6

func toggle(speed: float) -> void:
	automatic = not automatic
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
	var next := clampi(gear + direction, -1, 6)
	if next == -1 and speed > 0.5:
		next = 0
	if next > 0 and speed < -0.5:
		next = 0
	gear = next

func step(speed: float, dt: float, gas: bool, brake: bool) -> float:
	var v := speed
	if automatic and explicit_direction and reverse_selected:
		gear=-1
		if brake:
			v=move_toward(v,0.0,18.0*dt)
		elif gas:
			v=move_toward(v,-9.0,4.0*dt)
		else:
			v=move_toward(v,0.0,1.0*dt)
	elif automatic:
		if v < -0.15:
			gear = -1
		else:
			gear = choose_gear(v)
		if brake and not gas and v <= 0.05 and not explicit_direction:
			gear = -1
			v = move_toward(v, -9.0, 4.0 * dt)
		elif brake:
			v = move_toward(v, 0.0, 18.0 * dt)
		elif gas and v < -0.05:
			v = move_toward(v, 0.0, 12.0 * dt)
		elif gas:
			var cap := LIMITS[gear - 1] * speed_factor / 3.6
			v = move_toward(v, cap, PULL[gear - 1] * (0.55+0.45*speed_factor) * dt)
		else:
			v = move_toward(v, 0.0, (0.8 + absf(v) * 0.014) * dt)
	else:
		if brake:
			v = move_toward(v, 0.0, 18.0 * dt)
		elif gas and gear == -1:
			v = move_toward(v, -9.0, 4.0 * dt)
		elif gas and gear > 0:
			var cap := LIMITS[gear - 1] * speed_factor / 3.6
			if v < 0.0:
				v = move_toward(v, 0.0, 12.0 * dt)
			elif v <= cap:
				v = move_toward(v, cap, PULL[gear - 1] * (0.55+0.45*speed_factor) * dt)
			else:
				v = move_toward(v, cap, 3.0 * dt)
		else:
			v = move_toward(v, 0.0, (0.8 + absf(v) * 0.014) * dt)
	v = clampf(v, -9.0, TOP_SPEED*speed_factor)
	var target_rpm := 900.0
	if gear > 0:
		target_rpm = 900.0 + 6900.0 * clampf(absf(v) * 3.6 / (LIMITS[gear - 1]*speed_factor), 0.0, 1.0)
	elif gear == -1:
		target_rpm = 900.0 + absf(v) / 9.0 * 4200.0
	elif gas:
		target_rpm = 4000.0
	rpm = lerpf(rpm, target_rpm, minf(dt * 7.0, 1.0))
	return v
