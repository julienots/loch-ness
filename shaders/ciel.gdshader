shader_type sky;
#include "res://shaders/ciel.gdshaderinc"
uniform sampler2D motifs : repeat_enable, filter_linear_mipmap;

void sky() {
	vec3 d = EYEDIR;
	vec3 c = couleur_ciel(d);
	if (d.y > 0.005) {
		// Nappe de stratus étirée par le vent, éclairée par dessous à l'est.
		vec2 u = d.xz / (d.y + 0.16) * 0.055;
		float n = texture(motifs, u + vec2(TIME * 0.0006, 0.0)).g * 0.62 + texture(motifs, u * vec2(2.7, 3.4) + 0.3).g * 0.38;
		float nuage = smoothstep(0.43, 0.66, n) * smoothstep(0.005, 0.16, d.y);
		float az = max(dot(normalize(d.xz), normalize(soleil_vers.xz)), 0.0);
		vec3 cn = mix(ciel_zenith * 0.72 + ciel_horizon * 0.10, ciel_lueur * 0.62 + ciel_horizon * 0.18, pow(az, 3.0) * exp(-d.y * 3.4));
		c = mix(c, cn, nuage * 0.62);
	}
	COLOR = c;
}
