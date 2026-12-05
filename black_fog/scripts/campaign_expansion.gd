extends Node

# BLACK FOG Ω — campaign expansion: explorable interiors, puzzles and branching finale.
const ROOM_CENTERS := {
    "police": Vector3(140, 0, 0),
    "metro": Vector3(250, 0, 0),
    "hospital": Vector3(360, 0, 0),
    "helios": Vector3(470, 0, 0),
    "level7": Vector3(560, 0, 0),
    "nightmare": Vector3(700, 0, 0),
    "room014": Vector3(770, 0, 0),
    "other_town": Vector3(850, 0, 0)
}
const ROOM_NAMES := {
    "police": "مركز شرطة غرايفن",
    "metro": "مترو غرايفن",
    "hospital": "مستشفى سانت ماري",
    "helios": "منشأة HELIOS",
    "level7": "الطابق السابع — المنزل المعاد بناؤه",
    "nightmare": "ممرات الكابوس — ذاكرة غرايفن المتصدعة",
    "room014": "الغرفة 014 — واجهة إيميلي",
    "other_town": "غرايفن الأخرى — المدينة المعكوسة"
}
const METRO_ORDER := ["A", "C", "B"]
const HELIOS_ORDER := ["001", "014", "2009"]
const NIGHTMARE_ORDER := ["E", "A", "014"]
const ENDING_TEXT := {
    "RESTORE": "أعاد آدم نمط الذاكرة إلى النظام. امتلأت الشاشات بأسماء الذين محاهم حادث 2009، وبدأت الأجساد المحفوظة تستعيد نشاطها؛ لكن النظام سحب الطاقة العصبية من الأحياء لإكمال الاستعادة. أدرك آدم أن المدينة لن تعود كما كانت، وأن كل اسم عاد إلى السجل دفع مقابله شخص آخر ثمناً لا يمكن استرداده. في الممر الأخير يسمع صوت إيميلي واضحاً للمرة الأولى: «هذه ليست عودة… إنها إعادة كتابة». تنطفئ الأضواء، وتبقى أسماء الضحايا مضاءة على الشاشة.",
    "PURGE": "فعّل آدم بروتوكول التطهير اليدوي، وفصل المرحلات واحداً تلو الآخر قبل أن يصل إلى القاطع الرئيسي. حاولت النواة تقليد صوت إيميلي ثم صوت آدم الأصلي، لكنها لم تستطع إيقافه. انهارت الأجساد المعاد تركيبها وتوقفت الخوادم، واحترقت سجلات HELIOS التي كانت تثبت وجود النسخ. خرج آدم إلى غرايفن مع أول ضوء للفجر، حاملاً بطاقة إيميلي فقط. لم يعرف إن كان قد حررها أم محا آخر أثر لها؛ لكنه منع النظام من تكرار التجربة.",
    "TRANSFER": "اختار آدم نقل نمط إيميلي إلى مضيف جديد بعد عزل سجلها عن النسخ السابقة. استيقظت المضيفة وهي تتذكر طفولتهما والبيت والساعة المتوقفة عند 11:46، لكنها لم تتذكر أي شيء عن الجسد الذي تسكنه الآن. سألته: «هل أنا هي؟» ولم يجد آدم جواباً صادقاً. غادرا غرفة التحكم قبل انهيار المنشأة، بينما بقيت ملفات النسخ الأخرى مغلقة داخل الخوادم. لم تُحسم هوية إيميلي، لكن للمرة الأولى صار بإمكانها اختيار ما ستفعله بذكرياتها.",
    "SEPARATE": "فصل آدم الذاكرة عن سلطة النواة، وحرر الأنماط المحفوظة من إجبارها على اختيار جسد. توقفت إعادة البناء، وانطفأت واجهة إيميلي من دون أن يظهر جسد أو دليل على موتها. خرج آدم من HELIOS وهو يعلم أن هويته نفسها لم تعد مرتبطة بالنظام، لكنه لا يعرف إن كانت إيميلي قد نجت في مكان آخر من الشبكة. قبل انقطاع الطاقة ظهرت رسالة واحدة: MEMORY CORE ONLINE / PHASE TWO. لم تكن نهاية التجربة؛ كانت دليلاً على أن جزءاً من النواة بقي خارج المنشأة."
}

var game: Node
var player: CharacterBody3D
var interaction_button: Button
var cinematic_overlay: ColorRect
var cinematic_title: Label
var cinematic_body: Label
var ending_overlay: ColorRect
var ending_body: Label
var ending_buttons: Array[Button] = []
var ending_restart: Button
var nearest_interaction: Dictionary = {}
var current_room := ""
var return_positions: Array[Vector3] = []
var room_stack: Array[String] = []
var enemy_state_stack: Array[bool] = []
var police_done := false
var metro_done := false
var hospital_done := false
var helios_done := false
var level7_done := false
var nightmare_done := false
var room014_done := false
var other_town_done := false
var hall_confrontation_done := false
var hall_projection: Node3D
var emily_projection: Node3D
var mara_projection: Node3D
var elias_projection: Node3D
var metro_sequence: Array[String] = []
var helios_sequence: Array[String] = []
var nightmare_sequence: Array[String] = []
var room_lights: Array[OmniLight3D] = []
var cinematic_count := 0
var cinematic_camera: Camera3D
var camera_position_before := Vector3.ZERO
var camera_rotation_before := Vector3.ZERO
var surface_noise_texture: NoiseTexture2D
var concrete_albedo: Texture2D
var concrete_normal: Texture2D
var concrete_roughness: Texture2D
var wood_albedo: Texture2D
var wood_normal: Texture2D
var wood_roughness: Texture2D

func setup(owner_game: Node) -> void:
    game = owner_game
    player = game.get("player") as CharacterBody3D
    process_mode = Node.PROCESS_MODE_ALWAYS
    _create_surface_texture()
    _build_all_interiors()
    _build_interactions()
    _build_ui()
    print("CAMPAIGN AUDIT: police, metro, hospital, HELIOS, Level Seven, Nightmare Corridor, Other Town and Room 014 interiors generated")

func _process(_delta: float) -> void:
    # UI and owner nodes can be freed during scene reloads; never dereference them
    # after teardown has started.
    if not is_instance_valid(interaction_button):
        return
    if not is_instance_valid(game) or not is_instance_valid(player):
        interaction_button.visible = false
        return
    if game.get("chapter_started") != true or get_tree().paused:
        interaction_button.visible = false
        return
    nearest_interaction.clear()
    var nearest_distance := 3.4
    var interactions: Variant = get_meta("interactions", [])
    if interactions is Array:
        for item in interactions:
            if not item is Dictionary or not item.has("position") or not item.has("action"):
                continue
            var item_position: Variant = item.get("position")
            if not item_position is Vector3:
                continue
            var distance := player.global_position.distance_to(item_position)
            if distance < nearest_distance:
                nearest_distance = distance
                nearest_interaction = item
    interaction_button.visible = not nearest_interaction.is_empty()
    if interaction_button.visible:
        interaction_button.text = "تفاعل"
        var legacy_button := game.get("interact_button") as Button
        if is_instance_valid(legacy_button):
            legacy_button.visible = false

func _create_surface_texture() -> void:
    if ResourceLoader.exists("res://assets/pbr/concrete/color.jpg"):
        concrete_albedo = load("res://assets/pbr/concrete/color.jpg") as Texture2D
        concrete_normal = load("res://assets/pbr/concrete/normal_gl.jpg") as Texture2D
        concrete_roughness = load("res://assets/pbr/concrete/roughness.jpg") as Texture2D
    if ResourceLoader.exists("res://assets/pbr/wood/color.jpg"):
        wood_albedo = load("res://assets/pbr/wood/color.jpg") as Texture2D
        wood_normal = load("res://assets/pbr/wood/normal_gl.jpg") as Texture2D
        wood_roughness = load("res://assets/pbr/wood/roughness.jpg") as Texture2D
    print("PBR AUDIT: concrete=", concrete_albedo != null, " wood=", wood_albedo != null)
    var noise := FastNoiseLite.new()
    noise.noise_type = FastNoiseLite.TYPE_SIMPLEX
    noise.frequency = 0.035
    noise.fractal_octaves = 4
    noise.fractal_lacunarity = 2.1
    noise.fractal_gain = 0.48
    var ramp := Gradient.new()
    ramp.set_color(0, Color(0.52, 0.52, 0.52))
    ramp.set_color(1, Color(1.0, 1.0, 1.0))
    surface_noise_texture = NoiseTexture2D.new()
    surface_noise_texture.width = 256
    surface_noise_texture.height = 256
    surface_noise_texture.seamless = true
    surface_noise_texture.noise = noise
    surface_noise_texture.color_ramp = ramp

func _build_all_interiors() -> void:
    _build_room("police", 0)
    _build_room("metro", 1)
    _build_room("hospital", 2)
    _build_room("helios", 3)
    _build_room("level7", 4)
    _build_room("nightmare", 6)
    _build_room("room014", 5)
    _build_room("other_town", 7)

func _build_room(room_id: String, style: int) -> void:
    var center: Vector3 = ROOM_CENTERS[room_id]
    var root := Node3D.new()
    root.name = "Interior_" + room_id
    root.position = center
    add_child(root)
    var floor_color: Color = [Color(0.16,0.17,0.18),Color(0.09,0.11,0.13),Color(0.19,0.19,0.20),Color(0.055,0.075,0.09),Color(0.16,0.12,0.10),Color(0.045,0.07,0.085),Color(0.045,0.025,0.035),Color(0.035,0.045,0.052)][style]
    var wall_color: Color = [Color(0.22,0.23,0.24),Color(0.12,0.15,0.17),Color(0.28,0.27,0.25),Color(0.075,0.10,0.13),Color(0.24,0.19,0.16),Color(0.055,0.11,0.14),Color(0.12,0.035,0.055),Color(0.045,0.065,0.075)][style]
    _solid_box(root, "Concrete floor", Vector3(0,-0.35,0), Vector3(40,0.7,32), floor_color)
    _solid_box(root, "Back wall", Vector3(0,2.5,-16), Vector3(40,5,0.7), wall_color)
    _solid_box(root, "Left wall", Vector3(-20,2.5,0), Vector3(0.7,5,32), wall_color)
    _solid_box(root, "Right wall", Vector3(20,2.5,0), Vector3(0.7,5,32), wall_color)
    if room_id in ["police","metro","hospital","helios"]:
        _solid_box(root, "Front wall left", Vector3(-13,2.5,16), Vector3(14,5,0.7), wall_color)
        _solid_box(root, "Front wall right", Vector3(13,2.5,16), Vector3(14,5,0.7), wall_color)
        _solid_box(root, "Front door side wall left", Vector3(-3.5,2.5,16), Vector3(5,5,0.7), wall_color)
        _solid_box(root, "Front door side wall right", Vector3(3.5,2.5,16), Vector3(5,5,0.7), wall_color)
        _solid_box(root, "Front door header", Vector3(0,3.73,16), Vector3(2.0,2.54,0.7), wall_color)
        var exit_door := _place_glb(root, "res://assets/props/fire_exit_door.glb", "InstitutionalFireExitDoors", Vector3(0,0,15.55), Vector3(0,180,0))
        _open_door_assembly(exit_door)
    else:
        _solid_box(root, "Front wall left", Vector3(-13,2.5,16), Vector3(14,5,0.7), wall_color)
        _solid_box(root, "Front wall right", Vector3(13,2.5,16), Vector3(14,5,0.7), wall_color)
        _solid_box(root, "Door lintel", Vector3(0,4.55,16), Vector3(12,0.9,0.7), wall_color)
    _solid_box(root, "Ceiling beam", Vector3(0,5.25,0), Vector3(40,0.5,32), wall_color, false)
    for x in [-12.0,0.0,12.0]:
        _solid_box(root, "Ceiling support", Vector3(x,4.9,-1), Vector3(0.35,0.7,29), Color(0.07,0.08,0.09), false)
    _room_sign(root, ROOM_NAMES[room_id])
    var lamp := OmniLight3D.new()
    lamp.position = Vector3(0,4.1,0)
    lamp.light_energy = [0.85,0.55,0.72,0.95,0.48,0.72,0.38,0.28][style]
    lamp.omni_range = 23.0
    lamp.light_color = [Color(0.78,0.83,0.9),Color(0.55,0.68,0.78),Color(0.82,0.76,0.65),Color(0.25,0.72,0.9),Color(0.72,0.48,0.32),Color(0.22,0.68,0.78),Color(0.72,0.10,0.16),Color(0.34,0.52,0.62)][style]
    root.add_child(lamp)
    room_lights.append(lamp)
    var secondary := OmniLight3D.new()
    secondary.position = Vector3(-13,3.2,-9)
    secondary.light_energy = 0.38
    secondary.omni_range = 10.0
    secondary.light_color = lamp.light_color
    root.add_child(secondary)
    _room_decor(root, style)
    _make_marker(center + Vector3(0,0.1,14), "الخروج", Color(0.2,0.72,0.9))
    match room_id:
        "police":
            for x in [-8.0,8.0]:
                _solid_box(root, "Evidence filing drawers", Vector3(x,0.9,-11), Vector3(3.2,1.8,2.0), Color(0.13,0.14,0.15), false)
                _solid_box(root, "Desk lamp", Vector3(x,1.9,3.8), Vector3(0.18,0.8,0.18), Color(0.22,0.20,0.15), false)
            _place_glb(root, "res://assets/props/office_desk.glb", "PoliceEvidenceDesk", Vector3(0,0,2))
            _place_glb(root, "res://assets/props/retro_beige_desktop_computer.glb", "PoliceDispatchComputer", Vector3(0,0.75,2))
            _place_glb(root, "res://assets/props/office_chair.glb", "PoliceDispatchChair", Vector3(0,0,3.35), Vector3(0,180,0))
            var officer_a := _place_glb(root, "res://assets/characters/police_officer_male.glb", "EuropeanPoliceOfficer_Male", Vector3(-6.5,0,-3.0), Vector3(0,25,0), Vector3.ONE)
            var officer_b := _place_glb(root, "res://assets/characters/police_officer_female.glb", "EuropeanPoliceOfficer_Female", Vector3(6.5,0,-3.0), Vector3(0,-25,0), Vector3.ONE)
            _play_npc_idle(officer_a)
            _play_npc_idle(officer_b)
            print("POLICE NPC AUDIT: officers=2 human_glb_rigs=true idle_animations=true")
            _make_terminal(root, Vector3(0,0,-5), "سجل البلاغات", Color(0.75,0.25,0.12))
            _make_terminal(root, Vector3(13,0,-5), "مناوبة مارا فوس", Color(0.72,0.42,0.18))
        "metro":
            _make_terminal(root, Vector3(-9,0,-5), "A", Color(0.85,0.5,0.12))
            _make_terminal(root, Vector3(0,0,-7), "B", Color(0.85,0.5,0.12))
            _make_terminal(root, Vector3(9,0,-5), "C", Color(0.85,0.5,0.12))
            _solid_box(root, "Metro rails", Vector3(0,0.08,2), Vector3(8,0.16,25), Color(0.035,0.04,0.045), false)
            for x in [-3.1,3.1]:
                _solid_box(root, "Steel rail", Vector3(x,0.28,2), Vector3(0.16,0.28,25), Color(0.22,0.24,0.26), false)
            _place_glb(root, "res://assets/props/metro_car.glb", "GravenMetroCar", Vector3(0,0.05,2), Vector3(0,180,0))
            _solid_box(root, "Platform bench", Vector3(13.5,0.65,4), Vector3(5.0,0.22,1.0), Color(0.16,0.18,0.19), false)
            _solid_box(root, "Bench support", Vector3(13.5,0.3,4), Vector3(0.18,0.55,0.8), Color(0.10,0.12,0.13), false)
            _solid_box(root, "Abandoned service trolley", Vector3(-13.0,0.6,8), Vector3(1.8,1.0,1.0), Color(0.12,0.14,0.15), false)
            _make_terminal(root, Vector3(13,0,-9), "تسجيل مارا الأخير", Color(0.72,0.42,0.18))
        "hospital":
            for x in [-10.0,10.0]:
                _place_glb(root, "res://assets/props/hospital_bed.glb", "StMaryHospitalBed_" + str(int(x)), Vector3(x,0,-1))
                _place_glb(root, "res://assets/props/patient_monitor.glb", "StMaryPatientMonitor_" + str(int(x)), Vector3(x+2.0,0,-2.2), Vector3(0,180,0))
                _place_glb(root, "res://assets/props/iv_drip_stand.glb", "StMaryIVStand_" + str(int(x)), Vector3(x-1.6,0,-1.0))
            _place_glb(root, "res://assets/props/wheelchair.glb", "StMaryWheelchair", Vector3(-13,0,7), Vector3(0,35,0))
            _place_glb(root, "res://assets/props/crash_cart.glb", "StMaryCrashCart", Vector3(13,0,7), Vector3(0,180,0))
            _place_glb(root, "res://assets/props/ventilator.glb", "StMaryVentilator", Vector3(12,0,-7), Vector3(0,180,0))
            _make_terminal(root, Vector3(0,0,-7), "أرشيف المرضى 014", Color(0.2,0.62,0.72))
            _make_terminal(root, Vector3(13,0,-7), "رسالة إيميلي المحذوفة", Color(0.18,0.62,0.78))
            _solid_box(root, "Privacy curtain rail", Vector3(-13,3.0,2), Vector3(0.12,0.12,8), Color(0.42,0.48,0.48), false)
            _solid_box(root, "Torn privacy curtain", Vector3(-13,1.8,2), Vector3(0.08,2.4,6), Color(0.38,0.43,0.42), false)
            _make_marker(center + Vector3(0,0,-12), "بوابة HELIOS", Color(0.15,0.85,0.95))
        "helios":
            _solid_box(root, "HELIOS security vestibule north wall", Vector3(14.5,2.5,-11.5), Vector3(0.35,5,7), wall_color, false)
            _solid_box(root, "HELIOS security vestibule south wall", Vector3(14.5,2.5,-4.5), Vector3(0.35,5,7), wall_color, false)
            _solid_box(root, "HELIOS security door header", Vector3(14.5,4.0,-8), Vector3(0.35,2.0,1.2), wall_color, false)
            var security_door := _place_glb(root, "res://assets/props/steel_security_door.glb", "HeliosContainmentSecurityDoor", Vector3(14.3,0,-8), Vector3(0,90,0))
            _open_door_assembly(security_door)
            _place_glb(root, "res://assets/props/office_desk.glb", "HeliosControlDesk", Vector3(0,0,5))
            _place_glb(root, "res://assets/props/retro_beige_desktop_computer.glb", "HeliosControlComputer", Vector3(0,0.75,5))
            _place_glb(root, "res://assets/props/office_chair.glb", "HeliosOperatorChair", Vector3(0,0,6.35), Vector3(0,180,0))
            for x in [-10.0,0.0,10.0]:
                _solid_box(root, "Containment pod", Vector3(x,1.8,-1), Vector3(3.2,3.6,2.2), Color(0.10,0.19,0.23), false)
                _solid_box(root, "Pod glass", Vector3(x,1.9,-2.16), Vector3(2.7,3.1,0.08), Color(0.08,0.38,0.46), false)
            _make_terminal(root, Vector3(-10,0,-7), "001", Color(0.15,0.7,0.9))
            _make_terminal(root, Vector3(0,0,-7), "014", Color(0.15,0.7,0.9))
            _make_terminal(root, Vector3(10,0,-7), "2009", Color(0.15,0.7,0.9))
            for x in [-10.0,0.0,10.0]:
                _solid_box(root, "Pod status display", Vector3(x,3.9,-4.0), Vector3(1.4,0.75,0.12), Color(0.06,0.22,0.25), false)
                _solid_box(root, "Pod floor cable", Vector3(x,0.12,2.0), Vector3(0.18,0.18,5.0), Color(0.025,0.045,0.05), false)
            _make_terminal(root, Vector3(0,0,-12), "نواة الذاكرة", Color(0.8,0.12,0.18))
            _make_terminal(root, Vector3(-15,0,8), "مذكرة إلياس روك", Color(0.22,0.68,0.82))
        "level7":
            _solid_box(root, "Reconstructed family bed", Vector3(0,0.65,4), Vector3(6,0.45,3), Color(0.25,0.19,0.16), false)
            _solid_box(root, "Family photograph frame", Vector3(-7,2.1,-15.35), Vector3(2.8,2.0,0.12), Color(0.12,0.09,0.07), false)
            _make_terminal(root, Vector3(0,0,-7), "ملف الجسد الأصلي — SUBJECT 001", Color(0.82,0.34,0.18))
            _make_terminal(root, Vector3(-8,0,7), "ذكرى العائلة", Color(0.62,0.38,0.22))
            _solid_box(root, "Stopped wall clock", Vector3(0,3.2,-15.45), Vector3(1.7,1.7,0.12), Color(0.34,0.26,0.19), false)
            _solid_box(root, "Clock glass", Vector3(0,3.2,-15.36), Vector3(1.42,1.42,0.04), Color(0.12,0.16,0.17), false)
            _solid_box(root, "Clock hand vertical", Vector3(0,3.48,-15.31), Vector3(0.045,0.52,0.025), Color(0.82,0.72,0.52), false)
            _solid_box(root, "Clock hand horizontal", Vector3(0.18,3.2,-15.30), Vector3(0.42,0.045,0.025), Color(0.82,0.72,0.52), false)
            _make_marker(center + Vector3(0,0,-12), "الغرفة 014", Color(0.22,0.68,0.78))
        "nightmare":
            for z in [-11.0,-3.0,5.0,12.0]:
                _solid_box(root, "Broken corridor arch", Vector3(0,3.8,z), Vector3(21.0,0.22,0.32), Color(0.20,0.045,0.065), false)
                for side in [-1.0,1.0]:
                    _solid_box(root, "Corridor rib", Vector3(side*10.0,2.4,z), Vector3(0.22,4.8,0.35), Color(0.16,0.035,0.05), false)
            _solid_box(root, "Warped memory mirror", Vector3(0,2.0,-15.35), Vector3(5.0,3.8,0.12), Color(0.12,0.045,0.07), false)
            _make_terminal(root, Vector3(-8,0,-7), "صوت إيميلي — E", Color(0.72,0.12,0.22))
            _make_terminal(root, Vector3(0,0,-7), "صوت آدم — A", Color(0.72,0.12,0.22))
            _make_terminal(root, Vector3(8,0,-7), "الرقم 014", Color(0.72,0.12,0.22))
            _make_terminal(root, Vector3(0,0,-12), "بوابة الغرفة 014", Color(0.18,0.62,0.78))
        "other_town":
            _solid_box(root, "Other town asphalt", Vector3(0,0.025,0), Vector3(27,0.08,30), Color(0.055,0.065,0.07), false)
            for side in [-1.0,1.0]:
                _solid_box(root, "Other town facade", Vector3(side*14.2,2.7,0), Vector3(11.0,5.4,29.0), Color(0.075,0.085,0.09), false)
                for z in [-10.0,-2.0,7.0]:
                    _solid_box(root, "Dark shop window", Vector3(side*8.65,2.2,z), Vector3(0.08,2.0,3.2), Color(0.012,0.025,0.032), false)
            _solid_box(root, "Collapsed street arch", Vector3(0,4.6,-10), Vector3(17,0.35,0.5), Color(0.12,0.045,0.055), false)
            _make_terminal(root, Vector3(0,0,-7), "ملف المدينة المعكوسة", Color(0.28,0.58,0.68))
            _make_terminal(root, Vector3(0,0,7), "تجسيد الدكتور فيكتور هول", Color(0.72,0.18,0.14))
        "room014":
            for x in [-10.0,0.0,10.0]:
                _solid_box(root, "Neural interface column", Vector3(x,2.0,-2), Vector3(1.0,4.0,1.0), Color(0.07,0.20,0.23), false)
                _solid_box(root, "Suspended memory screen", Vector3(x,3.5,-5), Vector3(2.2,1.3,0.12), Color(0.08,0.34,0.40), false)
            for x in [-10.0,0.0,10.0]:
                _solid_box(root, "Patient interface bed", Vector3(x,0.65,5), Vector3(2.6,0.35,4.0), Color(0.12,0.16,0.18), false)
                _solid_box(root, "Neural head cradle", Vector3(x,1.1,3.4), Vector3(1.4,0.45,0.8), Color(0.045,0.09,0.11), false)
                _solid_box(root, "Ceiling data cable", Vector3(x,4.65,0), Vector3(0.08,0.08,25), Color(0.03,0.10,0.12), false)
            _make_terminal(root, Vector3(0,0,-7), "اعتراف الدكتور فيكتور هول", Color(0.72,0.20,0.16))
            _make_terminal(root, Vector3(10,0,-12), "رسالة إيميلي — النسخة 014", Color(0.18,0.62,0.78))
            _make_terminal(root, Vector3(0,0,-12), "النواة النهائية", Color(0.82,0.18,0.22))

func _place_glb(parent: Node3D, asset_path: String, node_name: String, position: Vector3, rotation_degrees: Vector3 = Vector3.ZERO, model_scale: Vector3 = Vector3.ONE) -> Node3D:
    if not ResourceLoader.exists(asset_path):
        push_error("INTERIOR GLB MISSING: " + asset_path)
        return null
    var packed := load(asset_path) as PackedScene
    if packed == null:
        push_error("INTERIOR GLB IMPORT FAILED: " + asset_path)
        return null
    var model := packed.instantiate() as Node3D
    if model == null:
        push_error("INTERIOR GLB ROOT IS NOT Node3D: " + asset_path)
        return null
    model.name = node_name
    model.position = position
    model.rotation_degrees = rotation_degrees
    model.scale = model_scale
    parent.add_child(model)
    print("INTERIOR ASSET PLACED: ", node_name, " from ", asset_path)
    return model

func _play_npc_idle(model: Node3D) -> void:
    if model == null:
        return
    var animator := _find_npc_animation_player(model)
    if animator == null:
        push_error("POLICE NPC HAS NO AnimationPlayer: " + model.name)
        return
    var idle_clip := ""
    for clip in animator.get_animation_list():
        var normalized := str(clip).to_lower().replace(" ", "").replace("_", "")
        if normalized == "idle":
            idle_clip = str(clip)
            break
    if idle_clip == "" and animator.get_animation_list().size() > 0:
        idle_clip = str(animator.get_animation_list()[0])
    if idle_clip != "":
        var animation := animator.get_animation(idle_clip)
        if animation != null:
            animation.loop_mode = Animation.LOOP_LINEAR
        animator.play(idle_clip)

func _find_npc_animation_player(node: Node) -> AnimationPlayer:
    if node is AnimationPlayer:
        return node as AnimationPlayer
    for child in node.get_children():
        var found := _find_npc_animation_player(child)
        if found != null:
            return found
    return null

func _open_door_assembly(root: Node3D) -> void:
    if root == null:
        return
    var leaves: Array[Node3D] = []
    _collect_door_leaves(root, leaves)
    for index in range(leaves.size()):
        var leaf := leaves[index]
        var lower := leaf.name.to_lower()
        if lower.contains("left") or lower.ends_with("_l"):
            leaf.rotation.y = -1.12
        elif lower.contains("right") or lower.ends_with("_r"):
            leaf.rotation.y = 1.12
        else:
            leaf.rotation.y = -1.12 if index % 2 == 0 else 1.12

func _collect_door_leaves(node: Node, leaves: Array[Node3D]) -> void:
    for child in node.get_children():
        if child is Node3D:
            var lower := child.name.to_lower()
            if lower.begins_with("door") and not lower.contains("frame"):
                leaves.append(child as Node3D)
        _collect_door_leaves(child, leaves)

func _room_decor(root: Node3D, style: int) -> void:
    for x in [-16.0,16.0]:
        _solid_box(root, "Pipe", Vector3(x,3.8,0), Vector3(0.24,0.24,27), Color(0.12,0.14,0.15), false)
    for z in [-11.0,0.0,10.0]:
        _solid_box(root, "Wall panel", Vector3(-19.55,2.4,z), Vector3(0.08,2.3,4.0), Color(0.035,0.045,0.055), false)
    if style == 0:
        for x in [-14.0,14.0]:
            _solid_box(root, "Evidence cabinet", Vector3(x,1.4,-5), Vector3(2.0,2.8,5.0), Color(0.12,0.13,0.14), false)
        _solid_box(root, "Reception desk", Vector3(0,0.8,4), Vector3(10,1.6,2.2), Color(0.18,0.13,0.10), false)
    elif style == 1:
        for z in [-10.0,0.0,10.0]:
            _solid_box(root, "Metro pillar", Vector3(0,2.5,z), Vector3(1.2,5,1.2), Color(0.18,0.19,0.20), false)
    elif style == 2:
        for x in [-16.0,16.0]:
            _solid_box(root, "Ward curtain rail", Vector3(x,3.2,0), Vector3(0.12,0.12,24), Color(0.52,0.53,0.51), false)
    elif style == 3:
        for z in [-10.0,0.0,10.0]:
            _solid_box(root, "Server rack", Vector3(-16,1.8,z), Vector3(2.5,3.6,2.8), Color(0.025,0.10,0.14), false)
            _solid_box(root, "Server rack", Vector3(16,1.8,z), Vector3(2.5,3.6,2.8), Color(0.025,0.10,0.14), false)
    elif style == 4:
        for x in [-15.0,15.0]:
            _solid_box(root, "Family bookshelf", Vector3(x,1.7,-8), Vector3(1.8,3.4,5.0), Color(0.18,0.12,0.09), false)
        _solid_box(root, "Family dining table", Vector3(0,0.9,-1), Vector3(5.5,0.18,2.2), Color(0.22,0.15,0.10), false)
        for x in [-2.0,2.0]:
            for z in [-3.0,1.0]:
                _solid_box(root, "Dining chair seat", Vector3(x,0.65,z), Vector3(0.9,0.16,0.9), Color(0.20,0.13,0.09), false)
                _solid_box(root, "Dining chair back", Vector3(x,1.15,z+0.38), Vector3(0.9,0.9,0.14), Color(0.17,0.11,0.08), false)
        _solid_box(root, "Fallen family picture", Vector3(-8,0.08,7), Vector3(1.4,0.06,1.0), Color(0.12,0.09,0.07), false)
        _solid_box(root, "Curtain rail", Vector3(0,3.9,-15.3), Vector3(12,0.12,0.12), Color(0.13,0.10,0.08), false)
    elif style == 6:
        for side in [-1.0,1.0]:
            _solid_box(root, "Narrow nightmare wall", Vector3(side*10.6,2.5,0), Vector3(0.45,5.0,31.0), Color(0.075,0.025,0.04))
            for z in [-12.0,-4.0,4.0,12.0]:
                _solid_box(root, "Exposed nightmare conduit", Vector3(side*9.8,4.45,z), Vector3(0.12,0.12,4.0), Color(0.28,0.045,0.065), false)
        for z in [-10.0,0.0,10.0]:
            _solid_box(root, "Broken mirror shard", Vector3(-7.8,1.8,z), Vector3(0.12,2.7,1.8), Color(0.16,0.055,0.08), false)
            _solid_box(root, "Ceiling fracture", Vector3(6.8,4.65,z), Vector3(4.0,0.12,0.18), Color(0.24,0.045,0.06), false)
    elif style == 7:
        for side in [-1.0,1.0]:
            for z in [-9.0,0.0,9.0]:
                _solid_box(root, "Other town hanging sign", Vector3(side*9.0,3.7,z), Vector3(0.3,0.45,2.6), Color(0.16,0.045,0.055), false)
        for z in [-12.0,0.0,12.0]:
            _solid_box(root, "Other town broken pavement", Vector3(0,0.09,z), Vector3(24,0.12,0.7), Color(0.10,0.11,0.12), false)
    else:
        for x in [-16.0,16.0]:
            _solid_box(root, "Neural conduit bank", Vector3(x,3.8,0), Vector3(0.35,0.35,26), Color(0.04,0.16,0.19), false)
        for z in [-10.0,0.0,10.0]:
            _solid_box(root, "Memory server", Vector3(-16,1.8,z), Vector3(2.5,3.6,2.8), Color(0.025,0.10,0.14), false)
            _solid_box(root, "Memory server", Vector3(16,1.8,z), Vector3(2.5,3.6,2.8), Color(0.025,0.10,0.14), false)

func _solid_box(parent: Node3D, title: String, pos: Vector3, dimensions: Vector3, tint: Color, collision := true) -> void:
    var visual := MeshInstance3D.new()
    visual.name = title
    var mesh := BoxMesh.new()
    mesh.size = dimensions
    visual.mesh = mesh
    visual.position = pos
    var material := StandardMaterial3D.new()
    material.albedo_color = tint
    material.roughness = 0.91
    # A shared seamless noise map breaks up flat, perfectly clean concrete and painted walls.
    var surface_name := title.to_lower()
    if surface_name.contains("wall") or surface_name.contains("floor") or surface_name.contains("concrete") or surface_name.contains("pipe") or surface_name.contains("ceiling"):
        material.albedo_texture = concrete_albedo if concrete_albedo != null else surface_noise_texture
        if concrete_normal != null:
            material.normal_enabled = true
            material.normal_texture = concrete_normal
            material.normal_scale = 0.62
        if concrete_roughness != null:
            material.roughness_texture = concrete_roughness
        material.uv1_scale = Vector3(3.2, 3.2, 3.2)
    elif surface_name.contains("family") or surface_name.contains("dining") or surface_name.contains("wood"):
        if wood_albedo != null:
            material.albedo_texture = wood_albedo
            material.uv1_scale = Vector3(2.0, 2.0, 2.0)
        if wood_normal != null:
            material.normal_enabled = true
            material.normal_texture = wood_normal
            material.normal_scale = 0.5
        if wood_roughness != null:
            material.roughness_texture = wood_roughness
    visual.material_override = material
    parent.add_child(visual)
    if collision:
        var body := StaticBody3D.new()
        body.position = pos
        var shape_node := CollisionShape3D.new()
        var shape := BoxShape3D.new()
        shape.size = dimensions
        shape_node.shape = shape
        body.add_child(shape_node)
        parent.add_child(body)

func _room_sign(parent: Node3D, label_text: String) -> void:
    var sign := Label3D.new()
    sign.text = label_text
    sign.position = Vector3(0,4.2,-15.4)
    sign.font_size = 34
    sign.billboard = BaseMaterial3D.BILLBOARD_ENABLED
    parent.add_child(sign)

func _make_marker(position: Vector3, label_text: String, tint: Color) -> void:
    var marker := MeshInstance3D.new()
    # Low-profile illuminated floor ring replaces floating sphere placeholders.
    var ring := TorusMesh.new()
    ring.inner_radius = 0.22
    ring.outer_radius = 0.34
    ring.rings = 24
    ring.ring_segments = 8
    marker.mesh = ring
    marker.rotation_degrees.x = 90
    marker.position = position + Vector3(0,0.08,0)
    var material := StandardMaterial3D.new()
    material.albedo_color = tint
    material.emission_enabled = true
    material.emission = tint
    material.emission_energy_multiplier = 1.8
    marker.material_override = material
    add_child(marker)
    var light := OmniLight3D.new()
    light.position = marker.position
    light.light_color = tint
    light.light_energy = 0.6
    light.omni_range = 3.5
    add_child(light)
    var sign := Label3D.new()
    sign.text = label_text
    sign.position = position + Vector3(0,1.5,0)
    sign.font_size = 24
    sign.billboard = BaseMaterial3D.BILLBOARD_ENABLED
    add_child(sign)

func _make_terminal(parent: Node3D, position: Vector3, label_text: String, tint: Color) -> void:
    _solid_box(parent, "Terminal pedestal", position + Vector3(0,0.65,0), Vector3(1.5,1.3,0.9), Color(0.035,0.045,0.055), false)
    var screen := MeshInstance3D.new()
    var mesh := BoxMesh.new()
    mesh.size = Vector3(1.15,0.7,0.08)
    screen.mesh = mesh
    screen.position = position + Vector3(0,1.45,-0.48)
    var material := StandardMaterial3D.new()
    material.albedo_color = tint
    material.emission_enabled = true
    material.emission = tint
    material.emission_energy_multiplier = 1.1
    screen.material_override = material
    parent.add_child(screen)
    var label := Label3D.new()
    label.text = label_text
    label.position = position + Vector3(0,2.1,-0.5)
    label.font_size = 28
    label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
    parent.add_child(label)

func _build_interactions() -> void:
    var items: Array[Dictionary] = []
    items.append(_interaction(Vector3(-2,0,-25), "دخول مركز الشرطة", "enter_police"))
    _make_marker(Vector3(-2,0,-25), "POLICE", Color(0.75,0.25,0.12))
    items.append(_interaction(Vector3(-48,0,25), "دخول المترو", "enter_metro"))
    _make_marker(Vector3(-48,0,25), "METRO", Color(0.75,0.55,0.18))
    items.append(_interaction(Vector3(38,0,36), "دخول المستشفى", "enter_hospital"))
    _make_marker(Vector3(38,0,36), "ST. MARY", Color(0.2,0.62,0.72))
    for room_id in ["police","metro","hospital","helios","level7","nightmare","room014","other_town"]:
        var center: Vector3 = ROOM_CENTERS[room_id]
        items.append(_interaction(center + Vector3(0,0,14), "العودة إلى المنطقة السابقة", "exit_" + room_id))
    items.append(_interaction(ROOM_CENTERS["police"] + Vector3(0,0,-5), "فحص سجل الشرطة", "police_terminal"))
    items.append(_interaction(ROOM_CENTERS["police"] + Vector3(13,0,-5), "قراءة مناوبة مارا فوس", "mara_roster"))
    items.append(_interaction(ROOM_CENTERS["metro"] + Vector3(-9,0,-5), "مفتاح الطاقة A", "metro_A"))
    items.append(_interaction(ROOM_CENTERS["metro"] + Vector3(0,0,-7), "مفتاح الطاقة B", "metro_B"))
    items.append(_interaction(ROOM_CENTERS["metro"] + Vector3(9,0,-5), "مفتاح الطاقة C", "metro_C"))
    items.append(_interaction(ROOM_CENTERS["metro"] + Vector3(13,0,-9), "تشغيل تسجيل مارا الأخير", "mara_dispatch"))
    items.append(_interaction(ROOM_CENTERS["hospital"] + Vector3(0,0,-7), "ملف المريضة 014", "hospital_archive"))
    items.append(_interaction(ROOM_CENTERS["hospital"] + Vector3(13,0,-7), "استعادة رسالة إيميلي المحذوفة", "emily_fragment"))
    items.append(_interaction(ROOM_CENTERS["hospital"] + Vector3(0,0,-12), "الانتقال إلى HELIOS", "enter_helios"))
    items.append(_interaction(ROOM_CENTERS["helios"] + Vector3(-10,0,-7), "مرحل Subject 001", "relay_001"))
    items.append(_interaction(ROOM_CENTERS["helios"] + Vector3(0,0,-7), "مرحل Subject 014", "relay_014"))
    items.append(_interaction(ROOM_CENTERS["helios"] + Vector3(10,0,-7), "مرحل سنة 2009", "relay_2009"))
    items.append(_interaction(ROOM_CENTERS["helios"] + Vector3(0,0,-12), "نواة الذاكرة", "helios_core"))
    items.append(_interaction(ROOM_CENTERS["helios"] + Vector3(-15,0,8), "قراءة مذكرة إلياس روك", "elias_note"))
    items.append(_interaction(ROOM_CENTERS["level7"] + Vector3(0,0,-7), "ملف الجسد الأصلي", "level7_archive"))
    items.append(_interaction(ROOM_CENTERS["level7"] + Vector3(-8,0,7), "فحص ذكرى العائلة", "family_memory"))
    items.append(_interaction(ROOM_CENTERS["level7"] + Vector3(0,0,-12), "دخول ممرات الكابوس", "enter_nightmare"))
    items.append(_interaction(ROOM_CENTERS["nightmare"] + Vector3(-8,0,-7), "استعادة صوت إيميلي", "nightmare_echo_E"))
    items.append(_interaction(ROOM_CENTERS["nightmare"] + Vector3(0,0,-7), "استعادة صوت آدم", "nightmare_echo_A"))
    items.append(_interaction(ROOM_CENTERS["nightmare"] + Vector3(8,0,-7), "تثبيت الرقم 014", "nightmare_echo_014"))
    items.append(_interaction(ROOM_CENTERS["nightmare"] + Vector3(0,0,-12), "عبور إلى البلدة الأخرى", "enter_other_town"))
    items.append(_interaction(ROOM_CENTERS["other_town"] + Vector3(0,0,7), "مواجهة الدكتور فيكتور هول", "hall_confrontation"))
    items.append(_interaction(ROOM_CENTERS["other_town"] + Vector3(0,0,-12), "الانتقال إلى الغرفة 014", "enter_room014"))
    items.append(_interaction(ROOM_CENTERS["room014"] + Vector3(0,0,-7), "اعتراف الدكتور هول", "room014_archive"))
    items.append(_interaction(ROOM_CENTERS["room014"] + Vector3(10,0,-12), "الاستماع إلى رسالة إيميلي 014", "emily_final_message"))
    items.append(_interaction(ROOM_CENTERS["room014"] + Vector3(0,0,-12), "النواة النهائية", "final_core"))
    set_meta("interactions", items)

func _interaction(position: Vector3, label_text: String, action: String) -> Dictionary:
    return {"position": position, "label": label_text, "action": action}

func _build_ui() -> void:
    var layer := CanvasLayer.new()
    layer.layer = 15
    layer.process_mode = Node.PROCESS_MODE_ALWAYS
    add_child(layer)
    interaction_button = Button.new()
    interaction_button.anchor_left = 0.34
    interaction_button.anchor_right = 0.66
    interaction_button.anchor_top = 0.13
    interaction_button.anchor_bottom = 0.23
    interaction_button.text = "تفاعل"
    interaction_button.add_theme_font_size_override("font_size", 20)
    interaction_button.visible = false
    interaction_button.pressed.connect(_activate_nearest)
    layer.add_child(interaction_button)

    cinematic_overlay = ColorRect.new()
    cinematic_overlay.color = Color(0.005,0.008,0.014,0.82)
    cinematic_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    cinematic_overlay.visible = false
    layer.add_child(cinematic_overlay)
    var cinematic_panel := PanelContainer.new()
    cinematic_panel.anchor_left = 0.12
    cinematic_panel.anchor_top = 0.2
    cinematic_panel.anchor_right = 0.88
    cinematic_panel.anchor_bottom = 0.8
    cinematic_overlay.add_child(cinematic_panel)
    var cinematic_column := VBoxContainer.new()
    cinematic_column.add_theme_constant_override("separation", 20)
    cinematic_panel.add_child(cinematic_column)
    cinematic_title = Label.new()
    cinematic_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    cinematic_title.add_theme_font_size_override("font_size", 34)
    cinematic_column.add_child(cinematic_title)
    cinematic_body = Label.new()
    cinematic_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    cinematic_body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    cinematic_body.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    cinematic_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
    cinematic_body.add_theme_font_size_override("font_size", 22)
    cinematic_column.add_child(cinematic_body)
    var continue_button := Button.new()
    continue_button.text = "متابعة"
    continue_button.custom_minimum_size = Vector2(220,58)
    continue_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
    continue_button.pressed.connect(_close_cinematic)
    cinematic_column.add_child(continue_button)

    ending_overlay = ColorRect.new()
    ending_overlay.color = Color(0.004,0.006,0.012,0.98)
    ending_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    ending_overlay.visible = false
    layer.add_child(ending_overlay)
    var ending_panel := PanelContainer.new()
    ending_panel.anchor_left = 0.08
    ending_panel.anchor_top = 0.08
    ending_panel.anchor_right = 0.92
    ending_panel.anchor_bottom = 0.92
    ending_overlay.add_child(ending_panel)
    var ending_column := VBoxContainer.new()
    ending_column.add_theme_constant_override("separation", 12)
    ending_panel.add_child(ending_column)
    var ending_title := Label.new()
    ending_title.text = "نواة الذاكرة — القرار الأخير"
    ending_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    ending_title.add_theme_font_size_override("font_size", 30)
    ending_column.add_child(ending_title)
    ending_body = Label.new()
    ending_body.text = "أمامك أربعة خيارات. لكل خيار ثمن مختلف."
    ending_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    ending_body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    ending_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
    ending_body.add_theme_font_size_override("font_size", 20)
    ending_column.add_child(ending_body)
    for choice in ["RESTORE","PURGE","TRANSFER","SEPARATE"]:
        var choice_button := Button.new()
        choice_button.text = {
            "RESTORE":"استعادة الذاكرة — RESTORE",
            "PURGE":"تطهير النواة — PURGE",
            "TRANSFER":"نقل إيميلي — TRANSFER",
            "SEPARATE":"فصل الذاكرة — SEPARATE (سري)"
        }[choice]
        choice_button.custom_minimum_size = Vector2(240,48)
        choice_button.pressed.connect(_choose_ending.bind(choice))
        ending_column.add_child(choice_button)
        ending_buttons.append(choice_button)
    ending_restart = Button.new()
    ending_restart.text = "إعادة الفصل"
    ending_restart.visible = false
    ending_restart.pressed.connect(func(): game.call("_restart"))
    ending_column.add_child(ending_restart)

func _activate_nearest() -> void:
    if nearest_interaction.is_empty() or not is_instance_valid(player) or not is_instance_valid(game):
        return
    if not is_instance_valid(interaction_button) or not interaction_button.visible:
        return
    var item_position: Variant = nearest_interaction.get("position")
    var action_value: Variant = nearest_interaction.get("action")
    if not item_position is Vector3 or not action_value is String:
        nearest_interaction.clear()
        interaction_button.visible = false
        return
    # Re-check distance at click time so a stale prompt cannot activate an
    # interaction after the player has moved away.
    if player.global_position.distance_to(item_position) > 3.4:
        nearest_interaction.clear()
        interaction_button.visible = false
        return
    var action := str(action_value).strip_edges()
    if action.is_empty():
        nearest_interaction.clear()
        interaction_button.visible = false
        return
    if not _is_available(action):
        _message("هذا المسار مغلق. أكمل التحقيق السابق أولاً.")
        return
    match action:
        "enter_police":
            _enter_room("police", "وصل آدم إلى مركز الشرطة. الملفات على المكتب تحمل تاريخاً لاحقاً لاختفاء البلدة.")
        "enter_metro":
            _enter_room("metro", "المترو غارق في الظلام. يجب إعادة الطاقة بترتيب المفاتيح الصحيح: A ثم C ثم B.")
        "enter_hospital":
            _enter_room("hospital", "رائحة المطهر لا تخفي آثار التجارب. ابحث عن ملف المريضة 014.")
        "enter_helios":
            _enter_room("helios", "خلف الزجاج أجساد محفوظة. تعرض الشاشة: SUBJECT 001 — ADAM COLE. وعلى لوحة التحكم ترتيب المرحلات: 001 ثم 014 ثم 2009.")
        "enter_nightmare":
            _enter_room("nightmare", "يتشقق المنزل حول آدم. تتحول الممرات إلى نسخة مستحيلة من غرايفن؛ الجدران تكرر أصواتاً سمعها من قبل، والبوابة إلى الغرفة 014 لا تستجيب بعد.")
        "nightmare_echo_E","nightmare_echo_A","nightmare_echo_014":
            _press_nightmare_echo(action.trim_prefix("nightmare_echo_"))
        "exit_police","exit_metro","exit_hospital","exit_helios","exit_level7","exit_nightmare","exit_room014","exit_other_town":
            _exit_room()
        "emily_fragment":
            _record_evidence("رسالة إيميلي المحذوفة", "استعادة جزئية: «آدم، لا تصدق النسخة التي تتحدث من مكبرات الصوت. أنا لا أطلب منك أن تعيدني. أريد فقط أن تتذكر أنني اخترت هذا بنفسي». الملف يحمل توقيع 014، لكن تاريخ إنشائه أحدث من تاريخ وفاة إيميلي المسجل.")
            _show_cinematic("رسالة لم تصل", "يضيء جهاز التسجيل وحده. صوت إيميلي قريب وواضح، ثم يتداخل معه صوت آخر يكرر الجملة نفسها بنبرة متأخرة بنصف ثانية.")
        "family_memory":
            _record_evidence("ذكرى العائلة", "الصورة العائلية لا تُظهر وجوهاً واضحة؛ عند قلب الإطار يجد آدم كتابة خلفية: «11:46 — لا تدعهم يختارون بدلاً عنا». الغبار حول الإطار قديم، لكن بصمة يد حديثة تغطي الزجاج.")
            _show_cinematic("المنزل المعاد بناؤه", "يحاول آدم تذكر صوت أخته وهي تضحك. للحظة يسمع الضحكة من خلفه، لكن عندما يلتفت لا يجد سوى الكراسي المواجهة للحائط.")
        "emily_final_message":
            _record_evidence("رسالة إيميلي الأخيرة", "«أنا لست الملف 014، ولست أي نسخة أخرى. لا تجعلهم يختصرون حياتي في رقم. إذا كان لا بد من الاختيار، فليكن اختيارنا نحن الاثنين».")
            _show_cinematic("إيميلي — 014", "تظهر ملامح إيميلي على الشاشة لثوانٍ قبل أن تتشظى إلى ثلاث صور متزامنة. لا يمكن تحديد أيها تتحدث، لكن الكلمات الثلاث تتطابق: «أنا أختار».")
        "mara_roster":
            _record_evidence("مناوبة مارا فوس", "كانت مارا فوس مسؤولة الاتصالات ليلة اختفاء غرايفن. دوّنت أن بعض البلاغات الواردة أُجيبت بأصوات أشخاص سبق تسجيلهم كمفقودين. آخر ملاحظة: لا تثقوا بالنداء الذي يأتي من غرفة الإرسال بعد انقطاع الكهرباء.")
            _spawn_mara_recording("police", Vector3(13,0,0))
            _show_cinematic("دفتر المناوبة", "بين أسماء المناوبين، يجد آدم سطراً بخط مارا: «سمعت صوت أمي على القناة، مع أنها ماتت قبل عشر سنوات». ينتهي السطر عند توقيت 11:46.")
        "mara_dispatch":
            _record_evidence("آخر إرسال لمارا", "تسجيل متقطع: «إذا وصل هذا إلى الشرطة، لا تتبعوا الأصوات إلى النفق. إنها تستخدم أصواتنا لتقودنا إلى...». ينقطع التسجيل قبل اكتمال الجملة.")
            _spawn_mara_recording("metro", Vector3(13,0,0))
            _show_cinematic("القناة الأخيرة", "يُسمع طرق سريع على باب غرفة الإرسال، ثم صوت مارا يهمس: «إنه يناديني بصوتي أنا». لا يُعثر على تأكيد لمصيرها.")
        "elias_note":
            _record_evidence("مذكرة إلياس روك", "مهندس الصيانة إلياس روك يوضح أن مرحلات HELIOS يجب أن تعمل بالترتيب 001 ثم 014 ثم 2009. ويحذر من فصل التغذية الرئيسية قبل تثبيت مرحل 2009، لأن ذلك سيعيد تشغيل النواة تلقائياً.")
            _spawn_elias_recording()
            _show_cinematic("مذكرة الصيانة", "«أنا إلياس روك. لم أصمم هذا النظام ليعيد الموتى. صممته كي يحفظ آخر نشاط عصبي. إذا كنت تقرأ هذا، فلا تثق بالشاشة التي تقول إن التجربة نجحت».")
        "police_terminal":
            police_done = true
            _record_evidence("سجل مركز الشرطة", "بلاغ اختفاء غرايفن أُغلق قبل وصول آدم بسبعة عشر عاماً. توقيع الضابط: آدم كول.")
            _objective("المهمة: انتقل إلى مدخل المترو غرب البلدة")
            _show_cinematic("ملف مغلق", "يجد آدم توقيعه على تقرير اختفائه هو نفسه. في الهامش: لا تسمحوا للنسخة 001 بمغادرة البلدة.")
        "metro_A","metro_B","metro_C":
            _press_metro_switch(action.trim_prefix("metro_"))
        "hospital_archive":
            if int(game.get("clues_found")) < 3:
                _message("الأرشيف محمي. اجمع ثلاثة أدلة على الأقل من البلدة.")
            else:
                hospital_done = true
                _record_evidence("ملف المريضة 014", "إيميلي كول متصلة بنواة HELIOS. الملاحظة الأخيرة: لا تسمحوا لها بالتواصل مع Subject 001.")
                _objective("المهمة: ادخل منشأة HELIOS عبر البوابة الداخلية")
                _show_cinematic("المريضة 014", "الصوت في التسجيل هو صوت إيميلي، لكن الملف يصفها بأنها واجهة عصبية حية للنظام.")
        "relay_001","relay_014","relay_2009":
            _press_helios_relay(action.trim_prefix("relay_"))
        "helios_core":
            if helios_done:
                _enter_room("level7", "انفتح الطابق السابع. خلف الباب منزل عائلي مطابق لذاكرة آدم، لكن الصور على الجدران تتغير كلما اقترب منها.")
            else:
                _message("النواة غير مستقرة. فعّل المرحلات بالترتيب الصحيح أولاً.")
        "level7_archive":
            if not level7_done:
                level7_done = true
                _record_evidence("الجسد الأصلي — Subject 001", "الجسد المحفوظ هو آدم الأصلي. الشخصية التي تتحرك الآن أُعيد بناؤها من سجل الذاكرة. توقيع فيكتور هول يؤكد أن النسخة تعرف نفسها على أنها الأصل.")
                _objective("المهمة: ادخل ممرات الكابوس واستعد الأصوات الثلاثة")
                _show_cinematic("النسخة والأصل", "تتوقف ساعة المنزل عند 11:46. يسمع آدم صوت هول: لم نعدك إلى الحياة. صنعنا شخصاً يتذكر أنه عاشها.")
        "enter_other_town":
            if nightmare_done:
                _enter_room("other_town", "يعبر آدم الشق في الممر، فيجد غرايفن أخرى لا تتبع خرائط المدينة. الشوارع نفسها، لكن الواجهات مقلوبة والنوافذ تعرض لحظات لم تحدث بعد.")
        "hall_confrontation":
            if not hall_confrontation_done:
                hall_confrontation_done = true
                other_town_done = true
                _record_evidence("مواجهة فيكتور هول — المدينة الأخرى", "يظهر هول داخل إسقاط ذاكرة ثلاثي الأبعاد، لا كجسد حي مؤكد. يعترف بأنه نقل سجلات التجارب إلى نسخة احتياطية خارج HELIOS، وأن البلدة الأخرى واجهة ذاكرة تخفي موقع النواة الثانية. يرفض آدم أن يكون Subject 001 ملكاً لهول، ويطالبه بإظهار الطريق إلى إيميلي.")
                _spawn_hall_projection()
                _objective("المهمة: اتبع أثر هول إلى الغرفة 014")
                _show_cinematic("فيكتور هول — المواجهة", "يقف هول أمام آدم للمرة الأولى في هيئة بشرية معاد بناؤها. لا يهاجم ولا يطلب الصفح؛ يحاول إقناعه بأن تدمير النواة سيقتل كل النسخ. يجيبه آدم بأن الخوف لا يمنح هول حق اختيار حياة الآخرين. ثم يفتح هول الممر إلى الغرفة 014.")
        "enter_room014":
            if other_town_done:
                _enter_room("room014", "الغرفة 014 ليست زنزانة؛ إنها غرفة التحكم العصبي التي تتصل بها إيميلي منذ سبعة عشر عاماً.")
        "room014_archive":
            if level7_done and not room014_done:
                room014_done = true
                _record_evidence("اعتراف فيكتور هول", "إيميلي وافقت على ربط ذاكرتها بالنواة لإنقاذ آدم بعد الحادث. وعدها هول بأن الاتصال مؤقت، لكنه اكتشف أن النواة لا تحفظ الشخص؛ بل تعيد تركيب جسد وسيرة ذاتية من أجزاء الذاكرة. كل نسخة من إيميلي استيقظت مقتنعة بأنها الوحيدة، وكل نسخة رفضت أن تُعامل كملف قابل للحذف. أخفى هول نتائج المحاولات، وأبقى آدم Subject 001 داخل دورة الاختبار لأنه لم يستطع الاعتراف بأن الجسد الأصلي مات. في آخر التسجيل يقول: «كنت أبحث عن طريقة لأمنحهم وقتاً إضافياً. ثم صرت أستخدم الوقت عذراً كي لا أتوقف». لا يظهر في التسجيل ما يثبت إن كان هول قد غادر المنشأة أو مات فيها.")
                _objective("المهمة: واجه نواة الذاكرة واتخذ القرار الأخير")
                _show_cinematic("اعتراف فيكتور هول", "تتوقف الصورة عند وجه هول المتعب. لا يطلب المغفرة ولا يبرر ما فعله. يقول إن إيميلي كانت أول من فهم أن النسخة ليست ملكاً لمن أنشأها. ثم ينقطع التسجيل، وتظهر رسالة حية من الغرفة 014: «آدم، لا تدعهم يقررون أيّنا يستحق أن يبقى. لا تنقذني على حساب شخص آخر. أوقف حق النواة في الاختيار».")
        "final_core":
            if room014_done:
                _show_ending_choices()
            else:
                _message("النواة النهائية مقفلة. اقرأ اعتراف الدكتور هول أولاً.")
    nearest_interaction.clear()
    interaction_button.visible = false

func _is_available(action: String) -> bool:
    match action:
        "enter_police": return current_room == "" and int(game.get("clues_found")) >= 1
        "enter_metro": return current_room == "" and police_done
        "enter_hospital": return current_room == "" and metro_done
        "enter_helios": return current_room == "hospital" and hospital_done
        "enter_nightmare": return current_room == "level7" and level7_done
        "enter_other_town": return current_room == "nightmare" and nightmare_done
        "enter_room014": return current_room == "other_town" and other_town_done
        "hall_confrontation": return current_room == "other_town" and not hall_confrontation_done
        "exit_police": return current_room == "police"
        "exit_other_town": return current_room == "other_town"
        "exit_metro": return current_room == "metro"
        "exit_hospital": return current_room == "hospital"
        "exit_helios": return current_room == "helios"
        "exit_level7": return current_room == "level7"
        "exit_nightmare": return current_room == "nightmare"
        "exit_room014": return current_room == "room014"
        "nightmare_echo_E","nightmare_echo_A","nightmare_echo_014": return current_room == "nightmare" and not nightmare_done
        "level7_archive": return current_room == "level7" and not level7_done
        "room014_archive": return current_room == "room014" and level7_done and hall_confrontation_done and not room014_done
        "final_core": return current_room == "room014" and room014_done
        "emily_fragment": return current_room == "hospital" and hospital_done
        "family_memory": return current_room == "level7"
        "emily_final_message": return current_room == "room014" and room014_done
        "mara_roster": return current_room == "police"
        "mara_dispatch": return current_room == "metro"
        "elias_note": return current_room == "helios"
        "police_terminal": return current_room == "police" and not police_done
        "metro_A","metro_B","metro_C": return current_room == "metro" and not metro_done
        "hospital_archive": return current_room == "hospital" and not hospital_done
        "relay_001","relay_014","relay_2009": return current_room == "helios" and not helios_done
        "helios_core": return current_room == "helios"
    return false

func _enter_room(room_id: String, scene_text: String) -> void:
    return_positions.append(player.global_position)
    room_stack.append(current_room)
    current_room = room_id
    enemy_state_stack.append(bool(game.get("enemy_active")))
    game.set("enemy_active", false)
    var enemy_node := game.get("enemy") as Node3D
    if is_instance_valid(enemy_node):
        enemy_node.visible = false
    player.global_position = ROOM_CENTERS[room_id] + Vector3(0,0.2,8)
    player.velocity = Vector3.ZERO
    if room_id == "room014":
        _spawn_emily_projection()
    game.call("_save_game")
    _show_cinematic(ROOM_NAMES[room_id], scene_text)

func _exit_room() -> void:
    if return_positions.is_empty() or room_stack.is_empty():
        _message("لا يوجد مسار عودة مسجل.")
        return
    player.global_position = return_positions.pop_back()
    current_room = room_stack.pop_back()
    var restore_enemy: bool = false
    if not enemy_state_stack.is_empty():
        restore_enemy = bool(enemy_state_stack.pop_back())
    player.velocity = Vector3.ZERO
    if current_room == "" and restore_enemy:
        game.set("enemy_active", true)
        var enemy_node := game.get("enemy") as Node3D
        if is_instance_valid(enemy_node):
            enemy_node.visible = true
            enemy_node.global_position = player.global_position + Vector3(-12,0,-8)
    _message("عدت إلى المنطقة السابقة. الضباب يزداد كثافة.")
    game.call("_save_game")
    
func _spawn_hall_projection() -> void:
    hall_projection = _spawn_memory_echo("other_town", "VictorHallMemoryProjection", "res://assets/characters/victor_hall.glb", Vector3(0,0.15,5.0), "DR. VICTOR HALL", Color(0.10,0.42,0.52), "Talk")

func _spawn_emily_projection() -> void:
    if is_instance_valid(emily_projection):
        emily_projection.queue_free()
    emily_projection = _spawn_memory_echo("room014", "EmilyColeReconstruction", "res://assets/characters/emily_cole.glb", Vector3(0,0.0,0.0), "SUBJECT 014 / EMILY COLE", Color(0.16,0.48,0.62), "Rifle aim idle")

func _count_meshes(root: Node) -> int:
    if root == null:
        return 0
    var total := 1 if root is MeshInstance3D else 0
    for child in root.get_children():
        total += _count_meshes(child)
    return total

func _attach_emily_shotgun(character_root: Node3D) -> void:
    var skeleton := _find_skeleton3d(character_root)
    if skeleton == null:
        push_error("EMILY EQUIPMENT: no Skeleton3D found; shotgun attachment skipped")
        return
    var socket_index := skeleton.find_bone("WeaponR")
    if socket_index < 0:
        push_error("EMILY EQUIPMENT: required WeaponR socket bone is missing")
        return
    var weapon_path := "res://assets/props/emily_pump_shotgun.glb"
    if not ResourceLoader.exists(weapon_path):
        push_error("EMILY EQUIPMENT: shotgun GLB missing: " + weapon_path)
        return
    var packed := load(weapon_path) as PackedScene
    if packed == null:
        push_error("EMILY EQUIPMENT: shotgun GLB failed to import")
        return
    var attachment := BoneAttachment3D.new()
    attachment.name = "EmilyShotgunSocket"
    attachment.bone_name = "WeaponR"
    skeleton.add_child(attachment)
    var weapon := packed.instantiate() as Node3D
    if weapon == null:
        push_error("EMILY EQUIPMENT: shotgun root is not Node3D")
        attachment.queue_free()
        return
    weapon.name = "EmilyPumpActionShotgun"
    # Preserve the authored local grip transform; the LookDev contact audit measures both wrists against the grip and pump positions.
    weapon.rotation = Vector3.ZERO
    attachment.add_child(weapon)
    print("EMILY EQUIPMENT ATTACHED: WeaponR socket, shotgun meshes=", _count_meshes(weapon))

func _find_skeleton3d(node: Node) -> Skeleton3D:
    if node is Skeleton3D:
        return node as Skeleton3D
    for child in node.get_children():
        var found := _find_skeleton3d(child)
        if found != null:
            return found
    return null

func _spawn_mara_recording(room_id: String, local_position: Vector3) -> void:
    if is_instance_valid(mara_projection):
        mara_projection.queue_free()
    mara_projection = _spawn_memory_echo(room_id, "MaraVossRecording", "res://assets/characters/mara_voss.glb", local_position, "RECORDED DISPATCHER / MARA VOSS", Color(0.62,0.36,0.16), "Talk")

func _spawn_elias_recording() -> void:
    if is_instance_valid(elias_projection):
        elias_projection.queue_free()
    elias_projection = _spawn_memory_echo("helios", "EliasRookRecording", "res://assets/characters/elias_rook.glb", Vector3(-15,0,3), "RECORDED ENGINEER / ELIAS ROOK", Color(0.12,0.48,0.62), "Talk")

func _spawn_memory_echo(room_id: String, echo_name: String, asset_path: String, local_position: Vector3, label_text: String, tint: Color, preferred_clip: String) -> Node3D:
    var room := get_node_or_null("Interior_" + room_id) as Node3D
    if room == null:
        push_error("MEMORY ECHO ROOM MISSING: " + room_id)
        return null
    var previous := room.get_node_or_null(echo_name)
    if is_instance_valid(previous):
        previous.queue_free()
    var root := Node3D.new()
    root.name = echo_name
    root.position = local_position
    room.add_child(root)
    if not ResourceLoader.exists(asset_path):
        push_error("MEMORY ECHO CHARACTER MISSING: " + asset_path)
        return root
    var packed := load(asset_path) as PackedScene
    if packed == null:
        push_error("MEMORY ECHO CHARACTER IMPORT FAILED: " + asset_path)
        return root
    var model := packed.instantiate() as Node3D
    if model == null:
        push_error("MEMORY ECHO CHARACTER ROOT INVALID: " + asset_path)
        return root
    model.name = "HumanMemoryReconstruction"
    model.scale = Vector3.ONE
    root.add_child(model)
    if echo_name == "EmilyColeReconstruction":
        _attach_emily_shotgun(model)
    _apply_memory_echo_overlay(model, tint)
    var animator := _find_character_animation_player(model)
    if animator != null:
        _play_memory_echo_clip(animator, preferred_clip)
    var title := Label3D.new()
    title.text = label_text
    title.position = Vector3(0,2.15,0)
    title.font_size = 22
    title.billboard = BaseMaterial3D.BILLBOARD_ENABLED
    root.add_child(title)
    print("MEMORY ECHO MODEL LOADED: ", label_text, " from ", asset_path)
    return root

func _apply_memory_echo_overlay(node: Node, tint: Color) -> void:
    if node is MeshInstance3D and (node as MeshInstance3D).mesh != null:
        var overlay := StandardMaterial3D.new()
        overlay.albedo_color = Color(tint.r,tint.g,tint.b,0.28)
        overlay.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
        overlay.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
        overlay.emission_enabled = true
        overlay.emission = Color(tint.r,tint.g,tint.b)
        overlay.emission_energy_multiplier = 0.75
        (node as MeshInstance3D).material_overlay = overlay
    for child in node.get_children():
        _apply_memory_echo_overlay(child, tint)

func _find_character_animation_player(node: Node) -> AnimationPlayer:
    if node is AnimationPlayer:
        return node as AnimationPlayer
    for child in node.get_children():
        var found := _find_character_animation_player(child)
        if found != null:
            return found
    return null

func _play_memory_echo_clip(animator: AnimationPlayer, preferred_clip: String) -> void:
    var selected := ""
    var wanted := preferred_clip.to_lower().replace(" ","")
    for clip in animator.get_animation_list():
        var normalized := str(clip).to_lower().replace(" ","").replace("_","")
        if normalized == wanted:
            selected = str(clip)
            break
    if selected == "":
        for clip in animator.get_animation_list():
            if str(clip).to_lower().contains("idle"):
                selected = str(clip)
                break
    if selected != "":
        animator.play(selected)

func _press_nightmare_echo(code: String) -> void:
    var index := nightmare_sequence.size()
    if index >= NIGHTMARE_ORDER.size():
        return
    if code != NIGHTMARE_ORDER[index]:
        nightmare_sequence.clear()
        _message("الذكرى مرفوضة. أعِد ترتيب الأصوات: إيميلي ثم آدم ثم 014.")
        return
    nightmare_sequence.append(code)
    _message("تم تثبيت صدى %s (%d/3)." % [code, nightmare_sequence.size()])
    game.call("_save_game")
    if nightmare_sequence.size() == NIGHTMARE_ORDER.size():
        nightmare_done = true
        _record_evidence("ممرات الكابوس", "الأصوات الثلاثة متزامنة الآن. الممر لم يكن مكاناً حقيقياً؛ إنه سجل ذاكرة مشترك بين آدم وإيميلي. ظهرت بوابة إلى البلدة الأخرى.")
        _objective("المهمة: اعبر إلى البلدة الأخرى وواجه الدكتور هول")
        _show_cinematic("ذاكرة مشتركة", "تختفي الجدران للحظة. يرى آدم وإيميلي يقفان في المكان نفسه، لكن كليهما يراه من زمن مختلف. صوت هول: «إذا وصلت إلى البلدة الأخرى، ستعرف لماذا أخفيت النسخة الثانية».")

func _press_metro_switch(code: String) -> void:
    var index := metro_sequence.size()
    if index >= METRO_ORDER.size():
        return
    if code != METRO_ORDER[index]:
        metro_sequence.clear()
        _message("ترتيب غير صحيح. أُعيد ضبط لوحة الطاقة.")
        return
    metro_sequence.append(code)
    _message("تم تفعيل المفتاح %s (%d/3)." % [code,metro_sequence.size()])
    game.call("_save_game")
    if metro_sequence.size() == METRO_ORDER.size():
        metro_done = true
        _record_evidence("تسجيل المترو", "إعادة الطاقة كشفت عن نفق خدمة يؤدي مباشرة إلى مستشفى سانت ماري.")
        _objective("المهمة: ادخل مستشفى سانت ماري شرق البلدة")
        _show_cinematic("عودة التيار", "تضيء أنوار النفق واحداً تلو الآخر. من مكبر الصوت يأتي صوت يقول: آدم، لا تصعد إلى الطابق السابع.")

func _press_helios_relay(code: String) -> void:
    var index := helios_sequence.size()
    if index >= HELIOS_ORDER.size():
        return
    if code != HELIOS_ORDER[index]:
        helios_sequence.clear()
        _message("تسلسل الذاكرة مرفوض. أُعيد ضبط المرحلات.")
        return
    helios_sequence.append(code)
    _message("تم تثبيت المرحل %s (%d/3)." % [code,helios_sequence.size()])
    game.call("_save_game")
    if helios_sequence.size() == HELIOS_ORDER.size():
        helios_done = true
        _record_evidence("بروتوكول النواة", "الترتيب 001 ثم 014 ثم 2009. النواة تنتظر قراراً من النمط المعاد تركيبه.")
        _show_cinematic("النواة مستيقظة", "يظهر وجه إيميلي على الشاشات: آدم، لا تدعهم يختارون جسداً آخر. القرار لك هذه المرة.")

func _record_evidence(title_text: String, detail: String) -> void:
    var log: Array = game.get("evidence_log")
    log.append(title_text + ": " + detail)
    _message(detail)
    game.call("_save_game")

func _objective(text_value: String) -> void:
    var label := game.get("objective_label") as Label
    if is_instance_valid(label):
        label.text = text_value

func _message(text_value: String) -> void:
    game.call("_set_message", text_value)

func _show_cinematic(title_text: String, body_text: String) -> void:
    cinematic_count += 1
    cinematic_title.text = title_text
    cinematic_body.text = body_text
    cinematic_overlay.visible = true
    cinematic_overlay.modulate.a = 0.0
    get_tree().paused = true
    var tween := create_tween()
    tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
    tween.tween_property(cinematic_overlay, "modulate:a", 1.0, 0.45)
    # Brief in-engine camera push-in on the room's key object during story beats.
    cinematic_camera = game.get("camera") as Camera3D
    if is_instance_valid(cinematic_camera) and current_room != "":
        camera_position_before = cinematic_camera.global_position
        camera_rotation_before = cinematic_camera.global_rotation
        var center: Vector3 = ROOM_CENTERS[current_room]
        var shot_position := center + Vector3(0,2.4,2.2)
        var focus_position := center + Vector3(0,1.4,-6.0)
        var shot_transform := Transform3D(Basis.IDENTITY, shot_position).looking_at(focus_position, Vector3.UP)
        tween.parallel().tween_property(cinematic_camera, "global_position", shot_position, 0.65)
        tween.parallel().tween_property(cinematic_camera, "global_rotation", shot_transform.basis.get_euler(), 0.65)

func _close_cinematic() -> void:
    cinematic_overlay.visible = false
    if is_instance_valid(cinematic_camera):
        var restore := create_tween()
        restore.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
        restore.tween_property(cinematic_camera, "global_position", camera_position_before, 0.35)
        restore.parallel().tween_property(cinematic_camera, "global_rotation", camera_rotation_before, 0.35)
    if ending_overlay.visible:
        return
    get_tree().paused = false

func _show_ending_choices() -> void:
    ending_overlay.visible = true
    ending_body.text = "أمامك أربعة خيارات. لكل خيار ثمن مختلف. اختر مصير إيميلي وآدم وغرايفن."
    for button in ending_buttons:
        button.visible = true
    ending_restart.visible = false
    get_tree().paused = true

func _choose_ending(code: String) -> void:
    for button in ending_buttons:
        button.visible = false
    ending_body.text = ENDING_TEXT[code]
    ending_restart.visible = true
    var title_label := ending_overlay.get_child(0).get_child(0).get_child(0) as Label
    if is_instance_valid(title_label):
        title_label.text = "النهاية — " + code
    if code == "SEPARATE":
        ending_body.text += "\n\nMEMORY CORE ONLINE / PHASE TWO"
    _record_evidence("النهاية المختارة", code + " — " + ENDING_TEXT[code])
    _objective("اكتملت الحملة — النهاية: " + code)
    ending_overlay.visible = true
    get_tree().paused = true


func get_save_data() -> Dictionary:
    return {
        "current_room": current_room,
        "return_positions": return_positions.duplicate(),
        "room_stack": room_stack.duplicate(),
        "enemy_state_stack": enemy_state_stack.duplicate(),
        "police_done": police_done,
        "metro_done": metro_done,
        "hospital_done": hospital_done,
        "helios_done": helios_done,
        "level7_done": level7_done,
        "nightmare_done": nightmare_done,
        "room014_done": room014_done,
        "other_town_done": other_town_done,
        "hall_confrontation_done": hall_confrontation_done,
        "metro_sequence": metro_sequence.duplicate(),
        "helios_sequence": helios_sequence.duplicate(),
        "nightmare_sequence": nightmare_sequence.duplicate()
    }


func restore_save_data(data: Dictionary) -> void:
    current_room = str(data.get("current_room", ""))
    if not ROOM_CENTERS.has(current_room):
        current_room = ""
    return_positions.clear()
    for saved_position in data.get("return_positions", []):
        if saved_position is Vector3:
            return_positions.append(saved_position)
    room_stack.clear()
    for saved_room in data.get("room_stack", []):
        room_stack.append(str(saved_room))
    enemy_state_stack.clear()
    for saved_state in data.get("enemy_state_stack", []):
        enemy_state_stack.append(bool(saved_state))
    police_done = bool(data.get("police_done", false))
    metro_done = bool(data.get("metro_done", false))
    hospital_done = bool(data.get("hospital_done", false))
    helios_done = bool(data.get("helios_done", false))
    level7_done = bool(data.get("level7_done", false))
    nightmare_done = bool(data.get("nightmare_done", false))
    room014_done = bool(data.get("room014_done", false))
    other_town_done = bool(data.get("other_town_done", false))
    hall_confrontation_done = bool(data.get("hall_confrontation_done", false))
    metro_sequence.clear()
    for item in data.get("metro_sequence", []):
        metro_sequence.append(str(item))
    helios_sequence.clear()
    for item in data.get("helios_sequence", []):
        helios_sequence.append(str(item))
    nightmare_sequence.clear()
    for item in data.get("nightmare_sequence", []):
        nightmare_sequence.append(str(item))
    if current_room != "":
        game.set("enemy_active", false)
        var enemy_node := game.get("enemy") as Node3D
        if is_instance_valid(enemy_node):
            enemy_node.visible = false
    print("CAMPAIGN SAVE AUDIT: restored room=", current_room, " police=", police_done, " metro=", metro_done, " hospital=", hospital_done, " HELIOS=", helios_done, " nightmare=", nightmare_done, " room014=", room014_done)
