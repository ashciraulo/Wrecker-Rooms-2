"""Run from project root with blender -b -t 2 -P tools/build_cast.py.
Model in Godot metres. Each exported object has its own joint pivot.
"""
import bpy, bmesh, math, random, os
from mathutils import Vector as V
from math import sin, cos, pi
random.seed(758)
bpy.ops.wm.read_factory_settings(use_empty=True)
mats={}
def dye(name,rgb,glow=0,metal=0):
    c=tuple((n/255)**2.2 for n in bytes.fromhex(rgb))
    mat=bpy.data.materials.new(name)
    mat.use_nodes=True
    bs=mat.node_tree.nodes.get('Principled BSDF')
    bs.inputs['Base Color'].default_value=(*c,1)
    bs.inputs['Roughness'].default_value=.83-.53*metal
    bs.inputs['Metallic'].default_value=metal
    bs.inputs['Emission Color'].default_value=(*c,1)
    bs.inputs['Emission Strength'].default_value=glow
    mats[name]=mat
    return name
ink=dye('Tar','201f20',.16)
blue=dye('Denim','363937',.13)
brass=dye('Oxide','91603c',.16,.58)
steel=dye('Pewter','887f6e',.25,.7)
coat=dye('Verdigris','79a09a',.48)
fold=dye('Oil','3d5752',.38)
pale=dye('Porcelain','d1c59c',.64)
orange=dye('Canvas','b65519',.45)
safety=dye('Tape','ffcf62',1.35)
red=dye('Alarm','ff3e0b',4)
ice=dye('Fluorescent','75f9ee',2)
skin=dye('Wax','9a7460',.14)
knuckle=dye('Bruise','705047',.1)
nail=dye('Horn','534039',.18)
leather=dye('Upholstery','643e2a',.16)
vein=dye('Vein','5a5447',.17)
def xyz(p):
    return (p[0],-p[2],p[1])
verts=[]; faces=[]; slots=[]
def surface(rings,mat):
    a=len(verts); n=len(rings[0])
    for r in rings: verts.extend(r)
    for i in range(len(rings)-1):
        for j in range(n):
            v=a+n*i+j; w=a+n*i+(j+1)%n
            faces.append((v,w,w+n,v+n));slots.append(mat)
    for base in [a,a+n*(len(rings)-1)]:
        faces.append(tuple(range(base,base+n))); slots.append(mat)
def profile(rows,m,n=16,wrinkle=0):
    # Sections (height, half-width, half-depth, horizontal offset, depth).
    rings=[]
    for i,(y,w,d,x,z) in enumerate(rows):
        r=[]
        for j in range(n):
            t=2*pi*j/n
            k=1+wrinkle*(.7*sin(t*5+i*.7)+.3*sin(7*t-i))
            r.append(V((x+w*cos(t)*k,y+wrinkle*.13*sin(3*t+i),z+d*sin(t)*k)))
        rings.append(r)
    surface(rings,m)
def pipe(rows,m,n=9):
    # Parallel sections along a bent digit, seam or cable.
    rings=[]
    for i,row in enumerate(rows):
        p=V(row[:3]); d=(V(rows[min(i+1,len(rows)-1)][:3])-V(rows[max(i-1,0)][:3])).normalized()
        if not i: u=V((1,0,0)) if abs(d.x)<.92 else V((0,0,1))
        v=d.cross(u).normalized();u=v.cross(d).normalized()
        rings.append([p+row[3]*cos(2*pi*j/n)*u+row[-1]*sin(2*pi*j/n)*v for j in range(n)])
    surface(rings,m)
def panel(outline,m,t=.008):
    surface([[V((x,y,z+k)) for x,y,z in outline] for k in (0,t)],m)
def rect(x,y,z,w,h,m,t=.009):
    panel([(x-w/2,y-h/2,z),(x+w/2,y-h/2,z),(x+w/2,y+h/2,z),(x-w/2,y+h/2,z)],m,t)
def disk(x,y,z,r,m,depth=.014):
    pipe([(x,y,z,r),(x,y,z+depth,r)],m,24)
def finish(name,pivot=(0,0,0)):
    mesh=bpy.data.meshes.new(name)
    mesh.from_pydata([xyz(v-V(pivot)) for v in verts],[],faces)
    keys=list(dict.fromkeys(slots))
    for k in keys: mesh.materials.append(mats[k])
    for p,k in zip(mesh.polygons,slots): p.material_index=keys.index(k)
    bm=bmesh.new();bm.from_mesh(mesh)
    bmesh.ops.recalc_face_normals(bm,faces=bm.faces[:])
    bmesh.ops.triangulate(bm,faces=bm.faces[:])
    bm.to_mesh(mesh);bm.free();mesh.update()
    # Baked edge wear and irregular stains survive Godot's tiny render size.
    attr=mesh.color_attributes.new(name='Weathering',type='FLOAT_COLOR',domain='POINT')
    for v in mesh.vertices:
        x,z,y=v.co
        k=min(1,.78+.09*sin(41*x+sin(y*14)*6)+.07*cos(83*z+29*y)+random.uniform(-.14,.14))
        attr.data[v.index].color=(k,k*.96,k*.9,1)
    mesh.color_attributes.active_color=attr
    obj=bpy.data.objects.new(name,mesh)
    bpy.context.collection.objects.link(obj)
    obj.location=xyz(pivot)
    verts.clear();faces.clear();slots.clear()
def export(name):
    bpy.ops.export_scene.gltf(filepath=os.path.abspath('assets/models/'+name+'.glb'),export_format='GLB',export_yup=True,export_vertex_color='ACTIVE')
    for obj in list(bpy.context.scene.objects): bpy.data.objects.remove(obj,do_unlink=True)
def boot(s,x):
    profile([(0,.094,.169,x,-.047),(.04,.099,.174,x,-.047),(.07,.096,.166,x,-.047)],ink)
    profile([(.056,.098,.163,x,-.045),(.11,.094,.165,x,-.045),(.144,.086,.12,x,-.01),(.215,.071,.079,x,.017)],blue)
    for i in range(4):rect(x,.116+i*.018,-.159+i*.018,.104,.011,steel)
def legs(tall):
    for s in (-1,1):
        x=(.117 if tall else .105)*s
        h=1.09 if tall else .92
        boot(s,x)
        profile([(y*h,w,w*1.09,x+a*s,z if tall else z*.22) for y,w,a,z in [
            (.12,.075,0,.01),(.16,.094,0,.012),(.2,.072,0,.02),(.24,.084,0,.015),
            (.37,.079,.019,-.012),(.48,.066,.031,-.085),(.51,.088,.035,-.086),
            (.54,.072,.031,-.072),(.7,.09,.006,-.023),(.94,.111,-.014,.02),(1.08,.1,-.018,.01)]],blue if tall else ink,14,.085)
        if tall:
            profile([(.26,.087,.092,x,.012),(.293,.087,.092,x,.006)],safety)
            rect(x+s*.035,.55,-.187,.106,.144,ink,.052)
            finish('LegL' if s<0 else 'LegR',(x,h,0))
def claws(x,y,z,s):
    profile([(y,.058,.047,x,z),(y-.076,.076,.043,x,z-.02),(y-.136,.066,.036,x,z-.03)],knuckle)
    for j in range(4):
        a=x+(j-1.5)*.032*s
        l=y-.3-abs(j-1.4)*.024
        pipe([(a,y-.11,z-.028,.019),(a+.013*s,y-.18,z-.06,.016),(a+.025*s,l+.04,z-.088,.014),(a+.015*s,l,z-.125,.01),(a-.012*s,l-.04,z-.154,.002)],skin)
    pipe([(x-s*.044,y-.05,z,.028),(x-s*.089,y-.114,z-.082,.019),(x-s*.084,y-.184,z-.15,.005)],knuckle)
def overtime():
    legs(True)
    profile([(1,.18,.14,0,0),(1.18,.16,.117,.015,.02),(1.29,.13,.11,.03,.015),(1.55,.216,.154,0,-.024),(1.78,.323,.202,0,-.082),(1.89,.245,.186,.01,-.119),(1.96,.094,.1,.02,-.2)],blue,20,.06)
    for s in (-1,1):
        x=s*.3
        profile([(1.86,.057,.088,x*.8,-.118),(1.8,.126,.144,x,-.09),(1.63,.112,.138,x*1.16,-.043),(1.52,.09,.104,x*1.25,-.022),(1.49,.111,.12,x*1.26,-.016),(1.43,.098,.125,x*1.29,-.01),(1.26,.071,.087,x*1.4,.04),(1.22,.093,.085,x*1.42,.032),(1.17,.076,.073,x*1.43,0),(.87,.073,.074,x*1.39,-.119),(.67,.051,.062,x*1.34,-.185)],blue,14,.08)
        profile([(1.48,.117,.132,x*1.26,-.021),(1.44,.118,.13,x*1.29,-.012)],safety)
        profile([(.72,.073,.069,x*1.34,-.173),(.652,.072,.072,x*1.34,-.19)],brass)
        claws(x*1.34,.668,-.2,s)
        finish('ArmL' if s<0 else 'ArmR',(x,1.76,-.091))
        panel([(s*x,y,z) for x,y,z in [(.16,1.86,-.265),(.289,1.8,-.196),(.21,1.51,-.148),(.195,1.31,-.088),(.21,1.03,-.111),(.087,1.082,-.19),(.025,1.02,-.18),(.041,1.59,-.247)]],orange,.043)
        for y,z in [(1.19,-.191),(1.29,-.178)]:
            panel([(.039*s,y,z),(.204*s,y-.03,z+.074),(.204*s,y,z+.074),(.039*s,y+.034,z)],safety)
        pipe([(.187*s,1.836,-.276,.023),(.14*s,1.62,-.237,.026),(.13*s,1.32,-.154,.02)],safety,6)
        pipe([(.29*s,1.76,-.19,.024),(.245*s,1.935,-.087,.02),(.089*s,2.07,-.205,.022)],brass)
    for i in range(7):rect(.004,1.38+i*.048,-.18-i*.014,.091,.021,steel)
    # A time clock bolted over the hood, with exposed teeth and a stopped dial.
    profile([(1.81,.085,.114,.017,-.21),(1.94,.14,.148,.025,-.278),(2.175,.155,.161,.042,-.291),(2.25,.12,.134,.044,-.299),(2.276,.069,.093,.046,-.298)],ink)
    x=.038
    disk(x,2.12,-.481,.175,brass,.147)
    disk(x,2.12,-.496,.148,ink)
    disk(x,2.12,-.501,.124,pale)
    for i in range(24):
        a=i*pi/12
        pipe([(x+r*sin(a),2.12+r*cos(a),-.506,.005) for r in (.088 if i%2==0 else .105,.119)],ink,5)
    for a,r in [(pi*1.325,.068),(-pi/15,.102)]:
        pipe([(x,2.12,-.511,.012),(x+sin(a)*r,2.12+cos(a)*r,-.512,.004)],ink)
    disk(x,2.12,-.525,.016,red)
    rect(x,1.953,-.467,.229,.132,ink,.116)
    rect(x,1.971,-.488,.21,.024,red)
    for i in range(10):
        a=x-.096+.021*i
        panel([(a,1.952,-.486),(a+.016,1.952,-.486),(a+.008,1.892+random.random()*.024,-.491)],steel)
    finish('PunchClock')
    export('overtime')
overtime()

def auditor():
    legs(False)
    # The coat has a flared hem, a buttoned placket and oversized lapels.
    profile([(.38,.29,.241,0,.012),(.413,.285,.233,0,.012),(.76,.246,.192,0,0),(.94,.217,.153,0,0),(1.12,.187,.126,0,0),(1.36,.229,.15,0,-.015),(1.52,.28,.135,0,.0),(1.57,.241,.127,0,0),(1.614,.086,.084,0,0)],coat,24,.053)
    panel([(-.135,1.59,-.152),(0,1.282,-.174),(.135,1.59,-.152)],ink)
    panel([(-.033,1.566,-.164),(0,1.593,-.163),(.033,1.566,-.164),(.014,1.529,-.18),(.031,1.37,-.19),(0,1.332,-.195),(-.031,1.37,-.19),(-.014,1.529,-.18)],ice)
    for s in (-1,1):
        panel([(s*x,y,z) for x,y,z in [(.119,1.63,-.126),(.205,1.489,-.109),(.118,1.473,-.161),(.165,1.436,-.145),(0,1.244,-.179)]],fold)
        pipe([(.122*s,1.61,-.14,.009),(.195*s,1.495,-.119,.007),(.113*s,1.469,-.176,.007),(.162*s,1.435,-.151,.007),(.005*s,1.253,-.187,.006)],pale)
        profile([(1.538,.061,.106,.234*s,0),(1.488,.106,.123,.255*s,0),(1.245,.083,.119,.305*s,.005),(1.178,.098,.092,.304*s,.018),(1.108,.085,.079,.297*s,.004)],coat,16,.045)
        pipe([(.308*s,1.183,0,.091),(.304*s,1.11,-.09,.1),(.271*s,1.065,-.191,.081),(.215*s,1.02,-.303,.066)],fold,14)
        pipe([(.227*s,1.03,-.27,.076),(.212*s,1.02,-.314,.068)],pale)
        pipe([(.222*s,1.03,-.287,.064),(.182*s,1.0,-.37,.05),(.146*s,.979,-.384,.043)],ink)
        for i in range(4):
            pipe([(.187*s,.95+i*.024,-.382,.014),(.153*s,.957+i*.024,-.438,.014),(.122*s,.975+i*.023,-.44,.01)],ink)
        panel([(s*.106,.851,-.17),(s*.222,.92,-.094),(s*.222,.64,-.112),(s*.12,.59,-.18)],fold)
        for y in [.51,.67,.83,1.215,1.315]:
            disk(s*.061,y,-.208 if y<1 else -.188,.015,brass)
    profile([(1.53,.086,.083,0,-.024),(1.746,.094,.088,0,-.052)],ink)
    profile([(1.628,.062,.083,0,-.075),(1.706,.107,.127,0,-.073),(1.825,.128,.137,0,-.051),(1.92,.112,.129,0,-.038),(1.959,.057,.08,0,-.048)],ink)
    # Peaked cap, brass badge, luminous spectacles.
    profile([(1.84,.147,.15,0,-.053),(1.89,.151,.162,0,-.064),(1.967,.192,.205,0,-.089),(2,.134,.15,0,-.09)],fold)
    profile([(1.857,.155,.167,0,-.061),(1.876,.155,.171,0,-.066)],brass)
    profile([(1.825,.156,.142,0,-.18),(1.845,.159,.14,0,-.178)],ink)
    disk(0,1.929,-.287,.035,pale)
    rect(0,1.775,-.222,.145,.012,brass)
    for x in [-.065,.065]:
        disk(x,1.771,-.215,.052,brass,.066)
        disk(x,1.771,-.224,.04,ice)
        disk(x,1.771,-.23,.014,ink)
    rect(0,1.047,-.407,.336,.423,brass,.04)
    rect(0,1.047,-.418,.298,.386,pale)
    rect(0,1.226,-.429,.135,.055,ink)
    for i in range(7):
        rect(0,.89+i*.042,-.424,.24,.006,knuckle)
        rect(-.08,.904+i*.042,-.426,.057,.013,ink)
    rect(.031,1.03,-.425,.005,.299,ink)
    disk(.087,.963,-.431,.036,orange)
    rect(.17,1.412,-.163,.089,.11,ink)
    rect(.17,1.409,-.173,.079,.08,pale)
    finish('Timekeeper')
    export('auditor')

def sculpt():
    # Join the palm, thumb and fingers using a voxel union, then relax the
    # outline. Keep the nails, tendons and wrist tape as separate fine details.
    idx=[i for i,k in enumerate(slots) if k==skin]
    m=bpy.data.meshes.new("Palm")
    m.from_pydata([xyz(v) for v in verts],[],[faces[i] for i in idx])
    bm=bmesh.new();bm.from_mesh(m)
    bmesh.ops.delete(bm,geom=[v for v in bm.verts if not v.link_faces],context='VERTS')
    bmesh.ops.recalc_face_normals(bm,faces=bm.faces[:])
    bm.to_mesh(m);bm.free()
    obj=bpy.data.objects.new("Palm",m)
    bpy.context.collection.objects.link(obj)
    bpy.context.view_layer.objects.active=obj
    obj.select_set(True)
    m.materials.append(mats[skin])
    m.remesh_voxel_size=.003
    bpy.ops.object.voxel_remesh()
    for kind,prop,num in [('SMOOTH','iterations',4),('DECIMATE','ratio',.18)]:
        mod=obj.modifiers.new(kind,kind)
        setattr(mod,prop,num)
        bpy.ops.object.modifier_apply(modifier=mod.name)
    for p in obj.data.polygons:p.use_smooth=True
    obj.select_set(False)
    for i in reversed(idx):
        faces.pop(i)
        slots.pop(i)

def hand():
    # Lean over the sill. The metacarpals fan outward and digits bend
    # individually at the middle and distal joints.
    pipe([(0,.091,.42,.092,.099),(0,.104,.26,.093,.082),(0,.081,.15,.073,.066),(0,.063,.039,.054,.049),(0,.052,-.054,.046,.042),(0,.036,-.106,.056,.038),(0,.007,-.147,.061,.034),(0,-.024,-.166,.071,.032),(0,-.067,-.169,.074,.029),(0,-.088,-.164,.061,.022)],skin,22)
    pipe([(0,.097,.44,.112),(0,.099,.32,.106),(0,.094,.239,.094),(0,.1,.19,.105),(0,.09,.143,.099)],blue,15)
    pipe([(0,.063,.035,.068),(0,.051,-.036,.063)],safety,24)
    for z in [.032,-.037]:
        pipe([(0,.06+z*.2,z,.068),(0,.06+z*.2,z-.006,.067)],brass,22)
    for i in range(4):
        a=(i-1.5)*.034
        y=-.075+(.008,0,-.006,.006)[i]
        length=(.096,.127,.137,.121)[i]
        b=a*1.26+.004
        c=b*1.03
        z=-.176+(.012,.004,0,.005)[i]
        r=(.013,.015,.016,.016)[i]
        tip=y-length
        pipe([(a,y+.034,z,r*1.36),(a,y,z,r*1.29),(a*1.13,y-length*.2,z-.003,r*.99),(b,y-length*.46,z-.002,r*1.08),(c,y-length*.67,z+.016,r*.91),(c,tip+.023,z+.024,r*.91),(c-.003,tip+.011,z+.04,r*.86),(c-.006,tip+.003,z+.051,r*.65),(c-.008,tip,z+.054,r*.25)],skin,12)
        pipe([(a*.45,.029,-.159,.0022),(a*.77,-.006,-.19,.0028),(a,y+.012,z-r*1.13,.003),(a,y,z-r*1.15,.002)],knuckle)
        for dy in [-.004,0,.005]:
            yy=y-length*.46+dy
            pipe([(b-.011,yy,z-r*.88,.0012),(b,yy+.002,z-r*1.21,.0013),(b+.01,yy,z-r*.91,.0012)],knuckle,6)
        panel([(c-.009,tip+.028,z+.006),(c+.009,tip+.028,z+.006),(c+.007,tip+.011,z+.025),(c-.007,tip+.011,z+.025)],nail,.002)
    pipe([(.042,-.007,-.148,.027),(.068,-.038,-.143,.025),(.083,-.06,-.133,.02),(.088,-.086,-.116,.019),(.086,-.109,-.101,.016),(.075,-.127,-.094,.014),(.069,-.132,-.096,.007)],skin,14)
    pipe([(-.023,.029,-.157,.002),(-.033,.006,-.189,.002),(-.022,-.019,-.202,.002),(-.026,-.048,-.201,.001)],vein,6)
    for i in range(14):
        a=i*.25-1.65
        pipe([(.069*sin(a),.06+.068*cos(a),z,.0016+(i%3)*.0006) for z in [-.021,.015]],ink,5)
    sculpt()
    finish('Worker')
    export('worker')
auditor()
hand()

def upholstery():
    # Concave seat back, rolled piping and a rib pattern pressed into the hide.
    rows=[(-.39,.216,-.07),(-.21,.24,-.09),(-.03,.233,-.13),(.12,.25,-.16),(.215,.237,-.183),(.272,.164,-.209),(.293,.125,-.21)]
    rings=[]
    for y,w,x in rows:
        rings.append([V((x+d,y,z*w+.435)) for d,z in [(.026,-1),(.128,-.95),(.124,-.82),(.069,-.67),(.076,-.3),(.071,0),(.076,.3),(.069,.67),(.124,.82),(.128,.95),(.026,1),(-.074,.91),(-.085,-.91)]])
    surface(rings,leather)
    for s in [-1,1]:
        pipe([(x+.129,y,.435+s*w*.92,.007) for y,w,x in rows],brass)
        pipe([(-.205,.244,.435+s*.068,.013),(-.214,.37,.435+s*.068,.013)],steel)
        for i in range(9):
            y=.182-.044*i
            x=-.073+.27*(.182-y)
            pipe([(x,y,.435+s*.011,.015),(x+.026,y+.017,.435+s*.09,.019),(x+.035,y+.008,.435+s*.168,.017),(x+.041,y-.044,.435+s*.209,.011),(x+.035,y-.069,.435+s*.225,.004)],knuckle,10)
    profile([(.311,.058,.096,-.21,.435),(.332,.082,.139,-.21,.435),(.423,.084,.147,-.227,.435),(.445,.053,.117,-.227,.435)],leather)
    finish('Seat')
    export('seat')
upholstery()

# Keep a native, editable cast sheet outside Godot's import path.
for asset,offset in [('overtime',(-.8,0,0)),('auditor',(.8,0,0)),('seat',(0,-.15,1)),('worker',(.04,-.15,1))]:
    bpy.ops.import_scene.gltf(filepath=os.path.abspath('assets/models/'+asset+'.glb'))
    for obj in bpy.context.selected_objects:
        if obj.parent is None: obj.location+=V(offset)
bpy.context.scene.name='Payroll'
os.makedirs('build',exist_ok=True)
bpy.ops.wm.save_as_mainfile(filepath=os.path.abspath('build/WreckerRooms-Cast.blend'),compress=True)
