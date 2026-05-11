extends GPUParticles3D

func _ready() -> void:
	amount = 10000
	lifetime = 1.65
	preprocess = 1.25
	randomness = 0.42
	visibility_aabb = AABB(Vector3(-72.0, -58.0, -72.0), Vector3(144.0, 82.0, 144.0))
	local_coords = false
	trail_enabled = false

	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(52.0, 1.5, 52.0)
	pm.particle_flag_align_y = true
	pm.direction = Vector3(0.1, -1.0, -0.06)
	pm.spread = 0.09
	pm.initial_velocity_min = 9.0
	pm.initial_velocity_max = 17.0
	pm.gravity = Vector3(0.0, -34.0, 0.0)
	pm.scale_min = 0.06
	pm.scale_max = 0.13

	process_material = pm

	var quad := QuadMesh.new()
	quad.size = Vector2(0.02, 1.45)

	var sm := StandardMaterial3D.new()
	sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.albedo_color = Color(0.68, 0.78, 0.95, 0.42)
	sm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	sm.cull_mode = BaseMaterial3D.CULL_DISABLED
	sm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	quad.material = sm

	draw_pass_1 = quad
	emitting = true
