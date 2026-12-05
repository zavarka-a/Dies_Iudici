// Процедурный синтез временного звука для Dies Iudici (этап 03).
//   node tools/audio/synth.js
// Пишет WAV (22 050 Гц, моно, 16 бит) в assets/audio/{sfx,music,ambience}/.
// Весь звук создан этим скриптом с нуля: без сэмплов и чужих записей.
// Это временный звук — до замены на авторскую музыку и записанные эффекты.
'use strict';
const fs = require('fs');
const path = require('path');

const SR = 22050;
const ROOT = path.resolve(__dirname, '../../assets/audio');
let seed = 1234567;
function rnd() { seed = (seed * 1664525 + 1013904223) >>> 0; return seed / 4294967296; }
function noise() { return rnd() * 2 - 1; }

function buf(sec) { return new Float32Array(Math.ceil(sec * SR)); }
const TAU = Math.PI * 2;
function osc(type, ph) {
  const p = ph - Math.floor(ph);
  switch (type) {
    case 'sine': return Math.sin(TAU * p);
    case 'tri': return 1 - 4 * Math.abs(p - 0.5);
    case 'saw': return 2 * p - 1;
    case 'square': return p < 0.5 ? 1 : -1;
  }
  return 0;
}
function midi(n) { return 440 * Math.pow(2, (n - 69) / 12); }

// Тон: частота может меняться (f0→f1, экспоненциально), огибающая ADSR-подобная.
function tone(out, start, dur, o) {
  const { f0, f1 = f0, type = 'sine', vol = 0.5, a = 0.005, r = dur * 0.6, vib = 0, vibRate = 5, detune = 0 } = o;
  const s0 = Math.floor(start * SR), n = Math.floor(dur * SR);
  let ph = 0, ph2 = 0;
  for (let i = 0; i < n && s0 + i < out.length; i++) {
    const t = i / SR, k = i / n;
    const f = f0 * Math.pow(f1 / f0, k) * (1 + vib * Math.sin(TAU * vibRate * t));
    ph += f / SR; ph2 += f * (1 + detune) / SR;
    let env = t < a ? t / a : 1;
    const rel = dur - t; if (rel < r) env *= Math.max(0, rel / r);
    let v = osc(type, ph);
    if (detune) v = (v + osc(type, ph2)) * 0.5;
    out[s0 + i] += v * env * vol;
  }
}
// Шум с фильтром (lp — коэффициент сглаживания 0..1, меньше — глуше), спадающая огибающая.
function hiss(out, start, dur, o) {
  const { vol = 0.4, lp0 = 0.5, lp1 = lp0, a = 0.002, curve = 2, hp = 0 } = o;
  const s0 = Math.floor(start * SR), n = Math.floor(dur * SR);
  let y = 0, yh = 0, prev = 0;
  for (let i = 0; i < n && s0 + i < out.length; i++) {
    const k = i / n, t = i / SR;
    const lp = lp0 + (lp1 - lp0) * k;
    y += lp * (noise() - y);
    let v = y;
    if (hp) { yh = hp * (yh + v - prev); prev = v; v = yh; }
    let env = t < a ? t / a : Math.pow(1 - k, curve);
    out[s0 + i] += v * env * vol;
  }
}
function lowpass(b, a) { let y = 0; for (let i = 0; i < b.length; i++) { y += a * (b[i] - y); b[i] = y; } }
function echo(b, delay, fb, mix) {
  const d = Math.floor(delay * SR); const tmp = Float32Array.from(b);
  for (let i = d; i < b.length; i++) tmp[i] += tmp[i - d] * fb;
  for (let i = 0; i < b.length; i++) b[i] = b[i] * (1 - mix) + tmp[i] * mix;
}
// Простая «комната»: несколько гребенчатых задержек.
function reverb(b, size = 1, mix = 0.3, loop = false) {
  const delays = [0.0297, 0.0371, 0.0411, 0.0437].map(x => Math.floor(x * size * SR));
  const wet = new Float32Array(b.length);
  for (const d of delays) {
    const line = new Float32Array(d); let idx = 0, lp = 0;
    const passes = loop ? 2 : 1;
    for (let p = 0; p < passes; p++) for (let i = 0; i < b.length; i++) {
      const outv = line[idx]; lp += 0.4 * (outv - lp);
      line[idx] = b[i] + lp * 0.78; idx = (idx + 1) % d;
      if (p === passes - 1) wet[i] += outv * 0.25;
    }
  }
  for (let i = 0; i < b.length; i++) b[i] = b[i] * (1 - mix) + wet[i] * mix;
}
function normalize(b, peak = 0.8) {
  let m = 0; for (const v of b) m = Math.max(m, Math.abs(v));
  if (m > 0) for (let i = 0; i < b.length; i++) b[i] *= peak / m;
}
function fadeEdges(b, ms = 4) { const n = Math.floor(ms / 1000 * SR); for (let i = 0; i < n; i++) { b[i] *= i / n; b[b.length - 1 - i] *= i / n; } }
// Шов петли: последний кусок плавно перетекает в начало.
function loopSeam(b, sec = 0.25) {
  const n = Math.floor(sec * SR);
  for (let i = 0; i < n; i++) { const k = i / n; const j = b.length - n + i; b[i] = b[i] * k + b[j] * (1 - k); }
  return b.subarray(0, b.length - n);
}
function writeWav(rel, b) {
  // ONLY=имя,имя — записать только эти файлы (остальные не трогать)
  if (process.env.ONLY && !process.env.ONLY.split(",").includes(path.basename(rel, ".wav"))) return;
  const file = path.join(ROOT, rel);
  fs.mkdirSync(path.dirname(file), { recursive: true });
  const data = Buffer.alloc(b.length * 2);
  for (let i = 0; i < b.length; i++) data.writeInt16LE(Math.max(-32767, Math.min(32767, Math.round(b[i] * 32767))), i * 2);
  const h = Buffer.alloc(44);
  h.write('RIFF', 0); h.writeUInt32LE(36 + data.length, 4); h.write('WAVE', 8); h.write('fmt ', 12);
  h.writeUInt32LE(16, 16); h.writeUInt16LE(1, 20); h.writeUInt16LE(1, 22); h.writeUInt32LE(SR, 24);
  h.writeUInt32LE(SR * 2, 28); h.writeUInt16LE(2, 32); h.writeUInt16LE(16, 34); h.write('data', 36); h.writeUInt32LE(data.length, 40);
  fs.writeFileSync(file, Buffer.concat([h, data]));
  console.log(rel, (b.length / SR).toFixed(2) + 's');
}
function sfx(name, sec, fn, peak = 0.8) { const b = buf(sec); fn(b); fadeEdges(b, 2); normalize(b, peak); writeWav('sfx/' + name + '.wav', b); }

// ------------------------------------------------------------------ SFX
sfx('swing', 0.22, b => { hiss(b, 0, 0.2, { vol: 0.6, lp0: 0.08, lp1: 0.5, a: 0.03, curve: 1.5 }); }, 0.55);
sfx('hit', 0.25, b => { hiss(b, 0, 0.12, { vol: 0.7, lp0: 0.6, lp1: 0.2, curve: 3 }); tone(b, 0, 0.2, { f0: 180, f1: 60, type: 'sine', vol: 0.8, r: 0.15 }); tone(b, 0, 0.08, { f0: 900, f1: 400, type: 'square', vol: 0.12 }); });
sfx('block', 0.3, b => { tone(b, 0, 0.28, { f0: 620, f1: 560, type: 'tri', vol: 0.5, r: 0.25 }); tone(b, 0, 0.28, { f0: 1243, type: 'sine', vol: 0.25, r: 0.25 }); hiss(b, 0, 0.05, { vol: 0.5, lp0: 0.7 }); });
sfx('dodge', 0.25, b => { hiss(b, 0, 0.24, { vol: 0.6, lp0: 0.05, lp1: 0.25, a: 0.06, curve: 1.2 }); }, 0.45);
sfx('hurt', 0.35, b => { tone(b, 0, 0.3, { f0: 220, f1: 110, type: 'saw', vol: 0.35, r: 0.2 }); hiss(b, 0, 0.15, { vol: 0.5, lp0: 0.4, curve: 2 }); lowpass(b, 0.35); });
sfx('bandage', 0.5, b => { for (let i = 0; i < 3; i++) hiss(b, i * 0.13, 0.12, { vol: 0.4, lp0: 0.25, a: 0.02, curve: 1 }); tone(b, 0.3, 0.2, { f0: 660, f1: 880, type: 'sine', vol: 0.2 }); }, 0.5);
sfx('orb_fizzle', 0.3, b => { hiss(b, 0, 0.28, { vol: 0.5, lp0: 0.5, lp1: 0.1, curve: 2 }); tone(b, 0, 0.2, { f0: 900, f1: 300, type: 'sine', vol: 0.2 }); }, 0.45);
sfx('cast_orb', 0.5, b => { tone(b, 0, 0.45, { f0: 330, f1: 990, type: 'sine', vol: 0.5, vib: 0.03, vibRate: 18 }); tone(b, 0, 0.45, { f0: 495, f1: 1485, type: 'tri', vol: 0.2 }); hiss(b, 0, 0.3, { vol: 0.3, lp0: 0.2, lp1: 0.6, a: 0.05 }); reverb(b, 1, 0.3); });
sfx('cast_shell', 0.9, b => { tone(b, 0, 0.85, { f0: 110, f1: 82, type: 'saw', vol: 0.3, detune: 0.01 }); tone(b, 0, 0.85, { f0: 440, f1: 330, type: 'sine', vol: 0.3, vib: 0.02, vibRate: 7 }); lowpass(b, 0.2); reverb(b, 1.5, 0.4); });
sfx('formula_fail', 0.45, b => { tone(b, 0, 0.2, { f0: 300, type: 'square', vol: 0.2 }); tone(b, 0.18, 0.25, { f0: 220, type: 'square', vol: 0.2 }); lowpass(b, 0.25); });
sfx('enemy_windup', 0.45, b => { tone(b, 0, 0.42, { f0: 90, f1: 140, type: 'saw', vol: 0.4, a: 0.1 }); hiss(b, 0, 0.42, { vol: 0.3, lp0: 0.05, lp1: 0.2, a: 0.3, curve: 0.5 }); lowpass(b, 0.3); });
sfx('enemy_strike', 0.25, b => { hiss(b, 0, 0.22, { vol: 0.7, lp0: 0.1, lp1: 0.4, a: 0.02, curve: 1.5 }); tone(b, 0, 0.15, { f0: 120, f1: 70, vol: 0.4 }); }, 0.6);
sfx('enemy_death', 0.9, b => { tone(b, 0, 0.8, { f0: 600, f1: 1800, type: 'sine', vol: 0.3, vib: 0.05, vibRate: 12 }); hiss(b, 0, 0.8, { vol: 0.4, lp0: 0.6, lp1: 0.05, curve: 1.5 }); tone(b, 0, 0.3, { f0: 160, f1: 50, vol: 0.5 }); reverb(b, 1.2, 0.35); });
sfx('husk_cast', 0.5, b => { tone(b, 0, 0.45, { f0: 700, f1: 250, type: 'tri', vol: 0.4, vib: 0.06, vibRate: 25 }); hiss(b, 0, 0.3, { vol: 0.3, lp0: 0.3 }); reverb(b, 1, 0.3); });
sfx('boss_roar', 1.8, b => { tone(b, 0, 1.7, { f0: 70, f1: 45, type: 'saw', vol: 0.6, a: 0.2, vib: 0.08, vibRate: 9, detune: 0.03 }); hiss(b, 0, 1.6, { vol: 0.5, lp0: 0.08, lp1: 0.03, a: 0.3, curve: 1 }); lowpass(b, 0.25); reverb(b, 2, 0.4); });
sfx('boss_slam', 0.9, b => { tone(b, 0, 0.8, { f0: 110, f1: 32, vol: 0.9, r: 0.7 }); hiss(b, 0, 0.6, { vol: 0.7, lp0: 0.4, lp1: 0.05, curve: 2.5 }); reverb(b, 1.6, 0.35); });
sfx('boss_windup', 0.8, b => { tone(b, 0, 0.75, { f0: 200, f1: 600, type: 'sine', vol: 0.4, a: 0.3, vib: 0.04, vibRate: 14 }); hiss(b, 0, 0.75, { vol: 0.3, lp0: 0.05, lp1: 0.4, a: 0.5, curve: 0.3 }); });
sfx('boss_charge', 0.6, b => { hiss(b, 0, 0.55, { vol: 0.6, lp0: 0.05, lp1: 0.3, a: 0.2, curve: 0.8 }); tone(b, 0, 0.55, { f0: 60, f1: 90, type: 'saw', vol: 0.3 }); lowpass(b, 0.4); });
sfx('wave', 1.0, b => { hiss(b, 0, 0.95, { vol: 0.6, lp0: 0.15, lp1: 0.05, a: 0.05, curve: 1.2 }); tone(b, 0, 0.9, { f0: 220, f1: 110, type: 'sine', vol: 0.4, vib: 0.1, vibRate: 6 }); reverb(b, 1.5, 0.3); });
sfx('shell_hit', 0.4, b => { tone(b, 0, 0.38, { f0: 1320, type: 'sine', vol: 0.4, r: 0.35 }); tone(b, 0, 0.38, { f0: 1980, type: 'sine', vol: 0.2, r: 0.3 }); hiss(b, 0, 0.04, { vol: 0.4, lp0: 0.8 }); reverb(b, 1, 0.3); }, 0.6);
sfx('shell_break', 1.0, b => { for (let i = 0; i < 6; i++) tone(b, i * 0.04, 0.6, { f0: 1500 + rnd() * 1500, type: 'sine', vol: 0.25, r: 0.5 }); hiss(b, 0, 0.5, { vol: 0.6, lp0: 0.9, lp1: 0.2, curve: 2 }); reverb(b, 1.4, 0.4); });
sfx('boss_death', 2.6, b => { tone(b, 0, 2.4, { f0: 90, f1: 30, type: 'saw', vol: 0.5, a: 0.05, detune: 0.02 }); tone(b, 0.2, 2.3, { f0: 400, f1: 1600, type: 'sine', vol: 0.3, vib: 0.05, vibRate: 8 }); hiss(b, 0, 2.4, { vol: 0.5, lp0: 0.4, lp1: 0.02, curve: 1.2 }); lowpass(b, 0.4); reverb(b, 2, 0.45); });
sfx('victory', 2.5, b => { [57, 60, 64, 69].forEach((n, i) => tone(b, i * 0.18, 2.2 - i * 0.18, { f0: midi(n), type: 'tri', vol: 0.3, r: 1.2 })); reverb(b, 2, 0.45); });
sfx('chest_open', 0.6, b => { tone(b, 0, 0.35, { f0: 140, f1: 220, type: 'saw', vol: 0.25, vib: 0.05, vibRate: 30 }); lowpass(b, 0.2); hiss(b, 0.32, 0.15, { vol: 0.5, lp0: 0.3 }); tone(b, 0.35, 0.25, { f0: 90, f1: 60, vol: 0.4 }); });
sfx('pickup', 0.35, b => { tone(b, 0, 0.12, { f0: midi(76), type: 'sine', vol: 0.4 }); tone(b, 0.08, 0.25, { f0: midi(83), type: 'sine', vol: 0.4 }); reverb(b, 0.8, 0.25); }, 0.55);
sfx('mine', 0.4, b => { tone(b, 0, 0.35, { f0: 1800, type: 'tri', vol: 0.3, r: 0.3 }); tone(b, 0, 0.3, { f0: 2650, type: 'sine', vol: 0.2, r: 0.25 }); hiss(b, 0, 0.08, { vol: 0.6, lp0: 0.7, curve: 3 }); }, 0.6);
sfx('tool_get', 1.6, b => { [64, 67, 71, 76, 79].forEach((n, i) => tone(b, i * 0.1, 1.3, { f0: midi(n), type: 'sine', vol: 0.25, r: 1.0 })); hiss(b, 0, 1.2, { vol: 0.15, lp0: 0.05, lp1: 0.3, a: 0.4 }); reverb(b, 2, 0.5); });
sfx('checkpoint', 1.4, b => { hiss(b, 0, 0.6, { vol: 0.5, lp0: 0.1, lp1: 0.4, a: 0.1, curve: 1 }); [57, 64, 69].forEach((n, i) => tone(b, 0.15 + i * 0.12, 1.0, { f0: midi(n), type: 'tri', vol: 0.25, r: 0.8 })); reverb(b, 1.8, 0.45); });
sfx('gate', 1.0, b => { for (let i = 0; i < 9; i++) tone(b, i * 0.08, 0.06, { f0: 80 + rnd() * 30, type: 'square', vol: 0.2 }); hiss(b, 0, 0.9, { vol: 0.4, lp0: 0.06, curve: 0.8 }); lowpass(b, 0.3); tone(b, 0.75, 0.2, { f0: 70, f1: 40, vol: 0.6 }); });
sfx('stone_hit', 0.3, b => { hiss(b, 0, 0.2, { vol: 0.8, lp0: 0.5, lp1: 0.1, curve: 3 }); tone(b, 0, 0.15, { f0: 160, f1: 90, vol: 0.5 }); });
sfx('wall_break', 1.2, b => { for (let i = 0; i < 12; i++) hiss(b, i * 0.06 + rnd() * 0.04, 0.2, { vol: 0.5, lp0: 0.3 + rnd() * 0.4, curve: 3 }); tone(b, 0, 0.5, { f0: 90, f1: 35, vol: 0.8 }); reverb(b, 1.4, 0.3); });
sfx('seal_open', 1.4, b => { tone(b, 0, 1.3, { f0: 880, f1: 220, type: 'sine', vol: 0.35, vib: 0.04, vibRate: 10 }); tone(b, 0, 1.3, { f0: 1320, f1: 330, type: 'sine', vol: 0.2 }); hiss(b, 0, 1.2, { vol: 0.4, lp0: 0.5, lp1: 0.05, curve: 1 }); reverb(b, 1.8, 0.45); });
sfx('ui_page', 0.25, b => { hiss(b, 0, 0.22, { vol: 0.6, lp0: 0.25, lp1: 0.6, a: 0.04, curve: 1.5, hp: 0.9 }); }, 0.4);
sfx('ui_hint', 0.3, b => { tone(b, 0, 0.25, { f0: midi(81), type: 'sine', vol: 0.3, r: 0.2 }); reverb(b, 0.8, 0.3); }, 0.35);
sfx('ring_click', 0.12, b => { tone(b, 0, 0.05, { f0: 2400, type: 'square', vol: 0.15 }); hiss(b, 0, 0.04, { vol: 0.4, lp0: 0.9, curve: 4 }); tone(b, 0.03, 0.08, { f0: 900, type: 'tri', vol: 0.2 }); }, 0.4);
sfx('decipher_open', 1.0, b => { tone(b, 0, 0.9, { f0: 220, f1: 440, type: 'sine', vol: 0.35, a: 0.2, vib: 0.02, vibRate: 5 }); hiss(b, 0, 0.9, { vol: 0.2, lp0: 0.03, lp1: 0.15, a: 0.4, curve: 1 }); reverb(b, 1.6, 0.45); }, 0.6);
sfx('decipher_success', 2.2, b => { [62, 65, 69, 74, 77].forEach((n, i) => tone(b, i * 0.12, 1.9 - i * 0.1, { f0: midi(n), type: 'tri', vol: 0.25, r: 1.2 })); tone(b, 0, 2.0, { f0: midi(38), type: 'sine', vol: 0.3, a: 0.3 }); reverb(b, 2, 0.5); });

// ------------------------------------------------------------------ ЭТАП 05: бой, магия, движение, интерфейс
sfx('swing_dagger', 0.16, b => { hiss(b, 0, 0.14, { vol: 0.6, lp0: 0.15, lp1: 0.7, a: 0.015, curve: 1.8, hp: 0.6 }); }, 0.5);
sfx('swing_sword', 0.28, b => { hiss(b, 0, 0.26, { vol: 0.7, lp0: 0.06, lp1: 0.45, a: 0.04, curve: 1.4 }); tone(b, 0.02, 0.2, { f0: 260, f1: 180, type: 'sine', vol: 0.08 }); }, 0.6);
sfx('thrust_spear', 0.22, b => { hiss(b, 0, 0.2, { vol: 0.7, lp0: 0.3, lp1: 0.08, a: 0.01, curve: 2.2 }); tone(b, 0, 0.12, { f0: 500, f1: 220, type: 'tri', vol: 0.15 }); }, 0.55);
sfx('hit_heavy', 0.4, b => { hiss(b, 0, 0.18, { vol: 0.8, lp0: 0.5, lp1: 0.12, curve: 2.5 }); tone(b, 0, 0.35, { f0: 140, f1: 45, type: 'sine', vol: 0.9, r: 0.3 }); tone(b, 0, 0.1, { f0: 700, f1: 300, type: 'square', vol: 0.1 }); reverb(b, 0.8, 0.2); });
sfx('parry', 0.7, b => { tone(b, 0, 0.6, { f0: 1760, type: 'sine', vol: 0.4, r: 0.55 }); tone(b, 0, 0.6, { f0: 2637, type: 'sine', vol: 0.25, r: 0.5 }); tone(b, 0, 0.5, { f0: 880, type: 'tri', vol: 0.3, r: 0.45 }); hiss(b, 0, 0.05, { vol: 0.7, lp0: 0.9, curve: 3 }); reverb(b, 1.4, 0.4); }, 0.7);
sfx('parry_ready', 0.15, b => { tone(b, 0, 0.12, { f0: 1320, type: 'sine', vol: 0.25, r: 0.1 }); }, 0.35);
sfx('parry_fail', 0.35, b => { tone(b, 0, 0.3, { f0: 300, f1: 160, type: 'square', vol: 0.2, r: 0.25 }); hiss(b, 0, 0.08, { vol: 0.4, lp0: 0.6, curve: 3 }); lowpass(b, 0.3); }, 0.5);
sfx('deflect', 0.5, b => { tone(b, 0, 0.45, { f0: 1200, f1: 2400, type: 'sine', vol: 0.35, r: 0.4 }); hiss(b, 0, 0.06, { vol: 0.6, lp0: 0.9, curve: 3 }); tone(b, 0.02, 0.3, { f0: 600, f1: 1200, type: 'tri', vol: 0.2 }); reverb(b, 1.2, 0.35); }, 0.6);
sfx('double_jump', 0.3, b => { hiss(b, 0, 0.26, { vol: 0.5, lp0: 0.1, lp1: 0.5, a: 0.02, curve: 1.3 }); tone(b, 0, 0.2, { f0: 440, f1: 880, type: 'sine', vol: 0.15 }); }, 0.45);
sfx('triple_jump', 0.6, b => { hiss(b, 0, 0.3, { vol: 0.5, lp0: 0.1, lp1: 0.6, a: 0.02, curve: 1.3 }); [76, 83, 88].forEach((n, i) => tone(b, i * 0.05, 0.45, { f0: midi(n), type: 'sine', vol: 0.18, r: 0.35 })); reverb(b, 1.4, 0.4); }, 0.55);
sfx('air_dash', 0.25, b => { hiss(b, 0, 0.24, { vol: 0.7, lp0: 0.4, lp1: 0.06, a: 0.01, curve: 1.6 }); }, 0.5);
sfx('grimoire_open', 0.6, b => { hiss(b, 0, 0.35, { vol: 0.5, lp0: 0.2, lp1: 0.5, a: 0.05, curve: 1.5, hp: 0.85 }); tone(b, 0.15, 0.4, { f0: 220, f1: 330, type: 'sine', vol: 0.2, a: 0.1 }); reverb(b, 1.2, 0.35); }, 0.5);
sfx('page_turn', 0.25, b => { hiss(b, 0, 0.22, { vol: 0.6, lp0: 0.3, lp1: 0.7, a: 0.03, curve: 1.6, hp: 0.9 }); }, 0.4);
sfx('coin', 0.35, b => { tone(b, 0, 0.08, { f0: 2093, type: 'square', vol: 0.12 }); tone(b, 0.06, 0.25, { f0: 2637, type: 'sine', vol: 0.25, r: 0.2 }); tone(b, 0.06, 0.25, { f0: 3951, type: 'sine', vol: 0.08, r: 0.15 }); }, 0.45);
sfx('level_up', 1.8, b => { [60, 64, 67, 72, 76, 79].forEach((n, i) => tone(b, i * 0.08, 1.4 - i * 0.05, { f0: midi(n), type: 'tri', vol: 0.22, r: 1.0 })); hiss(b, 0, 1.0, { vol: 0.15, lp0: 0.05, lp1: 0.4, a: 0.3 }); reverb(b, 2, 0.5); });
sfx('fireball', 0.5, b => { hiss(b, 0, 0.45, { vol: 0.7, lp0: 0.05, lp1: 0.3, a: 0.04, curve: 1.2 }); tone(b, 0, 0.4, { f0: 90, f1: 160, type: 'saw', vol: 0.2 }); lowpass(b, 0.45); }, 0.6);
sfx('fireball_hit', 0.6, b => { hiss(b, 0, 0.5, { vol: 0.8, lp0: 0.5, lp1: 0.04, curve: 2 }); tone(b, 0, 0.3, { f0: 120, f1: 40, vol: 0.6 }); reverb(b, 1.2, 0.3); }, 0.65);
sfx('ricochet', 0.25, b => { tone(b, 0, 0.2, { f0: 1600, f1: 900, type: 'sine', vol: 0.35, r: 0.18 }); hiss(b, 0, 0.03, { vol: 0.5, lp0: 0.9, curve: 3 }); }, 0.45);
sfx('cast_begin', 0.5, b => { tone(b, 0, 0.45, { f0: 220, f1: 660, type: 'sine', vol: 0.3, a: 0.15, vib: 0.03, vibRate: 12 }); hiss(b, 0, 0.45, { vol: 0.2, lp0: 0.05, lp1: 0.3, a: 0.3, curve: 0.5 }); }, 0.45);
sfx('pillar_warn', 1.2, b => { tone(b, 0, 1.1, { f0: 160, f1: 320, type: 'saw', vol: 0.15, a: 0.3, vib: 0.05, vibRate: 10 }); hiss(b, 0, 1.1, { vol: 0.25, lp0: 0.02, lp1: 0.2, a: 0.8, curve: 0.3 }); lowpass(b, 0.3); }, 0.5);
sfx('pillar_burst', 1.0, b => { hiss(b, 0, 0.9, { vol: 0.9, lp0: 0.4, lp1: 0.06, a: 0.01, curve: 1.3 }); tone(b, 0, 0.5, { f0: 70, f1: 40, vol: 0.6 }); tone(b, 0, 0.7, { f0: 900, f1: 1400, type: 'sine', vol: 0.12, vib: 0.06, vibRate: 20 }); reverb(b, 1.5, 0.35); }, 0.7);
sfx('fire_breath', 0.9, b => { hiss(b, 0, 0.85, { vol: 0.9, lp0: 0.08, lp1: 0.35, a: 0.05, curve: 1.0 }); tone(b, 0, 0.8, { f0: 80, f1: 55, type: 'saw', vol: 0.3, detune: 0.03 }); lowpass(b, 0.5); reverb(b, 1.6, 0.3); }, 0.7);
sfx('mechanism', 0.9, b => { for (let i = 0; i < 4; i++) tone(b, i * 0.07, 0.06, { f0: 120 + rnd() * 40, type: 'square', vol: 0.15 }); [69, 76].forEach((n, i) => tone(b, 0.25 + i * 0.1, 0.6, { f0: midi(n), type: 'tri', vol: 0.2, r: 0.5 })); lowpass(b, 0.5); reverb(b, 1.4, 0.4); }, 0.6);
sfx('locked', 0.35, b => { tone(b, 0, 0.06, { f0: 150, type: 'square', vol: 0.3 }); tone(b, 0.12, 0.06, { f0: 140, type: 'square', vol: 0.3 }); hiss(b, 0, 0.25, { vol: 0.3, lp0: 0.3, curve: 3 }); lowpass(b, 0.35); }, 0.5);
sfx('door_open', 1.0, b => { tone(b, 0, 0.9, { f0: 90, f1: 140, type: 'saw', vol: 0.25, vib: 0.08, vibRate: 22 }); hiss(b, 0, 0.9, { vol: 0.3, lp0: 0.05, curve: 0.8 }); lowpass(b, 0.25); tone(b, 0.8, 0.2, { f0: 80, f1: 50, vol: 0.5 }); });
sfx('equip', 0.3, b => { hiss(b, 0, 0.1, { vol: 0.5, lp0: 0.7, curve: 3 }); tone(b, 0.03, 0.25, { f0: 900, f1: 700, type: 'tri', vol: 0.25, r: 0.2 }); }, 0.5);
sfx('ui_select', 0.12, b => { tone(b, 0, 0.1, { f0: midi(84), type: 'sine', vol: 0.25, r: 0.08 }); }, 0.3);
sfx('aether_restore', 0.8, b => { tone(b, 0, 0.7, { f0: 330, f1: 990, type: 'sine', vol: 0.3, a: 0.1, vib: 0.02, vibRate: 8 }); hiss(b, 0, 0.6, { vol: 0.2, lp0: 0.1, lp1: 0.5, a: 0.2 }); reverb(b, 1.6, 0.45); }, 0.55);

// ------------------------------------------------------------------ МУЗЫКА (петли)
// Тёмный минорный эмбиент: пэды-дроны, редкие колокольные ноты; в боях — ритм.
function pad(b, start, dur, notes, vol = 0.12, type = 'saw') {
  for (const n of notes) tone(b, start, dur, { f0: midi(n), type, vol, a: dur * 0.35, r: dur * 0.45, detune: 0.004, vib: 0.002, vibRate: 0.3 });
}
function bell(b, start, n, vol = 0.18, len = 2.2) {
  tone(b, start, len, { f0: midi(n), type: 'sine', vol, r: len * 0.9 });
  tone(b, start, len * 0.6, { f0: midi(n) * 2.76, type: 'sine', vol: vol * 0.3, r: len * 0.5 });
}
function kick(b, t, vol = 0.7) { tone(b, t, 0.35, { f0: 120, f1: 38, vol, r: 0.3 }); }
function snare(b, t, vol = 0.35) { hiss(b, t, 0.22, { vol, lp0: 0.5, curve: 2.5 }); tone(b, t, 0.1, { f0: 200, f1: 150, vol: vol * 0.6 }); }
function tom(b, t, n, vol = 0.4) { tone(b, t, 0.4, { f0: midi(n), f1: midi(n) * 0.7, vol, r: 0.35 }); }

function music(name, bars, bpm, fn, opts = {}) {
  const beat = 60 / bpm, len = bars * 4 * beat;
  const b = buf(len + 0.25);
  fn(b, beat);
  if (opts.lp) lowpass(b, opts.lp);
  reverb(b, opts.room || 1.8, opts.wet || 0.4, true);
  const l = loopSeam(b, 0.25);
  normalize(l, opts.peak || 0.7);
  writeWav('music/' + name + '.wav', l);
}

// D-минор: Dm – Bb – F – C / Dm – Gm – A
const PROG_A = [[50, 57, 62, 65], [46, 53, 58, 62], [41, 48, 53, 57], [48, 55, 60, 64]];
music('shore_ambient', 8, 60, (b, q) => {
  for (let i = 0; i < 8; i++) pad(b, i * 4 * q, 4 * q + 1, PROG_A[i % 4].map(n => n - 12 + 12), 0.07, 'tri');
  const mel = [74, 72, 69, 77, 76, 72, 74, 69];
  mel.forEach((n, i) => bell(b, i * 4 * q + 1.5 * q, n, 0.12, 3.5));
}, { lp: 0.35, wet: 0.45 });
music('dungeon_theme', 8, 66, (b, q) => {
  const prog = [[38, 45, 50, 53], [38, 45, 50, 53], [34, 41, 46, 50], [37, 44, 49, 52]];
  for (let i = 0; i < 8; i++) pad(b, i * 4 * q, 4 * q + 1, prog[i % 4], 0.09, 'saw');
  for (let i = 0; i < 16; i++) if (rnd() < 0.55) bell(b, i * 2 * q + q * 0.5, [62, 65, 69, 61, 57][Math.floor(rnd() * 5)], 0.08, 2.5);
}, { lp: 0.18, wet: 0.5 });
music('fight_theme', 8, 112, (b, q) => {
  for (let i = 0; i < 8; i++) pad(b, i * 4 * q, 4 * q + 0.3, [[50, 57, 62], [46, 53, 58], [48, 55, 60], [45, 52, 57]][i % 4], 0.08, 'saw');
  for (let bar = 0; bar < 8; bar++) {
    const t = bar * 4 * q;
    kick(b, t); kick(b, t + 1.5 * q, 0.5); kick(b, t + 2 * q); snare(b, t + q); snare(b, t + 3 * q);
    for (let e = 0; e < 8; e++) tone(b, t + e * q / 2, q / 2, { f0: midi([38, 38, 45, 38, 41, 38, 45, 43][e] + (bar % 4 === 1 ? -4 : 0)), type: 'square', vol: 0.06, r: q / 3 });
  }
}, { lp: 0.45, wet: 0.25, room: 1.2 });
music('cavern_aether', 8, 54, (b, q) => {
  for (let i = 0; i < 8; i++) pad(b, i * 4 * q, 4 * q + 1, [[45, 52, 57, 60], [41, 48, 53, 57]][i % 2], 0.07, 'tri');
  for (let i = 0; i < 24; i++) bell(b, i * q * 1.33, [81, 84, 76, 79, 88, 72][Math.floor(rnd() * 6)], 0.05 + rnd() * 0.05, 3);
}, { lp: 0.3, wet: 0.55, room: 2.2 });
music('alchemy_room', 8, 58, (b, q) => {
  const prog = [[43, 50, 55, 58], [41, 48, 53, 57], [39, 46, 51, 55], [38, 45, 50, 54]];
  for (let i = 0; i < 8; i++) pad(b, i * 4 * q, 4 * q + 1, prog[i % 4], 0.08, 'tri');
  const arp = [67, 70, 74, 70, 65, 69, 72, 69, 63, 67, 70, 67, 62, 66, 69, 66];
  for (let i = 0; i < 32; i++) bell(b, i * q, arp[i % 16] + (i >= 16 ? 12 : 0), 0.06, 1.8);
}, { lp: 0.3, wet: 0.5 });
music('boss_custos', 8, 96, (b, q) => {
  const prog = [[38, 45, 50], [39, 46, 51], [38, 45, 50], [36, 43, 48]];
  for (let i = 0; i < 8; i++) pad(b, i * 4 * q, 4 * q + 0.3, prog[i % 4], 0.11, 'saw');
  for (let bar = 0; bar < 8; bar++) {
    const t = bar * 4 * q;
    kick(b, t, 0.9); tom(b, t + q, 45); kick(b, t + 2 * q, 0.8); tom(b, t + 2.5 * q, 43); snare(b, t + 3 * q, 0.4);
    if (bar % 2 === 1) for (let k = 0; k < 4; k++) tom(b, t + 3 * q + k * q / 4, 50 - k * 2, 0.25);
    tone(b, t, 4 * q, { f0: midi(26 + (bar % 4 === 1 ? 1 : 0)), type: 'saw', vol: 0.12, a: 0.05 });
  }
  [74, 75, 74, 72, 74, 75, 77, 74].forEach((n, i) => bell(b, i * 4 * q + 2 * q, n, 0.1, 2.5));
}, { lp: 0.35, wet: 0.3, room: 1.6 });
music('boss_phase2', 8, 124, (b, q) => {
  const prog = [[38, 45, 50, 53], [39, 46, 51, 54], [41, 48, 53, 56], [37, 44, 49, 52]];
  for (let i = 0; i < 8; i++) pad(b, i * 4 * q, 4 * q + 0.3, prog[i % 4], 0.1, 'saw');
  for (let bar = 0; bar < 8; bar++) {
    const t = bar * 4 * q;
    for (let k = 0; k < 4; k++) kick(b, t + k * q, 0.75);
    snare(b, t + q, 0.4); snare(b, t + 3 * q, 0.4); snare(b, t + 3.5 * q, 0.25);
    for (let e = 0; e < 8; e++) tone(b, t + e * q / 2, q / 2, { f0: midi([26, 38, 26, 38, 27, 39, 26, 41][e]), type: 'saw', vol: 0.07, r: q / 3 });
    if (bar % 2 === 1) for (let k = 0; k < 6; k++) tom(b, t + 2 * q + k * q / 3, 52 - k * 2, 0.28);
  }
  [86, 87, 86, 84, 86, 87, 89, 86].forEach((n, i) => bell(b, i * 4 * q + q, n, 0.1, 2));
}, { lp: 0.4, wet: 0.28, room: 1.4 });
music('forest_after', 8, 64, (b, q) => {
  const prog = [[50, 57, 62, 66], [47, 54, 59, 62], [43, 50, 55, 59], [45, 52, 57, 61]];
  for (let i = 0; i < 8; i++) pad(b, i * 4 * q, 4 * q + 1, prog[i % 4], 0.07, 'tri');
  const mel = [78, 76, 74, 73, 74, 76, 78, 81];
  mel.forEach((n, i) => { bell(b, i * 4 * q + q, n, 0.12, 3); bell(b, i * 4 * q + 2.5 * q, n - 5, 0.07, 2.5); });
}, { lp: 0.35, wet: 0.45 });

// ------------------------------------------------------------------ ЭМБИЕНТ (петли)
function amb(name, sec, fn, peak = 0.5) {
  const b = buf(sec + 0.5); fn(b); const l = loopSeam(b, 0.5); normalize(l, peak); writeWav('ambience/' + name + '.wav', l);
}
amb('water', 10, b => {
  let y = 0; for (let i = 0; i < b.length; i++) { const t = i / SR; y += 0.03 * (noise() - y); b[i] = y * (0.6 + 0.4 * Math.sin(TAU * t / 5)); }
  for (let k = 0; k < 18; k++) tone(b, rnd() * 9.5, 0.15, { f0: 500 + rnd() * 500, f1: 900 + rnd() * 700, type: 'sine', vol: 0.05 });
});
amb('cave_drips', 10, b => {
  let y = 0; for (let i = 0; i < b.length; i++) { y += 0.01 * (noise() - y); b[i] = y * 0.6; }
  for (let k = 0; k < 9; k++) { const t = rnd() * 9.5; tone(b, t, 0.25, { f0: 1200 + rnd() * 900, f1: 600, type: 'sine', vol: 0.12, r: 0.22 }); }
  reverb(b, 2.4, 0.5, true);
}, 0.45);
amb('night_wind', 12, b => {
  let y = 0; for (let i = 0; i < b.length; i++) { const t = i / SR; const lp = 0.015 + 0.012 * Math.sin(TAU * t / 6); y += lp * (noise() - y); b[i] = y * (0.7 + 0.3 * Math.sin(TAU * t / 4 + 1)); }
  for (let k = 0; k < 6; k++) { const t = rnd() * 11; tone(b, t, 0.18, { f0: 3200 + rnd() * 800, type: 'sine', vol: 0.02, vib: 0.08, vibRate: 30 }); }
});

// ------------------------------------------------------------------ ЭТАП 06: книги, живой мир
sfx("book_open", 0.6, b => { tone(b, 0, 0.12, { f0: 110, f1: 70, vol: 0.5 }); hiss(b, 0.02, 0.5, { vol: 0.45, lp0: 0.2, lp1: 0.5, a: 0.06, curve: 1.4, hp: 0.85 }); lowpass(b, 0.6); }, 0.5);
sfx("wood_creak", 1.1, b => { tone(b, 0, 1.0, { f0: 140, f1: 210, type: "saw", vol: 0.25, a: 0.2, vib: 0.12, vibRate: 31 }); tone(b, 0.1, 0.8, { f0: 290, f1: 250, type: "saw", vol: 0.08, a: 0.3, vib: 0.2, vibRate: 47 }); lowpass(b, 0.12); reverb(b, 1.4, 0.35); }, 0.35);
sfx("chain_clink", 0.5, b => { for (let k = 0; k < 3; k++) { tone(b, k * 0.09, 0.3, { f0: 1800 + k * 230, type: "tri", vol: 0.15, r: 0.25 }); hiss(b, k * 0.09, 0.03, { vol: 0.3, lp0: 0.9, curve: 3 }); } reverb(b, 1.2, 0.4); }, 0.3);
sfx("drip", 0.5, b => { tone(b, 0, 0.2, { f0: 1500, f1: 650, type: "sine", vol: 0.3, r: 0.18 }); reverb(b, 1.8, 0.5); }, 0.3);
sfx("distant_rumble", 2.4, b => { hiss(b, 0, 2.3, { vol: 0.8, lp0: 0.008, lp1: 0.02, a: 0.8, curve: 1.2 }); tone(b, 0.2, 2.0, { f0: 45, f1: 38, vol: 0.3, a: 0.6 }); reverb(b, 2.4, 0.4); }, 0.4);
sfx("ledge_grab", 0.25, b => { hiss(b, 0, 0.12, { vol: 0.6, lp0: 0.35, curve: 3 }); tone(b, 0, 0.1, { f0: 160, f1: 90, vol: 0.4 }); }, 0.45);
sfx("ledge_climb", 0.4, b => { hiss(b, 0, 0.35, { vol: 0.4, lp0: 0.2, lp1: 0.5, a: 0.05, curve: 1.5 }); tone(b, 0.25, 0.1, { f0: 120, f1: 70, vol: 0.35 }); }, 0.4);
console.log("done");

// ------------------------------------------------------------------ ЭТАП 07: Апостол Люций (скрытый босс)
sfx('choir_hum', 0.9, b => { [62, 65, 69].forEach((n, i) => tone(b, i * 0.05, 0.8, { f0: midi(n), type: 'sine', vol: 0.22, a: 0.25, r: 0.4, vib: 0.01, vibRate: 5 })); hiss(b, 0, 0.8, { vol: 0.12, lp0: 0.03, lp1: 0.1, a: 0.4, curve: 0.6 }); reverb(b, 1.8, 0.5); }, 0.5);
sfx('choir_hit', 0.6, b => { [74, 77, 81].forEach((n) => tone(b, 0, 0.5, { f0: midi(n), type: 'tri', vol: 0.25, r: 0.4 })); hiss(b, 0, 0.1, { vol: 0.5, lp0: 0.8, curve: 3 }); reverb(b, 1.4, 0.4); }, 0.6);
sfx('illusion_break', 1.2, b => { for (let i = 0; i < 8; i++) tone(b, i * 0.05, 0.7, { f0: 900 + rnd() * 1800, type: 'sine', vol: 0.18, r: 0.6 }); hiss(b, 0, 0.9, { vol: 0.4, lp0: 0.7, lp1: 0.05, curve: 1.6 }); reverb(b, 2, 0.5); }, 0.6);
// Фаза I: торжественный хорал в ре миноре с колоколами; фаза II — та же гармония, быстрее и тревожнее
music('lucius_p1', 8, 84, (b, q) => {
  const prog = [[38, 50, 53, 57], [34, 46, 50, 53], [36, 48, 52, 55], [33, 45, 49, 52]];
  for (let i = 0; i < 8; i++) pad(b, i * 4 * q, 4 * q + 0.4, prog[i % 4], 0.09, 'tri');
  for (let bar = 0; bar < 8; bar++) { const t = bar * 4 * q; kick(b, t, 0.6); tom(b, t + 2 * q, 43, 0.3); if (bar % 2) snare(b, t + 3 * q, 0.25); }
  [74, 72, 70, 69, 74, 76, 77, 73].forEach((n, i) => { bell(b, i * 4 * q, n, 0.12, 3); bell(b, i * 4 * q + 2 * q, n - 12, 0.08, 2.4); });
}, { lp: 0.35, wet: 0.45, room: 2.2 });
music('lucius_p2', 8, 128, (b, q) => {
  const prog = [[38, 50, 53, 56], [34, 46, 50, 52], [36, 48, 51, 55], [33, 45, 49, 51]];
  for (let i = 0; i < 8; i++) pad(b, i * 4 * q, 4 * q + 0.3, prog[i % 4], 0.1, 'saw');
  for (let bar = 0; bar < 8; bar++) {
    const t = bar * 4 * q;
    for (let k = 0; k < 4; k++) kick(b, t + k * q, 0.75);
    snare(b, t + q, 0.4); snare(b, t + 3 * q, 0.4);
    for (let e = 0; e < 8; e++) tone(b, t + e * q / 2, q / 2, { f0: midi([26, 38, 27, 38, 26, 41, 27, 39][e]), type: 'saw', vol: 0.07, r: q / 3 });
  }
  [86, 85, 82, 81, 86, 88, 89, 85].forEach((n, i) => bell(b, i * 4 * q + q, n, 0.1, 2));
}, { lp: 0.4, wet: 0.3, room: 1.5 });
