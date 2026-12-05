// Предметы второго акта (этап 07), нарисованные кодом (codixel pixel.js), свет сверху-слева:
//   node tools/art/make_act2_items.js
// Спрайты оружия (рукоять слева, клинок вправо, как у существующих): white_rose 26×7, censer_mace 24×11,
// bellringer_halberd 42×11, hospice_wand 20×7 → assets/adapted/weapons/
// Иконки 34×34 → assets/adapted/ui/icons/ : оружие, броня, аксессуары, гримуар, LUMEN/VINCULA/IMAGO,
// sister_ribbon, apostle_seal, cell_key, herb_bundle.
const P = require(process.env.CODIXEL || "C:/Users/user/.claude/skills/codixel/core/pixel.js");
const fs = require("fs");
const W = "assets/adapted/weapons/", I = "assets/adapted/ui/icons/";
fs.mkdirSync(W, { recursive: true });
const K = {
  out: [24, 18, 20], steel: [150, 160, 170], steelL: [214, 222, 228], steelD: [86, 94, 104],
  gold: [196, 152, 72], goldL: [240, 206, 120], goldD: [128, 92, 44], wood: [92, 62, 40], woodL: [130, 92, 58], woodD: [58, 38, 26],
  white: [236, 232, 220], rose: [230, 222, 214], roseD: [184, 172, 168], leaf: [70, 110, 70], brass: [170, 128, 60], brassL: [218, 176, 96],
  bronze: [140, 96, 52], bronzeL: [190, 140, 80], cloth: [196, 180, 140], clothD: [140, 124, 92], red: [150, 46, 46], redL: [196, 74, 70],
  blue: [70, 96, 160], blueL: [120, 150, 210], violet: [120, 96, 180], violetL: [180, 160, 240], light: [255, 244, 200], lightD: [240, 210, 130],
  meph: [70, 200, 190], mephL: [170, 250, 240], parch: [196, 176, 138], parchD: [150, 128, 96], ink: [60, 44, 32], chain: [150, 140, 190],
};
function outline(b, col = K.out) {
  const o = new P.Buf(b.w, b.h); o.px.set(b.px);
  for (let y = 0; y < b.h; y++) for (let x = 0; x < b.w; x++) {
    if (b.get(x, y) >>> 24) continue;
    for (const [dx, dy] of [[1, 0], [-1, 0], [0, 1], [0, -1]]) if (b.get(x + dx, y + dy) >>> 24) { o.pset(x, y, col); break; }
  }
  return o;
}
const save = (b, p) => P.save(b, p);

// ---------------------------------------------------------------- спрайты оружия
// Белая роза — рапира: тонкий клинок, чашечная гарда в виде розы
function rapier() {
  const b = new P.Buf(26, 7);
  b.rect(0, 3, 4, 4, K.woodD); b.rect(0, 3, 4, 3.5, K.wood);     // рукоять
  b.pset(4, 3, K.goldL); b.rect(4, 2, 5, 5, K.gold);               // перекрестье
  b.blob(6.5, 3.5, 2.4, K.roseD); b.blob(6.2, 3.2, 1.7, K.rose); b.pset(6, 3, K.white); b.pset(5, 5, K.leaf);
  b.rect(9, 3, 25, 4, K.steel); b.rect(9, 3, 24, 3.5, K.steelL); b.pset(25, 3, K.steelL);
  return b;
}
// Кадильная булава — тяжёлое навершие-кадило с прорезями
function mace() {
  const b = new P.Buf(24, 11);
  b.rect(0, 5, 13, 6, K.woodD); b.rect(0, 5, 13, 5.5, K.woodL); b.rect(3, 4, 4, 7, K.brass);
  b.rect(13, 4, 15, 7, K.brass);
  b.blob(18.5, 5.5, 4.6, K.bronze); b.blob(17.8, 4.8, 3.2, K.bronzeL);
  for (const [x, y] of [[17, 3], [20, 5], [18, 7], [21, 8]]) b.pset(x, y, K.goldD);
  b.rect(22, 4, 24, 7, K.brass); b.pset(23, 2, K.lightD); b.pset(22, 1, K.light);   // струйка дыма-огонька
  return b;
}
// Алебарда звонаря — длинное древко, лезвие-топор и крюк
function halberd() {
  const b = new P.Buf(42, 11);
  b.rect(0, 5, 34, 6, K.woodD); b.rect(0, 5, 34, 5.5, K.woodL);
  for (const x of [8, 20]) b.rect(x, 4, x + 2, 7, K.brass);
  b.poly([[31, 1], [37, 1], [38, 5], [37, 10], [31, 10], [33, 6]], K.steelD);
  b.poly([[32, 1], [36, 1], [37, 5], [33, 5]], K.steel); b.line(36, 2, 37, 8, K.steelL);
  b.rect(34, 5, 42, 6, K.steel); b.pset(41, 5, K.steelL);           // острие
  b.poly([[30, 6], [28, 9], [30, 9]], K.steelD);                      // крюк
  b.pset(25, 4, K.brassL); b.pset(25, 7, K.brassL);                   // колокольчик-кисть
  return b;
}
// Жезл приюта — светлое древко с мефиритовым набалдашником в оправе
function wand() {
  const b = new P.Buf(20, 7);
  b.rect(0, 3, 14, 4, K.cloth); b.rect(0, 3, 14, 3.5, K.white);
  b.rect(4, 2, 5, 5, K.gold); b.rect(14, 2, 16, 5, K.gold);
  b.blob(17.5, 3.5, 2.3, K.meph); b.pset(17, 3, K.mephL); b.pset(18, 2, K.mephL);
  return b;
}
save(rapier(), W + "white_rose.png");
save(mace(), W + "censer_mace.png");
save(halberd(), W + "bellringer_halberd.png");
save(wand(), W + "hospice_wand.png");

// ---------------------------------------------------------------- иконки
function icon(draw) { const b = new P.Buf(34, 34); draw(b); return outline(b); }
function diag(src) {   // спрайт оружия по диагонали иконки (снизу-слева вверх-вправо)
  const b = new P.Buf(34, 34); const L = src.w, c = Math.SQRT1_2;
  for (let y = 0; y < src.h; y++) for (let x = 0; x < src.w; x++) {
    const v = src.px[y * src.w + x]; if (!(v >>> 24)) continue;
    const s = Math.min(1, 30 / L) * 1.0; const u = (x - L / 2) * s, w = (y - src.h / 2);
    const px = 17 + (u * c - w * c) * 1.0, py = 17 + (-u * c - w * c) * 1.0;
    b.pset(px, py, v); b.pset(px + 0.5, py, v);
  }
  return outline(b);
}
const big = (src) => { const s = src.scaled(src.w < 22 ? 2 : 1); return s; };
save(diag(big(rapier())), I + "white_rose.png");
save(diag(big(mace())), I + "censer_mace.png");
save(diag(halberd()), I + "bellringer_halberd.png");
save(diag(big(wand())), I + "hospice_wand.png");

// броня: силуэт одеяния на «плечиках»
function robe(b, base, light, dark, trim, hood) {
  b.poly([[10, 8], [24, 8], [28, 30], [6, 30]], base);
  b.poly([[10, 8], [17, 8], [15, 30], [6, 30]], light);
  b.rect(6, 28, 28, 30, dark); b.rect(15, 9, 19, 30, trim);
  if (hood) b.blob(17, 8, 5, dark);
  b.rect(10, 6, 24, 9, dark);
}
save(icon((b) => { robe(b, K.cloth, K.white, K.clothD, K.parchD, true); b.line(12, 14, 12, 26, K.clothD); }), I + "pilgrim_robe.png");
save(icon((b) => {
  b.poly([[8, 9], [26, 9], [27, 30], [7, 30]], K.steelD); b.poly([[8, 9], [17, 9], [16, 30], [7, 30]], K.steel);
  b.rect(5, 7, 12, 13, K.steelL); b.rect(22, 7, 29, 13, K.steel); b.rect(16, 10, 18, 28, K.gold); b.rect(12, 17, 22, 19, K.gold);
  b.rect(7, 27, 27, 30, K.red);
}), I + "church_guard_armor.png");
save(icon((b) => {
  robe(b, K.white, [250, 248, 240], K.roseD, K.goldL, false);
  b.ring(17, 6, 5, 1, K.goldL); b.rect(9, 20, 25, 21, K.gold); b.rect(9, 26, 25, 27, K.gold);
}), I + "choir_vestments.png");
// аксессуары
save(icon((b) => {
  b.line(9, 4, 17, 16, K.gold); b.line(25, 4, 17, 16, K.gold);
  b.blob(17, 22, 7, K.steelD); b.blob(16, 21, 5.5, K.blueL); b.blob(15, 20, 2.5, K.white);
  for (let i = 0; i < 3; i++) b.pset(20 + i, 14 - i * 2, K.blueL);
}), I + "quiet_breath_amulet.png");
save(icon((b) => {
  b.ring(17, 19, 7, 3, K.goldD); b.ring(17, 19, 7, 1.5, K.goldL);
  b.blob(17, 11, 4, K.light); b.blob(16.5, 10.5, 2, K.white);
  b.line(17, 4, 17, 1, K.lightD); b.line(23, 7, 26, 4, K.lightD); b.line(11, 7, 8, 4, K.lightD);
}), I + "reflected_light_ring.png");
save(icon((b) => {
  b.poly([[8, 26], [14, 6], [20, 10], [26, 4], [24, 22], [16, 30]], K.goldD);
  b.poly([[10, 24], [14, 9], [19, 12], [24, 8], [22, 20], [16, 27]], K.goldL);
  b.line(12, 22, 22, 11, K.light); b.pset(15, 15, K.white);
}), I + "false_halo_shard.png");
// гримуар отражённого света
save(icon((b) => {
  b.rect(6, 5, 28, 30, K.goldD); b.rect(7, 6, 27, 29, [226, 220, 204]); b.rect(7, 6, 10, 29, K.parchD);
  b.ring(18.5, 17, 6, 1.5, K.gold); b.blob(18.5, 17, 3, K.light); b.blob(18, 16.5, 1.5, K.white);
  for (const [x, y] of [[13, 9], [24, 9], [13, 25], [24, 25]]) b.pset(x, y, K.gold);
}), I + "reflected_light_grimoire.png");
// заклинания
save(icon((b) => {
  b.poly([[4, 22], [30, 10], [30, 24]], K.lightD); b.poly([[4, 22], [30, 14], [30, 20]], K.light);
  b.blob(6, 22, 4, K.white); for (let i = 0; i < 4; i++) b.pset(12 + i * 5, 16 + (i % 2) * 6, K.white);
}), I + "lumen.png");
save(icon((b) => {
  for (let i = 0; i < 6; i++) { const x = 5 + i * 4.4, y = 27 - i * 4.2; b.ring(x, y, 2, 1.2, i % 2 ? K.violetL : K.chain); }
  b.blob(29, 5, 3, K.violetL); b.pset(29, 5, K.white);
}), I + "vincula.png");
save(icon((b) => {
  b.blob(12, 10, 4, K.blueL); b.poly([[7, 14], [17, 14], [19, 30], [5, 30]], K.blueL);
  b.blob(22, 10, 4, K.blue); b.poly([[17, 14], [27, 14], [29, 30], [15, 30]], K.blue);
  b.dither(0.0, K.blue); b.line(17, 4, 17, 31, K.white);
}), I + "imago.png");
// сюжетные предметы
save(icon((b) => {
  b.poly([[6, 10], [16, 14], [28, 6], [26, 12], [17, 18], [12, 28], [9, 26], [13, 17]], K.redL);
  b.poly([[6, 10], [16, 14], [13, 17]], K.red); b.blob(16, 15, 2.5, K.red); b.pset(15, 14, K.redL);
}), I + "sister_ribbon.png");
save(icon((b) => {
  b.blob(17, 18, 11, K.goldD); b.blob(16, 17, 9, K.gold); b.ring(17, 18, 6, 1, K.goldD);
  b.line(17, 12, 17, 24, K.goldD); b.line(12, 16, 22, 16, K.goldD); b.blob(15, 14, 1.5, K.goldL);
}), I + "apostle_seal.png");
save(icon((b) => {
  b.ring(10, 12, 5, 2, K.steelD); b.ring(10, 12, 5, 1, K.steel);
  b.rect(14, 11, 30, 14, K.steel); b.rect(14, 11, 30, 12, K.steelL); b.rect(25, 14, 27, 19, K.steel); b.rect(28, 14, 30, 17, K.steel);
}), I + "cell_key.png");
save(icon((b) => {
  b.line(17, 30, 11, 8, K.leaf, 2); b.line(17, 30, 22, 6, K.leaf, 2); b.line(17, 30, 17, 10, K.leaf, 2);
  for (const [x, y] of [[11, 8], [22, 6], [17, 10], [13, 14], [21, 13]]) b.blob(x, y, 2.5, [120, 160, 90]);
  b.rect(13, 22, 21, 25, K.clothD);
}), I + "herb_bundle.png");
console.log("act2 items OK");
