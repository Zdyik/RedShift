#pragma once
#include <godot_cpp/classes/array_mesh.hpp>
#include <godot_cpp/classes/mesh.hpp>
#include <godot_cpp/classes/ref_counted.hpp>

namespace rs {

/// Finds the flat rectangular faces of a mesh and tells the shaders how large each one is.
///
/// Imported models come with atlas UVs, which say nothing about where a panel starts or how wide it is.
/// fit() walks the triangles, gathers them into coplanar faces, and writes into CUSTOM0 for every vertex:
/// xy, metres from the middle of its face (x to the right, y up); zw, half the size of the face.
/// Faces that are not close to a rectangle get zeros. Nothing moves; vertices are only split where two
/// faces used to share one.
class FaceFitter : public godot::RefCounted {
	GDCLASS(FaceFitter, godot::RefCounted)

protected:
	static void _bind_methods();

public:
	static godot::Ref<godot::ArrayMesh> fit(const godot::Ref<godot::Mesh> &mesh, float smallest);
};

} // namespace rs
