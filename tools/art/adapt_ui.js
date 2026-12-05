// Этап 04: интерфейс из готовых CC0-наборов, перекрашенный под палитру Dies Iudici.
//   Kenney «Fantasy UI Borders» (CC0)      → рамки окон, слотов, ячеек, разделители
//   Kenney «UI pack: RPG extension» (CC0)  → полосы Vita/Aether/Stamina, кнопки, курсор-меч
//   «496 pixel art icons» H. Lazarini (CC0) → иконки предметов и навыков
// Оригиналы: assets/external/unpacked/ (не изменяются). Результат: assets/adapted/ui/.
// Запуск: node tools/art/adapt_ui.js   (нужен codixel: ~/.claude/skills/codixel/core/pixel.js)
const fs = require("fs");
const path = require("path");
const P = require(path.join(process.env.USERPROFILE || process.env.HOME, ".claude/skills/codixel/core/pixel.js"));

const ROOT = path.resolve(__dirname, "../..");
const SRC = path.join(ROOT, "assets/external/unpacked");
const OUT = path.join(ROOT, "assets/adapted/ui");
const load = (p) => P.load(path.join(SRC, p));
function save(buf, rel) {
	const f = path.join(OUT, rel);
	fs.mkdirSync(path.dirname(f), { recursive: true });
	P.save(buf, f);
	console.log("saved ui/" + rel, buf.w + "x" + buf.h);
}

const h2 = (h) => [0, 2, 4].map((i) => parseInt(h.slice(i, i + 2), 16));
const unpack = (v) => [v & 255, (v >>> 8) & 255, (v >>> 16) & 255, v >>> 24];
const luma = (c) => (0.299 * c[0] + 0.587 * c[1] + 0.114 * c[2]) / 255;
const mix = (a, b, t) => a.map((x, i) => Math.round(x + (b[i] - x) * t));
const rgba = (c, a) => ((P.col(c) & 0x00ffffff) | ((a & 255) << 24)) >>> 0;
function rampAt(ramp, t) {
	t = Math.min(Math.max(t, 0), 1) * (ramp.length - 1);
	const i = Math.min(Math.floor(t), ramp.length - 2);
	return mix(ramp[i], ramp[i + 1], t - i);
}
const R = (list) => list.map(h2);
const GOLD = R(["332c27", "66503d", "8f6a3f", "be8544", "e0b070", "f2d9a6"]);
const DARK = R(["0a0908", "14110e", "1d1915", "2a241d", "3a3226"]);
const AETHER = R(["10302f", "1f5550", "2f8079", "48a59b", "68bfb4", "a6e3d6", "e4fff6"]);
const CRIMSON = R(["1a0c0e", "3d1519", "6b2226", "9a3a33", "c8644e", "e8a08a"]);
const AMBER = R(["2a1e12", "5a3d1f", "8f6a3f", "be8544", "e0b070"]);
const STEEL = R(["16191f", "2b3138", "4b555c", "7d878a", "b3bcb8", "e4ebe6"]);
const VIOLET = R(["140f1c", "2a1f3d", "48336b", "6e52a0", "9d86c9", "d2c5ec"]);
const PARCH = R(["3a2f24", "6b5843", "a08a6c", "cdbb98", "ece0c4"]);
const STONE = R(["0d151b", "1b252b", "293d45", "405660", "59777b", "8ba39f"]);

// Перекраска по яркости в одну рампу (с сохранением альфы)
function ramp(buf, rmp, lo = 0, hi = 1) {
	const o = new P.Buf(buf.w, buf.h);
	let mn = 1, mx = 0;
	for (const v of buf.px) if (v >>> 24) { const l = luma(unpack(v)); mn = Math.min(mn, l); mx = Math.max(mx, l); }
	for (let i = 0; i < buf.px.length; i++) {
		const v = buf.px[i] >>> 0;
		if (!(v >>> 24)) continue;
		const t = mx > mn ? (luma(unpack(v)) - mn) / (mx - mn) : 0.5;
		o.px[i] = rgba(rampAt(rmp, lo + t * (hi - lo)), v >>> 24);
	}
	return o;
}
// Иконка: цветные пиксели — в рампу, контур (почти чёрный) — тёмный, без изменений альфы
function icon(file, rmp, lo = 0.05, hi = 1) {
	return ramp(load("496_RPG_icons/" + file + ".png"), rmp, lo, hi);
}
// Рамка Kenney: заливка из силуэта panel-N (тёмная, полупрозрачная) + линия border-N (золото с бликом сверху)
function frame(n, fillA = 236, kind = "Default") {
	const D = `kenney_fantasy-ui-borders/PNG/${kind}/`;
	const id = String(n).padStart(3, "0");
	const fill = load(D + `Panel/panel-${id}.png`), line = load(D + `Border/panel-border-${id}.png`);
	const o = new P.Buf(fill.w, fill.h);
	for (let y = 0; y < o.h; y++) for (let x = 0; x < o.w; x++) {
		const i = y * o.w + x;
		if (line.px[i] >>> 24) o.px[i] = rgba(rampAt(GOLD, 0.85 - 0.45 * (y / o.h)), 255);
		else if (fill.px[i] >>> 24) o.px[i] = rgba(rampAt(DARK, 0.25 + 0.35 * (1 - y / o.h)), fillA);
	}
	return o;
}
// Три куска горизонтальной полосы (левый, середина, правый) → одна текстура для 9-slice
function bar(color, rmp) {
	const D = "UIpack_RPG/PNG/";
	const l = load(D + `bar${color}_horizontalLeft.png`), m = load(D + `bar${color}_horizontalMid.png`), r = load(D + `bar${color}_horizontalRight.png`);
	const o = new P.Buf(l.w + m.w + r.w, m.h);
	o.sprite(l, 0, 0); o.sprite(m, l.w, 0); o.sprite(r, l.w + m.w, 0);
	return ramp(o, rmp);
}

// ---------------------------------------------------------------- рамки
save(frame(3), "frames/window.png");          // окна: двойная линия
save(frame(2, 220), "frames/slot.png");       // слоты навыков, ячейки HUD
save(frame(18, 210), "frames/cell.png");      // ячейки инвентаря
save(frame(8, 230), "frames/plate.png");      // табличка имени, подсказки
save(frame(3, 236, "Double"), "frames/window_double.png");
{
	const d = load("kenney_fantasy-ui-borders/PNG/Default/Divider Fade/divider-fade-002.png");
	save(ramp(d, GOLD, 0.3, 0.9), "frames/divider.png");
}

// ---------------------------------------------------------------- полосы, кнопки, курсор
{ // у Kenney подложка полупрозрачная — делаем плотной, иначе полоса теряется на фоне
	const b = bar("Back", DARK);
	for (let i = 0; i < b.px.length; i++) if (b.px[i] >>> 24) b.px[i] = ((b.px[i] & 0x00ffffff) | (235 << 24)) >>> 0;
	save(b, "bars/back.png");
}
save(ramp(bar("Red", CRIMSON), CRIMSON, 0.1, 0.72), "bars/vita.png");
save(bar("Green", AETHER), "bars/aether.png");  // у синей полосы в наборе нет файла horizontalMid
save(bar("Yellow", AMBER), "bars/stamina.png");
save(bar("Red", STONE.concat(AETHER.slice(4))), "bars/boss.png");
save(ramp(load("UIpack_RPG/PNG/buttonLong_brown.png"), DARK.concat(GOLD.slice(2, 4))), "buttons/long.png");
save(ramp(load("UIpack_RPG/PNG/buttonLong_brown_pressed.png"), DARK.concat(GOLD.slice(2, 4))), "buttons/long_pressed.png");
save(ramp(load("UIpack_RPG/PNG/buttonLong_brown.png"), R(["14110e", "2a241d", "4b3e33", "8f6a3f", "e0b070", "f2d9a6"])), "buttons/long_hover.png");
save(ramp(load("UIpack_RPG/PNG/cursorSword_silver.png"), STEEL), "cursor_sword.png");

// ---------------------------------------------------------------- иконки (34×34)
const ICONS = {
	mephirite: ["I_Crystal01", AETHER, 0.05, 1],
	noctarium: ["I_Amethist", VIOLET, 0.05, 1],
	custos_shard: ["I_Crystal03", STONE.concat(AETHER.slice(5)), 0.05, 1],
	bandage: ["I_Fabric", PARCH, 0.0, 1],
	old_blade: ["W_Dagger003", STEEL, 0.0, 1],
	tinder: ["I_Torch01", AMBER, 0.0, 1],
	journal: ["I_Book", R(["14110e", "3a2f24", "66503d", "a08a6c", "ece0c4"]), 0.0, 1],
	note: ["I_Scroll02", PARCH, 0.0, 1],
	formula: ["I_Scroll", PARCH, 0.0, 1],
	sigillum_antiquum: ["Ac_Medal03", GOLD, 0.0, 1],
	clavis_aetheris: ["I_Key01", GOLD.slice(0, 4).concat(AETHER.slice(4)), 0.0, 1],
	aether_orb: ["S_Water07", AETHER, 0.0, 1],
	noctis: ["S_Shadow02", VIOLET, 0.0, 1],
	empty_slot: ["S_Light03", DARK.concat(STONE.slice(2, 4)), 0.0, 1],
};
for (const [id, [file, rmp, lo, hi]] of Object.entries(ICONS)) save(icon(file, rmp, lo, hi), `icons/${id}.png`);
