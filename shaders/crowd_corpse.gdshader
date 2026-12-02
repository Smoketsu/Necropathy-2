// Crowd corpse: crowd_model.gdshaderinc with the dithered fade (INSTANCE_CUSTOM.z = opacity),
// for the falling, sinking corpses of model enemies (WorldModels). Opaque (discard, no blending,
// no sorting). Reads no screen.
shader_type spatial;
#define CORPSE
#include "res://shaders/crowd_model.gdshaderinc"
