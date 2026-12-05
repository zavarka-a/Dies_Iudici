// «Ожившие картины» второго уровня (этап 07, §4 и §42) — нарисованы кодом (codixel pixel.js).
// Каждая картина: плоская композиция (poly/rect/blob) → «живописный» проход мазками, которые берут
// цвет композиции и ложатся по полю направлений → зерно холста и потемневший лак по краям.
// Картина собирается из слоёв (параллакс), а движение (облака, дым, свечи, ткань, птицы, жители)
// добавляет игра: scripts/act2/paintings_cutscene.gd читает точки из data/paintings.json.
//   node tools/art/make_paintings.js → assets/adapted/paintings/<id>_<layer>.png, data/paintings.json
const fs = require("fs");
const path = require("path");
const P = require(path.join(process.env.USERPROFILE || process.env.HOME, ".claude/skills/codixel/core/pixel.js"));
const ROOT = path.resolve(__dirname, "../..");
const OUT = path.join(ROOT, "assets/adapted/paintings");
fs.mkdirSync(OUT, { recursive: true });

const W = 480, H = 270;      // кадр 426×240 + запас под медленный проезд камеры
let seed = 1;
const rnd = () => ((seed = (seed * 1103515245 + 12345) & 0x7fffffff) / 0x7fffffff);
const rr = (a, b) => a + rnd() * (b - a);
const mix = (a, b, t) => a.map((x, i) => Math.round(x + (b[i] - x) * t));
const unpack = (v) => [v & 255, (v >>> 8) & 255, (v >>> 16) & 255, v >>> 24];
const clamp = (v) => Math.max(0, Math.min(255, v));

const C = {
  umber: [38, 28, 24], umberL: [70, 52, 40], ochre: [150, 110, 62], gold: [214, 172, 96], goldL: [240, 214, 150],
  sky: [220, 184, 128], skyHi: [236, 214, 170], dusk: [150, 104, 90], blue: [92, 104, 128], blueD: [52, 60, 80],
  green: [62, 72, 48], greenD: [36, 44, 32], stone: [150, 136, 118], stoneD: [92, 82, 74], roof: [112, 60, 46],
  roofD: [74, 40, 34], white: [226, 218, 196], cloth: [190, 60, 52], night: [26, 24, 34], warm: [255, 200, 120],
  cold: [120, 140, 180], skin: [214, 176, 148],
};

// ---------------------------------------------------------------- живописный проход
function paint(plan, opt = {}) {
  const out = new P.Buf(plan.w, plan.h);
  const dens = opt.dens || 0.9, jit = opt.jit || 9;
  // подмалёвок: плоский цвет, чтобы между мазками не было дыр
  out.px.set(plan.px);
  const n = Math.round(plan.w * plan.h * dens / 3);
  for (let i = 0; i < n; i++) {
    const x = rr(0, plan.w), y = rr(0, plan.h);
    const v = plan.get(x, y);
    if (!(v >>> 24)) continue;
    const base = unpack(v);
    const j = rr(-jit, jit), warm = rr(-3, 3);
    const c = [clamp(base[0] + j + warm), clamp(base[1] + j), clamp(base[2] + j - warm)];
    const ang = (opt.ang || 0) + Math.sin(x * 0.05 + y * 0.03) * 0.6 + rr(-0.3, 0.3);
    const len = rr(2, opt.len || 5);
    for (let t = 0; t < len; t++) {
      const px = x + Math.cos(ang) * t, py = y + Math.sin(ang) * t;
      if (plan.get(px, py) >>> 24) out.pset(px, py, c);
    }
  }
  return out;
}
// зерно холста и потемневший лак по краям (только у заднего слоя)
function varnish(b, strength = 0.55) {
  for (let y = 0; y < b.h; y++) for (let x = 0; x < b.w; x++) {
    const v = b.px[y * b.w + x];
    if (!(v >>> 24)) continue;
    const c = unpack(v);
    const dx = (x - b.w / 2) / (b.w / 2), dy = (y - b.h / 2) / (b.h / 2);
    const vig = Math.max(0, Math.sqrt(dx * dx * 0.8 + dy * dy) - 0.55) * strength;
    const grain = ((x * 7 + y * 13) % 5 === 0 ? -6 : 0) + ((x + y * 3) % 7 === 0 ? 4 : 0);
    b.pset(x, y, [clamp(c[0] * (1 - vig) + grain), clamp(c[1] * (1 - vig * 1.05) + grain), clamp(c[2] * (1 - vig * 1.15) + grain)]);
  }
  return b;
}
function sky(b, top, bottom, y0 = 0, y1 = H) {
  for (let y = y0; y < y1; y++) { const c = mix(top, bottom, (y - y0) / (y1 - y0)); b.rect(0, y, b.w, y + 1, c); }
}
function hills(b, base, amp, f, c, ph = 0) {
  for (let x = 0; x < b.w; x++) {
    const h = base - amp * (0.6 * Math.sin(x * f + ph) + 0.4 * Math.sin(x * f * 2.3 + ph * 1.7));
    b.rect(x, h, x + 1, b.h, c);
  }
}
function mountains(b, base, c, cs, peaks) {
  for (const [x, h, w] of peaks) {
    b.poly([[x - w, base], [x, base - h], [x + w, base]], c);
    b.poly([[x, base - h], [x + w * 0.35, base - h * 0.55], [x + w * 0.1, base - h * 0.5]], cs);
  }
}
function trees(b, base, x0, x1, step, c, ch = 18) {
  for (let x = x0; x < x1; x += step + rr(-2, 3)) {
    const h = ch * rr(0.7, 1.2);
    b.poly([[x - h * 0.3, base], [x, base - h], [x + h * 0.3, base]], c);
  }
}
// дом: стена, крыша, окна (lit — список окон, куда игра положит тёплое свечение)
function house(b, x, y, w, h, wall, roof, lit, glow) {
  b.rect(x, y - h, x + w, y, wall);
  b.poly([[x - 3, y - h], [x + w / 2, y - h - w * 0.55], [x + w + 3, y - h]], roof);
  const ww = Math.max(2, Math.round(w / 7));
  for (let i = 0; i < 2; i++) {
    const wx = x + w * (0.25 + i * 0.4), wy = y - h * 0.55;
    b.rect(wx, wy, wx + ww, wy + ww + 1, lit ? C.warm : C.umber);
    if (lit && glow) glow.push([Math.round(wx + ww / 2), Math.round(wy + ww / 2)]);
  }
  return [x + w * 0.75, y - h - w * 0.4];      // труба
}
function chimney(b, x, y, c) { b.rect(x, y - 6, x + 3, y + 2, c); return [x + 1, y - 7]; }
// фигура в плаще (силуэт): dir 1 — вправо, back — спиной к зрителю
function figure(b, x, y, s, cloak, opt = {}) {
  const h = 26 * s, hw = 5 * s;
  b.poly([[x - hw, y], [x - hw * 0.6, y - h * 0.75], [x + hw * 0.6, y - h * 0.75], [x + hw * (opt.flare || 1.2), y]], cloak);
  b.blob(x, y - h * 0.82, 3.2 * s, opt.hair || C.umber);
  if (opt.hood) b.blob(x, y - h * 0.84, 3.8 * s, cloak);
  if (opt.face) b.blob(x + 1.2 * s * (opt.dir || 1), y - h * 0.8, 1.8 * s, opt.face);
  if (opt.staff) b.line(x + hw, y - h * 1.1, x + hw * 1.2, y, C.umberL, Math.max(1, s));
  if (opt.rim) b.line(x - hw * 0.6 + 1, y - h * 0.75, x - hw + 1, y, opt.rim, 1);
}
function save(b, name) {
  P.save(b, path.join(OUT, name + ".png"));
  return "res://assets/adapted/paintings/" + name + ".png";
}
const DATA = {};

// ================================================================ I. ВОЗВРАЩЕНИЕ
{
  seed = 11;
  const id = "intro_1", d = { layers: [], glows: [], smoke: [], cloak: null, dur: 6.5, zoom: [1.0, 1.12], pan: [0, -10], focus: [300, 150] };
  const back = new P.Buf(W, H);
  sky(back, [120, 96, 104], C.skyHi, 0, 170); sky(back, C.skyHi, C.gold, 170, H);
  mountains(back, 150, C.blue, mix(C.blue, C.skyHi, 0.4), [[60, 70, 70], [150, 95, 80], [250, 60, 60], [360, 85, 90], [450, 70, 70]]);
  hills(back, 175, 10, 0.02, C.greenD, 1);
  trees(back, 178, 0, 200, 7, C.greenD, 16); trees(back, 180, 380, W, 7, C.greenD, 18);
  const village = new P.Buf(W, H);
  hills(village, 205, 6, 0.03, mix(C.green, C.ochre, 0.3), 2);
  // церковная башня и дома с тёплыми окнами
  village.rect(300, 120, 312, 200, C.stone); village.poly([[298, 120], [306, 98], [314, 120]], C.roofD);
  village.rect(304, 132, 308, 140, C.warm); d.glows.push([306, 136]);
  for (const [x, w, h] of [[230, 18, 14], [252, 16, 12], [272, 20, 16], [318, 18, 13], [340, 16, 12], [360, 22, 15], [386, 14, 11]]) {
    const ch = house(village, x, 200, w, h, C.stone, C.roof, true, d.glows);
    if (rnd() > 0.4) d.smoke.push(chimney(village, Math.round(ch[0]), Math.round(ch[1]), C.stoneD));
  }
  const front = new P.Buf(W, H);
  hills(front, 250, 18, 0.012, C.umberL, 0.3);
  hills(front, 262, 6, 0.05, C.umber, 3);
  const hero = new P.Buf(W, H);
  figure(hero, 120, 236, 1.6, C.blueD, { hood: true, staff: true, rim: C.gold });
  d.cloak = [120, 236];
  d.layers.push({ file: save(varnish(paint(back, { ang: 0.1 })), id + "_back"), speed: 0.2 });
  d.layers.push({ file: save(paint(village, { len: 3 }), id + "_village"), speed: 0.45 });
  d.layers.push({ file: save(paint(front, { ang: -0.2 }), id + "_front"), speed: 0.8 });
  d.layers.push({ file: save(paint(hero, { len: 3, jit: 5 }), id + "_hero"), speed: 0.8, sway: true });
  d.clouds = true;
  DATA[id] = d;
}

// ================================================================ II. ВОСПОМИНАНИЕ
{
  seed = 22;
  const id = "intro_2", d = { layers: [], glows: [], flicker: [], dur: 9.5, zoom: [1.06, 1.0], pan: [6, 0] };
  const room = new P.Buf(W, H);
  sky(room, [44, 34, 30], [70, 50, 38]);
  room.rect(0, 210, W, H, [58, 42, 32]);
  for (let x = 0; x < W; x += 24) room.rect(x, 0, x + 2, 210, [52, 40, 32]);      // брёвна
  room.rect(330, 70, 380, 130, [36, 40, 56]); room.rect(334, 74, 376, 126, [60, 70, 96]);   // окно, ночь
  room.blob(366, 86, 4, [214, 216, 200]);                                                    // луна
  const fig = new P.Buf(W, H);
  // стол и лампа бабушки
  fig.rect(90, 170, 170, 176, C.umberL); fig.rect(96, 176, 100, 212, C.umber); fig.rect(160, 176, 164, 212, C.umber);
  fig.rect(124, 156, 132, 170, C.ochre); fig.blob(128, 152, 5, C.warm);
  d.flicker.push([128, 150]);
  // бабушка сидит у лампы
  figure(fig, 70, 212, 1.5, [80, 60, 70], { hair: [190, 186, 176], face: C.skin, dir: 1 });
  // кровать и дети
  fig.rect(230, 186, 330, 212, [96, 70, 52]); fig.rect(234, 180, 326, 190, [200, 190, 170]);
  figure(fig, 262, 192, 1.0, [150, 150, 170], { face: C.skin, dir: 1, hair: [70, 50, 42] });     // сестра
  figure(fig, 300, 194, 1.2, [80, 90, 110], { face: C.skin, dir: -1, hair: C.umber });           // брат
  d.layers.push({ file: save(varnish(paint(room, { ang: 1.5, len: 4 }), 0.75), id + "_room"), speed: 0.3 });
  d.layers.push({ file: save(paint(fig, { len: 3, jit: 6 }), id + "_figures"), speed: 0.5 });
  d.lines = [["Сестра", "А когда чума закончится, мы сможем просто жить, да?"], ["Брат", "Думаю, да."],
    ["Сестра", "Тогда пойдём в лес. Только без охоты."], ["Брат", "Хорошо."], ["Сестра", "Обещаешь?"], ["Брат", "Обещаю."]];
  DATA[id] = d;
}

// ================================================================ III. ИДЕАЛЬНАЯ ДЕРЕВНЯ
{
  seed = 33;
  const id = "intro_3", d = { layers: [], glows: [], cloth: [], walkers: [], birds: true, dur: 7.0, zoom: [1.0, 1.0], pan: [-40, 0] };
  const back = new P.Buf(W, H);
  sky(back, [170, 190, 210], C.skyHi, 0, 140);
  back.rect(0, 140, W, H, C.stone);
  for (let x = 10; x < W; x += 64) house(back, x, 200, 44, 46, mix(C.stone, C.white, 0.3), C.roof, false);
  back.rect(0, 200, W, H, mix(C.stone, C.ochre, 0.3));
  for (let x = 0; x < W; x += 12) back.rect(x, 200, x + 1, H, C.stoneD);               // брусчатка
  // солнечный свет на стенах
  for (let i = 0; i < 5; i++) back.poly([[40 + i * 90, 140], [70 + i * 90, 140], [30 + i * 90, 200], [0 + i * 90, 200]], mix(C.stone, C.goldL, 0.45));
  const mid = new P.Buf(W, H);
  // торговые лавки: столы с продуктами, навесы — отдельный слой «ткань»
  const cloth = new P.Buf(W, H);
  for (const x of [60, 200, 340]) {
    mid.rect(x, 206, x + 60, 214, C.umberL); mid.rect(x + 4, 214, x + 8, 236, C.umber); mid.rect(x + 52, 214, x + 56, 236, C.umber);
    for (let k = 0; k < 6; k++) mid.blob(x + 8 + k * 9, 203, 3, [C.cloth, C.gold, C.green, C.ochre][k % 4]);
    mid.rect(x + 2, 170, x + 4, 206, C.umber); mid.rect(x + 56, 170, x + 58, 206, C.umber);
    cloth.poly([[x - 4, 168], [x + 64, 168], [x + 60, 182], [x, 182]], k2(x));
    d.cloth.push([x + 30, 168]);
  }
  function k2(x) { return x === 200 ? [200, 180, 120] : [170, 70, 60]; }
  // деревья на краю площади
  const treesL = new P.Buf(W, H);
  for (const x of [20, 460]) { treesL.rect(x - 2, 150, x + 3, 236, C.umber); treesL.blob(x, 140, 22, C.green); treesL.blob(x - 8, 132, 14, mix(C.green, C.goldL, 0.25)); }
  // жители: маленькие фигурки — игра водит их по кругу с «неестественно точными» повторами
  const people = [];
  for (let i = 0; i < 4; i++) {
    const p = new P.Buf(16, 30);
    figure(p, 8, 29, 0.95, [[110, 70, 60], [70, 90, 110], [120, 110, 70], [90, 70, 100]][i], { face: C.skin, hair: [[60, 40, 30], [150, 120, 70]][i % 2] });
    people.push(save(paint(p, { len: 2, jit: 4 }), id + "_person" + i));
  }
  d.walkers = [{ tex: people[0], y: 238, x0: 120, x1: 190, t: 3.0 }, { tex: people[1], y: 240, x0: 260, x1: 330, t: 3.0 },
    { tex: people[2], y: 236, x0: 380, x1: 430, t: 2.2, child: true }, { tex: people[3], y: 242, x0: 30, x1: 100, t: 3.0 }];
  d.layers.push({ file: save(varnish(paint(back, { ang: 0.0 })), id + "_back"), speed: 0.3 });
  d.layers.push({ file: save(paint(mid, { len: 3 }), id + "_stalls"), speed: 0.55 });
  d.layers.push({ file: save(paint(cloth, { len: 4 }), id + "_cloth"), speed: 0.55, sway: true });
  d.layers.push({ file: save(paint(treesL, { len: 3, ang: 1.0 }), id + "_trees"), speed: 0.8, sway: true });
  DATA[id] = d;
}

// ================================================================ IV. ЛЮЦИЙ
{
  seed = 44;
  const id = "intro_4", d = { layers: [], glows: [], flicker: [], dur: 5.5, zoom: [1.0, 1.06], pan: [0, -6], focus: [240, 120] };
  const back = new P.Buf(W, H);
  sky(back, [60, 46, 40], [110, 84, 60]);
  // большой религиозный символ: золотой круг с лучами
  for (let a = 0; a < 24; a++) { const t = a / 24 * Math.PI * 2; back.line(240, 96, 240 + Math.cos(t) * 64, 96 + Math.sin(t) * 64, mix(C.gold, C.ochre, a % 2 * 0.5), 2); }
  back.ring(240, 96, 40, 4, C.goldL); back.ring(240, 96, 26, 2, C.gold);
  back.rect(0, 200, W, H, [70, 54, 44]);
  for (let x = 30; x < W; x += 60) { back.rect(x, 40, x + 10, 200, [90, 72, 58]); }
  const fig = new P.Buf(W, H);
  // высокий человек в светлых ризах; лицо скрыто светом (свечение кладёт игра)
  fig.poly([[226, 210], [232, 128], [248, 128], [256, 210]], C.white);
  fig.poly([[226, 210], [232, 128], [238, 128], [234, 210]], mix(C.white, C.goldL, 0.4));
  fig.line(240, 132, 241, 206, C.gold, 2);
  fig.blob(240, 120, 7, C.goldL);
  fig.line(250, 140, 266, 120, C.white, 4);                         // рука благословляет
  d.glows.push([240, 118]); d.flicker.push([240, 118]);
  // собравшиеся жители — спины
  const crowd = new P.Buf(W, H);
  for (let i = 0; i < 18; i++) { const x = 30 + i * 24 + rr(-6, 6); figure(crowd, x, 270, rr(1.4, 1.8), mix(C.umber, C.umberL, rr(0, 1)), { hair: C.umber }); }
  for (const x of [120, 170, 310, 360]) { fig.rect(x, 190, x + 4, 204, C.white); d.flicker.push([x + 2, 186]); }
  d.layers.push({ file: save(varnish(paint(back, { ang: 1.4 }), 0.7), id + "_back"), speed: 0.25 });
  d.layers.push({ file: save(paint(fig, { len: 4, jit: 6, ang: 1.57 }), id + "_lucius"), speed: 0.45, sway: true });
  d.layers.push({ file: save(paint(crowd, { len: 3 }), id + "_crowd"), speed: 0.9 });
  DATA[id] = d;
}

// ================================================================ V. ВОРОТА
{
  seed = 55;
  const id = "intro_5", d = { layers: [], glows: [], dur: 5.5, zoom: [1.0, 1.08], pan: [0, 0], cold_blink: true, focus: [240, 160] };
  const back = new P.Buf(W, H);
  sky(back, [180, 150, 120], C.skyHi, 0, 160);
  back.rect(0, 160, W, H, mix(C.stone, C.ochre, 0.4));
  for (const [x, w, h] of [[150, 30, 30], [190, 26, 24], [270, 30, 28], [310, 24, 22]]) house(back, x, 170, w, h, C.stone, C.roof, true, d.glows);
  // ворота: две опоры, арка, светлые ткани
  back.rect(200, 110, 216, 230, C.stoneD); back.rect(266, 110, 282, 230, C.stoneD);
  back.poly([[196, 112], [241, 80], [286, 112], [276, 116], [241, 92], [206, 116]], C.stone);
  back.poly([[218, 112], [226, 112], [224, 170], [216, 168]], C.white); back.poly([[256, 112], [264, 112], [266, 168], [258, 170]], C.white);
  back.rect(0, 228, W, H, mix(C.ochre, C.umberL, 0.5));
  const hero = new P.Buf(W, H);
  figure(hero, 240, 262, 2.2, C.blueD, { hood: true, rim: C.gold });
  d.layers.push({ file: save(varnish(paint(back)), id + "_back"), speed: 0.3 });
  d.layers.push({ file: save(paint(hero, { len: 3, jit: 5 }), id + "_hero"), speed: 0.7, sway: true });
  d.window_off = d.glows[2];
  DATA[id] = d;
}

// ================================================================ ФИНАЛ I. ПУСТАЯ ПЛОЩАДЬ
{
  seed = 66;
  const id = "end_1", d = { layers: [], glows: [], dur: 6.0, zoom: [1.0, 1.05], pan: [-20, 0] };
  const back = new P.Buf(W, H);
  sky(back, [70, 80, 100], [140, 140, 150], 0, 150);
  back.rect(0, 150, W, H, [96, 94, 100]);
  for (let x = 10; x < W; x += 64) house(back, x, 196, 44, 46, [110, 108, 116], [80, 60, 60], false);
  back.rect(0, 196, W, H, [86, 84, 92]);
  // фонтан: вода отражает настоящую, холодную деревню
  back.poly([[180, 236], [300, 236], [290, 252], [190, 252]], [80, 80, 90]);
  back.rect(186, 226, 294, 238, [110, 110, 120]);
  back.rect(190, 228, 290, 236, [46, 56, 74]);
  for (let x = 196; x < 286; x += 14) back.rect(x, 230, x + 8, 234, [70, 76, 96]);   // отражение тёмных домов
  back.rect(236, 196, 244, 226, [110, 110, 120]);
  d.layers.push({ file: save(varnish(paint(back, { jit: 6 }), 0.7), id + "_back"), speed: 0.3 });
  d.water = [190, 228, 100, 8];
  DATA[id] = d;
}

// ================================================================ ФИНАЛ II. МАРТА ЗАКРЫВАЕТ ДВЕРЬ
{
  seed = 77;
  const id = "end_2", d = { layers: [], glows: [], flicker: [], dur: 6.0, zoom: [1.04, 1.0], pan: [10, 0] };
  const back = new P.Buf(W, H);
  sky(back, [40, 44, 60], [80, 76, 86]);
  house(back, 60, 230, 120, 90, [104, 96, 92], [70, 50, 46], false);
  back.rect(104, 180, 130, 230, [60, 44, 36]);                       // дверь гостевого дома
  back.rect(280, 150, 420, 230, [96, 92, 96]); back.rect(330, 190, 360, 230, [255, 200, 120]);   // безопасный дом, открытая дверь
  d.glows.push([345, 210]); d.flicker.push([345, 200]);
  back.rect(0, 230, W, H, [60, 56, 60]);
  const fig = new P.Buf(W, H);
  figure(fig, 132, 230, 1.6, [120, 80, 70], { face: C.skin, dir: -1, hair: [90, 70, 60] });           // Марта у двери
  for (let i = 0; i < 6; i++) figure(fig, 300 + i * 18 + rr(-4, 4), 236 + rr(0, 4), rr(1.1, 1.4), mix(C.umber, [90, 90, 110], rr(0, 1)), { hair: C.umber });
  d.layers.push({ file: save(varnish(paint(back), 0.7), id + "_back"), speed: 0.3 });
  d.layers.push({ file: save(paint(fig, { len: 3 }), id + "_people"), speed: 0.5 });
  DATA[id] = d;
}

// ================================================================ ФИНАЛ III. ТРОЕ УХОДЯТ ПО ВОСТОЧНОЙ ДОРОГЕ
{
  seed = 88;
  const id = "end_3", d = { layers: [], glows: [], dur: 6.5, zoom: [1.0, 0.96], pan: [0, 0], walk: [30, 0] };
  const back = new P.Buf(W, H);
  sky(back, [90, 96, 120], [210, 170, 150], 0, 180);
  hills(back, 180, 12, 0.015, [70, 76, 70], 0.5);
  back.poly([[0, 270], [200, 190], [280, 190], [W, 270]], [140, 120, 100]);    // дорога уходит к горизонту
  trees(back, 190, 0, 160, 8, [50, 58, 50], 16); trees(back, 190, 330, W, 8, [50, 58, 50], 16);
  const fig = new P.Buf(W, H);
  figure(fig, 218, 246, 1.5, C.blueD, { hood: true });                                    // герой
  figure(fig, 236, 248, 1.1, [170, 172, 186], { hair: [70, 50, 42] });                    // сестра
  figure(fig, 256, 244, 1.6, [90, 76, 60], { hair: [60, 46, 36], staff: true });          // Путник
  d.layers.push({ file: save(varnish(paint(back)), id + "_back"), speed: 0.3 });
  d.layers.push({ file: save(paint(fig, { len: 3, jit: 5 }), id + "_three"), speed: 0.6 });
  DATA[id] = d;
}

// ================================================================ ФИНАЛ IV. ГОРЫ И ДАЛЁКИЙ ГОРОД, РАССВЕТ
{
  seed = 99;
  const id = "end_4", d = { layers: [], glows: [], dur: 7.0, zoom: [1.0, 1.1], pan: [0, -8], dawn: [240, 150], focus: [240, 150] };
  const back = new P.Buf(W, H);
  sky(back, [60, 60, 96], [240, 176, 130], 0, 205);
  back.blob(240, 160, 20, [255, 224, 170]);
  mountains(back, 170, [86, 80, 104], [140, 120, 140], [[70, 60, 70], [170, 80, 90], [320, 70, 80], [430, 90, 90]]);
  for (let x = 216; x < 270; x += 6) back.rect(x, 168 - rr(4, 14), x + 4, 172, [110, 96, 110]);   // далёкий город
  hills(back, 200, 8, 0.02, [80, 76, 80], 1);
  back.rect(0, 200, W, H, [70, 66, 70]);
  d.layers.push({ file: save(varnish(paint(back, { ang: 0.05 })), id + "_back"), speed: 0.3 });
  d.clouds = true;
  DATA[id] = d;
}

// облака — общий слой для картин с небом
{
  seed = 5;
  const cl = new P.Buf(W * 2, 120);
  for (let i = 0; i < 26; i++) { const x = rr(0, W * 2), y = rr(10, 90), r = rr(8, 20); cl.blob(x, y, r, [236, 210, 180], 1, 0, 0.45); cl.blob(x + r * 0.6, y - 3, r * 0.6, [248, 230, 200], 1, 0, 0.45); }
  DATA.clouds = save(paint(cl, { ang: 0.0, len: 5, jit: 5 }), "clouds");
}
fs.writeFileSync(path.join(ROOT, "data/paintings.json"), JSON.stringify(DATA, null, 1));
console.log("paintings:", Object.keys(DATA).join(" "));
