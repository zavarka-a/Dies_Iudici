// Пропсы этапа 05, нарисованные кодом (codixel pixel.js) в палитре уровня:
//   node tools/art/make_stage05_props.js  → assets/environment/stage05/*.png
// brazier.png 24×28 — чаша для огненного шара; resonance_crystal.png 16×30 — кристалл для сферы рикошета;
// iron_door.png 24×64 — запертая дверь/сокращение. Свет сверху-слева.
const P = require(process.env.CODIXEL || "C:/Users/user/.claude/skills/codixel/core/pixel.js");
const OUT = "assets/environment/stage05/";
const K = {
  abyss: [13, 21, 27], night: [22, 38, 46], stone: [41, 61, 69], slate: [64, 86, 96], mist: [89, 119, 123],
  iron: [44, 50, 54], ironL: [86, 96, 98], ironD: [26, 30, 33], brass: [160, 118, 62], brassL: [210, 168, 96],
  wood: [51, 44, 39], woodL: [78, 64, 50], vio: [96, 80, 170], vioL: [170, 150, 240], vioD: [52, 40, 100], white: [236, 230, 255],
};
const save = (b, n) => P.save(b, OUT + n + ".png");

// ---- чаша: железная чаша на треноге, внутри угли (тёмные — без огня)
{
  const b = new P.Buf(24, 28);
  b.line(6, 27, 10, 16, K.ironD, 2); b.line(17, 27, 13, 16, K.ironD, 2); b.line(12, 27, 12, 16, K.iron, 1);
  b.rect(10, 15, 14, 17, K.iron);
  // чаша
  for (let y = 8; y < 15; y++) {
    const w = 11 - (y - 8) * 0.9;
    for (let x = Math.round(12 - w); x < Math.round(12 + w); x++) {
      const u = (x - (12 - w)) / (2 * w);
      b.pset(x, y, u < 0.3 ? K.ironL : u > 0.75 ? K.ironD : K.iron);
    }
  }
  b.rect(1, 7, 23, 9, K.ironL); b.rect(1, 8, 23, 9, K.iron);
  b.rect(5, 6, 19, 7, K.ironD);
  for (const [x, c] of [[6, K.wood], [9, K.woodL], [12, K.wood], [15, K.woodL], [17, K.wood]]) b.rect(x, 5, x + 2, 7, c);
  b.pset(3, 8, K.brass); b.pset(20, 8, K.brass);
  save(b, "brazier");
}

// ---- кристалл резонанса на каменном основании
{
  const b = new P.Buf(16, 30);
  b.rect(2, 25, 14, 30, K.stone); b.rect(2, 25, 14, 26, K.slate); b.rect(1, 28, 15, 30, K.night);
  const pts = [[8, 2], [12, 9], [11, 24], [5, 24], [4, 9]];
  b.poly(pts, K.vio);
  b.poly([[8, 2], [4, 9], [5, 24], [7, 24], [7, 8]], K.vioL);
  b.poly([[8, 2], [12, 9], [11, 24], [10, 24], [9, 8]], K.vioD);
  b.line(7, 5, 6, 14, K.white, 1);
  b.pset(9, 18, K.vioL);
  save(b, "resonance_crystal");
}

// ---- кованая дверь 24×64
{
  const b = new P.Buf(24, 64);
  b.rect(0, 0, 24, 64, K.wood);
  for (let x = 0; x < 24; x += 6) { b.rect(x, 0, x + 1, 64, K.ironD); b.rect(x + 1, 0, x + 2, 64, K.woodL); }
  for (const y of [6, 28, 54]) { b.rect(0, y, 24, y + 3, K.iron); b.rect(0, y, 24, y + 1, K.ironL); for (let x = 2; x < 24; x += 5) b.pset(x, y + 1, K.brass); }
  b.rect(17, 34, 21, 40, K.brass); b.rect(18, 36, 20, 39, K.ironD);
  b.rect(0, 0, 1, 64, K.ironD); b.rect(23, 0, 24, 64, K.ironD);
  save(b, "iron_door");
}
console.log("ok");
