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

// ---------------------------------------------------------------- Hollow Wanderer (монах, Church Pack)
function hollowWanderer() {
	const D = "gothicvania_church_files/files/SPRITES/player/sprites/";
	const rules = [
		[([h, s, l]) => s > 0.45 && h > 165 && h < 215, AETHER, 0.3, 1.0],            // голубая энергия → эфир
		[([h, s, l]) => s > 0.35 && (h < 22 || h > 330) && l < 0.6, BURGUNDY, 0.0, 1.0], // красная ряса → бордо
		[([h, s, l]) => h >= 18 && h < 50 && s > 0.25, ["1b252b", "36494f", "59777b", "8ba39f", "b3c8bc"].map(h2), 0.1, 0.95], // кожа → пепельная
		[all, CLOTH, 0.0, 1.0],
	];
	const ld = (n) => recolor(load(D + n + ".png"), rules);
	const seq = (n, k) => Array.from({ length: k }, (_, i) => ld(n + (i + 1)));
	const idle = seq("idle", 4), walk = seq("walk", 6), punch = seq("punch", 6), kick = seq("kick", 5), hurt = seq("hurt", 2);
	const death = [hurt[1], ...dissolve(hurt[1], 6)];
	const [buf, meta] = sheetOf({ idle, walk, punch, kick, hurt: [flash(hurt[0]), hurt[1]], death }, [82, 60], feetOf(idle[0]),
		"Monk (player) — Gothicvania Church Pack, ansimuz (CC0); перекрашен; распад — сгенерирован", {
			idle: { from: ["idle"], fps: 6, loop: true },
			walk: { from: ["walk"], fps: 9, loop: true },
			palm_windup: { from: ["punch"], fps: 0, loop: false },  // кадры 0–1, остальные — удар
			hurt: { from: ["hurt"], fps: 10 },
			death: { from: ["death"], fps: 10 },
		});
	const P0 = meta.anims.palm_windup.frames;
	meta.anims.palm_windup = { frames: P0.slice(0, 2), fps: 4, loop: false };
	meta.anims.palm = { frames: P0.slice(2), fps: 12, loop: false };
	const K = kick.map((_, i) => P0[P0.length - 1] + 1 + i);
	meta.anims.kick_windup = { frames: K.slice(0, 2), fps: 4, loop: false };
	meta.anims.kick = { frames: K.slice(2), fps: 12, loop: false };
	save(buf, "characters/enemies/hollow_wanderer.png", meta);
}

// ---------------------------------------------------------------- Cave Golem (Enemy Galore I, Admurin, CC-BY 4.0)
function caveGolem() {
	const D = "enemy_galore_i/Golem/No Armor/Golem_";
	const rules = [
		[([h, s, l]) => s > 0.35 && l > 0.45, AETHER, 0.35, 1.0],   // светящиеся прожилки → эфир
		[all, STONE, 0.0, 1.0],
	];
	const fxRules = [[all, AETHER, 0.25, 1.0]];
	const g = (n, r = rules) => grid(recolor(load(D + n + ".png"), r), 64, 64);
	const idle = g("IdleA"), run = g("Run"), hit = g("HitA"), death = g("DeathA");
	const atk = g("AttackA"), fx = g("AttackA_FX", fxRules);
	const attack = atk.map((f, i) => (fx[i] ? over(f, fx[i]) : f));
	const half = Math.ceil(attack.length / 2);
	const [buf, meta] = sheetOf({ idle, run, windup: attack.slice(0, half), slam: attack.slice(half), hit: [flash(hit[0]), ...hit.slice(1)], death },
		[64, 64], feetOf(idle[0]), "Golem — Enemy Galore I, Admurin (CC-BY 4.0); перекрашен", {
			idle: { from: ["idle"], fps: 6, loop: true },
			walk: { from: ["run"], fps: 8, loop: true },
			slam_windup: { from: ["windup"], fps: 9 },
			slam: { from: ["slam"], fps: 12 },
			hurt: { from: ["hit"], fps: 12 },
			death: { from: ["death"], fps: 10 },
		});
	save(buf, "characters/enemies/cave_golem.png", meta);
}

// ---------------------------------------------------------------- Aether Husk (hooded wizard)
function aetherHusk() {
	const sheet = load("gothicvania_church_files/files/SPRITES/wizard/spritesheet/wizard.png");
	const rec = recolor(sheet, [
		[([h, s, l]) => s > 0.4 && (h < 70 || h > 345) && l > 0.35, AETHER, 0.3, 1.0],   // огонь в руке → эфир
		[([h, s]) => s > 0.2 && h > 250 && h <= 345, STONE, 0.05, 1.0],                     // фиолетовая мантия → камень
		[all, CLOTH, 0.0, 0.8],
	]);
	const fr = frames(rec, 81);
	const meta = { source: "Wizard — Gothicvania Church Pack, ansimuz (CC0); перекрашен", cell: [81, 66], feet: [40, 64],
		anims: { idle: { frames: [0, 1, 2, 3, 4], fps: 6, loop: true }, cast: { frames: [5, 6, 7, 8, 9, 10, 11, 12, 13, 14], fps: 10, loop: false }, hurt: { frames: [15, 0], fps: 10, loop: false },
			death: { frames: [15, 16, 17, 18, 19, 20, 21], fps: 10, loop: false } } };
	save(strip([...fr, flash(fr[0]), ...dissolve(fr[15] ? fr[0] : fr[0], 6)]), "characters/enemies/aether_husk.png", meta);
}

// ---------------------------------------------------------------- Custos (cloaked skull guardian)
function custos() {
	const rules = [
		[([h, s, l]) => h >= 170 && h <= 215 && s > 0.3, AETHER, 0.25, 1.0],              // череп → эфир
		[([h, s, l]) => s > 0.45 && h >= 15 && h < 60 && l > 0.3, AMBER, 0.2, 1.0],        // фонари-черепа → янтарь
		[([h, s, l]) => (h < 25 || h > 330) && s > 0.25, STONE, 0.15, 1.0],                // крылья → каменный изорванный покров
		[all, CLOTH, 0.0, 0.85],
	];
	const idle = frames(recolor(load("gothicvania_patreon_collection/files/demon-Files/PNG/demon-idle.png"), rules), 160);
	const atk = frames(recolor(load("gothicvania_patreon_collection/files/demon-Files/PNG/demon-attack-no-breath.png"), rules), 192);
	const cw = 192, ch = 176;
	const list = [...idle, ...atk, flash(idle[0])];
	const n = idle.length, m = atk.length;
	const meta = { source: "Demon — Gothicvania Patreon's Collection, ansimuz (CC0); перекрашен", cell: [cw, ch], feet: [96, 172],
		anims: {
			idle: { frames: [...Array(n).keys()], fps: 7, loop: true },
			attack: { frames: [...Array(m).keys()].map((i) => n + i), fps: 10, loop: false },
			hurt: { frames: [n + m], fps: 10, loop: false },
		} };
	save(cells(list, cw, ch), "characters/bosses/custos.png", meta);
}

// ---------------------------------------------------------------- эффекты
function effects() {
	// волна эфира: дыхание демона (уже бирюзовое) → палитра эфира
	const breath = recolor(load("gothicvania_patreon_collection/files/demon-Files/PNG/breath.png"), [[all, AETHER, 0.15, 1.0]]);
	save(breath, "effects/aether_wave.png", { cell: [160, 96], frames: 5 });
	// смерть противника → холодный эфирный распад
	const death = recolor(load("gothicvania_church_files/files/SPRITES/fx/enemy-death/enemy-death-spritesheet/enemy-death.png"), [
		[([, , l]) => l > 0.85, AETHER, 0.9, 1.0], [all, AETHER, 0.2, 0.95]]);
	save(death, "effects/aether_death.png", { cell: [81, 66], frames: 9 });
	// снаряд Aether Husk
	const ball = recolor(load("gothicvania_church_files/files/SPRITES/fx/fireball/fireball-spritesheet/fireball.png"), [[all, AETHER, 0.2, 1.0]]);
	save(ball, "effects/husk_bolt.png", { cell: [26, 26], frames: 3 });
	// кольца (оболочка Noctis и щит Хранителя)
	const bomb = P.load(path.join(OUT, "effects/magic_firebomb.png"));
	const rings = frames(bomb, 64).slice(0, 3).map((b) => recolor(b, [[all, AETHER, 0.3, 1.0]]));
	save(strip(rings), "effects/aether_ring.png", { cell: [64, 64], frames: 3 });
}

effects();
hollowWanderer();
caveGolem();
aetherHusk();
custos();

// ---------------------------------------------------------------- ночной лес (Parallax Forest, CC0) — после босса
function forest() {
	const L = "parallax_forest_pack/parallax_forest_pack/layers/parallax-forest-";
	const NIGHT_FAR = ["0d151b", "16262e", "293d45", "405660", "59777b"].map(h2);
	save(recolor(load(L + "back-trees.png"), [[all, NIGHT_FAR, 0.15, 0.85]]), "environment/backgrounds/forest_back.png");
	save(recolor(load(L + "middle-trees.png"), [[all, NIGHT_FAR, 0.0, 0.6]]), "environment/backgrounds/forest_mid.png");
	save(recolor(load(L + "front-trees.png"), [[all, ["070b0e", "0d151b", "16262e", "293d45"].map(h2), 0.0, 1.0]]), "environment/backgrounds/forest_front.png");
	save(recolor(load(L + "lights.png"), [[all, ["59777b", "8ba39f", "b3c8bc"].map(h2), 0.0, 1.0]]), "environment/backgrounds/forest_lights.png");
}
forest();
