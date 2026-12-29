shader_type spatial;
render_mode unshaded, cull_disabled;
#include "res://shaders/ciel.gdshaderinc"
#include "res://shaders/immersion.gdshaderinc"
// Crêtes lointaines noyées dans la brume. COLOR.r = distance (0 proche).
uniform sampler2D motifs : repeat_enable, filter_linear_mipmap;
uniform float brume = 0.0093;
global uniform vec4 brume_eau : source_color;
varying vec3 monde;

void vertex() {
	monde = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 d = normalize(monde - CAMERA_POSITION_WORLD);
	vec3 fond = couleur_ciel(vec3(d.x, max(d.y, 0.012), d.z));
	vec3 mont = mix(vec3(0.030, 0.045, 0.042), vec3(0.085, 0.125, 0.155), COLOR.r);
	mont *= 0.8 + 0.5 * texture(motifs, monde.xy * 0.006 + monde.zx * 0.004).g;
	float bas = exp(-max(monde.y, 0.0) / mix(24.0, 70.0, COLOR.r));
	float nappe = texture(motifs, vec2(atan(d.z, d.x) * 0.9 + temps_eau * 0.0011, 0.3 + COLOR.r * 0.3)).g;
	float voile = clamp(mix(0.40, 0.72, COLOR.r) + bas * (0.35 + nappe * 0.5), 0.0, 0.985);
	ALBEDO = mix(mont, fond * 0.94, voile);
	if (camera_sous_eau > 0.5) { ALBEDO = brume_eau.rgb; }
	FOG = vec4(0.0);
}
