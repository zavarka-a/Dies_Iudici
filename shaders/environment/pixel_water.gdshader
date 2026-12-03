shader_type canvas_item;
// Пиксельная вода: строки сдвигаются на целые пиксели по синусу (рябь без размытия),
// поверх — редкие блики лунного света. Работает на повторяющейся текстуре полосы воды.

uniform float wave_px : hint_range(0.0, 4.0) = 1.0;     // амплитуда сдвига строк, px
uniform float wave_speed : hint_range(0.0, 4.0) = 0.8;
uniform float row_period : hint_range(1.0, 32.0) = 7.0; // строк на один период волны
uniform vec4 glint_color : source_color = vec4(0.70, 0.78, 0.74, 1.0);
uniform float glint_amount : hint_range(0.0, 1.0) = 0.06;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }

void fragment() {
	vec2 tex_px = 1.0 / TEXTURE_PIXEL_SIZE;
	vec2 px = floor(UV * tex_px);
	float depth = px.y / tex_px.y;
	float shift = floor(sin(TIME * wave_speed + px.y / row_period * 6.2831) * wave_px * (0.4 + depth) + 0.5);
	vec2 uv = (px + vec2(shift, 0.0) + 0.5) / tex_px;
	vec4 c = texture(TEXTURE, uv);
	// блик: короткие горизонтальные чёрточки, живут ~1 с
	float t = floor(TIME * 1.5);
	float g = step(1.0 - glint_amount * (1.0 - depth), hash(vec2(floor(px.x / 3.0), px.y + t)));
	c.rgb = mix(c.rgb, glint_color.rgb, g * 0.6 * step(0.05, depth));
	COLOR = c;
}
