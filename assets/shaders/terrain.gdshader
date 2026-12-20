shader_type canvas_item;
// Painted terrain: grass, shore and water from seamless pictures, joined along
// a distance map of the lake and the ponds. One quad and a raised patch for the hills, never redrawn: seasons
// and the movement of the water are only uniforms.
uniform sampler2D mask : filter_linear, repeat_disable;  // r: cells to the shore (water negative), g: locked land, b: light on the hills
uniform vec2 mask_size = vec2(76.0, 64.0);
uniform float margin = 12.0;
uniform vec2 land = vec2(52.0, 40.0);
uniform sampler2D grass_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D moss_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D autumn_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D snow_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D bank_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D water_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform float spring = 0.0;
uniform float autumn = 0.0;
uniform float winter = 0.0;
uniform vec4 beyond_color = vec4(0.2, 0.31, 0.18, 1.0);
uniform float flow = 0.0;  // seconds the water has moved, stands still under ice

varying vec2 pos;

void vertex() {
	pos = UV;  // flat place, the hills are lifted above it
}

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

void fragment() {
	vec2 grid = vec2(pos.x / 72.0 + pos.y / 36.0, pos.y / 36.0 - pos.x / 72.0);
	vec4 map = texture(mask, (grid + margin + 0.5) / mask_size);
	float wide = noise(pos / vec2(210.0, 130.0)) * 0.65 + noise(pos / vec2(62.0, 38.0)) * 0.35;
	float fine = noise(pos / vec2(15.0, 9.0));
	float shore = map.r + (noise(pos / vec2(34.0, 20.0)) - 0.5) * 0.5 + (fine - 0.5) * 0.16;
	float moor = smoothstep(29.5, 32.0, grid.y) * (1.0 - map.g);
	vec3 col = vec3(0.0);
	float ground = smoothstep(-0.09, -0.03, shore);

	if (ground > 0.0) {
		vec2 at = pos / vec2(1.0, 0.72);
		vec3 meadow = mix(texture(grass_tex, at / 230.0).rgb, texture(moss_tex, at / 190.0 + 0.37).rgb, smoothstep(0.42, 0.62, wide + (fine - 0.5) * 0.12));
		meadow *= 0.9 + wide * 0.2;
		meadow *= mix(vec3(1.0), vec3(0.98, 1.07, 0.92), spring);
		meadow *= mix(vec3(1.0), vec3(0.86, 0.82, 0.72), moor);
		if (autumn > 0.0) {
			// Every patch turns at its own time.
			meadow = mix(meadow, texture(autumn_tex, at / 250.0 + 0.19).rgb * (0.9 + wide * 0.2), smoothstep(0.0, 0.3, autumn * 1.15 - wide * 0.85) * 0.85);
		}
		float snow = 0.0;
		if (winter > 0.0) {
			float dry = dot(meadow, vec3(0.3, 0.55, 0.15));
			meadow = mix(meadow, mix(vec3(dry), vec3(0.55, 0.55, 0.42), 0.5), winter * 0.8);
			snow = smoothstep(0.0, 0.22, winter * 1.12 - mix(fine, wide, 0.7) * 1.02);
			meadow = mix(meadow, texture(snow_tex, at / 380.0).rgb, snow * 0.96);
		}
		// Sand and pebbles at the water, the turf hangs over them with a shadow.
		float turf = smoothstep(0.2, 0.24, shore);
		if (turf < 1.0) {
			vec3 bank = texture(bank_tex, at / 210.0).rgb;
			bank *= mix(0.72, 1.0, smoothstep(-0.05, 0.08, shore));  // wet at the water
			bank *= mix(1.0, 0.62, smoothstep(0.1, 0.21, shore));
			bank = mix(bank, vec3(0.9, 0.93, 0.98), snow * 0.55 * smoothstep(-0.02, 0.1, shore));
			meadow = mix(bank, meadow, turf);
		}
		meadow += vec3(1.0, 1.0, 0.5) * map.b;
		col = meadow;
	}
	if (ground < 1.0) {
		vec2 at = pos / vec2(1.0, 0.55);
		vec2 sway = vec2(sin(flow * 0.7 + pos.y / 23.0), cos(flow * 0.55 + pos.x / 31.0)) * 0.008;
		vec3 a = texture(water_tex, at / 330.0 + sway + vec2(flow * 0.006, flow * 0.003)).rgb;
		vec3 b = texture(water_tex, at.yx / 270.0 - sway - vec2(flow * 0.004, -flow * 0.006) + 0.41).rgb;
		vec3 wet = mix(a, b, 0.4);
		float deep = smoothstep(-0.05, -1.9, shore);
		wet *= mix(vec3(1.12, 1.1, 1.0), vec3(0.66, 0.78, 0.84), deep);
		wet *= mix(vec3(1.0), vec3(0.78, 0.82, 0.74), moor);
		// The bottom shows through at the edge.
		wet = mix(wet, texture(bank_tex, pos / vec2(210.0, 151.0)).rgb * vec3(0.6, 0.74, 0.7), 0.6 * smoothstep(-0.5, -0.08, shore));
		// Where the light of both layers meets, the surface glitters.
		float glint = smoothstep(0.62, 0.85, dot(a * b, vec3(0.5, 0.9, 0.7)));
		wet += vec3(0.22, 0.26, 0.24) * glint;
		// Small waves run ashore.
		float wave = sin(shore * 26.0 + flow * 1.1 + fine * 3.0) * 0.5 + 0.5;
		wet += vec3(0.16, 0.2, 0.18) * smoothstep(0.82, 1.0, wave) * smoothstep(-0.42, -0.1, shore) * (1.0 - winter);
		wet = mix(wet, vec3(0.82, 0.92, 0.9), 0.5 * smoothstep(-0.13, -0.08, shore) * (1.0 - winter));
		if (winter > 0.0) {
			float light = dot(wet, vec3(0.3, 0.5, 0.2));
			vec3 ice = mix(vec3(0.5, 0.68, 0.76), vec3(0.8, 0.9, 0.95), light * 1.3);
			float crack = abs(noise(pos / vec2(70.0, 42.0)) - 0.5) + abs(noise(pos / vec2(19.0, 12.0)) - 0.5) * 0.25;
			ice = mix(ice, vec3(0.95, 0.98, 1.0), 0.5 * (1.0 - smoothstep(0.0, 0.022, crack)));
			ice = mix(ice, vec3(0.92, 0.95, 0.99), 0.85 * smoothstep(0.5, 0.72, wide + (fine - 0.5) * 0.25 + 0.25 * smoothstep(-0.5, 0.0, shore)));
			wet = mix(wet, ice, smoothstep(0.1, 0.8, winter));
		}
		col = mix(wet, col, ground);
	}
	// Land that is not bought yet lies in the shade, the forest beyond in the dark.
	col *= mix(1.0, 0.74, map.g);
	vec2 beyond = max(max(-grid, grid - land), vec2(0.0));
	col = mix(col, beyond_color.rgb, smoothstep(1.0, 9.0, length(beyond)));
	COLOR = vec4(col, 1.0) * COLOR;
}
