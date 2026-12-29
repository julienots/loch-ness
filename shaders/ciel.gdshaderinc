// Ciel d'aube partagé par le fond et par les reflets du loch.
uniform vec3 ciel_zenith = vec3(0.055, 0.105, 0.165);
uniform vec3 ciel_horizon = vec3(0.215, 0.290, 0.325);
uniform vec3 ciel_lueur = vec3(0.90, 0.43, 0.17);
uniform vec3 soleil_vers = vec3(0.93, 0.10, -0.34);

vec3 couleur_ciel(vec3 d) {
	float h = clamp(d.y, 0.0, 1.0);
	vec3 c = mix(ciel_horizon, ciel_zenith, pow(h, 0.52));
	vec2 dh = normalize(d.xz + vec2(1e-5));
	float az = max(dot(dh, normalize(soleil_vers.xz)), 0.0);
	float bande = exp(-h * 7.5) * pow(az, 7.0);
	float halo = pow(max(dot(d, normalize(soleil_vers)), 0.0), 22.0);
	return c + ciel_lueur * (bande * 0.62 + halo * 0.30);
}
