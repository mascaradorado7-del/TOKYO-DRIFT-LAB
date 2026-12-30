## Data-only part. A profile is requested only when installed. Its WAV resources
## use signed PCM16 mono. RPM bands span complete *720 degree* engine cycles.
extends Resource
const SLOTS:=["engine","transmission","turbo","exhaust","tires","brakes","impacts"]

@export_enum("engine","transmission","turbo","exhaust","tires","brakes","impacts") var slot:String
@export var label:String
@export_multiline var source_note:String
@export_range(-60.,6.,.1) var gain_db:=0.
@export_range(.05,.55,.01) var swap_seconds:=.15
@export_range(.5,2.,.01) var color_ratio:=1.
@export var anchors_rpm:=PackedFloat32Array()
@export var loops:Array[AudioStreamWAV]=[]
@export var on_load:Array[AudioStreamWAV]=[]
@export var events:Dictionary={}
@export_group("Tire slip")
@export var skid_loop:AudioStreamWAV
@export_range(-60.,3.,.1) var skid_db:=0.
@export_range(.75,1.25,.01) var skid_pitch:=1.

func _usable(clip:AudioStreamWAV)->bool:
	return clip!=null and clip.format==AudioStreamWAV.FORMAT_16_BITS and not clip.stereo \
		and clip.mix_rate>=8000 and clip.mix_rate<=96000 and clip.data.size()>=8 and clip.data.size()%2==0

func validate(expected:String)->String:
	if slot!=expected or slot not in SLOTS:return "Tipo incompatível"
	if label.is_empty() or source_note.is_empty():return "Falta nome ou procedência"
	if not (gain_db>=-60. and gain_db<=6. and color_ratio>=.5 and color_ratio<=2. and swap_seconds>=.05 and swap_seconds<=.55):
		return "Ganho, timbre ou duração inválida"
	var bands:=slot in ["engine","exhaust"]
	if bands and (anchors_rpm.size()<2 or anchors_rpm.size()!=loops.size()):return "Informe pelo menos duas faixas de RPM"
	if not bands and (not anchors_rpm.is_empty() or loops.size()!=(1 if slot in ["tires","brakes"] else 0)):return "Faixas incompatíveis"
	if not on_load.is_empty() and (not bands or on_load.size()!=loops.size()):return "Camada de carga incompleta"
	for i in anchors_rpm.size():
		var rpm:=anchors_rpm[i]
		if not (rpm>0. and rpm<40000.) or (i>0 and rpm<=anchors_rpm[i-1]):return "RPM fora de ordem"
	for bank in [loops,on_load]:
		for i in bank.size():
			var clip:AudioStreamWAV=bank[i]
			if not _usable(clip):return "Importe como WAV mono PCM16 sem compressão"
			if bands:
				var cycles:=clip.get_length()*anchors_rpm[i]/120.
				if cycles<.99 or absf(cycles-roundf(cycles))>.009:return "Corte a amostra em ciclos completos de 720 graus"
	if slot=="tires":
		if not _usable(skid_loop):return "Derrapagem exige loop PCM16 mono"
		if not (skid_db>=-60. and skid_db<=3. and skid_pitch>=.75 and skid_pitch<=1.25):return "Derrapagem fora da faixa"
	var required:Dictionary={"transmission":["shift"],"turbo":["release"],"impacts":["steel","glass","bump"]}
	for name in required.get(slot,[]):
		if not events.has(name):return "Falta evento "+str(name)
	for value in events.values():
		if not value is AudioStreamWAV or not _usable(value):return "Evento sem PCM16 mono"
	return ""
