// Ce que l'eau tourbeuse retire à une surface immergée.
global uniform float camera_sous_eau;
global uniform float temps_eau;
global uniform vec4 eau_tourbe : source_color;

// Assombrit avec la profondeur et, vu depuis l'air, noie dans la tourbe.
void immerger(vec3 monde, vec3 camera, inout vec3 albedo, inout vec3 lueur) {
	float p = max(-monde.y, 0.0);
	albedo *= exp(-vec3(0.050, 0.055, 0.085) * p);
	vec3 v = normalize(camera - monde);
	float trajet = p / max(abs(v.y), 0.22);
	float noye = (1.0 - exp(-trajet * 0.42)) * (1.0 - camera_sous_eau);
	albedo *= 1.0 - noye;
	lueur = mix(lueur, eau_tourbe.rgb * 0.55, noye);
}

float caustiques(sampler2D motifs, vec3 monde, float n_y) {
	float p = -monde.y;
	float f = smoothstep(0.15, 1.2, p) * exp(-p * 0.17) * max(n_y, 0.0);
	vec2 u = monde.xz * 0.085;
	float a = texture(motifs, u + vec2(temps_eau * 0.021, temps_eau * 0.013)).b;
	float b = texture(motifs, u * 1.27 - vec2(temps_eau * 0.017, -temps_eau * 0.019)).b;
	return min(a, b) * f;
}
