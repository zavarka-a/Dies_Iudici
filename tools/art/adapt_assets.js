// Адаптация сторонних ассетов (CC0, ansimuz) под палитру Dies Iudici.
// Оригиналы: assets/external/unpacked/ (не изменяются, Godot их не видит — .gdignore).
// Результат: assets/adapted/** — именно эти файлы использует игра.
// Запуск: node tools/art/adapt_assets.js   (нужен codixel: ~/.claude/skills/codixel/core/pixel.js)
const fs = require("fs");
const path = require("path");
const P = require(path.join(process.env.USERPROFILE || process.env.HOME, ".claude/skills/codixel/core/pixel.js"));

const ROOT = path.resolve(__dirname, "../..");
const SRC = path.join(ROOT, "assets/external/unpacked");
const OUT = path.join(ROOT, "assets/adapted");
const src = (p) => P.load(path.join(SRC, p));
function save(buf, rel) {
	const f = path.join(OUT, rel);
	fs.mkdirSync(path.dirname(f), { recursive: true });
	P.save(buf, f);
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

// Холодная рампа (Abyss → Moonlight) и рампы материалов из палитры этапа 02
const COLD = ["0d151b", "16262e", "293d45", "405660", "59777b", "8ba39f", "b3c8bc"].map(h2);
const WOOD = ["0d1117", "1d1a19", "332c27", "4b3e33", "66503d", "7e6247"].map(h2);

// Перекраска по яркости: цвета, прошедшие filter(hsl), ложатся на ramp по рангу яркости
// внутри [lo..hi] исходного диапазона. Остальные (свечи, огонь) остаются, слегка приглушаясь.
function rampRecolor(buf, ramp, { filter = () => true, lo = 0, hi = 1, warmMute = 0.25 } = {}) {
	const cols = new Map();
	for (const v of buf.px) if (v >>> 24) cols.set(v >>> 0, unpack(v));
	let mn = 255, mx = 0;
	for (const c of cols.values()) if (filter(hsl(c))) { mn = Math.min(mn, luma(c)); mx = Math.max(mx, luma(c)); }
	const map = new Map();
	for (const [v, c] of cols) {
		let n;
		if (filter(hsl(c))) n = rampAt(ramp, lo + ((luma(c) - mn) / Math.max(1, mx - mn)) * (hi - lo));
		else n = mix(c.slice(0, 3), [luma(c), luma(c), luma(c)], warmMute);
		map.set(v, P.col(n) >>> 0);
	}
	const o = new P.Buf(buf.w, buf.h);
	for (let i = 0; i < buf.px.length; i++) { const v = buf.px[i] >>> 0; o.px[i] = v >>> 24 ? map.get(v) : 0; }
	return o;
}
// Приглушение насыщенных жёлтых (мох-кромка старого замка) и общая десатурация
function mute(buf, { yellow = 0.5, all = 0.12, dark = 0.0 } = {}) {
	const o = new P.Buf(buf.w, buf.h);
	for (let i = 0; i < buf.px.length; i++) {
		const v = buf.px[i] >>> 0;
		if (!(v >>> 24)) continue;
		let c = unpack(v).slice(0, 3);
		const [h, s] = hsl(c);
		const g = [luma(c), luma(c), luma(c)];
		if (h > 35 && h < 80 && s > 0.3) c = mix(mix(c, g, yellow), h2("444a32"), 0.25);
		c = mix(c, g, all);
		if (dark) c = mix(c, [0, 0, 0], dark);
		o.px[i] = P.col(c) >>> 0;
	}
	return o;
}
const isCool = ([h, s]) => s < 0.18 || (h >= 190 && h <= 335);
const isPurpleish = ([h, s, l]) => s < 0.25 || (h >= 200 && h <= 345) || l < 0.12;

// ---------------------------------------------------------------- герой
const HERO_MAP = {
	"ed053e": "8e3b36", "cb0d3f": "7c3533", "810936": "5a2a2e", "800735": "5a2a2e", "6e1138": "492a32", "6d1037": "492a32",
	"130a1b": "0d1117", "181220": "151a20", "003332": "0d1117",
	"ffcc61": "7e6247", "ffcb68": "7e6247", "ffc98b": "c99a78", "ffc88d": "c99a78", "e1924d": "c99a78", "cd9152": "a87a5c",
	"bc6c17": "66503d", "a96c25": "66503d", "983e1d": "4b3a2e", "854024": "4b3a2e",
	"671915": "332c27", "691a17": "332c27", "591f1c": "2a2420", "5b201d": "2a2420",
	"ffd9b9": "2e333c", "f5d8b9": "2e333c", "af9785": "171b21", "a79685": "171b21",
	"573b60": "293d45", "513d5f": "293d45", "966495": "405660", "896492": "405660",
};
const HERO_CM = new Map(Object.entries(HERO_MAP).map(([a, b]) => [P.col(h2(a)) >>> 0, P.col(h2(b)) >>> 0]));
const CAPE = new Set(["ed053e", "cb0d3f", "810936", "800735", "6e1138", "6d1037"].map((h) => P.col(h2(h)) >>> 0));
function heroRecolor(buf) {
	const o = new P.Buf(buf.w, buf.h);
	for (let i = 0; i < buf.px.length; i++) { const v = buf.px[i] >>> 0; o.px[i] = HERO_CM.get(v) ?? v; }
	return o;
}
// Опорная точка кадра: центр тела (без плаща) по X и низ ног по Y
function bodyAnchor(buf) {
	let x0 = 1e9, x1 = -1, y1 = -1;
	for (let y = 0; y < buf.h; y++) for (let x = 0; x < buf.w; x++) {
		const v = buf.px[y * buf.w + x] >>> 0;
		if (!(v >>> 24) || CAPE.has(v)) continue;
		x0 = Math.min(x0, x); x1 = Math.max(x1, x); y1 = Math.max(y1, y);
	}
	return [Math.round((x0 + x1) / 2), y1];
}
function buildHero() {
	const H = "gothicvania_patreon_collection/files/";
	const sheets = {
		idle: [H + "Gothic-hero-Files/PNG/gothic-hero-idle.png", 4],
		run: [H + "Gothic-hero-Files/PNG/gothic-hero-run.png", 12],
		jump: [H + "Gothic-hero-Files/PNG/gothic-hero-jump.png", 5],
		attack: [H + "Gothic-hero-Files/PNG/gothic-hero-attack.png", 6],
		hurt: [H + "Gothic-hero-p2-Files/PNG/spritesheets/gothic-hero-hurt.png", 3],
		crouch: [H + "Gothic-hero-p2-Files/PNG/spritesheets/gothic-hero-crouch.png", 3],
		climb: [H + "Gothic-hero-p2-Files/PNG/spritesheets/gothic-hero-jump-climb.png", 7],
		// этап 04: удары в прыжке и с присяда (добавлены в конец — номера старых кадров не меняются)
		jumpattack: [H + "Gothic-hero-p2-Files/PNG/spritesheets/gothic-hero-jump-attack.png", 6],
		crouchslash: [H + "Gothic-hero-p2-Files/PNG/spritesheets/gothic-hero-crouch-slash.png", 4],
	};
	const CW = 112, CH = 96, AX = 56, AY = 92;
	const frames = {}, cells = [];
	for (const [name, [file, n]] of Object.entries(sheets)) {
		const sheet = heroRecolor(src(file));
		const fw = sheet.w / n;
		// один якорь на весь лист — сохраняем авторское движение внутри анимации
		const [ax, ay] = bodyAnchor(P.crop(sheet, 0, 0, fw, sheet.h));
		frames[name] = [];
		for (let i = 0; i < n; i++) {
			const fr = P.crop(sheet, Math.round(i * fw), 0, Math.round(fw), sheet.h);
			const cell = new P.Buf(CW, CH);
			cell.sprite(fr, AX - ax, AY - ay);
			frames[name].push(cells.length);
			cells.push(cell);
		}
	}
	const cols = 8;
	const packed = P.pack(cells, { cols, pad: 0 });
	save(packed, "characters/player/hero_side.png");
	// Анимации игры → кадры листа. Пометка temp — заимствованные кадры вместо отсутствующих.
	const f = frames;
	const anims = {
		idle: { frames: f.idle, fps: 6, loop: true },
		walk: { frames: f.run, fps: 9, loop: true, temp: "кадры бега, замедленные" },
		run: { frames: f.run, fps: 14, loop: true },
		jump: { frames: f.jump.slice(0, 3), fps: 12, loop: false },
		fall: { frames: f.jump.slice(3, 5), fps: 8, loop: true },
		land: { frames: [f.crouch[1], f.crouch[0]], fps: 16, loop: false },
		attack: { frames: f.attack, fps: 14, loop: false },
		hurt: { frames: f.hurt, fps: 10, loop: false },
		dodge: { frames: [f.crouch[2], f.crouch[2], f.crouch[2], f.crouch[1]], fps: 12, loop: false, temp: "присед вместо переката" },
		cast: { frames: [f.attack[0], f.attack[1], f.attack[1], f.attack[0]], fps: 8, loop: false, temp: "замах атаки вместо каста" },
		defeat: { frames: [...f.hurt, f.crouch[2]], fps: 6, loop: false, temp: "кадры урона и приседа" },
		interact: { frames: [f.crouch[0], f.crouch[1], f.crouch[1], f.crouch[0]], fps: 8, loop: false, temp: "присед вместо отдельной анимации" },
		climb: { frames: f.climb, fps: 12, loop: false },
		air_attack: { frames: f.jumpattack, fps: 16, loop: false },
		attack3: { frames: [f.crouch[1], ...f.crouchslash, f.crouchslash[3], f.crouch[1]], fps: 15, loop: false },
	};
	fs.writeFileSync(path.join(OUT, "characters/player/hero_side.json"), JSON.stringify({
		source: "Gothic Hero — Gothicvania Patreon's Collection, ansimuz (CC0); перекрашен под концепт",
		cell: [CW, CH], cols, feet: [AX, AY], temporary: true, anims,
	}, null, 1));
	return packed;
}

// ---------------------------------------------------------------- рельеф
function buildCastleTerrain() {
	const T = mute(src("gothicvania_patreon_collection/files/Old-dark-Castle-tileset-Files/PNG/old-dark-castle-interior-tileset.png"), { yellow: 0.7, all: 0.12, dark: 0.12 });
	const atlas = new P.Buf(8 * 16, 8 * 16);
	const put = (sx, sy, cx, cy) => atlas.sprite(P.crop(T, sx, sy, 16, 16), cx * 16, cy * 16);
	// ряды 0–3: колонны-блоки (верх с мхом, подмох, тело ×2), четыре варианта по 2 тайла
	[512, 320, 368, 656].forEach((x, k) => {
		for (let r = 0; r < 4; r++) for (let c = 0; c < 2; c++) put(x + c * 16, 152 + r * 16, k * 2 + c, r);
	});
	// ряды 4–5: кладка задней стены (без коллизии)
	for (let c = 0; c < 8; c++) for (let r = 0; r < 2; r++) put(336 + c * 16, 56 + r * 16, c, 4 + r);
	// ряд 6: односторонние платформы — каменные блоки (64–112) и мост (128–192)
	for (let c = 0; c < 3; c++) put(64 + c * 16, 90, c, 6);
	for (let c = 0; c < 4; c++) put(128 + c * 16, 90, 3 + c, 6);
	// ряд 7: нижние ряды тех же платформ
	for (let c = 0; c < 3; c++) put(64 + c * 16, 106, c, 7);
	for (let c = 0; c < 4; c++) put(128 + c * 16, 106, 3 + c, 7);
	save(atlas, "environment/terrain/castle_terrain.png");
	// крупные детали архитектуры
	const parts = { door: [656, 48, 48, 64], chain: [720, 48, 16, 64], arch: [80, 144, 96, 48], wall_block: [304, 32, 160, 83],
		steps_a: [224, 176, 32, 48], steps_b: [192, 192, 16, 32], bridge: [128, 88, 64, 40] };
	for (const [n, r] of Object.entries(parts)) save(P.crop(T, ...r), `environment/architecture/castle_${n}.png`);
	save(mute(src("gothicvania_patreon_collection/files/Old-dark-Castle-tileset-Files/PNG/old-dark-castle-interior-background.png"), { yellow: 0.6, all: 0.15, dark: 0.15 }), "environment/backgrounds/castle_interior_bg.png");
}

function buildCaveTerrain() {
	const C = "caverns-files_0/caverns-files/layers/";
	const opt = { filter: isPurpleish, lo: 0.0, hi: 0.72 };
	save(rampRecolor(src(C + "tiles.png"), COLD, opt), "environment/terrain/cave_terrain.png");
	save(rampRecolor(src(C + "back-walls.png"), COLD, { ...opt, hi: 0.45 }), "environment/backgrounds/cave_back_walls.png");
	save(rampRecolor(src(C + "background.png"), COLD, { ...opt, hi: 0.3 }), "environment/backgrounds/cave_far.png");
}

// ---------------------------------------------------------------- фоны
function buildBackgrounds() {
	const N = "gothicvania_patreon_collection/files/night-town-background-files/layers/night-town-background-";
	for (const n of ["sky", "clouds", "mountains", "mountains-lights", "forest", "far-buildings", "town"])
		save(mute(src(N + n + ".png"), { all: 0.15 }), `environment/backgrounds/night_${n.replace("-", "_")}.png`);
	// луна и холмы кладбища — фиолетовые, переводим в холодную рампу
	const CE = "gothicvania-cemetery-files_1/gothicvania-cemetery-files/PNG/Environment/";
	save(rampRecolor(src(CE + "background.png"), COLD, { filter: () => true, lo: 0.02, hi: 1.0 }), "environment/backgrounds/moon_sky.png");
	save(rampRecolor(src(CE + "mountains.png"), COLD, { filter: () => true, lo: 0.05, hi: 0.4 }), "environment/backgrounds/cold_mountains.png");
	// стены готического замка (панели заднего плана)
	const GB = mute(src("gothicvania_patreon_collection/files/Gothic-Castle-Files/PNG/layers/gothic-castle-background.png"), { yellow: 0.4, all: 0.1 });
	const panels = { hall_stairs: [16, 0, 160, 160], window: [192, 0, 80, 160], gargoyle: [288, 0, 80, 160], lamp_wall: [384, 0, 80, 160],
		statue: [16, 176, 128, 128], brick: [160, 176, 64, 128], pillar_a: [240, 176, 16, 128], pillar_b: [272, 176, 16, 128], gate: [304, 176, 48, 128], arch: [368, 176, 48, 128] };
	// панели вырезаны из сплошного фона: заливку (цвет угла, #070707) делаем прозрачной,
	// чтобы панели ложились поверх общего фона зала без чёрных прямоугольников
	const keyCorner = (b) => { const k = b.px[0]; for (let i = 0; i < b.px.length; i++) if (b.px[i] === k) b.px[i] = 0; return b; };
	for (const [n, r] of Object.entries(panels)) save(keyCorner(P.crop(GB, ...r)), `environment/backgrounds/castle_${n}.png`);
	// церковь: окно со свечами, колонна с черепами, алтарь, горгулья — фиолетовое → холодное, свечи остаются тёплыми
	const CH = "gothicvania_church_files/files/ENVIRONMENT/";
	const church = rampRecolor(src(CH + "backgrounds.png"), COLD, { filter: isCool, lo: 0.0, hi: 0.78, warmMute: 0.15 });
	const cp = { window: [0, 0, 160, 192], skull_column: [176, 0, 128, 192], altar: [320, 0, 128, 192], gargoyle: [464, 0, 80, 192], niche: [560, 0, 64, 192] };
	for (const [n, r] of Object.entries(cp)) save(P.crop(church, ...r), `environment/backgrounds/church_${n}.png`);
	save(rampRecolor(src(CH + "column.png"), COLD, { filter: isCool, lo: 0.0, hi: 0.6, warmMute: 0.15 }), "environment/foregrounds/church_column.png");
	const CT = rampRecolor(src(CH + "tileset.png"), COLD, { filter: isCool, lo: 0.05, hi: 0.8, warmMute: 0.15 });
	save(P.crop(CT, 192, 92, 80, 52), "environment/props/church_balustrade.png");
	save(P.crop(CT, 192, 16, 32, 64), "environment/architecture/church_window_candle.png");
	save(P.crop(CT, 288, 16, 32, 64), "environment/architecture/church_window_dark.png");
	save(P.crop(CT, 240, 32, 32, 48), "environment/architecture/church_arch_window.png");
}

// ---------------------------------------------------------------- предметы
function buildProps() {
	const TP = mute(rampRecolor(src("gothicvania-town-files/GothicVania-town-files/PNG/environment/props/props.png"), COLD, { filter: isCool, lo: 0.0, hi: 0.6, warmMute: 0.1 }), { all: 0.15, dark: 0.08 });
	const tp = { crates: [16, 12, 73, 68], sign: [123, 19, 35, 44], barrel: [172, 33, 24, 30], lamp_post: [223, 49, 35, 108], cart: [109, 82, 93, 75], well: [269, 95, 65, 65], crate: [16, 109, 39, 35] };
	for (const [n, r] of Object.entries(tp)) save(P.crop(TP, ...r), `environment/props/town_${n}.png`);
	// мёртвые деревья кладбища — силуэты-корни для берега (в холодно-древесную рампу)
	const OB = src("gothicvania-cemetery-files_1/gothicvania-cemetery-files/PNG/Environment/objects.png");
	const trees = { tree_big: [784, 22, 176, 170], tree_a: [193, 75, 166, 117], tree_b: [608, 75, 166, 117], hooded_statue: [530, 117, 63, 75], bush: [372, 127, 77, 65], stone_a: [59, 152, 27, 40], stone_b: [109, 159, 27, 33], grass: [480, 163, 34, 29] };
	for (const [n, r] of Object.entries(trees)) {
		const piece = P.crop(OB, ...r);
		const ramp = n.startsWith("tree") ? WOOD : n === "bush" || n === "grass" ? ["0d151b", "1f2a22", "2f3a2a", "444a32", "5a6040"].map(h2) : COLD;
		save(rampRecolor(piece, ramp, { filter: () => true, lo: 0, hi: n.startsWith("tree") ? 0.85 : 0.7 }), `environment/props/cemetery_${n}.png`);
	}
	// вода болота → ночная вода
	const SW = src("gothicvania_swamp_files/files/Evironment/tileset.png");
	save(rampRecolor(P.crop(SW, 224, 80, 64, 32), COLD, { filter: () => true, lo: 0.0, hi: 0.8 }), "environment/water/water_strip.png");
	// земля болота (корни, черепа) → мокрая тёмная земля берега; зелень → мох палитры
	const EARTH = ["0d151b", "1a1d1c", "2a2a25", "3b392f", "504c3d", "68664f"].map(h2);
	save(rampRecolor(P.crop(SW, 0, 0, 336, 64), EARTH, { filter: ([h, s]) => !(h > 85 && h < 160 && s > 0.3), lo: 0, hi: 1, warmMute: 0.35 }), "environment/terrain/shore_ground.png");
}

// ---------------------------------------------------------------- эффекты
function buildEffects() {
	const M = "magic_pack_9_files/Magic Pack 9 files/sprites/";
	const dir = path.join(SRC, M);
	for (const fx of fs.readdirSync(dir)) {
		const files = fs.readdirSync(path.join(dir, fx)).filter((f) => f.endsWith(".png"))
			.sort((a, b) => parseInt(a.match(/(\d+)\.png/)[1]) - parseInt(b.match(/(\d+)\.png/)[1]));
		const frames = files.map((f) => src(M + fx + "/" + f));
		save(P.pack(frames, { cols: frames.length, pad: 0 }), `effects/magic_${fx.toLowerCase()}.png`);
	}
}

const only = process.argv[2];
const steps = { hero: buildHero, castle: buildCastleTerrain, cave: buildCaveTerrain, bg: buildBackgrounds, props: buildProps, fx: buildEffects };
for (const [k, fn] of Object.entries(steps)) if (!only || only === k) fn();
