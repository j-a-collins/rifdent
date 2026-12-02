{
	"patcher": {
		"fileversion": 1,
		"appversion": {
			"major": 9,
			"minor": 0,
			"revision": 0,
			"architecture": "x64",
			"modernui": 1
		},
		"classnamespace": "box",
		"rect": [
			40,
			60,
			1070,
			680
		],
		"openinpresentation": 1,
		"default_fontsize": 12.0,
		"default_fontface": 0,
		"default_fontname": "Arial",
		"gridonopen": 1,
		"gridsize": [
			15.0,
			15.0
		],
		"boxes": [
			{
				"box": {
					"id": "obj-1",
					"maxclass": "newobj",
					"numinlets": 1,
					"numoutlets": 4,
					"patching_rect": [
						40.0,
						560.0,
						260.0,
						22.0
					],
					"outlettype": [
						"signal",
						"signal",
						"signal",
						"signal"
					],
					"text": "gen~ @title ratchet_rate",
					"patcher": {
						"fileversion": 1,
						"appversion": {
							"major": 9,
							"minor": 0,
							"revision": 0,
							"architecture": "x64",
							"modernui": 1
						},
						"classnamespace": "dsp.gen",
						"rect": [
							80,
							80,
							900,
							760
						],
						"boxes": [
							{
								"box": {
									"id": "obj-1",
									"maxclass": "codebox",
									"numinlets": 0,
									"numoutlets": 4,
									"outlettype": [
										"",
										"",
										"",
										""
									],
									"patching_rect": [
										20.0,
										20.0,
										820.0,
										620.0
									],
									"code": "// rifdent: ratchet_rate - a self-playing ratchet-rate granular synth\n// One gen~ engine:\n//   clock   - phrases of steady 8ths then ratchet rolls; every interval is a whole number of\n//             512-sample ticks (11.61 ms at rate 1). One event of lookahead,\n//             so each grain can be centred on its event.\n//   grains  - Hann windows centred on the events, as long as the gap to the neighbouring events\n//             (x overlap). Each holds a fresh inharmonic FM \"metal\" tone and a dense FM bass body\n//             on the root note; left and right detune slightly.\n//   pluck   - saw + subo on the root, low-pass closing from basscut, pitch rising ~2 st into the note.\n//   drums   - click on every event, snare on each phrase downbeat, optional kick.\n// out1/out2 audio, out3 current interval (ms), out4 current segment kind.\n\nrnd(x) { return fract(sin(x*12.9898 + 78.233)*43758.5453); }\nblep(t, dt) {\n\ty = 0;\n\tif (t < dt) { u = t/dt; y = u + u - u*u - 1; }\n\telse if (t > 1 - dt) { u = (t - 1)/dt; y = u*u + u + u + 1; }\n\treturn y;\n}\n\n// ---- time ----\nParam speed(1, min=0.1, max=8);\nParam warp(1, min=0, max=2);\nParam freeness(0, min=0, max=1);\nParam flow(1, min=0, max=3);\nParam drift(0.15, min=0, max=1);\nParam seed(0);\n// ---- grains ----\nParam overlap(1, min=0.1, max=2.5);\nParam peak(4, min=0, max=12);\nParam metalamt(0.85, min=0, max=1);\nParam bright(0.5, min=0, max=1);\nParam bodyamt(0.8, min=0, max=1);\nParam bassnote(35, min=12, max=72);\n// ---- pluck ----\nParam pluckamt(0.5, min=0, max=1);\nParam basscut(900, min=100, max=8000);\nParam bassdecay(70, min=10, max=1000);\nParam bassbend(1.8, min=-12, max=12);\nParam synthlvl(0.8, min=0, max=2);\n// ---- drums ----\nParam drums(1, min=0, max=1);\nParam kicklvl(0, min=0, max=1.5);\nParam clicklvl(0.9, min=0, max=1.5);\nParam snarelvl(0.6, min=0, max=1.5);\nParam drumlvl(0.8, min=0, max=2);\n// ---- out ----\nParam drive(0.15, min=0, max=1);\nParam master(0.8, min=0, max=1);\n\nHistory boot(0); History so(0); History lastSeed(-1); History rc(0);\nHistory cnt(0); History segLeft(0); History segKind(0); History segK(0); History segN(1);\nHistory segA(22.5); History segB(22.5); History segAlt(0); History leadOut(19.5);\nHistory lastTicks(22.5); History phPos(0); History nRoll(3); History altFlip(0); History shownKind(0);\nHistory curI(64); History curDown(0); History curKick(0); History curPluck(0); History curMs(261);\nHistory driftV(0); History driftT(0); History driftCnt(0); History speedS(1);\nHistory spawnCnt(-1); History spawnLen(0); History gNext(0);\nHistory hL1(0); History hL2(0); History hR1(0); History hR2(0);\nHistory tL1(0); History tL2(0); History tR1(0); History tR2(0);\nHistory lL1(0); History lL2(0); History lR1(0); History lR2(0);\nHistory bAge(1000000); History bPh(0); History bI1(0); History bI2(0); History bEnv(0); History bAtk(0);\nHistory bVel(0); History bOff(0); History bBr(1);\nHistory kAge(1000000); History kPh(0); History kVel(0);\nHistory cAge(1000000); History cLp(0); History cVel(0);\nHistory sAge(1000000); History sPh(0); History sLp(0); History sHp(0); History sVel(0);\nHistory dxL(0); History dyL(0); History dxR(0); History dyR(0);\nData plan(8, 1);\nData gv(6, 24);\n\n// ---- locals ----\nr = 0; downbeat = 0; kind = 0; k = 0; fr = 0; ticks = 0; ticksW = 0; ticksG = 0; ticksF = 0; sgn = 0;\nnI = 0; tickS = 0; spd = 0; i = 0; tmp = 0; doPluck = 0; doGrain = 0; doKick = 0; glen = 0;\nv = 0; act = 0; age = 0; gl = 0; x = 0; w = 0; iw = 0; pm1 = 0; pm1r = 0; pm2 = 0; pc = 0; md = 0; mdr = 0; s = 0; sr2 = 0; pn = 0;\nlc = 0; lm = 0; lmr = 0; ma = 0; la = 0;\nmL = 0; mR = 0; bLo = 0; bRo = 0; g = 0; a1 = 0; a2 = 0; a3 = 0; v1 = 0; v2 = 0; v3 = 0; hpL = 0; hpR = 0; lpL = 0; lpR = 0;\ntms = 0; f0 = 0; dt = 0; saw = 0; subo = 0; fc = 0; lp = 0; pluck = 0; root = 0;\nkick = 0; kf = 0; clk = 0; cn = 0; snr = 0; sn = 0; senv = 0;\nhi = 0; fcar = 0; fmo = 0; idx = 0; L = 0; R = 0; dr = 0; outL = 0; outR = 0;\n\n// ---- seeding: Max sends a fresh seed at load; noise() adds per-instance variation ----\nif (boot == 0) { boot = 1; so = (noise() + 1)*5000; }\nif (seed != lastSeed) { lastSeed = seed; so = so + seed*0.7731 + 17; rc = 0; }\n\ntickS = 512*samplerate/44100;\nroot = mtof(bassnote);\n\n// slow rate wander\ndriftCnt = driftCnt - 1;\nif (driftCnt <= 0) {\n\trc = rc + 1; driftT = rnd(rc + so)*2 - 1;\n\trc = rc + 1; driftCnt = samplerate*(1.2 + 2.5*rnd(rc + so));\n}\ndriftV = driftV + (driftT - driftV)*(1/(samplerate*1.5));\nspeedS = speedS + (speed - speedS)*(1/(samplerate*0.03));\nspd = speedS*pow(2, driftV*drift);\n\n// ================= the clock =================\ncnt = cnt - 1;\nif (cnt <= 0) {\n\t// ---- 1. fire the event that is due (decided one event ago) ----\n\tif (drums > 0.5) {\n\t\trc = rc + 1; cAge = 0; cVel = clicklvl*(0.85 + 0.15*rnd(rc + so));\n\t\tif (curDown > 0) { sAge = 0; sVel = snarelvl; }\n\t\tif (curKick > 0) { kAge = 0; kVel = kicklvl; }\n\t}\n\tif (curPluck > 0) {\n\t\tbAge = 0; bAtk = 1;\n\t\trc = rc + 1; bVel = 0.8 + 0.2*rnd(rc + so);\n\t\trc = rc + 1; bBr = 0.75 + 0.5*rnd(rc + so);\n\t\trc = rc + 1; r = rnd(rc + so);\n\t\tbOff = 0;\n\t\tif (r < 0.03) { bOff = -12; } else if (r < 0.05) { bOff = -1; } else if (r < 0.07) { bOff = -4; } else if (r < 0.08) { bOff = 1; }\n\t}\n\tcnt = cnt + curI;\n\tcurMs = curI*1000/samplerate;\n\tshownKind = segKind;\n\n\t// ---- 2. decide the next event: segment, interval after it, what it plays ----\n\tdownbeat = 0;\n\tif (segLeft <= 0) {\n\t\tif (phPos == 0) {\n\t\t\tdownbeat = 1;\n\t\t\trc = rc + 1; r = rnd(rc + so);\n\t\t\tnRoll = 3;\n\t\t\tif (r < 0.2) { nRoll = 2; } else if (r > 0.85) { nRoll = 4; }\n\t\t\tfor (i = 0; i < 4; i += 1) {\n\t\t\t\trc = rc + 1; r = rnd(rc + so);\n\t\t\t\tkind = 1 + i;\n\t\t\t\tif (i > 2) { kind = 1; }\n\t\t\t\tif (r > 0.7) { rc = rc + 1; kind = 1 + floor(rnd(rc + so)*2.999); }\n\t\t\t\trc = rc + 1;\n\t\t\t\tif (rnd(rc + so) < freeness*0.6) { rc = rc + 1; kind = 5 + floor(rnd(rc + so)*1.999); }\n\t\t\t\tpoke(plan, kind, i, 0);\n\t\t\t}\n\t\t\tkind = 0;\n\t\t\tsegKind = 0;\n\t\t\trc = rc + 1; segN = floor(13*flow*(1 - 0.8*freeness)*(0.92 + 0.16*rnd(rc + so)) + 0.5);\n\t\t\tsegA = 22.5; segB = 22.5; segAlt = 0.5;\n\t\t\tif (segN < 1) { phPos = 1; }\n\t\t}\n\t\tif (phPos >= 1) {\n\t\t\tif (phPos <= nRoll) { kind = peek(plan, phPos - 1, 0); } else { kind = 4; }\n\t\t\tsegKind = kind;\n\t\t\trc = rc + 1; r = rnd(rc + so);\n\t\t\trc = rc + 1; tmp = rnd(rc + so);\n\t\t\tif (kind == 1) { segN = 4 + floor(r*4.999); segA = 6; segB = 6; segAlt = 0; if (tmp < 0.5) { segAlt = 1; } }\n\t\t\telse if (kind == 2) { segN = 3 + floor(r*2.999); segA = 10.5; segB = 10.5; segAlt = 0.5; if (tmp < 0.25) { segA = 8; segB = 11; } }\n\t\t\telse if (kind == 3) { segN = 3 + floor(r*2.999); segA = 7; segB = 7; segAlt = 0; if (tmp < 0.5) { segAlt = 0.5; } }\n\t\t\telse if (kind == 4) { segN = 3 + floor(r*2.999); segA = 3; segB = 2; segAlt = 0; leadOut = 8; if (tmp < 0.5) { leadOut = 19.5; } }\n\t\t\telse if (kind == 5) { segN = 5 + floor(r*5.999); segA = 10 + tmp*12; rc = rc + 1; segB = 3 + 3*rnd(rc + so); segAlt = 0; }\n\t\t\telse { segN = 5 + floor(r*5.999); segA = 3 + tmp*4; rc = rc + 1; segB = 10 + 14*rnd(rc + so); segAlt = 0; }\n\t\t\tsegA = segA + (lastTicks - segA)*freeness*0.8;\n\t\t}\n\t\tsegLeft = segN; segK = 0;\n\t\tphPos = phPos + 1;\n\t\tif (kind == 4) { phPos = 0; }\n\t}\n\tk = segK;\n\tfr = k/max(1, segN - 1);\n\tticks = segA*pow(segB/segA, fr);\n\tsgn = 1; if (wrap(k, 0, 2) < 1) { sgn = -1; }\n\tticks = ticks + segAlt*sgn;\n\tif (segKind == 4 && k >= segN - 1) { ticks = leadOut; }\n\tlastTicks = ticks;\n\tticksW = 22.5*pow(max(ticks, 0.5)/22.5, warp);\n\tticksG = max(1, floor(ticksW + 0.5));\n\trc = rc + 1; ticksF = ticksW*(1 + 0.25*(rnd(rc + so)*2 - 1));\n\tticks = ticksG + (ticksF - ticksG)*freeness;\n\tnI = max(32, ticks*tickS/spd);\n\tsegK = segK + 1; segLeft = segLeft - 1;\n\n\tdoKick = 0;\n\tif (downbeat || (segKind == 0 && wrap(k, 0, 2) < 1) || (segKind == 1 && k == 0)) { doKick = 1; }\n\t// free alternates pluck and grain; grid plays both by dice\n\trc = rc + 1; r = rnd(rc + so);\n\tdoPluck = 0; doGrain = 0;\n\tif (r < freeness) {\n\t\t// grain, grain, pluck\n\t\taltFlip = wrap(altFlip + 1, 0, 3);\n\t\tif (altFlip < 2) { doGrain = 1; } else { doPluck = 1; }\n\t} else {\n\t\trc = rc + 1; if (rnd(rc + so) < pluckamt) { doPluck = 1; }\n\t\tdoGrain = 1;\n\t}\n\t// ---- 3. schedule the next event's grain, centred on it ----\n\tif (doGrain) {\n\t\tglen = min(curI, nI)*overlap;\n\t\tglen = max(glen, samplerate*0.004);\n\t\tspawnLen = glen;\n\t\tspawnCnt = max(0, curI - glen*0.5);\n\t}\n\tcurI = nI; curDown = downbeat; curKick = doKick; curPluck = doPluck;\n}\n\n// ---- spawn a grain ----\ndoGrain = 0;\nif (spawnCnt >= 0) { spawnCnt = spawnCnt - 1; if (spawnCnt < 0) { doGrain = 1; } }\nif (doGrain > 0) {\n\tv = gNext; gNext = wrap(gNext + 1, 0, 6);\n\trc = rc + 1; hi = rnd(rc + so) < (0.25 + 0.5*bright);\n\trc = rc + 1; r = rnd(rc + so);\n\tfcar = 2600*pow(2, r*0.95);\n\tif (hi) { fcar = 5500*pow(2, r*0.9); }\n\tfcar = fcar*pow(2, (bright - 0.5)*1.2);\n\t// dense metal: low modulator, very high index -> ~100 sidebands, fmo apart, inharmonic to fcar\n\trc = rc + 1; fmo = 70 + 190*rnd(rc + so);\n\trc = rc + 1; idx = min(60, fcar*(0.9 + 0.8*rnd(rc + so))/(2*fmo));\n\tpoke(gv, 1, v, 0); poke(gv, 0, v, 1); poke(gv, spawnLen, v, 2); poke(gv, fcar, v, 3);\n\tpoke(gv, fmo, v, 4);\n\trc = rc + 1; poke(gv, fmo*(1.37 + 0.5*rnd(rc + so)), v, 5);\n\tpoke(gv, idx, v, 6);\n\tpoke(gv, idx*0.2, v, 7);\n\tpoke(gv, 0, v, 8); poke(gv, 0, v, 9); poke(gv, 0, v, 10); poke(gv, 0.25, v, 18);\n\trc = rc + 1; poke(gv, (rnd(rc + so)*2 - 1)*0.6, v, 11);\n\trc = rc + 1; poke(gv, metalamt*(0.5 + 0.5*rnd(rc + so)), v, 12);\n\trc = rc + 1; poke(gv, bodyamt*(0.6 + 0.4*rnd(rc + so)), v, 13);\n\trc = rc + 1; poke(gv, 1.41 + 2.2*rnd(rc + so), v, 16);\n\trc = rc + 1; poke(gv, 1.2 + 2.8*rnd(rc + so), v, 17);\n\trc = rc + 1; poke(gv, 0.002 + 0.008*rnd(rc + so), v, 19);\n\tpoke(gv, 0, v, 14); poke(gv, 0, v, 15); poke(gv, 0.5, v, 20);\n}\n\n// ---- grain voices ----\nfor (v = 0; v < 6; v += 1) {\n\tact = peek(gv, v, 0);\n\tif (act > 0) {\n\t\tage = peek(gv, v, 1); gl = peek(gv, v, 2);\n\t\tx = age/gl;\n\t\tw = sin(pi*x); w = w*w*exp(-abs(x - 0.5)*2*peak);\n\t\tiw = sqrt(w);\n\t\t// metal: 3-op FM, the right channel's first modulator detuned\n\t\tpm1 = fract(peek(gv, v, 9) + peek(gv, v, 4)/samplerate);\n\t\tpm1r = fract(peek(gv, v, 18) + peek(gv, v, 4)*(1 + peek(gv, v, 19))/samplerate);\n\t\tpm2 = fract(peek(gv, v, 10) + peek(gv, v, 5)/samplerate);\n\t\tpc = fract(peek(gv, v, 8) + peek(gv, v, 3)/samplerate);\n\t\tmd = sin(twopi*pm2)*peek(gv, v, 7);\n\t\tmdr = (sin(twopi*pm1r)*peek(gv, v, 6) + md)*(0.3 + 0.7*iw);\n\t\tmd = (sin(twopi*pm1)*peek(gv, v, 6) + md)*(0.3 + 0.7*iw);\n\t\tma = w*peek(gv, v, 12);\n\t\ts = sin(twopi*pc + md)*ma; sr2 = sin(twopi*pc + mdr)*ma;\n\t\tpn = peek(gv, v, 11);\n\t\tmL = mL + s*sqrt(0.5*(1 - pn)); mR = mR + sr2*sqrt(0.5*(1 + pn));\n\t\t// body: FM on the root, inharmonic ratio, left/right modulators detuned\n\t\tlc = fract(peek(gv, v, 14) + root/samplerate);\n\t\tlm = fract(peek(gv, v, 15) + root*peek(gv, v, 16)/samplerate);\n\t\tlmr = fract(peek(gv, v, 20) + root*peek(gv, v, 16)*(1 + 2*peek(gv, v, 19))/samplerate);\n\t\tla = w*peek(gv, v, 13);\n\t\tbLo = bLo + sin(twopi*lc + sin(twopi*lm)*peek(gv, v, 17))*la;\n\t\tbRo = bRo + sin(twopi*lc + sin(twopi*lmr)*peek(gv, v, 17))*la;\n\t\tpoke(gv, pc, v, 8); poke(gv, pm1, v, 9); poke(gv, pm2, v, 10); poke(gv, pm1r, v, 18);\n\t\tpoke(gv, lc, v, 14); poke(gv, lm, v, 15); poke(gv, lmr, v, 20);\n\t\tage = age + 1;\n\t\tif (age >= gl) { act = 0; }\n\t\tpoke(gv, age, v, 1); poke(gv, act, v, 0);\n\t}\n}\n// metal bus: 2-pole high-pass at 1.2 kHz\ng = tan(pi*1200/samplerate); a1 = 1/(1 + g*(g + 1.414)); a2 = g*a1; a3 = g*a2;\nv3 = mL - hL2; v1 = a1*hL1 + a2*v3; v2 = hL2 + a2*hL1 + a3*v3; hL1 = 2*v1 - hL1; hL2 = 2*v2 - hL2;\nhpL = mL - 1.414*v1 - v2;\nv3 = mR - hR2; v1 = a1*hR1 + a2*v3; v2 = hR2 + a2*hR1 + a3*v3; hR1 = 2*v1 - hR1; hR2 = 2*v2 - hR2;\nhpR = mR - 1.414*v1 - v2;\n// and a 2-pole low-pass at 13 kHz to keep the air down\ng = tan(pi*min(13000, samplerate*0.45)/samplerate); a1 = 1/(1 + g*(g + 1.414)); a2 = g*a1; a3 = g*a2;\nv3 = hpL - tL2; v1 = a1*tL1 + a2*v3; v2 = tL2 + a2*tL1 + a3*v3; tL1 = 2*v1 - tL1; tL2 = 2*v2 - tL2;\nhpL = v2;\nv3 = hpR - tR2; v1 = a1*tR1 + a2*v3; v2 = tR2 + a2*tR1 + a3*v3; tR1 = 2*v1 - tR1; tR2 = 2*v2 - tR2;\nhpR = v2;\n// body bus: 2-pole low-pass at 520 Hz\ng = tan(pi*520/samplerate); a1 = 1/(1 + g*(g + 1.414)); a2 = g*a1; a3 = g*a2;\nv3 = bLo - lL2; v1 = a1*lL1 + a2*v3; v2 = lL2 + a2*lL1 + a3*v3; lL1 = 2*v1 - lL1; lL2 = 2*v2 - lL2;\nlpL = v2;\nv3 = bRo - lR2; v1 = a1*lR1 + a2*v3; v2 = lR2 + a2*lR1 + a3*v3; lR1 = 2*v1 - lR1; lR2 = 2*v2 - lR2;\nlpR = v2;\n\n// ---- plucked bass ----\nif (bAge < samplerate*4) {\n\ttms = bAge*1000/samplerate;\n\tf0 = mtof(bassnote + bOff)*pow(2, -bassbend*exp(-tms/60)/12);\n\tdt = f0/samplerate;\n\tbPh = fract(bPh + dt);\n\tsaw = 2*bPh - 1 - blep(bPh, dt);\n\tsubo = sin(twopi*bPh);\n\tfc = min(70 + (basscut*bBr - 70)*exp(-tms/35), samplerate*0.45);\n\tg = tan(pi*fc/samplerate); a1 = 1/(1 + g*(g + 1.2)); a2 = g*a1; a3 = g*a2;\n\tv3 = saw - bI2; v1 = a1*bI1 + a2*v3; v2 = bI2 + a2*bI1 + a3*v3; bI1 = 2*v1 - bI1; bI2 = 2*v2 - bI2;\n\tlp = v2;\n\tif (bAtk > 0) { bEnv = bEnv + (1.02 - bEnv)*(1 - exp(-1/(samplerate*0.0015))); if (bEnv >= 1) { bEnv = 1; bAtk = 0; } }\n\telse { bEnv = bEnv*exp(-1/(samplerate*bassdecay*0.001)); }\n\tpluck = tanh((lp*0.9 + subo*0.55)*bEnv*bVel*1.6)*0.75;\n\tbAge = bAge + 1;\n}\n\n// ---- kick (off by default: kicklvl 0) ----\nif (kAge < samplerate*1.5) {\n\ttms = kAge*1000/samplerate;\n\tkf = 46 + 130*exp(-tms/28);\n\tkPh = fract(kPh + kf/samplerate);\n\tkick = tanh(sin(twopi*kPh)*exp(-tms/240)*1.6)*kVel;\n\tkAge = kAge + 1;\n}\n// ---- click: a near-impulse with 1 ms of noise ----\nif (cAge < samplerate*0.03) {\n\ttms = cAge*1000/samplerate;\n\tcn = noise()*exp(-tms/1.0)*0.5;\n\tif (cAge == 0) { cn = cn + 1; }\n\tcLp = cLp + (cn - cLp)*(1 - exp(-twopi*250/samplerate));\n\tclk = (cn - cLp)*cVel;\n\tcAge = cAge + 1;\n}\n// ---- snare: bright noise burst with a short body ----\nif (sAge < samplerate*0.8) {\n\ttms = sAge*1000/samplerate;\n\tsn = noise();\n\tsLp = sLp + (sn - sLp)*(1 - exp(-twopi*7000/samplerate));\n\tsHp = sHp + (sLp - sHp)*(1 - exp(-twopi*700/samplerate));\n\tsenv = exp(-tms/70)*0.75 + exp(-tms/190)*0.25;\n\tsPh = fract(sPh + 185/samplerate);\n\tsnr = ((sLp - sHp)*senv + sin(twopi*sPh)*exp(-tms/40)*0.35)*sVel;\n\tsAge = sAge + 1;\n}\n\n// ---- mix ----\ndr = (kick + clk + snr)*drumlvl;\nL = (hpL*0.65 + lpL*0.55 + pluck)*synthlvl + dr;\nR = (hpR*0.65 + lpR*0.55 + pluck)*synthlvl + dr;\nL = tanh(L*(1 + drive*3))/tanh(1 + drive*3)*master;\nR = tanh(R*(1 + drive*3))/tanh(1 + drive*3)*master;\noutL = L - dxL + 0.9995*dyL; dxL = L; dyL = outL;\noutR = R - dxR + 0.9995*dyR; dxR = R; dyR = outR;\n\nout1 = fixdenorm(fixnan(clamp(outL, -1, 1)));\nout2 = fixdenorm(fixnan(clamp(outR, -1, 1)));\nout3 = curMs;\nout4 = shownKind;\n",
									"fontname": "Menlo",
									"fontsize": 11.0
								}
							},
							{
								"box": {
									"id": "obj-2",
									"maxclass": "newobj",
									"numinlets": 1,
									"numoutlets": 0,
									"patching_rect": [
										20.0,
										660.0,
										45.0,
										22.0
									],
									"text": "out 1"
								}
							},
							{
								"box": {
									"id": "obj-3",
									"maxclass": "newobj",
									"numinlets": 1,
									"numoutlets": 0,
									"patching_rect": [
										130.0,
										660.0,
										45.0,
										22.0
									],
									"text": "out 2"
								}
							},
							{
								"box": {
									"id": "obj-4",
									"maxclass": "newobj",
									"numinlets": 1,
									"numoutlets": 0,
									"patching_rect": [
										240.0,
										660.0,
										45.0,
										22.0
									],
									"text": "out 3"
								}
							},
							{
								"box": {
									"id": "obj-5",
									"maxclass": "newobj",
									"numinlets": 1,
									"numoutlets": 0,
									"patching_rect": [
										350.0,
										660.0,
										45.0,
										22.0
									],
									"text": "out 4"
								}
							}
						],
						"lines": [
							{
								"patchline": {
									"source": [
										"obj-1",
										0
									],
									"destination": [
										"obj-2",
										0
									]
								}
							},
							{
								"patchline": {
									"source": [
										"obj-1",
										1
									],
									"destination": [
										"obj-3",
										0
									]
								}
							},
							{
								"patchline": {
									"source": [
										"obj-1",
										2
									],
									"destination": [
										"obj-4",
										0
									]
								}
							},
							{
								"patchline": {
									"source": [
										"obj-1",
										3
									],
									"destination": [
										"obj-5",
										0
									]
								}
							}
						]
					},
					"varname": "ratchet_rate_dsp"
				}
			},
			{
				"box": {
					"id": "obj-2",
					"maxclass": "panel",
					"numinlets": 1,
					"numoutlets": 0,
					"patching_rect": [
						900.0,
						20.0,
						40.0,
						20.0
					],
					"presentation": 1,
					"presentation_rect": [
						0.0,
						0.0,
						1060.0,
						640.0
					],
					"bgcolor": [
						0.07,
						0.07,
						0.08,
						1.0
					],
					"rounded": 6,
					"background": 1
				}
			},
			{
				"box": {
					"id": "obj-3",
					"maxclass": "comment",
					"numinlets": 1,
					"numoutlets": 0,
					"patching_rect": [
						900.0,
						50.0,
						440,
						40.0
					],
					"text": "rifdent: ratchet_rate",
					"presentation": 1,
					"presentation_rect": [
						18.0,
						10.0,
						440,
						40.0
					],
					"fontsize": 28.0,
					"textcolor": [
						0.95,
						0.55,
						0.15,
						1.0
					],
					"fontface": 1
				}
			},
			{
				"box": {
					"id": "obj-5",
					"maxclass": "panel",
					"numinlets": 1,
					"numoutlets": 0,
					"patching_rect": [
						1300.0,
						40.0,
						40.0,
						20.0
					],
					"presentation": 1,
					"presentation_rect": [
						12.0,
						62.0,
						520.0,
						116.0
					],
					"bgcolor": [
						0.13,
						0.13,
						0.15,
						1.0
					],
					"rounded": 6,
					"background": 1
				}
			},
			{
				"box": {
					"id": "obj-6",
					"maxclass": "comment",
					"numinlets": 1,
					"numoutlets": 0,
					"patching_rect": [
						1350.0,
						40.0,
						400.0,
						20.0
					],
					"text": "TIME",
					"presentation": 1,
					"presentation_rect": [
						20.0,
						66.0,
						500.0,
						18.0
					],
					"fontsize": 11.0,
					"textcolor": [
						0.95,
						0.55,
						0.15,
						1.0
					],
					"fontface": 1
				}
			},
			{
				"box": {
					"id": "obj-7",
					"maxclass": "live.dial",
					"numinlets": 1,
					"numoutlets": 2,
					"patching_rect": [
						40.0,
						40.0,
						44.0,
						48.0
					],
					"outlettype": [
						"",
						"float"
					],
					"presentation": 1,
					"presentation_rect": [
						22.0,
						88.0,
						56.0,
						82.0
					],
					"parameter_enable": 1,
					"varname": "speed",
					"saved_attribute_attributes": {
						"valueof": {
							"parameter_longname": "ratchet_rate_speed",
							"parameter_shortname": "RATE",
							"parameter_type": 0,
							"parameter_mmin": 0.1,
							"parameter_mmax": 8.0,
							"parameter_initial": [
								1.0
							],
							"parameter_initial_enable": 1,
							"parameter_unitstyle": 1,
							"parameter_exponent": 3.0
						}
					}
				}
			},
			{
				"box": {
					"id": "obj-8",
					"maxclass": "newobj",
					"numinlets": 2,
					"numoutlets": 1,
					"patching_rect": [
						40.0,
						102.0,
						110.0,
						22.0
					],
					"outlettype": [
						""
					],
					"text": "prepend speed"
				}
			},
			{
				"box": {
					"id": "obj-9",
					"maxclass": "live.dial",
					"numinlets": 1,
					"numoutlets": 2,
					"patching_rect": [
						160.0,
						40.0,
						44.0,
						48.0
					],
					"outlettype": [
						"",
						"float"
					],
					"presentation": 1,
					"presentation_rect": [
						122.0,
						88.0,
						56.0,
						82.0
					],
					"parameter_enable": 1,
					"varname": "warp",
					"saved_attribute_attributes": {
						"valueof": {
							"parameter_longname": "ratchet_rate_warp",
							"parameter_shortname": "WARP",
							"parameter_type": 0,
							"parameter_mmin": 0.0,
							"parameter_mmax": 2.0,
							"parameter_initial": [
								1.0
							],
							"parameter_initial_enable": 1,
							"parameter_unitstyle": 1,
							"parameter_exponent": 1.0
						}
					}
				}
			},
			{
				"box": {
					"id": "obj-10",
					"maxclass": "newobj",
					"numinlets": 2,
					"numoutlets": 1,
					"patching_rect": [
						160.0,
						102.0,
						110.0,
						22.0
					],
					"outlettype": [
						""
					],
					"text": "prepend warp"
				}
			},
			{
				"box": {
					"id": "obj-11",
					"maxclass": "live.dial",
					"numinlets": 1,
					"numoutlets": 2,
					"patching_rect": [
						280.0,
						40.0,
						44.0,
						48.0
					],
					"outlettype": [
						"",
						"float"
					],
					"presentation": 1,
					"presentation_rect": [
						222.0,
						88.0,
						56.0,
						82.0
					],
					"parameter_enable": 1,
					"varname": "freeness",
					"saved_attribute_attributes": {
						"valueof": {
							"parameter_longname": "ratchet_rate_freeness",
							"parameter_shortname": "FREE",
							"parameter_type": 0,
							"parameter_mmin": 0.0,
							"parameter_mmax": 1.0,
							"parameter_initial": [
								0.0
							],
							"parameter_initial_enable": 1,
							"parameter_unitstyle": 1,
							"parameter_exponent": 1.0
						}
					}
				}
			},
			{
				"box": {
					"id": "obj-12",
					"maxclass": "newobj",
					"numinlets": 2,
					"numoutlets": 1,
					"patching_rect": [
						280.0,
						102.0,
						110.0,
						22.0
					],
					"outlettype": [
						""
					],
					"text": "prepend freeness"
				}
			},
			{
				"box": {
					"id": "obj-13",
					"maxclass": "live.dial",
					"numinlets": 1,
					"numoutlets": 2,
					"patching_rect": [
						400.0,
						40.0,
						44.0,
						48.0
					],
					"outlettype": [
						"",
						"float"
					],
					"presentation": 1,
					"presentation_rect": [
						322.0,
						88.0,
						56.0,
						82.0
					],
					"parameter_enable": 1,
					"varname": "flow",
					"saved_attribute_attributes": {
						"valueof": {
							"parameter_longname": "ratchet_rate_flow",
							"parameter_shortname": "FLOW",
							"parameter_type": 0,
							"parameter_mmin": 0.0,
							"parameter_mmax": 3.0,
							"parameter_initial": [
								1.0
							],
							"parameter_initial_enable": 1,
							"parameter_unitstyle": 1,
							"parameter_exponent": 1.0
						}
					}
				}
			},
			{
				"box": {
					"id": "obj-14",
					"maxclass": "newobj",
					"numinlets": 2,
					"numoutlets": 1,
					"patching_rect": [
						400.0,
						102.0,
						110.0,
						22.0
					],
					"outlettype": [
						""
					],
					"text": "prepend flow"
				}
			},
			{
				"box": {
					"id": "obj-15",
					"maxclass": "live.dial",
					"numinlets": 1,
					"numoutlets": 2,
					"patching_rect": [
						520.0,
						40.0,
						44.0,
						48.0
					],
					"outlettype": [
						"",
						"float"
					],
					"presentation": 1,
					"presentation_rect": [
						422.0,
						88.0,
						56.0,
						82.0
					],
					"parameter_enable": 1,
					"varname": "drift",
					"saved_attribute_attributes": {
						"valueof": {
							"parameter_longname": "ratchet_rate_drift",
							"parameter_shortname": "DRIFT",
							"parameter_type": 0,
							"parameter_mmin": 0.0,
							"parameter_mmax": 1.0,
							"parameter_initial": [
								0.15
							],
							"parameter_initial_enable": 1,
							"parameter_unitstyle": 1,
							"parameter_exponent": 1.0
						}
					}
				}
			},
			{
				"box": {
					"id": "obj-16",
					"maxclass": "newobj",
					"numinlets": 2,
					"numoutlets": 1,
					"patching_rect": [
						520.0,
						102.0,
						110.0,
						22.0
					],
					"outlettype": [
						""
					],
					"text": "prepend drift"
				}
			},
			{
				"box": {
					"id": "obj-17",
					"maxclass": "panel",
					"numinlets": 1,
					"numoutlets": 0,
					"patching_rect": [
						1300.0,
						70.0,
						40.0,
						20.0
					],
					"presentation": 1,
					"presentation_rect": [
						12.0,
						186.0,
						520.0,
						116.0
					],
					"bgcolor": [
						0.13,
						0.13,
						0.15,
						1.0
					],
					"rounded": 6,
					"background": 1
				}
			},
			{
				"box": {
					"id": "obj-18",
					"maxclass": "comment",
					"numinlets": 1,
					"numoutlets": 0,
					"patching_rect": [
						1350.0,
						70.0,
						400.0,
						20.0
					],
					"text": "GRAINS",
					"presentation": 1,
					"presentation_rect": [
						20.0,
						190.0,
						500.0,
						18.0
					],
					"fontsize": 11.0,
					"textcolor": [
						0.95,
						0.55,
						0.15,
						1.0
					],
					"fontface": 1
				}
			},
			{
				"box": {
					"id": "obj-19",
					"maxclass": "live.dial",
					"numinlets": 1,
					"numoutlets": 2,
					"patching_rect": [
						40.0,
						150.0,
						44.0,
						48.0
					],
					"outlettype": [
						"",
						"float"
					],
					"presentation": 1,
					"presentation_rect": [
						22.0,
						212.0,
						56.0,
						82.0
					],
					"parameter_enable": 1,
					"varname": "overlap",
					"saved_attribute_attributes": {
						"valueof": {
							"parameter_longname": "ratchet_rate_overlap",
							"parameter_shortname": "OVERLAP",
							"parameter_type": 0,
							"parameter_mmin": 0.1,
							"parameter_mmax": 2.5,
							"parameter_initial": [
								1.0
							],
							"parameter_initial_enable": 1,
							"parameter_unitstyle": 1,
							"parameter_exponent": 1.0
						}
					}
				}
			},
			{
				"box": {
					"id": "obj-20",
					"maxclass": "newobj",
					"numinlets": 2,
					"numoutlets": 1,
					"patching_rect": [
						40.0,
						212.0,
						110.0,
						22.0
					],
					"outlettype": [
						""
					],
					"text": "prepend overlap"
				}
			},
			{
				"box": {
					"id": "obj-21",
					"maxclass": "live.dial",
					"numinlets": 1,
					"numoutlets": 2,
					"patching_rect": [
						160.0,
						150.0,
						44.0,
						48.0
					],
					"outlettype": [
						"",
						"float"
					],
					"presentation": 1,
					"presentation_rect": [
						122.0,
						212.0,
						56.0,
						82.0
					],
					"parameter_enable": 1,
					"varname": "peak",
					"saved_attribute_attributes": {
						"valueof": {
							"parameter_longname": "ratchet_rate_peak",
							"parameter_shortname": "PEAK",
							"parameter_type": 0,
							"parameter_mmin": 0.0,
							"parameter_mmax": 12.0,
							"parameter_initial": [
								4.0
							],
							"parameter_initial_enable": 1,
							"parameter_unitstyle": 1,
							"parameter_exponent": 1.0
						}
					}
				}
			},
			{
				"box": {
					"id": "obj-22",
					"maxclass": "newobj",
					"numinlets": 2,
					"numoutlets": 1,
					"patching_rect": [
						160.0,
						212.0,
						110.0,
						22.0
					],
					"outlettype": [
						""
					],
					"text": "prepend peak"
				}
			},
			{
				"box": {
					"id": "obj-23",
					"maxclass": "live.dial",
					"numinlets": 1,
					"numoutlets": 2,
					"patching_rect": [
						280.0,
						150.0,
						44.0,
						48.0
					],
					"outlettype": [
						"",
						"float"
					],
					"presentation": 1,
					"presentation_rect": [
						222.0,
						212.0,
						56.0,
						82.0
					],
					"parameter_enable": 1,
					"varname": "metalamt",
					"saved_attribute_attributes": {
						"valueof": {
							"parameter_longname": "ratchet_rate_metalamt",
							"parameter_shortname": "METAL",
							"parameter_type": 0,
							"parameter_mmin": 0.0,
							"parameter_mmax": 1.0,
							"parameter_initial": [
								0.85
							],
							"parameter_initial_enable": 1,
							"parameter_unitstyle": 1,
							"parameter_exponent": 1.0
						}
					}
				}
			},
			{
				"box": {
					"id": "obj-24",
					"maxclass": "newobj",
					"numinlets": 2,
					"numoutlets": 1,
					"patching_rect": [
						280.0,
						212.0,
						110.0,
						22.0
					],
					"outlettype": [
						""
					],
					"text": "prepend metalamt"
				}
			},
			{
				"box": {
					"id": "obj-25",
					"maxclass": "live.dial",
					"numinlets": 1,
					"numoutlets": 2,
					"patching_rect": [
						400.0,
						150.0,
						44.0,
						48.0
					],
					"outlettype": [
						"",
						"float"
					],
					"presentation": 1,
					"presentation_rect": [
						322.0,
						212.0,
						56.0,
						82.0
					],
					"parameter_enable": 1,
					"varname": "bright",
					"saved_attribute_attributes": {
						"valueof": {
							"parameter_longname": "ratchet_rate_bright",
							"parameter_shortname": "BRIGHT",
							"parameter_type": 0,
							"parameter_mmin": 0.0,
							"parameter_mmax": 1.0,
							"parameter_initial": [
								0.5
							],
							"parameter_initial_enable": 1,
							"parameter_unitstyle": 1,
							"parameter_exponent": 1.0
						}
					}
				}
			},
			{
				"box": {
					"id": "obj-26",
					"maxclass": "newobj",
					"numinlets": 2,
					"numoutlets": 1,
					"patching_rect": [
						400.0,
						212.0,
						110.0,
						22.0
					],
					"outlettype": [
						""
					],
					"text": "prepend bright"
				}
			},
			{
				"box": {
					"id": "obj-27",
					"maxclass": "live.dial",
					"numinlets": 1,
					"numoutlets": 2,
					"patching_rect": [
						520.0,
						150.0,
						44.0,
						48.0
					],
					"outlettype": [
						"",
						"float"
					],
					"presentation": 1,
					"presentation_rect": [
						422.0,
						212.0,
						56.0,
						82.0
					],
					"parameter_enable": 1,
					"varname": "bodyamt",
					"saved_attribute_attributes": {
						"valueof": {
							"parameter_longname": "ratchet_rate_bodyamt",
							"parameter_shortname": "BODY",
							"parameter_type": 0,
							"parameter_mmin": 0.0,
							"parameter_mmax": 1.0,
							"parameter_initial": [
								0.8
							],
							"parameter_initial_enable": 1,
							"parameter_unitstyle": 1,
							"parameter_exponent": 1.0
						}
					}
				}
			},
			{
				"box": {
					"id": "obj-28",
					"maxclass": "newobj",
					"numinlets": 2,
					"numoutlets": 1,
					"patching_rect": [
						520.0,
						212.0,
						110.0,
						22.0
					],
					"outlettype": [
						""
					],
					"text": "prepend bodyamt"
				}
			},
			{
				"box": {
					"id": "obj-29",
					"maxclass": "panel",
					"numinlets": 1,
					"numoutlets": 0,
					"patching_rect": [
						1300.0,
						100.0,
						40.0,
						20.0
					],
					"presentation": 1,
					"presentation_rect": [
						12.0,
						310.0,
						520.0,
						116.0
					],
					"bgcolor": [
						0.13,
						0.13,
						0.15,
						1.0
					],
					"rounded": 6,
					"background": 1
				}
			},
			{
				"box": {
					"id": "obj-30",
					"maxclass": "comment",
					"numinlets": 1,
					"numoutlets": 0,
					"patching_rect": [
						1350.0,
						100.0,
						400.0,
						20.0
					],
					"text": "PLUCK_BASS",
					"presentation": 1,
					"presentation_rect": [
						20.0,
						314.0,
						500.0,
						18.0
					],
					"fontsize": 11.0,
					"textcolor": [
						0.95,
						0.55,
						0.15,
						1.0
					],
					"fontface": 1
				}
			},
			{
				"box": {
					"id": "obj-31",
					"maxclass": "live.dial",
					"numinlets": 1,
					"numoutlets": 2,
					"patching_rect": [
						40.0,
						260.0,
						44.0,
						48.0
					],
					"outlettype": [
						"",
						"float"
					],
					"presentation": 1,
					"presentation_rect": [
						22.0,
						336.0,
						56.0,
						82.0
					],
					"parameter_enable": 1,
					"varname": "bassnote",
					"saved_attribute_attributes": {
						"valueof": {
							"parameter_longname": "ratchet_rate_bassnote",
							"parameter_shortname": "NOTE",
							"parameter_type": 0,
							"parameter_mmin": 12.0,
							"parameter_mmax": 72.0,
							"parameter_initial": [
								35.0
							],
							"parameter_initial_enable": 1,
							"parameter_unitstyle": 8,
							"parameter_exponent": 1.0
						}
					}
				}
			},
			{
				"box": {
					"id": "obj-32",
					"maxclass": "newobj",
					"numinlets": 2,
					"numoutlets": 1,
					"patching_rect": [
						40.0,
						322.0,
						110.0,
						22.0
					],
					"outlettype": [
						""
					],
					"text": "prepend bassnote"
				}
			},
			{
				"box": {
					"id": "obj-33",
					"maxclass": "live.dial",
					"numinlets": 1,
					"numoutlets": 2,
					"patching_rect": [
						160.0,
						260.0,
						44.0,
						48.0
					],
					"outlettype": [
						"",
						"float"
					],
					"presentation": 1,
					"presentation_rect": [
						122.0,
						336.0,
						56.0,
						82.0
					],
					"parameter_enable": 1,
					"varname": "pluckamt",
					"saved_attribute_attributes": {
						"valueof": {
							"parameter_longname": "ratchet_rate_pluckamt",
							"parameter_shortname": "PLUCK",
							"parameter_type": 0,
							"parameter_mmin": 0.0,
							"parameter_mmax": 1.0,
							"parameter_initial": [
								0.5
							],
							"parameter_initial_enable": 1,
							"parameter_unitstyle": 1,
							"parameter_exponent": 1.0
						}
					}
				}
			},
			{
				"box": {
					"id": "obj-34",
					"maxclass": "newobj",
					"numinlets": 2,
					"numoutlets": 1,
					"patching_rect": [
						160.0,
						322.0,
						110.0,
						22.0
					],
					"outlettype": [
						""
					],
					"text": "prepend pluckamt"
				}
			},
			{
				"box": {
					"id": "obj-35",
					"maxclass": "live.dial",
					"numinlets": 1,
					"numoutlets": 2,
					"patching_rect": [
						280.0,
						260.0,
						44.0,
						48.0
					],
					"outlettype": [
						"",
						"float"
					],
					"presentation": 1,
					"presentation_rect": [
						222.0,
						336.0,
						56.0,
						82.0
					],
					"parameter_enable": 1,
					"varname": "basscut",
					"saved_attribute_attributes": {
						"valueof": {
							"parameter_longname": "ratchet_rate_basscut",
							"parameter_shortname": "CUTOFF",
							"parameter_type": 0,
							"parameter_mmin": 100.0,
							"parameter_mmax": 8000.0,
							"parameter_initial": [
								900.0
							],
							"parameter_initial_enable": 1,
							"parameter_unitstyle": 3,
							"parameter_exponent": 3.0
						}
					}
				}
			},
			{
				"box": {
					"id": "obj-36",
					"maxclass": "newobj",
					"numinlets": 2,
					"numoutlets": 1,
					"patching_rect": [
						280.0,
						322.0,
						110.0,
						22.0
					],
					"outlettype": [
						""
					],
					"text": "prepend basscut"
				}
			},
			{
				"box": {
					"id": "obj-37",
					"maxclass": "live.dial",
					"numinlets": 1,
					"numoutlets": 2,
					"patching_rect": [
						400.0,
						260.0,
						44.0,
						48.0
					],
					"outlettype": [
						"",
						"float"
					],
					"presentation": 1,
					"presentation_rect": [
						322.0,
						336.0,
						56.0,
						82.0
					],
					"parameter_enable": 1,
					"varname": "bassdecay",
					"saved_attribute_attributes": {
						"valueof": {
							"parameter_longname": "ratchet_rate_bassdecay",
							"parameter_shortname": "DECAY",
							"parameter_type": 0,
							"parameter_mmin": 10.0,
							"parameter_mmax": 1000.0,
							"parameter_initial": [
								70.0
							],
							"parameter_initial_enable": 1,
							"parameter_unitstyle": 2,
							"parameter_exponent": 3.0
						}
					}
				}
			},
			{
				"box": {
					"id": "obj-38",
					"maxclass": "newobj",
					"numinlets": 2,
					"numoutlets": 1,
					"patching_rect": [
						400.0,
						322.0,
						110.0,
						22.0
					],
					"outlettype": [
						""
					],
					"text": "prepend bassdecay"
				}
			},
			{
				"box": {
					"id": "obj-39",
					"maxclass": "live.dial",
					"numinlets": 1,
					"numoutlets": 2,
					"patching_rect": [
						520.0,
						260.0,
						44.0,
						48.0
					],
					"outlettype": [
						"",
						"float"
					],
					"presentation": 1,
					"presentation_rect": [
						422.0,
						336.0,
						56.0,
						82.0
					],
					"parameter_enable": 1,
					"varname": "bassbend",
					"saved_attribute_attributes": {
						"valueof": {
							"parameter_longname": "ratchet_rate_bassbend",
							"parameter_shortname": "BEND",
							"parameter_type": 0,
							"parameter_mmin": -12.0,
							"parameter_mmax": 12.0,
							"parameter_initial": [
								1.8
							],
							"parameter_initial_enable": 1,
							"parameter_unitstyle": 7,
							"parameter_exponent": 1.0
						}
					}
				}
			},
			{
				"box": {
					"id": "obj-40",
					"maxclass": "newobj",
					"numinlets": 2,
					"numoutlets": 1,
					"patching_rect": [
						520.0,
						322.0,
						110.0,
						22.0
					],
					"outlettype": [
						""
					],
					"text": "prepend bassbend"
				}
			},
			{
				"box": {
					"id": "obj-41",
					"maxclass": "panel",
					"numinlets": 1,
					"numoutlets": 0,
					"patching_rect": [
						1300.0,
						130.0,
						40.0,
						20.0
					],
					"presentation": 1,
					"presentation_rect": [
						12.0,
						434.0,
						520.0,
						116.0
					],
					"bgcolor": [
						0.13,
						0.13,
						0.15,
						1.0
					],
					"rounded": 6,
					"background": 1
				}
			},
			{
				"box": {
					"id": "obj-42",
					"maxclass": "comment",
					"numinlets": 1,
					"numoutlets": 0,
					"patching_rect": [
						1350.0,
						130.0,
						400.0,
						20.0
					],
					"text": "DRUMS OUT",
					"presentation": 1,
					"presentation_rect": [
						20.0,
						438.0,
						500.0,
						18.0
					],
					"fontsize": 11.0,
					"textcolor": [
						0.95,
						0.55,
						0.15,
						1.0
					],
					"fontface": 1
				}
			},
			{
				"box": {
					"id": "obj-43",
					"maxclass": "live.dial",
					"numinlets": 1,
					"numoutlets": 2,
					"patching_rect": [
						40.0,
						370.0,
						44.0,
						48.0
					],
					"outlettype": [
						"",
						"float"
					],
					"presentation": 1,
					"presentation_rect": [
						78.0,
						460.0,
						56.0,
						82.0
					],
					"parameter_enable": 1,
					"varname": "kicklvl",
					"saved_attribute_attributes": {
						"valueof": {
							"parameter_longname": "ratchet_rate_kicklvl",
							"parameter_shortname": "KICK",
							"parameter_type": 0,
							"parameter_mmin": 0.0,
							"parameter_mmax": 1.5,
							"parameter_initial": [
								0.0
							],
							"parameter_initial_enable": 1,
							"parameter_unitstyle": 1,
							"parameter_exponent": 1.0
						}
					}
				}
			},
			{
				"box": {
					"id": "obj-44",
					"maxclass": "newobj",
					"numinlets": 2,
					"numoutlets": 1,
					"patching_rect": [
						40.0,
						432.0,
						110.0,
						22.0
					],
					"outlettype": [
						""
					],
					"text": "prepend kicklvl"
				}
			},
			{
				"box": {
					"id": "obj-45",
					"maxclass": "live.dial",
					"numinlets": 1,
					"numoutlets": 2,
					"patching_rect": [
						160.0,
						370.0,
						44.0,
						48.0
					],
					"outlettype": [
						"",
						"float"
					],
					"presentation": 1,
					"presentation_rect": [
						142.0,
						460.0,
						56.0,
						82.0
					],
					"parameter_enable": 1,
					"varname": "clicklvl",
					"saved_attribute_attributes": {
						"valueof": {
							"parameter_longname": "ratchet_rate_clicklvl",
							"parameter_shortname": "CLICK",
							"parameter_type": 0,
							"parameter_mmin": 0.0,
							"parameter_mmax": 1.5,
							"parameter_initial": [
								0.9
							],
							"parameter_initial_enable": 1,
							"parameter_unitstyle": 1,
							"parameter_exponent": 1.0
						}
					}
				}
			},
			{
				"box": {
					"id": "obj-46",
					"maxclass": "newobj",
					"numinlets": 2,
					"numoutlets": 1,
					"patching_rect": [
						160.0,
						432.0,
						110.0,
						22.0
					],
					"outlettype": [
						""
					],
					"text": "prepend clicklvl"
				}
			},
			{
				"box": {
					"id": "obj-47",
					"maxclass": "live.dial",
					"numinlets": 1,
					"numoutlets": 2,
					"patching_rect": [
						280.0,
						370.0,
						44.0,
						48.0
					],
					"outlettype": [
						"",
						"float"
					],
					"presentation": 1,
					"presentation_rect": [
						206.0,
						460.0,
						56.0,
						82.0
					],
					"parameter_enable": 1,
					"varname": "snarelvl",
					"saved_attribute_attributes": {
						"valueof": {
							"parameter_longname": "ratchet_rate_snarelvl",
							"parameter_shortname": "SNARE",
							"parameter_type": 0,
							"parameter_mmin": 0.0,
							"parameter_mmax": 1.5,
							"parameter_initial": [
								0.6
							],
							"parameter_initial_enable": 1,
							"parameter_unitstyle": 1,
							"parameter_exponent": 1.0
						}
					}
				}
			},
			{
				"box": {
					"id": "obj-48",
					"maxclass": "newobj",
					"numinlets": 2,
					"numoutlets": 1,
					"patching_rect": [
						280.0,
						432.0,
						110.0,
						22.0
					],
					"outlettype": [
						""
					],
					"text": "prepend snarelvl"
				}
			},
			{
				"box": {
					"id": "obj-49",
					"maxclass": "live.dial",
					"numinlets": 1,
					"numoutlets": 2,
					"patching_rect": [
						400.0,
						370.0,
						44.0,
						48.0
					],
					"outlettype": [
						"",
						"float"
					],
					"presentation": 1,
					"presentation_rect": [
						270.0,
						460.0,
						56.0,
						82.0
					],
					"parameter_enable": 1,
					"varname": "drumlvl",
					"saved_attribute_attributes": {
						"valueof": {
							"parameter_longname": "ratchet_rate_drumlvl",
							"parameter_shortname": "DRUMS",
							"parameter_type": 0,
							"parameter_mmin": 0.0,
							"parameter_mmax": 2.0,
							"parameter_initial": [
								0.8
							],
							"parameter_initial_enable": 1,
							"parameter_unitstyle": 1,
							"parameter_exponent": 1.0
						}
					}
				}
			},
			{
				"box": {
					"id": "obj-50",
					"maxclass": "newobj",
					"numinlets": 2,
					"numoutlets": 1,
					"patching_rect": [
						400.0,
						432.0,
						110.0,
						22.0
					],
					"outlettype": [
						""
					],
					"text": "prepend drumlvl"
				}
			},
			{
				"box": {
					"id": "obj-51",
					"maxclass": "live.dial",
					"numinlets": 1,
					"numoutlets": 2,
					"patching_rect": [
						520.0,
						370.0,
						44.0,
						48.0
					],
					"outlettype": [
						"",
						"float"
					],
					"presentation": 1,
					"presentation_rect": [
						334.0,
						460.0,
						56.0,
						82.0
					],
					"parameter_enable": 1,
					"varname": "synthlvl",
					"saved_attribute_attributes": {
						"valueof": {
							"parameter_longname": "ratchet_rate_synthlvl",
							"parameter_shortname": "SYNTH",
							"parameter_type": 0,
							"parameter_mmin": 0.0,
							"parameter_mmax": 2.0,
							"parameter_initial": [
								0.8
							],
							"parameter_initial_enable": 1,
							"parameter_unitstyle": 1,
							"parameter_exponent": 1.0
						}
					}
				}
			},
			{
				"box": {
					"id": "obj-52",
					"maxclass": "newobj",
					"numinlets": 2,
					"numoutlets": 1,
					"patching_rect": [
						520.0,
						432.0,
						110.0,
						22.0
					],
					"outlettype": [
						""
					],
					"text": "prepend synthlvl"
				}
			},
			{
				"box": {
					"id": "obj-53",
					"maxclass": "live.dial",
					"numinlets": 1,
					"numoutlets": 2,
					"patching_rect": [
						640.0,
						370.0,
						44.0,
						48.0
					],
					"outlettype": [
						"",
						"float"
					],
					"presentation": 1,
					"presentation_rect": [
						398.0,
						460.0,
						56.0,
						82.0
					],
					"parameter_enable": 1,
					"varname": "drive",
					"saved_attribute_attributes": {
						"valueof": {
							"parameter_longname": "ratchet_rate_drive",
							"parameter_shortname": "DRIVE",
							"parameter_type": 0,
							"parameter_mmin": 0.0,
							"parameter_mmax": 1.0,
							"parameter_initial": [
								0.15
							],
							"parameter_initial_enable": 1,
							"parameter_unitstyle": 1,
							"parameter_exponent": 1.0
						}
					}
				}
			},
			{
				"box": {
					"id": "obj-54",
					"maxclass": "newobj",
					"numinlets": 2,
					"numoutlets": 1,
					"patching_rect": [
						640.0,
						432.0,
						110.0,
						22.0
					],
					"outlettype": [
						""
					],
					"text": "prepend drive"
				}
			},
			{
				"box": {
					"id": "obj-55",
					"maxclass": "live.dial",
					"numinlets": 1,
					"numoutlets": 2,
					"patching_rect": [
						760.0,
						370.0,
						44.0,
						48.0
					],
					"outlettype": [
						"",
						"float"
					],
					"presentation": 1,
					"presentation_rect": [
						462.0,
						460.0,
						56.0,
						82.0
					],
					"parameter_enable": 1,
					"varname": "master",
					"saved_attribute_attributes": {
						"valueof": {
							"parameter_longname": "ratchet_rate_master",
							"parameter_shortname": "MASTER",
							"parameter_type": 0,
							"parameter_mmin": 0.0,
							"parameter_mmax": 1.0,
							"parameter_initial": [
								0.8
							],
							"parameter_initial_enable": 1,
							"parameter_unitstyle": 1,
							"parameter_exponent": 1.0
						}
					}
				}
			},
			{
				"box": {
					"id": "obj-56",
					"maxclass": "newobj",
					"numinlets": 2,
					"numoutlets": 1,
					"patching_rect": [
						760.0,
						432.0,
						110.0,
						22.0
					],
					"outlettype": [
						""
					],
					"text": "prepend master"
				}
			},
			{
				"box": {
					"id": "obj-57",
					"maxclass": "live.toggle",
					"numinlets": 1,
					"numoutlets": 1,
					"patching_rect": [
						900.0,
						370.0,
						24.0,
						24.0
					],
					"outlettype": [
						""
					],
					"presentation": 1,
					"presentation_rect": [
						24.0,
						478.0,
						30.0,
						30.0
					],
					"parameter_enable": 1,
					"varname": "drums",
					"saved_attribute_attributes": {
						"valueof": {
							"parameter_longname": "ratchet_rate_drums",
							"parameter_shortname": "DRUMS",
							"parameter_type": 2,
							"parameter_mmax": 1.0,
							"parameter_enum": [
								"off",
								"on"
							],
							"parameter_initial": [
								1.0
							],
							"parameter_initial_enable": 1
						}
					}
				}
			},
			{
				"box": {
					"id": "obj-58",
					"maxclass": "comment",
					"numinlets": 1,
					"numoutlets": 0,
					"patching_rect": [
						930.0,
						370.0,
						30.0,
						20.0
					],
					"text": "ON",
					"presentation": 1,
					"presentation_rect": [
						30.0,
						512.0,
						40.0,
						18.0
					],
					"fontsize": 10.0,
					"textcolor": [
						0.8,
						0.8,
						0.8,
						1.0
					]
				}
			},
			{
				"box": {
					"id": "obj-59",
					"maxclass": "newobj",
					"numinlets": 2,
					"numoutlets": 1,
					"patching_rect": [
						900.0,
						410.0,
						100.0,
						22.0
					],
					"outlettype": [
						""
					],
					"text": "prepend drums"
				}
			},
			{
				"box": {
					"id": "obj-60",
					"maxclass": "newobj",
					"numinlets": 1,
					"numoutlets": 1,
					"patching_rect": [
						40.0,
						500.0,
						60.0,
						22.0
					],
					"outlettype": [
						"bang"
					],
					"text": "loadbang"
				}
			},
			{
				"box": {
					"id": "obj-61",
					"maxclass": "button",
					"numinlets": 1,
					"numoutlets": 1,
					"patching_rect": [
						110.0,
						500.0,
						24.0,
						24.0
					],
					"outlettype": [
						"bang"
					],
					"presentation": 1,
					"presentation_rect": [
						556.0,
						588.0,
						28.0,
						28.0
					]
				}
			},
			{
				"box": {
					"id": "obj-62",
					"maxclass": "comment",
					"numinlets": 1,
					"numoutlets": 0,
					"patching_rect": [
						140.0,
						500.0,
						60.0,
						20.0
					],
					"text": "REGEN  new seed",
					"presentation": 1,
					"presentation_rect": [
						588.0,
						594.0,
						100.0,
						18.0
					],
					"fontsize": 10.0,
					"textcolor": [
						0.8,
						0.8,
						0.8,
						1.0
					]
				}
			},
			{
				"box": {
					"id": "obj-63",
					"maxclass": "newobj",
					"numinlets": 2,
					"numoutlets": 1,
					"patching_rect": [
						40.0,
						530.0,
						100.0,
						22.0
					],
					"outlettype": [
						""
					],
					"text": "random 1000000"
				}
			},
			{
				"box": {
					"id": "obj-64",
					"maxclass": "newobj",
					"numinlets": 2,
					"numoutlets": 1,
					"patching_rect": [
						150.0,
						530.0,
						90.0,
						22.0
					],
					"outlettype": [
						""
					],
					"text": "prepend seed"
				}
			},
			{
				"box": {
					"id": "obj-65",
					"maxclass": "newobj",
					"numinlets": 2,
					"numoutlets": 0,
					"patching_rect": [
						40.0,
						700.0,
						60.0,
						22.0
					],
					"outlettype": [],
					"text": "dac~ 1 2"
				}
			},
			{
				"box": {
					"id": "obj-66",
					"maxclass": "ezdac~",
					"numinlets": 2,
					"numoutlets": 0,
					"patching_rect": [
						120.0,
						700.0,
						45.0,
						45.0
					],
					"presentation": 1,
					"presentation_rect": [
						990.0,
						10.0,
						45.0,
						45.0
					]
				}
			},
			{
				"box": {
					"id": "obj-67",
					"maxclass": "newobj",
					"numinlets": 2,
					"numoutlets": 1,
					"patching_rect": [
						300.0,
						640.0,
						40.0,
						22.0
					],
					"outlettype": [
						"signal"
					],
					"text": "+~"
				}
			},
			{
				"box": {
					"id": "obj-68",
					"maxclass": "newobj",
					"numinlets": 2,
					"numoutlets": 1,
					"patching_rect": [
						300.0,
						670.0,
						50.0,
						22.0
					],
					"outlettype": [
						"signal"
					],
					"text": "*~ 0.5"
				}
			},
			{
				"box": {
					"id": "obj-69",
					"maxclass": "panel",
					"numinlets": 1,
					"numoutlets": 0,
					"patching_rect": [
						400.0,
						640.0,
						40.0,
						20.0
					],
					"presentation": 1,
					"presentation_rect": [
						544.0,
						62.0,
						504.0,
						196.0
					],
					"bgcolor": [
						0.13,
						0.13,
						0.15,
						1.0
					],
					"rounded": 6,
					"background": 1
				}
			},
			{
				"box": {
					"id": "obj-70",
					"maxclass": "comment",
					"numinlets": 1,
					"numoutlets": 0,
					"patching_rect": [
						400.0,
						670.0,
						120.0,
						20.0
					],
					"text": "OSCILLOSCOPE",
					"presentation": 1,
					"presentation_rect": [
						552.0,
						66.0,
						200.0,
						18.0
					],
					"fontsize": 11.0,
					"textcolor": [
						0.95,
						0.55,
						0.15,
						1.0
					],
					"fontface": 1
				}
			},
			{
				"box": {
					"id": "obj-71",
					"maxclass": "scope~",
					"numinlets": 2,
					"numoutlets": 0,
					"patching_rect": [
						400.0,
						700.0,
						240.0,
						120.0
					],
					"presentation": 1,
					"presentation_rect": [
						552.0,
						86.0,
						488.0,
						164.0
					],
					"calccount": 64,
					"bufsize": 128,
					"fgcolor": [
						0.95,
						0.55,
						0.15,
						1.0
					],
					"bgcolor": [
						0.05,
						0.05,
						0.06,
						1.0
					],
					"gridcolor": [
						0.25,
						0.25,
						0.28,
						1.0
					],
					"range": [
						-1.0,
						1.0
					]
				}
			},
			{
				"box": {
					"id": "obj-72",
					"maxclass": "panel",
					"numinlets": 1,
					"numoutlets": 0,
					"patching_rect": [
						660.0,
						640.0,
						40.0,
						20.0
					],
					"presentation": 1,
					"presentation_rect": [
						544.0,
						264.0,
						504.0,
						188.0
					],
					"bgcolor": [
						0.13,
						0.13,
						0.15,
						1.0
					],
					"rounded": 6,
					"background": 1
				}
			},
			{
				"box": {
					"id": "obj-73",
					"maxclass": "comment",
					"numinlets": 1,
					"numoutlets": 0,
					"patching_rect": [
						660.0,
						670.0,
						120.0,
						20.0
					],
					"text": "SPECTROSCOPE",
					"presentation": 1,
					"presentation_rect": [
						552.0,
						268.0,
						200.0,
						18.0
					],
					"fontsize": 11.0,
					"textcolor": [
						0.95,
						0.55,
						0.15,
						1.0
					],
					"fontface": 1
				}
			},
			{
				"box": {
					"id": "obj-74",
					"maxclass": "spectroscope~",
					"numinlets": 2,
					"numoutlets": 0,
					"patching_rect": [
						660.0,
						700.0,
						240.0,
						120.0
					],
					"presentation": 1,
					"presentation_rect": [
						552.0,
						288.0,
						488.0,
						156.0
					],
					"logfreq": 1,
					"logamp": 1,
					"domain": [
						30.0,
						20000.0
					],
					"fgcolor": [
						0.95,
						0.55,
						0.15,
						1.0
					],
					"bgcolor": [
						0.05,
						0.05,
						0.06,
						1.0
					]
				}
			},
			{
				"box": {
					"id": "obj-75",
					"maxclass": "newobj",
					"numinlets": 2,
					"numoutlets": 1,
					"patching_rect": [
						40.0,
						600.0,
						80.0,
						22.0
					],
					"outlettype": [
						"float"
					],
					"text": "snapshot~ 40"
				}
			},
			{
				"box": {
					"id": "obj-76",
					"maxclass": "newobj",
					"numinlets": 2,
					"numoutlets": 1,
					"patching_rect": [
						160.0,
						600.0,
						80.0,
						22.0
					],
					"outlettype": [
						"float"
					],
					"text": "snapshot~ 40"
				}
			},
			{
				"box": {
					"id": "obj-77",
					"maxclass": "panel",
					"numinlets": 1,
					"numoutlets": 0,
					"patching_rect": [
						40.0,
						760.0,
						40.0,
						20.0
					],
					"presentation": 1,
					"presentation_rect": [
						544.0,
						458.0,
						504.0,
						110.0
					],
					"bgcolor": [
						0.13,
						0.13,
						0.15,
						1.0
					],
					"rounded": 6,
					"background": 1
				}
			},
			{
				"box": {
					"id": "obj-78",
					"maxclass": "comment",
					"numinlets": 1,
					"numoutlets": 0,
					"patching_rect": [
						40.0,
						790.0,
						60.0,
						20.0
					],
					"text": "NOW",
					"presentation": 1,
					"presentation_rect": [
						552.0,
						462.0,
						200.0,
						18.0
					],
					"fontsize": 11.0,
					"textcolor": [
						0.95,
						0.55,
						0.15,
						1.0
					],
					"fontface": 1
				}
			},
			{
				"box": {
					"id": "obj-79",
					"maxclass": "flonum",
					"numinlets": 1,
					"numoutlets": 2,
					"patching_rect": [
						40.0,
						640.0,
						70.0,
						22.0
					],
					"outlettype": [
						"",
						"bang"
					],
					"presentation": 1,
					"presentation_rect": [
						556.0,
						488.0,
						90.0,
						26.0
					],
					"fontsize": 16.0,
					"format": 6,
					"triangle": 0,
					"numdecimalplaces": 1
				}
			},
			{
				"box": {
					"id": "obj-80",
					"maxclass": "comment",
					"numinlets": 1,
					"numoutlets": 0,
					"patching_rect": [
						40.0,
						820.0,
						80.0,
						20.0
					],
					"text": "interval ms",
					"presentation": 1,
					"presentation_rect": [
						556.0,
						516.0,
						90.0,
						18.0
					],
					"fontsize": 10.0,
					"textcolor": [
						0.7,
						0.7,
						0.7,
						1.0
					]
				}
			},
			{
				"box": {
					"id": "obj-81",
					"maxclass": "newobj",
					"numinlets": 2,
					"numoutlets": 1,
					"patching_rect": [
						130.0,
						640.0,
						60.0,
						22.0
					],
					"outlettype": [
						""
					],
					"text": "!/ 1000."
				}
			},
			{
				"box": {
					"id": "obj-82",
					"maxclass": "flonum",
					"numinlets": 1,
					"numoutlets": 2,
					"patching_rect": [
						130.0,
						680.0,
						70.0,
						22.0
					],
					"outlettype": [
						"",
						"bang"
					],
					"presentation": 1,
					"presentation_rect": [
						656.0,
						488.0,
						90.0,
						26.0
					],
					"fontsize": 16.0,
					"format": 6,
					"triangle": 0,
					"numdecimalplaces": 1
				}
			},
			{
				"box": {
					"id": "obj-83",
					"maxclass": "comment",
					"numinlets": 1,
					"numoutlets": 0,
					"patching_rect": [
						130.0,
						820.0,
						80.0,
						20.0
					],
					"text": "events / s",
					"presentation": 1,
					"presentation_rect": [
						656.0,
						516.0,
						90.0,
						18.0
					],
					"fontsize": 10.0,
					"textcolor": [
						0.7,
						0.7,
						0.7,
						1.0
					]
				}
			},
			{
				"box": {
					"id": "obj-84",
					"maxclass": "newobj",
					"numinlets": 2,
					"numoutlets": 1,
					"patching_rect": [
						160.0,
						640.0,
						30.0,
						22.0
					],
					"outlettype": [
						""
					],
					"text": "i"
				}
			},
			{
				"box": {
					"id": "obj-85",
					"maxclass": "newobj",
					"numinlets": 1,
					"numoutlets": 3,
					"patching_rect": [
						160.0,
						670.0,
						50.0,
						22.0
					],
					"outlettype": [
						"",
						"int",
						"int"
					],
					"text": "change"
				}
			},
			{
				"box": {
					"id": "obj-86",
					"maxclass": "newobj",
					"numinlets": 1,
					"numoutlets": 8,
					"patching_rect": [
						160.0,
						700.0,
						130.0,
						22.0
					],
					"outlettype": [
						"bang",
						"bang",
						"bang",
						"bang",
						"bang",
						"bang",
						"bang",
						""
					],
					"text": "sel 0 1 2 3 4 5 6"
				}
			},
			{
				"box": {
					"id": "obj-87",
					"maxclass": "newobj",
					"numinlets": 2,
					"numoutlets": 1,
					"patching_rect": [
						160.0,
						790.0,
						80.0,
						22.0
					],
					"outlettype": [
						""
					],
					"text": "prepend set"
				}
			},
			{
				"box": {
					"id": "obj-88",
					"maxclass": "message",
					"numinlets": 2,
					"numoutlets": 1,
					"patching_rect": [
						300.0,
						740.0,
						120.0,
						22.0
					],
					"outlettype": [
						""
					],
					"text": "STEADY 8ths"
				}
			},
			{
				"box": {
					"id": "obj-89",
					"maxclass": "message",
					"numinlets": 2,
					"numoutlets": 1,
					"patching_rect": [
						310.0,
						744.0,
						120.0,
						22.0
					],
					"outlettype": [
						""
					],
					"text": "RATCHET  fast"
				}
			},
			{
				"box": {
					"id": "obj-90",
					"maxclass": "message",
					"numinlets": 2,
					"numoutlets": 1,
					"patching_rect": [
						320.0,
						748.0,
						120.0,
						22.0
					],
					"outlettype": [
						""
					],
					"text": "DRAG  slow"
				}
			},
			{
				"box": {
					"id": "obj-91",
					"maxclass": "message",
					"numinlets": 2,
					"numoutlets": 1,
					"patching_rect": [
						330.0,
						752.0,
						120.0,
						22.0
					],
					"outlettype": [
						""
					],
					"text": "SKIP  swung"
				}
			},
			{
				"box": {
					"id": "obj-92",
					"maxclass": "message",
					"numinlets": 2,
					"numoutlets": 1,
					"patching_rect": [
						340.0,
						756.0,
						120.0,
						22.0
					],
					"outlettype": [
						""
					],
					"text": "BURST  very fast"
				}
			},
			{
				"box": {
					"id": "obj-93",
					"maxclass": "message",
					"numinlets": 2,
					"numoutlets": 1,
					"patching_rect": [
						350.0,
						760.0,
						120.0,
						22.0
					],
					"outlettype": [
						""
					],
					"text": "ACCEL"
				}
			},
			{
				"box": {
					"id": "obj-94",
					"maxclass": "message",
					"numinlets": 2,
					"numoutlets": 1,
					"patching_rect": [
						360.0,
						764.0,
						120.0,
						22.0
					],
					"outlettype": [
						""
					],
					"text": "DECEL"
				}
			},
			{
				"box": {
					"id": "obj-95",
					"maxclass": "message",
					"numinlets": 2,
					"numoutlets": 1,
					"patching_rect": [
						160.0,
						830.0,
						160.0,
						26.0
					],
					"outlettype": [
						""
					],
					"text": "STEADY 8ths",
					"presentation": 1,
					"presentation_rect": [
						760.0,
						488.0,
						280.0,
						26.0
					],
					"fontsize": 16.0
				}
			},
			{
				"box": {
					"id": "obj-96",
					"maxclass": "comment",
					"numinlets": 1,
					"numoutlets": 0,
					"patching_rect": [
						330.0,
						830.0,
						80.0,
						20.0
					],
					"text": "segment",
					"presentation": 1,
					"presentation_rect": [
						760.0,
						516.0,
						90.0,
						18.0
					],
					"fontsize": 10.0,
					"textcolor": [
						0.7,
						0.7,
						0.7,
						1.0
					]
				}
			},
			{
				"box": {
					"id": "obj-97",
					"maxclass": "panel",
					"numinlets": 1,
					"numoutlets": 0,
					"patching_rect": [
						40.0,
						880.0,
						40.0,
						20.0
					],
					"presentation": 1,
					"presentation_rect": [
						12.0,
						572.0,
						520.0,
						58.0
					],
					"bgcolor": [
						0.13,
						0.13,
						0.15,
						1.0
					],
					"rounded": 6,
					"background": 1
				}
			},
			{
				"box": {
					"id": "obj-98",
					"maxclass": "panel",
					"numinlets": 1,
					"numoutlets": 0,
					"patching_rect": [
						90.0,
						880.0,
						40.0,
						20.0
					],
					"presentation": 1,
					"presentation_rect": [
						544.0,
						574.0,
						504.0,
						56.0
					],
					"bgcolor": [
						0.13,
						0.13,
						0.15,
						1.0
					],
					"rounded": 6,
					"background": 1
				}
			},
			{
				"box": {
					"id": "obj-99",
					"maxclass": "button",
					"numinlets": 1,
					"numoutlets": 1,
					"patching_rect": [
						40.0,
						900.0,
						24.0,
						24.0
					],
					"outlettype": [
						"bang"
					],
					"presentation": 1,
					"presentation_rect": [
						740.0,
						588.0,
						28.0,
						28.0
					]
				}
			},
			{
				"box": {
					"id": "obj-100",
					"maxclass": "comment",
					"numinlets": 1,
					"numoutlets": 0,
					"patching_rect": [
						70.0,
						900.0,
						50.0,
						20.0
					],
					"text": "REC to file…",
					"presentation": 1,
					"presentation_rect": [
						772.0,
						594.0,
						90.0,
						18.0
					],
					"fontsize": 10.0,
					"textcolor": [
						0.8,
						0.8,
						0.8,
						1.0
					]
				}
			},
			{
				"box": {
					"id": "obj-101",
					"maxclass": "button",
					"numinlets": 1,
					"numoutlets": 1,
					"patching_rect": [
						130.0,
						900.0,
						24.0,
						24.0
					],
					"outlettype": [
						"bang"
					],
					"presentation": 1,
					"presentation_rect": [
						900.0,
						588.0,
						28.0,
						28.0
					]
				}
			},
			{
				"box": {
					"id": "obj-102",
					"maxclass": "comment",
					"numinlets": 1,
					"numoutlets": 0,
					"patching_rect": [
						160.0,
						900.0,
						50.0,
						20.0
					],
					"text": "STOP REC",
					"presentation": 1,
					"presentation_rect": [
						932.0,
						594.0,
						80.0,
						18.0
					],
					"fontsize": 10.0,
					"textcolor": [
						0.8,
						0.8,
						0.8,
						1.0
					]
				}
			},
			{
				"box": {
					"id": "obj-103",
					"maxclass": "newobj",
					"numinlets": 1,
					"numoutlets": 2,
					"patching_rect": [
						40.0,
						940.0,
						50.0,
						22.0
					],
					"outlettype": [
						"bang",
						"bang"
					],
					"text": "t b b"
				}
			},
			{
				"box": {
					"id": "obj-104",
					"maxclass": "message",
					"numinlets": 2,
					"numoutlets": 1,
					"patching_rect": [
						100.0,
						970.0,
						50.0,
						22.0
					],
					"outlettype": [
						""
					],
					"text": "open"
				}
			},
			{
				"box": {
					"id": "obj-105",
					"maxclass": "message",
					"numinlets": 2,
					"numoutlets": 1,
					"patching_rect": [
						40.0,
						970.0,
						30.0,
						22.0
					],
					"outlettype": [
						""
					],
					"text": "1"
				}
			},
			{
				"box": {
					"id": "obj-106",
					"maxclass": "message",
					"numinlets": 2,
					"numoutlets": 1,
					"patching_rect": [
						130.0,
						940.0,
						30.0,
						22.0
					],
					"outlettype": [
						""
					],
					"text": "0"
				}
			},
			{
				"box": {
					"id": "obj-107",
					"maxclass": "newobj",
					"numinlets": 2,
					"numoutlets": 1,
					"patching_rect": [
						40.0,
						1010.0,
						90.0,
						22.0
					],
					"outlettype": [
						"signal"
					],
					"text": "sfrecord~ 2"
				}
			},
			{
				"box": {
					"id": "obj-108",
					"maxclass": "newobj",
					"numinlets": 1,
					"numoutlets": 24,
					"patching_rect": [
						600.0,
						900.0,
						900.0,
						22.0
					],
					"outlettype": [
						"",
						"",
						"",
						"",
						"",
						"",
						"",
						"",
						"",
						"",
						"",
						"",
						"",
						"",
						"",
						"",
						"",
						"",
						"",
						"",
						"",
						"",
						"",
						""
					],
					"text": "route speed warp freeness flow drift overlap peak metalamt bright bodyamt bassnote pluckamt basscut bassdecay bassbend drums kicklvl clicklvl snarelvl drumlvl synthlvl drive master"
				}
			},
			{
				"box": {
					"id": "obj-109",
					"maxclass": "comment",
					"numinlets": 1,
					"numoutlets": 0,
					"patching_rect": [
						600.0,
						870.0,
						80.0,
						20.0
					],
					"text": "PRESETS",
					"presentation": 1,
					"presentation_rect": [
						20.0,
						576.0,
						100.0,
						18.0
					],
					"fontsize": 11.0,
					"textcolor": [
						0.95,
						0.55,
						0.15,
						1.0
					],
					"fontface": 1
				}
			},
			{
				"box": {
					"id": "obj-110",
					"maxclass": "textbutton",
					"numinlets": 1,
					"numoutlets": 3,
					"patching_rect": [
						600.0,
						830.0,
						100.0,
						24.0
					],
					"outlettype": [
						"",
						"",
						"int"
					],
					"text": "GABO",
					"presentation": 1,
					"presentation_rect": [
						20.0,
						598.0,
						96.0,
						26.0
					],
					"fontsize": 11.0,
					"bgcolor": [
						0.2,
						0.2,
						0.23,
						1.0
					],
					"textcolor": [
						0.95,
						0.95,
						0.95,
						1.0
					],
					"bgoncolor": [
						0.95,
						0.55,
						0.15,
						1.0
					],
					"rounded": 4.0
				}
			},
			{
				"box": {
					"id": "obj-111",
					"maxclass": "message",
					"numinlets": 2,
					"numoutlets": 1,
					"patching_rect": [
						600.0,
						860.0,
						100.0,
						22.0
					],
					"outlettype": [
						""
					],
					"text": "speed 1, warp 1, freeness 0, flow 1, drift 0.15, overlap 1, peak 4, metalamt 0.85, bright 0.5, bodyamt 0.8, bassnote 35, pluckamt 0.5, basscut 900, bassdecay 70, bassbend 1.8, drums 1, kicklvl 0, clicklvl 0.9, snarelvl 0.6, drumlvl 0.8, synthlvl 0.8, drive 0.15, master 0.8"
				}
			},
			{
				"box": {
					"id": "obj-112",
					"maxclass": "textbutton",
					"numinlets": 1,
					"numoutlets": 3,
					"patching_rect": [
						720.0,
						830.0,
						100.0,
						24.0
					],
					"outlettype": [
						"",
						"",
						"int"
					],
					"text": "INTRO",
					"presentation": 1,
					"presentation_rect": [
						122.0,
						598.0,
						96.0,
						26.0
					],
					"fontsize": 11.0,
					"bgcolor": [
						0.2,
						0.2,
						0.23,
						1.0
					],
					"textcolor": [
						0.95,
						0.95,
						0.95,
						1.0
					],
					"bgoncolor": [
						0.95,
						0.55,
						0.15,
						1.0
					],
					"rounded": 4.0
				}
			},
			{
				"box": {
					"id": "obj-113",
					"maxclass": "message",
					"numinlets": 2,
					"numoutlets": 1,
					"patching_rect": [
						720.0,
						860.0,
						100.0,
						22.0
					],
					"outlettype": [
						""
					],
					"text": "speed 1.4, warp 1, freeness 1, flow 0.3, drift 0.3, overlap 0.6, peak 1, metalamt 0.85, bright 0.5, bodyamt 0.8, bassnote 35, pluckamt 0.5, basscut 900, bassdecay 70, bassbend 1.8, drums 0, kicklvl 0, clicklvl 0.9, snarelvl 0.6, drumlvl 0.8, synthlvl 0.8, drive 0.15, master 0.8"
				}
			},
			{
				"box": {
					"id": "obj-114",
					"maxclass": "textbutton",
					"numinlets": 1,
					"numoutlets": 3,
					"patching_rect": [
						840.0,
						830.0,
						100.0,
						24.0
					],
					"outlettype": [
						"",
						"",
						"int"
					],
					"text": "BASIC KIT",
					"presentation": 1,
					"presentation_rect": [
						224.0,
						598.0,
						96.0,
						26.0
					],
					"fontsize": 11.0,
					"bgcolor": [
						0.2,
						0.2,
						0.23,
						1.0
					],
					"textcolor": [
						0.95,
						0.95,
						0.95,
						1.0
					],
					"bgoncolor": [
						0.95,
						0.55,
						0.15,
						1.0
					],
					"rounded": 4.0
				}
			},
			{
				"box": {
					"id": "obj-115",
					"maxclass": "message",
					"numinlets": 2,
					"numoutlets": 1,
					"patching_rect": [
						840.0,
						860.0,
						100.0,
						22.0
					],
					"outlettype": [
						""
					],
					"text": "speed 1, warp 1, freeness 0, flow 1, drift 0.15, overlap 1, peak 4, metalamt 0.85, bright 0.5, bodyamt 0.8, bassnote 35, pluckamt 0.5, basscut 900, bassdecay 70, bassbend 1.8, drums 1, kicklvl 0.7, clicklvl 0.9, snarelvl 0.7, drumlvl 0.8, synthlvl 0.8, drive 0.15, master 0.8"
				}
			},
			{
				"box": {
					"id": "obj-116",
					"maxclass": "textbutton",
					"numinlets": 1,
					"numoutlets": 3,
					"patching_rect": [
						960.0,
						830.0,
						100.0,
						24.0
					],
					"outlettype": [
						"",
						"",
						"int"
					],
					"text": "STEADY",
					"presentation": 1,
					"presentation_rect": [
						326.0,
						598.0,
						96.0,
						26.0
					],
					"fontsize": 11.0,
					"bgcolor": [
						0.2,
						0.2,
						0.23,
						1.0
					],
					"textcolor": [
						0.95,
						0.95,
						0.95,
						1.0
					],
					"bgoncolor": [
						0.95,
						0.55,
						0.15,
						1.0
					],
					"rounded": 4.0
				}
			},
			{
				"box": {
					"id": "obj-117",
					"maxclass": "message",
					"numinlets": 2,
					"numoutlets": 1,
					"patching_rect": [
						960.0,
						860.0,
						100.0,
						22.0
					],
					"outlettype": [
						""
					],
					"text": "speed 1, warp 0, freeness 0, flow 1, drift 0.15, overlap 1, peak 4, metalamt 0.85, bright 0.5, bodyamt 0.8, bassnote 35, pluckamt 0.5, basscut 900, bassdecay 70, bassbend 1.8, drums 1, kicklvl 0, clicklvl 0.9, snarelvl 0.6, drumlvl 0.8, synthlvl 0.8, drive 0.15, master 0.8"
				}
			},
			{
				"box": {
					"id": "obj-118",
					"maxclass": "textbutton",
					"numinlets": 1,
					"numoutlets": 3,
					"patching_rect": [
						1080.0,
						830.0,
						100.0,
						24.0
					],
					"outlettype": [
						"",
						"",
						"int"
					],
					"text": "WILD",
					"presentation": 1,
					"presentation_rect": [
						428.0,
						598.0,
						96.0,
						26.0
					],
					"fontsize": 11.0,
					"bgcolor": [
						0.2,
						0.2,
						0.23,
						1.0
					],
					"textcolor": [
						0.95,
						0.95,
						0.95,
						1.0
					],
					"bgoncolor": [
						0.95,
						0.55,
						0.15,
						1.0
					],
					"rounded": 4.0
				}
			},
			{
				"box": {
					"id": "obj-119",
					"maxclass": "message",
					"numinlets": 2,
					"numoutlets": 1,
					"patching_rect": [
						1080.0,
						860.0,
						100.0,
						22.0
					],
					"outlettype": [
						""
					],
					"text": "speed 1.6, warp 1.8, freeness 0.5, flow 0.5, drift 0.5, overlap 1.4, peak 2, metalamt 0.85, bright 0.8, bodyamt 0.8, bassnote 35, pluckamt 0.5, basscut 900, bassdecay 70, bassbend 1.8, drums 1, kicklvl 0.5, clicklvl 0.9, snarelvl 0.6, drumlvl 0.8, synthlvl 0.8, drive 0.15, master 0.8"
				}
			}
		],
		"lines": [
			{
				"patchline": {
					"source": [
						"obj-7",
						0
					],
					"destination": [
						"obj-8",
						0
					]
				}
			},
			{
				"patchline": {
					"source": [
						"obj-8",
						0
					],
					"destination": [
						"obj-1",
						0
					]
				}
			},
			{
				"patchline": {
					"source": [
						"obj-9",
						0
					],
					"destination": [
						"obj-10",
						0
					]
				}
			},
			{
				"patchline": {
					"source": [
						"obj-10",
						0
					],
					"destination": [
						"obj-1",
						0
					]
				}
			},
			{
				"patchline": {
					"source": [
						"obj-11",
						0
					],
					"destination": [
						"obj-12",
						0
					]
				}
			},
			{
				"patchline": {
					"source": [
						"obj-12",
						0
					],
					"destination": [
						"obj-1",
						0
					]
				}
			},
			{
				"patchline": {
					"source": [
						"obj-13",
						0
					],
					"destination": [
						"obj-14",
						0
					]
				}
			},
			{
				"patchline": {
					"source": [
						"obj-14",
						0
					],
					"destination": [
						"obj-1",
						0
					]
				}
			},
			{
				"patchline": {
					"source": [
						"obj-15",
						0
					],
					"destination": [
						"obj-16",
						0
					]
				}
			},
			{
				"patchline": {
					"source": [
						"obj-16",
						0
					],
					"destination": [
						"obj-1",
						0
					]
				}
			},
			{
				"patchline": {
					"source": [
						"obj-19",
						0
					],
					"destination": [
						"obj-20",
						0
					]
				}
			},
			{
				"patchline": {
					"source": [
						"obj-20",
						0
					],
					"destination": [
						"obj-1",
						0
					]
				}
			},
			{
				"patchline": {
					"source": [
						"obj-21",
						0
					],
					"destination": [
						"obj-22",
						0
					]
				}
			},
			{
				"patchline": {
					"source": [
						"obj-22",
						0
					],
					"destination": [
						"obj-1",
						0
					]
				}
			},
			{
				"patchline": {
					"source": [
						"obj-23",
						0
					],
					"destination": [
						"obj-24",
						0
					]
				}
			},
			{
				"patchline": {
					"source": [
						"obj-24",
						0
					],
					"destination": [
						"obj-1",
						0
					]
				}
			},
			{
				"patchline": {
					"source": [
						"obj-25",
						0
					],
					"destination": [
						"obj-26",
						0
					]
				}
			},
			{
				"patchline": {
					"source": [
						"obj-26",
						0
					],
					"destination": [
						"obj-1",
						0
					]
				}
			},
			{
				"patchline": {
					"source": [
						"obj-27",
						0
					],
					"destination": [
						"obj-28",
						0
					]
				}
			},
			{
				"patchline": {
					"source": [
						"obj-28",
						0
					],
					"destination": [
						"obj-1",
						0
					]
				}
			},
			{
				"patchline": {
					"source": [
						"obj-31",
						0
					],
					"destination": [
						"obj-32",
						0
					]
				}
			},
			{
				"patchline": {
					"source": [
						"obj-32",
						0
					],
					"destination": [
						"obj-1",
						0
					]
				}
			},
			{
				"patchline": {
					"source": [
						"obj-33",
						0
					],
					"destination": [
						"obj-34",
						0
					]
				}
			},
			{
				"patchline": {
					"source": [
						"obj-34",
						0
					],
					"destination": [
						"obj-1",
						0
					]
				}
			},
			{
				"patchline": {
					"source": [
						"obj-35",
						0
					],
					"destination": [
						"obj-36",
						0
					]
				}
			},
			{
				"patchline": {
					"source": [
						"obj-36",
						0
					],
					"destination": [
						"obj-1",
						0
					]
				}
			},
			{
				"patchline": {
					"source": [
						"obj-37",
						0
					],
					"destination": [
						"obj-38",
						0
					]
				}
			},
			{
				"patchline": {
					"source": [
						"obj-38",
						0
					],
					"destination": [
						"obj-1",
						0
					]
				}
			},
			{
				"patchline": {
					"source": [
						"obj-39",
						0
					],
					"destination": [
						"obj-40",
						0
					]
				}
			},
			{
				"patchline": {
					"source": [
						"obj-40",
						0
					],
					"destination": [
						"obj-1",
						0
					]
				}
			},
			{
				"patchline": {
					"source": [
						"obj-43",
						0
					],
					"destination": [
						"obj-44",
						0
					]
				}
			},
			{
				"patchline": {
					"source": [
						"obj-44",
						0
					],
					"destination": [
						"obj-1",
						0
					]
				}
			},
			{
				"patchline": {
					"source": [
						"obj-45",
						0
					],
					"destination": [
						"obj-46",
						0
					]
				}
			},
			{
				"patchline": {
					"source": [
						"obj-46",
						0
					],
					"destination": [
						"obj-1",
						0
					]
				}
			},
			{
				"patchline": {
					"source": [
						"obj-47",
						0
					],
					"destination": [
						"obj-48",
						0
					]
				}
			},
			{
				"patchline": {
					"source": [
						"obj-48",
						0
					],
					"destination": [
						"obj-1",
						0
					]
				}
			},
			{
				"patchline": {
					"source": [
						"obj-49",
						0
					],
					"destination": [
						"obj-50",
						0
					]
				}
			},
			{
				"patchline": {
					"source": [
						"obj-50",
						0
					],
					"destination": [
						"obj-1",
						0
					]
				}
			},
			{
				"patchline": {
					"source": [
						"obj-51",
						0
					],
					"destination": [
						"obj-52",
						0
					]
				}
			},
			{
				"patchline": {
					"source": [
						"obj-52",
						0
					],
					"destination": [
						"obj-1",
						0
					]
				}
			},
			{
				"patchline": {
					"source": [
						"obj-53",
						0
					],
					"destination": [
						"obj-54",
						0
					]
				}
			},
			{
				"patchline": {
					"source": [
						"obj-54",
						0
					],
					"destination": [
						"obj-1",
						0
					]
				}
			},
			{
				"patchline": {
					"source": [
						"obj-55",
						0
					],
					"destination": [
						"obj-56",
						0
					]
				}
			},
			{
				"patchline": {
					"source": [
						"obj-56",
						0
					],
					"destination": [
						"obj-1",
						0
					]
				}
			},
			{
				"patchline": {
					"source": [
						"obj-57",
						0
					],
					"destination": [
						"obj-59",
						0
					]
				}
			},
			{
				"patchline": {
					"source": [
						"obj-59",
						0
					],
					"destination": [
						"obj-1",
						0
					]
				}
			},
			{
				"patchline": {
					"source": [
						"obj-60",
						0
					],
					"destination": [
						"obj-63",
						0
					]
				}
			},
			{
				"patchline": {
					"source": [
						"obj-61",
						0
					],
					"destination": [
						"obj-63",
						0
					]
				}
			},
			{
				"patchline": {
					"source": [
						"obj-63",
						0
					],
					"destination": [
						"obj-64",
						0
					]
				}
			},
			{
				"patchline": {
					"source": [
						"obj-64",
						0
					],
					"destination": [
						"obj-1",
						0
					]
				}
			},
			{
				"patchline": {
					"source": [
						"obj-1",
						0
					],
					"destination": [
						"obj-65",
						0
					]
				}
			},
			{
				"patchline": {
					"source": [
						"obj-1",
						1
					],
					"destination": [
						"obj-65",
						1
					]
				}
			},
			{
				"patchline": {
					"source": [
						"obj-1",
						0
					],
					"destination": [
						"obj-67",
						0
					]
				}
			},
			{
				"patchline": {
					"source": [
						"obj-1",
						1
					],
					"destination": [
						"obj-67",
						1
					]
				}
			},
			{
				"patchline": {
					"source": [
						"obj-67",
						0
					],
					"destination": [
						"obj-68",
						0
					]
				}
			},
			{
				"patchline": {
					"source": [
						"obj-68",
						0
					],
					"destination": [
						"obj-71",
						0
					]
				}
			},
			{
				"patchline": {
					"source": [
						"obj-68",
						0
					],
					"destination": [
						"obj-74",
						0
					]
				}
			},
			{
				"patchline": {
					"source": [
						"obj-1",
						2
					],
					"destination": [
						"obj-75",
						0
					]
				}
			},
			{
				"patchline": {
					"source": [
						"obj-1",
						3
					],
					"destination": [
						"obj-76",
						0
					]
				}
			},
			{
				"patchline": {
					"source": [
						"obj-75",
						0
					],
					"destination": [
						"obj-79",
						0
					]
				}
			},
			{
				"patchline": {
					"source": [
						"obj-75",
						0
					],
					"destination": [
						"obj-81",
						0
					]
				}
			},
			{
				"patchline": {
					"source": [
						"obj-81",
						0
					],
					"destination": [
						"obj-82",
						0
					]
				}
			},
			{
				"patchline": {
					"source": [
						"obj-76",
						0
					],
					"destination": [
						"obj-84",
						0
					]
				}
			},
			{
				"patchline": {
					"source": [
						"obj-84",
						0
					],
					"destination": [
						"obj-85",
						0
					]
				}
			},
			{
				"patchline": {
					"source": [
						"obj-85",
						0
					],
					"destination": [
						"obj-86",
						0
					]
				}
			},
			{
				"patchline": {
					"source": [
						"obj-86",
						0
					],
					"destination": [
						"obj-88",
						0
					]
				}
			},
			{
				"patchline": {
					"source": [
						"obj-88",
						0
					],
					"destination": [
						"obj-87",
						0
					]
				}
			},
			{
				"patchline": {
					"source": [
						"obj-86",
						1
					],
					"destination": [
						"obj-89",
						0
					]
				}
			},
			{
				"patchline": {
					"source": [
						"obj-89",
						0
					],
					"destination": [
						"obj-87",
						0
					]
				}
			},
			{
				"patchline": {
					"source": [
						"obj-86",
						2
					],
					"destination": [
						"obj-90",
						0
					]
				}
			},
			{
				"patchline": {
					"source": [
						"obj-90",
						0
					],
					"destination": [
						"obj-87",
						0
					]
				}
			},
			{
				"patchline": {
					"source": [
						"obj-86",
						3
					],
					"destination": [
						"obj-91",
						0
					]
				}
			},
			{
				"patchline": {
					"source": [
						"obj-91",
						0
					],
					"destination": [
						"obj-87",
						0
					]
				}
			},
			{
				"patchline": {
					"source": [
						"obj-86",
						4
					],
					"destination": [
						"obj-92",
						0
					]
				}
			},
			{
				"patchline": {
					"source": [
						"obj-92",
						0
					],
					"destination": [
						"obj-87",
						0
					]
				}
			},
			{
				"patchline": {
					"source": [
						"obj-86",
						5
					],
					"destination": [
						"obj-93",
						0
					]
				}
			},
			{
				"patchline": {
					"source": [
						"obj-93",
						0
					],
					"destination": [
						"obj-87",
						0
					]
				}
			},
			{
				"patchline": {
					"source": [
						"obj-86",
						6
					],
					"destination": [
						"obj-94",
						0
					]
				}
			},
			{
				"patchline": {
					"source": [
						"obj-94",
						0
					],
					"destination": [
						"obj-87",
						0
					]
				}
			},
			{
				"patchline": {
					"source": [
						"obj-87",
						0
					],
					"destination": [
						"obj-95",
						0
					]
				}
			},
			{
				"patchline": {
					"source": [
						"obj-99",
						0
					],
					"destination": [
						"obj-103",
						0
					]
				}
			},
			{
				"patchline": {
					"source": [
						"obj-103",
						1
					],
					"destination": [
						"obj-104",
						0
					]
				}
			},
			{
				"patchline": {
					"source": [
						"obj-103",
						0
					],
					"destination": [
						"obj-105",
						0
					]
				}
			},
			{
				"patchline": {
					"source": [
						"obj-104",
						0
					],
					"destination": [
						"obj-107",
						0
					]
				}
			},
			{
				"patchline": {
					"source": [
						"obj-105",
						0
					],
					"destination": [
						"obj-107",
						0
					]
				}
			},
			{
				"patchline": {
					"source": [
						"obj-101",
						0
					],
					"destination": [
						"obj-106",
						0
					]
				}
			},
			{
				"patchline": {
					"source": [
						"obj-106",
						0
					],
					"destination": [
						"obj-107",
						0
					]
				}
			},
			{
				"patchline": {
					"source": [
						"obj-1",
						0
					],
					"destination": [
						"obj-107",
						0
					]
				}
			},
			{
				"patchline": {
					"source": [
						"obj-1",
						1
					],
					"destination": [
						"obj-107",
						1
					]
				}
			},
			{
				"patchline": {
					"source": [
						"obj-108",
						0
					],
					"destination": [
						"obj-7",
						0
					]
				}
			},
			{
				"patchline": {
					"source": [
						"obj-108",
						1
					],
					"destination": [
						"obj-9",
						0
					]
				}
			},
			{
				"patchline": {
					"source": [
						"obj-108",
						2
					],
					"destination": [
						"obj-11",
						0
					]
				}
			},
			{
				"patchline": {
					"source": [
						"obj-108",
						3
					],
					"destination": [
						"obj-13",
						0
					]
				}
			},
			{
				"patchline": {
					"source": [
						"obj-108",
						4
					],
					"destination": [
						"obj-15",
						0
					]
				}
			},
			{
				"patchline": {
					"source": [
						"obj-108",
						5
					],
					"destination": [
						"obj-19",
						0
					]
				}
			},
			{
				"patchline": {
					"source": [
						"obj-108",
						6
					],
					"destination": [
						"obj-21",
						0
					]
				}
			},
			{
				"patchline": {
					"source": [
						"obj-108",
						7
					],
					"destination": [
						"obj-23",
						0
					]
				}
			},
			{
				"patchline": {
					"source": [
						"obj-108",
						8
					],
					"destination": [
						"obj-25",
						0
					]
				}
			},
			{
				"patchline": {
					"source": [
						"obj-108",
						9
					],
					"destination": [
						"obj-27",
						0
					]
				}
			},
			{
				"patchline": {
					"source": [
						"obj-108",
						10
					],
					"destination": [
						"obj-31",
						0
					]
				}
			},
			{
				"patchline": {
					"source": [
						"obj-108",
						11
					],
					"destination": [
						"obj-33",
						0
					]
				}
			},
			{
				"patchline": {
					"source": [
						"obj-108",
						12
					],
					"destination": [
						"obj-35",
						0
					]
				}
			},
			{
				"patchline": {
					"source": [
						"obj-108",
						13
					],
					"destination": [
						"obj-37",
						0
					]
				}
			},
			{
				"patchline": {
					"source": [
						"obj-108",
						14
					],
					"destination": [
						"obj-39",
						0
					]
				}
			},
			{
				"patchline": {
					"source": [
						"obj-108",
						15
					],
					"destination": [
						"obj-57",
						0
					]
				}
			},
			{
				"patchline": {
					"source": [
						"obj-108",
						16
					],
					"destination": [
						"obj-43",
						0
					]
				}
			},
			{
				"patchline": {
					"source": [
						"obj-108",
						17
					],
					"destination": [
						"obj-45",
						0
					]
				}
			},
			{
				"patchline": {
					"source": [
						"obj-108",
						18
					],
					"destination": [
						"obj-47",
						0
					]
				}
			},
			{
				"patchline": {
					"source": [
						"obj-108",
						19
					],
					"destination": [
						"obj-49",
						0
					]
				}
			},
			{
				"patchline": {
					"source": [
						"obj-108",
						20
					],
					"destination": [
						"obj-51",
						0
					]
				}
			},
			{
				"patchline": {
					"source": [
						"obj-108",
						21
					],
					"destination": [
						"obj-53",
						0
					]
				}
			},
			{
				"patchline": {
					"source": [
						"obj-108",
						22
					],
					"destination": [
						"obj-55",
						0
					]
				}
			},
			{
				"patchline": {
					"source": [
						"obj-110",
						0
					],
					"destination": [
						"obj-111",
						0
					]
				}
			},
			{
				"patchline": {
					"source": [
						"obj-111",
						0
					],
					"destination": [
						"obj-108",
						0
					]
				}
			},
			{
				"patchline": {
					"source": [
						"obj-112",
						0
					],
					"destination": [
						"obj-113",
						0
					]
				}
			},
			{
				"patchline": {
					"source": [
						"obj-113",
						0
					],
					"destination": [
						"obj-108",
						0
					]
				}
			},
			{
				"patchline": {
					"source": [
						"obj-114",
						0
					],
					"destination": [
						"obj-115",
						0
					]
				}
			},
			{
				"patchline": {
					"source": [
						"obj-115",
						0
					],
					"destination": [
						"obj-108",
						0
					]
				}
			},
			{
				"patchline": {
					"source": [
						"obj-116",
						0
					],
					"destination": [
						"obj-117",
						0
					]
				}
			},
			{
				"patchline": {
					"source": [
						"obj-117",
						0
					],
					"destination": [
						"obj-108",
						0
					]
				}
			},
			{
				"patchline": {
					"source": [
						"obj-118",
						0
					],
					"destination": [
						"obj-119",
						0
					]
				}
			},
			{
				"patchline": {
					"source": [
						"obj-119",
						0
					],
					"destination": [
						"obj-108",
						0
					]
				}
			}
		],
		"bgcolor": [
			0.07,
			0.07,
			0.08,
			1.0
		],
		"editing_bgcolor": [
			0.9,
			0.9,
			0.9,
			1.0
		]
	}
}
