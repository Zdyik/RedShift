extends RefCounted
## The consignment beside pad 3 and the equipment on its service side.
## Keep the imported levels of detail. Each object has a cheaper shadow mesh.

const KIT := "res://assets/aboard/bay_kit.glb"
const COATS := {
	"steel": [Color(.56, .56, .55), .36, .62],
	"alu": [Color(.53, .545, .56), .42, .78],
	"brass": [Color(.66, .52, .29), .33, .90],
	"dark": [Color(.058, .061, .066), .56, 0.],
	"graphite": [Color(.165, .175, .185), .52, .10],
	"tyre": [Color(.052, .052, .055), .88, 0.],
	"rubber": [Color(.060, .060, .064), .80, 0.],
	"reflect": [Color(.66, .68, .65), .36, 0.],
	"tread": [Color(.30, .305, .31), .50, .60],
	"oil": [Color(.020, .017, .013), .06, 0.],
	"orange": [Color(.76, .33, .08), .46, 0.],
	"orange_web": [Color(.74, .34, .10), .82, 0.],
	"yellow": [Color(.82, .58, .10), .48, 0.],
	"red": [Color(.56, .10, .07), .42, 0.],
	"blue": [Color(.13, .25, .40), .50, 0.],
	"white": [Color(.80, .80, .78), .40, 0.],
	"olive": [Color(.26, .28, .19), .62, 0.],
	"freight_rust": [Color(.40, .155, .085), .56, .12],
	"freight_blue": [Color(.105, .20, .29), .54, .12],
	"freight_sand": [Color(.50, .44, .33), .58, .10],
}

static func berth(dock: Node3D, pad: Vector3, floor_y: float) -> void:
	var root := Node3D.new()
	root.name = "Berth3"
	root.position = Vector3(pad.x, floor_y, pad.z)
	dock.add_child(root)
	var solid := Kit.collision_body(root)
	var up := Vector3.UP * (pad.y - floor_y)
	var meshes := {}
	var scene := (load(KIT) as PackedScene).instantiate()
	for piece: MeshInstance3D in scene.find_children("*", "MeshInstance3D", true, false):
		meshes[str(piece.name)] = piece.mesh
	scene.free()
	var materials := {
		"screen2": Mats.screen(Color(.48, .88, 1.), 2, 1.4),
		"lamp_mint": Mats.std(Color(.1, .25, .16), .36, 0., Color(.42, 1., .62), 1.8),
	}
	for key in COATS:
		var spec: Array = COATS[key]
		materials[key] = Mats.std(spec[0], spec[1], spec[2])
	var shadow := StandardMaterial3D.new()
	shadow.cull_mode = BaseMaterial3D.CULL_DISABLED
	var put := func(prop: String, at: Vector3, yaw: float, box := Vector3.ZERO, paint := ""):
		var xf := Transform3D(Basis(Vector3.UP, deg_to_rad(yaw)), at)
		var mesh: Mesh = meshes[prop]
		var item := Kit.mi(root, mesh, null)
		item.name = prop
		item.transform = xf
		item.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		item.visibility_range_end = 120.
		item.visibility_range_end_margin = 6.
		for surface in mesh.get_surface_count():
			var finish := mesh.surface_get_material(surface).resource_name
			item.set_surface_override_material(surface, materials[paint if finish == "paint" else finish])
		var shade := Kit.mi(item, meshes[prop + "_shade"], shadow)
		shade.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
		shade.visibility_range_end = 120.
		if box != Vector3.ZERO:
			Kit.box_part(solid, at + Vector3.UP * box.y * .5, box, xf.basis)

	# The ramp and shuttle kiosk are on the other side of the markings.
	var case_size := Vector3(1.29, 1.29, 1.66)
	put.call("freight_crate", Vector3(11.2, 0, 42.6), 1.5, case_size, "freight_sand")
	put.call("freight_crate", Vector3(12.62, 0, 42.64), -1., case_size, "freight_sand")
	put.call("freight_crate", Vector3(11.25, 0, 44.6), .5, case_size, "olive")
	put.call("freight_crate", Vector3(11.94, case_size.y, 43.5), 91.5, case_size, "freight_rust")
	put.call("freight_crate", Vector3(14.5, 0, 45.2), 24., case_size, "freight_blue")
	# Keep the tow bar clear of the inspection hatches on the 33.5 m apron.
	put.call("ground_power", Vector3(10.4, 0, 36.2), 168., Vector3(1.3, 1.3, 2.2))
	put.call("steps", up + Vector3(13.4, 0, 17.4), 196., Vector3(1.1, 2., 1.35))
	put.call("tool_cabinet", up + Vector3(11.3, 0, 20.4), 62., Vector3(.95, 1., .5))
	put.call("trestle", up + Vector3(9.6, 0, 18.4), 20., Vector3(.68, 1.15, .55))
	put.call("drip_tray", up + Vector3(8.2, 0, 15.6), 8.)
	put.call("fire_cart", Vector3(7.4, 0, 38.4), -160., Vector3(.5, 1.3, .5))
	put.call("cone", Vector3(9.3, 0, 40.9), 0.)
	put.call("cone", Vector3(16.2, 0, 41.2), 30.)
	put.call("cone", Vector3(16.4, 0, 47.1), 12.)
	put.call("cone", Vector3(9.4, 0, 46.9), 50.)
	for x in [-4., 4.]:
		for s in [-1., 1.]:
			put.call("chock", up + Vector3(x + .1 * s, 0, 11.8 + 1.45 * s), 90. + s * 90.)

	var lines := []
	for z in [40.8, 47.2]:
		lines.append(Transform3D(Basis.from_scale(Vector3(7., .004, .10)), Vector3(12.8, .006, z)))
	for x in [9.3, 16.3]:
		lines.append(Transform3D(Basis.from_scale(Vector3(.10, .004, 6.5)), Vector3(x, .006, 44.)))
	Kit.multi(root, Kit.unit_box(), Mats.std(Color(.80, .78, .72), .62), lines, false)
