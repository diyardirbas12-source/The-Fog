#!/usr/bin/env python3
"""Download a curated set of real CC0 GLB building and interior assets.

Sources and exact asset URLs are pinned so CI does not silently change models.
Every downloaded file is checked as binary glTF 2.0 and recorded with SHA-256.
The strict photoreal asset validator remains responsible for PBR/UV/embedded-data checks.
"""
from __future__ import annotations
import hashlib, json, pathlib, struct, urllib.request, urllib.parse

ROOT = pathlib.Path("black_fog/assets")
USER_AGENT = "BLACK-FOG-CC0-Asset-Acquirer/1.0"
BUILDINGS = {
    "abandoned-house": "https://cdn.mint.gg/owned-artifacts/0ef2eb2fc2a2b569210853873f902a98cc741fe4a1dd98847fa31de97f86c2cc",
    "apartment-tower-block": "https://cdn.mint.gg/owned-artifacts/7fb990653cda8d88b941cb30e03141b28e8fd1c90cceb10ab01399bfac90972a",
    "art-deco-apartment-building": "https://cdn.mint.gg/owned-artifacts/24aa5a7486e8cb05ebcf73a4b4458ac4a71cf18079bd342b8222380a3417ca5f",
    "brick-apartment-building": "https://cdn.mint.gg/owned-artifacts/35536cb38fec89f572411ad234812675a5af7ce3b8b6b0b5d7a3993dc7bb48bd",
    "brownstone-townhouse": "https://cdn.mint.gg/owned-artifacts/18ae1072d6ae17042216d3c05103222e0872c47f49acddba6a7070d4870ae250",
    "city-block-corner-building": "https://cdn.mint.gg/owned-artifacts/755780e1d5ce97112c255008026282102e9467e74457754a84561f0cd90d16dc",
    "hospital-building": "https://cdn.mint.gg/owned-artifacts/7145cfefcea5448e0b982084d66776ac8f4704b14d091b013fff5e789a679ba0",
    "industrial-factory-building": "https://cdn.mint.gg/owned-artifacts/6fa192df616f841564f0d19e7c47346f162561f7f17d2f2a16681fa6b75eb2aa",
    "police-station-building": "https://cdn.mint.gg/owned-artifacts/3735a255e18f9a2669aca3b3db7bb6106250d1cbd14f56e8cbba2e0f1312b41f",
    "victorian-townhouse": "https://cdn.mint.gg/owned-artifacts/2df2573cc57de39be1b2cc28d03ae2f094f2fa9634f8c164be101f16fa3681cd",
    "brick-train-station": "https://cdn.mint.gg/owned-artifacts/60a6fa986ad502b599a176424c7a9dc33696545f1e7cf51752f780c4b0f33685",
    "mid-rise-office-building": "https://cdn.mint.gg/owned-artifacts/ffeaa96d4fd75ca1755a39aa202f4a5605df828abdd73edeec50c3739fdb49b6",
}
INTERIORS = {
    "fire-extinguisher": "https://cdn.mint.gg/owned-artifacts/e07304ca64d3955fcaf6a30df3172f6b714b98a3a2291111120dcf4c9d92bb53",
    "stainless-pedal-trash-can": "https://cdn.mint.gg/owned-artifacts/8a23c805af27350e102336f51164ac57d5a93cf7a464a6d0ad865ca0737d47a9",
    "tall-bathroom-storage-cabinet": "https://cdn.mint.gg/owned-artifacts/fee5921fbff95be2806143a8c070151bc168a94e372320710a1e32add3b203eb",
    "wooden-bathroom-vanity": "https://cdn.mint.gg/owned-artifacts/42e8a2c456a47e0a19520e146522a9937aff7b6c9971aef6d8427d0fc8fff960",
    "clawfoot-bathtub": "https://cdn.mint.gg/owned-artifacts/d00e60718c8e59e97bd168a501d836d63dc10ce179da0c22d22382de6ec5c5b2",
    "wall-mounted-toilet": "https://cdn.mint.gg/owned-artifacts/32746877d863058dab3257abae7a614874c94edc5da59a8afcab4e295ae0ed52",
    "wall-urinal": "https://cdn.mint.gg/owned-artifacts/8ad5222beb685fc873b4b275d917bd4b33fcbf51915c2c43574bec034f7e63f9",
    "wicker-laundry-basket": "https://cdn.mint.gg/owned-artifacts/92a56234105fbf408189adb183bbc98e136b17d0bec9a53a2a5f6a663dc80e49",
    "window-curtains": "https://cdn.mint.gg/owned-artifacts/010b7788cb65af4e8ed64ca858f0cec4274b212cb8fc16585094f546da6f4597",
    "bedroom-wardrobe": "https://cdn.mint.gg/owned-artifacts/f800cbc2562e1074002cf6b9417d50d5eea37018c56906f6aefcb0bda2b5fe55",
    "black-leather-sofa": "https://cdn.mint.gg/owned-artifacts/139e770e552717682b84916b10487d7bbf78945d8b159221629e0a17e22f0a97",
    "chest-of-drawers": "https://cdn.mint.gg/owned-artifacts/0799866a25d811d3dd7b6268fdf72d85741b224017fa30c08a51c2aa27ec0f48",
    "double-bed-with-headboard": "https://cdn.mint.gg/owned-artifacts/730c40081716b12f9a7766a5b7a90cb800f14b50db41fa583c8942bf9f780e98",
    "executive-leather-office-chair": "https://cdn.mint.gg/owned-artifacts/769dd2eae7717f2e6469b6683d1f8837aeeb25f39df0fb7dfdf290dc21966b2f",
    "corner-bookshelf": "https://cdn.mint.gg/owned-artifacts/f2358a0dcd737f7b4c3881a9e47dd02a4c9a5a31cc92816a9cca2c704474fcef",
    "dining-table-set": "https://cdn.mint.gg/owned-artifacts/03705c786393ae79b6a252c752c82efe51b469eac26b3f21aba8a47b2ea4a2cc",
    "folding-wooden-chair": "https://cdn.mint.gg/owned-artifacts/e490eeaf2678e2005d4279fe94844548206deecf3792a47b22f9f32fd66e15e5",
    "glass-coffee-table": "https://cdn.mint.gg/owned-artifacts/8e0073afd32f57d369bcbc33a4be4b5bd698ca93ccbf78042f9c63020f3cc572",
    "hall-tree-bench": "https://cdn.mint.gg/owned-artifacts/7799d9e9f988fa79fc36fb7616c460091352188a6e6c8c54aebcd6f46a9b1e06",
    "desktop-computer-monitor": "https://cdn.mint.gg/owned-artifacts/0981c70cfd89a275e9318bfcc63f452666b2513064bb9c084036704d7f13adc1",
    "desktop-computer-speakers": "https://cdn.mint.gg/owned-artifacts/7e854a15c8e3e490d6d7a22f3020d6362538f344974303eaec29bdb8dcf2cbb3",
    "desktop-inkjet-printer": "https://cdn.mint.gg/owned-artifacts/18c70f42d756ddcdd7e9fedef46499b6bdbd3e4a768a7820e1c9ad5c5fefde70",
    "security-surveillance-camera": "https://cdn.mint.gg/owned-artifacts/1ac9eff9fd949f554d880f61219f0eddb052f6052d527c37074f466aeebde013",
    "vintage-rotary-telephone": "https://cdn.mint.gg/owned-artifacts/22589e0b4b5fde531f25d6c0bd716c4c58c592078feec6581d5b208e84b50e76",
    "vintage-crt-television": "https://cdn.mint.gg/owned-artifacts/cb2fcd412c022aeaaf0fc8e6d4ba249614980341fda8183d6ae4c0af0fed2a69",
    "walkie-talkie": "https://cdn.mint.gg/owned-artifacts/cfa3b287b3c692adaa4a2bdc933c9e0e13adca399559a3fb18ce1a77aa56884e",
    "office-desk-phone": "https://cdn.mint.gg/owned-artifacts/ab0858721f753eed5688004c85a72181b03a54fc18af616ca690114cbef9f3fa",
    "projector": "https://cdn.mint.gg/owned-artifacts/2bafb4108bbedf6b3660d08728d3680550b81fb6cbd8baa913f080957243fc6b",
    "data-center-server-rack": "https://cdn.mint.gg/owned-artifacts/2a7808cabad02c41a2b3b0afd523348de1537bb2a9dade582a43fe870167cc3d",
    "old-brick-cell-phone": "https://cdn.mint.gg/owned-artifacts/c672ebf2bf27e83b9298dce255700d3c6e03ec01c560b7680b6a1d6740a0823e",
    "audio-cassette-tape": "https://cdn.mint.gg/owned-artifacts/16e38c8cd1343834fde0dd51243f64d2b16beefc55db53d04a2d621504556ab3",
    "aa-battery": "https://cdn.mint.gg/owned-artifacts/f74a9dd0ee8cbc42dbdf4c62b1170604e718a4a593bcd77af03aeea359505325",
}
PROPS = {
    "emily_pump_shotgun": "https://tevy.dev/models/pump-shotgun/v1/lod0.glb",
    "adam_olive_backpack": "https://cdn.mint.gg/owned-artifacts/62a716797b44817f943406ed866bbbbebc30d07a0a17c86bf3859cbbbb1bb3a3",
    "emily_olive_backpack": "https://cdn.mint.gg/owned-artifacts/62a716797b44817f943406ed866bbbbebc30d07a0a17c86bf3859cbbbb1bb3a3",
    "hospital_bed": "https://cdn.mint.gg/owned-artifacts/617638f1fecda1335e7639c972810a9bf08d4d5ac912620ea3968df2312a808c",
    "iv_drip_stand": "https://tevy.dev/models/abandoned-iv-stand/v1/lod0.glb",
    "patient_monitor": "https://cdn.mint.gg/owned-artifacts/943fefe176a1525c08b85e0147d11b6370c35f7ffaef3792b3d108ce7f1e83b2",
    "wheelchair": "https://cdn.mint.gg/owned-artifacts/8fd58eb4c78579c853b85fd9a6d241ed959747180649942927ec3408a3854489",
    "crash_cart": "https://cdn.mint.gg/owned-artifacts/f83ae0bbd3b3193bcfd3e43512dda63d75194a7d02dd7e285b83ccfae0b30bcf",
    "ventilator": "https://cdn.mint.gg/owned-artifacts/3617f088282f6a4ef7bccb5fecfe2ab39e1610dc210d0d1a8dda08686f543626",
    "metro_car": "https://cdn.mint.gg/owned-artifacts/055e9d37e96d7f5410ae0a74c018a764cf8819d9353d9cfca868f9fad9365622",
    "retro_beige_desktop_computer": "https://cdn.mint.gg/owned-artifacts/b219a854c3f8d67267d8dbb1f71011099c68c1ca8351ad5a8192b3f9de89cd19",
    "office_desk": "https://cdn.mint.gg/owned-artifacts/9bb844a2f150c19fcf45c078df15cde55d60129d944eb562985481d6168b0928",
    "office_chair": "https://cdn.mint.gg/owned-artifacts/7c75358dfba7a5ba2fce6827c1a0325bec7bcff6617c6520e639806dc5fe9377",
    "fire_exit_door": "https://tevy.dev/models/steel-security-door/v1/lod0.glb",
    "steel_security_door": "https://tevy.dev/models/steel-security-door/v1/lod0.glb",
}
WORLD_ASSETS = {
    # Full artist-authored 360 x 360 m residential city environment with 9 linked street/building tiles.
    "graven_neighborhood": "https://www.innerscene.com/api/library/residential-neighbourhood-360-x-360-m-9-tiles-bbc640be/download",
}
CHARACTERS = {
    # Real CC0 rigged humans with four baked locomotion clips and 56-bone skeletons.
    "adam_cole": "https://tevy.dev/models/casual-walker/v1/lod0.glb",
    "emily_cole": "https://tevy.dev/models/hiker/v1/lod0.glb",
    "police_officer_male": "https://tevy.dev/models/road-worker/v1/lod0.glb",
    "police_officer_female": "https://tevy.dev/models/cyclist/v1/lod0.glb",
    "victor_hall": "https://tevy.dev/models/dog-walker/v1/lod0.glb",
    "mara_voss": "https://tevy.dev/models/pit-crew/v1/lod0.glb",
    "elias_rook": "https://tevy.dev/models/astronaut/v1/lod0.glb",
}
CHARACTER_SOURCE_NOTES = {
    "adam_cole": "Casual Walker: male hoodie and jeans; base model, not final reference match.",
    "emily_cole": "Hiker: female outdoor jacket and day pack; base model, not final reference match.",
    "police_officer_male": "Road Worker: rigged male emergency-role base; uniform does not yet match police reference.",
    "police_officer_female": "Cyclist: rigged female base; uniform does not yet match police reference.",
    "victor_hall": "Dog Walker: older male jacket and cap; closest role/age match.",
    "mara_voss": "Pit Crew Member: blue work overall; character appearance needs story-specific customization.",
    "elias_rook": "Astronaut: enclosed white suit; used as HELIOS containment-suit base.",
}
ROAD_ASSETS = {
    # CC0 modular four-lane road surface: 16 x 12 m authored tile, with lane markings and concrete gutters.
    "four-lane-city-road-12-m": "https://tevy.dev/models/four-lane-city-road-12-m/v1/lod0.glb",
}
VEGETATION = {
    "norway_spruce": "https://cdn.mint.gg/owned-artifacts/ec53c4eb75dc9b474dc4ba5f96f6768ec432bb8ace2d03aed02521e0cb7c4508",
    "spooky_tree": "https://cdn.mint.gg/owned-artifacts/469fd50fc08c65a662c5a8ca201609fb6dc63930682e890fd709a2e278212f9d",
}

def download(group: dict[str, str], folder: pathlib.Path, category: str) -> list[dict]:
    folder.mkdir(parents=True, exist_ok=True)
    records = []
    for slug, url in group.items():
        target = folder / f"{slug}.glb"
        req = urllib.request.Request(url, headers={"User-Agent": USER_AGENT})
        with urllib.request.urlopen(req, timeout=120) as response:
            data = response.read()
        if len(data) < 1024 or data[:4] != b"glTF":
            raise SystemExit(f"Invalid or truncated GLB download: {slug} ({len(data)} bytes)")
        version, declared = struct.unpack_from("<II", data, 4)
        if version != 2 or declared != len(data):
            raise SystemExit(f"Invalid GLB v2 header/length: {slug}")
        target.write_bytes(data)
        records.append({
            "slug": slug, "category": category, "source": urllib.parse.urlparse(url).netloc,
            "license": "CC0 1.0 Universal", "url": url, "bytes": len(data),
            "sha256": hashlib.sha256(data).hexdigest(),
            "path": str(target).replace("\\", "/"),
        })
        print(f"CC0 GLB ACQUIRED: {slug} bytes={len(data)} sha256={records[-1]['sha256']}")
    return records

def main() -> None:
    records = download(BUILDINGS, ROOT / "buildings", "building")
    records += download(INTERIORS, ROOT / "interiors", "interior_prop")
    records += download(PROPS, ROOT / "props", "required_prop")
    records += download(VEGETATION, ROOT / "vegetation", "vegetation")
    records += download(CHARACTERS, ROOT / "characters", "human_character")
    records += download(WORLD_ASSETS, ROOT / "urban", "city_environment")
    records += download(ROAD_ASSETS, ROOT / "roads", "authored_road_module")
    manifest = ROOT / "CC0_ASSET_MANIFEST.json"
    manifest.write_text(json.dumps({
        "license": "CC0 1.0 Universal",
        "assets": records,
        "character_source_notes": CHARACTER_SOURCE_NOTES,
    }, indent=2) + "\\n")
    print(f"CC0 ASSET ACQUISITION COMPLETE: buildings={len(BUILDINGS)} interiors={len(INTERIORS)} required_props={len(PROPS)} vegetation={len(VEGETATION)} characters={len(CHARACTERS)} city_environment={len(WORLD_ASSETS)} total={len(records)}")
if __name__ == "__main__":
    main()
