extends SceneTree
var g
var failures=0
var held=[]
func _initialize():call_deferred("run")
func check(ok,label):
	if not ok:failures+=1
	print("PASS " if ok else "FAIL ",label,"  ",g.state," ",g.player.position," snow %.1f"%g.snow," stars ",g.medals_count)
func key(k,down):
	var e=InputEventKey.new()
	e.keycode=k
	e.physical_keycode=k
	e.pressed=down
	Input.parse_input_event(e)
func steer(keys):
	for k in held:
		if not k in keys:key(k,false)
	for k in keys:
		if not k in held:key(k,true)
	held=keys
func frames(n):
	for i in range(n):await physics_frame
func tap(k):
	key(k,true)
	await frames(2)
	key(k,false)
	await frames(2)
func goto(x,z,jump_at=[],build=false):
	var fired=[]
	for step in range(420):
		var pos=g.player.position
		if g.state not in ["run","ready"]:break
		var offset=x-pos.x
		var keys=[]
		if absf(offset)>.38:keys.append(KEY_D if offset>0 else KEY_A)
		if -pos.z<z-.39:keys.append(KEY_W)
		if build and g.active>=0 and g.player.is_on_floor():keys.append(KEY_J)
		for j in jump_at:
			if -pos.z>=j and not j in fired:
				keys.append(KEY_SPACE)
				fired.append(j)
		steer(keys)
		if keys.is_empty():break
		await physics_frame
	steer([])
	await frames(12)
func race(idx,side):
	if not g.sprint:g.start(idx)
	await frames(6)
	if idx==0:
		if side:
			await goto(-5,8)
			await goto(-5,22)
			await goto(3.4,25)
			await goto(5,33,[26.3])
			await goto(5,45)
		else:await goto(0,51,[25.9],true)
	elif idx==1:
		if side:
			await goto(5,26,[7.9,17.1])
			await goto(-5,29)
			await goto(-5,54,[30.9,36.9,45.1])
			await goto(4.6,56)
			await goto(4.6,63,[57.9])
		else:
			await goto(-2,28,[7.9],true)
			await goto(2,65,[30.9,36.9,53.6,58.5],true)
	else:
		if side:
			await goto(-5,23,[6,14.6])
			await goto(5,26)
			await goto(5,48,[27,32,39.6])
			await goto(-5,51)
			await goto(-5,75,[53,57.9,65.1])
			await goto(-2,84,[75.1,79])
		else:
			await goto(2,25,[5.9],true)
			await goto(-2,51,[26.9,32.4,47],true)
			await goto(2,84,[52.9,57.8,74,79],true)
	await goto(0,g.routes.finish+2)
	check(g.state=="win" and (g.medals_count==3 if side else not g.bridges.has(null)),"level %d side=%s"%[idx+1,side])
func run():
	g=load("res://Pier.tscn").instantiate()
	root.add_child(g)
	g.test_mode=true
	g.seals=[false,false,false]
	g.best=[0,0,0]
	g.stamps=[0,0,0]
	g.times=[0.0,0.0,0.0]
	g.record=0
	g.race_line.champion=[]
	g.race_line.shown=true
	g.music.stop()
	g.sound_on=false
	g.unlocked=0
	g.start(0,true)
	await frames(6)
	await tap(KEY_ENTER)
	check(g.state=="ready","start")
	await tap(KEY_F1)
	check(g.credits,"instructions")
	await tap(KEY_F1)
	await goto(-3,3)
	var before=g.snow
	await frames(120)
	check(g.shaded and g.snow==before,"shade")
	await tap(KEY_R)
	await goto(0,18)
	check(g.active==0 and g.state=="run","edge stop")
	await tap(KEY_J)
	check(g.bridges[0]!=null,"bridge")
	await goto(0,23)
	await tap(KEY_SHIFT)
	check(g.cooldown>1,"dash")
	await tap(KEY_P)
	before=g.snow
	await frames(30)
	check(g.state=="pause" and g.snow==before,"pause")
	await tap(KEY_P)
	await goto(10,24)
	await frames(45)
	check(g.state=="water" and not g.checkpt.is_empty(),"fall")
	await tap(KEY_ENTER)
	check(g.state=="ready" and -g.player.position.z>20,"checkpoint")
	await tap(KEY_R)
	await tap(KEY_SPACE)
	await frames(10)
	check(g.player.position.y>.5,"jump")
	await frames(1040)
	check(g.snow<25 and not g.doll.get_node("Torso").visible,"rolling")
	await frames(520)
	check(g.state=="melt","timeout")
	g.start(1)
	await frames(5)
	await goto(-2,8)
	steer([KEY_W])
	await tap(KEY_SPACE)
	await frames(22)
	await tap(KEY_J)
	await frames(26)
	steer([])
	check(g.bridges[0]!=null and g.state=="run","buffer bridge key before landing")
	for idx in range(3):
		await race(idx,false)
		check(not g.seals[idx],"bridge excludes seal")
		await race(idx,true)
		check(g.seals[idx] and g.earned,"perfect coast seal")
	await frames(82)
	var point=g.cam.unproject_position(g.player.position+Vector3.UP*1.4)
	var viewport_size=root.get_visible_rect().size
	check(point.x>viewport_size.x*.56 and point.x<viewport_size.x*.96 and point.y>0 and point.y<viewport_size.y,"ending framing")
	check(g.doll.get_node("Base").scale.x>.99 and g.snow<99,"finish recovery preserves score")
	check(g.unlocked==2 and g.stamps==[7,7,7],"collection")
	await tap(KEY_ENTER)
	check(g.state=="title","return to start")
	await tap(KEY_B)
	check(g.passport,"album opens")
	await tap(KEY_ESCAPE)
	check(not g.passport,"album closes")
	check(g.has_crown() and g.crown.visible,"gold crown")
	await tap(KEY_T)
	check(g.sprint and g.level==0,"time trial")
	for i in range(3):
		await race(i,false)
		await tap(KEY_ENTER)
	check(g.record>25 and g.state=="title","relay complete")
	await tap(KEY_T)
	check(g.race_line.rival!=null and g.race_line.track.size()>40,"best run recorded")
	await goto(0,1)
	await frames(45)
	check(g.race_line.rival.visible and g.race_line.split_diff<0,"ghost position and lead")
	await tap(KEY_G)
	check(not g.race_line.rival.visible,"ghost switch")
	await goto(11,3)
	await frames(45)
	await tap(KEY_ENTER)
	check(g.sprint and g.level==0 and g.state=="ready" and g.splits==0,"relay restart")
	g.free()
	await frames(4)
	print("TOTAL FAILURES ",failures)
	quit(failures)



