/* rifdent — F · impossible material, running live in the browser.
   A WebGL2 port of shaders/material.frag (+ the shared bits of common.glsl and
   post.frag). The drive signals that drive.py derives from a track are
   synthesised here: slow internal oscillators when idle, and a small live
   analysis (rms, low band, flux, centroid, events) when "listen" is on.
   Rules kept from DIRECTION.md: motion runs on an internal clock, events act
   locally, growth/damage are ratchets that never decrease, the accent is gated. */
(function () {
  const canvas = document.querySelector("canvas[data-visual]");
  if (!canvas) return;
  const gl = canvas.getContext("webgl2", { antialias: false, alpha: false, preserveDrawingBuffer: false });
  const hero = canvas.parentElement;
  const listenBtn = hero.querySelector("[data-listen]");
  if (!gl) { if (listenBtn) listenBtn.hidden = true; return; }

  const reduced = matchMedia("(prefers-reduced-motion: reduce)").matches;
  // with no usable graphics chip (blocked drivers, acceleration turned off) the browser runs
  // webgl on the cpu: swiftshader, llvmpipe, microsoft basic render driver. live raymarching
  // is unusable there and drags the whole page down, so those machines get one still frame.
  const software = (() => {
    const ext = gl.getExtension("WEBGL_debug_renderer_info");
    const r = String(gl.getParameter(ext ? ext.UNMASKED_RENDERER_WEBGL : gl.RENDERER) || "");
    return /swiftshader|llvmpipe|softpipe|basic render|software/i.test(r);
  })();
  let isStill = reduced || software;
  const css = (n) => getComputedStyle(document.documentElement).getPropertyValue(n).trim();
  const hex = (h) => { h = h.replace("#", ""); return [0, 2, 4].map((i) => parseInt(h.slice(i, i + 2), 16) / 255); };

  // ---------------------------------------------------------------- shader
  const VS = `#version 300 es
  in vec2 a; void main(){ gl_Position = vec4(a, 0.0, 1.0); }`;

  const FS = `#version 300 es
  precision highp float; precision highp int;
  uniform vec2 u_res; uniform float u_clock, u_frame;
  uniform float u_impact, u_pressure, u_coherence, u_brightness, u_noise;
  uniform float u_fatigue, u_growth, u_damage, u_presence, u_shock, u_extremity;
  uniform uint u_hseed;
  // events, precomputed per frame in js: xyz = direction, w = depth; u_es = sharpness
  uniform vec4 u_ed[12]; uniform float u_es[12]; uniform int u_nev;
  uniform vec3 u_ground, u_shadow, u_metal, u_bone, u_accent; uniform float u_accent_amount;
  uniform vec2 u_focus; uniform float u_zoom;
  uniform float u_steps, u_size, u_comb, u_fibre, u_beads, u_spine;
  uniform float u_grain, u_vignette;
  out vec4 frag;

  float sat(float x){ return clamp(x, 0.0, 1.0); }
  uint pcg(uint v){ uint s = v * 747796405u + 2891336453u; uint w = ((s >> ((s >> 28u) + 4u)) ^ s) * 277803737u; return (w >> 22u) ^ w; }
  float h21(vec2 p){ uvec2 q = uvec2(ivec2(floor(p)) + 32768); return float(pcg(q.x ^ pcg(q.y ^ u_hseed))) / 4294967295.0; }
  // lattice hash: one integer mix per corner (was four nested pcg calls), seed folded in once
  float h3(ivec3 c){
    uvec3 q = uvec3(c + 32768);
    uint x = (q.x * 73856093u) ^ (q.y * 19349663u) ^ (q.z * 83492791u) ^ u_hseed;
    x ^= x >> 16; x *= 0x7feb352du; x ^= x >> 15; x *= 0x846ca68bu; x ^= x >> 16;
    return float(x >> 8) * (1.0 / 16777215.0);
  }
  uniform vec3 u_hoff;
  // cheap float lattice hash (no sine) for the noise, which dominates the cost
  float hf(vec3 p){ p = fract(p * 0.1031 + u_hoff); p += dot(p, p.zyx + 31.32); return fract((p.x + p.y) * p.z); }
  float vnoise3(vec3 p){
    vec3 i = floor(p), f = fract(p); vec3 u = f * f * (3.0 - 2.0 * f);
    float a = mix(mix(hf(i), hf(i + vec3(1,0,0)), u.x), mix(hf(i + vec3(0,1,0)), hf(i + vec3(1,1,0)), u.x), u.y);
    float b = mix(mix(hf(i + vec3(0,0,1)), hf(i + vec3(1,0,1)), u.x), mix(hf(i + vec3(0,1,1)), hf(i + vec3(1,1,1)), u.x), u.y);
    return mix(a, b, u.z);
  }
  float fbm3(vec3 p, int oct){ float s = 0.0, a = 0.5; for (int i = 0; i < 5; i++){ if (i >= oct) break; s += a * vnoise3(p); p = p * 2.01 + 7.3; a *= 0.5; } return s; }
  mat2 rot(float a){ float c = cos(a), s = sin(a); return mat2(c, -s, s, c); }
  vec2 frame_p(vec2 uv){ float m = min(u_res.x, u_res.y); return ((uv - u_focus) * u_res / m) / max(u_zoom, 1e-3); }
  vec3 tone(float v){
    v = sat(v);
    vec3 c = mix(u_ground, u_shadow, smoothstep(0.0, 0.25, v));
    c = mix(c, u_metal, smoothstep(0.2, 0.65, v));
    return mix(c, u_bone, smoothstep(0.6, 1.0, v));
  }

  float smin(float a, float b, float k){ float h = sat(0.5 + 0.5 * (b - a) / k); return mix(b, a, h) - k * h * (1.0 - h); }

  float sdf(vec3 p, out float fib, out float bead){
    float t = u_clock * 0.05;
    vec3 q = p;
    q.xz *= rot(t * 0.6);
    q.xy *= rot(0.4 * sin(t * 0.4));
    float r = u_size * (0.82 + 0.18 * u_presence);
    float core = length(q * vec3(1.0, 1.15, 1.0)) - r;
    core += (fbm3(q * (1.6 + 1.5 * u_shock * u_extremity) + t, 3) - 0.5) * (0.35 + 0.5 * u_pressure * (1.0 + 1.5 * u_extremity) + 0.9 * u_impact * u_extremity);
    float ang = atan(q.z, q.x) + q.y * (1.5 + 2.0 * u_fatigue) + fbm3(q * 2.0 - t, 2) * 2.5;
    float ridge = 1.0 - abs(sin(ang * u_fibre * (0.8 + 0.4 * u_brightness) + q.y * 3.0));
    float incoh = sat(1.0 - u_coherence + u_noise * 0.5);
    fib = ridge;
    core -= u_comb * (0.35 + 0.65 * incoh) * pow(ridge, 5.0) * smoothstep(0.35, 0.0, abs(core));
    if (u_nev > 0){
      vec3 nq = q / max(length(q), 1e-4);
      for (int i = 0; i < 12; i++){
        if (i >= u_nev) break;
        core -= u_ed[i].w * exp(-(1.0 - dot(nq, u_ed[i].xyz)) * u_es[i]);
      }
    }
    // beads: only hashed close to the surface (most march steps are far from it)
    bead = 0.0;
    float near = smoothstep(0.12, 0.0, abs(core));
    if (near > 0.0){
      vec3 bq = q * u_beads;
      ivec3 c = ivec3(floor(bq));
      if (h3(c + 31) < 0.15 + 0.6 * u_growth + 0.5 * u_damage){
        vec3 f = fract(bq) - 0.5;
        vec3 j = vec3(h3(c), h3(c + 7), h3(c + 13)) - 0.5;
        float br = 0.14 + 0.14 * h3(c + 3);
        float bd = (length(f - j * 0.3) - br) / u_beads;
        float m = smin(core, bd + (1.0 - near) * 0.2, 0.03);
        bead = step(bd, core + 0.01) * near;
        core = m;
      }
    }
    return core * 0.55;
  }
  float map(vec3 p){ float a, b; return sdf(p, a, b); }

  vec3 env(vec3 r){
    float top = smoothstep(0.25, 0.9, r.y) * smoothstep(0.8, 0.2, abs(r.x));
    float side = smoothstep(0.55, 0.95, -r.x) * smoothstep(0.6, 0.0, abs(r.y)) * 0.5;
    float low = smoothstep(-0.3, -0.9, r.y) * 0.05;
    float amb = 0.10 + 0.08 * r.y;
    return vec3(top * 2.0 + side + low + amb);
  }

  void main(){
    vec2 v_uv = gl_FragCoord.xy / u_res;
    vec2 p2 = frame_p(v_uv);
    vec3 ro = vec3(0.0, 0.1, 3.4);
    vec3 rd = normalize(vec3(p2, -1.45));
    float R = u_size * 1.9;
    float b = dot(ro, rd), cc = dot(ro, ro) - R * R, disc = b * b - cc;
    vec3 col = u_ground;
    if (disc > 0.0){
      float t = max(-b - sqrt(disc), 0.0), tmax = -b + sqrt(disc);
      float hit = 0.0, fib = 0.0, bead = 0.0;
      int steps = int(u_steps);
      for (int i = 0; i < 160; i++){
        if (i >= steps) break;
        float d = sdf(ro + rd * t, fib, bead);
        if (d < 0.0006 * t){ hit = 1.0; break; }
        t += d;
        if (t > tmax) break;
      }
      if (hit > 0.5){
        vec3 pos = ro + rd * t;
        vec2 e = vec2(0.0012, -0.0012);
        vec3 n = normalize(e.xyy * map(pos + e.xyy) + e.yyx * map(pos + e.yyx) + e.yxy * map(pos + e.yxy) + e.xxx * map(pos + e.xxx));
        vec3 L = normalize(vec3(-0.5, 0.8, 0.45));
        float dif = sat(dot(n, L));
        float ao = 0.0;
        for (int k = 1; k <= 3; k++){ float h = 0.04 * float(k); ao += (h - map(pos + n * h)) / h; }
        ao = sat(1.0 - ao * 0.3);
        vec3 r = reflect(rd, n);
        float fres = 0.05 + 0.95 * pow(1.0 - sat(dot(n, -rd)), 4.0);
        float metal = sat(u_coherence * 1.2 - 0.1 + bead * 0.5);
        vec3 chrome = env(r) * mix(u_metal, u_bone, 0.5) * (0.5 + 0.5 * fres);
        vec3 boneM = tone(0.15 + 0.7 * dif * (0.7 + 0.3 * fib));
        vec3 c = mix(boneM, chrome * 1.3 + tone(0.1 + 0.5 * dif) * 0.35, metal) * ao;
        c += env(r) * 0.12 * (1.0 - metal) * ao;
        c = mix(c, u_accent * (0.4 + dif), u_accent_amount * 0.55 * smoothstep(0.75, 1.0, fib) * smoothstep(0.3, 0.9, u_damage) * (1.0 - metal));
        col = c;
      }
    }
    // post: shoulder, presence, optical vignette, clumped grain, dither
    col = max(col, 0.0) * 1.12;   // exposure
    col = col /(1.0 + 0.18 * col * col);
    col = mix(u_ground, col, u_presence);
    vec2 qv = v_uv - 0.5; qv.x *= u_res.x / u_res.y;
    col = mix(col, u_ground, u_vignette * smoothstep(0.35, 1.05, length(qv) * 1.15));
    float g = h21(gl_FragCoord.xy + u_frame * 113.0) - 0.5;
    float lum = dot(col, vec3(0.299, 0.587, 0.114));
    col += g * u_grain * 0.07 * (0.35 + 0.65 * (1.0 - abs(lum - 0.45) * 1.6));
    col += (h21(gl_FragCoord.xy * 1.37 + u_frame) - 0.5) / 255.0;
    frag = vec4(clamp(col, 0.0, 1.0), 1.0);
  }`;

  function compile(type, src) {
    const s = gl.createShader(type);
    gl.shaderSource(s, src); gl.compileShader(s);
    if (!gl.getShaderParameter(s, gl.COMPILE_STATUS)) throw new Error(gl.getShaderInfoLog(s));
    return s;
  }
  let prog;
  try {
    prog = gl.createProgram();
    gl.attachShader(prog, compile(gl.VERTEX_SHADER, VS));
    gl.attachShader(prog, compile(gl.FRAGMENT_SHADER, FS));
    gl.linkProgram(prog);
    if (!gl.getProgramParameter(prog, gl.LINK_STATUS)) throw new Error(gl.getProgramInfoLog(prog));
  } catch (err) {
    console.warn("rifdent visual:", err);
    if (listenBtn) listenBtn.hidden = true;
    return;
  }
  gl.useProgram(prog);
  const buf = gl.createBuffer();
  gl.bindBuffer(gl.ARRAY_BUFFER, buf);
  gl.bufferData(gl.ARRAY_BUFFER, new Float32Array([-1, -1, 3, -1, -1, 3]), gl.STATIC_DRAW);
  const aLoc = gl.getAttribLocation(prog, "a");
  gl.enableVertexAttribArray(aLoc);
  gl.vertexAttribPointer(aLoc, 2, gl.FLOAT, false, 0, 0);
  const U = {};
  const u = (name) => (U[name] ??= gl.getUniformLocation(prog, name));

  // ---------------------------------------------------------------- params
  // presets/material.toml, tuned slightly for realtime
  const P = { steps: 80, size: 0.7, comb: 0.035, fibre: 26, beads: 14, spine: 1.0, grain: 0.45, vignette: 0.35, extremity: 0.5 };
  const seed = Math.floor(Math.random() * 1000) + 1;
  // palette comes from the page's CSS variables, so dark/light mode switches it too.
  // in light mode the shader's ramp runs paper -> ink, like the paper palette in the renderer.
  function setPalette() {
    const palette = ["--ground", "--shadow", "--metal", "--bone", "--accent"].map((n) => hex(css(n) || "#808080"));
    if (document.documentElement.dataset.theme === "light") palette[2] = hex("#6b6a66");  // paper's own metal
    gl.uniform3fv(u("u_ground"), palette[0]);
    gl.uniform3fv(u("u_shadow"), palette[1]);
    gl.uniform3fv(u("u_metal"), palette[2]);
    gl.uniform3fv(u("u_bone"), palette[3]);
    gl.uniform3fv(u("u_accent"), palette[4]);
    gl.clearColor(palette[0][0], palette[0][1], palette[0][2], 1);
  }
  setPalette();
  window.addEventListener("rifdent:theme", () => { setPalette(); if (isStill) still(); });
  gl.uniform1f(u("u_accent_amount"), 1.0);
  gl.uniform3f(u("u_hoff"), (seed * 0.1731) % 1, (seed * 0.3119) % 1, (seed * 0.5413) % 1);
  gl.uniform1ui(u("u_hseed"), (Math.imul(seed, 2654435761) ^ 0x9e3779b9) >>> 0);
  for (const k of ["steps", "size", "comb", "fibre", "beads", "spine", "grain", "vignette", "extremity"])
    gl.uniform1f(u(k === "extremity" ? "u_extremity" : "u_" + k), P[k]);

  // seeded rng for event placement
  let rs = seed * 9301 + 49297;
  const rnd = () => ((rs = (rs * 16807) % 2147483647) / 2147483647);

  // ---------------------------------------------------------------- drive
  const D = {
    clock: 0, presence: 0, pressure: 0.3, coherence: 0.7, brightness: 0.5, noise: 0.15,
    impact: 0, shock: 0, fatigue: 0, growth: 0, damage: 0,
  };
  const events = [];          // {x, y, age, strength, band, hash}
  let nextIdle = 2.5;         // seconds until the next idle event
  let audio = null;           // {ctx, an, td, fd, prevMag, stream, fluxMean, fluxVar, lowAvg, lastEv}

  function addEvent(strength, band, pan) {
    if (events.length >= 12) events.shift();
    events.push({
      x: Math.min(0.9, Math.max(0.1, 0.5 + (rnd() - 0.5) * (band > 0.5 ? 0.8 : 0.45) + pan * 0.2)),
      y: Math.min(0.9, Math.max(0.1, 0.5 + (rnd() - 0.5) * (band > 0.5 ? 0.8 : 0.45))),
      age: 0, strength, band, dz: 0.6 + rnd(),
    });
    D.shock = Math.max(D.shock, Math.min(1, strength));
  }

  function listen() {
    if (!audio) return null;
    const { an, td, fd } = audio;
    an.getFloatTimeDomainData(td);
    an.getFloatFrequencyData(fd);
    let s = 0; for (let i = 0; i < td.length; i++) s += td[i] * td[i];
    const rms = Math.sqrt(s / td.length);
    const nyq = audio.ctx.sampleRate / 2, bin = nyq / fd.length;
    let low = 0, lowN = 0, flux = 0, num = 0, den = 0;
    for (let i = 1; i < fd.length; i++) {
      const mag = Math.pow(10, fd[i] / 20);
      const f = i * bin;
      if (f < 160) { low += mag; lowN++; }
      const d = mag - audio.prevMag[i]; if (d > 0) flux += d;
      audio.prevMag[i] = mag;
      num += f * mag; den += mag;
    }
    low /= Math.max(1, lowN);
    return { rms, low, flux, centroid: den > 1e-6 ? num / den / nyq : 0 };
  }

  function drive(dt, t) {
    const a = listen();
    let activity;
    if (a) {
      // adaptive flux threshold (restraint): only outliers become events
      audio.fluxMean += (a.flux - audio.fluxMean) * 0.02;
      audio.fluxVar += ((a.flux - audio.fluxMean) ** 2 - audio.fluxVar) * 0.02;
      const z = (a.flux - audio.fluxMean) / Math.sqrt(audio.fluxVar + 1e-9);
      const level = Math.min(1, a.rms * 6);
      audio.lowAvg += (a.low - audio.lowAvg) * 0.01;
      const lowRel = Math.min(1.5, a.low / (audio.lowAvg + 1e-6));
      D.pressure += (Math.min(1, level * 0.6 + lowRel * 0.3) - D.pressure) * Math.min(1, dt * 2.5);
      D.coherence += (Math.max(0, 1 - Math.min(1, Math.max(0, z) * 0.25) - level * 0.3) - D.coherence) * Math.min(1, dt * 0.8);
      D.brightness += (Math.min(1, a.centroid * 6) - D.brightness) * Math.min(1, dt * 1.5);
      D.noise += (Math.min(1, Math.max(0, z) * 0.15) - D.noise) * Math.min(1, dt);
      if (z > 2.6 && level > 0.05 && t - audio.lastEv > 0.22) {
        audio.lastEv = t;
        const low = lowRel > 1.2;
        addEvent(Math.min(1.6, 0.4 + z * 0.12), low ? 0.2 : 0.8, (rnd() - 0.5));
        if (low) D.impact = Math.max(D.impact, Math.min(1, level * 1.5));
      }
      activity = level;
    } else {
      // idle: slow internal weather
      D.pressure = 0.28 + 0.22 * Math.sin(t * 0.11) + 0.08 * Math.sin(t * 0.37 + 1.3);
      D.coherence = 0.55 + 0.4 * Math.sin(t * 0.045 + seed);
      D.brightness = 0.5 + 0.3 * Math.sin(t * 0.07 + 2.0);
      D.noise = 0.15 + 0.1 * Math.sin(t * 0.09);
      nextIdle -= dt;
      if (nextIdle <= 0) {
        nextIdle = 5 + rnd() * 7;
        addEvent(0.55 + rnd() * 0.6, rnd(), rnd() - 0.5);
      }
      activity = 0.25;
    }
    // memory: ratchets and integrators
    D.impact *= Math.exp(-dt / 0.22);
    D.shock *= Math.exp(-dt / 0.09);
    const intensity = Math.min(1, activity + D.pressure * 0.3);
    if (intensity > 0.45) D.fatigue = Math.min(1, D.fatigue + (intensity - 0.45) * dt * 0.05);
    else D.fatigue = Math.max(0, D.fatigue - dt * 0.004);
    D.growth = Math.min(0.85, D.growth + dt * 0.004 * (0.3 + D.coherence));   // beads bud over minutes, and stay
    if (intensity > 0.6) D.damage = Math.min(1, D.damage + (intensity - 0.6) * dt * 0.02);
    D.presence = Math.min(1, D.presence + dt / 2.5);                          // emerge from the ground
    D.clock += dt * (0.9 + 2.2 * activity);                                    // the internal clock
    for (const e of events) e.age += dt;
    while (events.length && events[0].age > 8) events.shift();
  }

  // per-event constants are worked out here once per frame, not per pixel per march step
  const ED = new Float32Array(48), ES = new Float32Array(12);
  const spineAmt = P.spine * (1 + 2.5 * P.extremity), sharpDiv = 1 + 0.5 * P.extremity;
  function upload(frame) {
    gl.uniform1f(u("u_clock"), D.clock);
    gl.uniform1f(u("u_frame"), frame);
    for (const k of ["presence", "pressure", "coherence", "brightness", "noise", "impact", "shock", "fatigue", "growth", "damage"])
      gl.uniform1f(u("u_" + k), D[k]);
    let n = 0;
    for (const e of events) {
      const ramp = Math.min(1, e.age / 0.12), k = e.strength * Math.exp(-e.age * 0.9) * ramp * ramp * (3 - 2 * ramp);
      const depth = spineAmt * k * (0.25 + 0.2 * e.band);
      if (depth < 1e-4) continue;
      const x = (e.x - 0.5) * 2, y = (e.y - 0.5) * 2.4, l = Math.hypot(x, y, e.dz);
      ED.set([x / l, y / l, e.dz / l, depth], n * 4);
      ES[n] = (40 + 200 * e.band) / sharpDiv;
      n++;
    }
    gl.uniform4fv(u("u_ed"), ED);
    gl.uniform1fv(u("u_es"), ES);
    gl.uniform1i(u("u_nev"), n);
  }

  // ---------------------------------------------------------------- render
  // internal resolution is a pixel budget, not a fraction of the screen: a large or
  // high-dpi display no longer means millions of raymarched pixels. the browser upscales.
  const MAX_BUDGET = 340000, MIN_BUDGET = 120000;
  let budget = MAX_BUDGET, cssW = 0, cssH = 0;
  function resize() {
    if (!cssW || !cssH) return;
    const dpr = Math.min(window.devicePixelRatio || 1, 2);
    const s = Math.min(dpr * 0.75, Math.sqrt(budget / (cssW * cssH)));
    const w = Math.max(64, Math.round(cssW * s)), h = Math.max(64, Math.round(cssH * s));
    // resizing wipes the canvas to black; fill it with the page ground until the next frame,
    // so a slow first frame (or a budget change) never flashes a black block in light mode
    if (canvas.width !== w || canvas.height !== h) { canvas.width = w; canvas.height = h; gl.clear(gl.COLOR_BUFFER_BIT); }
    gl.viewport(0, 0, w, h);
    gl.uniform2f(u("u_res"), w, h);
    const aspect = cssW / cssH;
    // [composition.*] from the preset: square/portrait 0.9, wide 1.0; slightly above centre
    gl.uniform2f(u("u_focus"), 0.5, aspect < 1 ? 0.54 : 0.5);
    gl.uniform1f(u("u_zoom"), aspect < 1.3 ? 1.0 : 1.25);
  }
  function measure() { const r = canvas.getBoundingClientRect(); cssW = r.width; cssH = r.height; resize(); }
  measure();
  new ResizeObserver(() => { measure(); if (isStill) still(); }).observe(canvas);

  // the material moves slowly, so 30 fps is plenty; this halves (or, on 120/144 Hz
  // screens, quarters) the gpu work and leaves headroom for scrolling the page
  const FRAME_MS = 1000 / 30;
  let frame = 0, last = 0, raf = 0, visible = true, t = 0;
  let acc = 0, n = 0, slow = 0;
  const SLOW_MS = FRAME_MS * 2.5;  // under ~12 fps
  function tick(now) {
    raf = requestAnimationFrame(tick);
    if (last && now - last < FRAME_MS - 3) return;
    const gap = last ? now - last : 0;
    const dt = last ? Math.min(0.1, gap / 1000) : 1 / 30;
    last = now; t += dt; frame++;
    drive(dt, t);
    upload(frame);
    gl.drawArrays(gl.TRIANGLES, 0, 3);
    // adaptive budget: if frames arrive late the gpu is struggling, so render fewer pixels.
    // measured on the real frame gap, over 24 frames or 1.5 s, whichever comes first.
    if (!gap) return;
    acc += gap; n++;
    if (n >= 24 || (n >= 6 && acc >= 1500)) {
      const ms = acc / n;
      // late frames can also mean the browser is throttling the tab (power saving, an
      // embedded view), so a very slow window is confirmed by timing one real draw
      if (ms > SLOW_MS && probe() > SLOW_MS) {
        if (budget > MIN_BUDGET) { budget = MIN_BUDGET; resize(); slow = 0; }
        else if (++slow >= 2) { freeze(); return; }
      }
      else if (ms > SLOW_MS) { slow = 0; }
      else if (ms > FRAME_MS * 1.15 && budget > MIN_BUDGET) { budget = Math.max(MIN_BUDGET, budget * 0.75); resize(); slow = 0; }
      else { slow = 0; if (ms < FRAME_MS * 1.05 && budget < MAX_BUDGET) { budget = Math.min(MAX_BUDGET, budget * 1.05); resize(); } }
      acc = 0; n = 0;
    }
  }
  // time one frame on the gpu: readPixels waits for the draw to finish
  const px = new Uint8Array(4);
  function probe() {
    gl.readPixels(0, 0, 1, 1, gl.RGBA, gl.UNSIGNED_BYTE, px);
    const t0 = performance.now();
    gl.drawArrays(gl.TRIANGLES, 0, 3);
    gl.readPixels(0, 0, 1, 1, gl.RGBA, gl.UNSIGNED_BYTE, px);
    return performance.now() - t0;
  }
  function still() { resize(); upload(1); gl.drawArrays(gl.TRIANGLES, 0, 3); }
  const start = () => { if (!raf && !isStill && visible && !document.hidden) { last = 0; acc = 0; n = 0; raf = requestAnimationFrame(tick); } };
  const stop = () => { cancelAnimationFrame(raf); raf = 0; };
  // still too slow at the smallest budget: the machine can't animate this, so keep the
  // current frame and stop. the page stays responsive; the object just stops moving.
  function freeze() {
    stop(); isStill = true;
    if (audio) { audio.stream.getTracks().forEach((tr) => tr.stop()); audio.ctx.close(); audio = null; }
    if (listenBtn) listenBtn.hidden = true;
    still();
  }

  if (isStill) {
    // a single still, after some simulated history
    for (let i = 0; i < 600; i++) drive(1 / 30, i / 30);
    D.presence = 1;
    if (software) budget = MIN_BUDGET;
    still();
    if (listenBtn) listenBtn.hidden = true;
    return;
  }
  new IntersectionObserver(([e]) => { visible = e.isIntersecting; visible ? start() : stop(); }).observe(canvas);
  document.addEventListener("visibilitychange", () => (document.hidden ? stop() : start()));
  start();

  // ---------------------------------------------------------------- listen
  if (listenBtn) {
    if (!navigator.mediaDevices?.getUserMedia || !window.AudioContext) listenBtn.hidden = true;
    listenBtn.addEventListener("click", async () => {
      if (audio) {
        audio.stream.getTracks().forEach((tr) => tr.stop());
        audio.ctx.close(); audio = null;
        listenBtn.setAttribute("aria-pressed", "false");
        listenBtn.textContent = "listen";
        return;
      }
      try {
        const stream = await navigator.mediaDevices.getUserMedia({ audio: { echoCancellation: false, noiseSuppression: false, autoGainControl: false } });
        const ctx = new AudioContext();
        const an = ctx.createAnalyser();
        an.fftSize = 2048; an.smoothingTimeConstant = 0.2;
        ctx.createMediaStreamSource(stream).connect(an);
        audio = {
          ctx, an, stream, td: new Float32Array(an.fftSize), fd: new Float32Array(an.frequencyBinCount),
          prevMag: new Float32Array(an.frequencyBinCount), fluxMean: 0, fluxVar: 1e-4, lowAvg: 1e-3, lastEv: 0,
        };
        listenBtn.setAttribute("aria-pressed", "true");
        listenBtn.textContent = "listening";
      } catch (err) {
        listenBtn.textContent = "microphone blocked";
      }
    });
  }
})();
