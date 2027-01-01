extends "res://verify.gd"
# Drives the three-course route with movement keys, saves viewport captures outside res://.
var captured={}
func capture(label):
	if captured.has(label):return
	captured[label]=true
	await RenderingServer.frame_post_draw
	var e=root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://../"+label+".png"))
	print("SHOT ",label," ",g.state," ",g.player.position," ",e)
func watch():
	if not is_instance_valid(g) or g.state!="run":return
	var z=-g.player.position.z
	if g.level==0 and z>8.8:capture("shore")
	if g.level==0 and z>15.4:capture("crossing")
	if g.level==0 and z>27.7:capture("jump")
	if g.level==1 and z>12.7:capture("sunset")
	if g.level==1 and z>26.7:capture("hotbar")
	if g.level==2 and z>10.5:capture("night")
	if g.level==2 and z>15.7:capture("leap")
func run():
	g=load("res://Pier.tscn").instantiate()
	root.add_child(g)
	g.test_mode=true
	g.music.stop()
	g.best=[0,0,0]
	g.times=[0.,0.,0.]
	g.stamps=[0,0,0]
	g.record=0
	g.unlocked=0
	g.start(0,true)
	physics_frame.connect(watch)
	await frames(16)
	capture("title")
	await frames(4)
	await tap(KEY_F1)
	capture("help")
	await frames(4)
	await tap(KEY_F1)
	await tap(KEY_ENTER)
	await frames(6)
	capture("ready")
	await goto(-5,8)
	await goto(-5,22)
	await goto(3.4,25)
	await goto(5,33,[26.3])
	await goto(5,45)
	await goto(0,56)
	check(g.state=="win","first finish")
	await frames(59)
	capture("win1")
	await tap(KEY_ENTER)
	await goto(-2,28,[7.9],true)
	await goto(2,65,[30.9,36.9,53.6,58.5],true)
	await goto(0,70)
	check(g.state=="win","second finish")
	await frames(65)
	capture("win2")
	await tap(KEY_ENTER)
	await goto(-5,23,[6,14.6])
	await goto(5,26)
	await goto(5,48,[27,32,39.6])
	await goto(-5,51)
	await goto(-5,75,[53,57.9,65.1])
	await goto(-2,84,[75.1,79])
	await goto(0,89)
	check(g.state=="win","final finish")
	await frames(71)
	capture("summary")
	await frames(18)
	await tap(KEY_ENTER)
	await frames(8)
	capture("return")
	await frames(6)
	await tap(KEY_B)
	capture("album")
	await frames(12)
	g.close_game()

