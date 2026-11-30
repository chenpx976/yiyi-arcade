class_name ShakeDetector
extends RefCounted

var armed := false
var quiet_time := 0.0
var cooldown := 0.0
var window := 0.0
var pulses := 0
var was_high := false
var last_gyro := Vector3.ZERO

func reset() -> void:
	armed = false
	quiet_time = 0
	cooldown = 0.8
	window = 0
	pulses = 0
	was_high = false
	last_gyro = Vector3.ZERO

func sample(acceleration: Vector3, gyro: Vector3, delta: float) -> bool:
	cooldown = maxf(0, cooldown - delta)
	window = maxf(0, window - delta)
	# Acceleration magnitude ignores gravity direction during ordinary rotation.
	var force := absf(acceleration.length() - 9.81) if acceleration.length() > 0.1 else 0.0
	var spin := gyro.length()
	var quiet := force < 2.5 and spin < 0.8
	if not armed:
		quiet_time = quiet_time + delta if quiet else 0.0
		if quiet_time >= 0.4 and cooldown <= 0:
			armed = true
		return false
	if window <= 0:
		pulses = 0
		last_gyro = Vector3.ZERO
	var high := force > 7.0 or spin > 4.0
	var reversed := spin > 4.0 and last_gyro.length() > 4.0 and gyro.normalized().dot(last_gyro.normalized()) < -0.5
	if high and (not was_high or reversed):
		pulses += 1
		window = 0.65
		last_gyro = gyro
	was_high = high
	if pulses >= 2:
		reset()
		return true
	return false
