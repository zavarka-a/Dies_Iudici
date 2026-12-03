// Ordered Bayer dithering — постобработка игрового мира Dies Iudici.
// Висит на ColorRect внутри WorldViewport (слой PostProcessing), поэтому
// HUD, диалоги и текст его не получают.
shader_type canvas_item;
render_mode unshaded;

uniform sampler2D screen_tex : hint_screen_texture, filter_nearest;

// Включение / выключение эффекта.
uniform bool dither_enabled = true;
// 0 — простая постеризация без узора, 1 — полный порог Байера.
uniform float dither_strength : hint_range(0.0, 1.0) = 1.0;
// 2 — Bayer 2×2, 4 — Bayer 4×4 (основной режим).
uniform int matrix_size : hint_range(2, 4, 2) = 4;
// Уровней яркости на канал (2 — очень жёстко, 32 — почти незаметно).
uniform float color_levels : hint_range(2.0, 32.0, 1.0) = 8.0;
// Размер ячейки узора в пикселях мира (1 — каждый пиксель).
uniform float pixel_size : hint_range(1.0, 8.0, 1.0) = 1.0;
// Диапазон яркости, где работает дизеринг: чистый чёрный и яркие блики
// остаются нетронутыми, узор живёт в тенях и спадах света.
uniform vec2 luma_range = vec2(0.02, 0.85);
// Сдвиг узора = левый верхний угол камеры в пикселях. Его выставляет Main,
// чтобы узор был «приклеен» к миру и не плыл при движении камеры.
uniform vec2 pattern_offset = vec2(0.0);

const vec3 LUMA = vec3(0.299, 0.587, 0.114);

const float BAYER2[4] = float[](0.0, 2.0, 3.0, 1.0);
const float BAYER4[16] = float[](
	0.0, 8.0, 2.0, 10.0,
	12.0, 4.0, 14.0, 6.0,
	3.0, 11.0, 1.0, 9.0,
	15.0, 7.0, 13.0, 5.0);

float bayer_threshold(vec2 cell) {
	if (matrix_size <= 2) {
		ivec2 p = ivec2(mod(cell, 2.0));
		return (BAYER2[p.y * 2 + p.x] + 0.5) / 4.0;
	}
	ivec2 p = ivec2(mod(cell, 4.0));
	return (BAYER4[p.y * 4 + p.x] + 0.5) / 16.0;
}

void fragment() {
	vec4 src = texture(screen_tex, SCREEN_UV);
	if (!dither_enabled) {
		COLOR = src;
	} else {
		vec2 px = floor(SCREEN_UV / SCREEN_PIXEL_SIZE) + pattern_offset;
		vec2 cell = floor(px / pixel_size);
		float t = (bayer_threshold(cell) - 0.5) * dither_strength;
		float steps = color_levels - 1.0;
		// Квантуем только яркость, оттенок сохраняем: нет цветного «шума»,
		// узор читается как штриховка гравюры, палитра не уезжает.
		float luma = dot(src.rgb, LUMA);
		float q = clamp(floor(luma * steps + 0.5 + t) / steps, 0.0, 1.0);
		vec3 dithered = luma > 0.0001 ? clamp(src.rgb * (q / luma), 0.0, 1.0) : vec3(q);
		float mask = smoothstep(0.0, luma_range.x, luma) * (1.0 - smoothstep(luma_range.y, 1.0, luma));
		COLOR = vec4(mix(src.rgb, dithered, mask), 1.0);
	}
}
