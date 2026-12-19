extends RefCounted

const RISE_SECONDS:=6.0
const HOLD_SECONDS:=30.0
const FADE_SECONDS:=9.0

var remaining:=0.0
var intensity:=0.0
var visual_step:=0.0

func start() -> void:
	remaining=RISE_SECONDS+HOLD_SECONDS

func stop() -> void:
	remaining=0.0

func active() -> bool:
	return remaining>0.0 or intensity>0.0

func advance(delta: float) -> bool:
	if delta<=0.0 or not is_finite(delta):return false
	var rising:=minf(remaining,delta)
	remaining=maxf(0.0,remaining-delta)
	intensity=move_toward(intensity,1.0,rising/RISE_SECONDS)
	if delta>rising:
		intensity=move_toward(intensity,0.0,(delta-rising)/FADE_SECONDS)
	var next:=snappedf(intensity,1.0/24.0)
	if next==visual_step:return false
	visual_step=next
	return true
