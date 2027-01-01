extends Control
@onready var g=get_node("../..")
var font=SystemFont.new()
var body=SystemFont.new()
var digits=SystemFont.new()
const INK=Color("103353")
const DARK=Color("0e2845ed")
const PALE=Color("c6e9f5")
const ICE=Color("64f9e2")
const SUN=Color("ffda55")
const CORAL=Color("ff6355")
const MILK=Color("fffdf1")
const W=1280
var mouse=Vector2(-1,-1)

func _ready():
	font.font_names=PackedStringArray(["Microsoft YaHei","DengXian","Noto Sans CJK SC","SimHei"])
	font.font_weight=900
	body.font_names=font.font_names
	body.font_weight=550
	digits.font_names=PackedStringArray(["Bahnschrift","Arial"])
	digits.font_weight=850

func _input(e):
	if e is InputEventMouseMotion:
		mouse=e.position*Vector2(W,720)/size
		if g.state not in ["run","ready"]:queue_redraw()

func click(p):
	var q=p*Vector2(W,720)/size
	if g.passport:
		g.action(KEY_B)
		return
	if g.state in ["title","win"] and Rect2(733,651,200,48).has_point(q):
		g.action(KEY_B)
		return
	if g.state=="win":q.x+=271
	if g.credits:
		g.action(KEY_F1)
		return
	if g.state=="title":
		if Rect2(943,651,125,47).has_point(q):g.action(KEY_Q)
		elif Rect2(1080,651,160,47).has_point(q):g.action(KEY_F1)
		elif Rect2(80,611,420,53).has_point(q) and g.times[2]>0:g.action(KEY_T)
		elif Rect2(81,459,415,86).has_point(q):g.action(KEY_ENTER)
		elif Rect2(70,340,70,88).has_point(q):g.action(KEY_LEFT)
		elif Rect2(441,340,70,88).has_point(q):g.action(KEY_RIGHT)
		elif Rect2(1080,28,156,46).has_point(q):g.action(KEY_M)
		elif Rect2(939,28,132,46).has_point(q):g.action(KEY_F11)
	elif g.state in ["win","melt","water","pause"]:
		if Rect2(450,424,380,78).has_point(q):g.action(KEY_ENTER)
		elif Rect2(448,506,184,48).has_point(q):g.action(KEY_R)
		elif Rect2(648,506,184,48).has_point(q):g.action(KEY_TAB)

func box(x,y,w,h,c,r=18):
	var bg=StyleBoxFlat.new()
	bg.bg_color=c
	bg.set_corner_radius_all(int(minf(r,h/2)))
	draw_style_box(bg,Rect2(x,y,w,h))

func text(x,y,s,sz=20,c=MILK,w=0,f=null,stroke=0):
	if not f:f=font
	var a=HORIZONTAL_ALIGNMENT_CENTER if w>0 else HORIZONTAL_ALIGNMENT_LEFT
	if stroke>0:draw_string_outline(f,Vector2(x,y),s,a,w if w else -1,sz,stroke,INK)
	draw_string(f,Vector2(x,y),s,a,w if w else -1,sz,c)

func button(x,y,w,h,title,key):
	var hover=Rect2(x,y,w,h).has_point(mouse+Vector2(271 if g.state=="win" else 0,0))
	box(x-4,y-4,w+8,h+14,INK,25)
	box(x,y+6,w,h,Color("e5882d"),21)
	box(x,y,w,h,Color("fff19c") if hover else SUN,21)
	text(x,y+h*.5+10,title,29,INK,w-78)
	box(x+w-94,y+(h-34)/2,76,34,INK,10)
	text(x+w-94,y+h*.5+7,key,18,MILK,76,digits)

func star(x,y,r,lit):
	var poly=PackedVector2Array()
	for i in range(10):poly.append(Vector2(x,y)+Vector2.UP.rotated(i*PI/5)*r*(1 if i%2==0 else .52))
	draw_colored_polygon(poly,SUN if lit else Color("42627b"))
	poly.append(poly[0])
	draw_polyline(poly,Color("fff3b6") if lit else Color("6185a0"),1.6,true)
	if lit:
		for s in [-1,1]:draw_line(Vector2(x+s*r*.2,y-.13*r),Vector2(x+s*r*.2,y+.08*r),INK,2.2,true)

func snowflake(p,r,col):
	for j in range(6):
		var d=Vector2.UP.rotated(j*PI/3)
		draw_line(p,p+d*r,col,r*.15,true)
		for s in [-1,1]:
			draw_line(p+d*r*.5,p+d*r*.5+d.rotated(s*.88)*r*.4,col,r*.13,true)

func cover():
	for i in range(64):draw_rect(Rect2(i*12,0,12.1,720),Color(.023,.105,.24,.49*pow(1-i/64.,1.5)))
	box(940,28,130,46,DARK,23)
	box(1080,28,156,46,DARK,23)
	text(940,58,"F11  全屏",17,MILK,130)
	text(1080,58,"M   声音 "+("开" if g.sound_on else "关"),17,MILK,156)
	draw_set_transform(Vector2(76,106)*size/Vector2(W,720),-.063,size/Vector2(W,720))
	box(5,-3,290,42,CORAL,21)
	snowflake(Vector2(30,18),13,MILK)
	text(55,26,"冰 点 假 日    /    F R O S T",18,MILK)
	for i in range(5):
		var s="雪人必须死"[i]
		var x=i*96
		var y=149+sin(i*2+g.clock*2.2)*3
		text(x,y+8,s,95,Color("2b6495"),0,null,22)
		text(x,y,s,95,MILK if i<2 else SUN,0,null,13)
		text(x,y,s,95,MILK if i<2 else SUN)
	snowflake(Vector2(470,41),26,MILK)
	draw_set_transform(Vector2.ZERO,0,size/Vector2(W,720))
	box(80,327,420,113,DARK,24)
	text(90,367,"第 %d 站    /    %s"%[g.level+1,g.TITLES[g.level]],25,MILK,400)
	if g.unlocked>0:
		text(98,396,"‹",43,SUN)
		text(457,396,"›",43,SUN)
	for i in range(3):star(179+i*36,405,14,g.stamps[g.level]&(1<<i))
	text(264,411,"%.2f s"%g.times[g.level] if g.times[g.level]>0 else "收集三颗海星",17,PALE,150,body)
	button(84,463,412,72,"出发" if g.unlocked==0 else "进入关卡","ENTER")
	text(84,587,"←   →   选关     ·     已解锁 %d / 3"%(g.unlocked+1) if g.unlocked>0 else "在融化之前，冲进雪花冷库！",21,MILK,412,font,6)

	if g.times[2]>0:
		box(80,611,420,53,DARK,23)
		text(80,645,"T    一命竞速   ·   "+("纪录 %.2f 秒"%g.record if g.record>0 else "连续挑战三关"),19,ICE,420)
	text(943,681,"Q   退出",16,MILK,125,font,4)
	text(1087,681,"F1   玩法与制作",16,MILK,150,font,4)

func live():
	var low=g.snow<26
	box(26,24,314,88,DARK,21)
	snowflake(Vector2(58,55),16,CORAL if low else ICE)
	text(84,67,"%03d"%ceili(g.snow),34,MILK,0,digits)
	text(169,62,"雪量",17,PALE)
	text(232,62,"乘凉中" if g.shaded else ("待出发" if g.state=="ready" else "融化中"),17,ICE if g.shaded else SUN,86)
	box(47,80,272,13,Color("40607c"),7)
	if g.snow>.5:box(47,80,2.72*g.snow,13,CORAL if low else ICE,7)
	for v in [.25,.55]:draw_line(Vector2(47+272*v,79),Vector2(47+272*v,94),INK,3)
	box(26,120,180,39,DARK,17)
	text(39,146,"Shift",18,MILK,0,digits)
	text(91,146,"冲刺",16,PALE)
	box(136,136,54,7,Color("47677c"),3)
	box(136,136,maxf(1,54*(1-g.cooldown/1.5)),7,SUN,3)
	box(987,24,267,88,DARK,21)
	text(1008,59,"0%d   %s"%[g.level+1,g.TITLES[g.level]],20)
	text(1152,59,"%.1f s"%(g.elapsed+g.splits),19,SUN,84,digits)
	for i in range(3):star(1020+i*36,86,13,g.stars&(1<<i))
	text(1134,92,"还剩 %d 米"%maxi(0,ceili(g.routes.finish+g.player.position.z)),16,PALE,100)
	if g.sprint:
		box(1040,122,214,38,DARK,19)
		text(1040,148,"一命竞速  ·  不可复活",16,SUN,214)
		if g.race_line.rival:
			var dx=g.race_line.split_diff
			var pacing=("领先" if dx>=0 else "落后")+" %.1f 米"%absf(dx)
			if g.state=="ready":pacing="个人最佳"
			box(1010,169,244,39,DARK,18)
			text(1010,195,(pacing+"   G  隐藏影子") if g.race_line.shown else "G   显示个人最佳影子",16,ICE,244)
	if g.state=="ready":
		box(310,565,660,119,DARK,24)
		text(310,607,"从复活点出发" if g.retries else ["捡冰晶补雪，赶在融化前进冷库","空格跳过热管和栈道的缺口","连过三座断桥，灯塔就在前面"][g.level],25,MILK,660)
		text(310,655,"WASD  移动      空格  跳跃      Shift  冲刺      J  铺桥",20,SUN,660)
		return
	var hint=""
	var y=-g.player.position.z
	if g.active>=0:
		var side="左" if g.routes.gates[g.active][3]<0 else "右"
		hint=("J  铺冰桥  −18 雪量     /     " if g.snow>18 else "雪量不足    ")+"走"+side+"侧黄箭头"+("，跳过缺口" if g.level else "绕行")
	elif g.shield>0 and g.ttl>0:hint=g.tip
	else:
		for t in g.traps:
			if 1.2<-t.position.z-y and -t.position.z-y<6.8:hint="到红箭头处按空格，跳过热管"
		for c in g.crabs:
			if 1.3<-c.position.z-y and -c.position.z-y<6.1:hint="空格跳过螃蟹，或按 Shift 冲过去"
		for gap in g.routes.gates:
			if g.level>0 and absf(g.player.position.x-gap[3])<2 and gap[0]-3<y and y<(gap[0]+gap[1])/2-1:hint="栈道有缺口！靠近边缘按空格"
			elif gap[0]-6.4<y and y<gap[0]-.4 and hint=="":hint="白箭头铺桥，黄箭头走栈道"
		if hint=="":
			if g.ttl>0:hint=g.tip
			elif g.shaded:hint="在遮阳伞下，雪量不会减少"
			elif low:hint="只剩脑袋啦！捡冰晶恢复身体"
			elif y>g.routes.finish-8:hint="冲进雪花门！"
	if hint!="":
		box(365,580,550,57,DARK,22)
		text(365,617,hint,20,SUN,550)
	text(0,693,"右键拖动  转视角      C  回正      R  重来      P  暂停      M  声音",16,MILK,W,font,5)

func summary():
	if g.state=="win":
		draw_set_transform(Vector2(-271,0)*size/Vector2(W,720),0,size/Vector2(W,720))
	else:draw_rect(Rect2(0,0,W,720),Color("06213f77"))
	box(342,134,596,452,DARK,34)
	var win=g.state=="win"
	var end=win and g.level==2
	var label="全程通关" if end else {"pause":"暂停休息","melt":"化成一滩水了","water":"扑通！掉海里了","win":"成功入库！"}[g.state]
	text(342,192,"0%d    /    %s"%( [g.level+1,g.TITLES[g.level]] ),21,ICE,596)
	text(342,263,label,44,MILK,596)
	for i in range(3):star(579+i*61,311,24,g.stars&(1<<i))
	var line="剩雪 %d    ·    用时 %.2f 秒    ·    复活 %d 次"%[roundi(g.snow),g.elapsed,g.retries]
	if not (win and g.earned):text(342,371,line,19,MILK,596,body)
	var note="在伞下休息能保住雪量，冰晶能补 17 点雪。"
	var button_name="回到复活点" if not g.checkpt.is_empty() else "再试一次"
	if win:
		button_name="返回选关" if end else "前往下一站"
		var num=g.count(g.stamps[0])+g.count(g.stamps[1])+g.count(g.stamps[2])
		note=("海星收集  %d / 9    ·    "%num if end else ("新纪录！    " if g.new_record else ""))+"最佳 %.2f 秒    最高剩雪 %d"%[g.times[g.level],g.best[g.level]]
	elif g.state=="pause":
		note="右键转视角    C 回正    M 声音    F11 全屏"
		button_name="继续游戏"
	elif g.state=="water":note="白箭头处按 J 铺桥，黄箭头处走侧路。"
	if g.sprint:
		if end:note=("刷新纪录！" if g.trial_best else "全程完成！")+"   合计 %.2f 秒    最佳 %.2f 秒"%[g.elapsed+g.splits,g.record]
		elif win:note="累计 %.2f 秒    ·    下一站继续计时"%(g.elapsed+g.splits)
		elif g.state!="pause":
			note="一命竞速结束，重新从第一站挑战"
			button_name="重开竞速"
	elif end:note+="   ·   T 键竞速已解锁"
	if g.unlocked_crown and not g.sprint:note="集齐九颗海星，获得金皇冠！"+("   T 键竞速已解锁" if end else "")
	if win and g.earned:line="获得海岸金章    ·    "+line
	if win and g.earned:text(342,371,line,19,SUN,596,body)
	text(342,406,note,17,PALE,596,body)
	button(452,435,376,61,button_name,"ENTER")
	text(451,548,"R    重开竞速" if g.sprint else "R    重新挑战",19,MILK,180)
	text(647,548,"Tab    选关",19,MILK,180)

func _draw():
	if not is_instance_valid(g) or not g.routes:return
	draw_set_transform(Vector2.ZERO,0,size/Vector2(W,720))
	if g.state=="title":cover()
	elif g.state in ["ready","run"]:live()
	else:summary()
	if g.state in ["win","title"]:
		draw_set_transform(Vector2.ZERO,0,size/Vector2(W,720))
		if g.state=="win" and g.level==2:celebrate()
		box(733,651,200,48,DARK,24)
		text(733,682,"B    海岸集章册",18,ICE,200)
		if g.passport:album()
	if g.credits:
		draw_set_transform(Vector2.ZERO,0,size/Vector2(W,720))
		draw_rect(Rect2(0,0,W,720),Color("071e3999"))
		box(237,92,806,536,DARK,32)
		text(237,164,"冰点假日   /   旅行手册",32,SUN,806)
		var lines=[
			"在雪量耗尽前跑进冷库。冰晶补 17，海星补 10，伞下停止融化。",
			"白箭头按 J 花 18 点雪铺桥。黄箭头走栈道，缺口前按空格跳。",
			"螃蟹可以跳过或用 Shift 冲过。红白热管需要跳过。碰到损失 16。",
			"集齐九星戴皇冠。通关后按 T 一命竞速，按 G 切换最佳成绩的影子。",
			"按 P 暂停，R 重试，Tab 回选关。右键拖动看四周，C 回正。",
			"Frost  ·  Blender 5.3    /    Godot 4.8    /    Sound",
			"Godot Engine   ·   godotengine.org/license"
		]
		for i in range(lines.size()):text(237,229+i*46,lines[i],19,PALE if i>4 else MILK,806,body)
		text(237,576,"F1    返回",20,ICE,806)


func celebrate():
	for i in range(8):
		var t=(g.winning_time-.42-i*.43)/1.05
		if t<0 or t>=1:continue
		var origin=Vector2(770+((i*173)%440),94+(i*83)%220)
		var tint=[SUN,ICE,CORAL,MILK][i%4]
		for j in range(18):
			var ray=Vector2.RIGHT.rotated(j*TAU/18+i)*(.68 if j%2 else 1.0)
			var p=origin+ray*105*(1-pow(1-t,3))+Vector2.DOWN*90*t*t
			draw_line(p-ray*13*(1-t),p,Color(tint,1-t*t),3,true)

func album():
	draw_rect(Rect2(0,0,W,720),Color("051b34ab"))
	box(162,74,956,570,INK,32)
	box(172,84,936,550,Color("fff9e9"),26)
	box(208,113,188,36,CORAL,18)
	text(208,138,"F R O S T   /   01",18,MILK,188,digits)
	text(211,197,"海岸集章册",36,INK)
	text(732,191,"海岸金章    %d / 3"%g.seals.count(true),23,INK,320)
	for i in range(3):
		var y=222+i*92
		box(210,y,860,78,[Color("bcf3ee"),Color("ffddbf"),Color("dcdafb")][i],15)
		text(236,y+47,"0%d   %s"%[i+1,g.TITLES[i] if i<=g.unlocked else "未解锁"],22,INK)
		for j in range(3):star(465+40*j,y+38,16,g.stamps[i]&(1<<j))
		var stats="%.2f s     剩雪 %d"%[g.times[i],g.best[i]] if g.times[i]>0 else "尚未抵达"
		text(585,y+46,stats,20,INK,242,body)
		box(853,y+16,188,46,INK,23)
		snowflake(Vector2(882,y+39),14,SUN if g.seals[i] else PALE)
		text(903,y+46,"海岸金章" if g.seals[i] else "待挑战",19,SUN if g.seals[i] else PALE,124)
	text(210,537,"三枚金章到齐！雪人把整个夏天带回了家。" if g.seals.count(true)==3 else "每站一次集齐三颗海星，不铺桥、不复活，抵达冷库即可盖章。",21,INK,860)
	text(210,592,"九星奖励   ·   金皇冠" if g.has_crown() else "累计收齐九颗海星可获得金皇冠",17,INK,434,body)
	box(841,559,224,48,INK,24)
	text(841,591,"B    返回",19,MILK,224)
