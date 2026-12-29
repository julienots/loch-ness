shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap, specular_disabled;
#include "res://shaders/immersion.gdshaderinc"
uniform sampler2D atlas : source_color, filter_linear_mipmap;
uniform float souplesse = 0.10;
global uniform vec2 vent_scene;
varying vec3 monde;

void vertex() {
	monde = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float p = dot(monde.xz, vec2(0.13, 0.17));
	float s = sin(temps_eau * 1.3 + p) * 0.6 + sin(temps_eau * 3.1 + p * 2.7 + VERTEX.x) * 0.3;
	vec3 d = vec3(vent_scene.x, 0.0, vent_scene.y) * s * souplesse * smoothstep(0.0, 6.0, VERTEX.y + 1.0);
	VERTEX += (inverse(MODEL_MATRIX) * vec4(d, 0.0)).xyz;
}

void fragment() {
	vec4 t = texture(atlas, UV);
	vec3 c = t.rgb * COLOR.rgb;
	vec3 lueur = vec3(0.0);
	immerger(monde, CAMERA_POSITION_WORLD, c, lueur);
	ALBEDO = c;
	EMISSION = lueur;
	BACKLIGHT = c * 0.5;
	ALPHA = t.a;
	ALPHA_SCISSOR_THRESHOLD = 0.42;
	ROUGHNESS = 1.0;
	if (!FRONT_FACING) { NORMAL = -NORMAL; }
}
