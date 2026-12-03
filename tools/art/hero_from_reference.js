// Превью (codixel, шаги 1–2): перевод концепта героя в пиксели.
// node tools/art/hero_from_reference.js <ref.png> <out_dir>
const P = require(process.env.CODIXEL || "C:/Users/user/.claude/skills/codixel/core/pixel.js");
const path = require("path");
const [, , refPath, outDir] = process.argv;

const ref = P.load(refPath);
// полный рост героя — левая половина листа
const body = P.crop(ref, 160, 10, 470, 1000);
const cut = P.trim(P.removeBg(body, { tol: 30, erode: 1, flood: false }), 0);

// палитра этапа 02 (герой + общие тени)
const PAL = [
  [13, 21, 27], [22, 38, 46], [41, 61, 69], [51, 44, 39], [102, 80, 61],
  [68, 74, 50], [73, 42, 50], [133, 74, 58], [190, 133, 68], [186, 165, 140],
  [89, 119, 123], [64, 86, 96],
  [96, 92, 74], [120, 112, 92], [150, 120, 95], [40, 36, 34],
];

const out = [];
for (const h of [48, 56]) {
  const w = Math.round(cut.w * h / cut.h);
  const q = P.quantize(cut, 14, { dither: true }).buf; // цвета концепта, на полном размере
  let px = P.resize(q, w, h, { mode: true });
  px = P.cleanup(px, { tol: 20 });
  px = P.smoothEdge(px);
  out.push({ buf: px, label: `H${h}`, scale: 6 });
}
const refSmall = P.resize(cut, Math.round(cut.w * 336 / cut.h), 336);
P.save(P.sheet([{ buf: refSmall, label: "REF", scale: 1 }, ...out, { buf: out[0].buf, label: "1X", scale: 1 }]),
  path.join(outDir, "hero_reference_preview.png"));
P.save(out[0].buf, path.join(outDir, "hero_reference_h48.png"));
console.log("ok", cut.w, cut.h);
