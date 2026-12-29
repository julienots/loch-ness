shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
#include "res://shaders/immersion.gdshaderinc"
uniform sampler2D galets : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D galets_n : hint_normal, repeat_enable, filter_linear_mipmap;
uniform sampler2D roche : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D roche_n : hint_normal, repeat_enable, filter_linear_mipmap;
uniform sampler2D lande : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D limon : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D motifs : repeat_enable, filter_linear_mipmap;
varying vec3 monde;
varying vec3 nm;

void vertex() {
	monde = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	nm = NORMAL;
}

void fragment() {
	vec2 u = monde.xz;
	float large = texture(motifs, u * 0.011).g;
	float fin = texture(motifs, u * 0.071).g;
	float y = monde.y + (fin - 0.5) * 1.6;
	vec3 g = texture(galets, u * 0.36).rgb * (0.7 + 0.6 * large);
	// Projection de la roche selon la face dominante : pas d'étirement.
	vec2 ur = abs(nm.x) > abs(nm.z) ? monde.zy : monde.xy;
	ur = mix(u, ur, step(nm.y, 0.72));
	vec3 r = mix(texture(roche, ur * 0.13).rgb, texture(roche, ur * 0.031).rgb, 0.4) * 1.25;
	vec3 h = texture(lande, u * 0.16).rgb * mix(0.72, 1.3, texture(lande, u * 0.023).g * 2.6);
	vec3 s = texture(limon, u * 0.10).rgb * (0.65 + 0.8 * large);
	float w_h = smoothstep(2.0, 3.3, y) ;
	float w_s = smoothstep(-3.0, -7.5, y);
	float w_r = clamp(COLOR.r * 1.25 + smoothstep(0.80, 0.62, nm.y) + (fin - 0.5) * 0.5 - 0.10, 0.0, 1.0);
	w_r *= mix(1.0, 0.72, w_h * smoothstep(0.75, 0.92, nm.y));
	vec3 c = mix(mix(g, h, w_h), s, w_s);
	c = mix(c, r, w_r);
	// Banquette de la route : bitume mouillé.
	c = mix(c, vec3(0.070, 0.074, 0.078) * (0.8 + fin * 0.5), COLOR.g);
	// Liseré mouillé et algues juste au-dessus et sous l'eau.
	float mouille = smoothstep(0.75, 0.05, monde.y + (fin - 0.5) * 0.5);
	c *= mix(1.0, 0.52, mouille);
	c = mix(c, c * vec3(0.75, 1.0, 0.42) + vec3(0.0, 0.006, 0.0), smoothstep(0.15, -1.0, monde.y) * smoothstep(-9.0, -2.0, monde.y) * w_r * 0.8);
	vec3 lueur = vec3(0.0);
	float ca = caustiques(motifs, monde, nm.y);
	immerger(monde, CAMERA_POSITION_WORLD, c, lueur);
	ALBEDO = c;
	EMISSION = lueur + c * vec3(1.0, 0.95, 0.62) * ca * 2.6;
	vec3 n = mix(texture(galets_n, u * 0.36).rgb, texture(roche_n, ur * 0.13).rgb, max(w_r, w_s));
	NORMAL_MAP = n;
	NORMAL_MAP_DEPTH = mix(0.9, 0.35, max(w_h * (1.0 - w_r), w_s * (1.0 - w_r)));
	ROUGHNESS = mix(mix(0.92, 0.42, mouille * step(-0.2, monde.y)), 0.35, COLOR.g);
	SPECULAR = 0.4;
}
