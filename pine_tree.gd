extends Node3D

## Лишнее из GLB лучше удалить в Blender и пересохранить pine.glb —
## тогда не нужны костыли по имени/размеру.
## Здесь только купол неба (часто забывают выкинуть из пака).

const HIDE_DOME_NAME_FRAGMENTS = [
	"skydome",
	"sky_dome",
	"skybox",
	"hdri_dome",
	"hdri_sphere",
	"env_sphere",
	"envsphere",
	"panorama_dome",
	"world_sphere",
]

const HUGE_MIN := 22.0
const HUGE_MAX := 85.0

@onready var _model: Node = $Model

func _ready() -> void:
	await get_tree().process_frame
	call_deferred("_strip_sky_dome_only")

func _strip_sky_dome_only() -> void:
	if _model == null:
		return
	for mi: Node in _model.find_children("*", "MeshInstance3D", true, false):
		if not mi is MeshInstance3D:
			continue
		var mesh_i := mi as MeshInstance3D
		if mesh_i.mesh == null:
			continue
		var n := String(mesh_i.name).to_lower()
		var should_hide := false
		for frag in HIDE_DOME_NAME_FRAGMENTS:
			if frag in n:
				should_hide = true
				break
		if not should_hide:
			var sz := mesh_i.get_aabb().size
			var mx: float = max(sz.x, max(sz.y, sz.z))
			var mn: float = min(sz.x, min(sz.y, sz.z))
			if mx > HUGE_MAX and mn > HUGE_MIN:
				should_hide = true
		if should_hide:
			mesh_i.visible = false
			mesh_i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
