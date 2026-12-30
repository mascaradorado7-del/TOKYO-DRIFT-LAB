## Sample after Camera3D has run, in the same interpolated frame as the car.
extends Node
var car
var camera:Camera3D
var trace:FileAccess
var frame:=0
var limit:=0
var box:=AABB(Vector3(-.972,-.5,-2.125),Vector3(1.944,1.315,4.45))

func begin(app,dir:String,frames:int)->void:
	limit=frames
	car=app.car
	camera=app.camera
	process_priority=100
	trace=FileAccess.open(dir+"/framing.csv",FileAccess.WRITE)
	trace.store_line("frame,mode,kph,fov,radius,delta,brake,drift,margin,width,height")
	app.add_child(self)

var last:=0.
func _process(_dt:float)->void:
	var pose:Transform3D=car.get_global_transform_interpolated()
	var dist:=camera.global_position.distance_to(pose.origin)
	var size:=get_viewport().get_visible_rect().size
	var rect:=Rect2(camera.unproject_position(pose*box.get_endpoint(0))/size,Vector2.ZERO)
	for i in range(1,8):
		rect=rect.expand(camera.unproject_position(pose*box.get_endpoint(i))/size)
	# Headless uses a square dummy viewport. Camera KEEP_HEIGHT fixes the
	# vertical projection, so remap X to the same 16:9 capture as the video.
	var horizontal:=size.aspect()/(16./9.)
	rect.position.x=.5+(rect.position.x-.5)*horizontal
	rect.size.x*=horizontal
	var margin:=minf(minf(rect.position.x,rect.position.y),minf(1.-rect.end.x,1.-rect.end.y))
	trace.store_line("%d,%d,%.4f,%.3f,%.5f,%.5f,%.3f,%.3f,%.4f,%.5f,%.5f"%[frame,camera.mode,car.speed*3.6,camera.fov,dist,dist-last if frame else 0.,car.brake,rad_to_deg(car.drift_angle),margin,rect.size.x,rect.size.y])
	last=dist
	frame+=1
	# A real renderer can dispatch one more _process during shutdown.
	if frame>=limit:set_process(false)

func _exit_tree()->void:
	if trace:trace.close()
