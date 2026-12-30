extends SceneTree
const T=preload("res://main.gd")
func _initialize(): run.call_deferred()
func run():
 var app=T.new()
 app.temporary=true
 root.add_child(app)
 app.action("start")
 app.set_physics_process(false)
 app.driver.set_physics_process(false)
 app.camera.set_process(false)
 app.hud.visible=false
 app.hud.quality=2
 app._quality()
 app.city.climate(15.,0.,0.,0.,0.)
 var dest=OS.get_cmdline_user_args()[0]
 DirAccess.make_dir_recursive_absolute(dest)
 var p=Vector3(-2.,.5,-81.)
 app.city.stream(p,true)
 app.camera.fov=37.
 for id in ["interceptor","e30","stingray","s15_v1","reto","s15"]:
  var c=T.Car.new()
  c.position=p
  app.add_child(c)
  var r=T.Rig.new()
  r.skin_id=id
  c.add_child(r)
  var a=T.Equipment.new()
  c.add_child(a)
  a.attach(c,r)
  a.dipped=false
  c.hand=1
  r.pursuing=id=="interceptor"
  for v in [-1.,1.]:
   app.camera.position=p+Vector3(-4,1.25,v*5.)
   app.camera.look_at(p+Vector3.UP*.14)
   for k in 3:
    await process_frame
    await RenderingServer.frame_post_draw
   var path=dest+"/"+id+("f" if v<0 else "r")+".jpg"
   print(path," ",root.get_texture().get_image().save_jpg(path,.94))
  c.queue_free()
  await process_frame
 quit()
