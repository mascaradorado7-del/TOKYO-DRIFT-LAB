## SI. Chassis origin = centre of mass, -Z forward, +X driver's right.
extends RefCounted

const MASS := 1240.0
const G := 9.80665
const LENGTH := 4.445
const WIDTH := 1.695
const HEIGHT := 1.285
const CG := 0.50
const FRONT_SHARE := 0.54
const BASE := 2.525
const FRONT := -BASE * (1.0 - FRONT_SHARE)
const REAR := BASE * FRONT_SHARE
const OFFSET := (FRONT + REAR) * 0.5
const TRACK := [1.47, 1.46]
const RADIUS := 0.31595  # nominal 205/55 R16
const FREE_DROP := 0.29
const TRAVEL := 0.185
const RATES := [31000.0, 26400.0]
const BUMP := [2550.0, 2200.0]
const REBOUND := [3660.0, 3150.0]
const ARB := [10800.0, 7600.0]
const GEARS := [0.0, 3.626, 2.200, 1.541, 1.213, 1.0, 0.767, -3.437]
const FINAL := 3.692
const UNSPRUNG := [37.0, 34.0] # effective moving mass for free extension only
const WHEEL_I := 1.25
const ENGINE_I := 0.235
const RPM := 60.0 / TAU
const LIMIT := 7500.0
const BRAKE_BIAS := 0.67

static func mount(i: int) -> Vector3:
	var axle := i >> 1
	return Vector3((-0.5 if i % 2 == 0 else 0.5) * TRACK[axle], 0, REAR if axle else FRONT)
