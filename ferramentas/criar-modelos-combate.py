# Executar: blender -b --factory-startup --python ferramentas/criar-modelos-combate.py
import bpy, bmesh, math, os
from mathutils import Vector, Matrix, Quaternion

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, 'presa', 'assets', 'visual')

def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.context.scene.render.fps = 24

def g(x, y, z):
    # Coordenadas do Godot para coordenadas do Blender.
    return Vector((x, -z, y))

def linear(c):
    return c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4

def rgb(h):
    return tuple(linear(int(h[i:i+2], 16) / 255) for i in (0, 2, 4))

MATS = {}
def mat(name, color, metal=0.0, rough=0.7):
    if name in MATS:
        try:
            if MATS[name].name:
                return MATS[name]
        except ReferenceError:
            pass
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    p = m.node_tree.nodes.get('Principled BSDF')
    c = (*rgb(color), 1)
    p.inputs['Base Color'].default_value = c
    p.inputs['Metallic'].default_value = metal
    p.inputs['Roughness'].default_value = rough
    m.diffuse_color = c
    MATS[name] = m
    return m

def finish(o, name, material, bevel=0):
    o.name = name
    bpy.context.view_layer.objects.active = o
    o.select_set(True)
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    if bevel:
        mod = o.modifiers.new('Bordas', 'BEVEL')
        mod.width = bevel
        mod.segments = 2
        bpy.ops.object.modifier_apply(modifier=mod.name)
    if material:
        o.data.materials.append(material)
    o.select_set(False)
    return o

def box(name, pos, size, material, bevel=0.003, rot=None):
    bpy.ops.object.select_all(action='DESELECT')
    bpy.ops.mesh.primitive_cube_add(size=1, location=g(*pos))
    o = bpy.context.object
    o.scale = (size[0], size[2], size[1])
    if rot:
        o.rotation_euler = rot
    return finish(o, name, material, bevel)

def ellipsoid(name, pos, size, material, segments=20):
    bpy.ops.object.select_all(action='DESELECT')
    bpy.ops.mesh.primitive_uv_sphere_add(segments=segments, ring_count=12, radius=1, location=g(*pos))
    o = bpy.context.object
    o.scale = (size[0], size[2], size[1])
    finish(o, name, material)
    for p in o.data.polygons:
        p.use_smooth = True
    return o

def cylinder(name, a, b, r1, r2, material, vertices=16):
    bpy.ops.object.select_all(action='DESELECT')
    A, B = g(*a), g(*b)
    d = B - A
    bpy.ops.mesh.primitive_cylinder_add(vertices=vertices, radius=1, depth=1, location=(A+B)/2)
    o = bpy.context.object
    for v in o.data.vertices:
        r = r2 if v.co.z > 0 else r1
        v.co.x *= r
        v.co.y *= r
        v.co.z *= d.length
    o.rotation_mode = 'QUATERNION'
    o.rotation_quaternion = Vector((0, 0, 1)).rotation_difference(d.normalized())
    finish(o, name, material)
    for p in o.data.polygons:
        p.use_smooth = len(p.vertices) == 4
    return o

def profile(name, points, width, material, bevel=0.002):
    # Perfil no plano (z, y) do Godot, extrudado em x.
    n = len(points)
    verts = [g(-width/2, y, z) for z, y in points] + [g(width/2, y, z) for z, y in points]
    faces = [tuple(range(n-1, -1, -1)), tuple(range(n, 2*n))]
    for i in range(n):
        j = (i+1) % n
        faces.append((i, j, n+j, n+i))
    me = bpy.data.meshes.new(name)
    me.from_pydata(verts, [], faces)
    me.update()
    bm = bmesh.new()
    bm.from_mesh(me)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(me)
    bm.free()
    o = bpy.data.objects.new(name, me)
    bpy.context.collection.objects.link(o)
    bpy.ops.object.select_all(action='DESELECT')
    return finish(o, name, material, bevel)

def join(objects, name):
    bpy.ops.object.select_all(action='DESELECT')
    for o in objects:
        o.select_set(True)
    bpy.context.view_layer.objects.active = objects[0]
    bpy.ops.object.join()
    o = objects[0]
    o.name = name
    return o

def export_weapon(name, objects):
    o = join(objects, name)
    bpy.context.scene.cursor.location = (0, 0, 0)
    bpy.ops.object.origin_set(type='ORIGIN_CURSOR')
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    bpy.ops.export_scene.gltf(filepath=os.path.join(OUT, name + '.glb'), export_format='GLB', use_selection=True, export_animations=False)

def weapons():
    reset()
    MATS.clear()
    steel = mat('Aço escuro', '55595b', .65, .38)
    light = mat('Aço gasto', '929594', .75, .32)
    black = mat('Polímero preto', '242321', .05, .75)
    grip = mat('Cabo', '49382b', 0, .85)
    parts = []
    parts.append(profile('Ferrolho', [(-.035,.012),(-.035,.061),(-.025,.073),(.235,.073),(.25,.061),(.25,.012)], .058, steel, .004))
    parts.append(box('Janela de ejeção', (0,.071,.075), (.035,.006,.065), black, .001))
    parts.append(box('Armação', (0,.002,.09), (.05,.027,.255), black, .004))
    parts.append(profile('Empunhadura', [(-.025,.005),(.035,.005),(.018,-.12),(-.052,-.12),(-.043,-.06)], .052, grip, .006))
    parts.append(box('Base do carregador', (0,-.122,-.017), (.061,.016,.078), black, .003))
    parts.append(cylinder('Cano', (0,.039,.235), (0,.039,.265), .017,.017,light))
    parts.append(cylinder('Boca do cano', (0,.039,.264), (0,.039,.267), .009,.009,black))
    for i in range(6):
        for side in [-1,1]:
            parts.append(box('Serrilha', (side*.0295,.041,-.018+i*.009), (.003,.043,.0035), black, .0005))
    for side in [-1,1]:
        for i in range(4):
            parts.append(box('Ranhura do cabo', (side*.0265,-.025-i*.022,-.006-i*.006), (.004,.006,.047), black,.001))
        parts.append(box('Trava', (side*.029,.002,.025), (.008,.012,.035),light,.002))
    parts.append(box('Massa de mira', (0,.079,.222), (.009,.014,.014),light,.001))
    for side in [-1,1]:
        parts.append(box('Alça de mira', (side*.014,.079,-.018), (.012,.014,.014),black,.001))
    guard = [(.032,-.008),(.036,-.052),(.055,-.065),(.105,-.06),(.12,-.04),(.12,-.008)]
    for i in range(len(guard)-1):
        a,b=guard[i],guard[i+1]
        parts.append(cylinder('Guarda-mato',(0,a[1],a[0]),(0,b[1],b[0]),.006,.006,black,8))
    parts.append(cylinder('Gatilho',(0,-.008,.061),(0,-.043,.052),.005,.004,light,8))
    parts.append(profile('Cão',[(-.032,.025),(-.052,.052),(-.047,.064),(-.025,.043)],.018,steel,.002))
    export_weapon('pistola', parts)

    reset()
    MATS.clear()
    steel=mat('Lâmina','b8bec0',.8,.28)
    edge=mat('Fio da lâmina','e0e2dc',.8,.2)
    wood=mat('Madeira escura','593c28',0,.65)
    dark=mat('Metal escuro','454744',.6,.45)
    parts=[]
    parts.append(cylinder('Cabo',(0,-.105,0),(0,.035,0),.025,.029,wood,12))
    for y in [-.085,-.045,-.005,.025]:
        parts.append(cylinder('Anel do cabo',(0,y-.005,0),(0,y+.005,0),.029,.029,dark,12))
    parts.append(ellipsoid('Pomo',(0,-.11,0),(.03,.018,.03),dark,12))
    parts.append(box('Guarda',(0,.043,0),(.13,.022,.043),dark,.006))
    # Lâmina com seção em losango e ponta curva.
    sections=[(.055,-.036,.036),(.13,-.037,.035),(.22,-.034,.030),(.285,-.025,.012),(.345,-.002,-.002)]
    verts=[]
    for y,l,r in sections:
        mid=(l+r)/2
        verts += [g(l,y,0),g(mid,y,.009),g(r,y,0),g(mid,y,-.009)]
    faces=[(3,2,1,0)]
    for i in range(len(sections)-1):
        for j in range(4):
            faces.append((i*4+j,i*4+(j+1)%4,(i+1)*4+(j+1)%4,(i+1)*4+j))
    faces.append(tuple(range(len(verts)-4,len(verts))))
    me=bpy.data.meshes.new('Lâmina')
    me.from_pydata(verts,[],faces)
    me.update()
    bm=bmesh.new(); bm.from_mesh(me)
    bmesh.ops.recalc_face_normals(bm,faces=bm.faces)
    bm.to_mesh(me); bm.free()
    o=bpy.data.objects.new('Lâmina',me)
    bpy.context.collection.objects.link(o)
    me.materials.append(steel); me.materials.append(edge)
    for p in me.polygons:
        if p.index>0 and (p.index-1)%4 in (1,2):
            p.material_index=1
    parts.append(o)
    for side in [-1,1]:
        for y in [-.065,-.025,.01]:
            parts.append(cylinder('Rebite',(side*.024,y,0),(side*.030,y,0),.006,.006,steel,10))
    export_weapon('faca',parts)


def smooth(t):
    t=max(0.0,min(1.0,t))
    return t*t*(3-2*t)

def bone_pos(arm, name):
    return arm.matrix_world @ arm.pose.bones[name].head

def rotate_world(arm, name, q):
    pb=arm.pose.bones[name]
    m=arm.matrix_world @ pb.matrix
    pos=m.translation.copy()
    r=q.to_matrix().to_4x4()
    new=Matrix.Translation(pos) @ r @ Matrix.Translation(-pos) @ m
    pb.matrix=arm.matrix_world.inverted() @ new
    bpy.context.view_layer.update()

def aim_bone(arm, name, child, target):
    a=bone_pos(arm,name)
    b=bone_pos(arm,child)
    if (b-a).length<1e-6 or (target-a).length<1e-6:
        return
    q=(b-a).normalized().rotation_difference((target-a).normalized())
    rotate_world(arm,name,q)

def ik(arm, side, target, pole):
    upper='upperarm01.'+side
    lower='lowerarm01.'+side
    wrist='wrist.'+side
    A=bone_pos(arm,upper); B=bone_pos(arm,lower); C=bone_pos(arm,wrist)
    l1=(B-A).length; l2=(C-B).length
    d=(target-A)
    direction=d.normalized()
    dist=max(abs(l1-l2)+.002,min(d.length,l1+l2-.002))
    x=(l1*l1-l2*l2+dist*dist)/(2*dist)
    h=math.sqrt(max(0,l1*l1-x*x))
    perp=pole-direction*pole.dot(direction)
    perp.normalize()
    elbow=A+direction*x+perp*h
    aim_bone(arm,upper,lower,elbow)
    aim_bone(arm,lower,wrist,A+direction*dist)

ARMS=['upperarm01.R','lowerarm01.R','wrist.R','upperarm01.L','lowerarm01.L','wrist.L']

def set_pose(arm, pose):
    for n in ARMS:
        pb=arm.pose.bones[n]
        pb.rotation_mode='QUATERNION'
        pb.rotation_quaternion=pose[n][0]
        pb.location=pose[n][1]

def get_pose(arm):
    return {n:(arm.pose.bones[n].rotation_quaternion.copy(),arm.pose.bones[n].location.copy()) for n in ARMS}

def create_animations(arm):
    scene=bpy.context.scene
    idle=next(a for a in bpy.data.actions if a.name.startswith('Idle'))
    arm.animation_data.action=idle
    scene.frame_set(0)
    bpy.context.view_layer.update()
    base_all={pb.name:(pb.rotation_quaternion.copy(),pb.location.copy(),pb.scale.copy()) for pb in arm.pose.bones}
    base=get_pose(arm)

    def make(kind, t):
        for pb in arm.pose.bones:
            q,l,s=base_all[pb.name]
            pb.rotation_quaternion=q; pb.location=l; pb.scale=s
        bpy.context.view_layer.update()

        def pose(state, recoil=0.0):
            set_pose(arm,base)
            bpy.context.view_layer.update()
            if state=='guardada':
                return get_pose(arm)
            shoulder=bone_pos(arm,'upperarm01.R')
            length=(bone_pos(arm,'lowerarm01.R')-shoulder).length+(bone_pos(arm,'wrist.R')-bone_pos(arm,'lowerarm01.R')).length
            if state=='baixa':
                right=shoulder+g(-.045,-length*.67,length*.43)
                left=bone_pos(arm,'upperarm01.L')+g(.035,-length*.78,length*.18)
                direction=g(0,-.72,.69).normalized()
            elif state=='cintura':
                right=g(-.25,1.02,.08)
                left=bone_pos(arm,'upperarm01.L')+g(.06,-length*.85,.02)
                direction=g(0,-.9,.35).normalized()
            else:
                direction=g(0,.16*recoil,1).normalized()
                right=shoulder+g(.06,-.015,length*(.90-.13*recoil))+g(0,.035*recoil,0)
                left=right+g(.055,-.035,-.04)
            ik(arm,'R',right,g(-1,-.6,-.15))
            ik(arm,'L',left,g(1,-.6,-.15))
            pb=arm.pose.bones['wrist.R']
            current=(arm.matrix_world.to_3x3() @ pb.matrix.to_3x3() @ Vector((0,1,0))).normalized()
            rotate_world(arm,'wrist.R',current.rotation_difference(direction))
            return get_pose(arm)

        def blend(a,b,w):
            out={}
            for n in ARMS:
                qa,la=a[n]; qb,lb=b[n]
                if qa.dot(qb)<0:
                    qb=-qb
                out[n]=(qa.slerp(qb,w),la.lerp(lb,w))
            return out

        if kind=='PistolaBaixa':
            return pose('baixa')
        if kind=='PistolaMirar':
            return blend(pose('baixa'),pose('mira'),smooth(t))
        if kind=='PistolaAtirar':
            recoil=math.sin(min(1,t/.22)*math.pi/2) if t<.22 else (1-smooth((t-.22)/.78))
            return pose('mira',recoil)
        if kind=='PistolaGuardar':
            if t<.5:
                return blend(pose('baixa'),pose('cintura'),smooth(t*2))
            return blend(pose('cintura'),pose('guardada'),smooth((t-.5)*2))
        if kind=='PistolaSacar':
            if t<.5:
                return blend(pose('guardada'),pose('cintura'),smooth(t*2))
            return blend(pose('cintura'),pose('baixa'),smooth((t-.5)*2))

    # Guarda as ações originais nas trilhas NLA.
    arm.animation_data.action=None
    for tr in list(arm.animation_data.nla_tracks):
        tr.mute=True

    clips=[('PistolaBaixa',24),('PistolaMirar',12),('PistolaAtirar',12),('PistolaGuardar',12),('PistolaSacar',12)]
    for name,end in clips:
        frames=[]
        for f in range(end+1):
            frames.append((f,make(name,f/end)))
        action=bpy.data.actions.new(name)
        action.use_fake_user=True
        arm.animation_data.action=action
        previous={}
        for f,p in frames:
            for n in ARMS:
                pb=arm.pose.bones[n]
                q=p[n][0].copy()
                if n in previous and previous[n].dot(q)<0:
                    q=-q
                previous[n]=q.copy()
                pb.rotation_quaternion=q
                pb.keyframe_insert(data_path='rotation_quaternion',frame=f,group=n)
        track=arm.animation_data.nla_tracks.new()
        track.name=name
        strip=track.strips.new(name,0,action)
        strip.name=name
        track.mute=True
        arm.animation_data.action=None

    for pb in arm.pose.bones:
        q,l,s=base_all[pb.name]
        pb.rotation_quaternion=q; pb.location=l; pb.scale=s
    scene.frame_set(0)

def customize_bandit(arm, body):
    # Recolore o casaco e o cachecol, preservando as variações do tecido.
    me=body.data
    colors=me.color_attributes.active_color
    uv=me.uv_layers.active.data
    for loop in me.loops:
        u=uv[loop.index].uv.x
        category=int(math.floor(u*16+.5))
        c=colors.data[loop.index].color
        lum=.299*c[0]+.587*c[1]+.114*c[2]
        if category==4:
            k=.65+lum*1.1
            colors.data[loop.index].color=tuple(min(1,v*k) for v in rgb('8e3027'))+(1,)
        elif category==12:
            k=.65+lum*1.3
            colors.data[loop.index].color=tuple(min(1,v*k) for v in rgb('343434'))+(1,)
        elif category in (8,9):
            k=.6+lum*1.2
            colors.data[loop.index].color=tuple(min(1,v*k) for v in rgb('4b4438'))+(1,)

    dark=mat('Tecido escuro','30302e')
    leather=mat('Couro','60432d')
    brass=mat('Latão','a58b51',.5,.5)
    red=mat('Casaco vermelho','8e3027')
    accessories=[]

    def add(o,bone,color,category=5):
        accessories.append((o,bone,color,category))

    # Gorro de lã com dobra.
    add(ellipsoid('Gorro',(0,1.805,-.035),(.119,.105,.132),dark),'head','3b3b38')
    add(cylinder('Dobra do gorro',(0,1.755,-.035),(0,1.805,-.035),.123,.121,dark,24),'head','292927')
    # A dobra precisa acompanhar a profundidade da cabeça.
    brim=accessories[-1][0]
    for v in brim.data.vertices:
        v.co.y *= 1.10

    add(cylinder('Lenço no pescoço',(0,1.515,.005),(0,1.585,.015),.105,.087,dark,20),'neck01','292927')
    add(ellipsoid('Lenço frontal',(0,1.49,.145),(.095,.09,.035),dark),'spine01','292927')

    # Correia diagonal sobre o peito e as costas.
    front=[(-.16,1.50,.105),(-.10,1.43,.205),(0,1.31,.245),(.10,1.18,.225),(.18,1.04,.16)]
    back=[(-.16,1.50,-.10),(-.08,1.40,-.16),(0,1.28,-.16),(.10,1.15,-.14),(.18,1.04,-.10)]
    for path in [front,back]:
        for i in range(len(path)-1):
            add(cylinder('Correia',path[i],path[i+1],.027,.027,leather,8),'spine02','60432d')
    for i in range(5):
        t=i/4
        x=-.09+t*.18
        y=1.41-t*.25
        z=.225+.025*math.sin(t*math.pi)
        add(cylinder('Cartucho',(x-.025,y-.018,z+.025),(x+.025,y+.018,z+.025),.012,.012,brass,10),'spine02','a58b51')

    for side,suffix in [(1,'L'),(-1,'R')]:
        add(ellipsoid('Ombreira',(side*.225,1.465,.015),(.105,.045,.13),leather),'clavicle.'+suffix,'60432d')
        add(box('Bolsa do cinto',(side*.235,1.00,.015),(.075,.13,.12),leather,.015),'root','60432d')
        add(box('Aba da bolsa',(side*.24,1.055,.015),(.082,.035,.13),dark,.008),'root','34302a')
    add(box('Coldre',(-.245,.88,.10),(.065,.20,.10),dark,.015),'upperleg01.R','302b26')
    add(box('Fivela',(0,1.015,.178),(.065,.05,.018),brass,.006),'root','a58b51')

    # Joelheiras.
    for side,suffix in [(1,'L'),(-1,'R')]:
        add(ellipsoid('Joelheira',(side*.165,.535,.105),(.075,.09,.045),dark),'lowerleg01.'+suffix,'343330')

    prepared=[]
    for o,bone,color,category in accessories:
        bpy.ops.object.select_all(action='DESELECT')
        o.select_set(True)
        bpy.context.view_layer.objects.active=o
        bpy.ops.object.transform_apply(location=True,rotation=True,scale=True)
        mesh=o.data
        mesh.materials.clear()
        for m in body.data.materials:
            mesh.materials.append(m)
        for p in mesh.polygons:
            p.material_index=1
        if not mesh.uv_layers:
            mesh.uv_layers.new(name='UVMap')
        mesh.color_attributes.new(name='Color',type='BYTE_COLOR',domain='CORNER')
        layer=mesh.uv_layers.active
        layer.name='UVMap'
        col=mesh.color_attributes['Color']
        c=(*rgb(color),1)
        for loop in mesh.loops:
            layer.data[loop.index].uv=(category/16.0,.5)
            col.data[loop.index].color=c
        mesh.color_attributes.active_color=col
        vg=o.vertex_groups.new(name=bone)
        vg.add(list(range(len(mesh.vertices))),1.0,'REPLACE')
        prepared.append(o)

    bpy.ops.object.select_all(action='DESELECT')
    body.select_set(True)
    for o in prepared:
        o.select_set(True)
    bpy.context.view_layer.objects.active=body
    bpy.ops.object.join()
    body.name='bandido_Mesh'
    body.data.color_attributes.active_color=body.data.color_attributes['Color']

def characters():
    for bandit in [False,True]:
        reset()
        MATS.clear()
        bpy.ops.import_scene.gltf(filepath=os.path.join(OUT,'protagonista.glb'))
        arm=next(o for o in bpy.data.objects if o.type=='ARMATURE')
        body=bpy.data.objects['protagonista_Mesh']
        for o in list(bpy.data.objects):
            if o not in (arm,body):
                bpy.data.objects.remove(o,do_unlink=True)
        create_animations(arm)
        if bandit:
            arm.data.pose_position='REST'
            bpy.context.view_layer.update()
            customize_bandit(arm,body)
            arm.data.pose_position='POSE'
            arm.name='bandido'
        bpy.ops.object.select_all(action='DESELECT')
        arm.select_set(True)
        if bandit:
            body.select_set(True)
        bpy.context.view_layer.objects.active=arm
        name='bandido' if bandit else 'animacoes-pistola'
        bpy.ops.export_scene.gltf(
            filepath=os.path.join(OUT,name+'.glb'),
            export_format='GLB',
            use_selection=True,
            export_animations=True,
            export_animation_mode='NLA_TRACKS',
            export_force_sampling=True,
            export_yup=True,
        )

def preservar_locomocao():
    # Mantém exatamente os ciclos originais de repouso, caminhada e corrida.
    import json, struct, copy

    def ler(path):
        data=open(path,'rb').read()
        n=struct.unpack_from('<I',data,12)[0]
        doc=json.loads(data[20:20+n])
        size=struct.unpack_from('<I',data,20+n)[0]
        return doc,data[28+n:28+n+size]

    original,ob=ler(os.path.join(OUT,'protagonista.glb'))
    path=os.path.join(OUT,'bandido.glb')
    doc,db=ler(path)
    binary=bytearray(db)
    nodes={n.get('name'):i for i,n in enumerate(doc['nodes'])}
    copied={}

    def copiar(index):
        if index in copied:
            return copied[index]
        acc=copy.deepcopy(original['accessors'][index])
        view=copy.deepcopy(original['bufferViews'][acc['bufferView']])
        start=view.get('byteOffset',0)
        while len(binary)%4:
            binary.append(0)
        view['byteOffset']=len(binary)
        binary.extend(ob[start:start+view['byteLength']])
        acc['bufferView']=len(doc['bufferViews'])
        doc['bufferViews'].append(view)
        copied[index]=len(doc['accessors'])
        doc['accessors'].append(acc)
        return copied[index]

    for src in original['animations']:
        if src['name'] not in ('Idle','Walk','Run'):
            continue
        anim=copy.deepcopy(src)
        for sampler in anim['samplers']:
            sampler['input']=copiar(sampler['input'])
            sampler['output']=copiar(sampler['output'])
        for channel in anim['channels']:
            name=original['nodes'][channel['target']['node']]['name']
            channel['target']['node']=nodes[name]
        for i,existing in enumerate(doc['animations']):
            if existing['name']==src['name']:
                doc['animations'][i]=anim
                break

    while len(binary)%4:
        binary.append(0)
    doc['buffers'][0]['byteLength']=len(binary)
    js=json.dumps(doc,separators=(',',':')).encode()
    js+=b' '*((-len(js))%4)
    total=12+8+len(js)+8+len(binary)
    with open(path,'wb') as f:
        f.write(struct.pack('<III',0x46546c67,2,total))
        f.write(struct.pack('<II',len(js),0x4e4f534a)+js)
        f.write(struct.pack('<II',len(binary),0x004e4942)+binary)


if __name__ == '__main__':
    weapons()
    characters()
    preservar_locomocao()
