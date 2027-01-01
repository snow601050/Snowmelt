extends Node3D
const MAPS=[preload("res://assets/map0.glb"),preload("res://assets/map1.glb"),preload("res://assets/map2.glb")]
const TITLES=["汽水码头","落日跳岛","星夜灯塔"]
const CUBES=[[[0,6],[-5,19],[1,25],[0,31],[5,42],[0,48]],[[0,8],[5,23],[-2,28],[2,39],[-5,54],[2,57],[0,64]],[[1,8],[-5,20],[2,25],[-2,33],[5,45],[-2,51],[2,60],[-5,71],[2,77],[0,83]]]
const STARS=[[[-5,14],[3.4,25],[5,39]],[[5,19.5],[-5,47.5],[4.6,62]],[[-5,17],[5,42],[-5,67.5]]]
const ROLLERS=[[],[33,60],[29,55,81]]
const CRABS=[[28],[10,39,56],[8,34,49,59,76]]
const COST=18
const POP=preload("res://assets/pop.wav")
const ICE=preload("res://assets/frost.wav")
const SPLASH=preload("res://assets/splash.wav")
const SLUSH=preload("res://assets/slush.wav")
const SAVE="user://ice_postcard.cfg"
@onready var player:CharacterBody3D=$Player
@onready var doll:Node3D=$Player/Frost
@onready var cam:Camera3D=$Camera
@onready var hud=$Overlay/HUD
var levels
var level=0
var state="title"
var routes
var course:Node3D
var board
var player_shadow
var markers=[]
var gems=[]
var medals=[]
var traps=[]
var crabs=[]
var bridges=[]
var roster=[]
var test_mode=false
var sprint=false
var race_line=preload("res://relay.gd").new()
var splits=0.0
var record=0.0
var crown
var lamps=[]
var winning_time=0.0
var trial_best=false
var unlocked_crown=false
var credits=false
var medals_count=0
var snow=100.0
var clock=0.0
var elapsed=0.0
var shaded=false
var yaw=0.0
var pitch=.49
var looking=false
var jumps=0.0
var grace=0.0
var cooldown=0.0
var dash=0.0
var impulse=Vector3.ZERO
var shield=0.0
var bounce=0.0
var rolling=0.0
var step=0.0
var ttl=0.0
var tip=""
var active=-1
var checkpt={}
var retries=0
var best=[0,0,0]
var times=[0.0,0.0,0.0]
var passport=false
var seals=[false,false,false]
var earned=false
var stamps=[0,0,0]
var stars=0
var unlocked=0
var sound_on=true
var music=AudioStreamPlayer.new()
var shape=CapsuleShape3D.new()
var collider=CollisionShape3D.new()
var sea:MeshInstance3D
var new_record=false
var request_time=0.0

func close_game():
	if not is_inside_tree():return
	music.stop()
	for n in get_children():
		if n is AudioStreamPlayer:n.stop()
	await get_tree().create_timer(.14).timeout
	get_tree().quit()

func _exit_tree():
	music.stop()
	music.stream=null

func has_crown():
	return stamps[0]==7 and stamps[1]==7 and stamps[2]==7

func _ready():
	get_tree().auto_accept_quit=false
	levels=JSON.parse_string(FileAccess.get_file_as_string("res://assets/routes.json"))
	var cfg=ConfigFile.new()
	if cfg.load(SAVE)==OK:
		for i in range(3):
			seals[i]=cfg.get_value("coast",str(i),false)==true
			best[i]=int(cfg.get_value("snow",str(i),0))
			stamps[i]=int(cfg.get_value("stars",str(i),0))
			times[i]=float(cfg.get_value("seconds",str(i),0.0))
		unlocked=clampi(int(cfg.get_value("game","unlocked",0)),0,2)
		record=float(cfg.get_value("game","relay",0.0))
		sound_on=cfg.get_value("game","audio",true)
		race_line.shown=cfg.get_value("game","ghost",true)
		race_line.load_best(cfg.get_value("relay","tracks",[]),record)
	add_child(music)
	music.stream=preload("res://assets/theme.wav")
	music.stream.loop_mode=AudioStreamWAV.LOOP_FORWARD
	music.stream.loop_end=music.stream.get_length()*music.stream.mix_rate
	music.volume_db=-14
	if sound_on:music.play()
	shape.radius=.46
	collider.shape=shape
	player.add_child(collider)
	player_shadow=oval(player,Vector3.ZERO,Vector3(1.30,.019,1.18),"294069")
	player_shadow.transparency=.65
	player_shadow.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sea=MeshInstance3D.new()
	var plane=PlaneMesh.new()
	plane.size=Vector2(440,440)
	plane.subdivide_width=115
	plane.subdivide_depth=115
	sea.mesh=plane
	var water=ShaderMaterial.new()
	water.shader=preload("res://water.gdshader")
	sea.material_override=water
	add_child(sea)
	sea.position=Vector3(0,-1.54,-40)
	crown=Node3D.new()
	$Player/Frost/Pom.add_child(crown)
	crown.position.y=.08
	cylinder(crown,Vector3.ZERO,.24,.091,"ffbb29")
	for i in range(7):
		var a=i*TAU/7
		var tip_pos=Vector3(.225*cos(a),.13,.225*sin(a))
		var point=cylinder(crown,tip_pos,.105,.21,"ffcf46")
		point.mesh.top_radius=.014
		oval(crown,tip_pos+Vector3.UP*.097,Vector3.ONE*.078,"fff3aa")
	start(unlocked,true)

func save_game():
	if test_mode:return
	var cfg=ConfigFile.new()
	for i in range(3):
		cfg.set_value("coast",str(i),seals[i])
		cfg.set_value("snow",str(i),best[i])
		cfg.set_value("seconds",str(i),times[i])
		cfg.set_value("stars",str(i),stamps[i])
	cfg.set_value("game","unlocked",unlocked)
	cfg.set_value("game","audio",sound_on)
	cfg.set_value("game","relay",record)
	cfg.set_value("game","ghost",race_line.shown)
	if race_line.champion.size()==3:cfg.set_value("relay","tracks",race_line.champion)
	if cfg.save(SAVE)!=OK:message("存档写入失败，请检查磁盘")

func world():
	var env=Environment.new()
	env.background_mode=Environment.BG_SKY
	var sky=Sky.new()
	var sky_mat=ProceduralSkyMaterial.new()
	sky_mat.sky_top_color=Color(["1699df","ad548b","102252"][level])
	sky_mat.sky_horizon_color=Color(["c1f3ff","ffca85","7972bd"][level])
	sky_mat.ground_horizon_color=sky_mat.sky_horizon_color
	sky_mat.sky_curve=.26
	sky.sky_material=sky_mat
	env.sky=sky
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color(["d1eaff","ffdfef","c1caff"][level])
	env.ambient_light_energy=[.49,.44,.34][level]
	env.fog_enabled=true
	env.fog_light_color=sky_mat.sky_horizon_color
	env.fog_density=.009
	env.tonemap_mode=Environment.TONE_MAPPER_LINEAR
	env.reflected_light_source=Environment.REFLECTION_SOURCE_DISABLED
	env.tonemap_exposure=.93
	env.tonemap_white=2.3
	cam.environment=env
	$Sun.light_color=Color(["fff0d6","ffb056","a0ccff"][level])
	$Sun.light_energy=[.186,.265,.205][level]
	$Sun.rotation_degrees=Vector3([-48,-26,-41][level],-34,0)
	sea.material_override.set_shader_parameter("deep",Color(["008dac","ac5785","193576"][level]))
	sea.material_override.set_shader_parameter("tint",Color(["48e2dc","ffaf79","389dce"][level]))
	lamps.clear()
	if level==2:
		for spot in [Vector3(-13,11.6,-34),Vector3(13,11.6,-68),Vector3(-13,11.6,-96)]:
			var beam=SpotLight3D.new()
			course.add_child(beam)
			beam.position=spot+Vector3(0,0,1.35)
			beam.spot_range=32
			beam.spot_angle=17
			beam.light_energy=1.8
			beam.light_color=Color("ffdf91")
			lamps.append(beam)
		for row in routes.decks:
			if row[2]<10:continue
			for i in [-1,1]:
				var n=roundi((row[3]-1.4)/3)
				for k in range(n+1):
					var p=Vector3(6.84*i,1.27,-row[1]+(row[3]-1.4)*(.5-float(k)/n))
					var lamp=oval(course,p,Vector3.ONE*.34,"ffdf77")
					lamp.mesh.material.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
					var halo=oval(course,p,Vector3.ONE*.62,"ffad40")
					halo.mesh.material.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
					halo.mesh.material.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
					halo.mesh.material.albedo_color=Color("ffb5343c")
					halo.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				var light=OmniLight3D.new()
				course.add_child(light)
				light.position=Vector3(5*i,3,-row[1])
				light.omni_range=11
				light.light_color=Color("ffc477")
				light.light_energy=.8
		var moon=oval(course,Vector3(0,14,-108),Vector3.ONE*10,"fff5bc")
		moon.mesh.material.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		var rng=RandomNumberGenerator.new()
		rng.seed=115
		for i in range(90):
			var p=Vector3(rng.randf_range(-71,71),rng.randf_range(10,39),-101)
			var star=oval(course,p,Vector3.ONE*rng.randf_range(.09,.34),"fff5bc")
			star.mesh.material=moon.mesh.material

func relay():
	race_line.reset()
	sprint=true
	splits=0
	start(0)

func start(idx,menu=false):
	passport=false
	earned=false
	if menu:
		sprint=false
		splits=0
	crown.visible=has_crown()
	unlocked_crown=false
	winning_time=0
	trial_best=false
	if course:
		remove_child(course)
		course.queue_free()
	course=Node3D.new()
	add_child(course)
	level=idx
	routes=levels[level]
	board=MAPS[level].instantiate()
	course.add_child(board)
	world()
	bridges.clear()
	markers.clear()
	gems.clear()
	medals.clear()
	crabs.clear()
	traps.clear()
	roster.clear()
	for d in routes.decks:
		floor_box(course,Vector3(d[0],-.36,-d[1]),Vector3(d[2],.72,d[3]))
	for g in routes.gates:
		bridges.append(null)
		var guide=Node3D.new()
		course.add_child(guide)
		for j in range(1,8):
			for i in [-1,1]:
				var dash_tile=block(guide,Vector3(g[2]+i*1.58,.04,-g[0]-j*(g[1]-g[0])/8),Vector3(.075,.055,.44),Color("a7ffff"))
				dash_tile.mesh.material.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		markers.append(guide)
	for p in CUBES[level]:gems.append(pickup(p,false))
	for p in STARS[level]:medals.append(pickup(p,true))
	for y in CRABS[level]:crabs.append(crab(y))
	for y in ROLLERS[level]:
		var rod=Node3D.new()
		course.add_child(rod)
		rod.position=Vector3(0,.38,-y)
		for k in range(22):
			var bar=cylinder(rod,Vector3((k-10.5)*.58,0,0),.255,.59,"ff453c" if k%2 else "fff0cc")
			bar.rotation.z=PI*.5
		for s in [-1,1]:
			oval(rod,Vector3(6.4*s,0,0),Vector3.ONE*.77,"bb3638")
		for k in range(7):
			for s in [-1,1]:
				var arrow=block(course,Vector3((k-3)*1.82+s*.24,.035,2-y),Vector3(.65,.035,.23),Color("ff5629"))
				arrow.rotation.y=-s*.59
		traps.append(rod)
	state="title" if menu else "ready"
	checkpt={}
	elapsed=0
	retries=0
	stars=0
	medals_count=0
	snow=100
	clock=0
	new_record=false
	spawn(Vector3(0,.03,0))
	race_line.prepare(self)

func spawn(p):
	player.position=p
	player.velocity=Vector3.ZERO
	doll.rotation=Vector3.ZERO
	doll.visible=true
	jumps=0
	request_time=0.0
	grace=0
	dash=0
	cooldown=0
	bounce=0
	shield=0
	step=0
	ttl=0
	active=-1
	shaded=false
	rolling=0
	yaw=0
	pitch=.49
	pose(0,0)
	follow(0,true)
	hud.queue_redraw()

func checkpoint(i):
	if sprint:return
	var gap=routes.gates[i]
	var mask=[]
	for item in gems+medals:mask.append(item.visible)
	var old=[]
	for b in bridges:old.append(b!=null)
	checkpt={"index":i,"p":Vector3(gap[2],.04,-gap[1]-1.7),"mask":mask,"old":old,"snow":maxf(snow,65.0),"stars":stars}
	message("已过复活点   ·   失误后按回车继续")

func retry():
	if sprint:
		relay()
		return
	if checkpt.is_empty():
		start(level)
		return
	for i in range(bridges.size()):
		if bridges[i] and not checkpt.old[i]:
			bridges[i].queue_free()
			bridges[i]=null
			markers[i].show()
	var all=gems+medals
	for i in range(all.size()):all[i].visible=checkpt.mask[i]
	stars=checkpt.stars
	medals_count=count(stars)
	snow=checkpt.snow
	retries+=1
	state="ready"
	spawn(checkpt.p)
	shield=1.6

func count(mask):
	return int(mask&1)+int((mask>>1)&1)+int((mask>>2)&1)

func mesh_obj(parent,pos,mesh,col):
	var obj=MeshInstance3D.new()
	var mat=StandardMaterial3D.new()
	mat.albedo_color=Color(col)
	mat.roughness=.43
	mesh.material=mat
	obj.mesh=mesh
	parent.add_child(obj)
	obj.position=pos
	return obj

func oval(parent,pos,dim,col):
	var m=SphereMesh.new()
	m.radial_segments=16
	m.rings=9
	var obj=mesh_obj(parent,pos,m,col)
	obj.scale=dim
	return obj

func cylinder(parent,pos,r,h,col):
	var m=CylinderMesh.new()
	m.top_radius=r
	m.bottom_radius=r
	m.height=h
	m.radial_segments=24
	return mesh_obj(parent,pos,m,col)

func pickup(p,rare):
	var item=Node3D.new()
	course.add_child(item)
	item.position=Vector3(p[0],1,-p[1])
	if rare:
		var outline=CSGPolygon3D.new()
		var poly=PackedVector2Array()
		for i in range(10):
			poly.append(Vector2.UP.rotated(i*PI/5)*(.73 if i%2==0 else .4))
		outline.polygon=poly
		outline.depth=.19
		outline.position.z=.095
		var gold=StandardMaterial3D.new()
		gold.albedo_color=Color("ffb71d")
		gold.emission_enabled=true
		gold.emission=Color("ffaf12")
		gold.emission_energy_multiplier=.54
		outline.material=gold
		item.add_child(outline)
		for s in [-1,1]:
			for t in [-1,1]:
				oval(item,Vector3(.135*s,0,.108*t),Vector3(.074,.164,.049),"412646")
	else:
		for s in [-1,1]:
			var cone=CylinderMesh.new()
			cone.radial_segments=6
			cone.top_radius=0
			cone.bottom_radius=.39
			cone.height=.54
			var obj=mesh_obj(item,Vector3(0,s*.27,0),cone,"52fbff" if s==1 else "159be9")
			obj.rotation.x=PI if s<0 else 0.0
			obj.mesh.material.emission_enabled=true
			obj.mesh.material.emission=Color("0c8594")
		cylinder(item,Vector3.ZERO,.386,.05,"e0ffff")
	for i in range(3):
		oval(item,Vector3(.52*cos(i*2.09),.69*sin(i*2.09+.48),.48*sin(i*2.09)),Vector3.ONE*.091,"fffcdc")
	return item

func crab(y):
	var body=Node3D.new()
	course.add_child(body)
	body.position=Vector3(0,0,-y)
	oval(body,Vector3(0,.45,0),Vector3(1.47,.81,1.07),"ff4135")
	oval(body,Vector3(0,.34,.18),Vector3(1.14,.57,.87),"ff984f")
	for i in [-1,1]:
		for j in [-1,0,1]:
			var limb=oval(body,Vector3(i*.68,.23,.31*j),Vector3(.71,.19,.19),"cb253e")
			limb.rotation.z=-i*.44
		oval(body,Vector3(i*.31,.83,.214),Vector3(.34,.45,.32),"fff8dc")
		oval(body,Vector3(i*.31,.83,.348),Vector3(.17,.24,.115),"20182d")
		var claw=Node3D.new()
		body.add_child(claw)
		claw.position=Vector3(i*.99,.67,.31)
		for j in [-1,1]:
			var pin=oval(claw,Vector3(j*.145,.13,0),Vector3(.295,.64,.43),"ff4126")
			pin.rotation.z=-j*.36
		roster.append(claw)
	return body
func floor_box(parent:Node3D,pos:Vector3,dimensions:Vector3):
	var body := StaticBody3D.new()
	parent.add_child(body)
	body.position = pos
	var c := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = dimensions
	c.shape = box
	body.add_child(c)

func block(parent:Node3D,pos:Vector3,dimensions:Vector3,color:Color) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = dimensions
	var paint := StandardMaterial3D.new()
	paint.albedo_color = color
	paint.roughness = .35
	b.material = paint
	node.mesh = b
	parent.add_child(node)
	node.position = pos
	return node

func burst(pos:Vector3,col:Color,amount=13):
	for i in range(amount):
		var node=block(course,pos,Vector3.ONE*randf_range(.06,.17),col)
		var v=Vector3(randf_range(-1.4,1.4),randf_range(.2,1.6),randf_range(-1,1))
		var tw=node.create_tween().set_parallel()
		tw.tween_property(node,"position",pos+v,.44).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(node,"scale",Vector3.ZERO,.47)
		tw.chain().tween_callback(node.queue_free)

func _input(e):
	if e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_RIGHT:
		looking=e.pressed
	if e is InputEventMouseMotion and not credits and looking and state in ["ready","run"]:
		yaw-=e.relative.x*.005
		pitch=clampf(pitch+e.relative.y*.003,.27,1.06)
	if e is InputEventMouseButton and e.pressed and e.button_index==MOUSE_BUTTON_LEFT:
		hud.click(e.position)
	if e is InputEventKey and e.pressed and not e.echo:
		action(e.physical_keycode if e.physical_keycode else e.keycode)

func action(k):
	if passport or (k==KEY_B and not credits and state in ["win","title"]):
		if k in [KEY_B,KEY_ENTER,KEY_ESCAPE,KEY_TAB]:
			passport=not passport
			hud.queue_redraw()
		return
	if k==KEY_F1 or credits:
		if k in [KEY_F1,KEY_ESCAPE,KEY_ENTER]:
			credits=not credits
			if credits and state=="run":state="pause"
			hud.queue_redraw()
		return
	if k==KEY_M:
		sound_on=not sound_on
		if sound_on:music.play()
		else:music.stop()
		save_game()
	elif k==KEY_G and sprint and race_line.rival:
		race_line.shown=not race_line.shown
		if not race_line.shown:race_line.rival.hide()
		save_game()
	elif k==KEY_F11:
		get_window().mode=Window.MODE_WINDOWED if get_window().mode==Window.MODE_FULLSCREEN else Window.MODE_FULLSCREEN
	elif state=="title":
		if k==KEY_Q:
			close_game()
		elif k==KEY_T and times[2]>0:
			relay()
		elif k in [KEY_ENTER,KEY_SPACE,KEY_KP_ENTER]:
			start(level)
			sfx(POP)
		elif k in [KEY_LEFT,KEY_A,KEY_RIGHT,KEY_D]:
			var diff=1 if k in [KEY_RIGHT,KEY_D] else -1
			if unlocked>0:start(posmod(level+diff,unlocked+1),true)
			sfx(POP,1.3)
	elif k==KEY_R:
		if sprint:relay()
		else:start(level)
	elif k==KEY_TAB:start(level,true)
	elif k in [KEY_ENTER,KEY_KP_ENTER] and state in ["water","melt","win","pause"]:
		if state=="pause":state="run"
		elif state!="win":retry()
		elif level<2:
			if sprint:splits+=elapsed
			start(level+1)
		else:start(0,true)
	elif k in [KEY_ESCAPE,KEY_P]:
		if state=="pause":state="run"
		elif state=="run":state="pause"
		else:start(level,true)
	elif state in ["ready","run"]:
		match k:
			KEY_SPACE:jumps=.15
			KEY_J:
				if state=="run":
					if player.is_on_floor():make_bridge()
					else:request_time=.62
			KEY_SHIFT,KEY_K:
				if cooldown<=0 and state=="run":
					impulse=steering()
					if impulse.length()<.1:impulse=Vector3.FORWARD.rotated(Vector3.UP,yaw)
					dash=.18
					cooldown=1.5
					sfx(SLUSH,1.65,-12)
			KEY_C:
				yaw=0
				pitch=.49
	hud.queue_redraw()

func _notification(what):
	if what==NOTIFICATION_WM_CLOSE_REQUEST:close_game()
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT:
		looking=false
		if state=="run":
			state="pause"
			hud.queue_redraw()

func steering():
	var axis=Vector3.ZERO
	if Input.is_physical_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):axis.x+=1
	if Input.is_physical_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):axis.x-=1
	if Input.is_physical_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):axis.z-=1
	if Input.is_physical_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):axis.z+=1
	return axis.normalized().rotated(Vector3.UP,yaw)

func message(t):
	tip=t
	ttl=1.42

func make_bridge():
	if active<0 or not player.is_on_floor():
		message("对准白箭头，在黄黑线前按 J")
		return
	if snow<=COST:
		message("雪量不足，走黄色箭头的栈道")
		return
	snow-=COST
	var gap=routes.gates[active]
	player.position.x=clampf(player.position.x,gap[2]-1.38,gap[2]+1.38)
	var length=int(gap[1]-gap[0])
	var bridge=Node3D.new()
	course.add_child(bridge)
	bridge.position=Vector3(gap[2],0,-gap[0])
	bridges[active]=bridge
	markers[active].hide()
	floor_box(bridge,Vector3(0,-.18,-length*.5),Vector3(3.94,.36,length))
	for j in range(length):
		var tile=block(bridge,Vector3(0,-.2,-j-.5),Vector3(3.94,.42,.987),Color("81f4ff" if j%2==0 else "49cdea"))
		for s in [-1,1]:
			block(tile,Vector3(s*1.83,.219,0),Vector3(.112,.045,.99),Color.WHITE)
		tile.scale.y=.02
		tile.create_tween().tween_property(tile,"scale:y",1.0,.13).set_delay(j*.036).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	sfx(ICE,.62)
	burst(player.position+Vector3.UP,Color("bafaff"))
	message("冰桥成形    −18 雪量")
	active=-1

func update_props():
	for beam in lamps:
		beam.rotation=Vector3(-.55,signf(beam.position.x)*1.31+.92*sin(clock*1.34+beam.position.z),0)
	for item in gems:
		item.rotation.y=clock*2
		item.position.y=1+.15*sin(clock*3+item.position.z)
	for item in medals:
		item.position.y=1.31+.18*sin(clock*3.5+item.position.z)
		item.rotation.y=sin(clock*2)*.75
		item.rotation.z=.12*sin(clock*4)
	for c in crabs:
		c.position.x=4.9*sin(clock*(1.24+.21*level)+c.position.z*.34)
		c.position.y=.085*abs(sin(12*clock))
		c.rotation.z=.086*sin(clock*12)
	for claw in roster:claw.rotation.z=sin(clock*6)*.41
	for rod in traps:rod.rotation.x=clock*4.5

func _physics_process(delta):
	if state=="win":
		winning_time+=delta
		if level==2 and winning_time<5.0:
			hud.queue_redraw()
		# At the cold storage door, Frost takes shape again. Keep the race score unchanged.
		var final_mass=snow
		snow=lerpf(final_mass,100.0,smoothstep(.1,.84,winning_time))
		pose(0,0)
		snow=final_mass
		if winning_time>.85:$Player/Frost/Eyes.scale.y=1.0
		var eye=player.position+Vector3(-.71,2.05,6.55)
		var look=player.position+Vector3(-1.67,1.43,0)
		var damp=1.0-exp(-9.5*delta)
		cam.position=cam.position.lerp(eye,damp)
		cam.fov=lerpf(cam.fov,37,damp)
		cam.quaternion=cam.quaternion.slerp(Transform3D(Basis(),cam.position).looking_at(look).basis.get_rotation_quaternion(),damp)
		if winning_time<2.5:
			doll.position.y=.06+.42*absf(sin(winning_time*6))
			doll.rotation.y=sin(winning_time*3)*.32-.24
			$Player/Frost/TwigR.rotation.z=.55+sin(winning_time*9)*.55
			$Player/Frost/TwigL.rotation.z=-.55-sin(winning_time*9)*.55
			for s in [-1,1]:
				if int(winning_time*4)>int((winning_time-delta)*4):burst(player.position+Vector3(3.35*s,2.6+sin(winning_time*5),.8),Color("ffdd4c" if s>0 else "61ecfb"),8)
		else:
			doll.position.y=.04+.016*sin(winning_time*3)
			$Player/Frost/TwigR.rotation.z=.33+.22*sin(winning_time*4)
			doll.rotation.y=-.18+.08*sin(winning_time*1.7)
		return
	if state not in ["ready","run","title"] or credits:return
	clock+=delta
	update_props()
	sea.material_override.set_shader_parameter("t",clock)
	if state=="title":
		doll.rotation.y=.22+.13*sin(clock*1.31)
		pose(delta,0)
		$Player/Frost/TwigR.rotation.z=.48+.47*sin(clock*5)
		follow(delta,false)
		hud.queue_redraw()
		return
	var dir=steering()
	if request_time>0:
		request_time-=delta
		if active>=0 and player.is_on_floor():
			request_time=0
			make_bridge()
	if state=="ready" and (dir.length()>.1 or jumps>0):state="run"
	if state=="run":elapsed+=delta
	ttl=maxf(0,ttl-delta)
	dash=maxf(0,dash-delta)
	cooldown=maxf(0,cooldown-delta)
	shield=maxf(0,shield-delta)
	var grounded=player.is_on_floor()
	grace=.115 if grounded else maxf(0,grace-delta)
	if jumps>0 and grace>0:
		player.velocity.y=8.8
		grace=0
		jumps=0
		sfx(POP,1.13,-6)
		burst(player.position,Color("fafdff"),6)
	jumps=maxf(0,jumps-delta)
	player.velocity.y-=22.8*delta
	var target=dir*(6.65 if snow<=25 else 6.05)
	var acc=delta*(41 if grounded else 26)
	if dash>0:
		target=impulse*14.3
		acc=99
	elif cooldown>1.25:acc=delta*107
	player.velocity.x=move_toward(player.velocity.x,target.x,acc)
	player.velocity.z=move_toward(player.velocity.z,target.z,acc)
	if grounded and player.velocity.y<=0 and player.velocity.z<0:
		for i in range(bridges.size()):
			var gap=routes.gates[i]
			var line=.53-gap[0]
			if bridges[i]==null and absf(player.position.x-gap[2])<2.48 and player.position.z>=line-.03 and player.position.z+player.velocity.z*delta<=line:
				player.velocity.z=0
				dash=0
	player.move_and_slide()
	var pos=player.position
	var p=Vector2(pos.x,-pos.z)
	if not grounded and player.is_on_floor():
		bounce=1
		if state=="run":
			sfx(POP,.64,-14)
			burst(pos,Color("d8faff"),6)
	if dash>0 and Engine.get_physics_frames()%3==0:burst(pos+Vector3.UP*.5,Color("6bfcff"),3)
	active=-1
	for i in range(bridges.size()):
		var gap=routes.gates[i]
		if not bridges[i] and absf(pos.x-gap[2])<2.48 and p.y>gap[0]-4.7 and p.y<gap[0]+.2:active=i
		if p.y>gap[1]+1.5 and player.is_on_floor() and i>checkpt.get("index",-1):checkpoint(i)
	shaded=false
	for spot in routes.shades:
		if p.distance_to(Vector2(spot[0],spot[1]))<2.43 and pos.y>-.2:shaded=true
	if state=="run":
		if not shaded:snow=maxf(0,snow-[4.5,5.0,5.8][level]*delta)
		for item in gems+medals:
			if not item.visible or pos.y<-.19:continue
			var dist=p.distance_to(Vector2(item.position.x,-item.position.z))
			if dist<1.12:
				item.hide()
				var idx=medals.find(item)
				if idx!=-1:
					stars|=1<<idx
					medals_count=count(stars)
					message("捞到海星    %d / 3   ·   雪量 +%d"%[medals_count,roundi(minf(10,100-snow))])
					snow=minf(100,snow+10)
					burst(item.position,Color("ffd657"),20)
					sfx(ICE,1.36,-2)
				else:
					message("冰晶补给    +%d"%roundi(minf(17,100-snow)))
					snow=minf(100,snow+17)
					burst(item.position,Color("69eeff"))
					sfx(ICE,1.86,-6)
		for c in crabs:
			if p.distance_to(Vector2(c.position.x,-c.position.z))<1.32 and pos.y<.98 and shield<=0:
				if dash>0:
					shield=.42
					burst(c.position+Vector3.UP,Color("ffbc6b"))
					message("冲过螃蟹！")
				else:hurt("跳过螃蟹，或用 Shift 冲过去")
		for rod in traps:
			if absf(p.y+rod.position.z)<.53 and pos.y<.66 and shield<=0:hurt("看准红色箭头，空格跳过热管")
		if sprint:race_line.update(self)
		if pos.y<-1.21:finish("water")
		elif snow<=0:finish("melt")
		elif absf(p.x)<1.94 and p.y>=routes.finish and pos.y>=-.1:finish("win")
		elif p.y>routes.finish-.1 and absf(p.x)>=1.94:
			player.position.z=-routes.finish+.12
			message("向中间靠拢，进雪花门")
	if dir.length()>.1:
		doll.rotation.y=lerp_angle(doll.rotation.y,atan2(dir.x,dir.z),1-exp(-16*delta))
	var speed=Vector2(player.velocity.x,player.velocity.z).length()
	if state=="win":
		doll.rotation=Vector3.ZERO
		rolling=0
		pose(0,0)
	else:pose(delta,speed)
	follow(delta,false)
	hud.queue_redraw()

func hurt(hint):
	shield=1.35
	snow=maxf(0,snow-16)
	player.velocity.y=5.6
	bounce=1
	message("−16   "+hint)
	burst(player.position+Vector3.UP,Color("ff744a"))
	sfx(SLUSH,.84,-3)

func pose(dt,speed):
	var base=smoothstep(53,100,snow)
	var mid=smoothstep(25,55,snow)
	var head=clampf(.76+snow*.0096,.76,1)
	var f=.63*base
	var h=f+.73*mid+.56*head
	step+=dt*speed*2.52
	bounce=maxf(0,bounce-dt*5.6)
	var breath=.022*sin(clock*3.2)
	var walk=clampf(speed/6,0,1)
	var wave=sin(step)
	doll.rotation.z=wave*.093*walk
	doll.rotation.x=.11*walk+(.33 if dash>0 else 0.0)
	var squash=1-.14*sin(bounce*PI)+.06*minf(1,absf(player.velocity.y)/8)
	doll.scale=Vector3(1/sqrt(squash),squash,1/sqrt(squash))
	doll.position.y=.018+absf(wave)*.069*walk
	$Player/Frost/Base.position.y=.49*base
	$Player/Frost/Base.scale=Vector3.ONE*maxf(.001,base)
	$Player/Frost/Torso.position.y=f+.405*mid
	$Player/Frost/Torso.scale=Vector3.ONE*maxf(.001,mid)
	for arm in [$Player/Frost/TwigL,$Player/Frost/TwigR]:
		var s=-1 if arm.name=="TwigL" else 1
		arm.position=Vector3(.39*mid*s,f+.424*mid+breath,0)
		arm.scale=Vector3.ONE*maxf(.001,mid)
		arm.rotation.z=s*(.075*sin(clock*3)+(.51 if not player.is_on_floor() and state=="run" else 0))+.26*wave*walk
		arm.rotation.y=wave*.41*walk+s*.15
	for part in [$Player/Frost/Tails,$Player/Frost/Scarf]:
		part.position.y=f+.715*mid+breath
		part.scale=Vector3.ONE*maxf(.001,mid)
	$Player/Frost/Tails.position.x=-.32*mid
	$Player/Frost/Tails.position.z=-.31*mid
	$Player/Frost/Tails.rotation.x=.16*sin(clock*5)+walk*.54
	$Player/Frost/Tails.rotation.y=sin(clock*6)*.17
	for part in [$Player/Frost/Base,$Player/Frost/Torso,$Player/Frost/TwigL,$Player/Frost/TwigR,$Player/Frost/Scarf,$Player/Frost/Tails]:
		part.visible=base>.01 if part.name=="Base" else mid>.01
	rolling=fmod(rolling+dt*speed/(.66*head),TAU) if snow<=25 else 0.0
	var origin=Vector3(0,h+breath,0)
	var parts=[$Player/Frost/Head,$Player/Frost/Eyes,$Player/Frost/Beanie,$Player/Frost/Pom]
	var offsets=[Vector3.ZERO,Vector3(0,.046,.665),Vector3(0,.321,0),Vector3(-.109+.075*wave*walk,.924+breath-.06*bounce,0)]
	for i in range(4):
		parts[i].position=origin+(offsets[i]*head).rotated(Vector3.RIGHT,rolling)
		parts[i].rotation.x=rolling
		parts[i].scale=Vector3.ONE*head
	if fmod(clock,3.75)>3.6:$Player/Frost/Eyes.scale.y*=.08
	shape.radius=.46*head
	shape.height=h+.61*head
	collider.position.y=shape.height*.5
	player_shadow.position.y=.069-player.position.y
	player_shadow.visible=player.position.y>=-.05 and over_deck()
	player_shadow.transparency=.78+clampf(player.position.y,0,2)*.095
	doll.visible=state not in ["water","melt"] and (shield<=0 or int(shield*12)%4!=1)

func over_deck():
	var p=player.position
	for d in routes.decks:
		if absf(p.x-d[0])<=d[2]*.5 and absf(-p.z-d[1])<=d[3]*.5:return true
	for i in range(bridges.size()):
		var gap=routes.gates[i]
		if bridges[i] and absf(p.x-gap[2])<1.98 and gap[0]<=-p.z and -p.z<=gap[1]:return true
	return false

func follow(dt,snap):
	if state=="title":
		cam.fov=39
		cam.position=Vector3(-.35+sin(clock*.45)*.26,2.69,6.12)
		cam.look_at(Vector3(-1.41,1.49,0))
	else:
		cam.fov=lerpf(cam.fov,65 if dash>0 else 58,1 if snap else 1-exp(-9*dt))
		var target=Vector3(player.position.x,1.08+maxf(0,player.position.y)*.38,player.position.z)
		var arm=Vector3(0,sin(pitch),cos(pitch)).rotated(Vector3.UP,yaw)*8.16
		var goal=target+arm
		cam.position=goal if snap else cam.position.lerp(goal,1-exp(-13*dt))
		cam.look_at(target+Vector3(0,0,-1.97).rotated(Vector3.UP,yaw))
	var center=player.position+Vector3.UP*1.48
	for child in board.get_children():
		if child.name.begins_with("Parasol"):
			var spot=routes.shades[int(child.name.substr(7,1))]
			var top=Vector3(spot[0],3.87,-spot[1]-.84)
			child.visible=state!="win" and top.distance_to(Geometry3D.get_closest_point_to_segment(top,center,cam.position))>2.52 and (state!="title" or spot[1]>8)
		elif child.name.begins_with("Flags"):
			child.visible=state not in ["win","title"]
			for z in [-6.5,2-routes.finish,-routes.gates[0][1]-6,-routes.gates[1][1]-6]:
				if minf(cam.position.z,center.z)<z and maxf(cam.position.z,center.z)>z:child.visible=false

func finish(result):
	state=result
	if state=="win":
		for part in board.get_children():
			if part.name.begins_with("Flags") or part.name.begins_with("Parasol"):part.hide()
		for a in gems+medals+crabs+traps:a.hide()
		player.velocity=Vector3.ZERO
		player.position.y=.04
		bounce=0
		dash=0
		if sprint and level==2 and (record==0 or splits+elapsed<record):
			record=splits+elapsed
			trial_best=true
		if sprint:race_line.complete(self)
		doll.rotation.y=0
		shield=0
		new_record=times[level]==0 or elapsed<times[level]
		if new_record:times[level]=elapsed
		best[level]=maxi(best[level],roundi(snow))
		var had_crown=has_crown()
		stamps[level]|=stars
		earned=not seals[level] and stars==7 and retries==0 and bridges.count(null)==bridges.size()
		if earned:seals[level]=true
		unlocked_crown=not had_crown and has_crown()
		crown.visible=has_crown()
		unlocked=maxi(unlocked,mini(2,level+1))
		save_game()
		sfx(ICE,.91)
		for i in [-1,0,1]:burst(player.position+Vector3(i,2,0),Color("ffde46"),23)
	else:
		sfx(SPLASH if state=="water" else SLUSH)
		burst(player.position+Vector3.UP,Color("bfedff"),24)
		doll.hide()

func sfx(stream,rate=1.0,vol=0.0):
	if not sound_on:return
	var sound=AudioStreamPlayer.new()
	add_child(sound)
	sound.stream=stream
	sound.volume_db=vol
	sound.pitch_scale=rate
	sound.finished.connect(sound.queue_free)
	sound.play()

