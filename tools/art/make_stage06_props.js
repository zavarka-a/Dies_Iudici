// Пропсы этапа 06, нарисованные кодом (codixel pixel.js) в палитре уровня, свет сверху-слева:
//   node tools/art/make_stage06_props.js → assets/environment/stage06/*.png
// lectern 18×26 — пюпитр с раскрытой книгой; bookshelf 34×50 — стеллаж; book_stack 14×9 — стопка книг;
// table_notes 30×16 — столик с бумагами и образцами; sack 14×12 — мешок; banner 12×34 — знамя дозора;
// candles 12×10 — свечи; chain 5×40 — цепь; letter 10×6 — письмо; mephirite_sample 6×6 — образец.
const P = require(process.env.CODIXEL || "C:/Users/user/.claude/skills/codixel/core/pixel.js");
const fs = require("fs");
const OUT = "assets/environment/stage06/";
fs.mkdirSync(OUT, { recursive: true });
const K = {
  woodD: [34, 26, 22], wood: [58, 44, 34], woodL: [86, 66, 48], parch: [196, 176, 138], parchD: [150, 128, 96],
  ink: [60, 44, 32], bur: [92, 30, 34], burL: [128, 46, 46], teal: [30, 74, 78], tealL: [52, 110, 110],
  brown: [96, 64, 40], brownL: [130, 92, 56], iron: [44, 50, 54], ironL: [86, 96, 98], gold: [176, 134, 70],
  wax: [214, 200, 170], flame: [255, 214, 120], flameL: [255, 246, 200], sack: [110, 92, 66], sackL: [140, 120, 88], sackD: [76, 62, 46],
  meph: [70, 200, 190], mephL: [170, 250, 240],
};
const save = (b, n) => P.save(b, OUT + n + ".png");

// пюпитр
{
  const b = new P.Buf(18, 26);
  b.rect(8, 10, 10, 24, K.wood); b.rect(8, 10, 8, 24, K.woodL);
  b.rect(4, 24, 14, 26, K.woodD); b.rect(5, 23, 13, 24, K.wood);
  for (let x = 1; x < 17; x++) { const y = 9 - Math.round((x - 1) * 0.15); b.rect(x, y, x + 1, y + 2, x < 9 ? K.woodL : K.wood); }
  // раскрытая книга
  for (let x = 2; x < 16; x++) { const y = 6 - Math.round((x - 2) * 0.15) - (x === 8 || x === 9 ? 0 : 1); b.rect(x, y, x + 1, y + 2, x < 9 ? K.parch : K.parchD); }
  b.pset(8, 5, K.ink); b.pset(9, 5, K.ink);
  for (const x of [3, 5, 11, 13]) b.pset(x, 6 - Math.round((x - 2) * 0.15), K.ink);
  save(b, "lectern");
}
// стеллаж
{
  const b = new P.Buf(34, 50);
  b.rect(0, 0, 34, 50, K.woodD); b.rect(2, 2, 32, 48, [26, 20, 18]);
  b.rect(0, 0, 2, 50, K.wood); b.rect(32, 0, 34, 50, K.wood); b.rect(0, 0, 34, 2, K.woodL);
  const cols = [K.bur, K.teal, K.brown, K.burL, K.tealL, K.brownL, K.ink];
  const r = P.rng(42);
  for (const sy of [14, 30, 46]) {
    b.rect(0, sy, 34, sy + 2, K.wood); b.rect(0, sy, 34, sy, K.woodL);
    let x = 3;
    while (x < 31) {
      const w = 2 + Math.floor(r() * 2), h = 8 + Math.floor(r() * 4), c = cols[Math.floor(r() * cols.length)];
      if (r() < 0.12) { x += 2; continue; }               // пустое место на полке
      if (x + w > 31) break;
      b.rect(x, sy - h, x + w, sy, c); b.rect(x, sy - h, x + 1, sy, P.unpack(P.mix(P.col(c), P.col([255, 240, 210]), 0.25)));
      if (h > 9) b.pset(x + 1, sy - h + 2, K.gold);
      x += w;
    }
  }
  save(b, "bookshelf");
}
// стопка книг
{
  const b = new P.Buf(14, 9);
  b.rect(1, 6, 13, 9, K.bur); b.rect(1, 6, 13, 7, K.burL); b.rect(12, 7, 13, 9, K.parch);
  b.rect(2, 3, 12, 6, K.teal); b.rect(2, 3, 12, 4, K.tealL); b.rect(11, 4, 12, 6, K.parch);
  b.rect(3, 0, 11, 3, K.brown); b.rect(3, 0, 11, 1, K.brownL); b.pset(6, 1, K.gold);
  save(b, "book_stack");
}
// столик с бумагами и образцами (Мира)
{
  const b = new P.Buf(30, 16);
  b.rect(1, 6, 29, 8, K.woodL); b.rect(1, 8, 29, 9, K.woodD);
  b.rect(3, 9, 5, 16, K.wood); b.rect(25, 9, 27, 16, K.wood);
  b.rect(4, 3, 12, 6, K.parch); b.rect(6, 2, 14, 5, K.parchD); b.pset(7, 3, K.ink); b.pset(9, 3, K.ink); b.pset(11, 4, K.ink);
  b.rect(17, 3, 19, 6, K.meph); b.pset(17, 3, K.mephL); b.rect(21, 4, 23, 6, K.meph); b.pset(22, 4, K.mephL);
  b.rect(24, 1, 27, 6, K.iron); b.pset(25, 2, K.flame);
  save(b, "table_notes");
}
// мешок
{
  const b = new P.Buf(14, 12);
  for (let y = 0; y < 12; y++) for (let x = 0; x < 14; x++) {
    const dx = (x - 6.5) / 6.5, dy = (y - 7) / 5;
    if (dx * dx + dy * dy * (y < 7 ? 1.6 : 0.9) > 1) continue;
    b.pset(x, y, x < 5 ? K.sackL : x > 10 ? K.sackD : K.sack);
  }
  b.rect(5, 0, 9, 2, K.sackD); b.pset(6, 1, K.brownL);
  save(b, "sack");
}
// знамя дозора (тёмная ткань, выцветший знак)
{
  const b = new P.Buf(12, 34);
  b.rect(0, 0, 12, 2, K.iron); b.rect(0, 0, 12, 1, K.ironL);
  for (let y = 2; y < 34; y++) for (let x = 1; x < 11; x++) {
    if (y > 28 && Math.abs(x - 5.5) < (y - 28) * 0.9) continue;
    b.pset(x, y, x < 3 ? [60, 24, 26] : x > 8 ? [36, 14, 16] : [48, 18, 20]);
  }
  for (const [x, y] of [[5, 9], [6, 9], [4, 10], [7, 10], [5, 11], [6, 11], [5, 12], [6, 12], [5, 13], [6, 13], [4, 14], [7, 14]]) b.pset(x, y, [130, 104, 66]);
  save(b, "banner");
}
// свечи
{
  const b = new P.Buf(12, 10);
  for (const [x, h] of [[1, 5], [5, 7], [9, 4]]) { b.rect(x, 10 - h, x + 2, 10, K.wax); b.pset(x, 10 - h, [240, 230, 205]); b.pset(x + 1, 10 - h - 1, K.flame); b.pset(x + 1, 10 - h - 2, K.flameL); }
  b.rect(0, 9, 12, 10, [120, 110, 92]);
  save(b, "candles");
}
// цепь
{
  const b = new P.Buf(5, 40);
  for (let y = 0; y < 40; y += 4) { const odd = (y / 4) % 2; if (odd) { b.rect(2, y, 3, y + 4, K.ironL); } else { b.rect(1, y, 4, y + 4, K.iron); b.rect(2, y + 1, 3, y + 3, [0, 0, 0, 0]); b.pset(1, y, K.ironL); } }
  save(b, "chain");
}
// письмо и образец
{
  const b = new P.Buf(10, 6); b.rect(0, 0, 10, 6, K.parch); b.rect(0, 5, 10, 6, K.parchD); b.pset(5, 2, K.bur); b.pset(4, 3, K.bur); b.pset(5, 3, K.burL);
  save(b, "letter");
  const m = new P.Buf(6, 6); m.rect(1, 1, 5, 6, K.meph); m.pset(2, 1, K.mephL); m.pset(2, 2, K.mephL); m.pset(4, 4, [40, 140, 140]);
  save(m, "mephirite_sample");
}
console.log("stage06 props ok");
