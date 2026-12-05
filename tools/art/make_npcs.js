// NPC этапа 06 из CC0-набора Gothicvania Town (горожане с анимацией покоя), перекрашенные под
// палитру Dies Iudici: ткань (красно-малиновые тона набора) переводится в цвета персонажа,
// всё слегка приглушается. Кадры укладываются в одну полосу, низ по одной линии (ноги).
//   node tools/art/make_npcs.js  → assets/adapted/characters/npc/<id>.png (+ <id>.json: размер кадра)
const P = require(process.env.CODIXEL || "C:/Users/user/.claude/skills/codixel/core/pixel.js");
const fs = require("fs");
const SRC = "assets/external/unpacked/gothicvania-town-files/GothicVania-town-files/PNG/sprites/";
const OUT = "assets/adapted/characters/npc/";
fs.mkdirSync(OUT, { recursive: true });

// cloth: целевой оттенок (0..360), насыщенность и множитель яркости для «тканевых» пикселей.
// dim — общее затемнение; brown — что делать с коричневыми тонами (кожаные вещи, фартук).
const NPCS = {
  edgar: { src: "hat-man-idle", cloth: { h: 210, s: 0.12, l: 0.62 }, brown: { h: 30, s: 0.25, l: 0.7 }, dim: 0.88 },     // вощёный плащ дозора
  mira: { src: "woman-idle", cloth: { h: 186, s: 0.38, l: 0.72 }, brown: null, dim: 0.92 },                             // тёмно-бирюзовое платье исследовательницы
  theophil: { src: "oldman-idle", cloth: { h: 32, s: 0.22, l: 0.72 }, brown: { h: 40, s: 0.18, l: 0.8 }, dim: 0.9 },   // пыльная ряса хранителя книг
  severin: { src: "bearded-idle", cloth: { h: 350, s: 0.42, l: 0.62 }, brown: { h: 28, s: 0.42, l: 0.82 }, dim: 0.9 }, // бордовая рубаха торговца
  // этап 07 — жители второго акта (имена — из сценария; у Путника имени нет)
  traveler: { src: "hat-man-idle", cloth: { h: 25, s: 0.1, l: 0.5 }, brown: { h: 25, s: 0.22, l: 0.62 }, dim: 0.86 },    // Путник: потёртый серо-бурый дорожный плащ
  martin: { src: "bearded-idle", cloth: { h: 44, s: 0.18, l: 0.95 }, brown: { h: 40, s: 0.3, l: 0.85 }, dim: 0.95 },    // привратник: светлая ливрея учения
  martha: { src: "woman-idle", cloth: { h: 28, s: 0.3, l: 0.66 }, brown: null, dim: 0.9 },                              // хозяйка гостевого дома: выцветшее коричневое платье
  ella: { src: "woman-idle", cloth: { h: 205, s: 0.32, l: 0.86 }, brown: null, dim: 0.95 },                              // девочка: голубое платье (масштаб 0,72 в игре)
  greta: { src: "woman-idle", cloth: { h: 110, s: 0.24, l: 0.55 }, brown: null, dim: 0.86 },                             // травница: тёмно-зелёная шаль
  adrian: { src: "bearded-idle", cloth: { h: 30, s: 0.35, l: 0.6 }, brown: { h: 26, s: 0.35, l: 0.7 }, dim: 0.88 },      // звонарь: рабочая куртка
  stefan: { src: "oldman-idle", cloth: { h: 345, s: 0.34, l: 0.6 }, brown: { h: 44, s: 0.4, l: 0.9 }, dim: 0.9 },        // староста: бордовый кафтан с позолотой
  emil: { src: "hat-man-idle", cloth: { h: 200, s: 0.06, l: 0.88 }, brown: { h: 30, s: 0.1, l: 0.7 }, dim: 0.9 },        // бывший помощник: серо-белый халат
  // призрачные «жители» иллюзии (ходьба и покой)
  ph_man: { src: "hat-man-walk", cloth: { h: 38, s: 0.4, l: 0.9 }, brown: { h: 34, s: 0.3, l: 0.9 }, dim: 1.0 },
  ph_man_idle: { src: "hat-man-idle", cloth: { h: 38, s: 0.4, l: 0.9 }, brown: { h: 34, s: 0.3, l: 0.9 }, dim: 1.0 },
  ph_woman: { src: "woman-walk", cloth: { h: 18, s: 0.45, l: 0.95 }, brown: null, dim: 1.0 },
  ph_woman_idle: { src: "woman-idle", cloth: { h: 18, s: 0.45, l: 0.95 }, brown: null, dim: 1.0 },
  ph_old: { src: "oldman-walk", cloth: { h: 90, s: 0.3, l: 0.9 }, brown: { h: 40, s: 0.3, l: 0.9 }, dim: 1.0 },
  ph_old_idle: { src: "oldman-idle", cloth: { h: 90, s: 0.3, l: 0.9 }, brown: { h: 40, s: 0.3, l: 0.9 }, dim: 1.0 },
  ph_beard: { src: "bearded-walk", cloth: { h: 200, s: 0.3, l: 0.95 }, brown: { h: 30, s: 0.3, l: 0.9 }, dim: 1.0 },
  ph_beard_idle: { src: "bearded-idle", cloth: { h: 200, s: 0.3, l: 0.95 }, brown: { h: 30, s: 0.3, l: 0.9 }, dim: 1.0 },
};

function toHsl([r, g, b]) {
  r /= 255; g /= 255; b /= 255;
  const mx = Math.max(r, g, b), mn = Math.min(r, g, b), l = (mx + mn) / 2;
  if (mx === mn) return [0, 0, l];
  const d = mx - mn, s = l > 0.5 ? d / (2 - mx - mn) : d / (mx + mn);
  let h = mx === r ? (g - b) / d + (g < b ? 6 : 0) : mx === g ? (b - r) / d + 2 : (r - g) / d + 4;
  return [h * 60, s, l];
}
function fromHsl(h, s, l) {
  h = ((h % 360) + 360) % 360 / 360;
  if (s === 0) return [l * 255, l * 255, l * 255];
  const q = l < 0.5 ? l * (1 + s) : l + s - l * s, p = 2 * l - q;
  const f = (t) => { t = (t + 1) % 1; return t < 1 / 6 ? p + (q - p) * 6 * t : t < 1 / 2 ? q : t < 2 / 3 ? p + (q - p) * (2 / 3 - t) * 6 : p; };
  return [f(h + 1 / 3) * 255, f(h) * 255, f(h - 1 / 3) * 255];
}

for (const id in NPCS) {
  const o = NPCS[id];
  const dir = SRC + o.src + "/";
  const files = fs.readdirSync(dir).filter((f) => f.endsWith(".png")).sort((a, b) => parseInt(a.match(/(\d+)\.png$/)[1]) - parseInt(b.match(/(\d+)\.png$/)[1]));
  const frames = files.map((f) => P.load(dir + f));
  const fw = Math.max(...frames.map((f) => f.w)), fh = Math.max(...frames.map((f) => f.h));
  const sheet = new P.Buf(fw * frames.length, fh);
  frames.forEach((fr, i) => {
    const ox = i * fw + Math.floor((fw - fr.w) / 2), oy = fh - fr.h;
    for (let y = 0; y < fr.h; y++) for (let x = 0; x < fr.w; x++) {
      const c = fr.px[y * fr.w + x];
      if (((c >>> 24) & 255) < 128) continue;
      let rgb = P.unpack(c);
      const [h, s, l] = toHsl(rgb);
      const cloth = s > 0.3 && (h >= 300 || h < 12);              // малиново-красная ткань набора
      const skin = h >= 12 && h < 40 && s > 0.25 && l > 0.55;      // кожа — не трогаем
      const brown = !skin && h >= 12 && h < 45 && s > 0.2 && l <= 0.55;
      if (cloth) rgb = fromHsl(o.cloth.h, o.cloth.s, l * o.cloth.l);
      else if (brown && o.brown) rgb = fromHsl(o.brown.h, o.brown.s, l * o.brown.l + 0.04);
      rgb = rgb.map((v) => v * o.dim);
      sheet.pset(ox + x, oy + y, [Math.round(rgb[0]), Math.round(rgb[1]), Math.round(rgb[2])]);
    }
  });
  P.save(sheet, OUT + id + ".png");
  fs.writeFileSync(OUT + id + ".json", JSON.stringify({ frame_w: fw, frame_h: fh, frames: frames.length, source: o.src }));
  console.log(id, fw + "x" + fh, frames.length, "frames");
}
