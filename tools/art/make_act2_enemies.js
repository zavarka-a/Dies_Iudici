// Противники второго акта (этап 07). Все исходники — CC0/CC-BY наборы из assets/external/unpacked
// и собственные слои героя; результат — assets/adapted/characters/enemies/<id>.png + .json (формат этапа 04).
//   servant_of_grace  — слои героя (Gothic Hero, ansimuz, CC0), светлое облачение учения + жезл кодом
//   lucius_confessor  — те же слои, тёмно-бордовое облачение с золотом + тяжёлый жезл
//   choir_sister      — горожанка Gothicvania Town (CC0), белые ризы хора
//   bell_guard        — Golem Armored, Enemy Galore I (Admurin, CC-BY 4.0), бронза и сталь
//   village_undead    — Burning Ghoul, Gothicvania Church (CC0): пламя → бледный эфир, без натурализма
//   light_acolyte     — Wizard, Gothicvania Church (CC0), бело-золотой
//   node tools/art/make_act2_enemies.js
const L = require("./enemy_lib.js");
const { P, load, save, h2, recolor, all, flash, feetOf, dissolve, grid, sheetOf, cells, frames, AETHER, STONE } = L;
const fs = require("fs"), path = require("path");
const HERO = path.join(L.OUT, "characters/player/");
const meta = JSON.parse(fs.readFileSync(HERO + "hero_layers.json", "utf8"));
const [CW, CH] = meta.cell, COLS = meta.cols;
const R = (arr) => arr.map(h2);

// ---------------------------------------------------------------- гуманоиды из слоёв героя
function heroFrames(bodyRules, cloakRules, staff) {
	const body = recolor(P.load(HERO + "body_traveler.png"), bodyRules);
	const cloak = recolor(P.load(HERO + "cloak_traveler.png"), cloakRules);
	const get = (f) => {
		const o = new P.Buf(CW, CH), ox = (f % COLS) * CW, oy = Math.floor(f / COLS) * CH;
		for (let y = 0; y < CH; y++) for (let x = 0; x < CW; x++) {
			const i = (oy + y) * body.w + ox + x, v = cloak.px[i] >>> 24 ? cloak.px[i] : body.px[i];
			if (v >>> 24) o.px[y * CW + x] = v;
		}
		if (staff) { // жезл в руке: от кисти вниз-назад и вверх-вперёд
			const [hx, hy] = meta.hands[f] || [CW / 2 + 6, 50];
			o.line(hx - 3, hy + 10, hx + 4, hy - staff.len, staff.shaft, 1);
			o.blob(hx + 4.5, hy - staff.len - 1, staff.head, staff.top);
			o.pset(hx + 4, hy - staff.len - 2, staff.glint);
		}
		return o;
	};
	return (list) => list.map(get);
}
function humanoid(id, bodyRules, cloakRules, staff, source) {
	const F = heroFrames(bodyRules, cloakRules, staff);
	const A = meta.anims;
	const idle = F(A.idle.frames), walk = F(A.walk.frames), atk = F(A.attack.frames), atk3 = F(A.attack3.frames.slice(0, 6)), hurt = F(A.hurt.frames);
	const death = [hurt[2], ...dissolve(hurt[2], 6)];
	const [buf, m] = sheetOf({ idle, walk, atkw: atk.slice(0, 2), atk: atk.slice(2), heavyw: atk3.slice(0, 2), heavy: atk3.slice(2), hurt: [flash(hurt[0]), ...hurt.slice(1)], death },
		[CW, CH], meta.feet, source, {
			idle: { from: ["idle"], fps: 6, loop: true }, walk: { from: ["walk"], fps: 9, loop: true },
			strike_windup: { from: ["atkw"], fps: 4 }, strike: { from: ["atk"], fps: 12 },
			heavy_windup: { from: ["heavyw"], fps: 4 }, heavy: { from: ["heavy"], fps: 12 },
			hurt: { from: ["hurt"], fps: 10 }, death: { from: ["death"], fps: 10 },
		});
	save(buf, `characters/enemies/${id}.png`, m);
}
const skin = ([h, s, l]) => h >= 12 && h < 45 && s > 0.25 && l > 0.5;
humanoid("servant_of_grace",
	[[skin, R(["8a6a56", "c99a78"]), 0, 1], [all, R(["3a342c", "5e554a", "8c8070", "b8ab94", "ddd2ba"]), 0, 1]],
	[[all, R(["8c7a54", "c2ac7a", "e6d6a8", "f4ecd2"]), 0, 1]],
	{ len: 16, shaft: [120, 92, 60], top: [220, 190, 110], glint: [255, 240, 190], head: 2 },
	"Слои героя (Gothic Hero, ansimuz, CC0), перекрашены; жезл нарисован кодом");
humanoid("lucius_confessor",
	[[skin, R(["7a5e50", "b88f74"]), 0, 1], [all, R(["120c10", "22161c", "3a2228", "5c3436", "8a5a40"]), 0, 1]],
	[[all, R(["2a0f14", "4a1820", "6e2430", "8a3a40"]), 0, 1]],
	{ len: 22, shaft: [70, 56, 40], top: [200, 160, 70], glint: [255, 230, 160], head: 3 },
	"Слои героя (Gothic Hero, ansimuz, CC0), перекрашены; жезл нарисован кодом");

// ---------------------------------------------------------------- хоровая сестра
{
	const T = "gothicvania-town-files/GothicVania-town-files/PNG/sprites/";
	const rules = [[skin, R(["b08a74", "e0bca0"]), 0, 1], [all, R(["4a4458", "807a96", "bab4cc", "e6e2f0", "fbfaff"]), 0, 1]];
	const seq = (dir) => fs.readdirSync(path.join(L.SRC, T + dir)).filter((f) => f.endsWith(".png"))
		.sort((a, b) => parseInt(a.match(/(\d+)\.png$/)[1]) - parseInt(b.match(/(\d+)\.png$/)[1]))
		.map((f) => recolor(load(T + dir + "/" + f), rules));
	const idle = seq("woman-idle"), walk = seq("woman-walk");
	const cw = Math.max(...idle.map((b) => b.w), ...walk.map((b) => b.w)) + 4, ch = Math.max(...idle.map((b) => b.h)) + 2;
	const pad = (l) => l.map((b) => { const o = new P.Buf(cw, ch); o.sprite(b, Math.floor((cw - b.w) / 2), ch - b.h); return o; });
	const I = pad(idle), W = pad(walk);
	const cast = I.slice(0, 4).map((b, i) => flash(b, 0.15 + i * 0.08));
	const death = [I[0], ...dissolve(I[0], 6)];
	const [buf, m] = sheetOf({ idle: I, walk: W, cast, hurt: [flash(I[0]), I[1]], death }, [cw, ch], feetOf(I[0]),
		"Woman — Gothicvania Town, ansimuz (CC0); перекрашена в ризы хора", {
			idle: { from: ["idle"], fps: 6, loop: true }, walk: { from: ["walk"], fps: 8, loop: true },
			cast: { from: ["cast"], fps: 6 }, hurt: { from: ["hurt"], fps: 10 }, death: { from: ["death"], fps: 10 },
		});
	save(buf, "characters/enemies/choir_sister.png", m);
}

// ---------------------------------------------------------------- колокольный страж
{
	const D = "enemy_galore_i/Golem/Armored/Golem_Armor_";
	const BRONZE = R(["1c140e", "3a2818", "6a4a2a", "9a6e3c", "c89a5a", "ead0a0"]);
	const rules = [[([h, s, l]) => s > 0.35 && l > 0.45, R(["8a6a30", "d8b060", "fff0b0"]), 0.3, 1], [all, BRONZE, 0, 1]];
	const g = (n) => grid(recolor(load(D + n + ".png"), rules), 64, 64);
	const idle = g("Idle"), run = g("Run"), a = g("AttackA"), b = g("AttackB"), hit = g("Hit");
	const death = [hit[hit.length - 1], ...dissolve(hit[hit.length - 1], 6)];
	const ha = Math.ceil(a.length / 2), hb = Math.ceil(b.length / 2);
	const [buf, m] = sheetOf({ idle, run, aw: a.slice(0, ha), a: a.slice(ha), bw: b.slice(0, hb), b: b.slice(hb), hit: [flash(hit[0]), ...hit.slice(1)], death },
		[64, 64], feetOf(idle[0]), "Golem Armored — Enemy Galore I, Admurin (CC-BY 4.0); перекрашен в бронзу", {
			idle: { from: ["idle"], fps: 6, loop: true }, walk: { from: ["run"], fps: 7, loop: true },
			slam_windup: { from: ["aw"], fps: 7 }, slam: { from: ["a"], fps: 11 },
			sweep_windup: { from: ["bw"], fps: 7 }, sweep: { from: ["b"], fps: 11 },
			hurt: { from: ["hit"], fps: 10 }, death: { from: ["death"], fps: 10 },
		});
	save(buf, "characters/enemies/bell_guard.png", m);
}

// ---------------------------------------------------------------- нежить деревни
{
	const sheet = load("gothicvania_church_files/files/SPRITES/burning-ghoul/spritesheet/v1/burning-ghoul.png");
	const rules = [
		[([h, s, l]) => s > 0.4 && (h < 65 || h > 330), AETHER, 0.15, 0.85],     // пламя → бледный эфир
		[all, R(["0e1216", "1e262c", "34424a", "566870", "8a9a9c"]), 0, 1],
	];
	const fr = frames(recolor(sheet, rules), 57);
	const death = [fr[0], ...dissolve(fr[0], 6)];
	const [buf, m] = sheetOf({ idle: [fr[0], fr[1]], walk: fr, lw: [fr[2], fr[3]], l: [fr[4], fr[5], fr[6]], hurt: [flash(fr[0]), fr[1]], death },
		[57, 60], feetOf(fr[0]), "Burning Ghoul — Gothicvania Church, ansimuz (CC0); пламя перекрашено в эфир", {
			idle: { from: ["idle"], fps: 4, loop: true }, walk: { from: ["walk"], fps: 11, loop: true },
			lunge_windup: { from: ["lw"], fps: 5 }, lunge: { from: ["l"], fps: 12 },
			hurt: { from: ["hurt"], fps: 10 }, death: { from: ["death"], fps: 10 },
		});
	save(buf, "characters/enemies/village_undead.png", m);
}

// ---------------------------------------------------------------- светоносный аколит
{
	const sheet = load("gothicvania_church_files/files/SPRITES/wizard/spritesheet/wizard.png");
	const rules = [
		[([h, s, l]) => s > 0.35 && l > 0.4, R(["c8a050", "f0d890", "fff8e0"]), 0.2, 1],
		[all, R(["2a2418", "5a4e34", "a69470", "dcd0b0", "f6f0e0"]), 0.4, 1],
	];
	const fr = frames(recolor(sheet, rules), 81).slice(0, 5);
	const cast = fr.slice(0, 4).map((b, i) => flash(b, 0.12 + i * 0.08));
	const death = [fr[0], ...dissolve(fr[0], 6)];
	const [buf, m] = sheetOf({ idle: fr, cast, hurt: [flash(fr[0]), fr[1]], death }, [81, 66], feetOf(fr[0]),
		"Wizard — Gothicvania Church, ansimuz (CC0); бело-золотой", {
			idle: { from: ["idle"], fps: 7, loop: true }, walk: { from: ["idle"], fps: 10, loop: true },
			cast: { from: ["cast"], fps: 6 }, hurt: { from: ["hurt"], fps: 10 }, death: { from: ["death"], fps: 10 },
		});
	save(buf, "characters/enemies/light_acolyte.png", m);
}
