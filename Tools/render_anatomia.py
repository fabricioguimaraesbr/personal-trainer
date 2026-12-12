"""Render do Z-Anatomy (CC BY-SA 4.0) para o app Treino: corpo em argila de frente/costas
e uma máscara por grupo muscular. Abre o .blend só como dados (scripts desligados)."""
import bpy, sys, math, os, re

args = sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else []
RES_H = int(args[0]) if args else 1200
SAMPLES = int(args[1]) if len(args) > 1 else 48
ONLY = args[2] if len(args) > 2 else 'all'   # all | base
KEY = float(args[3]) if len(args) > 3 else 250
OUT = '/home/claude/zaw/out'
os.makedirs(OUT, exist_ok=True)

bpy.ops.wm.open_mainfile(filepath='/home/claude/za/tpl/Z-Anatomy/Startup.blend', load_ui=False, use_scripts=False)
scene = bpy.context.scene
vl = bpy.context.view_layer

# só a coleção de músculos
for lc in vl.layer_collection.children:
    lc.exclude = lc.name != '4: Muscular system'
    lc.hide_viewport = False
musc_lc = next(lc for lc in vl.layer_collection.children if lc.name == '4: Muscular system')
def unhide(lc):
    lc.hide_viewport = False; lc.exclude = False
    lc.collection.hide_render = False; lc.collection.hide_viewport = False
    for c in lc.children: unhide(c)
unhide(musc_lc)

SKIP = re.compile(r'bursa|fascia|sheath|retinacul|aponeuros|ligament|tendon|septum|\.j$|\.j\.', re.I)
GROUPS = [
    ('posterior', r'biceps femoris|semitendinosus|semimembranosus'),
    ('peito', r'pectoralis major|pectoralis minor'),
    ('ombros', r'deltoid'),
    ('biceps', r'biceps brachii|brachialis muscle|coracobrachialis'),
    ('triceps', r'triceps brachii'),
    ('abdomen', r'rectus abdominis|abdominal oblique'),
    ('costas', r'latissimus|trapezius|rhomboid|teres major|teres minor|infraspinatus|erector spinae|iliocostalis|longissimus|spinalis'),
    ('quadriceps', r'rectus femoris|vastus'),
    ('gluteos', r'gluteus'),
    ('panturrilha', r'gastrocnemius|soleus'),
]

meshes = []
for o in list(musc_lc.collection.all_objects):
    o.hide_render = True
    o.hide_set(False)
    if o.type != 'MESH' or SKIP.search(o.name):
        continue
    if len(o.data.polygons) == 0:
        continue
    o.hide_render = False
    o.hide_viewport = False
    meshes.append(o)
for o in bpy.data.objects:
    if o not in meshes and o.type in {'MESH', 'CURVE', 'FONT', 'SURFACE', 'META', 'GPENCIL', 'GREASEPENCIL'}:
        o.hide_render = True

def group_of(o):
    n = o.name.lower()
    for g, pat in GROUPS:
        if re.search(pat, n):
            return g
    return None
for o in meshes:
    for m in o.modifiers:
        if m.type == 'SUBSURF': m.render_levels = min(m.render_levels, 1)
        if m.type == 'WIREFRAME': o.hide_render = True
meshes = [o for o in meshes if not o.hide_render]
scene.render.use_freestyle = False
# cabeça: troca os músculos da face por uma cabeça lisa de manequim
from mathutils import Vector
def center(o):
    cs = [o.matrix_world @ Vector(c) for c in o.bound_box]
    return sum(cs, Vector()) / 8, min(c.z for c in cs), max(c.z for c in cs), min(c.y for c in cs), max(c.y for c in cs)
HEAD_Z = float(args[4]) if len(args) > 4 else 1.50
head = [o for o in meshes if center(o)[0].z > HEAD_Z and group_of(o) is None]
for o in head: o.hide_render = True
meshes = [o for o in meshes if not o.hide_render]
zs = [center(o) for o in head]
z0, z1 = min(c[1] for c in zs), max(c[2] for c in zs); y0, y1 = min(c[3] for c in zs), max(c[4] for c in zs)
print('head', len(head), round(z0,3), round(z1,3), round(y0,3), round(y1,3), flush=True)
bpy.ops.mesh.primitive_uv_sphere_add(segments=64, ring_count=32, radius=1)
HEAD = bpy.context.active_object
HEAD.location = (0, (y0 + y1) / 2 + 0.005, 1.60)
HEAD.scale = (0.076, 0.095, 0.106)
bpy.ops.object.shade_smooth()
meshes.append(HEAD)
scene.render.use_sequencer = False
scene.render.use_compositing = False
print('músculos renderizados:', len(meshes), flush=True)
print({g: sum(1 for o in meshes if group_of(o) == g) for g, _ in GROUPS}, flush=True)

# materiais
def mat_clay():
    m = bpy.data.materials.new('clay'); m.use_nodes = True
    b = m.node_tree.nodes['Principled BSDF']
    b.inputs['Base Color'].default_value = (0.78, 0.78, 0.81, 1)
    b.inputs['Roughness'].default_value = 0.5
    if 'Coat Weight' in b.inputs: b.inputs['Coat Weight'].default_value = 0.08
    return m
def mat_emit():
    m = bpy.data.materials.new('white'); m.use_nodes = True
    nt = m.node_tree; nt.nodes.clear()
    e = nt.nodes.new('ShaderNodeEmission'); e.inputs['Strength'].default_value = 1
    o = nt.nodes.new('ShaderNodeOutputMaterial'); nt.links.new(e.outputs[0], o.inputs[0])
    return m
def mat_hold():
    m = bpy.data.materials.new('hold'); m.use_nodes = True
    nt = m.node_tree; nt.nodes.clear()
    h = nt.nodes.new('ShaderNodeHoldout')
    o = nt.nodes.new('ShaderNodeOutputMaterial'); nt.links.new(h.outputs[0], o.inputs[0])
    return m
CLAY, WHITE, HOLD = mat_clay(), mat_emit(), mat_hold()

def assign(fn):
    for o in meshes:
        o.data = o.data.copy() if o.data.users > 1 else o.data
        o.data.materials.clear()
        o.data.materials.append(fn(o))
        for p in o.data.polygons: p.use_smooth = True

# limpa luzes/câmeras do arquivo
for o in list(bpy.data.objects):
    if o.type in {'LIGHT', 'CAMERA'}:
        bpy.data.objects.remove(o, do_unlink=True)

cam_data = bpy.data.cameras.new('cam'); cam_data.type = 'ORTHO'; cam_data.ortho_scale = 1.92
cam = bpy.data.objects.new('cam', cam_data); scene.collection.objects.link(cam); scene.camera = cam

TARGET = bpy.data.objects.new('target', None); scene.collection.objects.link(TARGET); TARGET.location = (0, 0, 1.0)
def light(name, loc, energy, size, color=(1, 1, 1)):
    d = bpy.data.lights.new(name, 'AREA'); d.energy = energy; d.color = color; d.size = size
    o = bpy.data.objects.new(name, d); o.location = loc
    c = o.constraints.new('TRACK_TO'); c.target = TARGET; c.track_axis = 'TRACK_NEGATIVE_Z'; c.up_axis = 'UP_Y'
    scene.collection.objects.link(o)

world = scene.world or bpy.data.worlds.new('w'); scene.world = world
world.use_nodes = True
world.node_tree.nodes['Background'].inputs['Color'].default_value = (0.5, 0.5, 0.55, 1)
world.node_tree.nodes['Background'].inputs['Strength'].default_value = 0.15

scene.render.engine = 'CYCLES'
scene.cycles.device = 'CPU'
scene.render.film_transparent = True
scene.render.resolution_y = RES_H
scene.render.resolution_x = int(RES_H * 100 / 220)
scene.render.resolution_percentage = 100
scene.render.image_settings.file_format = 'PNG'
scene.render.image_settings.color_mode = 'RGBA'
scene.view_settings.view_transform = 'AgX'
scene.view_settings.look = 'None'
scene.view_settings.exposure = 0
CZ = 0.86
def setup_view(front):
    s = -1 if front else 1          # lado da câmera no eixo Y
    cam.location = (0, 6 * s, CZ)
    cam.rotation_euler = (math.radians(90), 0, 0 if front else math.radians(180))
    for o in list(bpy.data.objects):
        if o.type == 'LIGHT':
            bpy.data.objects.remove(o, do_unlink=True)
    light('key', (-1.8, 3.2 * s, 2.6), KEY, 1.8)
    light('fill', (2.4, 2.6 * s, 1.2), KEY * 0.35, 2.5)
    light('rim', (1.2, -3.0 * s, 2.2), KEY * 1.1, 1.5, (0.85, 0.82, 1.0))

def render(path, samples, denoise):
    scene.cycles.samples = samples
    scene.cycles.use_denoising = denoise
    scene.render.filepath = path
    bpy.ops.render.render(write_still=True)

for front, name in ((True, 'front'), (False, 'back')):
    setup_view(front)
    assign(lambda o: CLAY)
    render(f'{OUT}/body_{name}.png', SAMPLES, True)
    if ONLY == 'base':
        continue
    for g, _ in GROUPS:
        assign(lambda o, g=g: WHITE if group_of(o) == g else HOLD)
        render(f'{OUT}/mask_{name}_{g}.png', 8, False)
print('feito')
