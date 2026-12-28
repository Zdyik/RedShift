#include "face_fitter.h"
#include "local_shadows.h"
#include <gdextension_interface.h>
#include <godot_cpp/core/class_db.hpp>
#include <godot_cpp/core/defs.hpp>
#include <godot_cpp/godot.hpp>

using namespace godot;

static void start(ModuleInitializationLevel level) {
	if (level != MODULE_INITIALIZATION_LEVEL_SCENE) return;
	GDREGISTER_CLASS(rs::LocalShadowEffect);
	GDREGISTER_CLASS(rs::LocalShadowRig);
	GDREGISTER_CLASS(rs::FaceFitter);
}
static void stop(ModuleInitializationLevel) {}

extern "C" GDExtensionBool GDE_EXPORT redshift_surface_init(GDExtensionInterfaceGetProcAddress get, GDExtensionClassLibraryPtr library, GDExtensionInitialization *init) {
	GDExtensionBinding::InitObject object(get, library, init);
	object.register_initializer(start);
	object.register_terminator(stop);
	object.set_minimum_library_initialization_level(MODULE_INITIALIZATION_LEVEL_SCENE);
	return object.init();
}
