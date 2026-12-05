// Окружение второго акта (этап 07):
//  1) атласы земли — перекраска castle_terrain.png (та же раскладка 8×8, автотайл не меняется):
//     town_terrain (тёплый песчаник деревни), church_terrain (светлый мрамор собора), lab_terrain (холодный сланец).
//  2) дома и пропсы Gothicvania Town (CC0, ansimuz) → assets/adapted/environment/town/ (лёгкая перекраска в палитру).
//  3) фон собора (Gothicvania Church, CC0) → assets/adapted/environment/church/.
//   node tools/art/make_act2_env.js
const P = require(process.env.CODIXEL || "C:/Users/user/.claude/skills/codixel/core/pixel.js");
const fs = require("fs");
const U = "assets/external/unpacked/", ENV = "assets/adapted/environment/";
for (const d of ["town", "church"]) fs.mkdirSync(ENV + d, { recursive: true });
const lum = ([r, g, b]) => (0.3 * r + 0.59 * g + 0.11 * b) / 255;
function ramp(stops) { // stops: [[t, [r,g,b]], ...]
  return (t) => {
    for (let i = 1; i < stops.length; i++) if (t <= stops[i][0]) {
      const [t0, a] = stops[i - 1], [t1, b] = stops[i], k = (t - t0) / (t1 - t0);
      return a.map((v, j) => Math.round(v + (b[j] - v) * k));
    }
    return stops[stops.length - 1][1];
  };
}
function recolor(src, f, gain = 1.0) {
  const o = new P.Buf(src.w, src.h);
  for (let i = 0; i < src.px.length; i++) {
    const v = src.px[i]; if (!(v >>> 24)) continue;
    const c = P.unpack(v); const t = Math.min(1, lum(c) * gain);
    const n = f(t, c); o.px[i] = P.col([n[0], n[1], n[2], c[3] ?? 255]);
  }
  return o;
}
const castle = P.load(ENV + "terrain/castle_terrain.png");
P.save(recolor(castle, ramp([[0, [34, 26, 22]], [0.25, [92, 70, 52]], [0.5, [150, 120, 86]], [0.75, [196, 168, 122]], [1, [232, 214, 170]]]), 1.6), ENV + "terrain/town_terrain.png");
P.save(recolor(castle, ramp([[0, [40, 38, 44]], [0.25, [104, 100, 106]], [0.5, [164, 158, 156]], [0.75, [208, 202, 192]], [1, [240, 236, 226]]]), 1.7), ENV + "terrain/church_terrain.png");
P.save(recolor(castle, ramp([[0, [14, 18, 24]], [0.3, [36, 46, 54]], [0.6, [64, 82, 90]], [1, [120, 150, 156]]]), 1.4), ENV + "terrain/lab_terrain.png");

// дома и пропсы деревни: чуть теплее и мягче (состояние A); холодный вид C даёт CanvasModulate комнаты
const TP = U + "gothicvania-town-files/GothicVania-town-files/PNG/environment/";
const warm = (t, c) => [Math.min(255, c[0] * 1.04 + 6), Math.min(255, c[1] * 1.0 + 3), c[2] * 0.92];
for (const n of ["house-a", "house-b", "house-c", "street-lamp", "wagon", "crate-stack", "barrel", "sign", "well"])
  P.save(recolor(P.load(TP + "props-sliced/" + n + ".png"), warm), ENV + "town/" + n.replace("-", "_") + ".png");
P.save(recolor(P.load(TP + "layers/background.png"), warm), ENV + "town/town_far.png");
P.save(recolor(P.load(TP + "layers/middleground.png"), warm), ENV + "town/town_mid.png");

// собор: фон из набора Church (624×192 — три панели по 208 px) и колонна
const CP = U + "gothicvania_church_files/files/ENVIRONMENT/";
const bg = P.load(CP + "backgrounds.png");
for (let i = 0; i < 3; i++) {
  const o = new P.Buf(208, 192);
  for (let y = 0; y < 192; y++) for (let x = 0; x < 208; x++) o.px[y * 208 + x] = bg.px[y * bg.w + i * 208 + x];
  P.save(o, ENV + `church/church_bg_${i}.png`);
}
P.save(P.load(CP + "column.png"), ENV + "church/church_column.png");
console.log("act2 env OK");
