shader_type spatial;
// Objets peints par sommets, avec usure et immersion.
#include "res://shaders/immersion.gdshaderinc"
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform sampler2D motifs : repeat_enable, filter_linear_mipmap;
uniform float gain = 8.5;
uniform float rugosite = 0.62;
uniform float echelle = 0.55;
uniform float force_grain = 0.55;
varying vec3 monde;
varying vec3 loc;
varying vec3 nm;
varying vec3 nl;

void vertex() {
	monde = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	nm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	loc = VERTEX;
	nl = NORMAL;
}

void fragment() {
	vec3 a = abs(nl);
	vec2 u = a.y > a.x && a.y > a.z ? loc.xz : (a.x > a.z ? loc.zy : loc.xy);
	vec3 g = texture(grain, u * echelle).rgb;
	float l = dot(g, vec3(0.333)) * gain;
	vec3 c = COLOR.rgb * mix(1.0, l, force_grain);
	float mouille = smoothstep(0.35, -0.05, monde.y);
	c *= mix(1.0, 0.6, mouille);
	vec3 lueur = vec3(0.0);
	float ca = caustiques(motifs, monde, nm.y);
	immerger(monde, CAMERA_POSITION_WORLD, c, lueur);
	ALBEDO = c;
	EMISSION = lueur + c * vec3(1.0, 0.95, 0.62) * ca * 2.2;
	ROUGHNESS = mix(rugosite, 0.3, mouille * step(-0.1, monde.y));
	SPECULAR = 0.4;
}
