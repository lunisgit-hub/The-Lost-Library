shader_type spatial;
// Recolor por giro de tono: misma textura, otro color (morado -> ámbar, verde...).
// Conserva luces, sombras y el mapa de normales del material original.

uniform sampler2D textura_color : source_color, filter_linear_mipmap;
uniform sampler2D textura_normal : hint_normal, filter_linear_mipmap;
uniform bool usar_normal = false;
uniform float giro_tono : hint_range(-180.0, 180.0) = 0.0;   // grados
uniform float saturacion : hint_range(0.0, 2.0) = 1.0;
uniform float brillo : hint_range(0.0, 2.0) = 1.0;
uniform float rugosidad : hint_range(0.0, 1.0) = 0.7;

vec3 rgb_a_hsv(vec3 c) {
	vec4 K = vec4(0.0, -1.0 / 3.0, 2.0 / 3.0, -1.0);
	vec4 p = mix(vec4(c.bg, K.wz), vec4(c.gb, K.xy), step(c.b, c.g));
	vec4 q = mix(vec4(p.xyw, c.r), vec4(c.r, p.yzx), step(p.x, c.r));
	float d = q.x - min(q.w, q.y);
	float e = 1.0e-10;
	return vec3(abs(q.z + (q.w - q.y) / (6.0 * d + e)), d / (q.x + e), q.x);
}

vec3 hsv_a_rgb(vec3 c) {
	vec4 K = vec4(1.0, 2.0 / 3.0, 1.0 / 3.0, 3.0);
	vec3 p = abs(fract(c.xxx + K.xyz) * 6.0 - K.www);
	return c.z * mix(K.xxx, clamp(p - K.xxx, 0.0, 1.0), c.y);
}

void fragment() {
	vec3 c = texture(textura_color, UV).rgb;
	vec3 hsv = rgb_a_hsv(c);
	hsv.x = fract(hsv.x + giro_tono / 360.0);
	hsv.y = clamp(hsv.y * saturacion, 0.0, 1.0);
	ALBEDO = hsv_a_rgb(hsv) * brillo;
	ROUGHNESS = rugosidad;
	if (usar_normal) {
		NORMAL_MAP = texture(textura_normal, UV).rgb;
	}
}
