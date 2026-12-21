extends SceneTree
## Writes every placeholder figure out as a .glb in art-templates/, in metres, feet at the
## origin, looking down -Z: the exact size, place and facing a piece of artwork must have to
## replace it. Run: godot --headless --path . --script res://tools/export_figure_templates.gd

const FigureModels := preload("res://scripts/figure_models.gd")


func _init() -> void:
	var count := 0
	for side in ["prussia", "austria", "saxony"]:
		for kind in FigureModels.POSES:
			if kind == "flag" and side != "prussia":
				continue
			for pose in FigureModels.POSES[kind]:
				var small: Mesh = FigureModels._placeholder(kind, side, pose)
				var st := SurfaceTool.new()
				st.append_from(small, 0, Transform3D(Basis.from_scale(Vector3.ONE * 100.0), Vector3.ZERO))
				var node := MeshInstance3D.new()
				node.mesh = st.commit()
				var name := ("%s_%s" % [kind, pose]) if kind == "flag" else ("%s_%s_%s" % [side, kind, pose])
				node.name = name
				var mat := StandardMaterial3D.new()
				mat.vertex_color_use_as_albedo = true
				node.mesh.surface_set_material(0, mat)
				var doc := GLTFDocument.new()
				var state := GLTFState.new()
				if doc.append_from_scene(node, state) == OK:
					doc.write_to_filesystem(state, ProjectSettings.globalize_path("res://art-templates/%s.glb" % name))
					count += 1
				node.free()
	print("Wrote %d templates to art-templates/" % count)
	quit()
