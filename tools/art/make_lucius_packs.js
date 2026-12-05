// Апостол Люций — спрайты из готовых паков (замена нарисованных кодом, make_lucius.js остаётся как запасной вариант).
//  1) Человеческий облик — Wizard, Gothicvania Church (ansimuz, CC0): 6 кадров покоя + 9 кадров
//     заклинания с огнём. Перекраска в бело-золотые ризы, огонь — золотой. Смотрит вправо.
//  2) Демонический облик (Vas Pestis) — Hell-Beast, Gothicvania Patreon's Collection (ansimuz, CC0):
//     покой (6), выдох пламени (4). Цвета оригинальные. Смотрит влево.
// Оба увеличены ×2 без сглаживания, чтобы босс был крупнее героя.
//   node tools/art/make_lucius_packs.js → assets/adapted/characters/bosses/lucius_human.{png,json}, lucius_vessel.{png,json}
const L = require("./enemy_lib.js");
const { P, load, save, h2, recolor, all, flash, feetOf, sheetOf, frames, cells } = L;
const R = (a) => a.map(h2);

function x2(b) {
  const o = new P.Buf(b.w * 2, b.h * 2);
  for (let y = 0; y < o.h; y++) for (let x = 0; x < o.w; x++) o.px[y * o.w + x] = b.px[(y >> 1) * b.w + (x >> 1)];
  return o;
}
function bbox(b) {
  let x0 = b.w, y0 = b.h, x1 = -1, y1 = -1;
  for (let y = 0; y < b.h; y++) for (let x = 0; x < b.w; x++) if (b.px[y * b.w + x] >>> 24) {
    x0 = Math.min(x0, x); x1 = Math.max(x1, x); y0 = Math.min(y0, y); y1 = Math.max(y1, y);
  }
  return [x0, y0, x1, y1];
}
// разрезать ленту на кадры fw×h, разложить по ячейкам cw×ch (по центру снизу), увеличить ×2
const prep = (list, cw, ch) => {
  const strip = cells(list, cw, ch);
  return frames(strip, cw).map(x2);
};

// ---------------------------------------------------------------- человеческий облик
{
  const sheet = load("gothicvania_church_files/files/SPRITES/wizard/spritesheet/wizard.png");
  const rules = [
    [([h, s, l]) => s > 0.35 && l > 0.4, R(["a87830", "e0b860", "fff0b0"]), 0.15, 1],          // огонь, отделка → золото
    [all, R(["3a3428", "9a8e78", "d8ceb8", "f2ece0", "ffffff"]), 0.28, 1],                      // ризы → бело-кремовые
  ];
  const fr = prep(frames(recolor(sheet, rules), 81), 81, 66);   // 15 кадров
  const idle = fr.slice(0, 6), cast = fr.slice(6, 15);
  const [buf, meta] = sheetOf({
    idle, cast,
    hurt: [flash(idle[0], 0.6), idle[1]],
  }, [162, 132], feetOf(idle[0]), "Wizard — Gothicvania Church, ansimuz (CC0); бело-золотые ризы, ×2: Апостол Люций", {
    idle: { from: ["idle"], fps: 7, loop: true },
    walk: { from: ["idle"], fps: 11, loop: true },
    cast: { from: ["cast"], fps: 12 },
    raise: { from: ["cast"], fps: 10 },
    strike: { from: ["cast"], fps: 16 },
    hurt: { from: ["hurt"], fps: 8 },
    read: { from: ["idle"], fps: 3, loop: true },
    look: { from: ["idle"], fps: 4, loop: true },
    kneel: { from: ["idle"], fps: 2, loop: true },
  });
  // точнее: raise — первые 4 кадра заклинания, strike — выброс огня
  meta.anims.raise.frames = meta.anims.cast.frames.slice(0, 4);
  meta.anims.strike.frames = meta.anims.cast.frames.slice(4);
  meta.anims.kneel.frames = [meta.anims.idle.frames[0]];
  save(buf, "characters/bosses/lucius_human.png", meta);
  const bb = bbox(idle[0]);
  console.log("human feet", meta.feet, "bbox", bb, "height", bb[3] - bb[1] + 1, "width", bb[2] - bb[0] + 1);
}

// ---------------------------------------------------------------- демонический облик
{
  const base = "gothicvania_patreon_collection/files/Hell-Beast-Files/PNG/without-stroke/";
  const idleS = frames(load(base + "hell-beast-idle.png"), 55);
  const breathS = frames(load(base + "hell-beast-breath.png"), 64);
  const fr = prep([...idleS, ...breathS], 72, 67);
  const idle = fr.slice(0, 6), breath = fr.slice(6, 10);
  const [vb, vm] = sheetOf({ idle, breath, hurt: [flash(idle[0], 0.6), idle[1]] },
    [144, 134], feetOf(idle[0]), "Hell-Beast — Gothicvania Patreon's Collection, ansimuz (CC0); ×2: Vas Pestis", {
      idle: { from: ["idle"], fps: 8, loop: true },
      walk: { from: ["idle"], fps: 12, loop: true },
      cast: { from: ["breath"], fps: 8 },
      raise: { from: ["breath"], fps: 6 },
      strike: { from: ["breath"], fps: 10 },
      hurt: { from: ["hurt"], fps: 8 },
    });
  vm.anims.raise.frames = vm.anims.raise.frames.slice(0, 2);
  save(vb, "characters/bosses/lucius_vessel.png", vm);
  const bb = bbox(idle[0]);
  console.log("vessel feet", vm.feet, "bbox", bb, "height", bb[3] - bb[1] + 1, "width", bb[2] - bb[0] + 1);
}
