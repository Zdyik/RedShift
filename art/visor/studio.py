"""Offline miniature renders for Chapter 1. Use Blender in background mode.
All positions are in a 120-unit square, with the origin at the optical centre.
The visor assembles these layers in game. No Blender dependency at runtime.
"""
import bpy as b, sys, os
from math import cos, sin, tau, pi, radians
from mathutils import Vector

args = sys.argv[sys.argv.index('--') + 1:]
directory = os.path.abspath(args[0])
os.makedirs(directory, exist_ok=True)
b.ops.wm.read_factory_settings(use_empty=True)
scene = b.context.scene
scene.render.engine = 'CYCLES'
scene.render.film_transparent = True
scene.render.resolution_x = scene.render.resolution_y = 640
scene.render.resolution_percentage = 100
scene.render.image_settings.color_mode = 'RGBA'
scene.render.image_settings.file_format = 'PNG'
scene.cycles.samples = 16
scene.cycles.max_bounces = 6
scene.cycles.use_denoising = True
scene.cycles.use_adaptive_sampling = True
scene.cycles.adaptive_threshold = .038
scene.view_settings.view_transform = 'AgX'
scene.view_settings.look = 'AgX - High Contrast'
scene.view_settings.exposure = -.82
prefs = b.context.preferences.addons['cycles'].preferences
prefs.get_devices()
if any(d.type == 'OPTIX' for d in prefs.devices):
    prefs.compute_device_type = 'OPTIX'
    for d in prefs.devices:
        d.use = d.type == 'OPTIX'
    scene.cycles.device = 'GPU'

b.ops.object.camera_add(location=(0, 0, 190))
cam = scene.camera = b.context.object
cam.data.type = 'ORTHO'
cam.data.ortho_scale = 120
cam.data.clip_end = 320
world = b.data.worlds.new('Blue box')
scene.world = world
world.color = (.19, .24, .33)

def lamp(loc, size, width, rgb, power, spin=0):
    b.ops.object.light_add(type='AREA',location=loc)
    ob = b.context.object
    ob.rotation_euler = (-ob.location).to_track_quat('-Z','Y').to_euler()
    ob.rotation_euler.rotate_axis('Z', radians(spin))
    ob.data.shape = 'RECTANGLE'
    ob.data.size, ob.data.size_y = size, width
    ob.data.energy = power*1000
    ob.data.color = rgb

lamp((-47, 66, 124),142,42,(1,.925,.83),440,24)
lamp((103,23,33),132,16,(.47,.8,1),385,8)
lamp((-93,-49,19),115,17,(.40,.61,1),295,-8)
lamp((20,-103,68),75,20,(1,.54,.29),172,6)
lamp((33,5,140),80,12,(.77,.89,1),113,62)

def paint(key, color, metal=.88, rough=.29, light=0):
    mat = b.data.materials.new(key)
    mat.use_nodes = True
    tree = mat.node_tree
    p = tree.nodes.get('Principled BSDF')
    rgb = tuple((int(color[i:i+2],16)/255)**2.2 for i in (0,2,4))+(1.,)
    p.inputs['Base Color'].default_value = rgb
    p.inputs['Metallic'].default_value = metal
    p.inputs['Roughness'].default_value = rough
    if light:
        p.inputs['Emission Color'].default_value = rgb
        p.inputs['Emission Strength'].default_value = light
    if metal>.45:
        coord = tree.nodes.new('ShaderNodeTexCoord')
        tex = tree.nodes.new('ShaderNodeTexNoise')
        tex.inputs['Scale'].default_value = 1.7
        tex.inputs['Detail'].default_value = 4
        tree.links.new(coord.outputs['Object'],tex.inputs['Vector'])
        adjust = tree.nodes.new('ShaderNodeMath')
        adjust.operation='MULTIPLY_ADD'
        adjust.inputs[1].default_value=.23
        adjust.inputs[2].default_value=rough-.115
        tree.links.new(tex.outputs['Fac'],adjust.inputs[0])
        tree.links.new(adjust.outputs[0],p.inputs['Roughness'])
        bump=tree.nodes.new('ShaderNodeBump')
        bump.inputs['Strength'].default_value=.115
        bump.inputs['Distance'].default_value=.12
        tree.links.new(tex.outputs['Fac'],bump.inputs['Height'])
        tree.links.new(bump.outputs['Normal'],p.inputs['Normal'])
    return mat
steel=paint('Titanium','9dafbe')
silver=paint('Edge','e0e3db',.88,.22)
blue=paint('Oxide','425669',.91,.34)
gun=paint('Black steel','28333f',.72,.35)
ebony=paint('Carbon','151922',.25,.52)
well=paint('Felt','05060a',.01,.89)
well.node_tree.nodes.get('Principled BSDF').inputs['Specular IOR Level'].default_value=.012
gold=paint('Gilt','e99440',.85,.25)
brass=paint('Amber brass','ffbd64',.86,.31)
bronze=paint('Antique','81421f',.9,.33)
pink=paint('Copper','cf6338',.82,.29)
ruby=paint('Lacquer','b61215',.28,.29)
pearl=paint('Ceramic','ccd4d6',.34,.28)
amber=paint('Pilot','ff921d',.32,.32,2.4)
aqua=paint('Glacier','4cdaff',.32,.26,3.1)
rose=paint('Mauve','fa2270',.26,.21,2.0)
mint=paint('Ice','2ffdb2',.34,.22,2.2)

def mesh(verts, faces, mat, pos, smooth=False, bevel=0):
    data = b.data.meshes.new('Miniature')
    data.from_pydata(verts, [], faces)
    data.update()
    ob = b.data.objects.new(mat.name,data)
    scene.collection.objects.link(ob)
    ob.location = pos
    data.materials.append(mat)
    if smooth:
        data.polygons.foreach_set('use_smooth',[True]*len(faces))
    if bevel:
        m=ob.modifiers.new('Fillets','BEVEL')
        m.width=bevel
        m.segments=4
        m.harden_normals=True
        ob.modifiers.new('Face normals','WEIGHTED_NORMAL')
    return ob

def ring(x,y,profile,mat,n=128):
    vs=[]; faces=[]
    for j,(r,h) in enumerate(profile):
        for i in range(n):
            vs.append((r*cos(tau*i/n),r*sin(tau*i/n),h))
            a=j*n+i
            q=j*n+(i+1)%n
            if j: faces.append((a-n,q-n,q,a))
    return mesh(vs,faces,mat,(x,y,0),n>12)

def rim(x,y,z,ro,ri,depth,mat,bv=.4,n=100):
    bv=min(bv,depth*.48,(ro-ri)*.43)
    return ring(x,y,[(ro,z-depth),(ro,z-bv),(ro-.17*bv,z-.44*bv),
         (ro-.56*bv,z-.1*bv),(ro-bv,z),(ro-bv*1.06,z),
         (ri+bv*1.06,z),(ri+bv,z),(ri+.26*bv,z-.26*bv),
         (ri,z-bv),(ri,z-depth)],mat,n)

def disc(x,y,z,r,d,mat,bv=.45,n=100):
    return rim(x,y,z,r,.001,d,mat,bv,n)

def plate(x,y,z,w,h,d,mat,cut=0,bv=.5,rot=0):
    a=w*.5; f=h*.5; v=min(cut,min(a,f)*.98)
    shape=([(-a+v,-f),(a-v,-f),(a,-f+v),(a,f-v),
           (a-v,f),(-a+v,f),(-a,f-v),(-a,-f+v)] if cut else [(-a,-f),(a,-f),(a,f),(-a,f)])
    n=len(shape)
    pts=[(xx,yy,k) for k in (-d,0) for xx,yy in shape]
    sides=[(i,(i+1)%n,(i+1)%n+n,i+n) for i in range(n)]
    ob=mesh(pts,sides+[tuple(reversed(range(n))),tuple(range(n,n*2))],mat,(x,y,z),False,bv)
    ob.rotation_euler.z=rot
    return ob

def bolt(x,y,z,r=1.8):
    disc(x,y,z,r*1.25,.72,well,.35,32)
    disc(x,y,z+.17,r,.58,steel,.28,24)
    disc(x,y,z+.19,r*.53,.27,gun,.16,6)

def orbit(n,r,offset=0):
    for i in range(n):
        a = pi*.5-i*tau/n+offset
        yield r*cos(a),r*sin(a),a

def vesper():
    disc(0,0,0,56,9,gun,2.2,160)
    rim(0,0,.85,55.15,53.3,1.8,silver,.86)
    rim(0,0,1.02,53.1,51.9,2,brass,.4)
    disc(0,0,.74,51.8,2,gun,1.15)
    rim(0,0,1.1,51.2,49.6,.5,gun,.2)
    disc(0,0,1.5,47,2,ebony,1.25)
    for x,y,a in orbit(96,50.8):
        plate(x,y,1.2,.46,1.65,.3,steel,0,.08,a-pi*.5)
    for x,y,a in orbit(6,42,pi/6):
        plate(x,y,2.32,5.3,16,2,ebony,2,1.22,a-pi*.5)
        plate(x,y,2.42,2.75,10,.53,blue,1,.21,a-pi*.5)
        plate(x*1.185,y*1.185,1.7,3,1.6,1,brass,.25,.27,a-pi*.5)
        bolt(x*.55,y*.55,2,1.65)
    for x,y,a in orbit(6,32.4):
        disc(x,y,2.1,17.27,2.3,blue,1.1)
        rim(x,y,5.2,16.54,14.84,3.4,steel,.74)
        rim(x,y,4.54,15.2,13.7,2.4,gun,.6)
        disc(x,y,2.42,14,.6,well,.13)
    disc(0,0,2.4,12.1,1.8,blue,.64,12)
    for x,y,a in orbit(6,11.7,pi/6):
        plate(x,y,2.6,5.3,10,1,blue,1,.6,a-pi*.5)
    disc(0,0,3,9.78,1.3,ebony,.41)
    rim(0,0,4,8.54,6.4,2,gold,.72)
    disc(0,0,4,5.7,1,blue,.5,6)
    disc(0,0,4.23,3.8,.5,well,.2,6)

def cartridge():
    disc(0,0,.3,55,9,bronze,2)
    rim(0,0,3.2,53,47,6,brass,2.7)
    disc(0,0,2.6,47,5.2,gold,1.9)
    ring(0,0,[(46,2.9),(45.6,3.5),(42,3.82),(31,3.35),(26,3.2),(26,2.1)],brass)
    for r in [43,40,34,33,30]:
        rim(0,0,3.91,r,r-.48,.68,gold,.19)
    for x,y,a in orbit(48,37.3):
        plate(x,y,3.85,1,4,.8,bronze,.21,.14,a-pi*.5)
    disc(0,0,3.2,26,1.8,bronze,.78)
    disc(0,0,4.8,22,.7,brass,.34)
    ring(0,0,[(21,4.5),(20,6),(16,7.8),(7,8.8),(.02,9.4)],brass)

def gale():
    disc(0,0,1,53.2,10,gun,3.6)
    rim(0,0,3,51.3,48.5,3.1,blue,.92)
    rim(0,0,4,49.9,48.8,1.7,aqua,.49)
    disc(0,0,2,44.,1.65,ebony,1.3)
    for x,y,a in orbit(3,38,pi/3):
        plate(x,y,4,22,25,4,steel,6,2,a-pi*.5)
        plate(x,y,5.4,15,28,3,gun,4,1.7,a-pi*.5)
        bolt(x*.88,y*.88,6,3.2)
        for j in (-1,0,1):
            d=1.14+j*.083
            plate(x*d,y*d,6.1,8,1.5,1,amber,.15,.28,a-pi*.5)
    for x,y,a in orbit(3,28.7):
        disc(x,y,4,25,6,gun,1.8,16)
        rim(x,y,5,24,20.5,3,blue,.65,32)
        rim(x,y,6.3,21,17.6,3.6,silver,1.5)
        rim(x,y,7,18,16.7,2,ebony,.41)
        rim(x,y,9.6,17.4,13,3.7,steel,1.61)
        disc(x,y,5.4,13.8,1,well,.4)
        rim(x,y,7.1,13.8,12.4,3,gun,.5)
        for qx,qy,f in orbit(12,22.5):
            plate(x+qx,y+qy,5.02,1.5,3,1,well,.2,.25,f-pi*.5)
    disc(0,0,8,10,5,ebony,1,6)
    rim(0,0,9,8.6,6.3,1.2,gold,.44)
    disc(0,0,8.8,5,1,blue,.38,8)
    disc(0,0,9,2.7,1,well,.38,6)

def stack():
    # VX-9 cutaway with a recessed follower below the two columns.
    plate(0,-1,0,53,103,12,gun,7,3)
    plate(0,5,1,47,97,4,steel,5,1.8)
    plate(0,4,2.4,43,94,4,blue,4,1.55)
    plate(0,2,3,36,79,2,well,4,1.5)
    for side in [-1,1]:
        plate(20*side,2,4.3,3,83,4,silver,.51,.82)
        plate(13*side,48,4.4,16,10,4,gun,2,.7)
        plate(13*side,50,5,10,2.25,3,gold,.42,.46)
        for y in [-25,-10,5,20,33]:
            plate(24.3*side,y,1.8,4,9,2.2,ebony,.8,.9)
    plate(0,-42,4,48,10,4,steel,3,1.6)
    plate(0,-42,5,32,3,2,ebony,.65,.5)
    for x in [-1,1]:
        bolt(19*x,-42,5)
    plate(0,-51,3,63,13,7,gun,3,1.75)
    plate(0,-50.5,4,61,3.3,2,pink,.56,.4)
    plate(0,-52,6,24,9,4,steel,1.6,1.3)
    plate(0,-52,7,17,5,2,ebony,1,.75)
    plate(0,-52,7.45,12,2,2,amber,.35,.38)

def rook():
    # Copper-and-ceramic curved data drum.
    disc(0,0,2,51,8,gun,3,12)
    rim(0,0,3,48,43,3,steel,1.7,12)
    disc(0,0,4,44.4,3,ebony,1.1)
    for x,y,a in orbit(10,44,pi/10):
        plate(x,y,4.8,23,17,4,gun,4,1.74,a-pi*.5)
        plate(x*1.046,y*1.046,5.5,19,8,3,blue,2,.83,a-pi*.5)
        plate(x*1.04,y*1.04,6.5,14,3,2,rose,1,.62,a-pi*.5)
    disc(0,0,6,38,2.3,well,.75)
    rim(0,0,7,36.8,34,2,steel,.88)
    disc(0,0,6.5,24.7,1.3,blue,.77)
    rim(0,0,7.1,24.15,20.5,2,gun,.5)
    disc(0,0,7.7,19,2.2,gun,.8,8)
    rim(0,0,9.5,17,14.1,2,steel,1.2,8)
    disc(0,0,9.3,13.8,1.8,ebony,.8,8)
    for j in range(3):
        plate((j-1)*6,0,10.1,3.6,14,2,mint,.9,.34,-.184)

def tube():
    plate(0,0,-1,62,109,12,ebony,7,3)
    plate(0,0,1,55,111,3,bronze,7,1.65)
    plate(0,0,3,54,109,4,gun,6,1.25)
    for sign in (-1,1):
        plate(0,sign*50,5,52,10,3,steel,3.6,1.8)
        plate(0,sign*50,6,32,6,2,gun,1.6,1.3)
        plate(0,sign*50,6.5,24,2.4,1,gold,.3,.45)
        bolt(sign*20,50,6,1.42)
        bolt(sign*20,-50,6,1.42)
    for j in range(7):
        y=(j-3)*12.5
        plate(0,y,3.45,48,11.7,.9,well,2.1,.4)
        plate(-26.5,y,4,5.3,9.2,3.6,blue,.9,1.1)
        plate(26.5,y,4,5.3,9.2,3.6,steel,.9,1.1)
        plate(26.5,y,4.35,2.6,3.8,1,ebony,.32,.55)

def meteor():
    plate(0,0,0,81,109,13,gun,15,3.8)
    plate(0,0,1.5,76,106,5,pearl,14,2.2)
    plate(0,0,3,70,100,3,blue,11,1.4)
    plate(0,0,4,66,96,3,gun,10,1.8)
    for sign in (-1,1):
        for y in [-30,0,30]:
            x=sign*16
            disc(x,y,7,15.8,4.7,steel,.9,10)
            rim(x,y,8,14.9,12,2.4,gun,1.12)
            disc(x,y,7.15,12.6,2.7,well,.42)
        for y in [-15,15]: bolt(sign*30,y,5,2)
        plate(0,sign*50,6,26,8,6,ebony,1.7,.86)
        for j in range(4):
            plate(5.5*(j-1.5),sign*50,6.55,3.8,3.3,2,gold,.3,.52)
    for y in [-15,15]: bolt(0,y,6,2.1)

def plasma():
    disc(0,0,4,56,14,steel,3,8)
    rim(0,0,6,48,35,5,bronze,2.61,16)
    rim(0,0,8,45,36,7,brass,3.33)
    disc(0,0,10,34,6,ebony,2)
    rim(0,0,11,31,27,3,silver,1.1,8)
    disc(0,0,12,26,4,amber,1.4)
    disc(0,0,15,17,7,brass,2.2)
    disc(0,0,17,13,5,amber,1.8)

def shell():
    profile=[(0,-53),(10,-53),(13,-52),(13,-37),(11,-37),(11,46),(10,52),(0,52)]
    ob=ring(0,0,profile,ruby)
    ob.rotation_euler.y=pi*.5
    for k in range(-8,9):
        y=sin(k*.166)*11
        z=cos(k*.166)*11
        plate(6,y,z+.13,81,.54,.33,ruby,.08,.08)
    for x,r,w,mat in [(-43,13,22,brass),(-52,14.5,6,gold),(-32,12.6,3.3,gold),(47,11,6,ruby)]:
        ob=disc(0,0,w*.5,r,w,mat,1.5)
        ob.rotation_euler.y=pi*.5
        ob.location.x=x

def slug():
    ob=ring(0,0,[(0,-47),(20,-47),(22,-44),(21,10),(19,16),(0,16)],brass)
    ob.rotation_euler.y=pi*.5
    ob=ring(0,0,[(19,14),(18,24),(15,33),(9,41),(3,45),(0,45)],pink)
    ob.rotation_euler.y=pi*.5
    for x,r,w,mat in [(-43,23,6,bronze),(-31,22,4,gold),(15,20,3,bronze)]:
        ob=disc(0,0,w*.5,r,w,mat,.8)
        ob.rotation_euler.y=pi*.5
        ob.location.x=x

def link():
    plate(0,0,1,45,105,8,gun,8,3.4)
    plate(0,0,3.2,36,98,4,steel,6,1.8)
    plate(0,0,5,27,79,3,mint,4,1.3)
    plate(0,-28,5.5,26,9,2,gun,.81,.93)

def phial():
    ob=ring(0,0,[(0,-55),(19,-55),(20,-47),(17,-31),(16,30),(20,36),(16,48),(0,55)],amber)
    ob.rotation_euler.x=-pi*.5
    for y in [-45,42]:
        ob=disc(0,0,6,22,12,steel,2.25)
        ob.rotation_euler.x=-pi*.5
        ob.location.y=y

def render(name):
    for obj in list(scene.objects):
        if obj.type=='MESH':
            b.data.objects.remove(obj,do_unlink=True)
    globals()[name]()
    scene.render.filepath=os.path.join(directory,name+'.png')
    b.ops.render.render(write_still=True)

for name in args[1:]:
    render(name)
