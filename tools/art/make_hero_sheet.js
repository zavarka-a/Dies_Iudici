// ВРЕМЕННЫЙ игровой спрайт героя, нарисованный кодом по ключевым чертам концепта
// (assets/references/characters/ref04_main_character.webp). НЕ финальная графика.
//   node tools/art/make_hero_sheet.js
// Выход: assets/characters/player/player_sheet_temp.png (+ превью в _preview/).
// Кадр 64×64, ноги на y = 60. Строка = анимация × направление, столбец = кадр.
const P = require(process.env.CODIXEL || "C:/Users/user/.claude/skills/codixel/core/pixel.js");
const fs = require("fs");

const C = {
  hair: [17, 18, 22], hairL: [44, 46, 54],
  skin: [196, 160, 128], skinD: [150, 112, 88], eye: [30, 24, 22],
  coat: [80, 78, 62], coatD: [52, 52, 42], coatL: [108, 104, 82], coatE: [34, 36, 30], patch: [112, 94, 66],
  shirt: [186, 165, 140], shirtD: [150, 132, 110],
  scarf: [140, 72, 56], scarfD: [96, 46, 44],
  pants: [74, 54, 44], pantsD: [50, 38, 32],
  boot: [102, 80, 61], bootD: [64, 50, 40],
  belt: [51, 44, 39], buckle: [190, 133, 68],
  band: [204, 194, 172], blade: [160, 168, 170], bladeL: [210, 214, 210],
  aeth: [104, 191, 180], aethL: [176, 232, 222], brass: [174, 130, 70],
};
const CX = 32, FEET = 60;

// --------------------------------------------------------------------- позы
// p: bob, lean (x), crouch, lift[L,R], stride[L,R] (x для профиля), arm[L,R] (сдвиг кисти),
// sway (подол), scarf (отставание шарфа), act: null|"strike"|"wind"|"cast"|"reach", glow (0..3), lie
function base(o) {
  return Object.assign({ bob: 0, lean: 0, crouch: 0, lift: [0, 0], stride: [0, 0], arm: [0, 0], sway: 0, scarf: 1, act: null, glow: 0, lie: 0, slash: 0 }, o);
}
const S = Math.sin, TAU = Math.PI * 2;
const ANIMS = [
  ["idle", 6, true, [0, 1, 2, 3].map(i => base({ bob: i >= 2 ? 1 : 0, sway: i % 2, scarf: 1 + (i >> 1) }))],
  ["walk", 10, true, [0, 1, 2, 3, 4, 5, 6, 7].map(i => {
    const a = TAU * i / 8, s = S(a);
    return base({
      bob: Math.round(Math.abs(S(a))) ? 0 : 1,
      lift: [Math.max(0, Math.round(2 * s)), Math.max(0, Math.round(-2 * s))],
      stride: [Math.round(3 * s), Math.round(-3 * s)],
      arm: [Math.round(-2 * s), Math.round(2 * s)],
      sway: Math.round(S(a - 0.8)), scarf: 2 + Math.round(S(a - 1)),
    });
  })],
  ["attack", 14, false, [
    base({ act: "wind", lean: -1, arm: [0, -2] }), base({ act: "wind", lean: -2, arm: [0, -3], crouch: 1 }),
    base({ act: "strike", lean: 2, crouch: 1, slash: 1, scarf: 3 }), base({ act: "strike", lean: 2, crouch: 1, slash: 2, scarf: 4 }),
    base({ act: "strike", lean: 1, scarf: 3 }), base({ scarf: 2 }),
  ]],
  ["dodge", 16, false, [
    base({ crouch: 2, lean: 1, scarf: 2 }), base({ crouch: 4, lean: 3, sway: 2, scarf: 4 }), base({ crouch: 5, lean: 4, sway: 3, scarf: 5 }),
    base({ crouch: 4, lean: 3, sway: 2, scarf: 5 }), base({ crouch: 2, lean: 1, sway: 1, scarf: 3 }), base({ scarf: 2 }),
  ]],
  ["hurt", 10, false, [base({ lean: -2, crouch: 1, arm: [-1, -1] }), base({ lean: -3, crouch: 2, arm: [-2, -2] }), base({ lean: -1 })]],
  ["cast", 10, false, [
    base({ act: "cast", glow: 0 }), base({ act: "cast", glow: 1 }), base({ act: "cast", glow: 2, scarf: 2 }),
    base({ act: "cast", glow: 3, scarf: 3, lean: -1 }), base({ act: "cast", glow: 1, scarf: 2 }), base({}),
  ]],
  ["interact", 8, false, [base({ act: "reach" }), base({ act: "reach", crouch: 1 }), base({ act: "reach", crouch: 2 }), base({})]],
  ["defeat", 8, false, [
    base({ crouch: 1, lean: -1 }), base({ crouch: 3 }), base({ crouch: 6 }), base({ crouch: 9 }), base({ lie: 1 }), base({ lie: 1 }),
  ]],
];
const DIRS = ["down", "up", "left", "right"];

// --------------------------------------------------------------------- рисование
function hem(b, x0, x1, y, sway, c) {
  // рваный подол: зубцы разной длины
  for (let x = x0; x < x1; x++) {
    const k = (x * 7 + 3) % 5;
    const len = k === 0 ? 3 : k === 2 ? 2 : 1;
    b.rect(x, y, x + 1, y + len + (x < (x0 + x1) / 2 ? sway : -sway > 0 ? -sway : 0), c);
  }
}

function legs(b, p, dir, top) {
  const h = FEET - top;
  const L = [[-4, 0], [1, 1]];
  for (const [ox, i] of L) {
    let x = CX + ox, lift = p.lift[i];
    if (dir === "left" || dir === "right") x = CX - 2 + (dir === "left" ? -p.stride[i] : p.stride[i]) * (i ? 1 : 1) + (i ? 1 : -1);
    const y1 = FEET - lift;
    b.rect(x, top, x + 3, y1 - 2, i ? C.pantsD : C.pants);
    b.rect(x - (dir === "left" ? 1 : 0), y1 - 3, x + 3 + (dir === "right" ? 1 : 0), y1, i ? C.bootD : C.boot);
    b.rect(x, y1 - 3, x + 3, y1 - 2, C.bootD);
  }
  return h;
}

function drawFront(b, p, back) {
  const c = p.crouch, y = (v) => v + c + p.bob; // всё выше ног опускается
  const L = p.lean;
  legs(b, p, back ? "up" : "down", y(46));
  // плащ
  const sh = y(27), hm = y(51);
  b.poly([[CX - 7 + L, sh], [CX + 7 + L, sh], [CX + 10, hm], [CX - 10, hm]], C.coat);
  b.poly([[CX + 4 + L, sh], [CX + 7 + L, sh], [CX + 10, hm], [CX + 5, hm]], C.coatD);
  b.poly([[CX - 7 + L, sh], [CX - 4 + L, sh], [CX - 6, hm], [CX - 10, hm]], C.coatL);
  hem(b, CX - 10, CX + 10, hm, p.sway, C.coatD);
  b.rect(CX - 8, y(43), CX - 4, y(47), C.patch); // заплатка
  if (!back) {
    // раскрытый перед: рубаха и штаны
    b.rect(CX - 2 + L, sh + 1, CX + 2 + L, y(40), C.shirt);
    b.rect(CX + 1 + L, sh + 1, CX + 2 + L, y(40), C.shirtD);
    b.rect(CX - 2, y(40), CX + 2, hm, C.pants);
    b.rect(CX - 3 + L, y(38), CX + 7 + L, y(40), C.belt);
    b.pset(CX - 1 + L, y(38), C.buckle);
    b.rect(CX + 3 + L, y(39), CX + 7 + L, y(43), C.boot); // поясная сумка
    b.rect(CX + 3 + L, y(39), CX + 7 + L, y(40), C.bootD);
  } else {
    b.rect(CX + L, sh + 2, CX + 1 + L, hm, C.coatE); // шов на спине
    b.rect(CX - 7 + L, y(38), CX + 7 + L, y(39), C.coatE);
  }
  // руки (рукава + перевязанные предплечья)
  for (const s of [-1, 1]) {
    const i = s < 0 ? 0 : 1, ax = CX + s * 9 + L, d = p.arm[i];
    const top = sh + 1, bot = y(39) + d;
    b.rect(ax - 1, top, ax + 2, bot - 3, s < 0 ? C.coatL : C.coatD);
    b.rect(ax - 1, bot - 3, ax + 2, bot, C.band);
    b.rect(ax - 1, bot, ax + 2, bot + 2, C.skin);
  }
  // высокий воротник
  b.rect(CX - 6 + L, y(21), CX - 3 + L, sh + 1, C.coatL);
  b.rect(CX + 3 + L, y(21), CX + 6 + L, sh + 1, C.coatD);
  // голова
  const hx = CX - 4 + L, hy = y(14);
  b.rect(hx, hy, hx + 8, hy + 10, back ? C.hair : C.skin);
  if (!back) {
    b.rect(hx + 6, hy + 2, hx + 8, hy + 10, C.skinD);
    b.pset(hx + 2, hy + 6, C.eye); b.pset(hx + 5, hy + 6, C.eye);
    b.rect(hx + 2, hy + 5, hx + 4, hy + 6, C.hair); b.rect(hx + 5, hy + 5, hx + 7, hy + 6, C.hair); // брови
  }
  // шарф: обмотка на шее и хвост
  b.rect(CX - 4 + L, y(23), CX + 4 + L, sh + 1, C.scarf);
  b.rect(CX - 4 + L, sh, CX + 4 + L, sh + 1, C.scarfD);
  if (!back) {
    const tx = CX + 2 + L + Math.min(p.scarf, 3) - 1;
    b.rect(tx, sh, tx + 2, y(41), C.scarf);
    b.rect(tx + 1, sh + 2, tx + 2, y(41), C.scarfD);
    b.pset(tx, y(41), C.scarf); b.pset(tx + 1, y(42), C.scarfD);
  } else {
    b.rect(CX - 5 + L - p.scarf, sh - 1, CX - 3 + L, sh + 6, C.scarf); // конец шарфа за плечом
  }
  // растрёпанные волосы
  hairFront(b, hx, hy, back);
  actions(b, p, back ? "up" : "down", hx, hy, sh, L);
}

function hairFront(b, hx, hy, back) {
  b.rect(hx - 1, hy - 3, hx + 9, hy + 3, C.hair);
  const spikes = [[-2, -1], [0, -4], [2, -5], [4, -4], [6, -5], [8, -3], [10, 0], [-2, 3], [10, 4]];
  for (const [dx, dy] of spikes) b.rect(hx + dx, hy + dy, hx + dx + 2, hy + dy + 2, C.hair);
  b.rect(hx + 1, hy - 3, hx + 5, hy - 2, C.hairL);
  if (!back) { b.pset(hx + 1, hy + 3, C.hair); b.pset(hx + 4, hy + 3, C.hair); b.pset(hx + 7, hy + 4, C.hair); }
  else b.rect(hx - 1, hy + 3, hx + 9, hy + 8, C.hair);
}

function drawSide(b, p) { // смотрит ВЛЕВО; вправо — зеркало
  const c = p.crouch, y = (v) => v + c + p.bob, L = -p.lean; // lean вперёд = влево
  // шарф позади (вправо), за телом
  const sh = y(27), hm = y(51);
  const tl = 2 + p.scarf * 2;
  b.rect(CX + 3 + L, sh - 1, CX + 4 + tl + L, sh + 2, C.scarf);
  b.rect(CX + 3 + tl + L, sh + 2, CX + 5 + tl + L, sh + 4, C.scarfD);
  // дальняя рука
  b.rect(CX + 1 + L + p.arm[1], sh + 2, CX + 4 + L + p.arm[1], y(40), C.coatE);
  legs(b, p, "left", y(46));
  // плащ
  b.poly([[CX - 5 + L, sh], [CX + 5 + L, sh], [CX + 8 + p.sway, hm], [CX - 7, hm]], C.coat);
  b.poly([[CX + 2 + L, sh], [CX + 5 + L, sh], [CX + 8 + p.sway, hm], [CX + 3, hm]], C.coatD);
  b.poly([[CX - 5 + L, sh], [CX - 3 + L, sh], [CX - 5, hm], [CX - 7, hm]], C.coatL);
  hem(b, CX - 7, CX + 8 + p.sway, hm, p.sway, C.coatD);
  b.rect(CX + 1, y(42), CX + 5, y(46), C.patch);
  b.rect(CX - 5 + L, y(38), CX + 4 + L, y(40), C.belt);
  b.rect(CX + 1 + L, y(39), CX + 5 + L, y(43), C.boot);
  // воротник и шарф спереди
  b.rect(CX - 2 + L, y(21), CX + 4 + L, sh + 1, C.coatL);
  b.rect(CX - 4 + L, y(23), CX + 3 + L, sh + 1, C.scarf);
  // голова в профиль
  const hx = CX - 5 + L, hy = y(14);
  b.rect(hx, hy, hx + 8, hy + 10, C.skin);
  b.rect(hx + 5, hy, hx + 8, hy + 10, C.skinD);
  b.pset(hx - 1, hy + 6, C.skin); // нос
  b.pset(hx + 1, hy + 6, C.eye);
  b.rect(hx + 1, hy + 5, hx + 3, hy + 6, C.hair);
  b.rect(hx, hy - 3, hx + 10, hy + 3, C.hair);
  b.rect(hx + 4, hy + 3, hx + 10, hy + 9, C.hair); // затылок
  for (const [dx, dy] of [[1, -5], [3, -4], [5, -5], [8, -4], [10, -1], [10, 3], [9, 7], [-1, -2]])
    b.rect(hx + dx, hy + dy, hx + dx + 2, hy + dy + 2, C.hair);
  b.rect(hx + 2, hy - 3, hx + 6, hy - 2, C.hairL);
  // ближняя рука
  const ax = CX - 1 + L + p.arm[0];
  b.rect(ax, sh + 1, ax + 3, y(36), C.coatL);
  b.rect(ax, y(36), ax + 3, y(39), C.band);
  b.rect(ax, y(39), ax + 3, y(41), C.skin);
  actions(b, p, "left", hx, hy, sh, L);
}

function actions(b, p, dir, hx, hy, sh, L) {
  const hand = dir === "left" ? [CX - 3 + L, sh + 10] : dir === "up" ? [CX + 9 + L, sh + 2] : [CX + 9 + L, sh + 12];
  if (p.act === "wind") {
    const [x, yy] = dir === "left" ? [hand[0] + 6, hand[1] - 4] : [hand[0] + 1, hand[1] - 6];
    b.line(x, yy, x + 2, yy - 5, C.blade); b.rect(x - 1, yy, x + 2, yy + 2, C.skin);
  }
  if (p.act === "strike") {
    const v = dir === "left" ? [-1, 0] : dir === "up" ? [0, -1] : [0, 1];
    const x = hand[0] + v[0] * 3, yy = hand[1] + v[1] * 3;
    b.rect(x - 1, yy - 1, x + 2, yy + 2, C.skin);
    b.line(x + v[0], yy + v[1], x + v[0] * 9, yy + v[1] * 9, C.blade);
    b.pset(x + v[0] * 9, yy + v[1] * 9, C.bladeL);
    if (p.slash) { // дуга удара (читаемость направления)
      for (let k = -4; k <= 4; k++) {
        const r = 11 + p.slash, a = k * 0.18;
        const ex = v[0] ? x + v[0] * r * Math.cos(a) : x + r * Math.sin(a) * 1.2;
        const ey = v[0] ? yy + r * Math.sin(a) * 1.2 : yy + v[1] * r * Math.cos(a);
        b.pset(ex, ey, Math.abs(k) < 3 ? C.bladeL : C.blade);
      }
    }
  }
  if (p.act === "cast") { // внешний алхимический инструмент: латунное кольцо в руке
    const [x, yy] = dir === "left" ? [hand[0] - 4, hand[1] - 3] : dir === "up" ? [CX + 9 + L, sh - 2] : [CX + 10 + L, sh + 6];
    b.rect(x - 1, yy - 1, x + 2, yy + 2, C.skin);
    b.pset(x - 1, yy - 2, C.brass); b.pset(x + 1, yy - 2, C.brass); b.pset(x - 2, yy, C.brass); b.pset(x + 2, yy, C.brass);
    if (p.glow) {
      b.blob(x, yy - 1, 1 + p.glow, C.aeth, 0.85, 0.4);
      b.pset(x, yy - 1, C.aethL);
      if (p.glow >= 2) for (let k = 0; k < 6; k++) b.pset(x + Math.round(Math.cos(k) * (p.glow + 3)), yy - 1 + Math.round(Math.sin(k) * (p.glow + 3)), C.aeth);
    }
  }
  if (p.act === "reach") {
    const [x, yy] = dir === "left" ? [hand[0] - 3, hand[1] + 2] : dir === "up" ? [CX + L, sh - 1] : [CX + L + 3, sh + 14];
    b.rect(x - 1, yy - 1, x + 2, yy + 2, C.skin);
  }
}

function frame(dir, p) {
  let b = new P.Buf(64, 64);
  if (dir === "left" || dir === "right") drawSide(b, p);
  else drawFront(b, p, dir === "up");
  if (dir === "right") { const m = new P.Buf(64, 64); m.sprite(b, 0, 0, true); b = m; }
  if (p.lie) { // лежит: поворот на 90° вокруг ног
    const r = new P.Buf(64, 64);
    for (let yy = 0; yy < 64; yy++) for (let xx = 0; xx < 64; xx++) {
      const c = b.get(xx, yy);
      if (!c) continue;
      const nx = 32 + (FEET - yy) - 22, ny = FEET - 4 + Math.round((xx - 32) * 0.5);
      if (nx >= 0 && nx < 64 && ny >= 0 && ny < 64) r.px[ny * 64 + nx] = c;
    }
    b = r;
  }
  return b;
}

// --------------------------------------------------------------------- сборка
const COLS = 8, rows = [];
for (const [name, fps, loop, poses] of ANIMS)
  for (const dir of DIRS) rows.push({ name, dir, fps, loop, frames: poses.map(p => frame(dir, p)) });
const sheet = new P.Buf(64 * COLS, 64 * rows.length);
rows.forEach((r, ri) => r.frames.forEach((f, fi) => sheet.sprite(f, fi * 64, ri * 64)));
P.save(sheet, "assets/characters/player/player_sheet_temp.png");
fs.writeFileSync("assets/characters/player/player_sheet_temp.json", JSON.stringify({
  frame: [64, 64], cols: COLS, feet: [32, FEET], temporary: true,
  rows: rows.map((r, i) => ({ row: i, anim: r.name, dir: r.dir, frames: r.frames.length, fps: r.fps, loop: r.loop })),
}, null, 1));

// превью: по одному ряду на анимацию (down) + 4 направления idle + 1x
const items = [];
for (const r of rows) if (r.dir === "down") items.push({ buf: (() => { const s = new P.Buf(64 * r.frames.length, 64); r.frames.forEach((f, i) => s.sprite(f, i * 64, 0)); return s; })(), label: r.name.toUpperCase(), scale: 2 });
const idle4 = new P.Buf(256, 64); DIRS.forEach((d, i) => idle4.sprite(rows.find(r => r.name === "walk" && r.dir === d).frames[1], i * 64, 0));
items.push({ buf: idle4, label: "WALK DIRS", scale: 3 });
items.push({ buf: idle4, label: "1X", scale: 1 });
P.save(P.sheet(items, { cols: 1 }), "assets/characters/player/_preview/hero_sheet_preview.png");
fs.writeFileSync("assets/characters/player/_preview/hero_walk_down.gif", P.gif(rows.find(r => r.name === "walk" && r.dir === "down").frames.map(f => { const g = new P.Buf(64, 64); g.clear([40, 50, 56]); g.sprite(f, 0, 0); return g; }), { delay: 100, scale: 4 }));
console.log("rows", rows.length, "sheet", sheet.w, sheet.h);
