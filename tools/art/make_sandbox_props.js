// ВРЕМЕННЫЕ пропсы Player Sandbox, нарисованные кодом в палитре этапа 02.
//   node tools/art/make_sandbox_props.js   → assets/environment/sandbox/*.png
// Свет сверху-слева. Тайлы пола 64×64 бесшовные. НЕ финальная графика.
const P = require(process.env.CODIXEL || "C:/Users/user/.claude/skills/codixel/core/pixel.js");
const OUT = "assets/environment/sandbox/";
const H = (h) => [parseInt(h.slice(1, 3), 16), parseInt(h.slice(3, 5), 16), parseInt(h.slice(5, 7), 16)];
const K = {
  abyss: H("#0D151B"), night: H("#16262E"), stone: H("#293D45"), slate: H("#405660"), mist: H("#59777B"),
  moon: H("#B3C8BC"), wood: H("#332C27"), leather: H("#66503D"), moss: H("#444A32"), burg: H("#492A32"),
  crimson: H("#854A3A"), candle: H("#BE8544"), parch: H("#BAA58C"), aether: H("#68BFB4"),
  woodL: [78, 64, 50], iron: [44, 50, 54], ironL: [86, 96, 98], aetherD: [52, 120, 116], aetherL: [170, 228, 214],
  brass: [160, 118, 62], candleL: [236, 196, 120], mud: [36, 34, 30], mudL: [54, 50, 42],
};
const rng = P.rng(7);
const save = (b, n) => P.save(b, OUT + n + ".png");

// ---------------------------------------------------------------- пол: каменные плиты
{
  const b = new P.Buf(64, 64);
  const slabs = [[0, 0, 32, 32], [32, 0, 32, 32], [-16, 32, 32, 32], [16, 32, 32, 32], [48, 32, 32, 32]];
  for (const [sx, sy, w, h] of slabs) {
    const tone = rng() < 0.5 ? K.stone : P.mix(K.stone, K.slate, 0.25);
    for (let y = sy; y < sy + h; y++) for (let x = sx; x < sx + w; x++) {
      const X = ((x % 64) + 64) % 64;
      let c = tone;
      const u = (x - sx) / w, v = (y - sy) / h;
      if (u + v > 1.45 && (x + y) % 2 === 0) c = K.night;          // ручной дизеринг в тени плиты
      if (u + v < 0.35 && (x + y) % 2 === 0) c = P.mix(tone, K.slate, 0.6);
      if (y === sy || x === sx) c = K.night;                           // шов
      if ((y === sy + 1 && x > sx) || (x === sx + 1 && y > sy)) c = P.mix(tone, K.slate, 0.5);
      b.pset(X, y, c);
    }
  }
  for (let i = 0; i < 10; i++) { // кластеры фактуры 2×1, без шума по пикселю
    const x = Math.floor(rng() * 62), y = Math.floor(rng() * 62);
    b.rect(x, y, x + 2, y + 1, rng() < 0.5 ? K.night : K.slate);
  }
  save(b, "stone_floor");
}

// ---------------------------------------------------------------- мокрая земля
{
  const b = new P.Buf(64, 64);
  b.clear(K.mud);
  for (let y = 0; y < 64; y++) for (let x = 0; x < 64; x++) {
    const n = P.fbm ? P.fbm(x / 16, y / 16, 3) : 0.5;
    if (n > 0.58) b.pset(x, y, K.mudL); else if (n < 0.38 && (x + y) % 2 === 0) b.pset(x, y, K.abyss);
  }
  for (let i = 0; i < 7; i++) { // лужи: горизонтальные блики
    const x = Math.floor(rng() * 54), y = Math.floor(rng() * 60);
    b.rect(x, y, x + 8, y + 3, K.night);
    b.rect(x + 1, y + 1, x + 5, y + 2, K.mist);
  }
  save(b, "wet_ground");
}

// ---------------------------------------------------------------- стена: фасад 32×48 (тайлится по X)
{
  const b = new P.Buf(32, 48);
  b.rect(0, 0, 32, 8, K.slate);
  b.rect(0, 0, 32, 1, K.mist);
  b.rect(0, 7, 32, 8, K.night);
  for (let r = 0; r < 4; r++) {
    const y = 8 + r * 10, off = r % 2 ? 8 : 0;
    b.rect(0, y, 32, y + 10, r > 2 ? P.mix(K.stone, K.night, 0.4) : K.stone);
    b.rect(0, y, 32, y + 1, K.night);
    for (let x = off; x < 32; x += 16) { b.rect(x, y, x + 1, y + 10, K.night); b.rect(x + 1, y + 1, x + 6, y + 2, P.mix(K.stone, K.slate, 0.5)); }
    for (let x = 0; x < 32; x++) if ((x + r) % 2 === 0) b.pset(x, y + 9, K.night);
  }
  b.rect(0, 46, 32, 48, K.abyss);
  save(b, "wall_face");
}

// ---------------------------------------------------------------- колонна 24×64
{
  const b = new P.Buf(24, 64);
  b.rect(2, 0, 22, 6, K.slate); b.rect(2, 0, 22, 1, K.mist); b.rect(2, 5, 22, 6, K.night);
  b.rect(4, 6, 20, 56, K.stone);
  b.rect(4, 6, 7, 56, P.mix(K.stone, K.slate, 0.6));
  b.rect(16, 6, 20, 56, K.night);
  for (let y = 14; y < 56; y += 10) b.rect(4, y, 20, y + 1, K.night);
  for (let y = 7; y < 56; y++) if (y % 2) b.pset(15, y, K.night);
  b.rect(1, 56, 23, 64, K.slate); b.rect(1, 56, 23, 57, K.mist); b.rect(1, 62, 23, 64, K.night);
  save(b, "pillar");
}

// ---------------------------------------------------------------- деревянная опора 16×56
{
  const b = new P.Buf(16, 56);
  b.rect(4, 0, 12, 56, K.wood);
  b.rect(4, 0, 6, 56, K.woodL);
  for (let y = 3; y < 54; y += 7) b.rect(7, y, 8, y + 4, K.abyss);
  b.rect(0, 6, 16, 10, K.woodL); b.rect(0, 9, 16, 10, K.abyss);
  b.rect(5, 20, 11, 22, K.iron); b.rect(5, 40, 11, 42, K.iron);
  save(b, "wood_support");
}

// ---------------------------------------------------------------- ящик 28×28 (верх + фасад)
{
  const b = new P.Buf(28, 28);
  b.rect(1, 2, 27, 10, K.woodL); b.rect(1, 2, 27, 3, K.parch.map(v => v * 0.55));
  b.rect(1, 10, 27, 27, K.wood);
  for (let x = 1; x < 27; x += 6) b.rect(x, 10, x + 1, 27, K.abyss);
  b.rect(1, 10, 27, 11, K.abyss); b.rect(1, 26, 27, 27, K.abyss);
  b.line(2, 12, 25, 25, K.leather);
  b.rect(0, 2, 1, 27, K.abyss); b.rect(27, 2, 28, 27, K.abyss);
  save(b, "crate");
}

// ---------------------------------------------------------------- сундук 28×22 (закрыт / открыт)
for (const open of [false, true]) {
  const b = new P.Buf(28, 22);
  b.rect(1, 9, 27, 21, K.burg);
  b.rect(1, 9, 27, 10, K.abyss);
  b.rect(4, 9, 6, 21, K.brass); b.rect(22, 9, 24, 21, K.brass);
  if (!open) {
    b.rect(1, 2, 27, 9, P.mix(K.burg, K.crimson, 0.35));
    b.rect(1, 2, 27, 3, K.crimson);
    b.rect(4, 2, 6, 9, K.brass); b.rect(22, 2, 24, 9, K.brass);
    b.rect(12, 7, 16, 12, K.candle);
  } else {
    b.rect(1, 0, 27, 4, P.mix(K.burg, K.crimson, 0.35));
    b.rect(2, 4, 26, 9, K.abyss);
  }
  b.rect(0, 21, 28, 22, K.abyss);
  save(b, open ? "chest_open" : "chest_closed");
}

// ---------------------------------------------------------------- фонарь на шесте 12×40
{
  const b = new P.Buf(12, 40);
  b.rect(5, 12, 7, 40, K.wood); b.rect(5, 12, 6, 40, K.woodL);
  b.rect(1, 0, 11, 2, K.iron);
  b.rect(2, 2, 10, 11, K.iron);
  b.rect(3, 3, 9, 10, K.candle);
  b.rect(4, 4, 8, 9, K.candleL);
  b.rect(5, 3, 7, 10, K.iron);
  b.rect(1, 11, 11, 12, K.iron);
  save(b, "lantern");
}

// ---------------------------------------------------------------- дверь 32×48 (закрыта / открыта)
for (const open of [false, true]) {
  const b = new P.Buf(32, 48);
  // каменный портал со стрельчатым верхом
  b.poly([[0, 48], [0, 12], [16, 0], [32, 12], [32, 48]], K.slate);
  b.poly([[3, 48], [3, 14], [16, 4], [29, 14], [29, 48]], K.abyss);
  if (!open) {
    b.poly([[4, 48], [4, 15], [16, 6], [28, 15], [28, 48]], K.wood);
    for (let x = 8; x < 28; x += 5) b.rect(x, 9, x + 1, 48, K.abyss);
    b.rect(4, 18, 28, 20, K.iron); b.rect(4, 36, 28, 38, K.iron);
    b.rect(4, 18, 28, 19, K.ironL);
    b.rect(22, 27, 24, 30, K.brass);
  } else {
    b.rect(3, 15, 6, 48, K.woodL); // створка распахнута к стене
    b.rect(5, 15, 6, 48, K.abyss);
  }
  save(b, open ? "door_open" : "door_closed");
}

// ---------------------------------------------------------------- готическая арка 64×64 (проём 32)
{
  const b = new P.Buf(64, 64);
  b.poly([[0, 64], [0, 22], [10, 8], [32, 0], [54, 8], [64, 22], [64, 64], [48, 64], [48, 26], [42, 16], [32, 11], [22, 16], [16, 26], [16, 64]], K.stone);
  b.poly([[0, 64], [0, 22], [10, 8], [32, 0], [32, 3], [12, 11], [3, 24], [3, 64]], K.slate);
  b.poly([[48, 64], [48, 26], [42, 16], [32, 11], [32, 13], [40, 18], [45, 27], [45, 64]], K.night);
  for (let y = 30; y < 64; y += 8) { b.rect(0, y, 16, y + 1, K.night); b.rect(48, y, 64, y + 1, K.night); }
  b.rect(30, 1, 34, 6, K.mist); // замковый камень
  save(b, "gothic_arch");
}

// ---------------------------------------------------------------- рукопись на пюпитре 20×26
{
  const b = new P.Buf(20, 26);
  b.rect(9, 10, 11, 26, K.wood); b.rect(5, 24, 15, 26, K.wood);
  b.poly([[1, 6], [19, 6], [17, 12], [3, 12]], K.wood);
  b.poly([[2, 3], [10, 5], [10, 10], [3, 9]], K.parch);
  b.poly([[10, 5], [18, 3], [17, 9], [10, 10]], P.mix(K.parch, K.leather, 0.3));
  for (let y = 5; y < 9; y += 2) { b.rect(4, y, 9, y + 1, K.leather); b.rect(11, y, 16, y + 1, K.leather); }
  b.pset(6, 6, K.crimson);
  save(b, "manuscript");
}

// ---------------------------------------------------------------- кристалл мефирита 26×30
{
  const b = new P.Buf(26, 30);
  b.poly([[2, 30], [5, 20], [13, 24], [24, 30]], K.stone); // порода
  b.poly([[2, 30], [5, 20], [8, 22], [6, 30]], K.slate);
  const shard = (pts, lit) => { b.poly(pts, lit ? K.aether : K.aetherD); };
  shard([[10, 26], [8, 10], [12, 2], [15, 9], [15, 26]], true);
  shard([[12, 2], [15, 9], [15, 26], [17, 26], [17, 10]], false);
  shard([[16, 27], [19, 14], [22, 12], [22, 27]], false);
  shard([[16, 27], [19, 14], [20, 15], [18, 27]], true);
  shard([[4, 27], [5, 18], [8, 16], [9, 27]], true);
  b.line(11, 5, 10, 20, K.aetherL); b.pset(12, 3, K.aetherL);
  save(b, "mephirite");
}

// ---------------------------------------------------------------- алхимический инструмент 16×16
{
  const b = new P.Buf(16, 16);
  b.rect(2, 12, 14, 16, K.stone); b.rect(2, 12, 14, 13, K.slate);
  for (let a = 0; a < 24; a++) b.pset(8 + Math.round(Math.cos(a / 24 * 6.283) * 5), 6 + Math.round(Math.sin(a / 24 * 6.283) * 5), a < 12 ? K.brass : K.candle);
  b.rect(7, 5, 10, 8, K.aether); b.pset(7, 5, K.aetherL);
  b.rect(7, 11, 9, 12, K.brass);
  save(b, "alchemy_tool");
}

// ---------------------------------------------------------------- вода: 4 кадра 64×32 (бесшовно по X)
for (let f = 0; f < 4; f++) {
  const b = new P.Buf(64, 32);
  b.clear(K.abyss);
  for (let y = 0; y < 32; y++) if (y % 6 === 1) for (let x = 0; x < 64; x++) if ((x + y) % 2 === 0 && y < 4) b.pset(x, y, K.night);
  const waves = [[4, 5, 10], [30, 9, 8], [50, 15, 12], [12, 21, 9], [38, 26, 7], [56, 29, 6]];
  for (const [x0, y, len] of waves) {
    const x = (x0 + f * 2) % 64;
    for (let i = 0; i < len; i++) b.pset((x + i) % 64, y, i === 0 || i === len - 1 ? K.night : K.mist);
    b.pset((x + 2) % 64, y, K.moon);
  }
  save(b, "water_" + f);
}
console.log("props ok");
