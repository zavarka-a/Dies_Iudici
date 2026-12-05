// Комплекты брони второго акта (этап 07): перекраска слоёв героя traveler по классам цветов
// (те же классы, что в adapt_stage05.js) + отличия силуэта:
//   pilgrim — светло-серое одеяние, коричневый пояс, короткий плащ (срезан ниже пояса);
//   guard   — светлый металл, бордовая ткань, золотая кайма по краю плаща (короткий);
//   choir   — длинное светлое одеяние, потускневшая золотая кайма, тёмные руны (в самом листе).
//   node tools/art/make_act2_armor.js → assets/adapted/characters/player/{body,cloak}_{pilgrim,guard,choir}.png
const fs = require("fs"), path = require("path");
const P = require(path.join(process.env.USERPROFILE || process.env.HOME, ".claude/skills/codixel/core/pixel.js"));
const HERO = path.resolve(__dirname, "../../assets/adapted/characters/player");
const unpack = (v) => [v & 255, (v >>> 8) & 255, (v >>> 16) & 255, v >>> 24];
const pack = (r, g, b, a = 255) => ((a << 24) | (b << 16) | (g << 8) | r) >>> 0;
const hex = (v) => "#" + unpack(v).slice(0, 3).map((x) => x.toString(16).padStart(2, "0")).join("");
const ph = (h) => { const c = [0, 2, 4].map((i) => parseInt(h.slice(1 + i, 3 + i), 16)); return pack(c[0], c[1], c[2]); };
const meta = JSON.parse(fs.readFileSync(path.join(HERO, "hero_layers.json"), "utf8"));
const [CW, CH] = meta.cell, COLS = meta.cols;
const CLASS = {
	"#0d1117": "black0", "#151a20": "black1", "#171b21": "black1", "#07020e": "black0",
	"#66503d": "tan1", "#7e6247": "tan2", "#a87a5c": "tan3", "#4b3a2e": "leather1", "#332c27": "leather0", "#2a2420": "leather0",
	"#2e333c": "steel0", "#293d45": "steel1", "#405660": "steel2", "#c99a78": "skin",
	"#8e3b36": "cloak2", "#7c3533": "cloak1", "#5a2a2e": "cloak0", "#492a32": "cloakD",
};
const SETS = {
	pilgrim: { body: { black0: "#2b2d31", black1: "#3c3f44", tan1: "#8d8f92", tan2: "#b3b4b4", tan3: "#d6d5d0", leather1: "#6a4a2e", leather0: "#4a3220", steel0: "#55585c", steel1: "#6c7074", steel2: "#8e9296" },
		cloak: { cloak2: "#a6a6a2", cloak1: "#8e8e8a", cloak0: "#6e6e6c", cloakD: "#545452" }, cut: 22 },
	guard: { body: { black0: "#3a3f46", black1: "#535a62", tan1: "#9aa2a8", tan2: "#c4cbd0", tan3: "#e4e8ea", leather1: "#6b2a2e", leather0: "#4a1b1f", steel0: "#8a939a", steel1: "#a7b0b6", steel2: "#cfd6da" },
		cloak: { cloak2: "#7a2228", cloak1: "#641a20", cloak0: "#4a1418", cloakD: "#33101a" }, cut: 30, rim: "#c8a050" },
	choir: { body: { black0: "#5d5a54", black1: "#77736b", tan1: "#bdb6a8", tan2: "#dcd6c8", tan3: "#f1ede3", leather1: "#8a7148", leather0: "#5f4c30", steel0: "#9a8e74", steel1: "#b4a684", steel2: "#d0c29a" },
		cloak: { cloak2: "#ece7da", cloak1: "#d8d2c2", cloak0: "#bdb6a4", cloakD: "#9d9684" }, rim: "#a88a4e", runes: "#3a3248" },
};
function layer(src, map) {
	const o = new P.Buf(src.w, src.h);
	for (let i = 0; i < src.px.length; i++) {
		const v = src.px[i]; if (!(v >>> 24)) continue;
		const cls = CLASS[hex(v)]; o.px[i] = cls && map[cls] ? ph(map[cls]) : v;
	}
	return o;
}
const heads = meta.heads;
for (const name of Object.keys(SETS)) {
	const s = SETS[name];
	const body = layer(P.load(path.join(HERO, "body_traveler.png")), s.body);
	const cloak = layer(P.load(path.join(HERO, "cloak_traveler.png")), s.cloak);
	const frames = (cloak.w / CW) * (cloak.h / CH);
	if (s.cut) for (let f = 0; f < frames; f++) {   // короткий плащ
		const ox = (f % COLS) * CW, oy = Math.floor(f / COLS) * CH, cut = heads[f][1] + s.cut;
		for (let y = cut; y < CH; y++) for (let x = 0; x < CW; x++) cloak.px[(oy + y) * cloak.w + ox + x] = 0;
	}
	if (s.rim) {
		const edge = [];
		for (let y = 1; y < cloak.h - 1; y++) for (let x = 1; x < cloak.w - 1; x++) {
			const i = y * cloak.w + x; if (!(cloak.px[i] >>> 24)) continue;
			if (!(cloak.px[i + cloak.w] >>> 24) || !(cloak.px[i - 1] >>> 24) || !(cloak.px[i + 1] >>> 24)) edge.push(i);
		}
		for (const i of edge) cloak.px[i] = ph(s.rim);
	}
	if (s.runes) for (let y = 2; y < cloak.h - 2; y++) for (let x = 2; x < cloak.w - 2; x++) {
		const i = y * cloak.w + x; if (!(cloak.px[i] >>> 24) || hex(cloak.px[i]) === s.rim) continue;
		const inside = (cloak.px[i - 2] >>> 24) && (cloak.px[i + 2] >>> 24) && (cloak.px[i - 2 * cloak.w] >>> 24) && (cloak.px[i + 2 * cloak.w] >>> 24);
		const cx = x % CW, cy = y % CH;
		if (inside && ((cx * 7 + cy * 13) % 29 === 0)) cloak.px[i] = ph(s.runes);
	}
	P.save(body, path.join(HERO, `body_${name}.png`));
	P.save(cloak, path.join(HERO, `cloak_${name}.png`));
	if (!meta.sets.includes(name)) meta.sets.push(name);
}
fs.writeFileSync(path.join(HERO, "hero_layers.json"), JSON.stringify(meta, null, 1));
// превью
const prev = new P.Buf(CW * 3 * 2, CH);
let x = 0;
for (const name of Object.keys(SETS)) for (const f of [0, 24]) {
	const b = P.load(path.join(HERO, `body_${name}.png`)), c = P.load(path.join(HERO, `cloak_${name}.png`));
	const ox = (f % COLS) * CW, oy = Math.floor(f / COLS) * CH;
	for (let yy = 0; yy < CH; yy++) for (let xx = 0; xx < CW; xx++) {
		const i = (oy + yy) * b.w + ox + xx; const v = c.px[i] >>> 24 ? c.px[i] : b.px[i];
		if (v >>> 24) prev.px[yy * prev.w + x + xx] = v;
	}
	x += CW;
}
P.save(prev.scaled(2), process.argv[2] || path.join(HERO, "../../../../tools/shots/act2_armor_preview.png"));
console.log("act2 armor OK", meta.sets.join(","));
