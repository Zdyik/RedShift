#include "face_fitter.h"

#include <godot_cpp/classes/rendering_server.hpp>
#include <godot_cpp/core/class_db.hpp>
#include <godot_cpp/variant/utility_functions.hpp>
#include <algorithm>
#include <cmath>
#include <cstring>
#include <unordered_map>
#include <vector>

using namespace godot;

namespace rs {

namespace {
struct Key {
	int32_t x, y, z;
	bool operator==(const Key &o) const { return x == o.x && y == o.y && z == o.z; }
};
struct KeyHash {
	size_t operator()(const Key &k) const {
		uint64_t h = uint64_t(uint32_t(k.x)) * 0x9E3779B97F4A7C15ull;
		h = (h ^ (h >> 29)) + uint64_t(uint32_t(k.y)) * 0xBF58476D1CE4E5B9ull;
		h = (h ^ (h >> 31)) + uint64_t(uint32_t(k.z)) * 0x94D049BB133111EBull;
		return size_t(h ^ (h >> 30));
	}
};
struct Frame { float cu = 0, cv = 0, hu = 0, hv = 0; Vector3 u, v; bool good = false; };

template <class T> void widen(Array &arrays, int slot, const std::vector<int32_t> &from) {
	Variant value = arrays[slot];
	if (value.get_type() == Variant::NIL) return;
	T a = value;
	const int64_t old = a.size();
	if (old == 0) return;
	T b;
	b.resize(int64_t(from.size()));
	const auto *src = a.ptr();
	auto *dst = b.ptrw();
	for (size_t i = 0; i < from.size(); i++) dst[i] = src[from[i]];
	arrays[slot] = b;
}
void widen_floats(Array &arrays, int slot, const std::vector<int32_t> &from, int64_t count) {
	Variant value = arrays[slot];
	if (value.get_type() != Variant::PACKED_FLOAT32_ARRAY) return;
	PackedFloat32Array a = value;
	const int64_t stride = count > 0 ? a.size() / count : 0;
	if (stride < 1) return;
	PackedFloat32Array b;
	b.resize(int64_t(from.size()) * stride);
	for (size_t i = 0; i < from.size(); i++) std::memcpy(b.ptrw() + int64_t(i) * stride, a.ptr() + int64_t(from[i]) * stride, size_t(stride) * sizeof(float));
	arrays[slot] = b;
}

Dictionary levels(const RID &mesh, int surface, int64_t vertices) {
	Dictionary out;
	Dictionary data = RenderingServer::get_singleton()->mesh_get_surface(mesh, surface);
	if (!data.has("lods")) return out;
	Array lods = data["lods"];
	for (int i = 0; i < lods.size(); i++) {
		Dictionary lod = lods[i];
		PackedByteArray bytes = lod["index_data"];
		const bool narrow = vertices <= 65536;
		PackedInt32Array idx;
		const int64_t n = bytes.size() / (narrow ? 2 : 4);
		idx.resize(n);
		for (int64_t k = 0; k < n; k++) idx.set(k, narrow ? int(reinterpret_cast<const uint16_t *>(bytes.ptr())[k]) : int(reinterpret_cast<const uint32_t *>(bytes.ptr())[k]));
		out[lod["edge_length"]] = idx;
	}
	return out;
}
} // namespace

void FaceFitter::_bind_methods() {
	ClassDB::bind_static_method("FaceFitter", D_METHOD("fit", "mesh", "smallest"), &FaceFitter::fit, DEFVAL(.12f));
}

Ref<ArrayMesh> FaceFitter::fit(const Ref<Mesh> &mesh, float smallest) {
	Ref<ArrayMesh> out;
	if (mesh.is_null()) return out;
	out.instantiate();
	for (int s = 0; s < mesh->get_surface_count(); s++) {
		Array arrays = mesh->surface_get_arrays(s);
		const PackedVector3Array pos = arrays[Mesh::ARRAY_VERTEX];
		PackedInt32Array idx = arrays[Mesh::ARRAY_INDEX];
		const int64_t count = pos.size();
		const Vector3 *p = pos.ptr();
		const PackedVector3Array shade = arrays[Mesh::ARRAY_NORMAL];
		const Vector3 *sh = shade.size() == count ? shade.ptr() : nullptr;
		if (idx.is_empty()) {
			idx.resize(count);
			for (int64_t i = 0; i < count; i++) idx.set(i, int(i));
		}
		const int tris = int(idx.size() / 3);
		const int32_t *ix = idx.ptr();

		// Weld by position, so faces join up across UV and normal seams.
		std::unordered_map<Key, int, KeyHash> seen;
		seen.reserve(size_t(count));
		std::vector<int> weld(static_cast<size_t>(count));
		for (int64_t i = 0; i < count; i++) {
			const Key k{ int32_t(std::lround(p[i].x * 4000.)), int32_t(std::lround(p[i].y * 4000.)), int32_t(std::lround(p[i].z * 4000.)) };
			weld[size_t(i)] = seen.emplace(k, int(seen.size())).first->second;
		}
		std::vector<Vector3> normal(static_cast<size_t>(tris));
		std::vector<float> area(static_cast<size_t>(tris));
		std::unordered_map<uint64_t, std::vector<int>> edges;
		edges.reserve(size_t(tris) * 2);
		auto edge = [&](int t, int e) {
			const uint64_t a = uint64_t(weld[size_t(ix[t * 3 + e])]), b = uint64_t(weld[size_t(ix[t * 3 + (e + 1) % 3])]);
			return a < b ? (a << 32) | b : (b << 32) | a;
		};
		for (int t = 0; t < tris; t++) {
			// Godot winds front faces clockwise.
			const Vector3 c = (p[ix[t * 3 + 2]] - p[ix[t * 3]]).cross(p[ix[t * 3 + 1]] - p[ix[t * 3]]);
			const float l = float(c.length());
			area[size_t(t)] = l * .5f;
			normal[size_t(t)] = l > 1e-10f ? c / l : Vector3();
			for (int e = 0; e < 3; e++) edges[edge(t, e)].push_back(t);
		}
		std::vector<int> face(static_cast<size_t>(tris), -1);
		std::vector<Frame> frames;
		std::vector<int> stack, group;
		for (int t0 = 0; t0 < tris; t0++) {
			if (face[size_t(t0)] >= 0 || area[size_t(t0)] <= 0.f) continue;
			const int id = int(frames.size());
			const Vector3 n = normal[size_t(t0)];
			const double level = n.dot(p[ix[t0 * 3]]);
			stack.assign(1, t0);
			group.clear();
			face[size_t(t0)] = id;
			while (!stack.empty()) {
				const int t = stack.back();
				stack.pop_back();
				group.push_back(t);
				for (int e = 0; e < 3; e++) for (int o : edges[edge(t, e)]) {
					if (face[size_t(o)] >= 0 || area[size_t(o)] <= 0.f || normal[size_t(o)].dot(n) < .9992) continue;
					bool flush = true;
					for (int k = 0; k < 3; k++) flush = flush && std::fabs(n.dot(p[ix[o * 3 + k]]) - level) < .004;
					if (!flush) continue;
					face[size_t(o)] = id;
					stack.push_back(o);
				}
			}
			Frame f;
			// Up the wall; for floors and ceilings, away along the ship.
			f.v = std::fabs(n.y) < .9 ? (Vector3(0, 1, 0) - n * n.y).normalized() : (Vector3(0, 0, -1) + n * n.z).normalized();
			f.u = f.v.cross(n);
			// Turn the frame to the direction most of the outline runs in.
			double cs = 0., sn = 0.;
			float whole = 0.f, round = 0.f;
			for (int t : group) {
				whole += area[size_t(t)];
				// A facet of something smooth is not a panel.
				for (int k = 0; sh && k < 3; k++) if (sh[ix[t * 3 + k]].dot(n) < .9995) { round += area[size_t(t)]; break; }
				for (int e = 0; e < 3; e++) {
					int same = 0;
					for (int o : edges[edge(t, e)]) same += face[size_t(o)] == id;
					if (same > 1) continue;
					const Vector3 d = p[ix[t * 3 + (e + 1) % 3]] - p[ix[t * 3 + e]];
					const double a = std::atan2(d.dot(f.v), d.dot(f.u)) * 4., l = d.length();
					cs += std::cos(a) * l;
					sn += std::sin(a) * l;
				}
			}
			const double turn = std::atan2(sn, cs) * .25;
			if (std::fabs(turn) > .012) {
				const Vector3 u = f.u * std::cos(turn) + f.v * std::sin(turn);
				f.v = f.v * std::cos(turn) - f.u * std::sin(turn);
				f.u = u;
			}
			float lo_u = 1e9f, hi_u = -1e9f, lo_v = 1e9f, hi_v = -1e9f;
			for (int t : group) for (int k = 0; k < 3; k++) {
				const Vector3 &q = p[ix[t * 3 + k]];
				const float a = float(q.dot(f.u)), b = float(q.dot(f.v));
				lo_u = std::min(lo_u, a); hi_u = std::max(hi_u, a);
				lo_v = std::min(lo_v, b); hi_v = std::max(hi_v, b);
			}
			f.cu = (lo_u + hi_u) * .5f; f.cv = (lo_v + hi_v) * .5f;
			f.hu = (hi_u - lo_u) * .5f; f.hv = (hi_v - lo_v) * .5f;
			f.good = std::min(f.hu, f.hv) * 2.f >= smallest && whole > .80f * 4.f * f.hu * f.hv && round < .1f * whole;
			frames.push_back(f);
		}

		// Give every face its own vertices, then write the frames.
		std::vector<int32_t> from(static_cast<size_t>(count));
		std::vector<int> owner(static_cast<size_t>(count), -2);
		for (int64_t i = 0; i < count; i++) from[size_t(i)] = int32_t(i);
		std::unordered_map<uint64_t, int> split;
		PackedInt32Array index = idx.duplicate();
		int32_t *iw = index.ptrw();
		for (int t = 0; t < tris; t++) for (int k = 0; k < 3; k++) {
			const int v = ix[t * 3 + k];
			const int id = face[size_t(t)] >= 0 && frames[size_t(face[size_t(t)])].good ? face[size_t(t)] : -1;
			if (owner[size_t(v)] == -2) owner[size_t(v)] = id;
			if (owner[size_t(v)] == id) continue;
			const uint64_t key = (uint64_t(uint32_t(v)) << 32) | uint32_t(id);
			auto it = split.find(key);
			if (it == split.end()) {
				it = split.emplace(key, int(from.size())).first;
				from.push_back(v);
				owner.push_back(id);
			}
			iw[t * 3 + k] = it->second;
		}
		PackedFloat32Array fitted;
		fitted.resize(int64_t(from.size()) * 4);
		float *fw = fitted.ptrw();
		for (size_t i = 0; i < from.size(); i++) {
			const int id = owner[i];
			if (id < 0) {
				fw[i * 4] = fw[i * 4 + 1] = fw[i * 4 + 2] = fw[i * 4 + 3] = 0.f;
				continue;
			}
			const Frame &f = frames[size_t(id)];
			const Vector3 &q = p[from[i]];
			fw[i * 4] = float(q.dot(f.u)) - f.cu;
			fw[i * 4 + 1] = float(q.dot(f.v)) - f.cv;
			fw[i * 4 + 2] = f.hu;
			fw[i * 4 + 3] = f.hv;
		}
		const Dictionary lods = levels(mesh->get_rid(), s, count);
		widen<PackedVector3Array>(arrays, Mesh::ARRAY_VERTEX, from);
		widen<PackedVector3Array>(arrays, Mesh::ARRAY_NORMAL, from);
		widen<PackedVector2Array>(arrays, Mesh::ARRAY_TEX_UV, from);
		widen<PackedVector2Array>(arrays, Mesh::ARRAY_TEX_UV2, from);
		widen<PackedColorArray>(arrays, Mesh::ARRAY_COLOR, from);
		widen_floats(arrays, Mesh::ARRAY_TANGENT, from, count);
		arrays[Mesh::ARRAY_CUSTOM0] = fitted;
		arrays[Mesh::ARRAY_INDEX] = index;
		const BitField<Mesh::ArrayFormat> format(uint64_t(Mesh::ARRAY_CUSTOM_RGBA_FLOAT) << Mesh::ARRAY_FORMAT_CUSTOM0_SHIFT);
		out->add_surface_from_arrays(Mesh::PRIMITIVE_TRIANGLES, arrays, TypedArray<Array>(), lods, format);
		out->surface_set_material(s, mesh->surface_get_material(s));
		Ref<ArrayMesh> named = mesh;
		if (named.is_valid()) out->surface_set_name(s, named->surface_get_name(s));
	}
	return out;
}

} // namespace rs
