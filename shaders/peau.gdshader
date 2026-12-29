shader_type spatial;
#include "res://shaders/immersion.gdshaderinc"
uniform sampler2D couleur : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D relief : hint_normal, filter_linear_mipmap;
uniform sampler2D motifs : repeat_enable, filter_linear_mipmap;
uniform float humide = 1.0;
varying vec3 monde;
varying vec3 nm;

void vertex() {
	monde = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	nm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec3 c = texture(couleur, UV).rgb * 1.15;
	vec3 lueur = vec3(0.0);
	float hors = smoothstep(-0.05, 0.12, monde.y);
	float ca = caustiques(motifs, monde, nm.y);
	immerger(monde, CAMERA_POSITION_WORLD, c, lueur);
	ALBEDO = c;
	NORMAL_MAP = texture(relief, UV).rgb;
	NORMAL_MAP_DEPTH = 0.9;
	float bord = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.6);
	// Liseré : la silhouette reste lisible dans la tourbe, même sur écran sombre.
	float haut = 0.35 + 0.65 * max(nm.y, 0.0);
	vec3 rim_eau = vec3(0.20, 0.235, 0.135) * camera_sous_eau * (0.35 + 0.65 * exp(monde.y * 0.05));
	vec3 rim_air = vec3(0.16, 0.20, 0.23) * hors * (1.0 - camera_sous_eau);
	EMISSION = lueur + (rim_eau + rim_air) * bord * haut + c * vec3(1.0, 0.95, 0.6) * ca * 3.2;
	// Filets d'eau qui descendent le long du cou après l'émersion.
	float filet = texture(motifs, vec2(UV.x * 5.0, UV.y * 5.0 + temps_eau * 0.12)).r;
	ROUGHNESS = mix(0.55, mix(0.36, 0.13, filet * humide), hors);
	SPECULAR = 0.5;
}
