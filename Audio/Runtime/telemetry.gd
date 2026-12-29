## A read-only view of the approved solver, in SI units. Boost in this vehicle
## is a normalized pressure demand, not a physical measurement in bar.
extends RefCounted
const Car=preload("res://physics/vehicle.gd")
var rpm:=0.
var load_ratio:=0.
var throttle:=0.
var boost:=0.
var firing:=0.
var starting:=0.
var wear:=0.
var gear:=0
var speed:=0.
var slipping:=0.
var brake:=0.
var suspension:=0.
var scrape:=0.
var road:=0.
var wet:=0.
var gravel:=0.
var abs_pulse:=0.
var slip_watts:=0.
var drift_angle:=0.

func read(car:Car)->void:
	var motor:=car.power
	rpm=clampf(motor.rpm,0.,30000.)
	load_ratio=clampf(motor.load_ratio,0.,1.36)
	throttle=clampf(motor.throttle,0.,1.)
	boost=clampf(motor.boost,0.,1.25)
	firing=float(motor.running and not motor.cut)
	starting=float(motor.cranking)
	gear=motor.gear
	speed=maxf(0.,car.speed)
	wear=clampf(1.-car.damage.engine,0.,1.)
	scrape=clampf(car.scrape*.055,0.,1.)
	drift_angle=car.drift_angle
	slip_watts=0.
	suspension=0.
	brake=0.
	abs_pulse=0.
	road=0.
	wet=0.
	gravel=0.
	for wheel in car.wheels:
		slip_watts+=wheel.slip_work
		if not wheel.touching:continue
		var pressure:=car.brake*wheel.abs_pressure*wheel.service
		if wheel.axle==1:pressure=maxf(pressure,car.hand)
		brake+=.25*pressure*minf(1.,absf(wheel.spin)*.13)
		abs_pulse+=.25*float(wheel.abs_active)
		road+=.25
		wet+=.25*float(wheel.surface=="wet")
		gravel+=.25*float(wheel.surface=="gravel")
		suspension+=absf(wheel.bump_speed)
	slipping=smoothstep(600.,28000.,slip_watts)
	brake=clampf(brake,0.,1.)*smoothstep(.65,4.1,speed)
