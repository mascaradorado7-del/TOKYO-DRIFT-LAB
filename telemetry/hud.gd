## Immediate-mode instruments in logical viewport pixels; same hit boxes for mouse and touch.
extends Control
const Car = preload("res://physics/vehicle.gd")
const Driver = preload("res://controls/driver.gd")
const Lab = preload("res://maps/test_lab/lab.gd")
const View = preload("res://controls/camera.gd")
const FONT := preload("res://ui/InterVariable.ttf")
const INK := Color("151d24")
const PANEL := Color("111a21f5")
const GRAY := Color("a6b4be")
const PAPER := Color("f8fafb")
const ACCENT := Color("ff562f")
const MINT := Color("83e6c8")
const EDGE := Color("344049")
const MUTED := Color("52616d")
const HAZARD := Color("ffc274")
const MENU_ITEMS := ["assist","abs","quality","damage","panels","cutaway","telemetry","mute","repair","help","resume"]
var regular: FontVariation
var bold: FontVariation
var heavy: FontVariation
var italic: FontVariation
var car: Car
var driver: Driver
var camera: View
var station := 0
var telemetry := not OS.has_feature("mobile")
var full_help := false
var detail := false
var quality := 2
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
	if not driver.in_menu:
		message_time = maxf(0,message_time-dt)
		flash = maxf(0,flash-dt)
	if _refresh >= (0.05 if driver.touch else 0.033):
		_refresh = 0
		physics_time = lerpf(physics_time,car.tick_us/1000.0,.2)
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

func _draw() -> void:
	if not is_instance_valid(driver) or not is_instance_valid(car):
		return
	driver.regions.clear()
	_margin = 32 if not driver.touch else 42
	if driver.in_menu:
		_menu()
		return
	if flash>0:
		rect(0,0,size.x,size.y,Color(1,.21,.07,.48*flash))
	_logo(_margin,30)
	if telemetry:
		_telemetry(size.x-_margin-318,114 if driver.touch else 29)
	if driver.touch:
		_mobile()
	else:
		_cluster(size.x-_margin-426,size.y-185)
		_guidance(_margin,size.y-140)
	if message_time>0:
		var w := bold.get_string_size(message,HORIZONTAL_ALIGNMENT_LEFT,-1,17).x+40
		var y := 124 if driver.touch else 40
		rect(size.x*.5-w*.5,y,w,40,PANEL,8)
		txt(size.x*.5,y+26,message,17,PAPER,bold,1)
	if car.power.health<=.08:
		_alert("MOTOR AVARIADO   /   REPARAR NO MENU")
	elif not car.power.running and not car.power.cranking:
		_alert("MOTOR DESLIGADO   /   "+("IGNIÇÃO" if driver.touch else ("Y" if driver.pad else "I")))
	elif cutaway:
		_alert("INSPEÇÃO MECÂNICA")
	elif opened:
		_alert("PAINÉIS ABERTOS")

func _alert(label: String) -> void:
	var y := size.y-(222 if driver.touch else 69)
	var w := bold.get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,15).x+32
	rect(size.x*.5-w*.5,y,w,33,INK,6)
	txt(size.x*.5,y+22,label,15,HAZARD,bold,1)

func _logo(x: float,y: float) -> void:
	# Offset chevrons and italic wordmark.
	for i in 3:
		var a := x+13*i
		draw_colored_polygon(PackedVector2Array([Vector2(a,y+31),Vector2(a+11,y+2),Vector2(a+20,y+2),Vector2(a+9,y+31)]),ACCENT)
	txt(x+51,y+31,"TOKYO",39,INK,italic)
	rect(x+206,y+5,1,26,Color("85939e"))
	txt(x+223,y+25,"DRIFT LAB",19,INK,heavy)
	txt(x,y+64,"SILVIA  S15   /   SPEC-R    •    1999",15,MUTED,bold)
	var label: String = Lab.STATIONS[station][0]
	var w := 85+bold.get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,17).x
	rect(x,y+83,w,39,PANEL,7)
	rect(x+10,y+90,32,25,ACCENT,4)
	txt(x+26,y+108,"%02d"%(station+1),15,PAPER,heavy,1)
	txt(x+54,y+109,label,17,PAPER,bold)
	txt(x+w-18,y+108,"⌄",19,GRAY,bold,1)
	hit("menu",x,y+79,w,49)

func _guidance(x: float,y: float) -> void:
	var pad := driver.pad
	var driving := car.power.gear!=0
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
	txt(a,y+87,"Laboratório",14)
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
	var down := driver.pressure(id)>0
	rect(x,y,w,h,PAPER if down else (ACCENT if accent else PANEL),11)
	txt(x+w*.5,y+h*.5+pt*.36,label,pt,INK if down else PAPER,bold,1)
	hit(id,x,y,w,h)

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
	_button("clutch",_margin,b-224,168,82,"Embreagem")
	_button("hand",_margin+180,b-224,104,82,"Mão")
	_button("down",x-364,b-103,94,103,"−",false,42)
	_button("up",x-364,b-217,94,103,"+",false,42)
	_button("brake",x-258,b-154,112,154,"Freio")
	_button("gas",x-134,b-217,134,217,"Acelerar",true,20)
	_button("reset",size.x*.5-147,b-66,139,66,"Reposição")
	_button("ignition",size.x*.5+8,b-66,139,66,"Ignição")
	if car.power.gear==0:
		txt(size.x*.5,b-93,"Toque em + para engatar" if driver.assist else "Embreagem e + para engatar",19,INK,bold,1)

func menu_options() -> Array:
	if full_help:
		return ["back"]
	var items := []
	for i in 9:
		items.append("station"+str(i))
	items.append_array(MENU_ITEMS)
	return items

func _menu() -> void:
	rect(0,0,size.x,size.y,Color("0b151db8"))
	var left := (size.x-1064)*.5
	var top := (size.y-708)*.5
	rect(left,top,1064,708,PANEL,16)
	rect(left+34,top+29,7,33,ACCENT,2)
	txt(left+57,top+56,"TOKYO   /   LABORATÓRIO",29,PAPER,heavy)
	txt(left+1028,top+51,"ETAPA  01     •     S15 SPEC-R",15,GRAY,bold,2)
	rect(left+34,top+86,996,1,EDGE)
	if full_help:
		_help(left,top)
		return
	txt(left+34,top+123,"PISTAS DE TESTE",15,GRAY,heavy)
	txt(left+583,top+123,"CONFIGURAÇÃO",15,GRAY,heavy)
	var labels := ["Embreagem","ABS","Gráficos","Destruição","Abrir painéis","Vista mecânica","Telemetria","Som"]
	var values := ["Assistida" if driver.assist else "Manual","Ligado" if car.abs_enabled else "Desligado",
		["Leve","Médio","Alto"][quality],["Mecânica","Deformação","Completa"][destruction],
		"Sim" if opened else "Não","Sim" if cutaway else "Não","Visível" if telemetry else "Oculta","Ligado" if sound else "Mudo"]
	for i in 9:
		var x := left+33
		var y := top+141+i*52
		var selected := station==i
		rect(x,y,506,46,ACCENT if selection==i else EDGE,6)
		txt(x+14,y+30,"0%d"%(i+1),16,MINT if selected and selection!=i else PAPER,heavy)
		txt(x+61,y+30,Lab.STATIONS[i][0],17,PAPER,bold)
		txt(x+490,y+29,Lab.STATIONS[i][3],14,PAPER if selection==i else GRAY,regular,2)
		hit("station"+str(i),x,y,506,46)
	for i in 8:
		var x := left+582
		var y := top+141+i*52
		rect(x,y,447,46,ACCENT if selection==9+i else EDGE,6)
		txt(x+17,y+30,labels[i],16,PAPER,bold)
		txt(x+428,y+30,values[i],16,PAPER if selection==9+i else MINT,bold,2)
		hit(MENU_ITEMS[i],x,y,447,46)
	_menu_button("repair",left+582,top+557,447,"Reparar e reiniciar",selection==17)
	_menu_button("help",left+34,top+630,218,"Controles",selection==18)
	txt(left+277,top+661,"Mudar de pista preserva os danos.",15,GRAY)
	_menu_button("resume",left+799,top+630,230,"Voltar à pista",selection==19)

func _menu_button(id: String,x: float,y: float,w: float,label: String,selected: bool) -> void:
	rect(x,y,w,49,ACCENT if selected else Color("485965"),6)
	txt(x+w*.5,y+31,label,17,PAPER,bold,1)
	hit(id,x,y,w,49)

func _help(x: float,y: float) -> void:
	var rows := [
		["Direção","A / D   ou   ← / →","Analógico esquerdo"],
		["Acelerador  /  freio","W / S   ou   ↑ / ↓","RT / LT"],
		["Embreagem  /  freio de mão","Shift  /  Espaço","LB  /  B"],
		["Marcha acima  /  abaixo","E  /  Q","A  /  X"],
		["Ignição  /  reposição","I  /  R","Y  /  Back"],
		["Câmera  /  telemetria  /  página","C  /  T  /  Y","RB  /  Direcional ↑  /  R3"],
		["Embreagem assistida  /  ABS","M  /  B","Direcional ↓  /  Menu"],
		["Painéis  /  vista mecânica","H  /  V","Direcional →  /  ←"],
		["Reparar  /  pistas","F  /  1 – 9","Menu"],
		["Laboratório  /  toque  /  som","Tab  /  K  /  P","Start  /  —  /  Menu"]]
	for i in 3:
		txt(x+38+343*i,y+132,["FUNÇÃO","TECLADO","GAMEPAD"][i],15,MINT,bold)
	for i in rows.size():
		for j in 3:
			txt(x+38+343*j,y+171+35*i,rows[i][j],17,PAPER,regular)
	txt(x+38,y+540,"Saída manual: segure a embreagem, engate a 1ª e acelere enquanto solta o pedal. Para ré, reduza a partir de N.",16,GRAY)
	txt(x+38,y+572,"Arraste para orbitar e use a roda do mouse para aproximar. No toque, deslize o dedo nos pedais para dosar.",16,GRAY)
	_menu_button("back",x+34,y+626,216,"Voltar",true)
