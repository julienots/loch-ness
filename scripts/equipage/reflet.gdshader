shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled;

uniform float lumiere = 0.0;

void fragment() {
	vec2 p = (UV - vec2(0.5)) * 2.0;
	float r2 = dot(p, p);
	float centre = exp(-24.0 * r2);
	float halo = exp(-4.0 * r2);
	float face = smoothstep(0.74, 0.96, dot(NORMAL, VIEW));
	ALBEDO = vec3(1.0, 0.95, 0.84);
	ALPHA = (centre + halo * 0.36) * face * lumiere;
}
