#!/usr/bin/env python3
"""Add subtle, non-baked micro-surface PBR detail to Ara3D character materials.
Preserves skeletons and animation clips by importing/exporting each GLB through Blender.
"""
import bpy, os, math, random, tempfile, shutil
ROOT=os.environ.get("BLACK_FOG_ASSET_OUT","black_fog/assets")
CHAR_DIR=os.path.join(ROOT,"characters")
TEX_DIR=os.path.join(ROOT,"_character_pbr")
os.makedirs(TEX_DIR,exist_ok=True)

def clear_scene():
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.object.delete(use_global=False)
    for datablocks in (bpy.data.meshes,bpy.data.materials,bpy.data.images, bpy.data.armatures):
        pass

def make_texture(name,kind,seed,rough=.7):
    size=256
    image=bpy.data.images.new(name,width=size,height=size,alpha=False)
    rng=random.Random(seed)
    pixels=[]
    for y in range(size):
        for x in range(size):
            n=rng.random()
            grain=(math.sin(x*.71+seed)*math.sin(y*.63+seed*.5)+1)*.5
            if kind=="normal":
                # Extremely subtle micro-normal perturbation; no sculpted lighting/shadows.
                nx=.5+(n-.5)*.045+(grain-.5)*.018
                ny=.5+(rng.random()-.5)*.045
                pixels.extend((nx,ny,1.0,1.0))
            else:
                value=max(.05,min(1.0,rough+(n-.5)*.10+(grain-.5)*.035))
                pixels.extend((value,value,value,1.0))
    image.pixels=pixels
    image.filepath_raw=os.path.join(TEX_DIR,name+".png")
    image.file_format="PNG"
    image.save()
    return image

def classify(name):
    low=name.lower()
    if any(k in low for k in ("skin","face","body","head","hand")): return "skin",.57
    if any(k in low for k in ("metal","steel","weapon","buckle","zipper")): return "metal",.48
    if any(k in low for k in ("hair","leather","boot","shoe")): return "leather",.72
    return "fabric",.88

def enhance(path,index):
    clear_scene()
    bpy.ops.import_scene.gltf(filepath=path)
    mats=[]
    for obj in bpy.context.scene.objects:
        for slot in getattr(obj, "material_slots", []):
            if slot.material and slot.material.use_nodes and slot.material not in mats:
                mats.append(slot.material)
    for mi,mat in enumerate(mats):
        kind,rough=classify(mat.name)
        nodes=mat.node_tree.nodes
        links=mat.node_tree.links
        bs=next((n for n in nodes if n.type=="BSDF_PRINCIPLED"),None)
        if bs is None: continue
        if not bs.inputs["Normal"].is_linked:
            normal=make_texture(f"{os.path.basename(path)}_{mi}_MicroNormal", "normal",index*101+mi,rough)
            tex_n=nodes.new("ShaderNodeTexImage"); tex_n.image=normal; tex_n.label="Subtle micro normal"
            nm=nodes.new("ShaderNodeNormalMap"); nm.inputs["Strength"].default_value=.18 if kind=="skin" else .10
            links.new(tex_n.outputs["Color"],nm.inputs["Color"]); links.new(nm.outputs["Normal"],bs.inputs["Normal"])
        if not bs.inputs["Roughness"].is_linked:
            roughness=make_texture(f"{os.path.basename(path)}_{mi}_Roughness","rough",index*211+mi,rough)
            tex_r=nodes.new("ShaderNodeTexImage"); tex_r.image=roughness; tex_r.label="Material-specific roughness"
            links.new(tex_r.outputs["Color"],bs.inputs["Roughness"])
        if kind=="fabric":
            bs.inputs["Metallic"].default_value=0.0
        elif kind=="skin":
            bs.inputs["Metallic"].default_value=0.0
        print("CHARACTER PBR MATERIAL:",os.path.basename(path),mat.name,"class=",kind,"roughness=",rough)
    tmp=path+".pbr.tmp.glb"
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.export_scene.gltf(filepath=tmp,export_format="GLB",use_selection=True,
        export_apply=False,export_texcoords=True,export_normals=True,export_materials="EXPORT",
        export_image_format="AUTO",export_animations=True)
    if not os.path.isfile(tmp) or os.path.getsize(tmp)<1024:
        raise RuntimeError("Enhanced character GLB export failed: "+path)
    os.replace(tmp,path)
    print("CHARACTER PBR ENHANCED:",path,os.path.getsize(path))

def main():
    names=["adam_cole","emily_cole","police_officer_male","police_officer_female","victor_hall","mara_voss","elias_rook"]
    for i,name in enumerate(names):
        path=os.path.join(CHAR_DIR,name+".glb")
        if not os.path.isfile(path): raise FileNotFoundError(path)
        enhance(path,i+1)
    print("CHARACTER PBR PASS:",len(names),"rigged GLBs processed")
if __name__=="__main__": main()
