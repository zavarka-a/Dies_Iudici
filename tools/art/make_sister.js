// Младшая сестра героя (этап 07, §41) — нарисована кодом (codixel pixel.js).
// Без имени. Последствия опытов показаны эфирным свечением и изменившимся силуэтом
// (светлая прядь, бирюзовые прожилки света на руках, полупрозрачный ореол), без травм.
// Ячейка 40×64, ступни (20, 62), смотрит вправо.
//   node tools/art/make_sister.js → assets/adapted/characters/npc/sister.{png,json}
const L = require("./enemy_lib.js");
const { P, save, sheetOf } = L;
const CW = 40, CH = 64, FX = 20, FY = 62;
const K = {
  out: [26, 24, 34], gown: [206, 210, 222], gownL: [232, 236, 244], gownD: [150, 156, 176],
  skin: [232, 214, 204], skinD: [196, 176, 170], hair: [70, 50, 42], hairD: [44, 30, 28], streak: [196, 236, 240],
  vein: [120, 240, 230], aura: [110, 220, 230], eye: [60, 70, 90],
};
function outline(b) {
  const o = new P.Buf(b.w, b.h); o.px.set(b.px);
  for (let y = 0; y < b.h; y++) for (let x = 0; x < b.w; x++) {
    if (b.get(x, y) >>> 24) continue;
    for (const [dx, dy] of [[1, 0], [-1, 0], [0, 1], [0, -1]]) if (b.get(x + dx, y + dy) >>> 24) { o.pset(x, y, K.out); break; }
  }
  return o;
}
// p: pose "sit" | "stand" | "walk"; face: 1 — к зрителю/вправо, -1 — спиной (смотрит в окно);
// bob — дыхание; step — фаза шага; turn — 0..1 поворот головы
function sister(p) {
  const b = new P.Buf(CW, CH);
  const by = p.bob || 0, sit = p.pose === "sit";
  const top = (sit ? 30 : 22) + by;
  const hem = sit ? FY - 8 : FY - 4;
  // ноги
  if (sit) {
    b.rect(FX - 3, hem, FX + 6, hem + 2, K.gownD);
    b.line(FX + 5, hem + 1, FX + 6, FY, K.skinD, 2); b.line(FX + 1, hem + 1, FX + 2, FY, K.skinD, 2);
  } else {
    const s = p.step || 0;
    b.line(FX - 2 + s, hem, FX - 2 + s * 2, FY, K.skinD, 2);
    b.line(FX + 2 - s, hem, FX + 2 - s * 2, FY, K.skin, 2);
  }
  // платье-рубаха палаты
  const w0 = 5, w1 = sit ? 9 : 7;
  b.poly([[FX - w0, top], [FX + w0, top], [FX + w1, hem], [FX - w1, hem]], K.gown);
  b.poly([[FX - w0, top], [FX - 1, top], [FX - 2, hem], [FX - w1, hem]], p.face < 0 ? K.gownD : K.gownL);
  b.line(FX, top + 3, FX + 1, hem - 1, K.gownD);
  // руки с прожилками света
  const ax = p.face < 0 ? FX - 6 : FX + 5;
  b.line(ax, top + 2, ax + (p.face < 0 ? -1 : 2), top + 14, K.skin, 3);
  b.pset(ax, top + 6, K.vein); b.pset(ax + 1, top + 9, K.vein); b.pset(ax, top + 12, K.vein);
  // голова
  const hx = FX + (p.face < 0 ? -1 : 1), hy = top - 7;
  b.blob(hx, hy, 5.2, K.hair);
  if (p.face < 0 && !(p.turn > 0.5)) {
    b.rect(hx - 5, hy, hx + 4, hy + 9, K.hair);                 // спиной: волосы, без лица
    b.line(hx + 2, hy - 4, hx + 3, hy + 8, K.streak, 1);         // светлая прядь
  } else {
    b.blob(hx + 1, hy + 1, 3.8, K.skin);
    b.rect(hx - 5, hy - 2, hx - 1, hy + 8, K.hair); b.rect(hx - 5, hy + 4, hx - 2, hy + 9, K.hairD);
    b.blob(hx, hy - 3, 4.2, K.hair, 1, 0, 0.5);
    b.line(hx - 3, hy - 4, hx - 4, hy + 8, K.streak, 1);
    b.pset(hx + 2, hy + 1, K.eye);
    b.pset(hx + 3, hy + 1, K.vein);                              // отблеск эфира в глазах
  }
  const o = outline(b);
  // ореол: полупрозрачное эфирное свечение вокруг силуэта
  const out = new P.Buf(CW, CH);
  for (let y = 0; y < CH; y++) for (let x = 0; x < CW; x++) {
    if (o.get(x, y) >>> 24) continue;
    let near = 0;
    for (let dy = -2; dy <= 2; dy++) for (let dx = -2; dx <= 2; dx++) if (o.get(x + dx, y + dy) >>> 24) near++;
    if (near && ((x + y + (p.bob || 0)) % 3 === 0)) out.pset(x, y, K.aura);
  }
  for (let y = 0; y < CH; y++) for (let x = 0; x < CW; x++) { const v = o.get(x, y); if (v >>> 24) out.px[y * CW + x] = v; }
  return out;
}
const F = {
  sit_away: [sister({ pose: "sit", face: -1 }), sister({ pose: "sit", face: -1, bob: 1 })],
  turn: [sister({ pose: "sit", face: -1, turn: 0.3 }), sister({ pose: "sit", face: 1 })],
  sit: [sister({ pose: "sit", face: 1 }), sister({ pose: "sit", face: 1, bob: 1 })],
  stand: [sister({ pose: "stand", face: 1 }), sister({ pose: "stand", face: 1, bob: 1 })],
  walk: [0, 1, 2, 1, 0, -1].map((s) => sister({ pose: "stand", face: 1, step: s, bob: Math.abs(s) === 2 ? 1 : 0 })),
};
const fps = { sit_away: 2, turn: 3, sit: 2, stand: 2, walk: 6 };
const groups = {}, specs = {};
for (const k in F) { groups[k] = F[k]; specs[k] = { from: [k], fps: fps[k], loop: k !== "turn" }; }
const [buf, meta] = sheetOf(groups, [CW, CH], [FX, FY], "Младшая сестра — нарисована кодом (codixel), этап 07", specs);
save(buf, "characters/npc/sister.png", meta);
