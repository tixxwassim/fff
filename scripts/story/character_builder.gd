class_name CharacterBuilder
extends RefCounted
## Builds a detailed, human-proportioned character (head with eyes/nose/ears/brows/hair, neck, torso
## with clothing layers, two-segment arms and legs, boots, accessories) from primitives, merged into
## a few meshes per body part. Outfits follow the reference sheets: adventurer, cowboy, woman,
## jacketman, elder. Traits (zombie, red_eyes, one_leg, four_legs, mixed, long_arms, child) twist them.

static var _mat_cache: Dictionary = {}


static func _mat(col: Color, tex: String = "", rough: float = 0.85, emit: bool = false, uv: float = 3.0) -> StandardMaterial3D:
	var k := "%s|%s|%s|%s|%s" % [str(col), tex, str(rough), str(emit), str(uv)]
	if _mat_cache.has(k):
		return _mat_cache[k]
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	if tex != "":
		var path := "res://assets/textures/characters/%s.jpg" % tex
		if ResourceLoader.exists(path):
			m.albedo_texture = load(path) as Texture2D
			m.uv1_scale = Vector3(uv, uv, 1.0)
			m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	if emit:
		m.emission_enabled = true
		m.emission = col
		m.emission_energy_multiplier = 2.5
	_mat_cache[k] = m
	return m


static func _tf(pos: Vector3, rot_deg: Vector3 = Vector3.ZERO, scl: Vector3 = Vector3.ONE) -> Transform3D:
	var b := Basis.from_euler(Vector3(deg_to_rad(rot_deg.x), deg_to_rad(rot_deg.y), deg_to_rad(rot_deg.z)))
	return Transform3D(b * Basis.from_scale(scl), pos)


static func _caps(r: float, h: float) -> CapsuleMesh:
	var c := CapsuleMesh.new()
	c.radius = r
	c.height = maxf(h, r * 2.0)
	c.radial_segments = 24
	c.rings = 10
	return c


static func _sph(r: float) -> SphereMesh:
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 2.0
	s.radial_segments = 32
	s.rings = 20
	return s


static func _box(x: float, y: float, z: float) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = Vector3(x, y, z)
	return b


static func _cyl(rt: float, rb: float, h: float, seg: int = 10) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.top_radius = rt
	c.bottom_radius = rb
	c.height = h
	c.radial_segments = max(seg, 24)
	c.rings = 4
	return c


static func _add(parts: Array, mesh: Mesh, pos: Vector3, key: String, rot_deg: Vector3 = Vector3.ZERO, scl: Vector3 = Vector3.ONE) -> void:
	parts.append([mesh, _tf(pos, rot_deg, scl), key])


static func _merge(parts: Array, mats: Dictionary) -> ArrayMesh:
	var sts: Dictionary = {}
	for p in parts:
		var key: String = p[2]
		if not sts.has(key):
			var st := SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			sts[key] = st
		(sts[key] as SurfaceTool).append_from(p[0], 0, p[1])
	var mesh := ArrayMesh.new()
	for key in sts.keys():
		var st2: SurfaceTool = sts[key]
		st2.set_material(mats[key])
		st2.commit(mesh)
	return mesh


static func _mi(mesh: Mesh, parent: Node3D, pos: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.position = pos
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	mi.visibility_range_end = 75.0      # far people are not drawn at all
	parent.add_child(mi)
	return mi


static func _pivot(parent: Node3D, pos: Vector3) -> Node3D:
	var n := Node3D.new()
	n.position = pos
	parent.add_child(n)
	return n


static func build(spec: Dictionary) -> Dictionary:
	var traits: Array = spec.get("traits", [])
	var outfit: String = str(spec.get("outfit", "jacketman"))
	var zombie := traits.has("zombie")
	var female := outfit == "woman" or outfit == "elder"
	var red := traits.has("red_eyes") or zombie or traits.has("mixed")
	var long_arms := traits.has("long_arms") or zombie

	# ---------------------------------------------------------- palette
	var skin: Color = spec.get("skin", Color(0.86, 0.68, 0.55))
	var hair_c: Color = spec.get("hair", Color(0.2, 0.14, 0.09))
	var shirt_c := Color(0.36, 0.42, 0.47)
	var pants_c := Color(0.45, 0.33, 0.2)
	var shoe_c := Color(0.22, 0.15, 0.09)
	var leather_c := Color(0.3, 0.17, 0.08)
	var jacket_c := Color(0, 0, 0, 0)
	var hat_c := Color(0.45, 0.4, 0.33)
	var hair_style := "wavy"
	match outfit:
		"cowboy":
			shirt_c = Color(0.8, 0.75, 0.65)
			pants_c = Color(0.3, 0.3, 0.33)
			jacket_c = Color(0.75, 0.68, 0.55)
			leather_c = Color(0.35, 0.2, 0.12)
			hair_style = "hat"
		"woman":
			shirt_c = Color(0.55, 0.16, 0.14)
			pants_c = Color(0.18, 0.18, 0.19)
			shoe_c = Color(0.1, 0.09, 0.08)
			hair_style = "ponytail"
			hair_c = spec.get("hair", Color(0.85, 0.7, 0.4))
		"jacketman":
			shirt_c = Color(0.25, 0.28, 0.33)
			pants_c = Color(0.35, 0.52, 0.72)
			shoe_c = Color(0.07, 0.07, 0.08)
			jacket_c = Color(0.72, 0.33, 0.1)
			hair_style = "quiff"
			hair_c = spec.get("hair", Color(0.07, 0.06, 0.06))
		"elder":
			shirt_c = Color(0.45, 0.3, 0.45)
			pants_c = Color(0.25, 0.2, 0.28)
			shoe_c = Color(0.12, 0.1, 0.1)
			jacket_c = Color(0.45, 0.3, 0.45)
			hair_style = "bun"
			hair_c = spec.get("hair", Color(0.8, 0.8, 0.8))
	shirt_c = spec.get("shirt", shirt_c)
	pants_c = spec.get("pants", pants_c)
	if spec.has("jacket"):
		jacket_c = spec["jacket"]
	if zombie:
		skin = Color(0.55, 0.62, 0.55)
		shirt_c = Color(0.14, 0.13, 0.12)
		pants_c = Color(0.1, 0.1, 0.1)
		jacket_c = Color(0, 0, 0, 0)
		hair_style = "none"
	var has_jacket := jacket_c.a > 0.5
	var jt := "jacket" if has_jacket else "shirt"
	var long_sleeve := has_jacket or outfit == "cowboy"

	var mats := {
		"skin": _mat(skin, "skin", 0.58, false, 1.0),
		"hair": _mat(hair_c, "", 0.5),
		"shirt": _mat(shirt_c, "fabric", 0.92),
		"pants": _mat(pants_c, "fabric", 0.92),
		"jacket": _mat(jacket_c if has_jacket else shirt_c, "leather" if outfit == "jacketman" else "fabric", 0.7, false, 2.0),
		"shoe": _mat(shoe_c, "leather", 0.6, false, 2.0),
		"leather": _mat(leather_c, "leather", 0.55, false, 2.0),
		"vest": _mat(Color(0.35, 0.2, 0.12), "leather", 0.7, false, 2.0),
		"cream": _mat(Color(0.8, 0.74, 0.62), "fabric", 0.95),
		"eye": _mat(Color(0.97, 0.97, 0.94), "", 0.18),
		"iris": _mat(Color(1.0, 0.08, 0.05), "", 0.18, true) if red else _mat(Color(0.18, 0.12, 0.07), "", 0.18),
		"lip": _mat(skin.darkened(0.3), "", 0.6),
		"metal": _mat(Color(0.5, 0.5, 0.52), "", 0.35),
		"brass": _mat(Color(0.8, 0.65, 0.25), "", 0.35),
		"dark": _mat(Color(0.06, 0.06, 0.07), "", 0.7),
		"hat": _mat(hat_c, "fabric", 0.9),
		"scarf": _mat(Color(0.7, 0.1, 0.1), "fabric", 0.9),
		"glove": _mat(Color(0.35, 0.35, 0.37), "fabric", 0.9),
		"wrap": _mat(Color(0.8, 0.77, 0.7), "fabric", 0.95),
	}

	var rig := Node3D.new()
	var legs: Array = []
	var knees: Array = []
	var arms: Array = []
	var elbows: Array = []

	# -------------------------------------------------------------- torso
	var T: Array = []
	var chest_w := 0.34 if female else 0.40
	var chest_d := 0.2 if female else 0.23
	var sw := 0.19 if female else 0.225
	if outfit == "elder":
		_add(T, _cyl(0.17, 0.25, 0.56), Vector3(0, 0.64, 0), "pants")
	else:
		_add(T, _box(0.31 if female else 0.34, 0.2, 0.21), Vector3(0, 0.93, 0), "pants")
	_add(T, _box(chest_w - 0.06, 0.24, chest_d - 0.02), Vector3(0, 1.05, 0), jt)
	_add(T, _box(chest_w, 0.34, chest_d), Vector3(0, 1.28, 0), jt)
	var shoulder_mat := "skin" if outfit == "woman" else jt
	_add(T, _caps(0.062, sw * 2.1), Vector3(0, 1.43, 0), shoulder_mat, Vector3(0, 0, 90))
	_add(T, _cyl(0.05, 0.056, 0.1), Vector3(0, 1.52, 0), "skin")
	if outfit != "elder":
		_add(T, _box(0.36, 0.045, chest_d + 0.005), Vector3(0, 0.985, 0), "leather")
		_add(T, _box(0.05, 0.04, 0.02), Vector3(0, 0.985, -chest_d * 0.5 - 0.01), "brass")
	match outfit:
		"adventurer":
			_add(T, _box(0.045, 0.52, 0.015), Vector3(-0.1, 1.28, -0.12), "leather", Vector3(0, 0, 8))
			_add(T, _box(0.045, 0.52, 0.015), Vector3(0.1, 1.28, -0.12), "leather", Vector3(0, 0, -8))
			_add(T, _box(0.2, 0.12, 0.015), Vector3(0, 1.38, 0.12), "leather")
			_add(T, _box(0.045, 0.5, 0.015), Vector3(-0.09, 1.28, 0.12), "leather", Vector3(0, 0, -14))
			_add(T, _box(0.045, 0.5, 0.015), Vector3(0.09, 1.28, 0.12), "leather", Vector3(0, 0, 14))
			_add(T, _box(0.07, 0.15, 0.09), Vector3(-0.2, 1.17, -0.06), "leather")
			_add(T, _box(0.07, 0.15, 0.09), Vector3(0.2, 1.17, -0.06), "leather")
			_add(T, _box(0.09, 0.07, 0.01), Vector3(-0.1, 1.34, -0.118), "shirt")
			_add(T, _box(0.09, 0.07, 0.01), Vector3(0.1, 1.34, -0.118), "shirt")
			_add(T, _box(0.2, 0.04, 0.04), Vector3(0, 1.47, -0.09), "shirt")
		"cowboy":
			_add(T, _box(chest_w + 0.012, 0.3, chest_d + 0.012), Vector3(0, 1.26, 0), "vest")
			_add(T, _box(0.3, 0.07, 0.16), Vector3(0, 1.47, 0), "cream")
			_add(T, _box(0.12, 0.08, 0.06), Vector3(0, 1.5, -0.1), "scarf")
			_add(T, _box(0.05, 0.17, 0.02), Vector3(0, 1.4, -0.125), "scarf", Vector3(0, 0, 6))
			_add(T, _box(0.04, 0.05, 0.02), Vector3(-0.1, 1.2, -0.125), "brass")
			_add(T, _box(0.04, 0.05, 0.02), Vector3(0.1, 1.2, -0.125), "brass")
			_add(T, _box(0.08, 0.15, 0.09), Vector3(0.24, 0.88, 0), "leather")
		"woman":
			_add(T, _box(0.05, 0.08, 0.02), Vector3(-0.1, 1.45, -0.075), "shirt")
			_add(T, _box(0.05, 0.08, 0.02), Vector3(0.1, 1.45, -0.075), "shirt")
		"jacketman":
			_add(T, _box(0.38, 0.05, 0.2), Vector3(0, 1.46, 0), "jacket")
			_add(T, _box(0.36, 0.05, 0.25), Vector3(0, 0.98, 0), "jacket")
			_add(T, _box(0.2, 0.28, 0.01), Vector3(0, 1.28, -0.118), "shirt")
		"elder":
			_add(T, _box(0.06, 0.34, 0.02), Vector3(-0.05, 1.28, -0.105), "cream")
	if traits.has("one_leg"):
		_add(T, _box(0.035, 1.05, 0.035), Vector3(0.3, 0.52, -0.04), "leather", Vector3(0, 0, -6))
		_add(T, _box(0.12, 0.03, 0.05), Vector3(0.28, 1.05, -0.04), "leather")
	if traits.has("four_legs"):
		_add(T, _box(0.32, 0.28, 0.55), Vector3(0, 0.95, 0.22), "pants")
	_mi(_merge(T, mats), rig)

	# --------------------------------------------------------------- head
	var H: Array = []
	_add(H, _sph(0.112), Vector3(0, 0.06, 0), "skin", Vector3.ZERO, Vector3(0.88, 1.12, 0.98))
	_add(H, _sph(0.067), Vector3(0, -0.035, -0.018), "skin", Vector3.ZERO, Vector3(0.92, 0.72, 0.82))
	_add(H, _sph(0.07), Vector3(0, -0.015, -0.02), "skin", Vector3.ZERO, Vector3(1.0, 0.75, 0.9))
	_add(H, _caps(0.014, 0.06), Vector3(0, 0.045, -0.105), "skin", Vector3(12, 0, 0))
	_add(H, _sph(0.018), Vector3(0, 0.022, -0.132), "skin", Vector3.ZERO, Vector3(1.1, 0.7, 1.0))
	for sx in [-1.0, 1.0]:
		_add(H, _sph(0.02), Vector3(sx * 0.105, 0.05, 0.005), "skin", Vector3.ZERO, Vector3(0.6, 1.0, 0.8))
		_add(H, _sph(0.017 if not red else 0.024), Vector3(sx * 0.04, 0.075, -0.098), "eye")
		_add(H, _sph(0.0095 if not red else 0.016), Vector3(sx * 0.04, 0.075, -0.112), "iris")
		_add(H, _box(0.048, 0.008, 0.012), Vector3(sx * 0.04, 0.105, -0.1), "hair", Vector3(0, 0, -sx * 8))
	_add(H, _box(0.042 if not zombie else 0.06, 0.007 if not zombie else 0.02, 0.01), Vector3(0, -0.005, -0.106), "lip")
	match hair_style:
		"wavy":
			_add(H, _sph(0.12), Vector3(0, 0.11, 0.012), "hair", Vector3.ZERO, Vector3(1.0, 0.85, 1.06))
			_add(H, _box(0.2, 0.035, 0.05), Vector3(0, 0.15, -0.075), "hair")
			for tp in [Vector3(-0.07, 0.19, -0.03), Vector3(0.06, 0.2, 0.0), Vector3(0.0, 0.2, 0.06), Vector3(-0.05, 0.18, 0.07), Vector3(0.08, 0.16, 0.055), Vector3(-0.09, 0.15, 0.045)]:
				_add(H, _sph(0.045), tp, "hair")
		"quiff":
			_add(H, _sph(0.12), Vector3(0, 0.11, 0.012), "hair", Vector3.ZERO, Vector3(1.0, 0.82, 1.06))
			_add(H, _box(0.11, 0.07, 0.17), Vector3(0, 0.2, -0.03), "hair", Vector3(-10, 0, 0))
		"ponytail":
			_add(H, _sph(0.12), Vector3(0, 0.11, 0.012), "hair", Vector3.ZERO, Vector3(1.0, 0.85, 1.06))
			_add(H, _box(0.2, 0.04, 0.05), Vector3(0, 0.15, -0.07), "hair")
			_add(H, _caps(0.032, 0.26), Vector3(0, 0.0, 0.16), "hair", Vector3(25, 0, 0))
			_add(H, _cyl(0.036, 0.036, 0.03), Vector3(0, 0.1, 0.12), "dark")
		"bun":
			_add(H, _sph(0.12), Vector3(0, 0.11, 0.012), "hair", Vector3.ZERO, Vector3(1.0, 0.85, 1.06))
			_add(H, _sph(0.05), Vector3(0, 0.17, 0.09), "hair")
		"hat":
			_add(H, _sph(0.11), Vector3(0, 0.1, 0.012), "hair", Vector3.ZERO, Vector3(1.0, 0.7, 1.0))
			_add(H, _cyl(0.21, 0.21, 0.012, 14), Vector3(0, 0.135, 0), "hat")
			_add(H, _cyl(0.1, 0.118, 0.1, 12), Vector3(0, 0.19, 0), "hat")
			_add(H, _cyl(0.121, 0.121, 0.022, 12), Vector3(0, 0.155, 0), "dark")
	if traits.has("mixed"):
		_add(H, _cyl(0.0, 0.06, 0.24, 6), Vector3(0, -0.02, -0.2), "brass", Vector3(-90, 0, 0))
		_add(H, _cyl(0.0, 0.035, 0.22, 5), Vector3(0.08, 0.2, 0.0), "metal", Vector3(0, 0, -20))
	var head := _pivot(rig, Vector3(0, 1.6, 0))
	_mi(_merge(H, mats), head)
	if traits.has("child"):
		head.scale = Vector3.ONE * 1.25
	if zombie:
		head.rotation.z = 0.35
	rig.set_meta("head", head)

	# --------------------------------------------------------------- arms
	var arm_len := 1.3 if long_arms else 1.0
	for side in [-1.0, 1.0]:
		var sh := _pivot(rig, Vector3(side * sw, 1.42, 0))
		sh.scale = Vector3(1, arm_len, 1)
		var U: Array = []
		if long_sleeve:
			_add(U, _caps(0.053, 0.3), Vector3(0, -0.15, 0), jt)
		else:
			_add(U, _caps(0.044, 0.3), Vector3(0, -0.15, 0), "skin")
			if outfit != "woman" and not zombie:
				_add(U, _caps(0.053, 0.14), Vector3(0, -0.075, 0), jt)
		_mi(_merge(U, mats), sh)
		var el := _pivot(sh, Vector3(0, -0.29, 0))
		var F: Array = []
		if long_sleeve:
			_add(F, _caps(0.044, 0.27), Vector3(0, -0.135, 0), jt)
			_add(F, _cyl(0.047, 0.047, 0.03), Vector3(0, -0.245, 0), "leather")
		else:
			_add(F, _caps(0.039, 0.27), Vector3(0, -0.135, 0), "skin")
		var hand_mat := "glove" if outfit == "jacketman" else "skin"
		_add(F, _box(0.052, 0.095, 0.085), Vector3(0, -0.32, 0), hand_mat)
		_add(F, _box(0.05, 0.05, 0.08), Vector3(0, -0.375, 0), hand_mat, Vector3(-8, 0, 0))
		_add(F, _box(0.02, 0.05, 0.03), Vector3(side * 0.03, -0.3, -0.03), hand_mat, Vector3(0, 0, side * 20))
		if outfit == "adventurer" and side < 0.0:
			_add(F, _box(0.062, 0.012, 0.062), Vector3(0, -0.235, 0), "metal")
			_add(F, _box(0.05, 0.03, 0.05), Vector3(0, -0.232, -0.004), "dark")
		if outfit == "woman":
			_add(F, _box(0.07, 0.07, 0.07), Vector3(0, -0.24, 0), "wrap")
			_add(F, _box(0.07, 0.05, 0.07), Vector3(0, -0.16, 0), "wrap")
		_mi(_merge(F, mats), el)
		arms.append(sh)
		elbows.append(el)
	if traits.has("mixed"):
		var a3 := _pivot(rig, Vector3(0, 1.3, -0.14))
		var A3: Array = []
		_add(A3, _caps(0.04, 0.5), Vector3(0, -0.25, 0), "skin")
		_add(A3, _box(0.05, 0.09, 0.08), Vector3(0, -0.55, 0), "skin")
		_mi(_merge(A3, mats), a3)
		a3.rotation.x = -0.7
		a3.rotation_degrees.z = 20.0

	# --------------------------------------------------------------- legs
	var leg_slots: Array = [Vector3(-0.1, 0, 0), Vector3(0.1, 0, 0)]
	if traits.has("one_leg"):
		leg_slots = [Vector3(-0.1, 0, 0)]
	elif traits.has("four_legs"):
		leg_slots = [Vector3(-0.11, 0, -0.08), Vector3(0.11, 0, -0.08), Vector3(-0.11, 0, 0.3), Vector3(0.11, 0, 0.3)]
	for slot in leg_slots:
		var s: Vector3 = slot
		var hip := _pivot(rig, Vector3(s.x, 0.93, s.z))
		var L: Array = []
		var leg_mat := "skin" if outfit == "elder" else "pants"
		_add(L, _caps(0.078, 0.46), Vector3(0, -0.23, 0), leg_mat)
		if outfit == "adventurer":
			_add(L, _box(0.02, 0.14, 0.11), Vector3(signf(s.x) * 0.08, -0.2, 0), "pants")
			_add(L, _box(0.022, 0.04, 0.115), Vector3(signf(s.x) * 0.087, -0.13, 0), "leather")
		if outfit == "woman" and s.x > 0.0:
			_add(L, _box(0.045, 0.17, 0.09), Vector3(0.085, -0.2, 0), "leather")
			_add(L, _box(0.17, 0.025, 0.1), Vector3(0, -0.08, 0), "leather")
		if outfit == "cowboy":
			_add(L, _box(0.02, 0.4, 0.14), Vector3(signf(s.x) * 0.075, -0.23, 0), "dark")
		_mi(_merge(L, mats), hip)
		var kn := _pivot(hip, Vector3(0, -0.46, 0))
		var S: Array = []
		_add(S, _caps(0.056, 0.44), Vector3(0, -0.22, 0), leg_mat)
		_add(S, _cyl(0.063, 0.067, 0.2), Vector3(0, -0.34, 0), "shoe")
		_add(S, _box(0.1, 0.07, 0.26), Vector3(0, -0.432, -0.06), "shoe")
		_add(S, _sph(0.05), Vector3(0, -0.428, -0.2), "shoe", Vector3.ZERO, Vector3(1.0, 0.7, 1.0))
		_add(S, _box(0.105, 0.022, 0.285), Vector3(0, -0.462, -0.055), "dark")
		_mi(_merge(S, mats), kn)
		legs.append(hip)
		knees.append(kn)

	return {"root": rig, "legs": legs, "knees": knees, "arms": arms, "elbows": elbows}
