#include "local_shadows.h"
#include "shaders.h"

#include <godot_cpp/classes/camera3d.hpp>
#include <godot_cpp/classes/omni_light3d.hpp>
#include <godot_cpp/classes/rd_sampler_state.hpp>
#include <godot_cpp/classes/rd_shader_source.hpp>
#include <godot_cpp/classes/rd_shader_spirv.hpp>
#include <godot_cpp/classes/rd_uniform.hpp>
#include <godot_cpp/classes/render_scene_buffers_rd.hpp>
#include <godot_cpp/classes/render_scene_data.hpp>
#include <godot_cpp/classes/rendering_server.hpp>
#include <godot_cpp/classes/scene_tree.hpp>
#include <godot_cpp/classes/spot_light3d.hpp>
#include <godot_cpp/classes/uniform_set_cache_rd.hpp>
#include <godot_cpp/classes/viewport.hpp>
#include <godot_cpp/classes/window.hpp>
#include <godot_cpp/core/math.hpp>
#include <godot_cpp/variant/callable_method_pointer.hpp>
#include <godot_cpp/variant/typed_array.hpp>
#include <godot_cpp/variant/utility_functions.hpp>
#include <algorithm>
#include <cmath>
#include <cstring>

using namespace godot;

namespace rs {

namespace {
constexpr int FRAME_BYTES = 192;
constexpr int LIGHT_BYTES = 64;

Ref<RDUniform> uniform(RenderingDevice::UniformType type, int binding, const RID &a, const RID &b = RID()) {
	Ref<RDUniform> u;
	u.instantiate();
	u->set_uniform_type(type);
	u->set_binding(binding);
	u->add_id(a);
	if (b.is_valid()) u->add_id(b);
	return u;
}

void put(float *&to, const Projection &m) {
	for (int c = 0; c < 4; c++) for (int r = 0; r < 4; r++) *to++ = float(m.columns[c][r]);
}

void release(const Array &owned) {
	RenderingDevice *rd = RenderingServer::get_singleton()->get_rendering_device();
	if (!rd) return;
	for (int i = 0; i < owned.size(); i++) {
		RID r = owned[i];
		if (r.is_valid()) rd->free_rid(r);
	}
}
} // namespace

// ------------------------------------------------------------------ effect
LocalShadowEffect::LocalShadowEffect() {
	set_effect_callback_type(EFFECT_CALLBACK_TYPE_POST_OPAQUE);
	set_access_resolved_color(true);
	set_access_resolved_depth(true);
	set_needs_normal_roughness(true);
}

void LocalShadowEffect::_bind_methods() {
	ClassDB::bind_method(D_METHOD("set_strength", "value"), &LocalShadowEffect::set_strength);
	ClassDB::bind_method(D_METHOD("get_strength"), &LocalShadowEffect::get_strength);
	ClassDB::bind_method(D_METHOD("set_reach", "metres"), &LocalShadowEffect::set_reach);
	ClassDB::bind_method(D_METHOD("get_reach"), &LocalShadowEffect::get_reach);
	ClassDB::bind_method(D_METHOD("set_ambient", "value"), &LocalShadowEffect::set_ambient);
	ClassDB::bind_method(D_METHOD("get_ambient"), &LocalShadowEffect::get_ambient);
	ClassDB::bind_method(D_METHOD("set_rays", "count"), &LocalShadowEffect::set_rays);
	ClassDB::bind_method(D_METHOD("get_rays"), &LocalShadowEffect::get_rays);
	ClassDB::bind_method(D_METHOD("set_steps", "count"), &LocalShadowEffect::set_steps);
	ClassDB::bind_method(D_METHOD("get_steps"), &LocalShadowEffect::get_steps);
	ClassDB::bind_method(D_METHOD("set_debug", "mode"), &LocalShadowEffect::set_debug);
	ClassDB::bind_method(D_METHOD("get_debug"), &LocalShadowEffect::get_debug);
	ClassDB::bind_method(D_METHOD("has_failed"), &LocalShadowEffect::has_failed);
	ClassDB::bind_method(D_METHOD("get_passes"), &LocalShadowEffect::get_passes);
	ADD_PROPERTY(PropertyInfo(Variant::FLOAT, "strength", PROPERTY_HINT_RANGE, "0,1,0.01"), "set_strength", "get_strength");
	ADD_PROPERTY(PropertyInfo(Variant::FLOAT, "reach", PROPERTY_HINT_RANGE, "0.1,4,0.05,suffix:m"), "set_reach", "get_reach");
	ADD_PROPERTY(PropertyInfo(Variant::FLOAT, "ambient", PROPERTY_HINT_RANGE, "0,1,0.01"), "set_ambient", "get_ambient");
	ADD_PROPERTY(PropertyInfo(Variant::INT, "rays", PROPERTY_HINT_RANGE, "1,6,1"), "set_rays", "get_rays");
	ADD_PROPERTY(PropertyInfo(Variant::INT, "steps", PROPERTY_HINT_RANGE, "4,48,1"), "set_steps", "get_steps");
	ADD_PROPERTY(PropertyInfo(Variant::INT, "debug", PROPERTY_HINT_ENUM, "Off,Visibility"), "set_debug", "get_debug");
}

void LocalShadowEffect::submit(const std::vector<Lamp> &list) {
	std::lock_guard<std::mutex> hold(gate);
	waiting = list;
}

LocalShadowEffect::Kernel LocalShadowEffect::kernel(const char *body, const char *title) {
	Kernel k;
	Ref<RDShaderSource> source;
	source.instantiate();
	source->set_stage_source(RenderingDevice::SHADER_STAGE_COMPUTE, String(rs_glsl::COMMON) + String(body));
	Ref<RDShaderSPIRV> spirv = rd->shader_compile_spirv_from_source(source);
	if (spirv.is_null()) return k;
	String error = spirv->get_stage_compile_error(RenderingDevice::SHADER_STAGE_COMPUTE);
	if (!error.is_empty()) {
		UtilityFunctions::push_error(String(title) + ": " + error);
		return k;
	}
	k.shader = rd->shader_create_from_spirv(spirv, title);
	if (k.shader.is_valid()) k.pipeline = rd->compute_pipeline_create(k.shader);
	return k;
}

bool LocalShadowEffect::boot() {
	rd = RenderingServer::get_singleton()->get_rendering_device();
	if (!rd) return false;
	trace = kernel(rs_glsl::TRACE, "RS local shadows trace");
	smooth = kernel(rs_glsl::SMOOTH, "RS local shadows smooth");
	apply = kernel(rs_glsl::APPLY, "RS local shadows apply");
	Ref<RDSamplerState> s;
	s.instantiate();
	nearest = rd->sampler_create(s);
	frame_buffer = rd->uniform_buffer_create(FRAME_BYTES);
	light_buffer = rd->storage_buffer_create(LIGHT_BYTES * MAX_LAMPS);
	return trace.pipeline.is_valid() && smooth.pipeline.is_valid() && apply.pipeline.is_valid() && nearest.is_valid() && frame_buffer.is_valid() && light_buffer.is_valid();
}

void LocalShadowEffect::run(const Kernel &k, const Array &uniforms, Vector2i size, const PackedByteArray &push) {
	RID set = UniformSetCacheRD::get_cache(k.shader, 0, uniforms);
	if (!set.is_valid()) return;
	int64_t list = rd->compute_list_begin();
	rd->compute_list_bind_compute_pipeline(list, k.pipeline);
	rd->compute_list_bind_uniform_set(list, set, 0);
	if (!push.is_empty()) rd->compute_list_set_push_constant(list, push, uint32_t(push.size()));
	rd->compute_list_dispatch(list, (size.x + 7) / 8, (size.y + 7) / 8, 1);
	rd->compute_list_end();
}

void LocalShadowEffect::_render_callback(int32_t type, RenderData *data) {
	if (failed || type != EFFECT_CALLBACK_TYPE_POST_OPAQUE || !data) return;
	{
		std::lock_guard<std::mutex> hold(gate);
		lamps = waiting;
	}
	if (lamps.empty() || strength <= 0.f) return;
	Ref<RenderSceneBuffersRD> b = data->get_render_scene_buffers();
	RenderSceneData *scene = data->get_render_scene_data();
	const StringName pass("forward_clustered"), normals("normal_roughness");
	if (b.is_null() || !scene || b->get_view_count() != 1 || !b->has_texture(pass, normals)) return;
	Vector2i full = b->get_internal_size();
	if (full.x < 16 || full.y < 16) return;
	if (!rd && !boot()) {
		failed = true;
		return;
	}
	const Vector2i half((full.x + 1) / 2, (full.y + 1) / 2);
	const StringName context("rs_local_shadows"), a("a"), c("b");
	if (b->has_texture(context, a) && b->get_texture_slice_size(context, a, 0) != half) b->clear_context(context);
	for (const StringName &name : { a, c }) {
		if (b->has_texture(context, name)) continue;
		b->create_texture(context, name, RenderingDevice::DATA_FORMAT_R8G8B8A8_UNORM, RenderingDevice::TEXTURE_USAGE_STORAGE_BIT | RenderingDevice::TEXTURE_USAGE_SAMPLING_BIT, RenderingDevice::TEXTURE_SAMPLES_1, half, 1, 1, true, false);
	}

	const Transform3D eye = scene->get_cam_transform();
	const Transform3D view = eye.affine_inverse();
	const Projection proj = scene->get_cam_projection();
	const int n = std::min<int>(int(lamps.size()), MAX_LAMPS);
	const int frame = int(passes % 64);
	static const int PICK[4][2] = { { 0, 0 }, { 1, 1 }, { 1, 0 }, { 0, 1 } };

	PackedByteArray head;
	head.resize(FRAME_BYTES);
	float *f = reinterpret_cast<float *>(head.ptrw());
	put(f, proj);
	put(f, proj.inverse());
	const float cfg[8] = { float(full.x), float(full.y), 1.f / full.x, 1.f / full.y, strength, reach, ambient, float(frame) };
	std::memcpy(f, cfg, sizeof(cfg));
	const int32_t ints[8] = { n, rays, steps, debug, PICK[frame & 3][0], PICK[frame & 3][1], 0, 0 };
	std::memcpy(f + 8, ints, sizeof(ints));
	rd->buffer_update(frame_buffer, 0, FRAME_BYTES, head);

	PackedByteArray body;
	body.resize(n * LIGHT_BYTES);
	float *l = reinterpret_cast<float *>(body.ptrw());
	for (int i = 0; i < n; i++) {
		const Lamp &m = lamps[i];
		const Vector3 at = view.xform(m.at);
		const Vector3 aim = view.basis.xform(m.aim).normalized();
		const float row[16] = { float(at.x), float(at.y), float(at.z), 1.f / std::max(m.range, .01f),
			float(m.colour.x), float(m.colour.y), float(m.colour.z), m.decay,
			float(aim.x), float(aim.y), float(aim.z), m.cone,
			m.cone_decay, m.bulb, m.fade, m.mapped ? 1.f : 0.f };
		std::memcpy(l + i * 16, row, sizeof(row));
	}
	rd->buffer_update(light_buffer, 0, uint32_t(body.size()), body);

	const RID depth = b->get_depth_layer(0);
	const RID normal = b->get_texture_slice(pass, normals, 0, 0, 1, 1);
	const RID ta = b->get_texture_slice(context, a, 0, 0, 1, 1);
	const RID tb = b->get_texture_slice(context, c, 0, 0, 1, 1);
	auto inputs = [&]() {
		TypedArray<Ref<RDUniform>> u;
		u.push_back(uniform(RenderingDevice::UNIFORM_TYPE_UNIFORM_BUFFER, 0, frame_buffer));
		u.push_back(uniform(RenderingDevice::UNIFORM_TYPE_SAMPLER_WITH_TEXTURE, 1, nearest, depth));
		u.push_back(uniform(RenderingDevice::UNIFORM_TYPE_SAMPLER_WITH_TEXTURE, 2, nearest, normal));
		return u;
	};
	rd->draw_command_begin_label("RS local shadows", Color(1, .8, .3));
	Array u = inputs();
	u.push_back(uniform(RenderingDevice::UNIFORM_TYPE_STORAGE_BUFFER, 3, light_buffer));
	u.push_back(uniform(RenderingDevice::UNIFORM_TYPE_IMAGE, 4, ta));
	run(trace, u, half, PackedByteArray());
	for (int pass_ = 0; pass_ < 2; pass_++) {
		u = inputs();
		u.push_back(uniform(RenderingDevice::UNIFORM_TYPE_SAMPLER_WITH_TEXTURE, 3, nearest, pass_ ? tb : ta));
		u.push_back(uniform(RenderingDevice::UNIFORM_TYPE_IMAGE, 4, pass_ ? ta : tb));
		PackedByteArray push;
		push.resize(16);
		const int32_t way[4] = { pass_ ? 0 : 1, pass_ ? 1 : 0, 0, 0 };
		std::memcpy(push.ptrw(), way, sizeof(way));
		run(smooth, u, half, push);
	}
	u = inputs();
	u.push_back(uniform(RenderingDevice::UNIFORM_TYPE_SAMPLER_WITH_TEXTURE, 3, nearest, ta));
	u.push_back(uniform(RenderingDevice::UNIFORM_TYPE_IMAGE, 4, b->get_color_layer(0)));
	run(apply, u, full, PackedByteArray());
	rd->draw_command_end_label();
	passes++;
}

void LocalShadowEffect::_notification(int what) {
	if (what != NOTIFICATION_PREDELETE || !rd) return;
	Array owned;
	for (const RID &r : { trace.pipeline, smooth.pipeline, apply.pipeline, trace.shader, smooth.shader, apply.shader, nearest, frame_buffer, light_buffer }) owned.push_back(r);
	RenderingServer *server = RenderingServer::get_singleton();
	if (server) server->call_on_render_thread(callable_mp_static(&release).bind(owned));
	rd = nullptr;
}

// ------------------------------------------------------------------ rig
void LocalShadowRig::_bind_methods() {
	ClassDB::bind_method(D_METHOD("set_effect", "effect"), &LocalShadowRig::set_effect);
	ClassDB::bind_method(D_METHOD("get_effect"), &LocalShadowRig::get_effect);
	ClassDB::bind_method(D_METHOD("set_budget", "lamps"), &LocalShadowRig::set_budget);
	ClassDB::bind_method(D_METHOD("get_budget"), &LocalShadowRig::get_budget);
	ClassDB::bind_method(D_METHOD("set_layers", "mask"), &LocalShadowRig::set_layers);
	ClassDB::bind_method(D_METHOD("get_layers"), &LocalShadowRig::get_layers);
	ClassDB::bind_method(D_METHOD("get_watched_count"), &LocalShadowRig::get_watched_count);
	ClassDB::bind_method(D_METHOD("get_active_count"), &LocalShadowRig::get_active_count);
	ClassDB::bind_method(D_METHOD("node_added", "node"), &LocalShadowRig::node_added);
	ADD_PROPERTY(PropertyInfo(Variant::OBJECT, "effect", PROPERTY_HINT_RESOURCE_TYPE, "LocalShadowEffect"), "set_effect", "get_effect");
	ADD_PROPERTY(PropertyInfo(Variant::INT, "budget", PROPERTY_HINT_RANGE, "1,26,1"), "set_budget", "get_budget");
	ADD_PROPERTY(PropertyInfo(Variant::INT, "layers", PROPERTY_HINT_LAYERS_3D_RENDER), "set_layers", "get_layers");
}

void LocalShadowRig::_enter_tree() {
	watched.clear();
	collect(get_tree()->get_root());
	Callable c(this, "node_added");
	if (!get_tree()->is_connected("node_added", c)) get_tree()->connect("node_added", c);
}

void LocalShadowRig::_exit_tree() {
	Callable c(this, "node_added");
	if (get_tree() && get_tree()->is_connected("node_added", c)) get_tree()->disconnect("node_added", c);
	watched.clear();
	held.clear();
	if (effect.is_valid()) effect->submit({});
}

void LocalShadowRig::node_added(Node *n) {
	const bool spot = Object::cast_to<SpotLight3D>(n) != nullptr;
	if (!spot && !Object::cast_to<OmniLight3D>(n)) return;
	const uint64_t id = n->get_instance_id();
	for (const Watched &w : watched) if (w.id == id) return;
	watched.push_back({ id, spot });
}

void LocalShadowRig::collect(Node *n) {
	if (!n) return;
	node_added(n);
	for (int i = 0; i < n->get_child_count(true); i++) collect(n->get_child(i, true));
}

bool LocalShadowRig::read(Light3D *l, bool spot, const Vector3 &eye, Lamp &out) {
	const float energy = l->get_param(Light3D::PARAM_ENERGY);
	if (energy <= 0.002f || l->is_negative()) return false;
	const Transform3D t = l->get_global_transform();
	out.at = t.origin;
	out.aim = -t.basis.get_column(2);
	out.range = l->get_param(Light3D::PARAM_RANGE);
	float fade = 1.f;
	if (l->is_distance_fade_enabled()) {
		const float d = float(eye.distance_to(t.origin)) - l->get_distance_fade_begin();
		if (d > 0.f) fade = std::max(0.f, 1.f - d / std::max(.01f, float(l->get_distance_fade_length())));
	}
	if (fade <= 0.f) return false;
	const Color c = l->get_color().srgb_to_linear();
	out.colour = Vector3(c.r, c.g, c.b) * energy * fade;
	out.decay = l->get_param(Light3D::PARAM_ATTENUATION);
	out.bulb = l->get_param(Light3D::PARAM_SIZE);
	out.mapped = l->has_shadow() && l->get_param(Light3D::PARAM_SHADOW_OPACITY) > .5f;
	if (spot) {
		out.cone = std::cos(Math::deg_to_rad(l->get_param(Light3D::PARAM_SPOT_ANGLE)));
		out.cone_decay = l->get_param(Light3D::PARAM_SPOT_ATTENUATION);
	}
	return true;
}

void LocalShadowRig::choose(const Vector3 &eye, const Vector3 &focus) {
	struct Pick { uint64_t id; bool spot; float score; };
	std::vector<Pick> picks;
	for (size_t i = 0; i < watched.size();) {
		Light3D *l = Object::cast_to<Light3D>(ObjectDB::get_instance(watched[i].id));
		if (!l) {
			watched[i] = watched.back();
			watched.pop_back();
			continue;
		}
		const Watched w = watched[i++];
		if (!l->is_inside_tree() || !l->is_visible_in_tree() || !(int64_t(l->get_cull_mask()) & layers)) continue;
		Lamp m;
		if (!read(l, w.spot, eye, m)) continue;
		// How strongly it lights the ground a few steps ahead of the camera.
		const float d = std::max(0.f, float(focus.distance_to(m.at)) - 5.f);
		if (d >= m.range) continue;
		float x = d / m.range;
		x *= x;
		x = 1.f - x * x;
		float score = float(m.colour.x * .3 + m.colour.y * .55 + m.colour.z * .15) * x * x * std::pow(std::max(d, 1.f), -m.decay);
		if (w.spot) {
			const Vector3 to = (focus - m.at).normalized();
			if (d > 1.f && to.dot(m.aim) < m.cone - .35f) continue;
		}
		if (score > .004f) picks.push_back({ w.id, w.spot, score });
	}
	const size_t keep = std::min<size_t>(picks.size(), size_t(budget));
	std::partial_sort(picks.begin(), picks.begin() + keep, picks.end(), [](const Pick &p, const Pick &q) { return p.score > q.score; });
	for (Held &h : held) h.wanted = false;
	for (size_t i = 0; i < keep; i++) {
		bool known = false;
		for (Held &h : held) if (h.id == picks[i].id) {
			h.wanted = known = true;
			h.score = picks[i].score;
		}
		if (!known && held.size() < size_t(LocalShadowEffect::MAX_LAMPS)) held.push_back({ picks[i].id, picks[i].spot, 0.f, picks[i].score, true });
	}
}

void LocalShadowRig::_process(double delta) {
	if (effect.is_null()) return;
	Viewport *v = get_viewport();
	Camera3D *cam = v ? v->get_camera_3d() : nullptr;
	if (!cam) {
		effect->submit({});
		return;
	}
	const Transform3D t = cam->get_global_transform();
	const Vector3 focus = t.origin - t.basis.get_column(2).normalized() * 4.;
	const bool cut = focus.distance_to(last_focus) > 9.;
	if (cut || tick++ % 6 == 0 || focus.distance_to(last_focus) > 1.5) {
		choose(t.origin, focus);
		last_focus = focus;
	}
	const float step = float(std::min(delta, .1)) * 3.5f;
	std::vector<Lamp> list;
	for (size_t i = 0; i < held.size();) {
		Held &h = held[i];
		Light3D *l = Object::cast_to<Light3D>(ObjectDB::get_instance(h.id));
		Lamp m;
		const bool live = l && l->is_inside_tree() && l->is_visible_in_tree() && read(l, h.spot, t.origin, m);
		const float goal = h.wanted && live ? 1.f : 0.f;
		h.fade = cut ? goal : (h.fade < goal ? std::min(goal, h.fade + step) : std::max(goal, h.fade - step));
		if (!live || (h.fade <= 0.f && !h.wanted)) {
			held[i] = held.back();
			held.pop_back();
			continue;
		}
		m.fade = h.fade;
		list.push_back(m);
		i++;
	}
	effect->submit(list);
}

} // namespace rs
