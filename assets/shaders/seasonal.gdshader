shader_type canvas_item;
// Seasonal look for the painted sprites (trees, buildings, decorations).
// Weights for spring/autumn/winter come from the simulation clock and blend
// smoothly at season changes. Foliage is detected by hue (yellow-green to
// blue-green, saturated), so painted leaves of every shade take part.
//   spring: light blossoms on foliage
//   autumn: foliage turns ochre, orange and red (varied per patch)
//   winter: foliage dulls, snow settles on moss, shingles and upward edges
uniform float spring = 0.0;
uniform float autumn = 0.0;
uniform float winter = 0.0;
// 1.0 for trees and bushes, lower for buildings (moss roofs change less).
uniform float foliage = 1.0;
// Texture pixels between the samples that look for open sky above a pixel.
uniform float snow_depth = 5.0;
// Brightness outside winter; snow light keeps the painted brightness.
uniform float shade = 1.0;
// 1.0 at night: only then lit windows are left out of the shade.
uniform float dusk = 0.0;
// 1.0 for houses: snow also settles on red, violet and straw roofs.
uniform float roof = 0.0;

varying vec2 world_pos;
varying flat vec3 tint;

void vertex() {
	tint = COLOR.rgb;
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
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

vec3 rgb2hsv(vec3 c) {
	vec4 K = vec4(0.0, -1.0 / 3.0, 2.0 / 3.0, -1.0);
	vec4 p = mix(vec4(c.bg, K.wz), vec4(c.gb, K.xy), step(c.b, c.g));
	vec4 q = mix(vec4(p.xyw, c.r), vec4(c.r, p.yzx), step(p.x, c.r));
	float d = q.x - min(q.w, q.y);
	float e = 1.0e-10;
	return vec3(abs(q.z + (q.w - q.y) / (6.0 * d + e)), d / (q.x + e), q.x);
}

void fragment() {
	vec4 col = COLOR;  // already holds the picture times the tint
	if (col.a > 0.01) {
		vec3 hsv = rgb2hsv(col.rgb);
		// Hue 0.15 (yellow-green) .. 0.45 (teal-green), saturation > 0.2.
		float leafy = smoothstep(0.13, 0.19, hsv.x) * (1.0 - smoothstep(0.42, 0.50, hsv.x)) * smoothstep(0.18, 0.32, hsv.y);
		float green = leafy * foliage;
		vec2 cell = floor(world_pos / 7.0);
		float n = hash(cell);
		float lum = dot(col.rgb, vec3(0.3, 0.55, 0.15));
		// Autumn: ochre, orange and red patches, keeping the painted light.
		vec3 fall = mix(vec3(0.93, 0.62, 0.20), vec3(0.80, 0.30, 0.13), n);
		fall = mix(fall, vec3(0.95, 0.80, 0.30), step(0.72, hash(cell + 3.1)));
		col.rgb = mix(col.rgb, fall * (0.45 + hsv.z * 0.75), green * autumn * 0.9);
		// Winter: duller, cooler foliage.
		vec3 cold = mix(vec3(lum), vec3(0.42, 0.52, 0.48) * (0.55 + lum), 0.55);
		col.rgb = mix(col.rgb, cold, green * winter * 0.75);
		// Spring blossoms.
		vec2 petal = world_pos / 4.0;
		float blossom = step(0.93, hash(floor(petal))) * (1.0 - smoothstep(0.28, 0.42, length(fract(petal) - 0.5))) * green;
		col.rgb = mix(col.rgb, mix(vec3(1.0, 0.80, 0.87), vec3(1.0, 0.97, 0.93), n), blossom * spring);
		// Snow, only on painted pictures: not on lines and shapes (tiny white
		// texture) and not on the dark coloured lettering of the status signs.
		if (winter > 0.01 && TEXTURE_PIXEL_SIZE.y < 0.05 && min(tint.r, min(tint.g, tint.b)) > 0.55) {
			vec4 pic = texture(TEXTURE, UV);
			vec3 paint = rgb2hsv(pic.rgb);
			// Moss, grass and teal to slate shingles lie open to the sky.
			// Glowing crystals share the hue but are much brighter.
			float open = smoothstep(0.12, 0.17, paint.x) * (1.0 - smoothstep(0.62, 0.67, paint.x)) * smoothstep(0.12, 0.28, paint.y);
			open *= 1.0 - smoothstep(0.42, 0.46, paint.x) * smoothstep(0.75, 0.9, paint.z);
			open *= smoothstep(0.08, 0.3, paint.z);
			// Roofs fill the upper part; the pale walls there are hardly coloured.
			open = max(open, roof * 0.85 * (1.0 - smoothstep(0.36, 0.50, UV.y)) * smoothstep(0.28, 0.42, paint.y) * smoothstep(0.2, 0.4, paint.z));
			// Around the middle of the picture are the walls: blue is window glass
			// there and pale green a painted door, only rich green is moss.
			float wall = smoothstep(0.46, 0.5, UV.y) * (1.0 - smoothstep(0.62, 0.66, UV.y));
			open *= 1.0 - wall * max(smoothstep(0.36, 0.42, paint.x), 1.0 - smoothstep(0.52, 0.6, paint.y));
			// Open sky a little further up: ridges, eaves, fences, thatch. The top of
			// the picture region counts as covered, so no neighbour cell is read.
			float sky = 0.0;
			for (int i = 1; i <= 4; i++) {
				float y = UV.y - TEXTURE_PIXEL_SIZE.y * snow_depth * float(i);
				sky += 1.0 - texture(TEXTURE, vec2(UV.x, max(y, REGION_RECT.y + TEXTURE_PIXEL_SIZE.y))).a;
			}
			// Lit windows and fires keep their glow.
			float lit = smoothstep(0.55, 0.65, paint.y) * smoothstep(0.85, 0.95, paint.z) * (1.0 - smoothstep(0.14, 0.17, paint.x));
			float drift = noise(world_pos / 11.0) * 0.65 + noise(world_pos / 3.5) * 0.35;
			float cover = open * 0.75 + sky * 0.3 * (1.0 - lit) + (drift - 0.5) * 0.7;
			float snow = smoothstep(0.3, 0.62, cover * winter) * smoothstep(0.5, 0.9, pic.a);
			float light = dot(pic.rgb, vec3(0.3, 0.55, 0.15));
			col.rgb = mix(col.rgb, mix(vec3(0.62, 0.71, 0.85), vec3(0.96, 0.98, 1.0), smoothstep(0.08, 0.5, light)), snow * 0.93);
		}
	}
	if (shade < 1.0 && TEXTURE_PIXEL_SIZE.y < 0.05) {
		vec3 hsv = rgb2hsv(col.rgb);
		float lit = smoothstep(0.5, 0.62, hsv.y) * smoothstep(0.85, 0.95, hsv.z) * (1.0 - smoothstep(0.14, 0.17, hsv.x));
		col.rgb *= mix(shade, 1.0, max(winter, lit * dusk));
	}
	COLOR = col;
}
