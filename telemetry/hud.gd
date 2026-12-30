## Immediate-mode instruments in logical viewport pixels; same hit boxes for mouse and touch.
extends Control
const Car = preload("res://physics/vehicle.gd")
const Driver = preload("res://controls/driver.gd")
const Plan=preload("res://maps/tokyo/plan.gd")
const Account=preload("res://economy/account.gd")
const View = preload("res://controls/camera.gd")
const FONT := preload("res://ui/InterVariable.ttf")
const INK := Color("0d1022")
const PANEL := Color("0a1023db")
const GRAY := Color("a6b4be")
const PAPER := Color("f8fafb")
const ACCENT := Color("ed376b")
const MINT := Color("5cf6e8")
const EDGE := Color("27344b")
const MUTED := Color("52616d")
const HAZARD := Color("ffc274")
const CATEGORIES:=["Gráficos","Áudio","Controles","Interface","Câmera","Multiplayer","Acessibilidade","Privacidade"]
var app
var page:=""
var previous:=""
var index:=0
var chosen:=""
var category:=0
var amount:=1000
var items:=[]
var preview:=""
var alpha:=1.
var custom:={}
var editing:=""
var drag_id:=-1
var transition:=0.
var large:=false
var minimal:=false
var fade:=0.
var _slider:=Rect2()
var _map_rect:=Rect2()
var regular: FontVariation
var bold: FontVariation
var heavy: FontVariation
var italic: FontVariation
var car: Car
var driver: Driver
var camera: View

var telemetry:=false
var full_help := false
var detail := false
const QUALITY_NAMES:=["Baixo","Médio","Alto","Suave"]
const SMOOTH:=3
var quality:=2:
	set(value):quality=clampi(value,0,QUALITY_NAMES.size()-1)
var budget:int:
	get:return 0 if quality==SMOOTH else quality
var destruction := 2
var sound := true
var cutaway := false
var opened := false
var selection := 0
var message := ""
var message_time := 0.0
var flash := 0.0
var physics_time := 0.0
var _refresh := 0.0
var _styles := {}
var _margin := 32.0

func _font(weight: int, slanted := false) -> FontVariation:
	var font := FontVariation.new()
	font.base_font = FONT
	font.variation_opentype = {0x77676874:weight}
	if slanted:
		font.variation_transform = Transform2D(Vector2(1,0),Vector2(-.16,1),Vector2.ZERO)
	return font

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	regular = _font(485)
	bold = _font(675)
	heavy = _font(815)
	italic = _font(860,true)

func notice(text: String) -> void:
	message = text
	message_time = 2.0
	queue_redraw()

func _process(dt: float) -> void:
	_refresh += dt
	message_time=maxf(0.,message_time-dt)
	if not driver.in_menu:
		flash = maxf(0,flash-dt)
	if _refresh >= (0.05 if driver.touch else 0.033):
		_refresh = 0
		transition=minf(1.,transition+dt*7.)
		if is_instance_valid(car):physics_time = lerpf(physics_time,car.tick_us/1000.0,.2)
		queue_redraw()

func txt(x: float, y: float, value: String, pt: int, color := PAPER, font: Font=null, align := 0) -> void:
	if not font:
		font = regular
	if align:
		x -= font.get_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,-1,pt).x*align*.5
	draw_string(font,Vector2(roundf(x),roundf(y)),value,HORIZONTAL_ALIGNMENT_LEFT,-1,pt,color)

func rect(x: float,y: float,w: float,h: float,c: Color,r := 0) -> void:
	if w<=0 or h<=0:
		return
	var box := Rect2(x,y,w,h)
	if r==0:
		draw_rect(box,c)
		return
	var key: int = c.to_rgba32()*100+r
	if not _styles.has(key):
		var style := StyleBoxFlat.new()
		style.bg_color = c
		style.set_corner_radius_all(r)
		style.corner_detail = 6
		_styles[key] = style
	draw_style_box(_styles[key],box)

func hit(id: String,x: float,y: float,w: float,h: float) -> void:
	driver.regions[id] = Rect2(x,y,w,h)

func _bar(x: float,y: float,w: float,h: float,value: float,c: Color) -> void:
	rect(x,y,w,h,EDGE)
	rect(x,y,w*clampf(value,0,1),h,c)

func _tag(x: float,y: float,value: String,bright := false) -> float:
	var w := maxf(24,bold.get_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,-1,14).x+14)
	rect(x,y,w,24,ACCENT if bright else Color("36434d"),4)
	txt(x+w*.5,y+17,value,14,PAPER,bold,1)
	return w

func _draw()->void:
	if not app or not driver or not app.clock:return
	driver.regions.clear()
	items.clear()
	_margin=36 if driver.touch else 28
	if page=="editor":
		_street()
		_editor()
	elif page!="":
		_overlay()
	elif visible:
		_street()
	if message_time>0:
		var w:=bold.get_string_size(message,HORIZONTAL_ALIGNMENT_LEFT,-1,17).x+40
		var y:float=123 if page=="" else size.y-62
		rect(size.x*.5-w*.5,y,w,40,INK,8)
		txt(size.x*.5,y+26,message,17,PAPER,bold,1)

func _street()->void:
	var pad:=driver.pad
	var walking:=driver.walking
	var here:Vector3=app.location()
	var id:=Plan.sector(here)
	var x:=_margin
	var b:=size.y-31
	if not minimal:
		if OS.is_debug_build():
			var view:=get_viewport()
			var calls:=view.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME)
			var objects:=view.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_OBJECTS_IN_FRAME)
			rect(x,2,319,22,PANEL,6)
			txt(x+159,18,"%d FPS    %d draws    %d visíveis"%[Engine.get_frames_per_second(),calls,objects],15,MINT,bold,1)
		rect(x,26,319,77,PANEL,12)
		rect(x+14,41,42,45,ACCENT,7)
		txt(x+35,72,"0%d"%(id+1),22,PAPER,heavy,1)
		txt(x+71,56,Plan.DISTRICTS[id],18,PAPER,bold)
		txt(x+71,84,app.clock.time_label()+"    /    "+app.clock.NAMES[app.clock.state],15,MINT,bold)
		hit("phone",x,26,319,77)
		if app.online:
			rect(size.x*.5-137,29,274,37,PANEL,10)
			txt(size.x*.5,53,"●    "+app.network_label(),16,MINT,bold,1)
			if app.online.client.contacts.get("voice",false):
				_button("voice_hold",size.x*.5-68,74,136,56,"No ar" if app.online.voice.speaking else ("Falar" if driver.touch else "U    Falar"),app.online.voice.speaking)
		if not app.route.is_empty():_mini_map(x,115)
		if app.account.work!="":
			var y:=317 if not app.route.is_empty() else 114
			rect(x,y,319,56,PANEL,9)
			txt(x+15,y+23,Account.JOBS[app.account.work][0],15,MINT,bold)
			txt(x+15,y+45,app.task_label(),14,PAPER)
		if app.event_points>0:
			rect(size.x*.5-168,125,336,52,PANEL,8)
			txt(size.x*.5,160,"DRIFT    /    %d pts"%app.event_points,23,MINT,heavy,1)
	var context:String=app.prompt()
	if walking:
		var start:=size.x-_margin-306
		rect(start,26,306,77,PANEL,12)
		txt(start+15,57,Account.money(app.account.balance),20,MINT,heavy)
		txt(start+15,83,"UID  %06d"%app.account.uid,14,GRAY,bold)
		_button("phone",start+138,35,97,58,"Celular",false,16)
		_button("menu",start+241,35,57,58,"≡",false,27)
		if driver.touch:
			if not app._passenger:
				_analog(x+18,b-274)
				_button("vehicle",size.x-x-200,b-86,200,86,"Veículo",false,19)
				if not app.walker.avatar.seated:
					_button("jump",size.x-x-128,b-233,128,124,"Saltar",true,21)
		elif not minimal:
			rect(x,b-81,415,81,PANEL,11)
			txt(x+17,b-50,"LS   Andar / correr     B   Saltar     RS   Olhar" if pad else "WASD   Mover     Shift   Correr     Espaço   Saltar",16,PAPER,bold)
			txt(x+17,b-21,"L3   Celular    X   Veículo" if pad else "N   Celular     G   Veículo     Tab   Ajustes",15,GRAY)
	else:
		if flash>0:rect(0,0,size.x,size.y,Color(1,.21,.07,.48*flash))
		if telemetry:_telemetry(size.x-_margin-318,114 if driver.touch else 29)
		if driver.touch:_mobile()
		else:
			_cluster(size.x-_margin-426,size.y-185)
			if not minimal:_guidance(_margin,size.y-140)
		var fuel:float=app.parts.fuel*.01
		var xx:float=size.x*.5-158 if driver.touch else size.x-_margin-426
		var yy:float=115. if driver.touch else size.y-231
		rect(xx,yy,316 if driver.touch else 426,40,PANEL,8)
		txt(xx+13,yy+26,"%.2f L"%fuel,16,HAZARD if fuel<6 else MINT,bold)
		txt(xx+111,yy+26,"Motor  %d%%"%roundi(car.damage.engine*100),15,PAPER,bold)
		txt(xx+238,yy+26,"AUTO" if driver.automatic else "6 MT",15,GRAY,bold)
		if app.parts.indicator:txt(xx+194,yy+26,"‹" if app.parts.indicator<0 else "›",26,HAZARD,heavy)
		if car.power.health<=.08:_alert("MOTOR AVARIADO   /   CHAME O GUINCHO")
		elif not car.power.running and not car.power.cranking:_alert("MOTOR DESLIGADO   /   IGNIÇÃO")
		elif cutaway:_alert("INSPEÇÃO MECÂNICA")
		elif opened:_alert("PAINÉIS ABERTOS")
	if context!="":
		var prompt:=("" if driver.touch else ("A    " if pad else "F    "))+context
		var w:=maxf(240.,bold.get_string_size(prompt,HORIZONTAL_ALIGNMENT_LEFT,-1,18).x+68)
		_button("use",(size.x-w)*.5,b-(176 if driver.touch else 132),w,66,prompt,true,18)

func _alert(label: String) -> void:
	var y := size.y-(222 if driver.touch else 69)
	var w := bold.get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,15).x+32
	rect(size.x*.5-w*.5,y,w,33,INK,6)
	txt(size.x*.5,y+22,label,15,HAZARD,bold,1)

func _guidance(x: float,y: float) -> void:
	var pad := driver.pad
	var driving := car.power.gear!=0 or driver.automatic
	rect(x,y,383,108,PANEL,10)
	txt(x+17,y+25,("COMANDOS" if driving else "SAÍDA EM 1ª")+"    /    "+("GAMEPAD" if pad else "TECLADO"),13,GRAY,bold)
	var a := x+17
	if driving:
		a += _tag(a,y+35,"LB" if pad else "Shift")+7
		txt(a,y+52,"Embreagem",14)
		a += 94
		a += _tag(a,y+35,"X / A" if pad else "Q / E")+7
		txt(a,y+52,"Trocar marcha",14)
	elif driver.assist:
		a += _tag(a,y+35,"A" if pad else "E",true)+7
		txt(a,y+52,"Engatar",14)
		a+=75
		a += _tag(a,y+35,"RT" if pad else "W")+7
		txt(a,y+52,"Acelerar",14)
	else:
		a += _tag(a,y+35,"LB" if pad else "Shift",true)+6
		txt(a,y+52,"+",16,GRAY,bold)
		a+=17
		a += _tag(a,y+35,"A" if pad else "E",true)+8
		txt(a,y+52,"Engatar",14)
		a += 75
		a += _tag(a,y+35,"RT" if pad else "W")+7
		txt(a,y+52,"Solte "+("LB" if pad else "Shift")+" e acelere",14)
	a = x+17
	a += _tag(a,y+70,"Start" if pad else "Tab")+7
	txt(a,y+87,"Ajustes",14)
	a += 97
	a += _tag(a,y+70,"RB" if pad else "C")+7
	txt(a,y+87,"Câmera",14)
	a += 66
	a += _tag(a,y+70,"↑" if pad else "T")+7
	txt(a,y+87,"Dados",14)
	hit("menu",x,y+65,143,43)
	hit("camera",x+143,y+65,122,43)
	hit("telemetry",x+265,y+65,118,43)

func _gear() -> String:
	return "R" if car.power.gear<0 else ("N" if car.power.gear==0 else str(car.power.gear))

func _tach(x: float,y: float,w: float,h: float) -> void:
	var lit := car.power.rpm / 8000.0
	for i in 48:
		var filled := i/48.0<lit
		var col := (ACCENT if i>=39 else PAPER) if filled else (Color("793828") if i>=42 else EDGE)
		rect(x+i*w/48,y,w/48-2,h,col)

func _cluster(x: float,y: float) -> void:
	rect(x,y,426,153,PANEL,11)
	_tach(x+20,y+19,388,13)
	for i in 9:
		txt(x+23+i*47.7,y+50,str(i),12,ACCENT if i>=7 else GRAY,bold,1)
	txt(x+18,y+124,"%03d"%roundi(car.speed*3.6),75,PAPER,heavy)
	txt(x+183,y+123,"km/h",16,GRAY,bold)
	rect(x+244,y+63,1,69,EDGE)
	txt(x+264,y+86,"%d"%roundi(car.power.rpm),23,PAPER,bold)
	txt(x+264,y+109,"RPM",13,GRAY,bold)
	txt(x+264,y+132,"%d Nm"%roundi(car.power.torque),15,MINT,bold)
	rect(x+344,y+61,62,74,ACCENT,8)
	txt(x+375,y+115,_gear(),49,PAPER,heavy,1)

func _telemetry(x: float,y: float) -> void:
	rect(x,y,318,403,PANEL,10)
	draw_circle(Vector2(x+22,y+24),4.2,MINT)
	txt(x+35,y+29,"TELEMETRIA",15,PAPER,heavy)
	txt(x+151,y+29,"2 / 2" if detail else "1 / 2",14,GRAY,bold)
	txt(x+299,y+29,"%d FPS"%Engine.get_frames_per_second(),14,GRAY,bold,2)
	rect(x+16,y+46,286,1,EDGE)
	hit("detail",x,y,318,403)
	if detail:
		_power_data(x,y)
		return
	txt(x+18,y+70,"RODA",12,GRAY,bold)
	for item in [[117,"mm"],[177,"μ"],[236,"α °"],[300,"N"]]:
		txt(x+item[0],y+70,item[1],13,GRAY,bold,2)
	for i in 4:
		var w := car.wheels[i]
		var row := y+97.0+i*31
		txt(x+18,row,["DE","DD","TE","TD"][i],15,PAPER,bold)
		_bar(x+51,row-9,30,6,w.compression/Car.S.TRAVEL,ACCENT)
		txt(x+117,row,"%d"%roundi(w.compression*1000),15,PAPER,regular,2)
		txt(x+177,row,"%.2f"%(w.friction/maxf(1.0,w.vertical)),15,MINT if w.touching else GRAY,regular,2)
		txt(x+236,row,"%+.1f"%rad_to_deg(w.alpha),15,HAZARD if w.utilization>.88 else PAPER,regular,2)
		txt(x+300,row,"%d"%roundi(w.vertical),15,PAPER,regular,2)
	rect(x+16,y+205,286,1,EDGE)
	var front := car.wheels[0].vertical + car.wheels[1].vertical
	var rear := car.wheels[2].vertical + car.wheels[3].vertical
	var share := front/maxf(1,front+rear)
	txt(x+18,y+230,"CARGA   D / T",12,GRAY,bold)
	txt(x+300,y+230,"%d%%    /    %d%%"%[roundi(100*share),roundi(100*rear/maxf(1,front+rear))],15,PAPER,bold,2)
	_bar(x+18,y+240,282,5,share,ACCENT)
	txt(x+18,y+271,"Deriva   %+.1f°"%rad_to_deg(car.drift_angle),14,PAPER,bold)
	txt(x+300,y+271,"Turbo   %d%%"%roundi(100*car.power.boost),14,PAPER,bold,2)
	var status := [car.damage.engine,car.damage.body,car.damage.suspension.min(),car.damage.glass]
	for i in 4:
		var val: float = status[i]
		var xx := x+18+(i%2)*147
		var yy := y+300+(i>>1)*25
		txt(xx,yy,["Motor","Carroceria","Suspensão","Vidro"][i],14,GRAY)
		txt(xx+134,yy,"%d%%"%roundi(val*100),14,MINT if val>=.99 else HAZARD,bold,2)
	rect(x+16,y+339,286,1,EDGE)
	var active := car.wheels.any(func(w):return w.abs_active)
	txt(x+18,y+364,"ABS "+("ATIVO" if active else ("ON" if car.abs_enabled else "OFF")),13,ACCENT if active else GRAY,bold)
	txt(x+300,y+364,"Embreagem "+("assistida" if driver.assist else "manual"),13,GRAY,bold,2)
	txt(x+18,y+387,"Física  %.2f ms"%(Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS)*1000),13,GRAY)
	txt(x+300,y+387,"Veículo  %.2f ms"%physics_time,13,GRAY,regular,2)


func _power_data(x: float,y: float) -> void:
	txt(x+18,y+70,"RODA",12,GRAY,bold)
	for item in [[125,"κ %"],[179,"Uso %"],[241,"Toe °"],[299,"Vida %"]]:
		txt(x+item[0],y+70,item[1],12,GRAY,bold,2)
	for i in 4:
		var w := car.wheels[i]
		var row := y+97.0+i*31
		txt(x+18,row,["DE","DD","TE","TD"][i],15,PAPER,bold)
		txt(x+125,row,"%+.1f"%(100*w.slip),14,HAZARD if absf(w.slip)>.15 else PAPER,regular,2)
		txt(x+179,row,"%d"%roundi(100*w.utilization),15,HAZARD if w.utilization>.90 else MINT,bold,2)
		txt(x+241,row,"%+.1f"%rad_to_deg(w.toe),15,GRAY if absf(w.toe)<.001 else HAZARD,regular,2)
		txt(x+299,row,"%d"%roundi(100*w.condition),15,MINT if w.condition>.99 else HAZARD,bold,2)
	rect(x+16,y+205,286,1,EDGE)
	var values := [car.pedal,car.brake,car.clutch,car.hand]
	for j in 4:
		var xx := x+18+(j%2)*147
		var yy := y+230+(j>>1)*37
		txt(xx,yy,["Acelerador","Freio","Embreagem","Freio de mão"][j],13,GRAY)
		txt(xx+133,yy,"%d%%"%roundi(100*values[j]),13,PAPER,bold,2)
		_bar(xx,yy+7,133,5,values[j],ACCENT)
	txt(x+18,y+308,"Torque na embreagem",14,GRAY)
	txt(x+299,y+308,"%d Nm"%roundi(car.power.clutch_torque),15,PAPER,bold,2)
	txt(x+18,y+333,"Radiador",14,GRAY)
	txt(x+299,y+333,"%d%%"%roundi(100*car.damage.radiator),15,MINT if car.damage.radiator>.99 else HAZARD,bold,2)
	txt(x+18,y+358,"Impacto mais recente",14,GRAY)
	txt(x+299,y+358,"%.1f kJ"%(car.damage.last_impact/1000),15,PAPER,bold,2)
	txt(x+18,y+386,"Toque no painel para voltar" if driver.touch else ("R3   /   Voltar" if driver.pad else "Y   /   Voltar à suspensão"),13,GRAY,bold)

func _button(id: String,x: float,y: float,w: float,h: float,label: String,accent := false,pt := 18) -> void:
	if driver.touch and custom.has(id):
		var v:Vector4=custom[id]
		x=clampf(v.x*size.x,0,size.x-w*v.z)
		y=clampf(v.y*size.y,0,size.y-h*v.z)
		w*=v.z
		h*=v.z
	var down := driver.pressure(id)>0
	var col:=PAPER if down else (ACCENT if accent else PANEL)
	if page=="editor" and id==editing:col=MINT
	if driver.touch:col.a*=custom[id].w if custom.has(id) else .83
	rect(x,y,w,h,col,11)
	pt=mini(pt,int(pt*(w-9)/maxf(1.,bold.get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,pt).x)))
	txt(x+w*.5,y+h*.5+pt*.36,label,pt,INK if down or (page=="editor" and id==editing) else PAPER,bold,1)
	hit(id,x,y,w,h)

func _analog(x:float,y:float)->void:
	var width:=258.
	var opacity:=.86
	if custom.has("stick"):
		var v:Vector4=custom.stick
		width*=v.z
		opacity=v.w
		x=clampf(v.x*size.x,0,size.x-width)
		y=clampf(v.y*size.y,0,size.y-width)
	hit("stick",x,y,width,width)
	var stick:=driver.stick
	stick.layout(driver.regions.stick)
	var c:=stick.center
	var r:=stick.radius
	var u:=stick.thumb
	var a:=u.length()
	var active:=a>Driver.FootStick.DEAD
	var hot:=a>Driver.FootStick.WALK_EDGE
	var color:=ACCENT if hot else MINT
	if page=="editor" and editing=="stick":active=true
	draw_circle(c,r,Color(INK,.51*opacity),true,-1.,true)
	draw_arc(c,r-1.,0.,TAU,96,Color(color if active else PAPER,.45*opacity),2.,true)
	draw_arc(c,r*.65,0.,TAU,72,Color(PAPER,.15*opacity),1.5,true)
	for i in 32:
		var dir:=Vector2.UP.rotated(i*TAU/32.)
		var major:=i%8==0
		draw_line(c+dir*r*(.832 if major else .887),c+dir*r*.933,Color(PAPER,(.82 if major else .34)*opacity),3. if major else 1.7,true)
	if active:
		draw_arc(c,r-3.,u.angle()-.43,u.angle()+.43,24,Color(color,opacity),5.,true)
		draw_line(c,c+u*r,Color(color,opacity*.55),4.,true)
	var tip:=c+u*r*.82
	draw_circle(tip,r*.342,Color(INK,.72*opacity),true,-1.,true)
	draw_circle(tip,r*.313,Color(color if active else PAPER,opacity*(.9 if active else .48)),true,-1.,true)
	draw_arc(tip,r*.311,0.,TAU,64,Color(PAPER,.86*opacity),2.,true)
	draw_circle(tip,r*.068,Color(INK,.6*opacity),true,-1.,true)

func _mobile() -> void:
	var x := size.x-_margin
	var b := size.y-31
	var a := size.x*.5-179
	rect(a,23,358,88,PANEL,12)
	_tach(a+17,37,326,9)
	txt(a+16,96,"%03d"%roundi(car.speed*3.6),47,PAPER,heavy)
	txt(a+114,94,"km/h",14,GRAY)
	txt(a+270,74,"%d RPM"%roundi(car.power.rpm),16,PAPER,bold,2)
	txt(a+270,96,"%d Nm"%roundi(car.power.torque),15,MINT,regular,2)
	rect(a+288,53,53,48,ACCENT,6)
	txt(a+314,89,_gear(),32,PAPER,heavy,1)
	_button("menu",x-344,25,118,66,"Menu")
	_button("camera",x-216,25,111,66,"Câmera")
	_button("telemetry",x-95,25,95,66,"Dados")
	_button("left",_margin,b-130,136,130,"‹",false,65)
	_button("right",_margin+148,b-130,136,130,"›",false,65)
	if not driver.automatic:_button("clutch",_margin,b-224,168,82,"Embreagem")
	_button("hand",_margin+180,b-224,104,82,"Mão")
	_button("down",x-364,b-103,94,103,"−",false,42)
	_button("up",x-364,b-217,94,103,"+",false,42)
	_button("brake",x-258,b-154,112,154,"Freio")
	_button("gas",x-134,b-217,134,217,"Acelerar",true,20)
	_button("vehicle",size.x*.5-147,b-66,139,66,"Sair")
	_button("phone",_margin+328,26,114,67,"Celular")
	_button("left_signal",_margin,b-292,136,59,"◁")
	_button("right_signal",_margin+148,b-292,136,59,"▷")
	_button("ignition",size.x*.5+8,b-66,139,66,"Ignição")
	if car.power.gear==0 and not driver.automatic:
		txt(size.x*.5,b-93,"Toque em + para engatar" if driver.assist else "Embreagem e + para engatar",19,PAPER,bold,1)

func show_page(value:String)->void:
	page=value
	selection=0
	index=0
	transition=0.
	driver.clear_inputs()
	driver.in_menu=page!=""
	driver.regions.clear()
	queue_redraw()

func _choice(id:String,x:float,y:float,w:float,text:String,sub:="",hot:=false,h:=53.)->void:
	var active:bool=items.size()==selection
	items.append(id)
	rect(x,y,w,h,ACCENT if hot else (Color("385271") if active else Color("23324be0")),9)
	if active:rect(x+2,y+9,3,h-18,MINT,2)
	txt(x+16,y+h*.5+6,text,17,PAPER,bold)
	if not sub.is_empty():txt(x+w-15,y+h*.5+5,sub,15,PAPER if hot else MINT,bold,2)
	hit(id,x,y,w,h)

func _mini_map(x:float,y:float)->void:
	rect(x,y,319,190,PANEL,10)
	var here:Vector3=app.location()
	var label:String=app.destination_label()
	txt(x+14,y+26,label,16,MINT,bold)
	var box:=Rect2(x+12,y+41,295,137)
	_map(box,here,.76)
	var d:float=app.distance_left()
	txt(x+301,y+26,"%d m"%roundi(d),15,PAPER,bold,2)

func _map(r:Rect2,centre:Vector3,ratio:float)->void:
	var c:=r.get_center()-Vector2(centre.x,centre.z)*ratio
	var plan:Plan=app.city.plan
	draw_rect(r,Color("111c30"))
	for e in plan.edges:
		var a:Vector3=plan.nodes[int(e[0])]
		var b:Vector3=plan.nodes[int(e[1])]
		var p:=c+Vector2(a.x,a.z)*ratio
		var q:=c+Vector2(b.x,b.z)*ratio
		if p.x>r.end.x or p.y>r.end.y or q.x<r.position.x or q.y<r.position.y:continue
		draw_line(p.clamp(r.position,r.end),q.clamp(r.position,r.end),Color("45506b"),4.)
	for i in range(1,app.route.size()):
		var a:Vector3=app.route[i-1]
		var b:Vector3=app.route[i]
		var p:=c+Vector2(a.x,a.z)*ratio
		var q:=c+Vector2(b.x,b.z)*ratio
		if maxf(p.x,q.x)<r.position.x or minf(p.x,q.x)>r.end.x or maxf(p.y,q.y)<r.position.y or minf(p.y,q.y)>r.end.y:continue
		draw_line(p.clamp(r.position,r.end),q.clamp(r.position,r.end),MINT,4.)
	for k in plan.addresses:
		var a:Dictionary=plan.addresses[k]
		var p:=c+Vector2(a.x,a.z)*ratio
		if r.has_point(p):
			draw_circle(p,7 if app.destination==k else 4,ACCENT if app.destination==k else (HAZARD if a.kind=="fuel" else GRAY))
			if page=="gps":hit("pin:"+k,p.x-10,p.y-10,21,21)
	var user:Vector3=app.location()
	var u:=c+Vector2(user.x,user.z)*ratio
	draw_circle(u,8,PAPER)
	draw_circle(u,5,Color("027daa"))

func _overlay()->void:
	var x:=size.x*.5-482.
	var y:=size.y*.5-324.+19.*(1.-transition)
	var phone:=page in ["phone","jobs","balance","assets"]
	var wide:=page in ["gps","settings","help"]
	if not wide:x=size.x-541.
	var w:=964. if wide else 502.
	var height:float=648.
	if not wide and page not in ["parts","balance","wardrobe","clothes","assets","vehicle","repairs","fuel"]:
		height=minf(648.,184.+app.guide.options().size()*62.+app.guide.description().count("\n")*25.)
		y+=(648.-height)*.38
	rect(x,y,w,height,Color("090f21ec"),23)
	rect(x+26,y+20,40,4,MINT,2)
	txt(x+26,y+60,app.guide.title(),26,PAPER,heavy)
	txt(x+26,y+89,Account.money(app.account.balance)+"     /     "+app.clock.time_label()+"     /     "+app.clock.NAMES[app.clock.state],15,GRAY,bold)
	if page not in ["create","disconnected","joining"]:
		rect(x+w-69,y+22,45,45,EDGE,11)
		txt(x+w-47,y+53,"×",28,PAPER,bold,1)
		hit("close",x+w-74,y+18,53,54)
	if page=="gps":
		_map(Rect2(x+25,y+119,491,491),Vector3.ZERO,.479)
		var d:Dictionary=app.city.plan.addresses
		var keys:=d.keys()
		var slice:=index*7
		for j in range(slice,mini(slice+7,keys.size())):
			var p:Dictionary=d[keys[j]]
			_choice("pin:"+p.id,x+534,y+113+(j-slice)*51,408,p.label,"%d m"%int(p.pos.distance_to(app.location())),p.id==app.destination,45)
		_choice("prior",x+534,y+478,194,"‹  Anterior")
		_choice("more",x+736,y+478,206,"Próxima  ›")
		_choice("taxi",x+534,y+539,408,"Solicitar táxi",app.fare_label(),true)
		txt(x+534,y+620,app.destination_label(),16,MINT,bold)
	elif page=="settings":
		for i in CATEGORIES.size():
			_choice("category:"+str(i),x+24,y+116+i*63,271,CATEGORIES[i],"",i==category)
		var opts:Array=app.guide.settings(category)
		for i in opts.size():
			var row:Array=opts[i]
			_choice(row[0],x+326,y+116+i*63,610,row[1],row[2])
		if category==1:
			_slider=Rect2(x+347,y+294,563,56)
			rect(_slider.position.x,_slider.position.y+24,563,6,EDGE,3)
			rect(_slider.position.x,_slider.position.y+24,563*app.volume,6,MINT,3)
			draw_circle(_slider.position+Vector2(563*app.volume,27),13,PAPER)
			hit("volume",_slider.position.x,_slider.position.y,563,56)
	elif page=="help":
		var list:=[
			["Andar / Correr / Saltar","WASD / Shift / Espaço","Analógico E / B para saltar"],
			["Câmera / Órbita","C / Arraste","RB / Analógico D"],
			["Interagir / Veículo","F / G","A / X a pé • → / ← no carro"],
			["Celular / Ajustes","N / Tab","L3 / Start"],
			["Acelerar / Frear","W / S","RT / LT"],
			["Embreagem / Mão","Shift / Espaço","LB / B"],
			["Marchas / Ignição","Q e E / I","X e A / Y"],
			["Automático / Assistir","J / M","Ajustes / ↓"],
			["Setas / ABS","Z e X / B","Ajustes"],
			["Telemetria / Página","T / Y","↑ / R3"]]
		for i in list.size():
			for k in 3:txt(x+29+k*294,y+133+i*42,list[i][k],17,MINT if k==0 else PAPER,bold)
		txt(x+29,y+567,"Câmbio manual • segure Shift e engate E. Acelere soltando Shift. Para ré, use Q a partir de N.",17)
		_choice("close",x+28,y+583,235,"Voltar")
	else:
		var rows:Array=app.guide.options()
		var count:=rows.size()
		index=clampi(index,0,maxi(0,(count-1)/7))
		var start:=index*7
		var body:String=app.guide.description()
		var top:=y+119
		for line in body.split("\n",false):
			txt(x+26,top+13,line,16,GRAY)
			top+=26
		var spacing:=minf(62,(y+627-top-(54 if count>7 else 0))/maxf(1,mini(count,7)))
		for i in range(start,mini(count,start+7)):
			var row:Array=rows[i]
			_choice(row[0],x+24,top+(i-start)*spacing,454,row[1],row[2] if row.size()>2 else "",row.size()>3 and row[3],spacing-7)
		if count>7:
			_choice("prior",x+24,y+576,218,"‹ Anterior","",false,47)
			_choice("more",x+248,y+576,230,"Próxima ›","",false,47)

func begin_edit()->void:
	driver.touch=true
	editing=""
	drag_id=-2
	show_page("editor")

func _editor()->void:
	var x:=size.x*.5-360
	var y:=size.y*.46
	rect(x,y,720,114,INK,14)
	txt(x+20,y+33,"Arraste um comando e ajuste o tamanho ou a opacidade.",17,PAPER,bold)
	for j in 4:
		_choice(["edit_size","edit_alpha","edit_clear","edit_save"][j],x+14+j*174,y+47,164,["Tamanho","Opacidade","Restaurar","Salvar"][j],"",j==3)

func edit_press(id:String,finger:int,pos:Vector2)->bool:
	if page=="settings" and id=="volume":
		app.volume=clampf((pos.x-_slider.position.x)/_slider.size.x,0.,1.)
		app.apply_audio()
		return true
	if page!="editor" or id.begins_with("edit_"):return false
	if not id.is_empty() and driver.regions.has(id):
		editing=id
		drag_id=finger
		var v:Vector2=driver.regions[id].position/size
		if not custom.has(id):custom[id]=Vector4(v.x,v.y,1.,.83)
	return true

func edit_move(id:String,finger:int,pos:Vector2,delta:Vector2)->bool:
	if page=="settings" and id=="volume":return edit_press(id,finger,pos)
	if page!="editor":return false
	if finger==drag_id and custom.has(editing):
		var v:Vector4=custom[editing]
		v.x=clampf(v.x+delta.x/size.x,0.,.94)
		v.y=clampf(v.y+delta.y/size.y,0.,.93)
		custom[editing]=v
		queue_redraw()
	return true

func edit_action(id:String)->void:
	match id:
		"edit_save":app._page("")
		"edit_clear":
			custom.clear()
			editing=""
		_:
			if not custom.has(editing):return
			var v:Vector4=custom[editing]
			if id=="edit_size":v.z=.68 if v.z>=1.4 else v.z+.12
			else:v.w=.28 if v.w>=.98 else minf(1.,v.w+.14)
			custom[editing]=v
