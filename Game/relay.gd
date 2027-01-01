extends RefCounted
# A best run is three tracks with a common clock. No input playback or physics bodies.
const MODEL=preload("res://assets/frost.glb")
const HZ=12.0
const LIMIT=12*180
var champion=[]
var current=[]
var rival:Node3D
var shown=true
var track=[]
var rival_start=0.0
var rival_time=0.0
var split_diff=0.0
var prev_z=0.0
var prev_x=0.0
var last_stride=0.0
var finish_line=0.0

func load_best(raw,record):
	if not raw is Array or raw.size()!=3:return
	var total=0.0
	for entry in raw:
		if not entry is Dictionary or not entry.has("time") or not entry.has("path"):return
		if typeof(entry.time) not in [TYPE_FLOAT,TYPE_INT] or not is_finite(entry.time) or entry.time<=0:return
		if not entry.path is PackedFloat32Array or entry.path.size()<8 or entry.path.size()>LIMIT*4 or entry.path.size()%4!=0:return
		for v in entry.path:
			if not is_finite(v) or absf(v)>10000:return
		total+=entry.time
	if absf(total-record)<.02:champion=raw

func reset():
	current=[]

func prepare(game):
	rival=null
	track=[]
	split_diff=0
	if not game.sprint:return
	current.append({"time":0.0,"path":PackedFloat32Array([0.0,0.0,0.0,0.0])})
	if champion.size()!=3:return
	var index=game.level
	rival_start=0.0
	for i in range(index):rival_start+=champion[i].time
	rival_time=champion[index].time
	track=champion[index].path
	finish_line=float(game.routes.finish)
	rival=MODEL.instantiate()
	game.course.add_child(rival)
	var mat=StandardMaterial3D.new()
	mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA_DEPTH_PRE_PASS
	mat.albedo_color=Color("7befff88")
	mat.emission_enabled=true
	mat.emission=Color("2b92b3")
	mat.emission_energy_multiplier=.71
	mat.rim_enabled=true
	mat.rim=1
	for part in rival.get_children():
		if part is MeshInstance3D:
			part.material_override=mat
			part.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	rival.hide()
	last_stride=0.0
	prev_x=0.0
	prev_z=0.0

func update(game):
	var live=current.back()
	var p=game.player.position
	if live.path.size()<LIMIT*4 and live.path.size()/4<=game.elapsed*HZ+.00001:
		live.path.append(p.x)
		live.path.append(p.y)
		live.path.append(p.z)
		live.path.append(game.doll.rotation.y)
	if not rival:return
	var time=game.elapsed+game.splits-rival_start
	var tick=clampf(time*HZ,0,track.size()/4-1)
	var i=int(tick)*4
	var j=mini(i+4,track.size()-4)
	var t=tick-floorf(tick)
	var q=Vector3(lerpf(track[i],track[j],t),lerpf(track[i+1],track[j+1],t),lerpf(track[i+2],track[j+2],t))
	if time>=rival_time:q.z=-finish_line
	split_diff=clampf(q.z-p.z,-99,99)
	last_stride+=Vector2(prev_x-q.x,prev_z-q.z).length()*2.52
	prev_z=q.z
	prev_x=q.x
	rival.visible=shown and time>0 and time<rival_time and p.distance_to(q)>1.15 and q.z<p.z+1.1
	if not rival.visible:return
	var swing=sin(last_stride)
	rival.position=q+Vector3.UP*.065*absf(swing)
	rival.rotation=Vector3(.08,lerp_angle(track[i+3],track[j+3],t),swing*.105)
	rival.get_node("TwigL").rotation.z=swing*.29
	rival.get_node("TwigR").rotation.z=swing*.29
	rival.get_node("Tails").rotation.x=.41+.16*sin(time*5)

func complete(game):
	if rival:rival.hide()
	current.back().time=game.elapsed
	if game.trial_best:
		champion=[]
		if current.size()==3:
			for leg in current:
				if leg.time*HZ>=LIMIT:return
			champion=current

