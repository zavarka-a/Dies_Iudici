// Этап 05: экипировка и магия — графика из уже подключённых CC0-наборов, без новых загрузок.
//   node tools/art/adapt_stage05.js
// 1. Герой (Gothic Hero, ansimuz, CC0 — уже перекрашен этапом 02):
//    • из кадров атаки стираются нарисованные «следы клинка» — теперь клинок отдельный слой (WeaponSprite);
//    • кадр делится на слои: тело (body_*) и плащ с шарфом (cloak_*) — каждый слой свой лист той же сетки;
//    • три комплекта: traveler (исходная одежда), warrior (сталь, бордовый короткий плащ, наплечник),
//      mage (тёмно-синее одеяние с серебряной каймой) + отдельный слой рун мага (runes_mage), он
//      вспыхивает при касте;
//    • в hero_layers.json — опорная точка головы в каждом кадре (по ней ставится рука с оружием).
// 2. Оружие в руке (кинжал, меч, копьё) — уменьшенные и развёрнутые иконки «496 pixel art icons» (CC0).
// 3. Иконки предметов этапа 05 — тот же набор, перекрашенный под палитру (как в adapt_ui.js).
// 4. Эффекты: огненный шар, сфера рикошета, огненный снаряд босса, столб синего пламени, знак на полу,
//    кольцо третьего прыжка — нарисованы кодом (codixel) в палитре проекта.
const fs = require("fs");
const path = require("path");
const P = require(path.join(process.env.USERPROFILE || process.env.HOME, ".claude/skills/codixel/core/pixel.js"));

const ROOT = path.resolve(__dirname, "../..");
const HERO = path.join(ROOT, "assets/adapted/characters/player");
const OUT_UI = path.join(ROOT, "assets/adapted/ui/icons");
const OUT_W = path.join(ROOT, "assets/adapted/weapons");
const OUT_FX = path.join(ROOT, "assets/adapted/effects");
const ICONS = path.join(ROOT, "assets/external/unpacked/496_RPG_icons");
for (const d of [OUT_UI, OUT_W, OUT_FX]) fs.mkdirSync(d, { recursive: true });

// codixel хранит пиксель как 0xAABBGGRR
const unpack = (v) => [v & 255, (v >>> 8) & 255, (v >>> 16) & 255, v >>> 24];
const pack = (r, g, b, a = 255) => ((a << 24) | (b << 16) | (g << 8) | r) >>> 0;
const hex = (v) => "#" + unpack(v).slice(0, 3).map((x) => x.toString(16).padStart(2, "0")).join("");
const h2 = (h) => [0, 2, 4].map((i) => parseInt(h.replace("#", "").slice(i, i + 2), 16));
const ph = (h, a = 255) => { const c = h2(h); return pack(c[0], c[1], c[2], a); };
function save(buf, file) { P.save(buf, file); console.log("saved", path.relative(ROOT, file), buf.w + "x" + buf.h); }

// ================================================================ 1. ГЕРОЙ
const sheet = P.load(path.join(HERO, "hero_side.png"));
const meta = JSON.parse(fs.readFileSync(path.join(HERO, "hero_side.json"), "utf8"));
const [CW, CH] = meta.cell, COLS = meta.cols, ROWS = sheet.h / CH;

const CLOAK = new Set(["#8e3b36", "#5a2a2e", "#7c3533", "#492a32"]);
const SMEAR_ONLY = new Set(["#ffdbb9", "#c69985"]);
// тёмные «следы клинка» в кадрах атаки: цвет совпадает с одеждой, поэтому стираем только правее руки
const SMEAR_DARK = { 23: { x: 77 }, 24: { x: 75 }, 44: { x: 68, y1: 64 }, 43: { x: 74, y1: 64 } };

const base = new P.Buf(sheet.w, sheet.h);
for (let i = 0; i < sheet.px.length; i++) base.px[i] = sheet.px[i] >>> 0;
for (let f = 0; f < COLS * ROWS; f++) {
	const ox = (f % COLS) * CW, oy = Math.floor(f / COLS) * CH;
	for (let y = 0; y < CH; y++) for (let x = 0; x < CW; x++) {
		const i = (oy + y) * base.w + ox + x, v = base.px[i];
		if (!(v >>> 24)) continue;
		const c = hex(v);
		const sd = SMEAR_DARK[f];
		if (SMEAR_ONLY.has(c) || (sd && x >= sd.x && (sd.y1 === undefined || y <= sd.y1) && !CLOAK.has(c) && c !== "#c99a78")) base.px[i] = 0;
	}
}

// опорная точка головы: верхний непрозрачный пиксель не-плаща + центр по x в этой строке
const heads = [];
for (let f = 0; f < COLS * ROWS; f++) {
	const ox = (f % COLS) * CW, oy = Math.floor(f / COLS) * CH;
	let hy = -1, xs = [];
	for (let y = 0; y < CH && hy < 0; y++) for (let x = 0; x < CW; x++) {
		const v = base.px[(oy + y) * base.w + ox + x];
		if ((v >>> 24) && !CLOAK.has(hex(v))) { hy = y; xs.push(x); }
	}
	heads.push(hy < 0 ? [meta.feet[0], meta.feet[1] - 40] : [Math.round(xs.reduce((a, b) => a + b, 0) / xs.length), hy]);
}

// опорная точка кисти: самый передний (правый) пиксель не-плаща в полосе торса под головой
const hands = [];
for (let f = 0; f < COLS * ROWS; f++) {
	const ox = (f % COLS) * CW, oy = Math.floor(f / COLS) * CH, [hx, hy] = heads[f];
	let best = null;
	for (let y = hy + 11; y <= Math.min(CH - 1, hy + 28); y++) for (let x = CW - 1; x >= 0; x--) {
		const v = base.px[(oy + y) * base.w + ox + x];
		if ((v >>> 24) && !CLOAK.has(hex(v))) { if (!best || x > best[0]) best = [x, y]; break; }
	}
	hands.push(best || [hx + 6, hy + 18]);
}

// классы цветов исходной одежды
const CLASS = {
	"#0d1117": "black0", "#151a20": "black1", "#171b21": "black1", "#07020e": "black0",
	"#66503d": "tan1", "#7e6247": "tan2", "#a87a5c": "tan3", "#4b3a2e": "leather1", "#332c27": "leather0", "#2a2420": "leather0",
	"#2e333c": "steel0", "#293d45": "steel1", "#405660": "steel2",
	"#c99a78": "skin",
	"#8e3b36": "cloak2", "#7c3533": "cloak1", "#5a2a2e": "cloak0", "#492a32": "cloakD",
};
const SETS = {
	traveler: {},
	warrior: {
		black0: "#171a1f", black1: "#262b31", tan1: "#6d757b", tan2: "#9aa3a6", tan3: "#c3cbc8",
		leather1: "#4b3a2e", leather0: "#2a2420", steel0: "#3b434b", steel1: "#4d575e", steel2: "#6f7b80",
		cloak2: "#6b2226", cloak1: "#57191f", cloak0: "#3d1519", cloakD: "#2a0f13",
	},
	mage: {
		black0: "#0e1428", black1: "#18213d", tan1: "#5f6f94", tan2: "#8c9cc0", tan3: "#c4cde3",
		leather1: "#3a2f42", leather0: "#251f2e", steel0: "#22305a", steel1: "#2d3f70", steel2: "#4a5f96",
		cloak2: "#2b3f7a", cloak1: "#22336a", cloak0: "#1a2650", cloakD: "#121b3b",
	},
};

function isCloak(v) { return (v >>> 24) && CLOAK.has(hex(v)); }
function layer(setName, wantCloak) {
	const set = SETS[setName], o = new P.Buf(base.w, base.h);
	for (let i = 0; i < base.px.length; i++) {
		const v = base.px[i];
		if (!(v >>> 24) || isCloak(v) !== wantCloak) continue;
		const cls = CLASS[hex(v)];
		o.px[i] = cls && set[cls] ? ph(set[cls]) : v;
	}
	if (setName === "warrior" && wantCloak) {
		// короткий плащ: срезаем низ ниже колен (кроме шарфа на груди)
		for (let f = 0; f < COLS * ROWS; f++) {
			const ox = (f % COLS) * CW, oy = Math.floor(f / COLS) * CH, cut = heads[f][1] + 30;
			for (let y = cut; y < CH; y++) for (let x = 0; x < CW; x++) o.px[(oy + y) * o.w + ox + x] = 0;
		}
	}
	if (setName === "mage" && wantCloak) {
		// серебряная кайма по краю одеяния
		const edge = [];
		for (let y = 1; y < o.h - 1; y++) for (let x = 1; x < o.w - 1; x++) {
			const i = y * o.w + x;
			if (!(o.px[i] >>> 24)) continue;
			if (!(o.px[i + o.w] >>> 24) || !(o.px[i - 1] >>> 24) || !(o.px[i + 1] >>> 24)) edge.push(i);
		}
		for (const i of edge) o.px[i] = ph("#7486b0");
	}
	return o;
}
// руны мага: редкие пиксели внутри одеяния (стабильные между кадрами — по координате внутри ячейки)
function runes() {
	const cloak = layer("mage", true), o = new P.Buf(base.w, base.h);
	for (let y = 2; y < o.h - 2; y++) for (let x = 2; x < o.w - 2; x++) {
		const i = y * o.w + x;
		if (!(cloak.px[i] >>> 24) || hex(cloak.px[i]) === "#7486b0") continue;
		const cx = x % CW, cy = y % CH;
		const inside = (cloak.px[i - 2] >>> 24) && (cloak.px[i + 2] >>> 24) && (cloak.px[i - 2 * o.w] >>> 24) && (cloak.px[i + 2 * o.w] >>> 24);
		if (inside && ((cx * 7 + cy * 13) % 23 === 0 || (cx * 5 + cy * 11) % 41 === 0)) o.px[i] = ph("#8fe9ff");
	}
	return o;
}
for (const s of Object.keys(SETS)) {
	save(layer(s, false), path.join(HERO, `body_${s}.png`));
	save(layer(s, true), path.join(HERO, `cloak_${s}.png`));
}
save(runes(), path.join(HERO, "runes_mage.png"));
const layersMeta = Object.assign({}, meta, {
	source: meta.source + "; этап 05: следы клинка стёрты, слои тело/плащ, комплекты traveler/warrior/mage",
	heads, hands, layers: ["body", "cloak", "runes"], sets: Object.keys(SETS),
});
fs.writeFileSync(path.join(HERO, "hero_layers.json"), JSON.stringify(layersMeta, null, 1));
console.log("saved hero_layers.json");

// превью комплектов (для проверки глазами): idle, run, attack, air_attack
{
	const prev = [];
	for (const s of Object.keys(SETS)) {
		const b = layer(s, false), c = layer(s, true);
		for (const f of [0, 6, 23, 24, 43, 47]) {
			const cell = new P.Buf(CW, CH);
			const ox = (f % COLS) * CW, oy = Math.floor(f / COLS) * CH;
			for (let y = 0; y < CH; y++) for (let x = 0; x < CW; x++) {
				const i = (oy + y) * base.w + ox + x;
				const v = c.px[i] >>> 24 ? c.px[i] : b.px[i];
				if (v >>> 24) cell.px[y * CW + x] = v;
			}
			cell.px[heads[f][1] * CW + heads[f][0]] = ph("#ff00ff");
			cell.px[hands[f][1] * CW + hands[f][0]] = ph("#00ff00");
			prev.push({ buf: cell, label: s[0] + f, scale: 3 });
		}
	}
	const pd = path.join(ROOT, "assets/adapted/_preview");
	fs.mkdirSync(pd, { recursive: true });
	P.save(P.sheet(prev, { cols: 6 }), path.join(pd, "hero_sets_preview.png"));
}

// ================================================================ 2–3. ИКОНКИ И ОРУЖИЕ
const luma = (c) => (0.299 * c[0] + 0.587 * c[1] + 0.114 * c[2]) / 255;
const mix = (a, b, t) => a.map((x, i) => Math.round(x + (b[i] - x) * t));
function rampAt(r, t) { t = Math.min(Math.max(t, 0), 1) * (r.length - 1); const i = Math.min(Math.floor(t), r.length - 2); return mix(r[i], r[i + 1], t - i); }
function ramp(buf, rmp) {
	const o = new P.Buf(buf.w, buf.h);
	let mn = 1, mx = 0;
	for (const v of buf.px) if (v >>> 24) { const l = luma(unpack(v)); mn = Math.min(mn, l); mx = Math.max(mx, l); }
	for (let i = 0; i < buf.px.length; i++) {
		const v = buf.px[i] >>> 0;
		if (!(v >>> 24)) continue;
		const c = rampAt(rmp, mx > mn ? (luma(unpack(v)) - mn) / (mx - mn) : 0.5);
		o.px[i] = pack(c[0], c[1], c[2], v >>> 24);
	}
	return o;
}
const R = (l) => l.map(h2);
const STEEL = R(["16191f", "2b3138", "4b555c", "7d878a", "b3bcb8", "e4ebe6"]);
const GOLD = R(["332c27", "66503d", "8f6a3f", "be8544", "e0b070", "f2d9a6"]);
const BLUE = R(["0e1428", "1a2650", "2b3f7a", "4a5f96", "8c9cc0", "d6def0"]);
const CRIMSON = R(["1a0c0e", "3d1519", "6b2226", "9a3a33", "c8644e", "e8a08a"]);
const AETHER = R(["10302f", "1f5550", "2f8079", "48a59b", "68bfb4", "a6e3d6", "e4fff6"]);
const FIRE = R(["2a0d08", "6b2210", "b0421a", "e07a2a", "f4b860", "fff0c8"]);
const VIOLET = R(["140f1c", "2a1f3d", "48336b", "6e52a0", "9d86c9", "d2c5ec"]);
const PARCH = R(["3a2f24", "6b5843", "a08a6c", "cdbb98", "ece0c4"]);
const icon = (file) => P.load(path.join(ICONS, file + ".png"));

const ITEM_ICONS = {
	wanderer_dagger: ["W_Dagger002", STEEL],
	knight_sword: ["W_Sword003", STEEL.slice(0, 4).concat(GOLD.slice(4))],
	long_spear: ["W_Spear004", STEEL.slice(0, 2).concat(GOLD.slice(1, 3), STEEL.slice(3))],
	warrior_set: ["A_Armor04", STEEL.slice(0, 3).concat(CRIMSON.slice(2, 4), STEEL.slice(4))],
	mage_set: ["A_Clothing02", BLUE],
	novice_grimoire: ["W_Book02", R(["14110e", "3a2f24", "66503d", "a08a6c", "68bfb4", "e4fff6"])],
	breath_amulet: ["Ac_Necklace03", GOLD.slice(0, 3).concat(AETHER.slice(3))],
	third_sky_ring: ["Ac_Ring02", STEEL.slice(0, 3).concat(AETHER.slice(4))],
	fireball: ["S_Fire02", FIRE],
	ricochet_orb: ["S_Magic03", VIOLET.slice(0, 3).concat(AETHER.slice(4))],
	cipher_page: ["I_Scroll02", PARCH],
	coin_pouch: ["I_GoldCoin", GOLD],
	gold_coin: ["I_GoldCoin", GOLD],
	merchant_token: ["I_BronzeCoin", GOLD],
};
for (const [id, [file, rmp]] of Object.entries(ITEM_ICONS)) save(ramp(icon(file), rmp), path.join(OUT_UI, id + ".png"));

// мешочек с монетами: кожаный кошель (рисуется кодом) + монеты из иконки
{
	const o = new P.Buf(34, 34);
	const L = R(["1d140e", "3a2a1c", "5e4430", "84603f", "a88259"]);
	for (let y = 0; y < 34; y++) for (let x = 0; x < 34; x++) {
		const dx = (x - 17) / 12, dy = (y - 21) / 10;
		if (dx * dx + dy * dy <= 1 && y > 10) {
			const t = 0.85 - 0.6 * ((dx + 1) / 2) * 0.6 - (y - 11) / 40;
			const c = rampAt(L, t);
			o.px[y * 34 + x] = pack(c[0], c[1], c[2]);
		}
	}
	// горловина и завязка
	for (let x = 12; x <= 22; x++) for (let y = 8; y <= 11; y++) { const c = rampAt(L, y === 8 ? 0.9 : 0.55); o.px[y * 34 + x] = pack(c[0], c[1], c[2]); }
	for (let x = 11; x <= 23; x++) { const c = GOLD[3]; o.px[12 * 34 + x] = pack(c[0], c[1], c[2]); }
	// контур
	const out = new P.Buf(34, 34);
	for (let i = 0; i < o.px.length; i++) out.px[i] = o.px[i];
	for (let y = 1; y < 33; y++) for (let x = 1; x < 33; x++) {
		const i = y * 34 + x;
		if (o.px[i] >>> 24) continue;
		if ((o.px[i - 1] | o.px[i + 1] | o.px[i - 34] | o.px[i + 34]) >>> 24) out.px[i] = pack(10, 8, 6);
	}
	// монета на кошеле
	const coin = ramp(icon("I_GoldCoin"), GOLD);
	const small = P.resize(coin, 14, 14, { mode: true });
	for (let y = 0; y < 14; y++) for (let x = 0; x < 14; x++) { const v = small.px[y * 14 + x]; if (v >>> 24) out.px[(19 + y) * 34 + 18 + x] = v; }
	save(out, path.join(OUT_UI, "coin_pouch.png"));
}

// оружие в руке: иконка (диагональ ↗) поворачивается на 45° к горизонтали «→» и уменьшается
function weaponSprite(file, rmp, len) {
	const src = ramp(icon(file), rmp);
	// поворот на +45° (клинок смотрит вправо, рукоять слева), выборка ближайшим соседом
	const n = 48, rot = new P.Buf(n, n), c0 = 17, cn = n / 2, a = Math.PI / 4;
	for (let y = 0; y < n; y++) for (let x = 0; x < n; x++) {
		const dx = x - cn, dy = y - cn;
		const sx = Math.round(c0 + dx * Math.cos(a) - dy * Math.sin(a)), sy = Math.round(c0 + dx * Math.sin(a) + dy * Math.cos(a));
		if (sx >= 0 && sy >= 0 && sx < 34 && sy < 34) rot.px[y * n + x] = src.px[sy * 34 + sx];
	}
	const t = P.trim(rot, 0);
	const h = Math.max(3, Math.round(t.h * len / t.w));
	const r = P.resize(t, len, h, { mode: true });
	// этап 05, правка: после поворота клинок смотрел влево — зеркалим, чтобы остриё было справа (вперёд)
	const m = new P.Buf(r.w, r.h);
	for (let y = 0; y < r.h; y++) for (let x = 0; x < r.w; x++) m.px[y * r.w + x] = r.px[y * r.w + (r.w - 1 - x)];
	return m;
}
save(weaponSprite("W_Dagger002", STEEL, 13), path.join(OUT_W, "wanderer_dagger.png"));
save(weaponSprite("W_Sword003", STEEL.slice(0, 4).concat(GOLD.slice(4)), 24), path.join(OUT_W, "knight_sword.png"));
save(weaponSprite("W_Spear004", STEEL.slice(0, 2).concat(GOLD.slice(1, 3), STEEL.slice(3)), 40), path.join(OUT_W, "long_spear.png"));

// ================================================================ 4. ЭФФЕКТЫ
// Огненный шар: 4 кадра 24×16, ядро + языки пламени, хвост влево
function fireball(rmp, w = 24, h = 16, frames = 4, seed = 3) {
	const o = new P.Buf(w * frames, h);
	let s = seed;
	const rnd = () => ((s = (s * 1103515245 + 12345) >>> 0) / 4294967296);
	for (let f = 0; f < frames; f++) for (let y = 0; y < h; y++) for (let x = 0; x < w; x++) {
		const cx = w - 8, cy = h / 2, dx = x - cx, dy = (y - cy) * 1.15;
		const r = Math.sqrt(dx * dx + dy * dy);
		// хвост: вытянутая влево область, колышется по кадрам
		const tail = dx < 0 ? Math.abs(dy + Math.sin(f * 1.6 + x * 0.45) * 1.6) < (6 + dx * 0.32) : false;
		let t = -1;
		if (r < 6.5) t = 1 - r / 7.5;
		else if (tail) t = 0.25 + Math.max(0, 0.35 + dx / 40) * (rnd() * 0.5 + 0.5);
		if (t < 0) continue;
		t = Math.min(1, t + (rnd() - 0.5) * 0.15);
		const c = rampAt(rmp, 0.2 + t * 0.8);
		o.px[y * o.w + f * w + x] = pack(c[0], c[1], c[2], t < 0.3 ? 200 : 255);
	}
	return o;
}
save(fireball(FIRE), path.join(OUT_FX, "fireball.png"));
// снаряд босса: крупнее, 3 кадра 40×26 (фаза 1 — оранжевый, фаза 2 — синий)
save(fireball(FIRE, 40, 26, 4, 11), path.join(OUT_FX, "boss_fireball.png"));
save(fireball(R(["0a1030", "1a2f80", "2f5fd0", "5aa0ff", "a8dcff", "f0fbff"]), 40, 26, 4, 17), path.join(OUT_FX, "boss_fireball_blue.png"));

// сфера рикошета: 4 кадра 14×14, холодная фиолетово-голубая с вращающимся бликом
{
	const w = 14, o = new P.Buf(w * 4, w);
	const RM = R(["1b1240", "3b2a80", "6e52c0", "8fb8ff", "d8f0ff"]);
	for (let f = 0; f < 4; f++) for (let y = 0; y < w; y++) for (let x = 0; x < w; x++) {
		const dx = x - 6.5, dy = y - 6.5, r = Math.sqrt(dx * dx + dy * dy);
		if (r > 6.2) continue;
		const ang = Math.atan2(dy, dx) + f * Math.PI / 2;
		let t = 1 - r / 6.5 + 0.25 * Math.max(0, Math.cos(ang));
		if (r > 5.2) t = 0.15;
		const c = rampAt(RM, Math.min(1, t));
		o.px[y * o.w + f * w + x] = pack(c[0], c[1], c[2]);
	}
	save(o, path.join(OUT_FX, "ricochet_orb.png"));
}

// столб синего пламени: 6 кадров 28×160, языки вверх, бело-голубой центр
{
	const w = 28, h = 160, o = new P.Buf(w * 6, h);
	const RM = R(["0a1030", "14246a", "2448b8", "3f7ef0", "8cc8ff", "e8fbff"]);
	let s = 7;
	const rnd = () => ((s = (s * 1103515245 + 12345) >>> 0) / 4294967296);
	for (let f = 0; f < 6; f++) for (let y = 0; y < h; y++) {
		const k = y / h; // 0 — верх, 1 — пол
		const half = 4 + 9 * Math.pow(k, 0.6) + Math.sin(y * 0.18 + f * 1.3) * 2.2;
		for (let x = 0; x < w; x++) {
			const dx = Math.abs(x - w / 2 + 0.5 + Math.sin(y * 0.09 - f) * 1.5);
			if (dx > half) continue;
			let t = 1 - dx / half;
			t = t * (0.55 + 0.45 * k) + (rnd() - 0.5) * 0.2;
			if (k < 0.2) t *= k / 0.2 + 0.2;
			if (t < 0.08) continue;
			const c = rampAt(RM, Math.min(1, t));
			o.px[y * o.w + f * w + x] = pack(c[0], c[1], c[2], t < 0.25 ? 170 : 255);
		}
	}
	save(o, path.join(OUT_FX, "blue_pillar.png"));
}

// знак на полу (предупреждение о столбе): 48×12, эллипс с рунными штрихами
{
	const w = 48, h = 12, o = new P.Buf(w, h);
	for (let y = 0; y < h; y++) for (let x = 0; x < w; x++) {
		const dx = (x - 23.5) / 23, dy = (y - 5.5) / 5.5, r = dx * dx + dy * dy;
		if (r > 1) continue;
		const ring = r > 0.72, glyph = !ring && ((x * 3 + y * 5) % 7 === 0) && r < 0.5;
		if (ring) o.px[y * w + x] = ph("#8cc8ff", 255);
		else if (glyph) o.px[y * w + x] = ph("#e8fbff", 255);
		else o.px[y * w + x] = ph("#3f7ef0", 90);
	}
	save(o, path.join(OUT_FX, "pillar_sigil.png"));
}

// кольцо под ногами в третьем прыжке: 4 кадра 32×10 — расходящийся эллипс
{
	const w = 32, h = 10, o = new P.Buf(w * 4, h);
	for (let f = 0; f < 4; f++) {
		const rx = 7 + f * 3, ry = 2 + f * 0.8;
		for (let y = 0; y < h; y++) for (let x = 0; x < w; x++) {
			const dx = (x - 15.5) / rx, dy = (y - 4.5) / ry, r = Math.sqrt(dx * dx + dy * dy);
			if (Math.abs(r - 1) < 0.22) o.px[y * o.w + f * w + x] = ph(f < 2 ? "#e4fff6" : "#68bfb4", 255 - f * 50);
		}
	}
	save(o, path.join(OUT_FX, "air_ring.png"));
}

// магический круг каста: 48×48, два кольца со знаками латиницы (шифр проступает в бою)
{
	const w = 48, o = new P.Buf(w, w);
	for (let y = 0; y < w; y++) for (let x = 0; x < w; x++) {
		const dx = x - 23.5, dy = y - 23.5, r = Math.sqrt(dx * dx + dy * dy);
		if (Math.abs(r - 22) < 0.8 || Math.abs(r - 15) < 0.7) o.px[y * w + x] = ph("#ffffff", 255);
		else if (r > 16 && r < 21) {
			const a = Math.atan2(dy, dx), seg = Math.floor((a + Math.PI) / (Math.PI * 2) * 16);
			if ((seg % 2 === 0) && ((x + y + seg) % 3 === 0)) o.px[y * w + x] = ph("#ffffff", 200);
		}
	}
	save(o, path.join(OUT_FX, "cast_circle.png"));
}
console.log("ADAPT_STAGE05 OK");
