import bpy, math, os
from mathutils import Vector

OUT = os.environ.get("BLACK_FOG_ASSET_OUT", "black_fog/assets/props")
os.makedirs(OUT, exist_ok=True)

def clear():
    bpy.ops.object.select_all(action='SELECT'); bpy.ops.object.delete(use_global=False)
    for datablocks in (bpy.data.meshes, bpy.data.curves, bpy.data.materials):
        pass

def mat(name, color, metallic=0.0, rough=0.65):
    m=bpy.data.materials.new(name); m.diffuse_color=(*color,1); m.use_nodes=True
    p=m.node_tree.nodes.get("Principled BSDF")
    p.inputs["Base Color"].default_value=(*color,1)
    p.inputs["Metallic"].default_value=metallic
    p.inputs["Roughness"].default_value=rough
    return m

STEEL=mat("Blued steel",(.045,.055,.065),.78,.32)
DARK=mat("Parkerized receiver",(.075,.085,.09),.65,.4)
WOOD=mat("Dark walnut furniture",(.16,.085,.045),.05,.72)
RUBBER=mat("Textured black rubber",(.025,.028,.03),.02,.88)
OLIVE=mat("Weathered olive canvas",(.19,.18,.12),0,.92)
STRAP=mat("Worn brown webbing",(.22,.16,.095),0,.9)
BUCKLE=mat("Dull metal buckles",(.22,.23,.22),.7,.5)

def cube(name, loc, scale, material, bevel=.02):
    bpy.ops.mesh.primitive_cube_add(size=1, location=loc)
    o=bpy.context.object; o.name=name; o.dimensions=scale
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    if bevel:
        mod=o.modifiers.new("Edge radii","BEVEL"); mod.width=bevel; mod.segments=3
        if hasattr(o.data, "use_auto_smooth"):
            o.data.use_auto_smooth = True
        o.modifiers.new("Weighted corner normals","WEIGHTED_NORMAL")
    o.data.materials.append(material); return o

def cyl(name, loc, radius, depth, material, rot=(0,0,0), vertices=32):
    bpy.ops.mesh.primitive_cylinder_add(vertices=vertices, radius=radius, depth=depth, location=loc, rotation=rot)
    o=bpy.context.object; o.name=name; o.data.materials.append(material)
    mod=o.modifiers.new("Edge radii","BEVEL"); mod.width=min(radius*.12,.012); mod.segments=2
    if hasattr(o.data, "use_auto_smooth"):
        o.data.use_auto_smooth = True
    o.modifiers.new("Weighted corner normals","WEIGHTED_NORMAL"); return o

def shotgun():
    clear()
    # Local +Y is barrel direction to match Ara3D WeaponR; origin is the pistol-grip centre.
    cube("Receiver",(.02,0,0),(.34,.085,.105),DARK,.025)
    cyl("Barrel",(.43,0,.035),.018,.78,STEEL,(0,math.pi/2,0))
    cyl("Magazine tube",(.39,0,-.045),.021,.66,STEEL,(0,math.pi/2,0))
    cube("Fore-end pump",(.25,0,-.045),(.22,.105,.085),RUBBER,.025)
    cube("Stock neck",(-.19,0,-.015),(.19,.065,.07),WOOD,.018)
    cube("Shoulder stock",(-.37,0,-.015),(.24,.09,.13),WOOD,.035)
    cube("Grip",(-.055,0,-.11),(.09,.065,.16),RUBBER,.025)
    # trigger guard and trigger
    bpy.ops.mesh.primitive_torus_add(major_radius=.038, minor_radius=.006, major_segments=24, minor_segments=8, location=(.0,-.002,-.075), rotation=(math.pi/2,0,0))
    bpy.context.object.name="Trigger guard"; bpy.context.object.data.materials.append(STEEL)
    cube("Front sight",(.79,0,.06),(.025,.018,.025),STEEL,.004)
    cube("Rear sight",(.12,0,.06),(.025,.02,.018),STEEL,.004)
    # shell port and small controls
    cube("Ejection port",(.045,-.045,.012),(.12,.008,.035),STEEL,.004)
    cyl("Safety button",(-.005,-.05,.025),.012,.012,STEEL,(math.pi/2,0,0))
    # The right-hand socket must sit at the actual pistol-grip centre, not at
    # the receiver centre. Shift the complete prop so Grip is exactly at origin.
    bpy.ops.object.select_all(action='SELECT')
    bpy.ops.transform.translate(value=(.055,0,.11))
    # Ara3D's WeaponR socket uses local +Y along the weapon. Rotate the whole
    # prop around its grip origin so the barrel axis matches the fitted shooter rig.
    for obj in bpy.context.selected_objects:
        x, y, z = obj.location
        obj.location = (-y, x, z)
        obj.rotation_euler.rotate_axis('Z', math.pi / 2)
    bpy.ops.export_scene.gltf(filepath=os.path.join(OUT,"emily_pump_shotgun.glb"),export_format='GLB',use_selection=True,export_apply=True)
    print("EXPORTED emily_pump_shotgun.glb axis=+Y origin=pistol_grip")

def backpack(name, width, height, depth):
    clear()
    # Back face at -Y; origin centered on torso attachment.
    cube(name+"_main_bag",(0,0,0),(width,depth,height),OLIVE,.09)
    cube(name+"_front_pocket",(0,-depth*.55,-height*.13),(width*.76,depth*.28,height*.34),STRAP,.045)
    cube(name+"_top_lid",(0,-depth*.08,height*.43),(width*.92,depth*.94,.12),OLIVE,.045)
    for side in (-1,1):
        x=side*width*.36
        # broad curved shoulder straps approximated by segmented padded bands
        cube(name+"_shoulder_pad_"+str(side),(x,-depth*.63,height*.12),(width*.18,.075,height*.67),STRAP,.045)
        cube(name+"_lower_anchor_"+str(side),(side*width*.31,-depth*.66,-height*.31),(width*.2,.065,.16),BUCKLE,.02)
        cube(name+"_compression_buckle_"+str(side),(side*width*.4,-depth*.72,-height*.08),(.035,.025,.055),BUCKLE,.008)
    cube(name+"_sternum_strap",(0,-depth*.73,height*.04),(width*.75,.035,.045),STRAP,.012)
    cube(name+"_top_handle",(0,0,height*.55),(width*.3,.07,.07),STRAP,.02)
    bpy.ops.object.select_all(action='SELECT')
    bpy.ops.export_scene.gltf(filepath=os.path.join(OUT,name+".glb"),export_format='GLB',use_selection=True,export_apply=True)
    print("EXPORTED "+name+".glb")

shotgun()
backpack("adam_olive_backpack",.42,.58,.22)
backpack("emily_olive_backpack",.36,.51,.19)
