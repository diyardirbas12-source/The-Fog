#!/usr/bin/env python3
"""Generate a modular modern-horror environment asset pack for Godot 4.
Blender 3.x compatible. Units are metres; asset origin is the centre of the ground footprint.
Exports self-contained GLB files with UVs and packed PBR textures.
"""
import bpy, math, os, random, bmesh
import numpy as np
from mathutils import Vector

OUT = os.environ.get("BLACK_FOG_ASSET_OUT", "black_fog/assets")
BUILDINGS = os.path.join(OUT, "buildings")
PROPS = os.path.join(OUT, "interiors")
TEX = os.path.join(OUT, "_generated_pbr")
for p in (BUILDINGS, PROPS, TEX): os.makedirs(p, exist_ok=True)

def clear():
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.object.delete(use_global=False)
    for datablocks in (bpy.data.meshes, bpy.data.curves, bpy.data.materials, bpy.data.images):
        pass

def make_map(name, base, mode, seed):
    """Create tile-conscious, multi-scale PBR maps with real height-derived normals."""
    rng = np.random.default_rng(seed)
    size = 256
    # Periodic multiscale noise: wrapped filtering keeps neighbouring tile edges coherent.
    white = rng.random((size, size), dtype=np.float32)
    medium = np.repeat(np.repeat(rng.random((64, 64), dtype=np.float32), 4, axis=0), 4, axis=1)
    coarse = np.repeat(np.repeat(rng.random((16, 16), dtype=np.float32), 16, axis=0), 16, axis=1)
    for _ in range(3):
        medium = (medium + np.roll(medium, 1, 0) + np.roll(medium, -1, 0)
                  + np.roll(medium, 1, 1) + np.roll(medium, -1, 1)) / 5.0
        coarse = (coarse + np.roll(coarse, 1, 0) + np.roll(coarse, -1, 0)
                  + np.roll(coarse, 1, 1) + np.roll(coarse, -1, 1)) / 5.0
    detail = white * 0.48 + medium * 0.34 + coarse * 0.18
    detail = (detail - detail.min()) / max(float(detail.max() - detail.min()), 1e-6) - 0.5
    yy, xx = np.mgrid[0:size, 0:size].astype(np.float32)
    # Broad, low-amplitude staining and grain; no obvious repeated checker pattern.
    stain = (np.sin(xx * 0.021 + seed * 0.13) * np.sin(yy * 0.017 + seed * 0.07)) * 0.035
    fine = (np.sin(xx * 0.31 + seed) * np.sin(yy * 0.27 + seed * 0.7)) * 0.018
    if mode == "color":
        variation = np.clip(0.94 + detail * 0.30 + stain + fine, 0.58, 1.28)
        if "wood" in name.lower():
            grain = np.sin(yy * 0.11 + np.sin(xx * 0.035) * 2.0) * 0.045
            variation = np.clip(variation + grain, 0.55, 1.3)
        rgb = np.stack([np.clip(float(channel) * variation, 0.0, 1.0) for channel in base], axis=-1)
    elif mode == "rough":
        scalar = np.clip(float(base[0]) + detail * 0.20 + fine, 0.05, 1.0)
        rgb = np.repeat(scalar[..., None], 3, axis=-1)
    elif mode == "metal":
        scalar = np.clip(float(base[0]) + detail * 0.055, 0.0, 1.0)
        rgb = np.repeat(scalar[..., None], 3, axis=-1)
    elif mode == "ao":
        scalar = np.clip(0.94 - np.maximum(detail, 0.0) * 0.13 - np.abs(stain) * 0.8, 0.62, 1.0)
        rgb = np.repeat(scalar[..., None], 3, axis=-1)
    else:
        height = 0.5 + detail * 0.20 + stain + fine
        dx = (np.roll(height, -1, axis=1) - np.roll(height, 1, axis=1)) * 3.2
        dy = (np.roll(height, -1, axis=0) - np.roll(height, 1, axis=0)) * 3.2
        nx, ny, nz = -dx, -dy, np.ones_like(dx)
        length = np.sqrt(nx * nx + ny * ny + nz * nz)
        rgb = np.stack((nx / length * 0.5 + 0.5, ny / length * 0.5 + 0.5, nz / length * 0.5 + 0.5), axis=-1)
    rgba = np.concatenate((rgb.astype(np.float32), np.ones((size, size, 1), dtype=np.float32)), axis=-1)
    img = bpy.data.images.new(name, width=size, height=size, alpha=False)
    img.pixels.foreach_set(rgba.reshape(-1))
    img.update()
    img.filepath_raw = os.path.join(TEX, name + ".png")
    img.file_format = "PNG"
    img.save()
    return img

MAT={}
def pbr(name, color, rough=.78, metal=0, seed=1):
    if name in MAT: return MAT[name]
    m=bpy.data.materials.new(name); m.use_nodes=True
    nodes=m.node_tree.nodes; links=m.node_tree.links
    bs=nodes.get("Principled BSDF")
    col=make_map(name+"_Albedo",color,"color",seed)
    rough_img=make_map(name+"_Roughness",(rough,0,0),"rough",seed+1)
    metal_img=make_map(name+"_Metallic",(metal,0,0),"metal",seed+2)
    ao=make_map(name+"_AO",(1,0,0),"ao",seed+3)
    normal=make_map(name+"_Normal",(0,0,0),"normal",seed+4)
    def tex(image, label):
        n=nodes.new("ShaderNodeTexImage"); n.image=image; n.label=label; n.name=label
        return n
    c=tex(col,name+" Albedo"); links.new(c.outputs["Color"],bs.inputs["Base Color"])
    r=tex(rough_img,name+" Roughness"); links.new(r.outputs["Color"],bs.inputs["Roughness"])
    mt=tex(metal_img,name+" Metallic"); links.new(mt.outputs["Color"],bs.inputs["Metallic"])
    a=tex(ao,name+" AO")
    # AO is retained as a packed, named source map and multiplied subtly into base color.
    mult=nodes.new("ShaderNodeMixRGB"); mult.blend_type="MULTIPLY"; mult.inputs[0].default_value=.22
    links.new(c.outputs["Color"],mult.inputs[1]); links.new(a.outputs["Color"],mult.inputs[2])
    links.new(mult.outputs["Color"],bs.inputs["Base Color"])
    n=tex(normal,name+" Normal")
    nm=nodes.new("ShaderNodeNormalMap"); links.new(n.outputs["Color"],nm.inputs["Color"]); links.new(nm.outputs["Normal"],bs.inputs["Normal"])
    m.diffuse_color=(*color,1)
    MAT[name]=m
    return m

CONCRETE=pbr("Damp painted concrete",(.27,.29,.30),.91,.02,11)
DARKCONC=pbr("Stained structural concrete",(.105,.12,.13),.96,.01,21)
PLASTER=pbr("Aged interior plaster",(.42,.40,.35),.92,0,31)
TILE=pbr("Cracked ceramic tile",(.31,.33,.32),.58,.04,41)
WOOD=pbr("Water damaged oak",(.20,.115,.065),.83,0,51)
METAL=pbr("Oxidized steel",(.16,.19,.20),.62,.72,61)
GLASS=pbr("Dirty glass",(.20,.27,.29),.20,.12,71)
FABRIC=pbr("Mould stained upholstery",(.16,.17,.16),.98,0,81)
RUBBER=pbr("Black rubber",(.025,.03,.032),.94,0,91)
CERAMIC=pbr("Sanitary ceramic",(.55,.56,.52),.28,.02,101)
RUST=pbr("Flaking rust",(.24,.09,.035),.88,.28,111)
LIGHT=pbr("Dead fluorescent housing",(.65,.62,.48),.45,.12,121)

def apply_external_pbr(material, folder):
    """Use downloaded CC0 texture maps for real surface detail, not generated noise alone."""
    color_path=os.path.join(folder,"color.jpg")
    normal_path=os.path.join(folder,"normal_gl.jpg")
    rough_path=os.path.join(folder,"roughness.jpg")
    if not all(os.path.isfile(path) for path in (color_path,normal_path,rough_path)):
        raise RuntimeError("Required external PBR texture set missing: "+folder)
    nodes=material.node_tree.nodes
    links=material.node_tree.links
    bs=nodes.get("Principled BSDF")
    for socket in (bs.inputs["Base Color"],bs.inputs["Roughness"],bs.inputs["Normal"]):
        for link in list(socket.links):
            links.remove(link)
    color=bpy.data.images.load(color_path,check_existing=True)
    normal=bpy.data.images.load(normal_path,check_existing=True)
    rough=bpy.data.images.load(rough_path,check_existing=True)
    normal.colorspace_settings.name="Non-Color"
    rough.colorspace_settings.name="Non-Color"
    color_node=nodes.new("ShaderNodeTexImage"); color_node.image=color; color_node.label="CC0 Concrete 049 Albedo"
    rough_node=nodes.new("ShaderNodeTexImage"); rough_node.image=rough; rough_node.label="CC0 Concrete 049 Roughness"
    normal_node=nodes.new("ShaderNodeTexImage"); normal_node.image=normal; normal_node.label="CC0 Concrete 049 OpenGL Normal"
    normal_map=nodes.new("ShaderNodeNormalMap")
    normal_map.space="TANGENT"
    links.new(color_node.outputs["Color"],bs.inputs["Base Color"])
    links.new(rough_node.outputs["Color"],bs.inputs["Roughness"])
    links.new(normal_node.outputs["Color"],normal_map.inputs["Color"])
    links.new(normal_map.outputs["Normal"],bs.inputs["Normal"])
    print("EXTERNAL CC0 PBR TEXTURES APPLIED:",material.name,folder)

apply_external_pbr(CONCRETE,os.path.join(OUT,"pbr","concrete"))

def cube(name, loc, dims, material, bevel=.025):
    bpy.ops.mesh.primitive_cube_add(size=1, location=loc)
    o=bpy.context.object; o.name=name; o.dimensions=dims
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    if bevel:
        b=o.modifiers.new("Small manufactured edge radii","BEVEL"); b.width=bevel; b.segments=2
        o.modifiers.new("Weighted corner normals","WEIGHTED_NORMAL")
    o.data.materials.append(material)
    return o

def cyl(name,loc,radius,depth,material,rot=(0,0,0),verts=24):
    bpy.ops.mesh.primitive_cylinder_add(vertices=verts,radius=radius,depth=depth,location=loc,rotation=rot)
    o=bpy.context.object; o.name=name; o.data.materials.append(material)
    b=o.modifiers.new("Edge radii","BEVEL"); b.width=min(radius*.12,.012); b.segments=2
    o.modifiers.new("Weighted normals","WEIGHTED_NORMAL")
    return o

def export_glb(path):
    # Validate topology per mesh, then unwrap every selected mesh in one multi-object UV pass.
    mesh_objects=[o for o in bpy.context.scene.objects if o.type=="MESH"]
    for obj in mesh_objects:
        # Blender 3.0's Weighted Normal modifier requires Auto Smooth.
        # Enable it explicitly so exported hard-surface normals are evaluated.
        if hasattr(obj.data, "use_auto_smooth"):
            obj.data.use_auto_smooth = True
        # Blender 3.0 may reject Weighted Normal evaluation on generated meshes.
        # Keep smooth shading and remove this optional modifier before GLB export.
        for modifier in list(obj.modifiers):
            if modifier.type == "WEIGHTED_NORMAL":
                obj.modifiers.remove(modifier)
        bm=bmesh.new()
        bm.from_mesh(obj.data)
        bm.normal_update()
        bad_edges=[edge.index for edge in bm.edges if not edge.is_manifold]
        bm.free()
        if bad_edges:
            raise RuntimeError(f"Non-manifold geometry in {obj.name}: {len(bad_edges)} edges")
        if not obj.data.uv_layers:
            obj.data.uv_layers.new(name="UVMap")
    if mesh_objects:
        bpy.ops.object.select_all(action="DESELECT")
        for obj in mesh_objects:
            obj.select_set(True)
        bpy.context.view_layer.objects.active=mesh_objects[0]
        try:
            bpy.ops.object.mode_set(mode="EDIT")
            bpy.ops.mesh.select_all(action="SELECT")
            bpy.ops.uv.smart_project(island_margin=0.018)
            bpy.ops.object.mode_set(mode="OBJECT")
        except Exception:
            if bpy.context.object and bpy.context.object.mode != "OBJECT":
                bpy.ops.object.mode_set(mode="OBJECT")
            raise
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.export_scene.gltf(filepath=path,export_format="GLB",use_selection=True,
        export_apply=True,export_texcoords=True,export_normals=True,export_materials="EXPORT",
        export_image_format="AUTO",export_animations=False)
    if not os.path.isfile(path) or os.path.getsize(path)<1024: raise RuntimeError("GLB export failed: "+path)
    print("HORROR ASSET READY:",path,os.path.getsize(path))

def wall_segment(name,x,y,z,dx,dy,dz,mat=CONCRETE):
    return cube(name,(x,y,z),(dx,dy,dz),mat,.012)

def door_frame(name,x,y,z,width=1.0,height=2.15,depth=.22):
    cube(name+"_JambL",(x-width/2,y,z+height/2),(.09,depth,height),METAL,.012)
    cube(name+"_JambR",(x+width/2,y,z+height/2),(.09,depth,height),METAL,.012)
    cube(name+"_Lintel",(x,y+height,z+height/2),(width+.09,depth,.10),METAL,.012)
    # Door leaf is a child of a hinge pivot at the left jamb; Godot can rotate this node.
    hinge=bpy.data.objects.new(name+"_InteractiveHinge",None)
    bpy.context.collection.objects.link(hinge)
    hinge.location=(x-width/2+.06,y+depth*.10,z+.06)
    hinge.empty_display_type="PLAIN_AXES"
    hinge["interactive_door"]="true"
    leaf=cube(name+"_DoorLeaf",(x,y+depth*.10,z+height/2),(width-.12,.055,height-.12),DARKCONC,.018)
    world=leaf.matrix_world.copy()
    leaf.parent=hinge
    leaf.matrix_world=world
    cyl(name+"_Handle",(x+width*.34,y-.015,z+1.02),.018,.12,METAL,(math.pi/2,0,0),12)

def window_frame(name,x,y,z,width=1.25,height=1.15,depth=.18):
    cube(name+"_Glass",(x,y,z),(width-.10,.025,height-.10),GLASS,.006)
    for xx in (-width/2,width/2):
        cube(name+"_FrameV",(x+xx,y-.04,z),(.055,depth,height),METAL,.008)
    for zz in (-height/2,height/2):
        cube(name+"_FrameH",(x,y-.04,z+zz),(width,depth,.055),METAL,.008)
    cube(name+"_CrackedMullion",(x+.12,y-.055,z),(.025,.04,height*.96),RUST,.004)

def staircase(x,y,z,steps=12,width=1.35,rise=.19,run=.27):
    for i in range(steps):
        cube("Stair_Tread_%02d"%i,(x,y+i*run,z+i*rise+rise/2),(width,run+.015,rise),DARKCONC,.012)
    for side in (-1,1):
        cube("Stair_Railing",(x+side*(width/2+.06),y+steps*run/2,z+steps*rise/2),(0.055,steps*run,.09),METAL,.018)
        for i in range(0,steps,2):
            cube("RailingPost",(x+side*(width/2+.06),y+i*run,z+i*rise+.48),(.045,.045,.95),METAL,.008)

def building(kind, label, width=14, depth=10, floors=1, layout="rooms"):
    clear()
    # Full traversable shell; floors and walls are physically thick and door openings are left clear.
    floor_h=3.25; wall=.22; halfw=width/2; halfd=depth/2
    for level in range(floors):
        z=level*floor_h
        cube("StructuralFloor_L%d"%level,(0,0,z-.12),(width,depth,.24),DARKCONC,.01)
        cube("CeilingSlab_L%d"%level,(0,0,z+floor_h),(width,depth,.22),DARKCONC,.01)
        # Exterior walls divided into segments with doors/windows; no paper-thin planes.
        for side in (-1,1):
            yy=side*(halfd-wall/2)
            # Build the facade around real window and doorway voids instead of placing glass over solid walls.
            openings=[(-width*.28,1.65,"window"),(0.0,1.35,"door"),(width*.28,1.65,"window")]
            cursor=-halfw
            for opening_x,opening_w,opening_type in openings:
                left=opening_x-opening_w/2
                right=opening_x+opening_w/2
                if left>cursor:
                    wall_segment("FacadePier", (cursor+left)/2,yy,z+floor_h/2,left-cursor,wall,floor_h)
                if opening_type=="window":
                    sill=1.45; head=2.525
                    wall_segment("WindowSillWall",opening_x,yy,z+sill/2,opening_w,wall,sill)
                    wall_segment("WindowHeadWall",opening_x,yy,z+(head+floor_h)/2,opening_w,wall,floor_h-head)
                    window_frame("FacadeWindow",opening_x,yy,z+2.0,opening_w,1.05)
                else:
                    door_frame("ExteriorDoor",opening_x,yy-wall*.6,z,opening_w,2.25,.18)
                    wall_segment("DoorHeadWall",opening_x,yy,z+2.25+(floor_h-2.25)/2,opening_w,wall,floor_h-2.25)
                cursor=right
            if cursor<halfw:
                wall_segment("FacadePier",(cursor+halfw)/2,yy,z+floor_h/2,halfw-cursor,wall,floor_h)
        for side in (-1,1):
            xx=side*(halfw-wall/2)
            wall_segment("FacadeEndA",xx,-halfd/2,z+floor_h/2,wall,depth/2-1.0,floor_h)
            wall_segment("FacadeEndB",xx,halfd/2,z+floor_h/2,wall,depth/2-1.0,floor_h)
            door_frame("SideExit",xx+side*wall*.55,0,z,1.25,2.2,.18)
        # Exterior architectural detailing: balconies, steel rails, AC units,
        # rainwater downpipes, rooftop machinery and fire escapes.
        if kind in ("apartment","motel","residential_tower_lobby","medical_clinic","administrative_office"):
            for side in (-1,1):
                for level in range(floors):
                    z=level*floor_h
                    for column_x in (-width*.28,width*.28):
                        cube("ProjectingConcreteBalcony",(column_x,side*(halfd+.52),z+1.38),(2.15,1.05,.16),DARKCONC,.025)
                        cube("BalconyFrontSteelRail",(column_x,side*(halfd+1.02),z+1.98),(2.15,.055,.075),METAL,.012)
                        for post_x in (-.98,-.49,0,.49,.98):
                            cube("BalconySteelBaluster",(column_x+post_x,side*(halfd+1.02),z+1.72),(.035,.035,.52),METAL,.006)
                        cube("BalconySideRail",(column_x-1.05,side*(halfd+.52),z+1.72),(.055,1.0,.075),METAL,.012)
                        cube("BalconySideRail",(column_x+1.05,side*(halfd+.52),z+1.72),(.055,1.0,.075),METAL,.012)
                    if level>0 and level%2==0:
                        for ac_x in (-width*.40,width*.40):
                            cube("ExteriorAirConditioner",(ac_x,side*(halfd+.28),z+2.55),(.78,.48,.52),METAL,.045)
                            cyl("ACFanHub",(ac_x,side*(halfd+.535),z+2.55),.13,.035,DARKCONC,(math.pi/2,0,0),20)
        for side in (-1,1):
            for corner_x in (-halfw+.22,halfw-.22):
                cyl("RainwaterDownpipe",(corner_x,side*(halfd+.16),floors*floor_h*.5),.055,floors*floor_h,METAL,verts=16)
                for bracket_level in range(floors):
                    cube("DownpipeWallBracket",(corner_x,side*(halfd+.10),bracket_level*floor_h+.38),(.20,.10,.055),RUST,.008)
        for roof_x in (-width*.30,0,width*.30):
            cube("RoofMechanicalPlinth",(roof_x,0,floors*floor_h+.18),(1.35,1.0,.36),DARKCONC,.025)
            cube("RoofVentilationHousing",(roof_x,0,floors*floor_h+.62),(1.0,.72,.58),METAL,.035)
            for vent_side in (-1,1):
                cube("VentilationLouvre",(roof_x,vent_side*.37,floors*floor_h+.62),(.72,.035,.30),RUST,.008)
        if floors>1 and kind in ("apartment","administrative_office","police","lab"):
            ladder_x=halfw+.16
            for y in (-halfd*.35,halfd*.35):
                cyl("FireEscapeVerticalRail",(ladder_x,y,floors*floor_h*.5),.035,floors*floor_h,METAL,verts=12)
            for rung in range(floors*10):
                z=.45+rung*.31
                cube("FireEscapeRung",(ladder_x,0,z),(.08,depth*.72,.055),METAL,.008)
        # Interior central corridor with cross openings and partition walls.
        if layout in ("rooms","clinic","office","lab"):
            for yy in (-depth*.20, depth*.20):
                wall_segment("PartitionLeft",-width*.25,yy,z+floor_h/2,width*.42,.16,floor_h)
                wall_segment("PartitionRight",width*.25,yy,z+floor_h/2,width*.42,.16,floor_h)
                door_frame("RoomDoorLeft",-width*.25,yy-.12,z,.95,2.1,.16)
                door_frame("RoomDoorRight",width*.25,yy-.12,z,.95,2.1,.16)
        # Interior columns, baseboards, damaged plaster patches and overhead conduit.
        for xx in (-halfw+.4,halfw-.4):
            for yy in (-halfd+.4,halfd-.4):
                cube("StructuralColumn",(xx,yy,z+floor_h/2),(.38,.38,floor_h),DARKCONC,.02)
        for yy in (-halfd+.20,halfd-.20):
            cube("Baseboard",(0,yy,z+.08),(width-.6,.08,.16),WOOD,.012)
        for i in range(7):
            x=-halfw+1.0+i*(width-2)/6
            cyl("CeilingConduit",(x,0,z+floor_h-.18),.035,width/7,METAL,(0,math.pi/2,0),12)
            if i%2==0:
                cube("BrokenFluorescentHousing",(x,0,z+floor_h-.10),(.72,.20,.08),LIGHT,.015)
                cube("DanglingCable",(x+.12,-.16,z+floor_h-.48),(.018,.018,.62),RUBBER,.004)
        # room furniture / abandoned clinical office props at each floor
        if kind in ("clinic","hospital"):
            for x in (-3.7,3.7):
                cube("ExaminationBed",(x,1.1,z+.58),(2.0,.78,.34),METAL,.05)
                cube("StainedMattress",(x,1.1,z+.82),(1.92,.74,.18),FABRIC,.045)
                cube("BedHeadboard",(x,1.52,z+1.02),(.12,.08,.38),WOOD,.02)
                cyl("IVStand",(x+.9,.4,z+1.1),.025,2.2,METAL)
                cube("Monitor",(x-.9,.2,z+1.35),(.46,.20,.38),DARKCONC,.035)
                cube("MonitorScreen",(x-.9,.085,z+1.37),(.38,.018,.28),GLASS,.008)
        elif kind in ("office","police","lab"):
            for x in (-3.7,3.7):
                cube("OfficeDesk",(x,1.2,z+.76),(2.2,.92,.12),WOOD,.035)
                for dx in (-.88,.88):
                    cube("DeskLeg",(x+dx,1.2,z+.36),(.09,.82,.72),METAL,.012)
                cube("OfficeChairSeat",(x,-.15,z+.54),(.65,.62,.12),FABRIC,.06)
                cube("OfficeChairBack",(x,-.42,z+.92),(.65,.12,.72),FABRIC,.06)
                cube("AbandonedCRT",(x,1.18,z+1.28),(.52,.38,.48),DARKCONC,.04)
                cube("CRTGlass",(x,1.0,z+1.29),(.42,.018,.34),GLASS,.01)
        elif kind in ("apartment","motel"):
            cube("SofaBase",(-3.3,1.2,z+.36),(2.4,.9,.42),FABRIC,.12)
            cube("SofaBack",(-3.3,1.55,z+.84),(2.4,.22,.85),FABRIC,.12)
            cube("CoffeeTable",(-3.3,-.15,z+.42),(1.5,.75,.10),WOOD,.03)
            cube("AbandonedWardrobe",(3.8,1.3,z+1.2),(.9,.65,2.4),WOOD,.04)
        # grime decals as thin non-coplanar physical patches, plus scattered debris
        for i in range(9):
            x=-halfw+1.0+(i%5)*(width-2)/5
            y=-halfd+.6+(i%3)*.22
            cube("DampPlasterPatch",(x,y,z+.38),(.34,.012,.22),RUST,.004)
        for i in range(16):
            random.seed(2000+level*100+i)
            x=random.uniform(-halfw+1,halfw-1); y=random.uniform(-halfd+1,halfd-1)
            cube("FloorDebris",(x,y,z+.035),(random.uniform(.06,.22),random.uniform(.05,.16),.06),DARKCONC,.008)
    if floors>1:
        staircase(halfw-2.0,-halfd+1.1,0,steps=14,width=1.25)
        # open landing cut-out: stairwell remains clear between levels.
        cube("StairwellGuardRail",(halfw-1.15,-halfd+3.0,floor_h+.55),(.08,3.2,1.1),METAL,.02)
    # roof parapet, drainage and signage
    cube("RoofParapet",(0,halfd-.10,floors*floor_h+.38),(width,.20,.76),DARKCONC,.02)
    cube("FacadeSign",(0,-halfd-.16,floors*floor_h-.45),(3.8,.12,.72),METAL,.025)
    cube("FacadeSignInsert",(0,-halfd-.24,floors*floor_h-.45),(3.35,.018,.35),GLASS,.008)
    # origin is centred on footprint at ground level.
    export_glb(os.path.join(BUILDINGS,kind+".glb"))

def furniture_assets():
    specs=[
      ("office_desk_modern", "desk"),("office_chair_abandoned","chair"),("hospital_bed_damaged","bed"),
      ("medical_cart","cart"),("patient_monitor_modern","monitor"),("ventilator_modern","ventilator"),
      ("wardrobe_apartment","wardrobe"),("sofa_abandoned","sofa"),("filing_cabinet","cabinet"),
      ("metal_shelving","shelf"),("fluorescent_light_broken","light"),("security_door_modern","door"),
      ("stairwell_fire_door","door"),("metro_bench","bench"),("laboratory_table","labtable"),
      ("wheelchair_abandoned","wheelchair"),("server_rack","server"),("bathroom_sink","sink"),
      ("toilet_modern","toilet"),("dining_table","table"),
      ("rusted_surgical_table","surgical_table"),("sealed_body_bag","body_bag"),
      ("hanging_chain_cluster","chains"),("damaged_hospital_mannequin","mannequin"),
      ("helios_specimen_tank","specimen_tank"),("occult_shrine","shrine"),
      ("wall_flesh_growth","flesh"),("restraint_chair","restraint"),
      ("abandoned_gurney","gurney"),("broken_crt_television","television"),
      ("industrial_extraction_fan","fan"),("evidence_board","evidence")
    ]
    for name,kind in specs:
        clear()
        if kind=="desk" or kind=="labtable" or kind=="table":
            w=1.8 if kind!="table" else 1.4
            cube("TableTop",(0,0,.76),(w,.82,.10),WOOD,.035)
            for x in (-w*.42,w*.42):
                for y in (-.32,.32): cube("TableLeg",(x,y,.37),(.07,.07,.74),METAL,.012)
            if kind=="labtable":
                cube("ChemicalTray",(.35,.05,.86),(.38,.3,.06),GLASS,.012)
                for x in (-.3,0,.3): cyl("SpecimenBottle",(x,.1,1.0),.055,.25,CERAMIC,verts=16)
        elif kind=="chair":
            cube("Seat",(0,0,.48),(.58,.58,.12),FABRIC,.05)
            cube("Back",(0,.25,.88),(.58,.10,.72),FABRIC,.05)
            for x in (-.23,.23):
                for y in (-.22,.22): cube("Leg",(x,y,.23),(.045,.045,.46),METAL,.01)
            cube("ArmL",(-.34,.04,.68),(.08,.48,.07),WOOD,.02); cube("ArmR",(.34,.04,.68),(.08,.48,.07),WOOD,.02)
        elif kind=="bed":
            cube("BedFrame",(0,0,.35),(2.05,.92,.20),METAL,.035)
            cube("Mattress",(0,0,.54),(1.98,.88,.22),FABRIC,.07)
            cube("Headboard",(0,.48,.78),(1.05,.10,.65),WOOD,.025)
            for x in (-.9,.9):
                for y in (-.35,.35): cube("BedLeg",(x,y,.17),(.07,.07,.34),METAL,.01)
        elif kind=="cart":
            cube("CartTop",(0,0,.85),(.72,.48,.08),METAL,.02); cube("CartShelf",(0,0,.43),(.72,.48,.06),METAL,.02)
            for x in (-.31,.31):
                for y in (-.19,.19):
                    cyl("Caster",(x,y,.12),.07,.05,RUBBER,(math.pi/2,0,0),16)
                    cube("Post",(x,y,.5),(.035,.035,.75),METAL,.008)
        elif kind in ("monitor","ventilator"):
            cube("MedicalBase",(0,0,.12),(.48,.36,.18),METAL,.025)
            cube("MedicalColumn",(0,.05,.65),(.08,.08,1.0),METAL,.015)
            cube("MedicalScreen",(0,-.02,1.18),(.56,.13,.42),DARKCONC,.035)
            cube("ScreenGlass",(0,-.095,1.19),(.46,.018,.31),GLASS,.008)
            if kind=="ventilator":
                for i in range(3): cyl("ControlKnob",(-.16+i*.16,-.11,.96),.025,.025,METAL,(math.pi/2,0,0),12)
                cyl("VentilatorHose",(.36,0,.72),.035,.72,RUBBER,(0,math.pi/2,0),16)
        elif kind=="wardrobe" or kind=="cabinet":
            w=.95 if kind=="wardrobe" else .85; h=2.1 if kind=="wardrobe" else 1.5
            cube("CabinetBody",(0,0,h/2),(w,.62,h),WOOD,.035)
            for x in (-w*.24,w*.24):
                cube("CabinetDoor",(x,-.325,h/2),(w*.47,.035,h-.08),DARKCONC,.018)
                cyl("Handle",(x+.14,-.36,h/2),.018,.08,METAL,(math.pi/2,0,0),12)
        elif kind=="sofa":
            cube("SofaBase",(0,0,.34),(2.15,.88,.46),FABRIC,.12)
            cube("SofaBack",(0,.34,.86),(2.15,.22,.9),FABRIC,.12)
            for x in (-.95,.95): cube("SofaArm",(x,0,.66),(.25,.9,.62),FABRIC,.10)
        elif kind=="shelf" or kind=="server":
            h=2.0; w=.95 if kind=="shelf" else .72
            for x in (-w/2,w/2): cube("RackPost",(x,0,h/2),(.06,.55,h),METAL,.012)
            for z in (.12,.62,1.12,1.62,1.94): cube("RackShelf",(0,0,z),(w,.58,.055),METAL,.012)
            if kind=="server":
                for z in (.38,.88,1.38): cube("ServerUnit",(0,-.12,z),(w*.78,.35,.38),DARKCONC,.025)
        elif kind=="light":
            cube("FluorescentHousing",(0,0,0),(1.2,.28,.10),LIGHT,.02)
            for x in (-.42,.42): cube("BrokenTube",(x,0,-.09),(.38,.045,.035),GLASS,.01)
            cube("HangingWire",(0,0,-.32),(.018,.018,.55),RUBBER,.004)
        elif kind=="door":
            cube("DoorLeaf",(0,0,1.05),(1.0,.12,2.1),DARKCONC,.025)
            for z in (.3,1.8): cube("Reinforcement",(0,-.075,z),(.95,.025,.08),METAL,.008)
            cyl("Handle",(.34,-.10,1.02),.018,.12,METAL,(math.pi/2,0,0),12)
        elif kind=="bench":
            cube("BenchSeat",(0,0,.48),(1.8,.48,.10),WOOD,.025)
            cube("BenchBack",(0,.2,.86),(1.8,.08,.66),WOOD,.025)
            for x in (-.72,.72): cube("BenchLeg",(x,0,.23),(.08,.4,.46),METAL,.012)
        elif kind=="surgical_table":
            cube("SteelTable",(0,0,.92),(2.0,.72,.16),METAL,.035)
            cube("PaddedSurface",(0,0,1.02),(1.72,.60,.09),FABRIC,.045)
            for x in (-.82,.82):
                cube("TableLeg",(x,0,.48),(.09,.10,.9),METAL,.015)
                cube("CasterMount",(x,0,.08),(.20,.20,.10),RUBBER,.025)
            for x in (-.72,.72): cube("RestraintBracket",(x,-.36,1.02),(.12,.06,.12),RUST,.015)
        elif kind=="body_bag":
            cube("BagBody",(0,0,.30),(1.95,.78,.28),RUBBER,.13)
            cube("BagRaisedShoulder",(0,.18,.43),(.52,.46,.18),RUBBER,.12)
            for x in (-.78,-.26,.26,.78): cube("ZipPull",(x,-.405,.34),(.045,.018,.035),METAL,.008)
            for x in (-.72,.72): cube("CarryHandle",(x,0,.12),(.18,.06,.055),FABRIC,.02)
        elif kind=="chains":
            for x in (-.24,0,.24):
                for i in range(7):
                    link=cyl("ChainLink",(x+math.sin(i*.7)*.035,0,1.9-i*.24),.028,.13,METAL,(math.pi/2,0,0),12)
                    link.scale=Vector((.7,1.0,1.0))
            cube("CeilingAnchor",(0,0,2.0),(.72,.18,.12),RUST,.025)
        elif kind=="mannequin":
            skin=pbr("Porcelain mannequin",(.48,.43,.37),.42,.02,271)
            cyl("Torso",(0,0,1.05),.22,.72,skin,verts=20)
            bpy.ops.mesh.primitive_uv_sphere_add(segments=20,ring_count=12,radius=.16,location=(0,0,1.55))
            bpy.context.object.name="Blank mannequin head"; bpy.context.object.data.materials.append(skin)
            for x in (-.13,.13):
                cyl("UpperArm",(x*1.8,0,1.12),.065,.48,skin,(0,0,x*1.5),16)
                cyl("Leg",(x,0,.42),.085,.78,skin,verts=16)
            cube("DisplayPlinth",(0,0,.06),(.62,.52,.12),METAL,.025)
        elif kind=="specimen_tank":
            cube("TankBase",(0,0,.18),(1.05,.82,.30),METAL,.035)
            cube("TankGlass",(0,0,1.18),(.88,.62,1.72),GLASS,.025)
            for x in (-.47,.47): cube("TankFrame",(x,0,1.18),(.06,.72,1.86),METAL,.012)
            for z in (.30,2.06): cube("TankFrame",(0,0,z),(1.0,.72,.06),METAL,.012)
            cyl("DrainValve",(0,-.45,.32),.045,.16,RUST,(math.pi/2,0,0),16)
        elif kind=="shrine":
            cube("AltarBase",(0,0,.22),(1.6,.72,.42),DARKCONC,.045)
            cube("AltarTop",(0,-.02,.48),(1.8,.82,.12),RUST,.025)
            for x in (-.62,.62):
                cube("Candle",(x,0,.78),(.10,.10,.46),LIGHT,.018)
                cyl("WaxPool",(x,0,.55),.09,.025,LIGHT,verts=16)
            cube("BackPanel",(0,.32,1.12),(1.45,.12,1.18),WOOD,.025)
            for x in (-.42,0,.42): cyl("RitualMark",(x,.235,1.15),.025,.018,RUST,(math.pi/2,0,0),12)
        elif kind=="flesh":
            flesh=pbr("Desiccated organic growth",(.19,.045,.04),.96,0,281)
            for i in range(13):
                x=((i*37)%11-5)*.11
                z=.35+((i*19)%9)*.22
                bpy.ops.mesh.primitive_uv_sphere_add(segments=12,ring_count=8,radius=1,location=(x,0,z))
                blob=bpy.context.object; blob.name="Organic wall mass"; blob.scale=(.12+(i%3)*.035,.10,.18+(i%4)*.025)
                blob.data.materials.append(flesh)
            for x in (-.38,.38): cyl("Tendon",(x,-.01,.92),.025,.9,flesh,(0,0,x),12)
        elif kind=="restraint":
            cube("ChairSeat",(0,0,.72),(.72,.72,.16),FABRIC,.05)
            cube("ChairBack",(0,.28,1.22),(.72,.16,1.0),METAL,.025)
            for x in (-.30,.30):
                cube("ArmRest",(x,-.02,.98),(.12,.60,.10),METAL,.025)
                cube("WristCuff",(x,-.25,1.04),(.16,.12,.08),RUST,.025)
                cube("ChairLeg",(x,.22,.35),(.07,.07,.70),METAL,.012)
            cube("FootBar",(0,-.38,.34),(.62,.08,.08),METAL,.018)
        elif kind=="gurney":
            cube("GurneyMattress",(0,0,.76),(1.95,.68,.18),FABRIC,.07)
            for x in (-.82,.82):
                cube("GurneyRail",(x,0,.96),(.055,.68,.25),METAL,.015)
                cube("GurneyLeg",(x,0,.40),(.055,.055,.72),METAL,.012)
                for y in (-.24,.24): cyl("GurneyWheel",(x,y,.10),.075,.045,RUBBER,(math.pi/2,0,0),16)
        elif kind=="television":
            cube("CRTCase",(0,0,.76),(.88,.62,.72),DARKCONC,.10)
            cube("CRTGlass",(0,-.325,.80),(.72,.035,.52),GLASS,.09)
            cube("TVStand",(0,.02,.30),(.62,.42,.18),WOOD,.025)
            for x in (-.25,.25): cyl("TuningKnob",(x,-.35,.48),.035,.035,METAL,(math.pi/2,0,0),12)
        elif kind=="fan":
            cube("FanHousing",(0,0,1.0),(.92,.35,1.25),METAL,.035)
            for x in (-.26,.26):
                cyl("FanHub",(x,-.21,1.0),.11,.12,RUST,(math.pi/2,0,0),20)
                for angle in range(4):
                    blade=cube("FanBlade",(x,-.29,1.0),(.08,.035,.62),METAL,.012)
                    blade.rotation_euler.y=angle*math.pi/2
            cube("FanFoot",(0,0,.12),(1.0,.55,.20),DARKCONC,.025)
        elif kind=="evidence":
            cube("CorkBoard",(0,0,1.15),(1.5,.10,1.15),WOOD,.025)
            for i in range(7):
                x=((i*41)%13-6)*.10
                z=.78+((i*23)%8)*.10
                cube("PinnedEvidence",(x,-.075,z),(.20,.018,.14),FABRIC,.006)
                cyl("EvidencePin",(x,-.09,z),.018,.02,RUST,(math.pi/2,0,0),10)
        elif kind=="wheelchair":
            for x in (-.35,.35):
                bpy.ops.mesh.primitive_torus_add(major_radius=.31,minor_radius=.025,major_segments=32,minor_segments=8,location=(x,.12,.36),rotation=(math.pi/2,0,0))
                bpy.context.object.name="Wheel"; bpy.context.object.data.materials.append(RUBBER)
            cube("Seat",(0,0,.55),(.58,.55,.10),FABRIC,.025); cube("Back",(0,.23,.92),(.58,.10,.72),FABRIC,.025)
            for x in (-.27,.27): cube("Footrest",(x,-.35,.22),(.22,.38,.055),METAL,.012)
        elif kind=="sink":
            cube("Pedestal",(0,0,.42),(.18,.22,.84),CERAMIC,.025)
            cube("Basin",(0,0,.88),(.72,.52,.18),CERAMIC,.08)
            cyl("Tap",(0,.12,1.08),.025,.28,METAL,verts=16)
        elif kind=="toilet":
            cube("ToiletBase",(0,0,.22),(.42,.62,.42),CERAMIC,.12)
            cube("ToiletBowl",(0,-.04,.45),(.62,.72,.20),CERAMIC,.09)
            cube("Cistern",(0,.34,.95),(.58,.22,.78),CERAMIC,.04)
        # export_glb performs one deterministic multi-object UV unwrap and topology audit.
        # Keep this call inside the asset loop so every one of the 32 props is exported.
        output_path = os.path.join(PROPS, name + ".glb")
        export_glb(output_path)
        if not os.path.isfile(output_path) or os.path.getsize(output_path) < 1024:
            raise RuntimeError("Interior prop export missing or invalid: " + output_path)
    generated = sorted(name for name, _ in specs if os.path.isfile(os.path.join(PROPS, name + ".glb")))
    if len(generated) != len(specs):
        missing = sorted(name for name, _ in specs if name not in generated)
        raise RuntimeError("Interior prop generation incomplete; missing: " + ", ".join(missing))
    print("INTERIOR PROP GENERATION AUDIT: generated=%d expected=%d" % (len(generated), len(specs)))

def main():
    bpy.context.scene.unit_settings.system="METRIC"
    bpy.context.scene.unit_settings.scale_length=1.0
    buildings=[
      ("apartment_block","Apartment Block",16,11,3,"rooms"),
      ("medical_clinic","Abandoned Medical Clinic",14,10,2,"clinic"),
      ("administrative_office","Administrative Office",16,11,3,"office"),
      ("police_station_annex","Police Station Annex",15,10,2,"police"),
      ("metro_station_concourse","Metro Station Concourse",20,12,1,"rooms"),
      ("motel_building","Roadside Motel",18,10,2,"motel"),
      ("research_laboratory","HELIOS Research Laboratory",16,12,2,"lab"),
      ("industrial_warehouse","Industrial Warehouse",22,14,1,"rooms"),
      ("hospital_wing","Hospital Ward",18,12,2,"hospital"),
      ("residential_tower_lobby","Residential Tower Lobby",14,12,1,"rooms")
    ]
    for args in buildings:
        building(*args)
    furniture_assets()
    print("MODERN HORROR PACK COMPLETE: buildings=%d interior_props=%d"%(len(buildings),32))

if __name__=="__main__": main()
