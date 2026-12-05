// Книжный интерфейс этапа 06, нарисован кодом (codixel pixel.js) в палитре Dies Iudici:
//   node tools/art/make_book_ui.js → assets/adapted/ui/book/*.png
// spread.png 416×232 — раскрытая книга: кожаная обложка, потемневший пергамент, переплёт,
//   бронзовые уголки, потёртые края (масштаб ×3 в окне 1280×720 → 1248×696);
// slot*.png 22×22 — тёмная ячейка с тонкой золотистой рамкой (9-slice, поля 5);
// mini_frame.png 24×24 — бронзовая рамка мини-карты (9-slice, поля 6), plate.png — пергаментный ярлык;
// ribbon.png 8×34 — тканевая закладка; mm_*.png — значки мини-карты.
const P = require(process.env.CODIXEL || "C:/Users/user/.claude/skills/codixel/core/pixel.js");
const fs = require("fs");
const OUT = "assets/adapted/ui/book/";
fs.mkdirSync(OUT, { recursive: true });
const K = {
  leatherD: [38, 20, 18], leather: [62, 33, 28], leatherL: [86, 48, 38], stitch: [120, 86, 52],
  parchD: [120, 98, 70], parch: [168, 145, 108], parchL: [196, 176, 138], ink: [64, 46, 32],
  bronzeD: [92, 62, 30], bronze: [150, 108, 52], bronzeL: [214, 170, 96],
  navyD: [10, 14, 22], navy: [20, 27, 40], navyL: [34, 44, 62], gold: [176, 134, 70], goldL: [222, 184, 110],
  ribbon: [36, 82, 86], ribbonL: [58, 120, 120], shadow: [24, 14, 12],
};
const save = (b, n) => P.save(b, OUT + n + ".png");
const rnd = P.rng(606);

// ---------------------------------------------------------------- разворот
{
  const W = 416, H = 232, b = new P.Buf(W, H);
  // обложка: кожа с крупным шумом, тёмная кромка
  for (let y = 0; y < H; y++) for (let x = 0; x < W; x++) {
    const n = P.fbm(x * 0.09, y * 0.09, 3, 7);
    const edge = Math.min(x, y, W - 1 - x, H - 1 - y);
    let c = P.ramp([K.leatherD, K.leather, K.leatherL], 0.25 + n * 0.6);
    if (edge < 2) c = P.col(K.shadow);
    else if (edge < 4) c = P.col(K.leatherD);
    b.pset(x, y, c);
  }
  // строчка по краю обложки
  for (let x = 8; x < W - 8; x += 3) { b.pset(x, 5, K.stitch); b.pset(x, H - 6, K.stitch); }
  for (let y = 8; y < H - 8; y += 3) { b.pset(5, y, K.stitch); b.pset(W - 6, y, K.stitch); }
  // страницы: две, с потемнением к переплёту и к краям, слоистый срез снизу
  const top = 12, bot = H - 14, mid = W / 2;
  for (const side of [0, 1]) {
    const x0 = side ? mid + 2 : 12, x1 = side ? W - 12 : mid - 2;
    for (let y = top; y < bot; y++) for (let x = x0; x < x1; x++) {
      const toSpine = side ? (x - x0) / (x1 - x0) : (x1 - x) / (x1 - x0); // 0 у переплёта
      const edgeY = Math.min(y - top, bot - 1 - y), edgeX = side ? x1 - 1 - x : x - x0;
      const n = P.fbm(x * 0.05, y * 0.05, 4, 11 + side) * 0.5 + P.noise(x * 0.6, y * 0.6, 3) * 0.12;
      let u = 0.55 + n * 0.5;
      u -= Math.max(0, 0.22 - toSpine) * 2.0;                 // тень у переплёта
      u -= Math.max(0, 6 - Math.min(edgeY, edgeX)) * 0.05;     // потемневшие края
      b.pset(x, y, P.ramp([K.parchD, K.parch, K.parchL], P.clamp(u)));
    }
    // потёртые уголки страниц
    for (const [cx, cy] of [[x0, top], [x1 - 1, top], [x0, bot - 1], [x1 - 1, bot - 1]]) {
      for (let i = 0; i < 3; i++) for (let j = 0; j < 3 - i; j++) {
        const px = cx + (cx === x0 ? i : -i), py = cy + (cy === top ? j : -j);
        b.pset(px, py, K.leatherD);
      }
    }
    // слои страниц под нижним краем
    for (let k = 1; k <= 3; k++) b.rect(x0 + k, bot + k - 1, x1 - k, bot + k, k % 2 ? K.parchD : K.parch);
    // декоративные линии: двойная под заголовком и рамка-рамочка тонкая
    const lx0 = x0 + 10, lx1 = x1 - 10;
    for (let x = lx0; x < lx1; x++) { b.pset(x, top + 24, K.ink); if (x % 2) b.pset(x, top + 26, K.parchD); }
    b.rect(lx0 - 1, top + 23, lx0 + 1, top + 27, K.ink); b.rect(lx1 - 2, top + 23, lx1, top + 27, K.ink);
  }
  // переплёт
  for (let y = top - 2; y < bot + 4; y++) { b.pset(mid - 2, y, K.parchD); b.pset(mid - 1, y, K.shadow); b.pset(mid, y, K.shadow); b.pset(mid + 1, y, K.parchD); }
  // бронзовые уголки обложки
  const corner = (cx, cy, fx, fy) => {
    for (let i = 0; i < 14; i++) for (let j = 0; j < 14 - i; j++) {
      const x = cx + fx * i, y = cy + fy * j;
      const t = i + j;
      b.pset(x, y, t < 2 ? K.bronzeL : t > 11 ? K.bronzeD : (i === 1 || j === 1) ? K.bronzeL : K.bronze);
    }
    b.pset(cx + fx * 4, cy + fy * 4, K.bronzeD); b.pset(cx + fx * 5, cy + fy * 4, K.bronzeL);
  };
  corner(1, 1, 1, 1); corner(W - 2, 1, -1, 1); corner(1, H - 2, 1, -1); corner(W - 2, H - 2, -1, -1);
  // застёжка у переплёта сверху и снизу
  b.rect(mid - 4, 2, mid + 3, 9, K.bronzeD); b.rect(mid - 3, 3, mid + 2, 8, K.bronze); b.pset(mid - 2, 4, K.bronzeL);
  b.rect(mid - 4, H - 10, mid + 3, H - 3, K.bronzeD); b.rect(mid - 3, H - 9, mid + 2, H - 4, K.bronze);
  save(b, "spread");
}

// ---------------------------------------------------------------- ячейки
function slot(name, border, borderL, fill) {
  const b = new P.Buf(22, 22);
  for (let y = 0; y < 22; y++) for (let x = 0; x < 22; x++) {
    const e = Math.min(x, y, 21 - x, 21 - y);
    if (e === 0) { if (!((x < 2 || x > 19) && (y < 2 || y > 19))) b.pset(x, y, K.shadow); continue; }
    if (e === 1) { b.pset(x, y, (x + y) % 7 === 0 ? border : (y === 1 || x === 1) ? borderL : border); continue; }
    const n = P.noise(x * 0.7, y * 0.7, 5) * 0.15;
    b.pset(x, y, P.ramp([K.navyD, fill], P.clamp(0.4 + (e === 2 ? -0.3 : 0) + n)));
  }
  // уголки-заклёпки
  for (const [x, y] of [[2, 2], [19, 2], [2, 19], [19, 19]]) b.pset(x, y, borderL);
  save(b, name);
}
slot("slot", K.gold, K.goldL, K.navy);
slot("slot_hover", K.goldL, [246, 214, 150], K.navyL);
slot("slot_selected", [236, 196, 120], [255, 236, 190], [44, 56, 78]);

// ---------------------------------------------------------------- рамка мини-карты и ярлык
{
  const b = new P.Buf(24, 24);
  for (let y = 0; y < 24; y++) for (let x = 0; x < 24; x++) {
    const e = Math.min(x, y, 23 - x, 23 - y);
    if (e === 0) b.pset(x, y, K.shadow);
    else if (e === 1) b.pset(x, y, (y < 12 && x < 12) ? K.bronzeL : K.bronze);
    else if (e === 2) b.pset(x, y, K.bronzeD);
    else b.pset(x, y, P.ramp([K.navyD, K.navy], 0.45 + P.noise(x * 0.5, y * 0.5, 9) * 0.2));
  }
  for (const [x, y] of [[0, 0], [23, 0], [0, 23], [23, 23]]) b.pset(x, y, [0, 0, 0, 0]);
  for (const [x, y] of [[1, 1], [22, 1], [1, 22], [22, 22]]) { b.pset(x, y, K.bronzeL); }
  for (const [x, y] of [[2, 2], [21, 2], [2, 21], [21, 21]]) b.pset(x, y, K.bronze);
  save(b, "mini_frame");
  const p = new P.Buf(24, 12);
  for (let y = 0; y < 12; y++) for (let x = 0; x < 24; x++) {
    const e = Math.min(x, y, 23 - x, 11 - y);
    if (e === 0) { if (!((x === 0 || x === 23) && (y === 0 || y === 11))) p.pset(x, y, K.bronzeD); continue; }
    p.pset(x, y, P.ramp([K.parchD, K.parch, K.parchL], 0.35 + P.fbm(x * 0.2, y * 0.3, 2, 4) * 0.5 - (e === 1 ? 0.2 : 0)));
  }
  save(p, "plate");
}

// ---------------------------------------------------------------- закладка
{
  const b = new P.Buf(8, 34);
  for (let y = 0; y < 34; y++) for (let x = 1; x < 7; x++) {
    if (y > 29 && Math.abs(x - 3.5) < (y - 29) * 0.9) continue; // вырез «ласточкин хвост»
    b.pset(x, y, x < 3 ? K.ribbonL : x > 5 ? [24, 56, 60] : K.ribbon);
  }
  save(b, "ribbon");
}

// ---------------------------------------------------------------- значки мини-карты (7×7)
function icon(name, rows, col) {
  const b = new P.Buf(7, 7);
  rows.forEach((r, y) => [...r].forEach((ch, x) => { if (ch === "#") b.pset(x, y, col); if (ch === "+") b.pset(x, y, K.shadow); }));
  save(b, "mm_" + name);
}
icon("player", ["...#...", "..###..", ".#####.", "#######", ".#####.", "..###..", "...#..."], [250, 236, 200]);
icon("lock", ["..###..", ".#...#.", ".#...#.", "#######", "###+###", "###+###", "#######"], K.bronzeL);
icon("shortcut", ["...#...", "..##...", ".######", "..##..#", "...#..#", "......#", "..####."], [150, 210, 200]);
icon("statue", ["..###..", "..###..", "...#...", ".#####.", "..###..", "..###..", ".#####."], [200, 200, 220]);
icon("npc", ["..##...", "..##...", ".####..", "#.##.#.", "..##...", ".#..#..", ".#..#.."], [222, 184, 110]);
console.log("book ui ok");
