shader_type canvas_item;
render_mode unshaded;

// Grain fixe sur la planche uniquement. Le JPEG original reste intact.
void fragment() {
	vec2 pixel = floor(UV / TEXTURE_PIXEL_SIZE);
	float grain = fract(52.982 * fract(dot(pixel, vec2(0.06711, 0.005838)))) - 0.5;
	vec2 d = UV - 0.5;
	vec3 papier = vec3(1.0, 0.974, 0.905);
	vec3 noir = vec3(0.034, 0.027, 0.025);
	vec3 couleur = mix(noir, papier, COLOR.rgb);
	COLOR.rgb = couleur * (1.0 - 0.40 * dot(d, d)) + grain * 0.047;
}
