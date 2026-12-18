extends RefCounted

enum Lamp { RED, AMBER, GREEN }
const PERIOD := 40.0

# The source records where signals exist. Timing and approach grouping are
# illustrative, shared across the map, and deterministic for offline play.
static func lamp(axis: int, seconds: float) -> Lamp:
	var phase := fposmod(seconds + 20.0*float(axis), PERIOD)
	if phase<16.0:return Lamp.GREEN
	if phase<18.0:return Lamp.AMBER
	return Lamp.RED

static func approach_axis(direction: Vector2) -> int:
	return 0 if absf(direction.y)>=absf(direction.x) else 1

static func stop_remaining(length: float,progress: float,vehicle_length: float=0.0) -> float:
	var stop_line := length-minf(maxf(5.0,vehicle_length*0.5+2.5),length*0.4)
	return stop_line-progress
