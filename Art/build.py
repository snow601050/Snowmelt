"""Blender 5.3  |  Run inside a fresh background Blender session only.
blender --background --factory-startup --python build.py
Generates modular player, original boardwalk, GLB game assets and portrait.
"""
import bpy, math, os, random
from mathutils import Vector
from math import pi, sin, cos
from pathlib import Path
ROOT=Path(__file__).resolve().parent
GAME=ROOT.parent/'Game'/'assets'
GAME.mkdir(parents=True,exist_ok=True)
bpy.ops.wm.read_factory_settings(use_empty=True)
C=bpy.context
scene=C.scene
mats={}
def rgb(s):
    def f(j):
        t=int(s[j:j+2],16)/255
        return t/12.92 if t<.04045 else ((t+.055)/1.055)**2.4
    return (f(0),f(2),f(4),1)
def mat(col):
    if col not in mats:
        a=bpy.data.materials.new(col)
        a.diffuse_color=rgb(col); a.use_nodes=True
        b=a.node_tree.nodes.get("Principled BSDF")
        b.inputs['Base Color'].default_value=rgb(col)
        b.inputs['Roughness'].default_value=.46 if col==ink else .74
        if col==ice: b.inputs['Roughness'].default_value=.25
        mats[col]=a
    return mats[col]
def group(name):
    global coll
    coll=bpy.data.collections.new(name)
    scene.collection.children.link(coll)
def begin(name):
    global N,V,F,D,colors
    N=name;V=[];F=[];D=[];colors=[]
def face(vs,c):
    if c not in colors:colors.append(c)
    F.append(tuple(vs));D.append(colors.index(c))
def end(origin=(0,0,0),bevel=0):
    mesh=bpy.data.meshes.new(N)
    mesh.from_pydata([(v[0]-origin[0],v[1]-origin[1],v[2]-origin[2]) for v in V],[],F)
    for c in colors:mesh.materials.append(mat(c))
    mesh.polygons.foreach_set('material_index',D)
    mesh.update()
    obj=bpy.data.objects.new(N,mesh);coll.objects.link(obj)
    obj.location=origin
    if bevel:
        mod=obj.modifiers.new('Soft edges','BEVEL');mod.width=bevel;mod.segments=2;mod.limit_method='ANGLE'
        mod.harden_normals=True
        obj.modifiers.new('Weighted highlights','WEIGHTED_NORMAL')
    return obj
def rings(r,c,n,closed=False):
    base=len(V)
    for ring in r:V.extend(ring)
    for j in range(len(r) if closed else len(r)-1):
        for i in range(n):
            k=(i+1)%n
            a=base+j*n;b=base+((j+1)%len(r))*n
            face((a+i,a+k,b+k,b+i),c if isinstance(c,str) else c[i%len(c)])
    if not closed:
        face(range(base+n-1,base-1,-1),c if isinstance(c,str) else c[0])
        h=base+(len(r)-1)*n
        face(range(h,h+n),c if isinstance(c,str) else c[0])
def box(p,s,c,angle=0):
    x,y,z=p; w,d,h=[i/2 for i in s]
    rings([[(x+i*w*cos(angle)-j*d*sin(angle),y+i*w*sin(angle)+j*d*cos(angle),z+k*h) for i,j in [(-1,-1),(1,-1),(1,1),(-1,1)]] for k in [-1,1]],c,4)
def profile(p,rr,c,n=24,sy=1):
    x,y,z=p
    rings([[(x+a*cos(2*pi*i/n),y+a*sy*sin(2*pi*i/n),z+b) for i in range(n)] for a,b in rr],c,n)
def ball(p,s,c,n=16,m=10):
    if isinstance(s,(int,float)):s=(s,s,s)
    profile(p,[(s[0]*sin(pi*j/m),s[2]*cos(pi*j/m)) for j in range(m-1,0,-1)],c,n,s[1]/s[0])
def stick(p,q,r,c,r2=None,n=10):
    a=Vector(p);b=Vector(q);rot=(b-a).to_track_quat('Z','Y')
    rings([[o+rot@Vector((t*cos(i*2*pi/n),t*sin(i*2*pi/n),0)) for i in range(n)] for o,t in [(a,r),(b,r2 if r2!=None else r)]],c,n)
def tube(points,r,c):
    for p in points:ball(p,r,c,10,6)
    for a,b in zip(points,points[1:]):stick(a,b,r,c)
def flake(p,size,c):
    x,y,z=p
    for i in range(6):
        a=i*pi/3
        def pt(k,d=0):return (x+size*(k*sin(a)+d*cos(a)),y,z+size*(k*cos(a)-d*sin(a)))
        stick(p,pt(1),size*.095,c)
        for d in [-1,1]:stick(pt(.54),pt(.82,d*.26),size*.075,c)
white='fffdf1';snow='effaff';ink='202438';coral='f63e32';berry='bd2337';orange='ff8018';lemon='ffc342';blue='117991';aqua='20c4c2';night='17445c';wood='884532';ice='5fe6fa'
group('01   Snowball   /   local pivots')
def soft(origin):
    ob=end(origin)
    for p in ob.data.polygons: p.use_smooth=True
    return ob
begin('Base')
ball((0,0,.49),(.698,.635,.524),snow,40,24)
soft((0,0,.49))
begin('Torso')
ball((0,0,1.035),(.555,.519,.445),snow,40,24)
for z,y in [(1.11,-.506),(.918,-.503)]:
    ball((0,y,z),(.073,.039,.073),ink)
    ball((-.018,y-.032,z+.02),.012,white)
soft((0,0,1.035))
for i,sgn in enumerate([-1,1]):
    begin(['TwigL','TwigR'][i])
    def hand(x,y,z):return (sgn*x,y,z)
    tube([hand(.39,0,1.054),hand(.71,-.055,1.03),hand(.89,-.095,1.195),hand(.975,-.08,1.34)],.055,'633333')
    tube([hand(.86,-.082,1.165),hand(.81,-.065,1.335)],.045,'633333')
    tube([hand(.875,-.095,1.175),hand(1.06,-.12,1.16)],.046,'633333')
    soft(hand(.39,0,1.054))
begin('Scarf')
for z,r,c in [(1.265,.551,berry),(1.345,.59,coral),(1.43,.566,'ff5946')]:
    profile((0,0,z),[(r-.055,-.073),(r,-.035),(r,.032),(r-.05,.07)],c,40,.965)
ball((-.41,-.33,1.35),(.16,.15,.153),coral)
soft((0,0,1.345))
begin('Tails')
for j in range(2):
    def tail(k):return (-.32-k*(.36+.22*j),.31+k*(.69-.36*j),1.34-.06*k-.31*k*k+.07*sin(k*6+j))
    for k in range(17):
        p=tail(k/17);q=tail((k+1)/17)
        stick(p,q,.117-.021*j,lemon if k in (12,14) else (coral if j else berry),n=12)
    x,y,z=tail(1)
    for i in range(-2,3):tube([(x+i*.035,y+i*.022,z),(x-.036+i*.04,y+.048+i*.025,z-.12)],.02,coral)
soft((-.32,.31,1.34))
begin('Head')
ball((0,0,1.918),(.777,.71,.663),snow,56,34)
for i in [-1,1]:
    ball((i*.446,-.57,1.818),(.106,.049,.061),'ff9992',24,12)
    for j in range(2):ball((i*(.42+j*.05),-.617+j*.019,1.83),.012,'fff0df')
    tube([(i*.215,-.635,2.166),(i*.271,-.615,2.151),(i*.344,-.58,2.12)],.021,'543137')
ball((0,-.682,1.758),(.064,.026,.064),ink)
ball((.002,-.701,1.735),(.041,.011,.022),'ec7378')
stick((0,-.682,1.907),(.024,-.985,1.88),.101,orange,.024,28)
stick((0,-.69,1.907),(.004,-.735,1.905),.104,'fc611d',.096,28)
soft((0,0,1.918))
begin('Eyes')
for i in [-1,1]:
    ball((i*.282,-.659,1.964),(.094,.062,.135),'151730',24,18)
    ball((i*.282-.018,-.719,2.012),.028,white)
    ball((i*.282+.03,-.715,1.927),.012,'9fe7ff')
soft((0,-.665,1.964))
begin('Beanie')
profile((0,0,2.239),[(.682,0),(.711,.14),(.665,.25),(.54,.388),(.35,.48),(.082,.526)],'116a87',52,.935)
profile((0,0,2.239),[(.661,.268),(.593,.343)],aqua,52,.935)
profile((0,0,2.239),[(.586,.349),(.552,.385)],white,52,.935)
profile((0,0,2.239),[(.686,-.063),(.738,-.022),(.741,.123),(.715,.174)],night,56,.94)
for i in range(64):
    a=i*pi/32
    tube([(.724*cos(a),.681*sin(a),2.209),(.744*cos(a+.008),.7*sin(a+.008),2.273),(.727*cos(a+.018),.683*sin(a+.018),2.391)],.035,'168aa5')
ball((.29,-.68,2.29),(.147,.058,.147),lemon)
flake((.29,-.748,2.29),.102,night)
hat=soft((0,0,2.239))
hat.rotation_euler.y=-.109
begin('Pom')
rng=random.Random(2)
ball((-.109,0,2.84),.2,lemon,24,14)
for i in range(53):
    a=i*2.4; z=i/26-1;r=(1-z*z)**.5
    ball((-.109+.159*r*cos(a),.16*r*sin(a),2.84+z*.16),.065,lemon if i%4 else 'ffd059',10,8)
soft((-.109,0,2.84))
hero=list(coll.objects)
def export(objs,file):
    bpy.ops.object.select_all(action='DESELECT')
    for o in objs:o.select_set(True)
    bpy.ops.export_scene.gltf(filepath=str(GAME/file),export_format='GLB',use_selection=True,export_apply=True,export_yup=True,export_cameras=False,export_lights=False)
export(hero,'frost.glb')

group('02   Isla Gelato')
rng=random.Random(13)
pick=rng.choice
begin('Marina')
for s in [-1,1]:
    for k in range(18):
        y=-10+k*6;x=s*(24+rng.random()*4)
        h=pick([4,7,10,13]);col=pick(['fd8e67','ffca6c','7bdcc5','ffd692','f79a95','87cce4'])
        box((x,y,h/2-1),(8,5.92,h+2),col)
        for a in [0,.35]:
            box((x,y,h+a),(8.43,6.12,.19),white if not a else col)
        for floor in range(2,h,3):
            for y1 in [y-1.5,y+1.5]:
                box((x-s*4.05,y1,floor),(.25,1.65,1.96),white)
                box((x-s*4.2,y1,floor),(.1,1.4,1.72),blue)
                box((x-s*4.34,y1,floor-.91),(.65,1.83,.18),white)
                box((x-s*4.27,y1,floor),(.1,.11,1.78),white)
                if floor==2:
                    for j in range(7):box((x-s*4.53,y1-.93+.31*j,3.07),(1.35,.32,.26),coral if j%2 else white)
    box((s*23,31,-1.06),(12,130,2.42),'ffdb99')
    for y in [-4,5,13,22,28,37,47,52,61,67]:
        x=s*rng.uniform(17.4,18.8)
        h=rng.uniform(4.4,7.8)
        for j in range(10):
            stick((x-s*j*.12,y,j*h/10),(x-s*(j+1)*.12,y,(j+1)*h/10),.285-.009*j,wood if j%2 else 'c77d49',.25-.009*j,8)
        x-=s*1.2
        for j in range(10):
            a=j*pi*.62
            p=Vector((x,y,h));u=Vector((cos(a),sin(a),0));v=Vector((-sin(a),cos(a),0));z=Vector((0,0,1))
            b=p+u*1.35+z*(.5+j%2*.5)
            f=p+u*(2.7+.4*(j%2))-z*(1.2-j%2)
            for i in [-1,1]:
                for t in [p,f]:
                    m=len(V);V.extend([t,b,b+i*.62*v-.32*z])
                    face((m,m+1,m+2),pick(['18a886','58c863','87dc65']));V.extend(V[m:m+3]);face((m+5,m+4,m+3),'208d60')
        for j in range(3):ball((x+.26*cos(j*2),y+.26*sin(j*2),h-.27),.245,wood,9,6)
for j in range(22):
    x=rng.uniform(-48,48);y=pick([111,119,-38]);h=rng.uniform(3,14)
    box((x,y,h/2-2),(5,6,h),'81bace')
for j in range(30):
    x=rng.uniform(-58,58);y=rng.uniform(59,110);h=rng.uniform(11,30)
    for k in range(4):ball((x+k*2.4,y,h),(4,2.7,rng.uniform(1.3,2.9)),white,10,6)
end()
begin('Islands')
for x,y in [(-13,34),(13,68),(-13,96)]:
    profile((x,y,-2),[(4.7,0),(4,2),(3.5,2.32)],'ffcd75',24)
    for j in range(5):
        profile((x,y,.32+j*1.99),[(1.98-j*.14,0),(1.83-j*.14,2)],white if j%2 else coral,24)
    for j in range(3): box((x,y-1.76+.13*j,1.65+j*3),(.4,.21,1.05),night)
    profile((x,y,10.23),[(1.37,0),(2.05,.32),(2.06,.63),(1.26,.68)],night,24)
    profile((x,y,10.91),[(1.15,0),(1.15,1.83)],'ffdd7d',16)
    for j in range(8):
        a=j*pi/4;stick((x+1.16*cos(a),y+1.16*sin(a),10.85),(x+1.16*cos(a),y+1.16*sin(a),12.78),.096,night)
    profile((x,y,12.71),[(1.66,0),(1.72,.21),(.21,1.5)],coral,24)
    ball((x,y,14.31),.27,lemon)
for x,y in [(-10,2),(11,13),(-11,22),(11,39),(-11,50),(10,82),(-10,67)]:
    profile((x,y,-1.98),[(.89,0),(1.35,1.23)],pick([blue,coral]),16,1.82)
    profile((x,y,-.8),[(1.36,0),(1.37,.22)],white,16,1.82)
    stick((x,y,-.61),(x,y,5.35),.068,wood)
    for s in [-1,1]:
        pts=[(x+.13*s,y,5.14),(x+1.94*s,y,.36),(x+.13*s,y,.16)]
        k=len(V);V.extend(pts);face([k,k+1,k+2],white if s==1 else lemon);V.extend(V[k:k+3]);face([k+5,k+4,k+3],white if s==1 else lemon)
for x,y,z in [(-9,61,14),(8,79,16),(-7,93,11),(8,34,12),(-14,9,16)]:
    profile((x,y,z),[(.68,0),(2.36,2.2),(2.7,3.7),(2.26,5.04),(1.45,5.83),(.35,6.2)],[coral,white,lemon,white],20)
    box((x,y,z-1.42),(1.22,1.14,.76),wood)
    for s in [-1,1]:stick((x+s*.49,y,z-1.12),(x+s*.62,y,z+.06),.055,night)
end()
export(list(coll.objects),'pier.glb')
import json
catalog=[]
for level,(gates,finish,shades) in enumerate([
    ([(12,20,0,-5),(36,43,0,5)],54,[(-3,3),(3.4,25),(-3,48)]),
    ([(15,24,-2,5),(43,52,2,-5)],68,[(3,6),(-3,29),(3,57)]),
    ([(13,21,2,-5),(38,46,-2,5),(63,72,2,-5)],87,[(-3,5),(3,26),(-3,51),(3,77)])]):
    group('04   Course %02d'%(level+1))
    decks=[];start=-5
    for y,b,x,side in gates:
        decks.append([0,(start+y)/2,14,y-start])
        if level==0:decks.append([side,(y+b)/2,3.44,b-y])
        else:
            for offset in [-1,1]:decks.append([side,(y+b)/2+offset*((b-y)+2.05)/4,3.38,(b-y-2.05)/2])
        start=b
    decks.append([0,(start+finish+6)/2,14,finish+6-start])
    catalog.append(dict(decks=decks,gates=gates,shades=shades,finish=finish))
    begin('Boards')
    for x,y,w,d in decks:
        box((x,y,-.45),(w,d,.65),'9f4b37')
        for j in range(round(d/.65)):
            step=d/round(d/.65)
            box((x,y-d/2+(j+.5)*step,-.088),(w-.012,step-.019,.176),pick([['edac72','ffc489','f4b67b'],['ee9266','ea835c','fca472'],['8c818c','a4999d','ac8e88']][level]))
        for s in [-1,1]:
            xx=x+s*(w/2-.16)
            box((xx,y,.012),(.19,d,.024),white if w==14 else lemon)
            for k in [-1,1]:
                yy=y+k*(d/2-.23)
                stick((xx,yy,-2.22),(xx,yy,.19),.144,wood)
                stick((xx,yy,.13),(xx,yy,.22),.153,white)
            if w<13: continue
            last=None
            for j in range(round((d-1.4)/3)+1):
                yy=y-d/2+.7+(d-1.4)*j/round((d-1.4)/3)
                stick((xx,yy,0),(xx,yy,1.23),.11,night)
                stick((xx,yy,.78),(xx,yy,1.06),.116,white)
                ball((xx,yy,1.27),.135,lemon)
                if last!=None:tube([(xx,last,1),(xx,(last+yy)/2,.7),(xx,yy,1)],.04,'ffe6ae')
                last=yy
                if j==2:
                    for k in range(20):
                        a=k*pi/10;c=a+pi/10
                        stick((xx-s*.14,yy+.54*cos(a),.73+.54*sin(a)),(xx-s*.14,yy+.54*cos(c),.73+.54*sin(c)),.14,coral if k%5<3 else white)
    for y,b,x,side in gates:
        for j in range(10):box((x-1.6+.355*j,y-.23,.023),(.3,.43,.036),lemon if j%2 else night,.25)
        for i in [-1,1]:
            for j in range(4):stick((x+i*1.98,y-.33,.25*j),(x+i*1.98,y-.33,.25*(j+1)),.091,[white,coral][j%2])
            ball((x+i*1.98,y-.33,1),.122,lemon)
            for j in range(3):
                for xx in (x,side):box((xx+i*.254,y-3.1+j*.69,.026),(.69,.19,.038),white if xx==x else lemon,-i*.5)
    end(bevel=.015)
    for j,(x,y) in enumerate(shades):
        begin('CoolPad%d'%j)
        profile((x,y,0),[(2.44,.031),(2.4,.047)],blue,36)
        profile((x,y,0),[(2.25,.052),(2.16,.06)],aqua,36)
        for i in range(16):
            a=pi*i/8;box((x+2.31*cos(a),y+2.31*sin(a),.059),(.07,.226,.022),white,a)
        end()
        begin('Parasol%d'%j)
        stick((x,y+.84,0),(x,y+.84,4.12),.07,white)
        profile((x,y+.84,3.44),[(2.22,0),(2.23,.28),(1.42,.67),(.08,.81)],[white,aqua],16)
        ball((x,y+.84,4.28),.146,lemon)
        end()
    begin('Freezer')
    for x,y,w,h,d,c in [(0,2.7,5,5.3,2.45,night),(0,2.28,4.72,5,2.25,white),(0,2,3.55,4.12,2,blue),(0,1.84,3.2,3.81,1.98,ice)]:
        box((x,y+finish,h/2),(w,d,h),c)
    for i in [-1,1]:
        box((i*2.06,finish+.95,2.05),(.22,.19,3.57),aqua)
        box((i*2.08,finish+.93,4.53),(.42,.18,.23),lemon)
    for i in range(3):box((0,finish+.25-i*.51,.037),(3.4,.31,.07),aqua)
    flake((0,finish+.78,2.25),1.05,white)
    box((0,finish+1.09,4.55),(2.99,.245,.6),night)
    for i in range(7):box(((i-3)*.37,finish+.95,4.55),(.19,.06,.28),aqua)
    end(bevel=.048)
    begin('Flags')
    for y in [6.5,finish-2]+[g[1]+6 for g in gates[:-1]]:
        for x in [-6.62,6.62]:stick((x,y,0),(x,y,5.5),.075,night)
        def cord(x):return Vector((x,y,4.69+.017*x*x))
        for j in range(18):
            x=-6.57+.73*j
            stick(cord(x),cord(x+.73),.02,night,n=6)
            p=cord(x+.36);a=len(V);V.extend([cord(x+.04),cord(x+.69),p+Vector((.12,.13,-.69))])
            c=[coral,lemon,aqua,white][j%4]
            face((a,a+1,a+2),c);V.extend(V[a:a+3]);face((a+5,a+4,a+3),c)
    end()
    export(list(coll.objects),'map%d.glb'%level)
    if level:
        coll.hide_render=True;coll.hide_viewport=True
(GAME/'routes.json').write_text(json.dumps(catalog),encoding='utf8')

group('03   Portrait studio')
def camera(name,p,q,lens):
    data=bpy.data.cameras.new(name)
    cam=bpy.data.objects.new(name,data);coll.objects.link(cam)
    cam.location=p;cam.rotation_euler=(Vector(q)-Vector(p)).to_track_quat('-Z','Y').to_euler()
    data.lens=lens;data.clip_end=500
    return cam
cam=camera('Portrait',(2.0,-6.9,2.91),(0,0,1.52),48)
cam.data.dof.use_dof=True;cam.data.dof.focus_distance=7.43;cam.data.dof.aperture_fstop=.43
scene.camera=cam
camera('Level overview',(25,-32,56),(0,23,0),38)
world=bpy.data.worlds.new('Summer');scene.world=world;world.use_nodes=True
bg=world.node_tree.nodes.get('Background');bg.inputs[0].default_value=(.57,.77,1,1);bg.inputs[1].default_value=.94
light=bpy.data.lights.new('Sun','SUN');light.energy=3.25;light.angle=.16;light.color=(1,.88,.72)
o=bpy.data.objects.new('Sun',light);coll.objects.link(o);o.rotation_euler=(.39,-.52,-.3)
scene.render.engine='CYCLES';scene.cycles.samples=192;scene.cycles.adaptive_threshold=.022;scene.cycles.use_denoising=False;scene.cycles.max_bounces=4
scene.view_settings.view_transform='AgX';scene.view_settings.look='AgX - Medium High Contrast'
scene.render.resolution_x=1440;scene.render.resolution_y=960;scene.render.resolution_percentage=100
scene.render.filepath='//Frost.png'
bpy.ops.object.select_all(action='DESELECT')
C.view_layer.objects.active=hero[0]
for area in C.screen.areas:
    if area.type=='VIEW_3D':
        sp=area.spaces.active;sp.overlay.show_overlays=False
        sp.shading.color_type='MATERIAL';sp.shading.light='STUDIO';sp.shading.show_cavity=True;sp.shading.cavity_type='WORLD'
        sp.region_3d.view_perspective='CAMERA'
C.preferences.filepaths.save_version=0
bpy.ops.wm.save_as_mainfile(filepath=str(ROOT/'Frost.blend'),compress=True)
scene.render.filepath=str(ROOT/'Frost.png')


