// Апостол Люций (этап 07).
//  1) Человеческий облик — нарисован кодом (codixel pixel.js): высокий, бледное лицо, светлые волосы,
//     длинные светлые ризы с золотой отделкой, церемониальный жезл. Нимб рисует игра (Lucius._draw).
//     Ячейка 56×96, ступни (28, 94), смотрит вправо.
//  2) Vas Pestis — Angel, Gothicvania Church (ansimuz, CC0): перекраска в бело-золотое и тёмно-синее,
//     крылья — эфирно-синие, без красных тонов («не обычный красный демон»).
//   node tools/art/make_lucius.js → assets/adapted/characters/bosses/lucius_human.{png,json}, lucius_vessel.{png,json}
const L = require("./enemy_lib.js");
const { P, load, save, h2, recolor, all, flash, feetOf, sheetOf, frames } = L;
const R = (a) => a.map(h2);
const CW = 56, CH = 96, FX = 28, FY = 94;
const K = {
  out: [30, 24, 30], robe: [226, 220, 204], robeL: [246, 242, 230], robeD: [176, 166, 150], robeDD: [128, 118, 108],
  gold: [200, 160, 80], goldL: [238, 206, 120], goldD: [140, 104, 52], skin: [236, 218, 204], skinD: [200, 176, 164],
  hair: [236, 214, 150], hairD: [196, 168, 100], eye: [70, 80, 110], staff: [120, 96, 70], staffL: [170, 140, 100],
  book: [110, 40, 44], bookL: [150, 66, 62], page: [230, 222, 200],
};
function outline(b) {
  const o = new P.Buf(b.w, b.h); o.px.set(b.px);
  for (let y = 0; y < b.h; y++) for (let x = 0; x < b.w; x++) {
    if (b.get(x, y) >>> 24) continue;
    for (const [dx, dy] of [[1, 0], [-1, 0], [0, 1], [0, -1]]) if (b.get(x + dx, y + dy) >>> 24) { o.pset(x, y, K.out); break; }
  }
  return o;
}
// p: bob, lean (наклон головы/торса вперёд), arm: [dx, dy] кисть передней руки от плеча,
//    back: кисть задней руки, staff: "hand" | "raised" | "low" | "none", book, kneel, sway (подол)
function lucius(p) {
  const b = new P.Buf(CW, CH);
  const by = p.bob || 0, ln = p.lean || 0, kn = p.kneel ? 18 : 0;
  const top = 30 + by + kn, hem = FY, sway = p.sway || 0;
  // задняя рука (рукав)
  const sh = [FX - 4 + ln, top + 4];
  const bk = p.back || [-6, 20];
  b.line(sh[0], sh[1], sh[0] + bk[0], sh[1] + bk[1], K.robeD, 5);
  b.blob(sh[0] + bk[0], sh[1] + bk[1] + 2, 2, K.skinD);
  // ризы: трапеция, расширяется к подолу
  const w0 = 7, w1 = kn ? 16 : 13;
  b.poly([[FX - w0 + ln, top], [FX + w0 + ln, top], [FX + w1 + sway, hem], [FX - w1 + sway, hem]], K.robe);
  b.poly([[FX - w0 + ln, top], [FX - 1 + ln, top], [FX - 3 + sway, hem], [FX - w1 + sway, hem]], K.robeL);
  for (const fx of [-8, -3, 4, 9]) b.line(FX + fx * 0.5 + ln, top + 14, FX + fx + sway, hem - 1, K.robeD);
  b.rect(FX - w1 + sway, hem - 3, FX + w1 + 1 + sway, hem, K.gold);           // золотой подол
  b.line(FX + ln, top + 2, FX + 1 + sway, hem - 3, K.gold, 2);                // вышитая полоса
  // палантин
  b.poly([[FX - 8 + ln, top - 1], [FX + 8 + ln, top - 1], [FX + 6 + ln, top + 6], [FX - 6 + ln, top + 6]], K.gold);
  b.line(FX - 7 + ln, top + 1, FX + 7 + ln, top + 1, K.goldL);
  // голова
  const hx = FX + 1 + ln * 1.5, hy = top - 10;
  b.blob(hx - 1, hy - 1, 6.5, K.hair);                                          // волосы
  b.rect(hx - 7, hy - 2, hx - 3, hy + 9, K.hair); b.rect(hx - 6, hy + 4, hx - 3, hy + 10, K.hairD);
  b.blob(hx + 1, hy + 1, 4.6, K.skin);                                           // лицо
  b.rect(hx - 3, hy + 3, hx + 1, hy + 6, K.skinD);
  b.blob(hx - 1, hy - 4, 5.2, K.hair, 1, 0, 0.55);                              // чёлка
  b.pset(hx + 3, hy, K.eye); b.pset(hx + 4, hy + 3, K.skinD);
  // передняя рука и жезл
  const ar = p.arm || [7, 16];
  const hand = [sh[0] + 8 + ar[0], sh[1] + ar[1]];
  if (p.book) {
    b.line(sh[0] + 8, sh[1], hand[0], hand[1], K.robeD, 5);
    b.rect(hand[0] - 5, hand[1] - 4, hand[0] + 4, hand[1] + 2, K.book); b.rect(hand[0] - 4, hand[1] - 4, hand[0] + 3, hand[1] - 2, K.page);
    b.blob(hand[0] + 3, hand[1] - 1, 1.6, K.skin);
  } else {
    if (p.staff && p.staff !== "none") {
      let s0, s1;
      if (p.staff === "raised") { s0 = [hand[0] - 4, hand[1] + 20]; s1 = [hand[0] + 6, hand[1] - 30]; }
      else if (p.staff === "low") { s0 = [hand[0] - 14, hand[1] - 18]; s1 = [hand[0] + 16, hand[1] + 14]; }
      else { s0 = [hand[0] - 1, hand[1] + 30 - by]; s1 = [hand[0] + 1, hand[1] - 34]; }
      b.line(s0[0], s0[1], s1[0], s1[1], K.staff, 2); b.line(s0[0], s0[1], s1[0], s1[1], K.staffL, 1);
      b.ring(s1[0], s1[1] - 3, 3, 1.4, K.gold); b.pset(s1[0], s1[1] - 3, K.goldL); b.blob(s1[0], s1[1] + 1, 1.5, K.goldD);
    }
    b.line(sh[0] + 6, sh[1], hand[0], hand[1], K.robe, 5);
    b.line(sh[0] + 6, sh[1] - 1, hand[0], hand[1] - 1, K.robeL, 2);
    b.blob(hand[0] + 1, hand[1] + 1, 2, K.skin);
  }
  return outline(b);
}
const F = {
  idle: [0, 1, 1, 0].map((bob, i) => lucius({ bob, sway: i % 2 ? 0.5 : 0, staff: "hand" })),
  walk: [0, 1, 2, 1, 0, 1].map((bob, i) => lucius({ bob: bob * 0.5, sway: [-2, -1, 0, 1, 2, 1][i], staff: "hand", lean: 1 })),
  cast: [0, 1, 2, 2].map((k) => lucius({ staff: "raised", arm: [6 + k, 6 - k * 4], back: [-8 - k, 10 - k * 3], lean: 0 })),
  raise: [0, 1, 2].map((k) => lucius({ staff: "raised", arm: [3 + k * 2, 2 - k * 6], lean: -1 })),
  strike: [0, 1, 2, 3].map((k) => lucius({ staff: "low", arm: [10 + k * 2, 12 + k], lean: 2 + k, sway: k })),
  hurt: [lucius({ staff: "hand", lean: -3, sway: -2 }), lucius({ staff: "hand", lean: -2, sway: -1 })],
  read: [lucius({ book: true, arm: [4, 12] }), lucius({ book: true, arm: [4, 11], bob: 0 })],
  look: [lucius({ staff: "none", arm: [10, 2], lean: 1 }), lucius({ staff: "none", arm: [10, 1], lean: 2 })],
  kneel: [lucius({ staff: "low", kneel: true, lean: 3, arm: [8, 14] })],
};
const groups = {}, specs = {};
const fps = { idle: 5, walk: 8, cast: 8, raise: 8, strike: 12, hurt: 8, read: 2, look: 3, kneel: 1 };
for (const k in F) { groups[k] = F[k]; specs[k] = { from: [k], fps: fps[k], loop: ["idle", "walk", "read", "look", "kneel"].includes(k) }; }
groups.hurt = [flash(F.hurt[0], 0.6), F.hurt[1]];
const [buf, meta] = sheetOf(groups, [CW, CH], [FX, FY], "Апостол Люций — нарисован кодом (codixel), этап 07", specs);
save(buf, "characters/bosses/lucius_human.png", meta);

// ---------------------------------------------------------------- Vas Pestis
{
  const sheet = load("gothicvania_church_files/files/SPRITES/angel/spritesheet/angel.png");
  const rules = [
    [([h, s, l]) => s > 0.3 && h > 180 && h < 260, R(["0c1430", "1a2c5c", "3c5ca0", "7aa0e0", "c8dcff"]), 0, 1],   // крылья → эфирно-синие
    [([h, s, l]) => s > 0.3 && (h < 60 || h > 300), R(["5a3a1c", "a87a3a", "e0c070", "fff0c0"]), 0.1, 1],         // тёплые → золото
    [all, R(["101420", "2a3040", "5a6070", "a0a4ac", "e8e4dc"]), 0, 1],
  ];
  const rec = recolor(sheet, rules);
  const fw = 122, fh = 117;
  const fr = []; for (let y = 0; y + fh <= rec.h; y += fh) for (let x = 0; x + fw <= rec.w; x += fw) { const c = P.crop(rec, x, y, fw, fh); if (c.px.some((v) => v >>> 24)) fr.push(c); }
  const idle = fr.slice(0, 8), atk = fr.slice(8, 11).length ? fr.slice(8, 11) : [fr[0], fr[1], fr[2]];
  const [vb, vm] = sheetOf({ idle, raise: [atk[0]], strike: atk, cast: [idle[2], idle[3], idle[4], idle[5]], hurt: [flash(idle[0]), idle[1]] },
    [fw, fh], feetOf(idle[0]), "Angel — Gothicvania Church, ansimuz (CC0); перекрашен: Vas Pestis, этап 07", {
      idle: { from: ["idle"], fps: 8, loop: true }, walk: { from: ["idle"], fps: 12, loop: true }, cast: { from: ["cast"], fps: 8 },
      raise: { from: ["raise"], fps: 4 }, strike: { from: ["strike"], fps: 10 }, hurt: { from: ["hurt"], fps: 8 },
    });
  save(vb, "characters/bosses/lucius_vessel.png", vm);
  console.log("vessel frames", fr.length);
}
