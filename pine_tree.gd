extends Node3D

## Часть GLB приходит с огромным мешем неба/купола. Его можно спрятать,
## но нельзя цепляться за слова вроде "sphere" / "environment" — так
## можно скрыть саму ёлку. По размеру — только явно «кубичный» гигант.

const HIDE_NAME_FRAGMENTS = [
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
	call_deferred("_strip_sky_dome_meshes")

func _strip_sky_dome_meshes() -> void:
	for mi: Node in _model.find_children("*", "MeshInstance3D", true, false):
		if not mi is MeshInstance3D:
			continue
		var mesh_i := mi as MeshInstance3D
		if mesh_i.mesh == null:
			continue
		var n := String(mesh_i.name).to_lower()
		if _name_hints_dome_only(n):
			mesh_i.visible = false
			mesh_i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			continue
		var sz := mesh_i.get_aabb().size
		var mx: float = max(sz.x, max(sz.y, sz.z))
		var mn: float = min(sz.x, min(sz.y, sz.z))
		if mx > HUGE_MAX and mn > HUGE_MIN:
			mesh_i.visible = false
			mesh_i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _name_hints_dome_only(mesh_name: String) -> bool:
	for frag in HIDE_NAME_FRAGMENTS:
		if frag in mesh_name:
			return true
	return false
