shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
#include "res://shaders/ciel.gdshaderinc"
#include "res://shaders/immersion.gdshaderinc"

uniform vec4 ondes[5];
uniform sampler2D rides : repeat_enable, filter_linear_mipmap;
uniform sampler2D motifs : repeat_enable, filter_linear_mipmap;
uniform sampler2D relief : filter_linear, repeat_disable;
uniform float relief_taille = 514.0;
// Remous autour de Nessie : R hauteur, G écume.
uniform sampler2D remous : filter_linear, repeat_disable;
uniform vec3 remous_centre;
uniform float remous_taille = 96.0;
// Coques : l'eau ne rentre pas dans la barque.
uniform mat4 coque_inverse;
uniform vec2 coque_demi = vec2(0.80, 2.42);
uniform vec4 lampes[4];
uniform vec3 lampes_couleur[4];
uniform float clapot = 0.35;
uniform float brume = 0.0093;
global uniform vec2 vent_scene;
global uniform vec4 brume_eau : source_color;
global uniform float densite_eau;

varying vec3 monde;
varying vec2 pente;

vec2 uv_remous(vec2 p) { return (p - remous_centre.xz) / remous_taille + 0.5; }

float dans_remous(vec2 u) {
	vec2 e = smoothstep(vec2(0.0), vec2(0.06), u) * smoothstep(vec2(0.0), vec2(0.06), 1.0 - u);
	return e.x * e.y;
}

void vertex() {
	monde = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float h = 0.0;
	pente = vec2(0.0);
	float dist = distance(monde.xz, CAMERA_POSITION_WORLD.xz);
	for (int i = 0; i < 5; i++) {
		float lisse = 1.0 - smoothstep(60.0, 60.0 + 260.0 / (1.0 + float(i)), dist);
		float a = dot(ondes[i].xy, monde.xz) - ondes[i].z;
		h += sin(a) * ondes[i].w * lisse;
		pente += ondes[i].xy * cos(a) * ondes[i].w * lisse;
	}
	vec2 u = uv_remous(monde.xz);
	h += textureLod(remous, u, 0.0).r * dans_remous(u);
	VERTEX.y += h;
	monde.y += h;
}

void fragment() {
	vec3 local = (coque_inverse * vec4(monde, 1.0)).xyz;
	vec2 q = abs(local.xz) / coque_demi;
	// Plan de la barque : large au milieu, pointu à l'avant (-Z).
	float avant = clamp((-local.z / coque_demi.y - 0.16) / 0.84, 0.0, 1.0);
	float arriere = clamp((local.z / coque_demi.y - 0.16) / 0.84, 0.0, 1.0);
	float bord = (1.0 - pow(avant, 2.5)) * (1.0 - 0.26 * arriere * arriere) * 0.93;
	if (q.x < bord && q.y < 0.985 && abs(local.y) < 0.75) {
		discard;
	}

	vec3 vers_cam = CAMERA_POSITION_WORLD - monde;
	float dist = length(vers_cam);
	vec3 V = vers_cam / dist;

	// Deux échelles de rides qui se croisent, calmées au loin.
	vec2 dv = vent_scene * temps_eau;
	vec3 r1 = texture(rides, monde.xz * 0.088 - dv * 0.030).rgb;
	vec3 r2 = texture(rides, monde.zx * 0.31 + dv.yx * 0.055).rgb;
	vec3 r3 = texture(rides, monde.xz * 0.013 + dv * 0.004).rgb;
	float rafale = 0.45 + 1.1 * r3.b;
	vec2 p = (r1.xy - 0.5) * 0.34 + (r2.xy - 0.5) * 0.26 * exp(-dist * 0.016);
	p *= (0.35 + clapot * 1.75) * rafale * mix(0.42, 1.0, exp(-dist * 0.010));

	vec2 u = uv_remous(monde.xz);
	float ici = dans_remous(u);
	float e = 1.6 / 512.0;
	vec4 t0 = texture(remous, u);
	float hx = texture(remous, u + vec2(e, 0.0)).r - t0.r;
	float hz = texture(remous, u + vec2(0.0, e)).r - t0.r;
	vec2 p_rem = vec2(hx, hz) / (e * remous_taille) * ici;
	vec3 N = normalize(vec3(-(pente + p + p_rem).x, 1.0, -(pente + p + p_rem).y));

	vec2 ur = (monde.xz + 257.0) / relief_taille;
	bool carte = all(greaterThan(ur, vec2(0.0))) && all(lessThan(ur, vec2(1.0)));
	float fond = carte ? texture(relief, ur).r : -60.0;
	float prof = max(monde.y - fond, 0.0);

	vec3 couleur;
	float alpha;
	float motif = texture(motifs, monde.xz * 0.16 + p * 0.25).r;

	if (camera_sous_eau < 0.5) {
		float ndv = max(dot(N, V), 0.02);
		float fr = 0.022 + 0.978 * pow(1.0 - ndv, 5.0);
		fr = mix(fr, 0.62, smoothstep(90.0, 600.0, dist) * 0.5);
		vec3 R = reflect(-V, N);
		R.y = abs(R.y);
		vec3 reflet = couleur_ciel(R);
		// Traînées des feux et de la lueur de l'aube, étirées vers l'œil.
		vec3 Rs = reflect(-V, normalize(N * vec3(1.0, 1.0, 1.0)));
		vec3 eclats = ciel_lueur * pow(max(dot(Rs, normalize(soleil_vers)), 0.0), 180.0) * 1.1;
		for (int i = 0; i < 4; i++) {
			vec3 L = lampes[i].xyz - monde;
			float dl = length(L);
			float s = pow(max(dot(Rs, L / dl), 0.0), 420.0);
			eclats += lampes_couleur[i] * s * lampes[i].w * exp(-dist * brume * 0.6);
			eclats += lampes_couleur[i] * lampes[i].w * 0.05 / (1.0 + dl * dl * 0.6);
		}
		vec3 corps = eau_tourbe.rgb * vec3(0.52, 0.66, 0.92) * (0.50 + 0.65 * max(dot(N, normalize(vec3(0.3, 1.0, 0.2))), 0.0));
		// La lumière traverse la crête des vagues : liseré thé.
		corps += vec3(0.10, 0.085, 0.035) * smoothstep(0.02, 0.22, monde.y) * 0.5;
		couleur = corps * (1.0 - fr) + reflet * fr + eclats;
		alpha = mix(1.0 - exp(-prof * 1.15) * 0.92, 1.0, max(fr, smoothstep(25.0, 90.0, dist)));
		alpha = mix(alpha, min(alpha, 0.86), exp(-dist * 0.05));
		// Écume : ourlet de plage, coque, sillage.
		float va = sin(temps_eau * 0.7 + monde.x * 0.21 + monde.z * 0.17) * 0.10;
		float ourlet = smoothstep(0.42 + va, 0.05, prof) * smoothstep(0.0, 0.05, prof);
		float ligne = smoothstep(0.10, 0.0, abs(q.x - bord)) * step(q.y, 1.0) * step(abs(local.y), 1.0);
		float ecume = max(ourlet * 0.75, ligne * 0.35);
		ecume = max(ecume, t0.g * ici);
		float m = smoothstep(1.0 - ecume, 1.35 - ecume * 0.75, motif + 0.32) * smoothstep(0.03, 0.22, ecume);
		vec3 blanc = ciel_horizon * 1.35 + 0.05;
		couleur = mix(couleur, blanc, m);
		alpha = max(alpha, m * 0.9);
		// La brume est gérée ici pour rester calée sur la portée visuelle.
		float b = 1.0 - exp(-dist * brume * 0.8);
		couleur = mix(couleur, couleur_ciel(normalize(vec3(-V.x, 0.015, -V.z))) * 0.93, b);
	} else {
		// Vu d'en dessous : fenêtre de Snell, puis miroir sombre au-delà.
		vec3 I = -V;
		float c = max(dot(I, N), 0.0);
		float fenetre = smoothstep(0.60, 0.74, c + (motif - 0.4) * 0.05);
		vec3 T = normalize(vec3(I.x - N.x * 0.35, abs(I.y), I.z - N.z * 0.35));
		vec3 dehors = couleur_ciel(T) * vec3(1.35, 1.40, 0.95);
		vec3 miroir = eau_tourbe.rgb * 1.6 + vec3(0.09, 0.10, 0.055) * smoothstep(0.1, 0.75, c + p.x + p.y);
		couleur = mix(miroir, dehors, fenetre);
		for (int i = 0; i < 4; i++) {
			vec3 L = normalize(lampes[i].xyz - monde);
			couleur += lampes_couleur[i] * pow(max(dot(normalize(I + vec3(N.x, 0.0, N.z) * 0.9), L), 0.0), 26.0) * lampes[i].w * 0.22;
		}
		couleur += vec3(0.75, 0.78, 0.62) * t0.g * ici * motif * 0.35;
		alpha = mix(0.97, 0.66, fenetre);
		float b = 1.0 - exp(-dist * densite_eau);
		couleur = mix(couleur, brume_eau.rgb, b);
		alpha = mix(alpha, 1.0, b);
	}
	ALBEDO = couleur;
	ALPHA = clamp(alpha, 0.0, 1.0);
	FOG = vec4(0.0);
}
