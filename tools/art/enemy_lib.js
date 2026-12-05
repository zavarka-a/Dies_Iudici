// Библиотека помощников (сгенерирована из adapt_enemies.js без вызовов в конце).
// Этап 03: противники, босс и эффекты из CC0-наборов ansimuz, перекрашенные под палитру Dies Iudici.
// Оригиналы: assets/external/unpacked/ (не изменяются). Результат: assets/adapted/{characters,effects}/.
// Запуск: node tools/art/adapt_enemies.js   (нужен codixel: ~/.claude/skills/codixel/core/pixel.js)
const fs = require("fs");
const path = require("path");
const P = require(path.join(process.env.USERPROFILE || process.env.HOME, ".claude/skills/codixel/core/pixel.js"));

const ROOT = path.resolve(__dirname, "../..");
const SRC = path.join(ROOT, "assets/external/unpacked");
const OUT = path.join(ROOT, "assets/adapted");
const load = (p) => P.load(path.join(SRC, p));
function save(buf, rel, meta) {
	const f = path.join(OUT, rel);
	fs.mkdirSync(path.dirname(f), { recursive: true });
	P.save(buf, f);
	if (meta) fs.writeFileSync(f.replace(/\.png$/, ".json"), JSON.stringify(meta, null, 1));
	console.log("saved", rel, buf.w + "x" + buf.h);
}

// ---------------------------------------------------------------- цвет
const h2 = (h) => [0, 2, 4].map((i) => parseInt(h.slice(i, i + 2), 16));
const unpack = (v) => [v & 255, (v >>> 8) & 255, (v >>> 16) & 255, v >>> 24];
const luma = (c) => 0.299 * c[0] + 0.587 * c[1] + 0.114 * c[2];
function hsl(c) {
	const [r, g, b] = c.map((x) => x / 255);
	const mx = Math.max(r, g, b), mn = Math.min(r, g, b), l = (mx + mn) / 2;
	if (mx === mn) return [0, 0, l];
	const d = mx - mn, s = l > 0.5 ? d / (2 - mx - mn) : d / (mx + mn);
	let h = mx === r ? (g - b) / d + (g < b ? 6 : 0) : mx === g ? (b - r) / d + 2 : (r - g) / d + 4;
	return [h * 60, s, l];
}
const mix = (a, b, t) => a.map((x, i) => Math.round(x + (b[i] - x) * t));
function rampAt(ramp, t) {
	t = Math.min(Math.max(t, 0), 1) * (ramp.length - 1);
	const i = Math.min(Math.floor(t), ramp.length - 2);
	return mix(ramp[i], ramp[i + 1], t - i);
}

// Рампы палитры этапа 02/03
const COLD = ["0d151b", "16262e", "293d45", "405660", "59777b", "8ba39f", "b3c8bc"].map(h2);
const CLOTH = ["0b0f14", "16191f", "232229", "332c27", "4b3e33", "66503d"].map(h2);
const AETHER = ["10302f", "1f5550", "2f8079", "48a59b", "68bfb4", "a6e3d6", "e4fff6"].map(h2);
const STONE = ["0d151b", "1b252b", "293d45", "36494f", "405660", "59777b"].map(h2);
const AMBER = ["332c27", "66503d", "be8544", "e0b070"].map(h2);
const BURGUNDY = ["1a1216", "2e1b22", "492a32", "854a3a"].map(h2);

// Перекраска по правилам: rules — [[filter(hsl,c), ramp, lo, hi]…]; цвет уходит в первую подходящую рампу
// по рангу яркости внутри своей группы. Неподошедшие цвета остаются как есть.
function recolor(buf, rules) {
	const cols = new Map();
	for (const v of buf.px) if (v >>> 24) cols.set(v >>> 0, unpack(v));
	const groups = rules.map(() => []);
	const which = new Map();
	for (const [v, c] of cols) {
		const k = rules.findIndex((r) => r[0](hsl(c), c));
		which.set(v, k);
		if (k >= 0) groups[k].push(luma(c));
	}
	const range = groups.map((g) => [Math.min(...g), Math.max(...g)]);
	const map = new Map();
	for (const [v, c] of cols) {
		const k = which.get(v);
		if (k < 0) { map.set(v, v); continue; }
		const [mn, mx] = range[k];
		const [, ramp, lo, hi] = rules[k];
		const n = rampAt(ramp, lo + ((luma(c) - mn) / Math.max(1, mx - mn)) * (hi - lo));
		map.set(v, (P.col(n) & 0x00ffffff | (c[3] << 24)) >>> 0);
	}
	const o = new P.Buf(buf.w, buf.h);
	for (let i = 0; i < buf.px.length; i++) { const v = buf.px[i] >>> 0; o.px[i] = v >>> 24 ? map.get(v) : 0; }
	return o;
}
const warm = ([h, s]) => s > 0.35 && (h < 70 || h > 340);
const all = () => true;

// Кадры из горизонтальной ленты с шагом fw → одна лента (как есть)
function frames(buf, fw) {
	const out = [];
	for (let x = 0; x + fw <= buf.w; x += fw) out.push(P.crop(buf, x, 0, fw, buf.h));
	return out;
}
function strip(list) {
	const w = list[0].w, h = Math.max(...list.map((b) => b.h));
	const o = new P.Buf(w * list.length, h);
	list.forEach((b, i) => {
		for (let y = 0; y < b.h; y++) for (let x = 0; x < b.w; x++) {
			const v = b.px[y * b.w + x] >>> 0;
			if (v >>> 24) o.px[(y + h - b.h) * o.w + i * w + x] = v;
		}
	});
	return o;
}
// Вклеить кадры разной ширины в ячейки cw×ch по центру снизу
function cells(list, cw, ch) {
	return strip(list.map((b) => {
		const o = new P.Buf(cw, ch);
		const ox = Math.floor((cw - b.w) / 2), oy = ch - b.h;
		for (let y = 0; y < b.h; y++) for (let x = 0; x < b.w; x++) {
			const v = b.px[y * b.w + x] >>> 0;
			const X = x + ox, Y = y + oy;
			if (v >>> 24 && X >= 0 && X < cw && Y >= 0 && Y < ch) o.px[Y * cw + X] = v;
		}
		return o;
	}));
}
// Белая вспышка (кадр получения урона)
function flash(buf, t = 0.75) {
	const o = new P.Buf(buf.w, buf.h);
	for (let i = 0; i < buf.px.length; i++) {
		const v = buf.px[i] >>> 0;
		if (!(v >>> 24)) continue;
		o.px[i] = (P.col(mix(unpack(v).slice(0, 3), [230, 245, 240], t)) & 0x00ffffff | (v & 0xff000000)) >>> 0;
	}
	return o;
}


// ================================================================ этап 04: полные анимации противников
// Нижняя точка тела (ступни) по кадру: самый нижний непрозрачный ряд, середина его пикселей.
function feetOf(b) {
	for (let y = b.h - 1; y >= 0; y--) {
		const xs = [];
		for (let x = 0; x < b.w; x++) if (b.px[y * b.w + x] >>> 24) xs.push(x);
		if (xs.length) return [Math.round((xs[0] + xs[xs.length - 1]) / 2), y];
	}
	return [b.w >> 1, b.h - 1];
}
// Распад в эфир: пиксели исчезают по шуму, оставшиеся светлеют к бирюзе и поднимаются.
function dissolve(b, n) {
	const out = [];
	for (let k = 1; k <= n; k++) {
		const t = k / (n + 1), o = new P.Buf(b.w, b.h);
		for (let y = 0; y < b.h; y++) for (let x = 0; x < b.w; x++) {
			const v = b.px[y * b.w + x] >>> 0;
			if (!(v >>> 24)) continue;
			const r = ((x * 73856093) ^ (y * 19349663) ^ 0x5bd1e995) >>> 0;
			if ((r % 1000) / 1000 < t * 1.05) continue;
			const lift = Math.round(t * t * 10 * ((r >> 10) % 3));
			const Y = y - lift;
			if (Y < 0) continue;
			const c = mix(unpack(v).slice(0, 3), [104, 191, 180], Math.min(1, t * 1.3));
			o.px[Y * b.w + x] = (P.col(c) & 0x00ffffff | (v & 0xff000000)) >>> 0;
		}
		out.push(o);
	}
	return out;
}
// Кадры из сетки cw×ch (по рядам), пустые ячейки пропускаются
function grid(buf, cw, ch) {
	const out = [];
	for (let y = 0; y + ch <= buf.h; y += ch) for (let x = 0; x + cw <= buf.w; x += cw) {
		const c = P.crop(buf, x, y, cw, ch);
		if (c.px.some((v) => v >>> 24)) out.push(c);
	}
	return out;
}
function over(a, b) { // b поверх a (одинаковый размер)
	const o = new P.Buf(a.w, a.h);
	o.px.set(a.px);
	for (let i = 0; i < b.px.length; i++) if (b.px[i] >>> 24) o.px[i] = b.px[i];
	return o;
}
// Лента + описание анимаций по именованным группам кадров
function sheetOf(groups, cell, feet, source, specs) {
	const list = [], idx = {};
	for (const [name, fr] of Object.entries(groups)) { idx[name] = fr.map((_, i) => list.length + i); list.push(...fr); }
	const anims = {};
	for (const [name, s] of Object.entries(specs)) anims[name] = { frames: s.from.flatMap((g) => idx[g]), fps: s.fps, loop: !!s.loop };
	return [strip(list), { source, cell, feet, anims }];
}

// Общие помощники перекраски (копия из adapt_enemies.js, этап 07 — для make_act2_enemies.js).
module.exports = { P, load, save, h2, unpack, luma, hsl, mix, rampAt, recolor, all, warm, frames, strip, cells, flash, feetOf, dissolve, grid, over, sheetOf, SRC, OUT,
	COLD, CLOTH, AETHER, STONE, AMBER, BURGUNDY };
