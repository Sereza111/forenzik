extends Node3D

## Упакованные ассеты часто тащат лишнее: купол неба, плоскость земли под сценой.
## Скрываем только отдельные MeshInstance3D. Если земля в одном меше с кроной —
## нужно править модель в Blender и экспортировать заново.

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

const HIDE_GROUND_NAME_FRAGMENTS = [
	"ground",
	"floor",
	"terrain",
	"base",
	"patch",
	"earth",
	"landscape",
	"floorplane",
	"ground_plane",
]

const HUGE_MIN := 22.0
const HUGE_MAX := 85.0

@onready var _model: Node = $Model

func _ready() -> void:
	call_deferred("_strip_unwanted_meshes")

func _strip_unwanted_meshes() -> void:
	for mi: Node in _model.find_children("*", "MeshInstance3D", true, false):
		if not mi is MeshInstance3D:
			continue
		var mesh_i := mi as MeshInstance3D
		if mesh_i.mesh == null:
			continue
		var n := String(mesh_i.name).to_lower()
		if _any_fragment(n, HIDE_DOME_NAME_FRAGMENTS):
			_hide_mesh(mesh_i)
			continue
		if _any_fragment(n, HIDE_GROUND_NAME_FRAGMENTS):
			_hide_mesh(mesh_i)
			continue
		var sz := mesh_i.get_aabb().size
		if _aabb_looks_like_ground_plate(sz):
			_hide_mesh(mesh_i)
			continue
		var mx: float = max(sz.x, max(sz.y, sz.z))
		var mn: float = min(sz.x, min(sz.y, sz.z))
		if mx > HUGE_MAX and mn > HUGE_MIN:
			_hide_mesh(mesh_i)

func _hide_mesh(mesh_i: MeshInstance3D) -> void:
	mesh_i.visible = false
	mesh_i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _any_fragment(mesh_name: String, frags: Array) -> bool:
	for frag in frags:
		if frag in mesh_name:
			return true
	return false

func _aabb_looks_like_ground_plate(ext: Vector3) -> bool:
	if ext.x < 2.0 or ext.z < 2.0:
		return false
	if ext.y > 1.5:
		return false
	if ext.y > min(ext.x, ext.z) * 0.22:
		return false
	return true
