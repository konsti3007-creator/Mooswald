shader_type canvas_item;
// Glowing line around the painted silhouette of one picture. `region` is the
// part of the texture that is drawn (uv position, size), `reach` the width
// of the line in uv. COLOR is the colour of the line.
uniform vec4 region = vec4(0.0, 0.0, 1.0, 1.0);
uniform vec2 reach = vec2(0.02);

varying flat vec4 line_color;

void vertex() {
	line_color = COLOR;  // in fragment() COLOR already holds the picture
}

// 1 inside the region, 0 outside: neighbours in an atlas do not count.
float within(vec2 uv) {
	vec2 q = (uv - region.xy) / region.zw;
	return step(0.0, q.x) * step(0.0, q.y) * step(q.x, 1.0) * step(q.y, 1.0);
}

#define SOLID(uv) (within(uv) * smoothstep(0.2, 0.5, textureLod(TEXTURE, uv, 0.0).a))

void fragment() {
	float near = 0.0;
	float far = 0.0;
	for (int i = 0; i < 16; i++) {
		float a = float(i) * 0.3926991;
		vec2 d = vec2(cos(a), sin(a)) * reach;
		near = max(near, SOLID(UV + d * 0.5));
		far = max(far, SOLID(UV + d));
	}
	float inside = SOLID(UV);
	COLOR = vec4(line_color.rgb, line_color.a * max(near, far * 0.45) * (1.0 - inside));
}
