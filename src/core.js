/* Tehkan World Cup patcher core: builds a modified romset from the original
   tehkanwc (set 1) files. Works in browsers and in Node (for testing). */
(function (G) {
'use strict';
const ROMS = {
  'twc-1.bin': 0x34d6d5ff, 'twc-2.bin': 0x7017a221, 'twc-3.bin': 0x8b662902,
  'twc-4.bin': 0x70a9f883, 'twc-6.bin': 0xe3112be2, 'twc-12.bin': 0xa9e274f8,
  'twc-8.bin': 0x055a5264, 'twc-7.bin': 0x59faebe7, 'twc-11.bin': 0x669389fc,
  'twc-9.bin': 0x347ef108, 'twc-5.bin': 0x444b5544 };
const OPP_PAL = [0x1281, 0x11c1, 0x1181, 0x1101, 0x1241, 0x1201, 0x1141];
const OPP_PIC = [0x2426, 0x21e6, 0x2126, 0x1fa6, 0x2366, 0x22a6, 0x2066];
const OUR_PIC = 0x1ee6;
const OPP_CHARS = [[0xa8,0xa9,0xaa,0xab],[0xb0,0xb1,0xb2,0xb3],[0xb4,0xb5,0xb6,0xb7],
  [0xb8,0xb9,0xba,0xbb],[0xbc,0xbd,0xbe,0xbf],[0x18,0x19,0x1a,0x1b],[0x1c,0x1d,0x1e,0x1f]];
const P1_CHARS = [0xa4,0xa5,0xa6,0xa7], P2_CHARS = [0xa0,0xa1,0xa2,0xa3];
const PHOTO_TILES = '%PHOTO_TILES%'.split(' ').map(x => parseInt(x, 16));
const CODE = hex('%CODE%');
const OTAB_OFF = 430, SPRATE_OFF = 395, CODE_AT = 0x5100;
// pitch weather / ball colour (sub CPU code at 5400, see weather.asm)
const WCODE = hex('%WCODE%');
const WCODE_AT = 0x7a00, PARAMS = 0x5700, PRECS = 0x5b00, BMS = 0x5c00, DSLOW = 0xcfa7;
// weather.asm labels (see mk_templates.py): wx 7a00 (jp), rowhk 7a03 (jp), balat 7a06
const W_STUB = 0x5408, PREC4 = 0x5a00, PAL13R = 0x5a40, GSHADE = 0x5a60, BLUET = 0x5420;          // BLUET: 32 bytes per match
const NM_AT = 0x5780, SEQ_AT = 0x5781, WCFG_AT = 0x5790, MAXM = 14, SLOTS = MAXM + 1;   // slot 14 = 2 players
const TEAM_RAM = 0xcfec, CAPB_RAM = 0xcfed, KCNT_RAM = 0xcdff;
// co-op: 2 players on the same team against the CPU (sub code at 57a0, see coop.asm)
const CCODE = hex('%CCODE%'), CCODE_AT = 0x57a0, CCHK = 0x59c3, SPOWN_OFF = 325, SPINF_RAM = 0xcffc;
// title logo, small logo (trophy and victory screens) and cup (trophy screen), made from the
// user's pictures by brand_tools/build_brand.py. cfg.brand: '' original, 'cl' Champions, 'pl' Premier.
// Title: bg tiles 0x300-0x3ff (never shown by the game), bg palette 13, row records in sub ROM
// (pointer list 5040, records 5600, list pointer at sub 4958). Small logo: tile pool in 0x1b0-0x1ff,
// maps at main 285a and sub 4d9f. Cup: the trophy's own tiles, bg palette 12 (the screen's text keeps
// colours 1 and 15), 4 x 20 maps at main bcc7 and sub 4d91.
const BRANDS = JSON.parse('%BRANDS%'), BRAND_LIST = [['', 'Originales (World Cup)'], ['cl', 'Champions League'], ['pl', 'Premier League'], ['ll', 'Liga española (LaLiga)']];
function setBrand(main, sub, til, brand) {
  const B = BRANDS[brand]; if (!B) return;
  for (const [code, h] of B.til) til.set(hex(h), code * 64);
  for (const [at, h] of B.main) put(main, at, hex(h));
  for (const [at, h] of B.sub) {
    const n = hex(h);
    if (at === 0x4958) { patch(sub, at, [0x95, 0x49], Array.from(n)); continue; }
    if (at === 0x5040 || at === 0x5600) { for (let i = 0; i < n.length; i++) if (sub[at + i] !== 0xff) throw new Error('twc-4 inesperada (logo)'); }
    sub.set(n, at);
  }
}
const INPUT_SITES = [0x6073, 0x64da, 0x7096, 0x7380, 0x77a8, 0x9aaf, 0x9edf, 0x9f49, 0xa03f, 0xa204];
function setCoop(main, sub, cfg) {
  const on = !!cfg.coop, c = on ? CCODE : new Uint8Array([0xc9]);
  for (let i = 0; i < c.length; i++) if (sub[CCODE_AT + i] !== 0xff) throw new Error('twc-4 inesperada');
  sub.set(c, CCODE_AT);
  if (!on) return;
  // each human footballer reads the pad of bit 3 (only P2's footballer has it; the game only clears it) instead of its team
  INPUT_SITES.forEach(a => patch(main, a, [0xfd, 0x21, 0x68, 0xc0, 0xdd, 0xcb, 0x00, 0x46], [0xfd, 0x21, 0x68, 0xc0, 0xdd, 0xcb, 0x00, 0x5e]));
  patch(main, 0x607e, [0xc6, 0xcd], [0xfa, 0xcf]);           // P2's footballer does not take the CPU team's pointer
  // a human footballer only drives the ball if he really has it (not just because his team has it)
  patch(main, 0x6096, Array.from(hex('ddae00e601c25d61')), Array.from(hex('ddcb0076ca5d6100')));
  // team-mates may take it off each other by bumping, except just after it changed hands (sub sets CFFD)
  patch(main, 0x6177, Array.from(hex('2ac0cdcb4e203c3aa9cdfe023035')), Array.from(hex('2ac0cdcb4e203c3afdcfb7203600')));
  patch(sub, 0x00a0, [0xcb, 0x57, 0xca, 0x5d, 0x01], [0xcd, CCHK & 255, CCHK >> 8, 0x00, 0x00]);   // P2's cursor
  patch(main, 0x6474, [0x01], [0x00]);                       // P2's pad in the same direction as P1's
  patch(main, 0x01a0, [0x3e, 0xc3, 0x32, 0x00, 0xc0], [0x3e, 0xc3, 0xc3, 0xf0, 0xcf]);
  patch(main, 0x01c1, Array.from(hex('f33ec73200c03e013242c0')), Array.from(hex('3ec33200c03242c032fecf')));
}
// championship: number of matches and opponent of each one; per-match arrays (old configs had 7 + 2 players)
function slots(a, def) { a = Array.isArray(a) ? a.slice() : []; if (a.length === 8) a = a.slice(0, 7).concat(new Array(7).fill(def), [a[7]]);
  while (a.length < SLOTS) a.push(def); return a.slice(0, SLOTS).map(v => v === undefined || v === null ? def : v); }
function matchesOf(cfg) { const m = cfg.matches || {}, n = Math.max(1, Math.min(MAXM, m.n | 0 || 7));
  const seq = []; for (let i = 0; i < MAXM; i++) { const v = m.seq && m.seq[i]; seq.push(v === undefined || v === null ? i % 7 : Math.max(0, Math.min(6, v | 0))); }
  return { n, seq }; }
const BALL_PAL = 0x0eb3, BALLT = 0x5310;           // sprite palette 6 (free), the ball is moved there
const GRASS_PAL = 0x0ef3;          // bg palettes (pal 0 = grass, 11 = pitch border)
const WEATHERS = ['Normal', 'Lluvia (barro)', 'Nieve leve', 'Campo nevado', 'Barro con charcos'];
const GRASSES = ['Césped corto (+10 %)', 'Césped normal', 'Césped alto (−10 %)', 'Césped muy alto (−20 %)', 'Césped seco (+15 %)'];
const SX = [4,0,12,8,20,16,28,24].concat([4,0,12,8,20,16,28,24].map(x => 256 + x));
const SY = [0,1,2,3,4,5,6,7].map(i => i * 32).concat([0,1,2,3,4,5,6,7].map(i => 512 + i * 32));
const XO = [4,0,12,8,20,16,28,24];
const FONT = {
 A:['.#####.','##...##','##...##','#######','##...##','##...##'],
 B:['######.','##...##','######.','##...##','##...##','######.'],
 C:['.#####.','##...##','##.....','##.....','##...##','.#####.'],
 D:['#####..','##..##.','##...##','##...##','##..##.','#####..'],
 E:['#######','##.....','#######','##.....','##.....','#######'],
 F:['#######','##.....','######.','##.....','##.....','##.....'],
 G:['.######','##.....','##..###','##...##','##...##','.#####.'],
 H:['##...##','##...##','#######','##...##','##...##','##...##'],
 I:['..####.','...##..','...##..','...##..','...##..','..####.'],
 J:['....###','.....##','.....##','.....##','##...##','.#####.'],
 K:['##..##.','##.##..','####...','##.##..','##..##.','##...##'],
 L:['##.....','##.....','##.....','##.....','##.....','#######'],
 M:['##...##','###.###','#######','#######','##.#.##','##...##'],
 N:['##...##','###..##','####.##','##.####','##..###','##...##'],
 O:['.#####.','##...##','##...##','##...##','##...##','.#####.'],
 P:['######.','##...##','##...##','######.','##.....','##.....'],
 Q:['.#####.','##...##','##...##','##.#.##','##..##.','.####.#'],
 R:['######.','##...##','##...##','######.','##..##.','##...##'],
 S:['.######','##.....','.#####.','.....##','.....##','######.'],
 T:['#######','..###..','..###..','..###..','..###..','..###..'],
 U:['##...##','##...##','##...##','##...##','##...##','.#####.'],
 V:['##...##','##...##','##...##','.##.##.','..###..','...#...'],
 W:['##...##','##...##','##.#.##','#######','###.###','##...##'],
 X:['##...##','.##.##.','..###..','..###..','.##.##.','##...##'],
 Y:['##...##','.##.##.','..###..','..###..','..###..','..###..'],
 Z:['#######','....##.','...##..','..##...','.##....','#######'] };

function hex(s) { const a = new Uint8Array(s.length / 2); for (let i = 0; i < a.length; i++) a[i] = parseInt(s.substr(2 * i, 2), 16); return a; }
const CRC_T = (() => { const t = new Uint32Array(256); for (let n = 0; n < 256; n++) { let c = n; for (let k = 0; k < 8; k++) c = c & 1 ? 0xedb88320 ^ (c >>> 1) : c >>> 1; t[n] = c >>> 0; } return t; })();
function crc32(d) { let c = 0xffffffff; for (let i = 0; i < d.length; i++) c = CRC_T[(c ^ d[i]) & 255] ^ (c >>> 8); return (c ^ 0xffffffff) >>> 0; }

// ---- colours: [r,g,b] with 0-15 per channel; near-black uses a grey ramp
function isBlack(c) { return c[0] + c[1] + c[2] <= 3; }
function word(r, g, b) { return [b & 15, ((g & 15) << 4) | (r & 15)]; }
function sc(c, f) { return word(...c.map(v => Math.min(15, Math.floor(v * f + 0.5)))); }
const BLACK_RAMP = { 1: [[0,0,0]], 2: [[1,1,1],[4,4,4]], 3: [[0,0,0],[2,2,2],[4,4,4]], 4: [[0,0,0],[2,2,2],[4,4,4],[6,6,6]] };
function shades(c, fs) {
  if (isBlack(c)) return [].concat(...BLACK_RAMP[fs.length].map(x => word(...x)));
  return [].concat(...fs.map(f => sc(c, f)));
}
const F2 = [0.67, 1.0], F3 = [0.67, 0.87, 1.0];
const SPASS_TAB = 0x10b3, SPASS_STEPS = [0, 10, 20, 30];
function put(d, at, bytes) { for (let i = 0; i < bytes.length; i++) d[at + i] = bytes[i]; }
function get(d, at, n) { return Array.from(d.slice(at, at + n)); }
function eq(a, b) { return a.length === b.length && a.every((v, i) => v === b[i]); }
const ent = (pal, idx) => pal * 32 + idx * 2;
function stripes(shirt) { return [shirt.a, shirt.b || shirt.a]; }
const styleOf = sh => sh && sh.b ? (sh.style || 'v') : null;
// striped styles in use (at most 2: one or two pattern bits per pixel)
function usedStyles(cfg) {
  const st = [];
  for (const k of [cfg.p1, cfg.p2].concat(cfg.opp)) { const s = styleOf(k.shirt); if (s && !st.includes(s)) st.push(s); }
  if (st.length > 2) throw new Error('Solo se pueden usar dos tipos de franjas distintos a la vez');
  return st;
}

// ---- sprite palettes (16 colours). Original: 1-3 skin, 4 outline,
//      5-6 socks, 7-9 shorts, 10-12 shirt, 13-15 hair.
//  mode 1 (0-1 striped styles): shirt class 0 = 10 dark / 11 light,
//      class 1 = 12 / 15; hair 13-14.
//  mode 2 (2 styles): shirt classes 00 10/11, 10 12/15, 01 1/8, 11 14/5;
//      skin 2-3, socks 6, shorts 7/9, hair 13 (one shade each fewer).
const SHIRT_IDX = { 1: [[10, 11], [12, 15]], 2: [[10, 11], [12, 15], [1, 8], [14, 5]] };
function convertSpritePal(d, base, mode) {
  const dark = get(d, base + 20, 2), light = get(d, base + 24, 2), hair = get(d, base + 28, 2);
  for (const [dk, lt] of SHIRT_IDX[mode]) { put(d, base + 2 * dk, dark); put(d, base + 2 * lt, light); }
  if (mode === 2) put(d, base + 26, hair);
}
function setSpriteKit(d, base, k, styles, mode) {
  if (k.socks) { if (mode === 1) put(d, base + 10, shades(k.socks, F2)); else put(d, base + 12, shades(k.socks, [1.0])); }
  if (k.shorts) {
    const sh = shades(k.shorts, F3);
    if (mode === 1) put(d, base + 14, sh); else { put(d, base + 14, sh.slice(0, 2)); put(d, base + 18, sh.slice(4, 6)); }
  }
  if (k.shirt) {
    const [a, b] = stripes(k.shirt), st = styleOf(k.shirt), bit = st ? styles.indexOf(st) : -1;
    const A = shades(a, [0.67, 1.0]), B = shades(b, [0.72, 1.0]);
    SHIRT_IDX[mode].forEach(([dk, lt], cls) => {
      const C = bit >= 0 && (cls >> bit) & 1 ? B : A;
      put(d, base + 2 * dk, C.slice(0, 2)); put(d, base + 2 * lt, C.slice(2, 4));
    });
  }
  setSpriteSkinHair(d, base, k, mode);
}
function setSpriteSkinHair(d, base, k, mode) {
  if (k.skin) { if (mode === 1) put(d, base + 2, sc(k.skin, 0.87)); put(d, base + 4, sc(k.skin, 0.73)); put(d, base + 6, sc(k.skin, 1.0)); }
  if (k.hair) { if (mode === 1) put(d, base + 26, shades(k.hair, [0.73, 1.0])); else put(d, base + 26, sc(k.hair, 0.87)); }
}
// pattern bit of a shirt pixel. 'side' = the player is seen side-on
// (shoulders run up-down on screen), where the body's long axis is horizontal.
function patBit(style, x, y, c, side) {
  const dx = x - c.x, dy = y - c.y;
  if (style === 's') return Math.abs(dx - dy) <= 1.5 ? 1 : 0;
  const across = (style === 'v') !== side;      // v: columns when facing up/down
  return ((across ? dx : dy) + 16 >> 1) & 1;
}
function stripeSprites(g, styles) {
  const mode = styles.length === 2 ? 2 : 1, st = styles.length ? styles : ['v'];
  const rd = (code, x, y) => { const bo = code * 1024 + SY[y] + SX[x], i = bo >> 3; return (bo & 7) === 0 ? g[i] >> 4 : g[i] & 15; };
  const wr = (code, x, y, n) => { const bo = code * 1024 + SY[y] + SX[x], i = bo >> 3; g[i] = (bo & 7) === 0 ? (g[i] & 0x0f) | (n << 4) : (g[i] & 0xf0) | n; };
  for (let code = 0x80; code < 0x1f0; code++) {
    let n = 0, sx = 0, sy = 0, sxx = 0, syy = 0;
    for (let y = 0; y < 16; y++) for (let x = 0; x < 16; x++) { const v = rd(code, x, y); if (v >= 10 && v <= 12) { n++; sx += x; sy += y; sxx += x * x; syy += y * y; } }
    const c = n ? { x: Math.round(sx / n), y: Math.round(sy / n) } : { x: 8, y: 8 };
    const side = n > 0 && (syy / n - (sy / n) ** 2) > 1.3 * (sxx / n - (sx / n) ** 2);
    for (let y = 0; y < 16; y++) for (let x = 0; x < 16; x++) {
      const v = rd(code, x, y); let m;
      if (v >= 10 && v <= 12) {
        let cls = 0; st.forEach((s, i) => { cls |= patBit(s, x, y, c, side) << i; });
        m = SHIRT_IDX[mode][cls][v === 10 ? 0 : 1];
      } else if (mode === 1) m = v === 15 ? 14 : v;
      else m = { 1: 3, 5: 6, 8: 9, 14: 13, 15: 13 }[v] ?? v;
      if (m !== v) wr(code, x, y, m);
    }
  }
}
// ---- team photo palettes (6 x 16 colours)
function convertPicPals(d, p, ours) {
  for (const pal of ours ? [1, 2, 3, 4] : [0, 1, 3, 4]) {
    const o5 = get(d, p + ent(pal, 5), 2), o7 = get(d, p + ent(pal, 7), 2);
    put(d, p + ent(pal, 4), o5.concat(o7, o5, o7));
  }
}
function stripeTiles(g) {
  for (const code of PHOTO_TILES) for (let y = 0; y < 8; y++) for (let x = 0; x < 16; x++) {
    const bo = code * 512 + y * 32 + SX[x], i = bo >> 3, hi = (bo & 7) === 0;
    const v = hi ? g[i] >> 4 : g[i] & 15;
    if (v >= 4 && v <= 7) {
      const n = (v < 6 ? 4 : 5) + (((x >> 1) & 1) === 0 ? 0 : 2);
      g[i] = hi ? (g[i] & 0x0f) | (n << 4) : (g[i] & 0xf0) | n;
    }
  }
}
function setPicKit(d, p, k, ours, trim) {
  if (k.shorts) {
    const sh3 = shades(k.shorts, F3);
    if (trim) {
      const one = get(d, p + ent(0, 12), 2);
      for (const [pal, idx] of [[0, 12], [3, 12], [1, 1], [4, 1]])
        if (eq(get(d, p + ent(pal, idx), 2), one)) put(d, p + ent(pal, idx), sh3.slice(2, 4));
    }
    const trip = get(d, p + ent(1, 13), 6), dark = get(d, p + ent(1, 8), 2);
    put(d, p + ent(1, 13), sh3);
    if (trim) put(d, p + ent(1, 8), isBlack(k.shorts) ? [0, 0] : sc(k.shorts, 0.47));
    if (ours) {   // our photo: shorts also use pal4 13-15 and the shadow pal1[8]
      put(d, p + ent(4, 13), sh3);
      put(d, p + ent(1, 8), isBlack(k.shorts) ? [0, 0] : sc(k.shorts, 0.47));
    }
    if (!ours && eq(get(d, p + ent(4, 13), 6), trip)) {
      put(d, p + ent(4, 13), sh3);
      if (trim && eq(get(d, p + ent(4, 8), 2), dark)) put(d, p + ent(4, 8), get(d, p + ent(1, 8), 2));
    }
  }
  if (k.shirt) {
    const a = k.shirt.a, b = styleOf(k.shirt) === 'v' ? k.shirt.b : a;   // photo tiles only have vertical stripes
    const v = shades(a, [0.7, 1.0]).concat(shades(b, [0.75, 1.0]));
    for (const pal of ours ? [1, 2] : [0, 1]) put(d, p + ent(pal, 4), v);
  }
  if (k.socks) {
    const s3 = shades(k.socks, F3);
    if (ours) { for (const pal of [0, 5]) put(d, p + ent(pal, 13), s3); }
    else {
      const same5 = eq(get(d, p + ent(5, 13), 6), get(d, p + ent(2, 13), 6));
      put(d, p + ent(2, 13), s3);
      if (same5) put(d, p + ent(5, 13), s3);
    }
  }
  if (k.skin) for (let pal = 0; pal < 6; pal++) {
    put(d, p + ent(pal, 9), sc(k.skin, 0.55)); put(d, p + ent(pal, 10), sc(k.skin, 0.85)); put(d, p + ent(pal, 11), sc(k.skin, 1.0));
  }
  if (k.hair) for (const pal of ours ? [2, 3] : [0, 3]) put(d, p + ent(pal, 13), shades(k.hair, [0.6, 0.8, 1.0]));
}
// goalkeeper in the team photo: shirt = pals 3,4 entries 4-7, shorts = pal4 13-15
function setPicGk(d, p, g) {
  if (!g) return;
  if (g.shirt) { const v = shades(g.shirt, [0.7, 1.0]); for (const pal of [3, 4]) put(d, p + ent(pal, 4), v.concat(v)); }
  if (g.shorts) put(d, p + ent(4, 13), shades(g.shorts, F3));
}
// ---- victory screen picture (fg pals 9-13 at main 0x0c33, used only there): P1 kit + goalkeeper
// shirts pal 9,10 idx 4-7; GK shirt pal 11,12 idx 4-7; shorts redrawn (VCHARS) to pal10 idx 1,2 and GK pal12 idx 9,1
const VCHARS = JSON.parse('%VCHARS%'), VSHIRT = JSON.parse('%VSHIRT%');   // VSHIRT: [code, col, row] of shirt chars
const VIC_PAL = 0x0c33, F4 = [0.67, 0.73, 0.87, 1.0], WHITE = [15, 15, 15];
function setVictoryKit(main, gfx, k) {
  for (const [code, sum, x] of VCHARS) {   // x = XOR with the original char (no ROM data stored here)
    const at = code * 32, d = hex(x);
    if (get(gfx, at, 32).reduce((a, v) => a + v, 0) !== sum) throw new Error('twc-12 inesperada');
    for (let i = 0; i < 32; i++) gfx[at + i] ^= d[i];
  }
  const at = (pal, idx) => VIC_PAL + ent(pal, idx), g = k.gk || {};
  const st = styleOf(k.shirt);
  if (k.shirt && (st === 'v' || st === 'h')) {   // redraw shirt pixels: 4/5 = colour a dark/light, 6/7 = colour b
    for (const [code, col, row] of VSHIRT) for (let y = 0; y < 8; y++) for (let x = 0; x < 8; x++) {
      const bo = code * 256 + y * 32 + XO[x], i = bo >> 3, hi = (bo & 7) === 0, v = hi ? gfx[i] >> 4 : gfx[i] & 15;
      if (v < 4 || v > 7) continue;
      const bit = ((st === 'v' ? col * 8 + x : row * 8 + y) >> 1) & 1, n = (v < 6 ? 4 : 5) + (bit ? 2 : 0);
      gfx[i] = hi ? (gfx[i] & 0x0f) | (n << 4) : (gfx[i] & 0xf0) | n;
    }
    const v = shades(k.shirt.a, [0.7, 1.0]).concat(shades(k.shirt.b, [0.75, 1.0]));
    for (const pal of [9, 10]) put(main, at(pal, 4), v);
  } else if (k.shirt) for (const pal of [9, 10]) put(main, at(pal, 4), shades(k.shirt.a, F4));
  if (g.shirt) for (const pal of [11, 12]) put(main, at(pal, 4), shades(g.shirt, F4));
  const sh = shades(k.shorts || WHITE, [0.73, 1.0]), gs = shades(g.shorts || k.shorts || WHITE, [0.73, 1.0]);
  put(main, at(10, 1), sh);                                     // idx 1,2 = dark, light
  put(main, at(12, 9), gs.slice(0, 2)); put(main, at(12, 1), gs.slice(2, 4));
  if (k.skin) for (let pal = 9; pal <= 13; pal++) {
    if (pal !== 10 && pal !== 12) put(main, at(pal, 9), sc(k.skin, 0.55));
    put(main, at(pal, 10), sc(k.skin, 0.85)); put(main, at(pal, 11), sc(k.skin, 1.0));
  }
  if (k.hair) for (const pal of [9, 11]) put(main, at(pal, 13), shades(k.hair, [0.6, 0.8, 1.0]));
}
// ---- scoreboard name glyphs (rotated 7x6 letters, 4 chars of 8x8)
function drawLabel(g, chars, name) {
  const img = []; for (let r = 0; r < 8; r++) img.push(new Array(32).fill(1));
  [...name].forEach((ch, k) => (FONT[ch] || []).forEach((line, r) => [...line].forEach((p, cx) => { if (p === '#') img[1 + r][4 + 8 * k + cx] = 15; })));
  for (let r = 0; r < 8; r++) for (let j = 0; j < 32; j++) {
    const c = chars[j >> 3], x = 7 - r, y = j & 7, bo = c * 256 + y * 32 + XO[x], i = bo >> 3, v = img[r][j];
    g[i] = (bo & 7) === 0 ? (g[i] & 0x0f) | (v << 4) : (g[i] & 0xf0) | v;
  }
}
function patch(d, at, old, neu) {
  if (!eq(get(d, at, old.length), old)) throw new Error('ROM inesperada en ' + at.toString(16));
  put(d, at, neu);
}
const ascii = s => [...s].map(c => c.charCodeAt(0));
function cleanName(n) { return (String(n || '').toUpperCase().replace(/[^A-Z ]/g, ' ') + '   ').slice(0, 3); }

function check(files) {
  const bad = [];
  for (const [n, crc] of Object.entries(ROMS)) {
    if (!files[n]) bad.push(n + ' (falta)');
    else if (crc32(files[n]) !== crc) bad.push(n + ' (no es el original)');
  }
  return bad;
}

// ---- ball and pitch weather ---------------------------------------------
const rgb3 = s => [...s].map(ch => parseInt(ch, 16));
const W_MUD = ['632', '743', '854', '965', 'a76'].map(rgb3);
const W_SPOT = ['abb', 'cdd', 'dee', 'eff', 'fff'].map(rgb3);
const W_HEAVY = ['bbc', 'dde', 'eef', 'eef', 'fff'].map(rgb3);
const W_LINES = ['8ad', '47e', '8ad'].map(rgb3);           // pal0 6-8 under heavy snow
const W_RADAR = ['667', '99a'].map(rgb3);                  // shadow / radar under heavy snow
const W_WATER = ['69b', '7ac', '8bd', '9ce', 'ade'].map(rgb3); // light blue puddles (pal 13)
const G_SHADE = [c => c.map(v => Math.min(15, Math.round(v * 1.08 + 1.6))), null, c => c.map(v => Math.round(v * 0.8)), c => c.map(v => Math.round(v * 0.62)),
  c => [Math.min(15, Math.round(c[0] * 0.6 + c[1] * 0.45)), Math.min(15, Math.round(c[1] * 0.95 + 0.5)), Math.min(15, c[2] + 1)]];   // dry: yellow green
function ballPal(ball) {
  const C = (ball && ball.main) || [15, 15, 15], P = (ball && ball.spots) || [0, 0, 0];
  const f = v => Math.max(0, Math.min(15, Math.round(v)));
  const o = [P, P.map((v, i) => f(v + (C[i] - v) * 0.4))];
  for (const k of [0.53, 0.67, 0.8, 0.93, 1.0]) o.push(C.map(v => f(v * k)));
  return o;                                                  // entries 1-7
}
function rng(seed) { let a = seed >>> 0; return () => { a = (a + 0x6d2b79f5) >>> 0; let t = a; t = Math.imul(t ^ (t >>> 15), t | 1); t ^= t + Math.imul(t ^ (t >>> 7), t | 61); return ((t ^ (t >>> 14)) >>> 0) / 4294967296; }; }
function pitchMap(sub) {                                     // [row][col] = {code, attr}
  const m = [];
  for (let w = 0; w < 128; w++) { const r = []; const mr = sub[0x1995 + w];
    for (let c = 0; c < 32; c++) r.push({ code: sub[0x1a15 + mr * 64 + c * 2], attr: sub[0x1a15 + mr * 64 + c * 2 + 1] });
    m.push(r); }
  return m;
}
// 32 x 128 bitmaps (4 bytes per row, bit 0 = left tile) of puddles / snow spots on grass tiles
const PATTERNS = [['rep', 'Repartidas'], ['areas', 'En las áreas'], ['centro', 'Centro del campo'], ['bandas', 'Por las bandas'], ['areacentro', 'Áreas y centro']];
const AMOUNTS = ['Muy pocas', 'Pocas', 'Normal', 'Muchas', 'Muchísimas'];
function weatherBitmap(sub, kind, pattern, amount, seed) {
  const map = pitchMap(sub), R = rng(seed), bm = new Uint8Array(512);
  const rows = []; for (let w = 0; w < 128; w++) if (map[w].filter(t => (t.attr & 15) === 0).length >= 24) rows.push(w);
  const top = rows[0], bot = rows[rows.length - 1], mid = (top + bot) / 2, mud = kind === 'mud';
  const am = Math.max(1, Math.min(5, amount | 0 || 3)) - 1;
  const n = (mud ? [3, 5, 8, 12, 17] : [8, 14, 22, 32, 45])[am];
  const rad = () => mud ? 1.0 + R() * 1.2 : 0.7 + R() * 0.9;
  const gx = (c, s) => c + (R() + R() + R() - 1.5) * s;          // roughly normal around c
  const at = {
    rep: () => [2 + R() * 28, top + 4 + R() * (bot - top - 8)],
    areas: () => { const up = R() < 0.5; return [gx(16, 9), up ? top + 3 + R() * 14 : bot - 3 - R() * 14]; },
    centro: () => [gx(16, 11), gx(mid, 22)],
    bandas: () => [R() < 0.5 ? 1 + R() * 7 : 24 + R() * 7, top + 4 + R() * (bot - top - 8)],
  };
  at.areacentro = () => (R() < 0.6 ? at.areas : at.centro)();
  const pick = at[pattern] || at.rep, parts = [];
  for (let i = 0; i < n; i++) { const [x, y] = pick(), r = rad(); parts.push([x, y, r, i]);
    const k = 1 + Math.floor(R() * 2);
    for (let j = 0; j < k; j++) parts.push([x + (R() - 0.5) * r * 1.6, y + (R() - 0.5) * r * 3, r * (0.5 + R() * 0.4), i]); }
  for (let w = top + 2; w <= bot - 2; w++) for (let c = 1; c < 31; c++) {
    if ((map[w][c].attr & 15) !== 0) continue;
    const hit = parts.some(([x, y, r]) => { const dx = (c + 0.5 - x) / r, dy = (w + 0.5 - y) / (2 * r); return dx * dx + dy * dy < 1; });
    if (hit) bm[w * 4 + (c >> 3)] |= 1 << (c & 7);
  }
  bm.parts = parts;
  return bm;
}
const SLIP_LEVELS = { 0: 0, 1: 40, 2: 24, 3: 12 };                     // off, few, normal, many -> frames on a spot before falling
const GRASS_MASK = [1, 0, 1, 3, 2];                                         // short: push v/256 a frame; long brake v/256, very long v/256+v/128 (about +10 %, -10 %, -20 % distance); dry v/128 push
const PL_LEVELS = { 0: 0, 10: 77, 20: 146, 30: 220, 35: 255 };          // % slower dribbling -> chance of a halved push
const BALL_LEVELS = { 0: 0, 10: 1, 25: 3, 50: 6, 75: 12, 90: 19 };     // % speed lost in half a second -> brake mask
const FX_DEFAULT = { mud: { pl: 20, ball: 75, lose: true }, snow: { pl: 35, ball: 10 }, water: { pl: 20, ball: 75, lose: true }, slip: 0 };
function fxOf(cfg) { const f = cfg.fx || {}; return { mud: Object.assign({}, FX_DEFAULT.mud, f.mud), snow: Object.assign({}, FX_DEFAULT.snow, f.snow), water: Object.assign({}, FX_DEFAULT.water, f.water), slip: f.slip | 0 }; }
function weatherRecords(main) {
  const rec = new Uint8Array(256), pal = (p, i) => get(main, GRASS_PAL + p * 32 + i * 2, 2);
  const pal0 = []; for (let i = 0; i < 16; i++) pal0.push(pal(0, i));
  for (let w = 0; w < 4; w++) {
    const r = [];
    for (let i = 1; i <= 8; i++) r.push(...(w === 3 ? (i <= 5 ? word(...W_HEAVY[i - 1]) : word(...W_LINES[i - 6])) : pal0[i]));
    for (let i = 1; i <= 5; i++) r.push(...(w === 3 ? word(...W_HEAVY[i - 1]) : pal(11, i)));
    for (let i = 0; i < 16; i++) r.push(...(w === 0 || w === 3 ? [0, 0] : (i >= 1 && i <= 5 ? word(...(w === 1 ? W_MUD : W_SPOT)[i - 1]) : pal0[i])));
    if (w === 3) r.push(...word(...W_RADAR[0]), ...word(...W_RADAR[1])); else r.push(0x00, 0x70, 0x07, 0xa7);
    rec.set(r, w * 64);
  }
  return rec;
}
// weather 4 record (= mud) + palette 13 (water) + grass shades (pal0 1-5, pal11 1-5 for short, long, very long)
function extraRecords(main) {
  const pal = (p, i) => get(main, GRASS_PAL + p * 32 + i * 2, 2), rgbOf = b => [b[1] & 15, b[1] >> 4, b[0] & 15];
  const rec4 = weatherRecords(main).slice(64, 128), p13 = [];
  for (let i = 0; i < 16; i++) p13.push(...(i >= 1 && i <= 5 ? word(...W_WATER[i - 1]) : pal(0, i)));
  const gs = [];
  for (const g of [0, 2, 3, 4]) for (const p of [0, 11]) for (let i = 1; i <= 5; i++) gs.push(...word(...G_SHADE[g](rgbOf(pal(p, i)))));
  return { rec4, p13, gs };
}
// water or mud for each block of 4 x 4 tiles: the colour of the nearest puddle (about 40 % are water)
function blueTable(parts, seed) {
  const R = rng(seed), blue = parts.map(() => R() < 0.4), t = new Uint8Array(32);
  for (let by = 0; by < 32; by++) for (let bx = 0; bx < 8; bx++) {
    const cx = bx * 4 + 2, cy = by * 4 + 2; let best = -1, bd = 1e9;
    parts.forEach(([x, y, r, m], i) => { const d = (x - cx) ** 2 + ((y - cy) / 2) ** 2; if (d < bd) { bd = d; best = m; } });
    if (best >= 0 && blue[best]) t[by] |= 1 << bx;
  }
  return t;
}
function setWeather(main, sub, cfg) {
  put(main, BALL_PAL + 2, ballPal(cfg.ball).flatMap(c => word(...c)));
  // each match slot's own ball (cfg.balls[i], null = the general one), loaded by the weather code
  const balls = slots(cfg.balls, null), bt = [];
  for (let i = 0; i < SLOTS; i++) bt.push(...ballPal(balls[i] || cfg.ball).flatMap(c => word(...c)));
  for (let i = 0; i < bt.length; i++) if (sub[BALLT + i] !== 0xff) throw new Error('twc-4 inesperada (balón)');
  sub.set(bt, BALLT);
  const wc = WCODE.slice(), wcfg = slots(cfg.weather, 0).map(v => { v = v | 0; return v >= 0 && v <= 4 ? v : 0; }), pat = slots(cfg.wpat, 'rep'), amt = slots(cfg.wamt, 3);
  const grass = slots(cfg.grass, 1).map(g => { g = g | 0; return g >= 0 && g <= 4 ? g : 1; });
  const free = (at, n) => { for (let i = 0; i < n; i++) if (sub[at + i] !== 0xff) throw new Error('twc-4 inesperada'); };
  free(WCODE_AT, wc.length); free(W_STUB, 3); free(PREC4, 0xa0); free(BLUET, SLOTS * 32);
  sub.set(wc, WCODE_AT); sub.set([0xc3, WCODE_AT & 255, WCODE_AT >> 8], W_STUB);
  const fx = fxOf(cfg), lv = (t, v) => t[v] !== undefined ? t[v] : 0;
  sub.set([lv(PL_LEVELS, fx.mud.pl), lv(BALL_LEVELS, fx.mud.ball), fx.mud.lose ? 1 : 0, lv(PL_LEVELS, fx.snow.pl), lv(BALL_LEVELS, fx.snow.ball),
    lv(PL_LEVELS, fx.water.pl), lv(BALL_LEVELS, fx.water.ball), fx.water.lose ? 1 : 0, lv(SLIP_LEVELS, fx.slip)].concat(GRASS_MASK), PARAMS);
  const ms = matchesOf(cfg);
  sub.set([ms.n].concat(ms.seq), NM_AT); sub.set(wcfg.map((w, i) => w | (grass[i] << 4)), WCFG_AT);
  for (let r = 0; r < SLOTS; r++) {
    const w = wcfg[r], bm = w === 1 || w === 2 || w === 4
      ? weatherBitmap(sub, w === 2 ? 'snow' : 'mud', pat[r] || 'rep', amt[r] || 3, 1000 + r * 97 + w * 13)
      : new Uint8Array(512);
    sub.set(bm, BMS + r * 512);
    sub.set(w === 4 ? blueTable(bm.parts, 7000 + r * 31) : new Uint8Array(32), BLUET + r * 32);
  }
  sub.set(weatherRecords(main), PRECS);
  const ex = extraRecords(main);
  sub.set(ex.rec4, PREC4); sub.set(ex.p13, PAL13R); sub.set(ex.gs, GSHADE);
  patch(sub, 0x1529, [0x01, 0x40, 0x00, 0xed, 0xb0, 0xc9], [0xc3, (WCODE_AT + 3) & 255, (WCODE_AT + 3) >> 8, 0, 0, 0]);
  patch(sub, 0x18e9, [0xb0, 0x32, 0x51, 0xc0], [0xcd, (WCODE_AT + 6) & 255, (WCODE_AT + 6) >> 8, 0]);
  patch(main, 0x6129, [0xcd, 0xc4, 0xa9], [0xcd, DSLOW & 255, DSLOW >> 8]);
  // the match counter moves to shared RAM; opponent and round number come from the sub CPU
  const rd = (a, v) => patch(main, a, [0x3a, 0xc0, 0xc0], [0x3a, v & 255, v >> 8]);
  [0x0bf9, 0x1c3e, 0xb30f].forEach(a => rd(a, TEAM_RAM));
  [0x1c5a, 0x2f77, 0x307c, 0x31fc, 0xbadd].forEach(a => rd(a, CAPB_RAM));
  patch(main, 0x305c, [0x32, 0xc0, 0xc0], [0x32, KCNT_RAM & 255, KCNT_RAM >> 8]);
  patch(main, 0x323b, [0x21, 0xc0, 0xc0], [0x21, KCNT_RAM & 255, KCNT_RAM >> 8]);
}
// preview of the whole pitch (512 x 1024) with a weather applied
function renderPitch(rom, round, step) {
  const main = rom['twc-1.bin'], sub = rom['twc-4.bin'];
  const til = new Uint8Array(0x10000); til.set(rom['twc-11.bin'], 0); til.set(rom['twc-9.bin'], 0x8000);
  const wb = sub[WCFG_AT + (round | 0)], w = wb & 7, g = (wb >> 4) & 7, map = pitchMap(sub);
  const rec = w === 4 ? sub.slice(PREC4, PREC4 + 64) : sub.slice(PRECS + w * 64, PRECS + w * 64 + 64);
  const pals = []; for (let p = 0; p < 16; p++) pals.push(palRGB(main, GRASS_PAL + p * 32));
  const ent = (b, o) => [b[o + 1] & 15, b[o + 1] >> 4, b[o] & 15].map(v => v * 17);
  for (let i = 0; i < 8; i++) pals[0][i + 1] = ent(rec, i * 2);
  for (let i = 0; i < 5; i++) pals[11][i + 1] = ent(rec, 16 + i * 2);
  for (let i = 0; i < 16; i++) pals[14][i] = ent(rec, 26 + i * 2);
  if (w === 4) for (let i = 0; i < 16; i++) pals[13][i] = ent(sub, PAL13R + i * 2);
  if (w !== 3 && g !== 1) { const gi = g === 0 ? 0 : g - 1; for (let i = 0; i < 5; i++) { pals[0][i + 1] = ent(sub, GSHADE + gi * 20 + i * 2); pals[11][i + 1] = ent(sub, GSHADE + gi * 20 + 10 + i * 2); } }
  const bm = w === 1 || w === 2 || w === 4 ? sub.slice(BMS + round * 512, BMS + round * 512 + 512) : new Uint8Array(512);
  const s = step || 1, W = 512 / s, H = 1024 / s, px = new Uint8ClampedArray(W * H * 4);
  for (let r = 0; r < 128; r++) for (let c = 0; c < 32; c++) {
    const t = map[r][c]; let col = t.attr & 15; if (col === 0 && (bm[r * 4 + (c >> 3)] >> (c & 7)) & 1) col = w === 4 && (sub[BLUET + round * 32 + ((r >> 2) & 31)] >> (c >> 2)) & 1 ? 13 : 14;
    const code = t.code | ((t.attr & 0x30) << 4), fx = t.attr & 0x40, fy = t.attr & 0x80;
    for (let y = 0; y < 8; y += s) for (let x = 0; x < 16; x += s) {
      const bo = code * 512 + y * 32 + SX[x], b = til[bo >> 3], v = (bo & 7) === 0 ? b >> 4 : b & 15;
      const X = (c * 16 + (fx ? 15 - x : x)) / s | 0, Y = (r * 8 + (fy ? 7 - y : y)) / s | 0, o = (Y * W + X) * 4;
      px.set(pals[col][v], o); px[o + 3] = 255;
    }
  }
  return { w: W, h: H, px };
}
function renderBall(rom, codes) {
  const spr = new Uint8Array(0x10000); spr.set(rom['twc-8.bin'], 0); spr.set(rom['twc-7.bin'], 0x8000);
  const pal = palRGB(rom['twc-1.bin'], BALL_PAL), w = 16 * codes.length, px = new Uint8ClampedArray(w * 16 * 4);
  codes.forEach((code, k) => { for (let y = 0; y < 16; y++) for (let x = 0; x < 16; x++) {
    const bo = code * 1024 + SY[y] + SX[x], b = spr[bo >> 3], v = (bo & 7) === 0 ? b >> 4 : b & 15;
    if (!v) continue; const o = (y * w + k * 16 + x) * 4; px.set(pal[v], o); px[o + 3] = 255; } });
  return { w, h: 16, px };
}

// ---- lob (pase bombeado): vertical speed V = A - r*S, r = frames left (14 = shortest hold, 1 = longest).
// The game's own value is 108; the ball's time in the air, and so the distance, grows with V.
const LOBV = 0xc5f0;   // main RAM never used by the game (only cleared at boot)
const LOB_BASE = 108, LOB_STEPS = [-50, -40, -30, -20, -10, 0, 10, 20, 30, 40, 50];
function lobParams(lob) {
  if (lob === 'var') {                       // -40% (short hold) .. +40% (long hold)
    const lo = LOB_BASE * 0.6, hi = LOB_BASE * 1.4, s = Math.round((hi - lo) / 13);
    return [Math.round(hi) + s, s];
  }
  const p = LOB_STEPS.includes(+lob) ? +lob : 0;
  return [Math.round(LOB_BASE * (1 + p / 100)), 0];
}
function build(files, cfg) {
  const cat = (...ns) => { const t = ns.reduce((a, n) => a + files[n].length, 0), o = new Uint8Array(t); let p = 0; for (const n of ns) { o.set(files[n], p); p += files[n].length; } return o; };
  const main = cat('twc-1.bin', 'twc-2.bin', 'twc-3.bin'), sub = cat('twc-4.bin'), gfx = cat('twc-12.bin');
  const spr = cat('twc-8.bin', 'twc-7.bin'), til = cat('twc-11.bin', 'twc-9.bin');
  const styles = usedStyles(cfg), mode = styles.length === 2 ? 2 : 1;
  stripeSprites(spr, styles);
  for (const b of [0x0df3, 0x0e13, 0x0e33, 0x0e53].concat(OPP_PAL, OPP_PAL.map(p => p + 0x20))) convertSpritePal(main, b, mode);
  stripeTiles(til);
  convertPicPals(main, OUR_PIC, true);
  for (const p of OPP_PIC) convertPicPals(main, p, false);

  const p1 = cfg.p1, p2 = cfg.p2, n1 = cleanName(p1.name), n2 = cleanName(p2.name);
  // goalkeepers: own shirt/shorts/socks (plain), skin and hair of the team
  const gkKit = k => { const g = k.gk || {}; return { shirt: g.shirt ? { a: g.shirt, b: null } : null, shorts: g.shorts || k.shorts, socks: g.socks || k.socks, skin: k.skin, hair: k.hair }; };
  setSpriteKit(main, 0x0df3, p1, styles, mode); setSpriteKit(main, 0x0e33, gkKit(p1), styles, mode);
  setPicKit(main, OUR_PIC, p1, true, false); setPicGk(main, OUR_PIC, p1.gk);
  setVictoryKit(main, gfx, p1);
  setSpriteKit(main, 0x0e13, p2, styles, mode); setSpriteKit(main, 0x0e53, gkKit(p2), styles, mode);
  cfg.opp.forEach((k, i) => {
    setSpriteKit(main, OPP_PAL[i], k, styles, mode); setSpriteKit(main, OPP_PAL[i] + 0x20, gkKit(k), styles, mode);
    setPicKit(main, OPP_PIC[i], k, false, i !== 2 && i !== 5); setPicGk(main, OPP_PIC[i], k.gk);
  });

  patch(main, 0x1cca, [2].concat(ascii('(RED)')), [p1.label].concat(ascii('(' + n1 + ')')));
  patch(main, 0x25e6, [2].concat(ascii('RED')), [p1.label].concat(ascii(n1)));
  const fin = cfg.opp[matchesOf(cfg).seq[matchesOf(cfg).n - 1]];
  patch(main, 0x25ed, [1].concat(ascii('COM')), [fin.label].concat(ascii(cleanName(fin.name))));
  patch(main, 0x19dd, [1].concat(P2_CHARS), [p2.label].concat(P2_CHARS));
  patch(main, 0x19ed, [2].concat(P1_CHARS), [p1.label].concat(P1_CHARS));

  drawLabel(gfx, P1_CHARS, n1); drawLabel(gfx, P2_CHARS, n2);
  const code = CODE.slice();
  cfg.opp.forEach((k, i) => {
    const n = cleanName(k.name);
    drawLabel(gfx, OPP_CHARS[i], n);
    code.set([k.label].concat(ascii(n)), OTAB_OFF + 4 * i);
  });
  if (cfg.spin) code[SPRATE_OFF] = cfg.spin;
  if (cfg.coop) code.set([SPINF_RAM & 255, SPINF_RAM >> 8], SPOWN_OFF);
  for (let i = 0; i < code.length; i++) if (sub[CODE_AT + i] !== 0xff) throw new Error('twc-4 inesperada');
  sub.set(code, CODE_AT);
  patch(sub, 0x0041, [0x21, 0x01, 0xc0], [0xcd, 0x00, 0x51]);
  patch(main, 0x1936, [0x21, 0xdb, 0x19], [0xc3, 0x43, 0xce]);
  patch(main, 0x1c54, [0x21, 0x75, 0x1c, 0xcd, 0x86, 0x09], [0xcd, 0x46, 0xce, 0, 0, 0]);
  if (cfg.passes !== false) {
    // 6543: call sample, then 13 bytes of lob code (kwait jumps to 6548 when the button is released):
    //   ld b,(ix+1b) [frames left, 14..1]; ld a,A; l: sub S; djnz l; ld (LOBV),a; ret
    // 66ec: lob vertical speed = LOBV instead of 1.5*mag+12 (108 for the normalised human kick)
    const [la, ls] = lobParams(cfg.lob);
    patch(main, 0x6543, Array.from(hex('fd5e00fd5601dd731edd721ffd7e02dd771d')),
      [0xcd, 0x40, 0xce, 0x18, 0x0d, 0xdd, 0x46, 0x1b, 0x3e, la, 0xd6, ls, 0x10, 0xfc, 0x32, LOBV & 255, LOBV >> 8, 0xc9]);
    patch(main, 0x66ec, [0x79, 0xcb, 0x3f, 0x81, 0xc6, 0x0c], [0x3a, LOBV & 255, LOBV >> 8, 0, 0, 0]);
    patch(main, 0x6558, Array.from(hex('dd361a02dd361b04')), Array.from(hex('dd361a02dd361b0e')));
    patch(main, 0x6561, Array.from(hex('dd351bc0')), Array.from(hex('cd49ce00')));
    if (+cfg.spass && SPASS_STEPS.includes(+cfg.spass)) {
      // longer ground pass: scaled copy of ball speed table 663f (16 entries, human index <= SHORTMAG=13)
      // in the unused ROM copy of bg palette 14 (main 10b3-10d2), used only by the human pass at 65d1/65e3
      const k = Math.sqrt(1 + cfg.spass / 100), tb = []; // constant rolling friction: distance ~ speed^2
      for (let i = 0; i < 16; i++) { const v = Math.round((0xc0 + 0x30 * i) * k); tb.push(v & 255, v >> 8); }
      for (let i = 0; i < 32; i++) if (main[SPASS_TAB + i] !== 0) throw new Error('twc-1 inesperada (pase corto)');
      put(main, SPASS_TAB, tb);
      patch(main, 0x65d5, [0x3f, 0x66], [SPASS_TAB & 255, SPASS_TAB >> 8]);
      patch(main, 0x65e7, [0x3f, 0x66], [SPASS_TAB & 255, SPASS_TAB >> 8]);
    }
  }
  if (cfg.tackle) patch(main, 0x61ba, [0xfd, 0x2a, 0x20, 0xc2], [0xcd, 0xd9, 0xcd, 0x00]);
  if (cfg.spin) patch(main, 0x519c, [0xdd, 0x21, 0x80, 0xcd], [0xcd, 0x4c, 0xce, 0x00]);
  setWeather(main, sub, cfg);
  setCoop(main, sub, cfg);
  setBrand(main, sub, til, cfg.brand);
  const out = Object.assign({}, files);
  out['twc-1.bin'] = main.slice(0, 0x4000); out['twc-2.bin'] = main.slice(0x4000, 0x8000); out['twc-3.bin'] = main.slice(0x8000);
  out['twc-4.bin'] = sub; out['twc-12.bin'] = gfx;
  out['twc-8.bin'] = spr.slice(0, 0x8000); out['twc-7.bin'] = spr.slice(0x8000);
  out['twc-11.bin'] = til.slice(0, 0x8000); out['twc-9.bin'] = til.slice(0x8000);
  return out;
}

// ---- original colours, read from the untouched ROM
function rgbAt(d, at) { return [d[at + 1] & 15, d[at + 1] >> 4, d[at] & 15]; }
function originalKits(files) {
  const m = files['twc-1.bin'];
  const kit = b => ({ shirt: { a: rgbAt(m, b + 24), b: null }, shorts: rgbAt(m, b + 18), socks: rgbAt(m, b + 12), skin: rgbAt(m, b + 6), hair: rgbAt(m, b + 30) });
  const gk = b => ({ shirt: rgbAt(m, b + 24), shorts: rgbAt(m, b + 18), socks: rgbAt(m, b + 12) });
  const o = { p1: kit(0x0df3), p2: kit(0x0e13), opp: OPP_PAL.map(kit) };
  o.p1.gk = gk(0x0e33); o.p2.gk = gk(0x0e53); o.opp.forEach((k, i) => { k.gk = gk(OPP_PAL[i] + 0x20); });
  return o;
}

// ---- previews (RGBA pixel buffers) --------------------------------------
function palRGB(d, base) { const o = []; for (let i = 0; i < 16; i++) o.push(rgbAt(d, base + 2 * i).map(v => v * 17)); return o; }
function renderSprites(rom, team, codes, gk) {
  const main = new Uint8Array(0xc000); main.set(rom['twc-1.bin'], 0); main.set(rom['twc-2.bin'], 0x4000); main.set(rom['twc-3.bin'], 0x8000);
  const spr = new Uint8Array(0x10000); spr.set(rom['twc-8.bin'], 0); spr.set(rom['twc-7.bin'], 0x8000);
  const base = (team === 'p1' ? 0x0df3 : team === 'p2' ? 0x0e13 : OPP_PAL[team]) + (gk ? (typeof team === 'number' ? 0x20 : 0x40) : 0);
  const pal = palRGB(main, base), w = 16 * codes.length, px = new Uint8ClampedArray(w * 16 * 4);
  codes.forEach((code, k) => { for (let y = 0; y < 16; y++) for (let x = 0; x < 16; x++) {
    const bo = code * 1024 + SY[y] + SX[x], b = spr[bo >> 3], v = (bo & 7) === 0 ? b >> 4 : b & 15;
    if (!v) continue; const o = (y * w + k * 16 + x) * 4; px.set(pal[v], o); px[o + 3] = 255; } });
  return { w, h: 16, px };
}
function renderPhoto(rom, team) {
  const main = new Uint8Array(0xc000); main.set(rom['twc-1.bin'], 0); main.set(rom['twc-2.bin'], 0x4000); main.set(rom['twc-3.bin'], 0x8000);
  const til = new Uint8Array(0x10000); til.set(rom['twc-11.bin'], 0); til.set(rom['twc-9.bin'], 0x8000);
  const ours = team === 'p1', src = ours ? 0x1dfc : 0x1d20, pic = ours ? OUR_PIC : OPP_PIC[team];
  const w = 160, h = 88, px = new Uint8ClampedArray(w * h * 4);
  for (let r = 0; r < 11; r++) for (let c = 0; c < 10; c++) {
    const lo = main[src + r * 20 + c * 2], at = main[src + r * 20 + c * 2 + 1];
    const code = lo | ((at & 0x30) << 4), col = at & 15, fx = at & 0x40, fy = at & 0x80;
    const pal = palRGB(main, pic + (col % 6) * 32);
    for (let y = 0; y < 8; y++) for (let x = 0; x < 16; x++) {
      const bo = code * 512 + y * 32 + SX[x], b = til[bo >> 3], v = (bo & 7) === 0 ? b >> 4 : b & 15;
      const X = c * 16 + (fx ? 15 - x : x), Y = r * 8 + (fy ? 7 - y : y), o = (Y * w + X) * 4;
      px.set(pal[v], o); px[o + 3] = 255;
    }
  }
  return { w, h, px };
}
function renderLabel(rom, chars, palIdx) {
  const g = rom['twc-12.bin'], m = rom['twc-1.bin'], pal = palRGB(m, 0x0c33 + palIdx * 32);
  const px = new Uint8ClampedArray(8 * 32 * 4);
  chars.forEach((c, k) => { for (let y = 0; y < 8; y++) for (let x = 0; x < 8; x++) {
    const bo = c * 256 + y * 32 + XO[x], b = g[bo >> 3], v = (bo & 7) === 0 ? b >> 4 : b & 15, o = ((k * 8 + y) * 8 + x) * 4;
    px.set(pal[v], o); px[o + 3] = 255; } });
  return { w: 8, h: 32, px };
}

// ---- zip -----------------------------------------------------------------
async function inflateRaw(data) {
  const ds = new DecompressionStream('deflate-raw');
  const buf = await new Response(new Blob([data]).stream().pipeThrough(ds)).arrayBuffer();
  return new Uint8Array(buf);
}
async function readZip(buf) {
  const d = new Uint8Array(buf), v = new DataView(buf instanceof ArrayBuffer ? buf : d.buffer, d.byteOffset);
  let e = -1; for (let i = d.length - 22; i >= Math.max(0, d.length - 65557); i--) if (v.getUint32(i, true) === 0x06054b50) { e = i; break; }
  if (e < 0) throw new Error('No es un archivo zip válido');
  const n = v.getUint16(e + 10, true); let p = v.getUint32(e + 16, true); const out = {};
  for (let k = 0; k < n; k++) {
    const meth = v.getUint16(p + 10, true), csz = v.getUint32(p + 20, true), nl = v.getUint16(p + 28, true),
      xl = v.getUint16(p + 30, true), cl = v.getUint16(p + 32, true), lo = v.getUint32(p + 42, true);
    const name = new TextDecoder().decode(d.slice(p + 46, p + 46 + nl)).split('/').pop().toLowerCase();
    const ds = lo + 30 + v.getUint16(lo + 26, true) + v.getUint16(lo + 28, true), raw = d.slice(ds, ds + csz);
    if (name) out[name] = meth === 0 ? raw : meth === 8 ? await inflateRaw(raw) : null;
    p += 46 + nl + xl + cl;
  }
  return out;
}
function writeZip(files) {
  const names = Object.keys(files).sort(), parts = [], cen = []; let off = 0;
  for (const n of names) {
    const d = files[n], nb = new TextEncoder().encode(n), c = crc32(d), h = new Uint8Array(30 + nb.length), w = new DataView(h.buffer);
    w.setUint32(0, 0x04034b50, true); w.setUint16(4, 10, true); w.setUint16(12, 0x5021, true); w.setUint16(14, 0x5b7e, true);
    w.setUint32(14, c, true); w.setUint16(10, 0, true); w.setUint16(12, 0x5b7e, true);
    w.setUint32(18, d.length, true); w.setUint32(22, d.length, true); w.setUint16(26, nb.length, true); h.set(nb, 30);
    const ch = new Uint8Array(46 + nb.length), cw = new DataView(ch.buffer);
    cw.setUint32(0, 0x02014b50, true); cw.setUint16(4, 20, true); cw.setUint16(6, 10, true); cw.setUint16(14, 0x5b7e, true);
    cw.setUint32(16, c, true); cw.setUint32(20, d.length, true); cw.setUint32(24, d.length, true); cw.setUint16(28, nb.length, true); cw.setUint32(42, off, true); ch.set(nb, 46);
    parts.push(h, d); cen.push(ch); off += h.length + d.length;
  }
  const cs = cen.reduce((a, c) => a + c.length, 0), end = new Uint8Array(22), ew = new DataView(end.buffer);
  ew.setUint32(0, 0x06054b50, true); ew.setUint16(8, names.length, true); ew.setUint16(10, names.length, true); ew.setUint32(12, cs, true); ew.setUint32(16, off, true);
  const all = parts.concat(cen, [end]), t = all.reduce((a, c) => a + c.length, 0), o = new Uint8Array(t); let q = 0;
  for (const a of all) { o.set(a, q); q += a.length; }
  return o;
}

G.TehkanCore = { BRAND_LIST, usedStyles, check, build, originalKits, renderSprites, renderPhoto, renderLabel, renderPitch, renderBall, WEATHERS, GRASSES, PATTERNS, AMOUNTS, PL_LEVELS, BALL_LEVELS, FX_DEFAULT, MAXM, matchesOf, slots, readZip, writeZip, crc32, cleanName, P1_CHARS, P2_CHARS, OPP_CHARS, FONT };
})(typeof window !== 'undefined' ? window : globalThis);
