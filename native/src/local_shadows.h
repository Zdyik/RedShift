#pragma once
#include <godot_cpp/classes/compositor_effect.hpp>
#include <godot_cpp/classes/light3d.hpp>
#include <godot_cpp/classes/node.hpp>
#include <godot_cpp/classes/render_data.hpp>
#include <godot_cpp/classes/rendering_device.hpp>
#include <godot_cpp/variant/packed_float32_array.hpp>
#include <mutex>
#include <vector>

namespace rs {

/// One lamp as the tracer sees it. World space; the render thread moves it into view.
struct Lamp {
	godot::Vector3 at;
	godot::Vector3 aim;
	godot::Vector3 colour;
	float range = 1.f;
	float decay = 1.f;
	float cone = -2.f;            // cosine of the half angle, -2 for an omni
	float cone_decay = 1.f;
	float bulb = .05f;
	float fade = 0.f;
	bool mapped = false;          // the engine already draws a shadow map for it
};

/// Screen-space contact shadows for local lights. Godot 4.8 has them for the sun only.
///
/// Runs after the opaque pass. It works out how much each nearby lamp adds to a pixel, walks the depth
/// buffer toward the strongest few, and removes the share that turns out to be blocked. Half resolution,
/// dithered per frame for the TAA to resolve.
class LocalShadowEffect : public godot::CompositorEffect {
	GDCLASS(LocalShadowEffect, godot::CompositorEffect)

	std::mutex gate;
	std::vector<Lamp> waiting;    // written by the rig
	std::vector<Lamp> lamps;      // read by the render thread
	godot::RenderingDevice *rd = nullptr;
	struct Kernel { godot::RID shader, pipeline; } trace, smooth, apply;
	godot::RID nearest, frame_buffer, light_buffer;
	bool failed = false;
	float strength = .95f;
	float reach = 2.1f;
	float ambient = .045f;
	int rays = 3;
	int steps = 18;
	int debug = 0;
	uint64_t passes = 0;

	bool boot();
	Kernel kernel(const char *body, const char *title);
	void run(const Kernel &k, const godot::Array &uniforms, godot::Vector2i size, const godot::PackedByteArray &push);

protected:
	static void _bind_methods();
	void _notification(int what);

public:
	static constexpr int MAX_LAMPS = 32;
	LocalShadowEffect();
	void submit(const std::vector<Lamp> &list);
	virtual void _render_callback(int32_t type, godot::RenderData *data) override;

	void set_strength(float v) { strength = v; }
	float get_strength() const { return strength; }
	void set_reach(float v) { reach = v; }
	float get_reach() const { return reach; }
	void set_ambient(float v) { ambient = v; }
	float get_ambient() const { return ambient; }
	void set_rays(int v) { rays = godot::CLAMP(v, 1, 6); }
	int get_rays() const { return rays; }
	void set_steps(int v) { steps = godot::CLAMP(v, 4, 48); }
	int get_steps() const { return steps; }
	void set_debug(int v) { debug = v; }
	int get_debug() const { return debug; }
	bool has_failed() const { return failed; }
	/// Frames traced so far, for tests.
	int64_t get_passes() const { return int64_t(passes); }
};

/// Keeps track of every omni and spot light in the tree and hands the effect the ones that matter where
/// the camera stands. Lamps ease in and out of the list, so a shadow never appears from one frame to the next.
class LocalShadowRig : public godot::Node {
	GDCLASS(LocalShadowRig, godot::Node)

	struct Watched { uint64_t id; bool spot; };
	struct Held { uint64_t id; bool spot; float fade; float score; bool wanted; };
	std::vector<Watched> watched;
	std::vector<Held> held;
	godot::Ref<LocalShadowEffect> effect;
	int budget = 20;
	int64_t layers = 1;
	int tick = 0;
	godot::Vector3 last_focus = godot::Vector3(1e9, 0, 0);

	void collect(godot::Node *n);
	void choose(const godot::Vector3 &eye, const godot::Vector3 &focus);
	static bool read(godot::Light3D *l, bool spot, const godot::Vector3 &eye, Lamp &out);

protected:
	static void _bind_methods();

public:
	virtual void _enter_tree() override;
	virtual void _exit_tree() override;
	virtual void _process(double delta) override;
	void node_added(godot::Node *n);

	void set_effect(const godot::Ref<LocalShadowEffect> &e) { effect = e; }
	godot::Ref<LocalShadowEffect> get_effect() const { return effect; }
	void set_budget(int v) { budget = godot::CLAMP(v, 1, LocalShadowEffect::MAX_LAMPS - 6); }
	int get_budget() const { return budget; }
	/// Render layers of whatever the camera is surrounded by. A lamp that cannot light them is ignored.
	void set_layers(int64_t v) { layers = v; last_focus = godot::Vector3(1e9, 0, 0); }
	int64_t get_layers() const { return layers; }
	int get_watched_count() const { return int(watched.size()); }
	int get_active_count() const { return int(held.size()); }
};

} // namespace rs
