#!/usr/bin/env python3
"""Bind already-embedded AO images to glTF 2.0 material occlusionTexture slots."""
import json, pathlib, struct, sys

def patch(path: pathlib.Path) -> int:
    data=path.read_bytes()
    if data[:4] != b"glTF":
        raise ValueError(f"{path}: not a GLB")
    version,total=struct.unpack_from("<II",data,4)
    if version != 2 or total != len(data):
        raise ValueError(f"{path}: invalid GLB header")
    chunks=[]
    offset=12
    while offset+8 <= len(data):
        length,kind=struct.unpack_from("<II",data,offset); offset+=8
        payload=data[offset:offset+length]; offset+=length
        chunks.append((kind,payload))
    json_index=next((i for i,(kind,_) in enumerate(chunks) if kind==0x4E4F534A),None)
    if json_index is None: raise ValueError(f"{path}: JSON chunk missing")
    doc=json.loads(chunks[json_index][1].decode("utf-8").rstrip(" \t\r\n\0"))
    images=doc.get("images",[])
    textures=doc.get("textures",[])
    texture_for_image={t.get("source"):i for i,t in enumerate(textures) if "source" in t}
    bound=0
    for material in doc.get("materials",[]):
        name=material.get("name","")
        candidates=[i for i,img in enumerate(images) if img.get("name","").startswith(name+"_AO")]
        if not candidates:
            continue
        texture_index=texture_for_image.get(candidates[0])
        if texture_index is None:
            continue
        material["occlusionTexture"]={"index":texture_index,"strength":0.35}
        bound+=1
    if bound == 0:
        raise ValueError(f"{path}: no embedded AO texture could be bound")
    encoded=json.dumps(doc,separators=(",",":"),ensure_ascii=False).encode("utf-8")
    encoded += b" " * ((4-len(encoded)%4)%4)
    chunks[json_index]=(0x4E4F534A,encoded)
    output=bytearray(b"glTF"+struct.pack("<II",2,0))
    for kind,payload in chunks:
        output.extend(struct.pack("<II",len(payload),kind))
        output.extend(payload)
    struct.pack_into("<I",output,8,len(output))
    path.write_bytes(output)
    print(f"GLB AO TEXTURE BOUND: {path} materials={bound}")
    return bound

if __name__=="__main__":
    total=0
    for arg in sys.argv[1:]:
        total += patch(pathlib.Path(arg))
    print("GLB AO BINDING TOTAL:",total)
