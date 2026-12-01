#!/usr/bin/env python3
"""Conservative PBR cleanup for Ara3D characters.
Reduces high-frequency fabric normal-map aliasing while preserving skin detail,
character geometry, skinning, facial shapes and animation clips.
"""
import bpy, os
ROOT=os.environ.get("BLACK_FOG_ASSET_OUT","black_fog/assets")
CHAR_DIR=os.path.join(ROOT,"characters")

def clear_scene():
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.object.delete(use_global=False)

def classify(name):
    low=name.lower()
    if any(k in low for k in ("skin","face","body","head","hand")): return "skin",.52
    if any(k in low for k in ("metal","steel","weapon","buckle","zipper")): return "metal",.48
    if any(k in low for k in ("hair","leather","boot","shoe")): return "leather",.68
    return "fabric",.82

def colorize_material(mat, color, mode="COLOR", factor=0.88):
    """Tint a textured garment without discarding its authored texture detail."""
    nodes=mat.node_tree.nodes
    links=mat.node_tree.links
    bs=next((n for n in nodes if n.type=="BSDF_PRINCIPLED"),None)
    if bs is None: return False
    base=bs.inputs.get("Base Color")
    if base is None: return False
    existing=next((n for n in nodes if n.type=="MIX_RGB" and n.label=="BLACK FOG garment tint"),None)
    if existing is None:
        mix=nodes.new("ShaderNodeMixRGB")
        mix.label="BLACK FOG garment tint"
        mix.name="BLACK_FOG_GARMENT_TINT"
        mix.blend_type=mode
        mix.inputs["Fac"].default_value=factor
        mix.inputs["Color2"].default_value=color
        if base.is_linked:
            source=base.links[0].from_socket
            links.new(source,mix.inputs["Color1"])
            for link in list(base.links): links.remove(link)
        else:
            mix.inputs["Color1"].default_value=base.default_value
        links.new(mix.outputs["Color"],base)
    else:
        existing.blend_type=mode
        existing.inputs["Fac"].default_value=factor
        existing.inputs["Color2"].default_value=color
    return True

def character_tint(path, mat_name):
    low=mat_name.lower()
    is_emily=os.path.basename(path).lower().startswith("emily")
    if "backpack" in low:
        return (0.20,0.22,0.095,1.0),"MULTIPLY",0.78
    if any(k in low for k in ("techwear jacket","jacket","overcoat")):
        if is_emily:
            return (1.0,0.15,0.22,1.0),"MULTIPLY",0.90
        return (0.20,0.18,0.16,1.0),"MULTIPLY",0.92
    if any(k in low for k in ("baggy jeans","fatigue pants","trousers","pants")):
        return (0.16,0.17,0.19,1.0),"MULTIPLY",0.82
    return None

def soften_fabric_normals(mat):
    nodes=mat.node_tree.nodes
    bs=next((n for n in nodes if n.type=="BSDF_PRINCIPLED"),None)
    if bs is None: return
    if not bs.inputs["Normal"].is_linked: return
    normal_socket=bs.inputs["Normal"]
    source_nodes=[link.from_node for link in list(normal_socket.links)]
    for node in source_nodes:
        if node.type=="NORMAL_MAP":
            if "Strength" in node.inputs:
                node.inputs["Strength"].default_value=0.12
        elif node.type=="BUMP":
            if "Strength" in node.inputs:
                node.inputs["Strength"].default_value=0.08
            if "Distance" in node.inputs:
                node.inputs["Distance"].default_value=min(float(node.inputs["Distance"].default_value),0.015)
        else:
            # Direct high-frequency normal texture connection: remove it for cloth.
            mat.node_tree.links.remove(next(link for link in list(normal_socket.links) if link.from_node==node))
    # If there is a normal-map node, keep its image but use a restrained strength.
    # This preserves broad folds while avoiding dense screen-space ribbing.

def enhance(path):
    clear_scene()
    bpy.ops.import_scene.gltf(filepath=path)
    mats=[]
    for obj in bpy.context.scene.objects:
        for slot in getattr(obj,"material_slots",[]):
            if slot.material and slot.material.use_nodes and slot.material not in mats:
                mats.append(slot.material)
    tinted_jacket=0
    tinted_backpack=0
    for mat in mats:
        kind,rough=classify(mat.name)
        tint=character_tint(path,mat.name)
        if tint is not None:
            tint_color,tint_mode,tint_factor=tint
            applied=colorize_material(mat,tint_color,tint_mode,tint_factor)
            if applied and any(k in mat.name.lower() for k in ("techwear jacket","jacket","overcoat")):
                tinted_jacket += 1
            if applied and "backpack" in mat.name.lower():
                tinted_backpack += 1
        nodes=mat.node_tree.nodes
        bs=next((n for n in nodes if n.type=="BSDF_PRINCIPLED"),None)
        if bs is None: continue
        if kind=="fabric":
            soften_fabric_normals(mat)
        elif not bs.inputs["Normal"].is_linked:
            bs.inputs["Normal"].default_value=(0.0,0.0,1.0)
        if not bs.inputs["Roughness"].is_linked:
            bs.inputs["Roughness"].default_value=rough
        if kind in ("fabric","skin"):
            bs.inputs["Metallic"].default_value=0.0
        if kind=="skin":
            if "Specular IOR Level" in bs.inputs:
                bs.inputs["Specular IOR Level"].default_value=.28
            if "Subsurface Weight" in bs.inputs:
                bs.inputs["Subsurface Weight"].default_value=.035
        print("CHARACTER PBR MATERIAL:",os.path.basename(path),mat.name,"class=",kind,"roughness=",rough,"tinted=",tint is not None)
    if os.path.basename(path).lower() in ("adam_cole.glb","emily_cole.glb"):
        print("LEAD GARMENT TINT AUDIT:",os.path.basename(path),"jacket_materials=",tinted_jacket,"backpack_materials=",tinted_backpack)
        if tinted_jacket < 1 or tinted_backpack < 1:
            raise RuntimeError("Lead character jacket/backpack material tint was not applied: "+path)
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
    for name in names:
        path=os.path.join(CHAR_DIR,name+".glb")
        if not os.path.isfile(path): raise FileNotFoundError(path)
        enhance(path)
    print("CHARACTER PBR PASS:",len(names),"rigged GLBs processed")
if __name__=="__main__": main()
