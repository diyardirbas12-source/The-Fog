#!/usr/bin/env python3
"""Embed authored AO PNG maps directly into GLB buffers and bind glTF occlusionTexture slots."""
import json, pathlib, re, struct, sys

def norm(value):
    return re.sub(r"[^a-z0-9]", "", value.lower())

def patch(path, texture_dir):
    data=path.read_bytes()
    if data[:4] != b"glTF":
        raise ValueError(f"{path}: not a GLB")
    version,total=struct.unpack_from("<II",data,4)
    if version != 2 or total != len(data):
        raise ValueError(f"{path}: invalid GLB header")
    chunks=[]; offset=12
    while offset+8 <= len(data):
        length,kind=struct.unpack_from("<II",data,offset); offset+=8
        chunks.append((kind,data[offset:offset+length])); offset+=length
    ji=next((i for i,(k,_) in enumerate(chunks) if k==0x4E4F534A),None)
    bi=next((i for i,(k,_) in enumerate(chunks) if k==0x004E4942),None)
    if ji is None or bi is None: raise ValueError(f"{path}: missing JSON or BIN chunk")
    doc=json.loads(chunks[ji][1].decode("utf-8").rstrip(" \\t\\r\\n\\0"))
    binary=bytearray(chunks[bi][1])
    images=doc.setdefault("images",[]); textures=doc.setdefault("textures",[])
    views=doc.setdefault("bufferViews",[]); materials=doc.get("materials",[])
    buffer=doc.setdefault("buffers",[{"byteLength":len(binary)}])[0]
    bound=0; missing=[]
    ao_files=list(texture_dir.glob("*_AO.png"))
    for material in materials:
        key=norm(str(material.get("name","")))
        matches=[f for f in ao_files if norm(f.stem[:-3])==key or norm(f.stem).startswith(key+"ao")]
        if not matches:
            matches=[f for f in ao_files if key and (key in norm(f.stem) or norm(f.stem).replace("ao","")==key)]
        if not matches:
            missing.append(material.get("name","<unnamed>")); continue
        png=matches[0].read_bytes()
        while len(binary)%4: binary.append(0)
        view_index=len(views); image_index=len(images); texture_index=len(textures)
        views.append({"buffer":0,"byteOffset":len(binary),"byteLength":len(png)})
        binary.extend(png)
        images.append({"name":matches[0].stem,"bufferView":view_index,"mimeType":"image/png"})
        textures.append({"source":image_index})
        material["occlusionTexture"]={"index":texture_index,"strength":0.35}
        bound+=1
    if bound==0:
        raise ValueError(f"{path}: no AO PNG matched materials; materials={[m.get('name') for m in materials[:12]]}; maps={len(ao_files)}")
    buffer["byteLength"]=len(binary)
    chunks[ji]=(0x4E4F534A,json.dumps(doc,separators=(",",":"),ensure_ascii=False).encode("utf-8"))
    chunks[bi]=(0x004E4942,bytes(binary))
    out=bytearray(b"glTF"+struct.pack("<II",2,0))
    for kind,payload in chunks:
        payload=payload+(b" " if kind==0x4E4F534A else b"\\0")*((4-len(payload)%4)%4)
        out.extend(struct.pack("<II",len(payload),kind)); out.extend(payload)
    struct.pack_into("<I",out,8,len(out)); path.write_bytes(out)
    print(f"GLB AO EMBED PASS: {path} bound={bound} missing={len(missing)}")
    if missing: print("GLB AO MATERIALS WITHOUT MAP:",", ".join(map(str,missing)))
    return bound

if __name__=="__main__":
    if len(sys.argv)<3: raise SystemExit("usage: embed_glb_occlusion.py TEXTURE_DIR GLB...")
    root=pathlib.Path(sys.argv[1])
    total=sum(patch(pathlib.Path(arg),root) for arg in sys.argv[2:])
    print("GLB AO EMBED TOTAL:",total)
