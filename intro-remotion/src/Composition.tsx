import {
  AbsoluteFill,
  Composition,
  Easing,
  interpolate,
  random,
  useCurrentFrame,
} from "remotion";

/* =========================================================================
   INTRO CINEMÁTICA — "Yefferson José"  (estilo pictórico / cinematográfico)
   El niño se acuesta → se duerme → nubes de sueño → zoom → el juego comienza.
   Todo por código: gradientes, luz volumétrica, sombras suaves, grano y
   desenfoque, para un aire de película (no fotográfico).
   ========================================================================= */

export const FPS = 30;
export const W = 960;
export const H = 640;
export const DURATION = 336; // 11.2 s (termina en las nubes)

const B = {
  walkStart: 24,
  walkEnd: 100,
  climb: [100, 138] as const,
  lampOff: 150,
  sleepPush: [150, 240] as const,
  cloudsIn: [214, 300] as const,
  zoom: [250, 336] as const,
  endFade: [310, 336] as const, // se sumerge en la nube → entrega al juego
};

const clamp01 = (v: number) => Math.max(0, Math.min(1, v));
const ramp = (f: number, a: number, b: number) =>
  clamp01(interpolate(f, [a, b], [0, 1]));

/* ----------------------------------------------------- grano de película */
const Grain: React.FC<{ opacity?: number }> = ({ opacity = 0.05 }) => {
  const frame = useCurrentFrame();
  return (
    <svg width={W} height={H} style={{ position: "absolute", inset: 0, opacity, mixBlendMode: "overlay", pointerEvents: "none" }}>
      <filter id="grain">
        <feTurbulence type="fractalNoise" baseFrequency="0.85" numOctaves={2} seed={frame % 20} stitchTiles="stitch" />
      </filter>
      <rect width="100%" height="100%" filter="url(#grain)" />
    </svg>
  );
};

/* -------------------------------------------------------------- el niño */
const BoyWalking: React.FC<{ step: number }> = ({ step }) => {
  const sw = Math.sin(step * Math.PI * 2) * 22;   // zancada (grados)
  const bob = Math.abs(Math.cos(step * Math.PI * 2)) * 2.2;
  const cap = Math.sin(step * Math.PI * 2) * 2;
  return (
    <svg width={82} height={134} viewBox="0 0 82 134" style={{ overflow: "visible", filter: "drop-shadow(0 7px 7px rgba(0,0,0,0.45))" }}>
      <defs>
        <linearGradient id="pw-skin" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stopColor="#f2cfa4" /><stop offset="1" stopColor="#c48f61" /></linearGradient>
        <linearGradient id="pw-hair" x1="0" y1="0" x2="0.5" y2="1"><stop offset="0" stopColor="#6e4c30" /><stop offset="1" stopColor="#3b2715" /></linearGradient>
        <linearGradient id="pw-pj" x1="0" y1="0" x2="1" y2="0.4"><stop offset="0" stopColor="#6a8fc0" /><stop offset="0.6" stopColor="#4a6a9a" /><stop offset="1" stopColor="#334d74" /></linearGradient>
        <linearGradient id="pw-pjd" x1="0" y1="0" x2="1" y2="0"><stop offset="0" stopColor="#456699" /><stop offset="1" stopColor="#2a3f62" /></linearGradient>
        <linearGradient id="pw-cap" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stopColor="#c85a72" /><stop offset="1" stopColor="#8a3a52" /></linearGradient>
      </defs>
      <g transform={`translate(0 ${-bob})`}>
        {/* pierna trasera (pie incluido, gira con la pierna) */}
        <g transform={`rotate(${-sw} 41 84)`}>
          <path d="M37 80 q-2 22 -3 42 q6 3 11 0 q1 -21 2 -42 z" fill="url(#pw-pjd)" />
          <ellipse cx={38} cy={124} rx={9} ry={4.5} fill="#d9bd92" />
        </g>
        {/* pierna delantera (pie incluido) */}
        <g transform={`rotate(${sw} 41 84)`}>
          <path d="M43 80 q2 22 3 42 q6 3 11 0 q-1 -21 -2 -42 z" fill="url(#pw-pj)" />
          <ellipse cx={50} cy={124} rx={9} ry={4.5} fill="#ead0a8" />
        </g>
        {/* brazo trasero (opuesto a la pierna delantera) */}
        <path d="M28 58 q-7 14 -5 29" stroke="url(#pw-pjd)" strokeWidth={10} strokeLinecap="round" fill="none" transform={`rotate(${sw * 0.55} 28 58)`} />
        {/* torso pijama */}
        <path d="M22 52 q19 -9 36 0 q4 19 3 38 q-19 7 -42 0 q-1 -21 3 -38 z" fill="url(#pw-pj)" />
        {/* placket + botones */}
        <path d="M40 52 L41 88" stroke="#2a3f60" strokeWidth={2.4} />
        <circle cx={40.5} cy={62} r={1.6} fill="#d3dcea" /><circle cx={40.5} cy={72} r={1.6} fill="#d3dcea" /><circle cx={40.5} cy={82} r={1.6} fill="#d3dcea" />
        {/* cuello pijama */}
        <path d="M31 52 l10 8 l10 -8 z" fill="#7a9cc8" />
        {/* brazo delantero (opuesto a la pierna delantera) */}
        <path d="M57 56 q7 14 5 30" stroke="url(#pw-pj)" strokeWidth={11} strokeLinecap="round" fill="none" transform={`rotate(${-sw * 0.55} 57 56)`} />
        {/* cuello piel */}
        <rect x={36} y={44} width={10} height={9} rx={3} fill="#cf9e70" />
        {/* cabeza */}
        <ellipse cx={41} cy={29} rx={14.5} ry={15.5} fill="url(#pw-skin)" />
        <ellipse cx={46} cy={32} rx={9} ry={12} fill="#000" opacity={0.12} />
        <ellipse cx={28} cy={31} rx={3.2} ry={4.5} fill="#cf9e70" />
        {/* cabello */}
        <path d="M26 28 q-1 -16 15 -17 q6 0 10 2 q-8 -1 -15 3 q-8 4 -10 13 z" fill="url(#pw-hair)" />
        {/* ojo somnoliento */}
        <path d="M45 30 q4 2 8 0" stroke="#3a281a" strokeWidth={1.8} fill="none" strokeLinecap="round" />
        {/* gorro de dormir (pequeño) */}
        <g transform={`translate(${cap} 0)`}>
          <path d="M29 22 Q35 8 49 11 Q56 12 57 9 Q54 22 43 21 Q34 21 29 26 Z" fill="url(#pw-cap)" />
          <circle cx={58} cy={8} r={4} fill="#f0e6ea" />
        </g>
      </g>
    </svg>
  );
};

// Cama completa en vista lateral. sleeper 0 = cama hecha; 1 = niño acostado.
const BedScene: React.FC<{ sleeper: number; breathe: number }> = ({ sleeper, breathe }) => {
  const b = Math.sin(breathe * Math.PI * 2) * 1.3 * sleeper;
  return (
    <svg width={430} height={252} viewBox="0 0 430 252" style={{ overflow: "visible" }}>
      <defs>
        <linearGradient id="bs-wood" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stopColor="#523c29" /><stop offset="1" stopColor="#2a1d12" /></linearGradient>
        <linearGradient id="bs-woodd" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stopColor="#3a2a1b" /><stop offset="1" stopColor="#1d130a" /></linearGradient>
        <linearGradient id="bs-mat" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stopColor="#9aa6bc" /><stop offset="0.5" stopColor="#707c96" /><stop offset="1" stopColor="#46506c" /></linearGradient>
        <radialGradient id="bs-pillow" cx="0.4" cy="0.35" r="0.85"><stop offset="0" stopColor="#f1ebdd" /><stop offset="1" stopColor="#bcb29b" /></radialGradient>
        <linearGradient id="bs-duvet" x1="0" y1="0" x2="0.15" y2="1"><stop offset="0" stopColor="#5566ad" /><stop offset="0.5" stopColor="#3c4886" /><stop offset="1" stopColor="#283160" /></linearGradient>
        <linearGradient id="bs-skin" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stopColor="#f2cfa4" /><stop offset="1" stopColor="#c48f61" /></linearGradient>
        <linearGradient id="bs-cap" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stopColor="#c85a72" /><stop offset="1" stopColor="#8a3a52" /></linearGradient>
      </defs>

      {/* sombra de contacto en el piso */}
      <ellipse cx={215} cy={238} rx={205} ry={15} fill="#000" opacity={0.42} />

      {/* patas traseras */}
      <rect x={60} y={150} width={16} height={76} rx={5} fill="url(#bs-woodd)" />
      <rect x={356} y={150} width={16} height={76} rx={5} fill="url(#bs-woodd)" />

      {/* cabecera (izquierda) y piecera (derecha), redondeadas */}
      <path d="M14 172 Q10 54 52 52 Q94 54 90 172 Z" fill="url(#bs-wood)" />
      <path d="M26 164 Q22 76 52 74 Q82 76 78 164 Z" fill="#1d130b" opacity={0.3} />
      <path d="M344 172 Q340 100 382 98 Q424 100 420 172 Z" fill="url(#bs-wood)" />

      {/* colchón redondeado con grosor (gradiente = volumen) */}
      <rect x={54} y={150} width={324} height={48} rx={18} fill="url(#bs-mat)" />
      <rect x={62} y={154} width={308} height={10} rx={6} fill="#aeb8cc" opacity={0.55} />

      {/* almohada */}
      <g transform={`translate(0 ${b})`}>
        <ellipse cx={118} cy={150} rx={60} ry={14} fill="#000" opacity={0.18} />
        <path d="M62 140 Q70 118 126 120 Q176 122 176 140 Q176 158 126 160 Q70 162 62 150 Q58 146 62 140 Z" fill="url(#bs-pillow)" />
      </g>

      {/* ===== cama hecha (sin niño) ===== */}
      <g opacity={1 - sleeper}>
        <path d="M250 150 Q312 140 378 150 L378 190 Q378 198 368 198 L256 198 Q248 198 248 188 Z" fill="url(#bs-duvet)" />
        <path d="M248 160 Q312 150 378 160" stroke="#6475c2" strokeWidth={3} opacity={0.6} fill="none" />
      </g>

      {/* ===== niño acostado (aparece con sleeper) ===== */}
      <g opacity={sleeper} transform={`translate(0 ${b})`}>
        {/* cobija larga cubriendo el cuerpo, con joroba del torso y pliegues */}
        <path d="M150 152 Q172 112 224 116 Q256 118 276 132 Q310 152 378 148 L378 192 Q378 200 368 200 L160 200 Q150 200 150 190 Z" fill="url(#bs-duvet)" />
        <path d="M150 152 Q172 112 224 116 Q256 118 276 132 Q310 152 378 148" stroke="#6879c6" strokeWidth={3} fill="none" opacity={0.6} />
        {/* pliegues */}
        <path d="M188 152 Q220 128 256 138" stroke="#242d5c" strokeWidth={7} opacity={0.4} fill="none" />
        <path d="M292 152 Q330 142 368 152" stroke="#242d5c" strokeWidth={6} opacity={0.35} fill="none" />
        <path d="M206 144 Q232 126 256 134" stroke="#7183cc" strokeWidth={2.4} opacity={0.5} fill="none" />
        {/* bracito sobre la cobija */}
        <path d="M172 150 q18 -8 38 -2" stroke="url(#bs-skin)" strokeWidth={11} strokeLinecap="round" fill="none" />

        {/* cabeza apoyada en la almohada, mirando hacia arriba, dormida */}
        <ellipse cx={132} cy={124} rx={21} ry={18} fill="url(#bs-skin)" />
        <ellipse cx={140} cy={130} rx={11} ry={12} fill="#000" opacity={0.1} />
        {/* oreja */}
        <ellipse cx={119} cy={124} rx={3.6} ry={5} fill="#cf9e70" />
        {/* cabello asomando */}
        <path d="M112 120 q0 -16 22 -16 q7 0 11 2 q-9 -2 -17 2 q-11 5 -14 14 z" fill="#4a3120" />
        {/* ojos cerrados + nariz + boca */}
        <path d="M126 122 q4 3 9 0" stroke="#3a281a" strokeWidth={2} fill="none" strokeLinecap="round" />
        <path d="M144 121 q4 3 9 0" stroke="#3a281a" strokeWidth={2} fill="none" strokeLinecap="round" />
        <path d="M150 126 q4 4 0 8" stroke="#b07f54" strokeWidth={2} fill="none" strokeLinecap="round" />
        <path d="M134 136 q6 3 12 0" stroke="#8a5a3a" strokeWidth={1.8} fill="none" strokeLinecap="round" />
        {/* gorro de dormir (pequeño) */}
        <path d="M110 116 Q120 88 156 93 Q188 98 196 83 Q188 108 150 110 Q128 112 110 120 Z" fill="url(#bs-cap)" />
        <circle cx={197} cy={81} r={5.5} fill="#f0e6ea" />
        {/* cuello de pijama asomando */}
        <path d="M150 142 q11 -6 24 -2 q-2 7 -11 9 q-9 1 -13 -7 z" fill="#4a6a9a" />
      </g>

      {/* patas delanteras */}
      <rect x={68} y={190} width={16} height={38} rx={5} fill="url(#bs-woodd)" />
      <rect x={348} y={190} width={16} height={38} rx={5} fill="url(#bs-woodd)" />
    </svg>
  );
};

/* ------------------------------------------------- objetos del cuarto */
const Window: React.FC = () => (
  <svg width={300} height={290} viewBox="0 0 300 290" style={{ filter: "drop-shadow(0 10px 18px rgba(0,0,0,0.5))" }}>
    <defs>
      <linearGradient id="wnd-frame" x1="0" y1="0" x2="1" y2="1">
        <stop offset="0" stopColor="#4a3828" /><stop offset="0.5" stopColor="#302317" /><stop offset="1" stopColor="#241a12" />
      </linearGradient>
      <radialGradient id="wnd-sky" cx="0.68" cy="0.32" r="0.9">
        <stop offset="0" stopColor="#274063" /><stop offset="0.5" stopColor="#121f36" /><stop offset="1" stopColor="#070d1a" />
      </radialGradient>
      <radialGradient id="wnd-moon" cx="0.42" cy="0.38" r="0.65">
        <stop offset="0" stopColor="#ffffff" /><stop offset="0.5" stopColor="#e7edf0" /><stop offset="1" stopColor="#aec2cf" />
      </radialGradient>
    </defs>
    {/* marco externo */}
    <rect x={2} y={2} width={296} height={286} rx={14} fill="url(#wnd-frame)" />
    {/* vidrio */}
    <rect x={20} y={20} width={260} height={250} rx={6} fill="url(#wnd-sky)" />
    {/* luna + halo */}
    <circle cx={198} cy={96} r={62} fill="#cfe0ea" opacity={0.18} />
    <circle cx={198} cy={96} r={44} fill="#b9d2de" opacity={0.3} />
    <circle cx={196} cy={92} r={34} fill="url(#wnd-moon)" />
    <circle cx={186} cy={84} r={9} fill="#ffffff" opacity={0.5} />
    <circle cx={208} cy={104} r={6} fill="#9fb4c2" opacity={0.5} />
    {/* estrellas */}
    {new Array(14).fill(0).map((_, i) => {
      const x = 40 + random("wx" + i) * 230;
      const y = 40 + random("wy" + i) * 200;
      const r = 0.8 + random("wr" + i) * 1.6;
      return <circle key={i} cx={x} cy={y} r={r} fill="#dbe6ff" opacity={0.4 + random("wo" + i) * 0.5} />;
    })}
    {/* crucetas */}
    <rect x={146} y={20} width={9} height={250} rx={2} fill="url(#wnd-frame)" />
    <rect x={20} y={134} width={260} height={9} rx={2} fill="url(#wnd-frame)" />
    {/* reflejo del vidrio */}
    <path d="M30 30 L120 30 L60 260 L20 260 Z" fill="#9fc4ff" opacity={0.05} />
  </svg>
);

/* ----------------------------------------------------- escena cuarto */
const Bedroom: React.FC = () => {
  const frame = useCurrentFrame();

  const walkT = ramp(frame, B.walkStart, B.walkEnd);
  const boyX = interpolate(walkT, [0, 1], [-90, 560]);
  const step = (frame / FPS) * 1.55;

  const climb = ramp(frame, B.climb[0], B.climb[1]);
  const standOut = 1 - ramp(frame, B.climb[0] + 4, B.climb[1]);
  const inBed = ramp(frame, B.climb[0] + 12, B.climb[1] + 8);

  const lamp = 1 - ramp(frame, B.lampOff, B.lampOff + 20);
  const dark = ramp(frame, B.sleepPush[0] + 20, B.sleepPush[1]);
  const push = interpolate(ramp(frame, B.sleepPush[0], B.sleepPush[1] + 40), [0, 1], [1, 1.3], {
    easing: Easing.inOut(Easing.quad),
  });
  const breathe = (frame - B.climb[1]) / FPS * 0.5;

  // intensidad de la luz de luna (atenúa cuando se apaga la lámpara/duerme)
  const moonBeam = 0.5 - dark * 0.18;

  return (
    <AbsoluteFill style={{ transform: `scale(${push})`, transformOrigin: "700px 430px" }}>
      {/* ---- pared con profundidad (desenfocada: profundidad de campo) ---- */}
      <AbsoluteFill style={{ background: "linear-gradient(#162233 0%, #101a28 55%, #0a111b 100%)" }} />
      <AbsoluteFill style={{ background: "radial-gradient(130% 120% at 60% 42%, rgba(60,90,130,0.22), transparent 55%)" }} />
      {/* oclusión en esquinas */}
      <AbsoluteFill style={{ boxShadow: "inset 0 0 260px 70px rgba(0,0,0,0.55)" }} />

      {/* ---- ventana (fondo, leve desenfoque de profundidad) ---- */}
      <div style={{ position: "absolute", left: 96, top: 52, filter: "blur(0.6px)" }}>
        <Window />
      </div>

      {/* ---- haz de luz de luna volumétrico ---- */}
      <svg width={W} height={H} style={{ position: "absolute", inset: 0, mixBlendMode: "screen", filter: "blur(10px)", opacity: moonBeam }}>
        <defs>
          <linearGradient id="beam" x1="0" y1="0" x2="0.4" y2="1">
            <stop offset="0" stopColor="#cfe0ff" stopOpacity={0.5} />
            <stop offset="1" stopColor="#8fb0e0" stopOpacity={0} />
          </linearGradient>
        </defs>
        <path d="M150 150 L360 150 L560 470 L250 470 Z" fill="url(#beam)" />
      </svg>
      {/* polvo flotando en el haz */}
      {new Array(22).fill(0).map((_, i) => {
        const bx = 200 + random("mx" + i) * 320;
        const by = 160 + random("my" + i) * 300;
        const dxx = Math.sin(frame / 50 + i) * 10;
        const dyy = ((frame / 3 + i * 30) % 320);
        return <div key={i} style={{ position: "absolute", left: bx + dxx, top: 150 + ((by + dyy) % 320), width: 2.4, height: 2.4, borderRadius: "50%", background: "#dce8ff", opacity: (0.08 + random("mo" + i) * 0.14) * moonBeam * 2, filter: "blur(0.5px)" }} />;
      })}

      {/* ---- piso de madera con perspectiva y brillo ---- */}
      <div style={{ position: "absolute", left: 0, right: 0, bottom: 0, height: 232, background: "linear-gradient(#2c1f14 0%, #20150c 40%, #160e07 100%)" }} />
      {/* unión pared-piso (oclusión) */}
      <div style={{ position: "absolute", left: 0, right: 0, bottom: 230, height: 10, background: "linear-gradient(rgba(0,0,0,0.6), transparent)" }} />
      <div style={{ position: "absolute", left: 0, right: 0, bottom: 228, height: 3, background: "#0a0603" }} />
      {/* vetas del piso (convergen levemente) */}
      {new Array(6).fill(0).map((_, i) => (
        <div key={i} style={{ position: "absolute", left: 0, right: 0, bottom: 30 + i * 34, height: 2, background: "rgba(0,0,0,0.25)", transform: `scaleX(${1 - i * 0.02})` }} />
      ))}
      {/* reflejo tenue de la luna en el piso */}
      <div style={{ position: "absolute", left: 300, bottom: 70, width: 260, height: 90, background: "radial-gradient(closest-side, rgba(150,180,220,0.10), transparent)", filter: "blur(10px)" }} />

      {/* ---- alfombra ---- */}
      <div style={{ position: "absolute", left: 360, bottom: 46, width: 340, height: 86, borderRadius: "50%", background: "radial-gradient(closest-side, #4a2d52, #2c1a34 80%, transparent)", filter: "blur(2px)" }} />
      <div style={{ position: "absolute", left: 392, bottom: 60, width: 276, height: 58, borderRadius: "50%", border: "2px solid rgba(150,110,160,0.25)" }} />

      {/* ---- cama (vacía y hecha → el niño acostado) ---- */}
      <div style={{ position: "absolute", left: 566, bottom: 52 }}>
        <BedScene sleeper={inBed} breathe={breathe} />
      </div>

      {/* ---- mesita + lámpara con bloom cálido ---- */}
      <div style={{ position: "absolute", left: 496, bottom: 128, width: 64, height: 60, borderRadius: 8, background: "linear-gradient(#2a1d12, #19110a)", boxShadow: "0 6px 10px rgba(0,0,0,0.5)" }} />
      {lamp > 0.02 && (
        <>
          <div style={{ position: "absolute", left: 470, bottom: 150, width: 120, height: 120, borderRadius: "50%", background: "radial-gradient(closest-side, rgba(255,200,110,0.55), transparent)", opacity: lamp, filter: "blur(6px)", mixBlendMode: "screen" }} />
          <div style={{ position: "absolute", left: 420, bottom: 120, width: 220, height: 180, borderRadius: "50%", background: "radial-gradient(closest-side, rgba(255,180,90,0.22), transparent)", opacity: lamp, filter: "blur(16px)", mixBlendMode: "screen" }} />
        </>
      )}
      <div style={{ position: "absolute", left: 512, bottom: 178, width: 34, height: 28, background: `radial-gradient(closest-side, rgba(255,232,170,${0.4 + lamp * 0.6}), rgba(220,150,70,${0.3 + lamp * 0.5}))`, borderRadius: "17px 17px 5px 5px" }} />

      {/* ---- niño de pie (se desvanece al acostarse) ---- */}
      {standOut > 0.01 && (
        <div style={{ position: "absolute", left: boyX, bottom: 158, transform: `translateY(${(1 - standOut) * 16}px)`, opacity: standOut }}>
          <BoyWalking step={step} />
        </div>
      )}
      {/* ---- Zzz ---- */}
      {[0, 1, 2].map((i) => {
        const zf = frame - (B.sleepPush[0] + 6) - i * 16;
        const zo = clamp01(interpolate(zf, [0, 20, 50], [0, 1, 0]));
        const zy = interpolate(zf, [0, 50], [0, -70], { extrapolateRight: "clamp" });
        return (
          <div key={i} style={{ position: "absolute", left: 706 + i * 22, bottom: 300 + zy, fontSize: 26 + i * 8, color: "#cdddff", opacity: zo * 0.9, fontFamily: "Georgia, serif", fontWeight: 700, textShadow: "0 0 10px rgba(120,160,255,0.5)" }}>
            z
          </div>
        );
      })}

      {/* oscurecimiento al dormir */}
      <AbsoluteFill style={{ background: "radial-gradient(120% 110% at 62% 60%, transparent 30%, #04060c 100%)", opacity: dark * 0.8 }} />
    </AbsoluteFill>
  );
};

/* -------------------------------------------- nubes de sueño + zoom */
const DreamClouds: React.FC = () => {
  const frame = useCurrentFrame();
  const vis = ramp(frame, B.cloudsIn[0], B.cloudsIn[0] + 50);
  const zoomT = ramp(frame, B.zoom[0], B.zoom[1]);
  const zoom = interpolate(zoomT, [0, 1], [1, 13], { easing: Easing.in(Easing.cubic) });

  const clouds = [
    { x: 70, y: 70, s: 1.2, c: "#4a3a7e", g: "#6b4ba0" },
    { x: 540, y: 40, s: 1.4, c: "#3a2e62", g: "#55407f" },
    { x: 300, y: 300, s: 1.7, c: "#2e2452", g: "#46337a" },
    { x: 650, y: 330, s: 1.3, c: "#3f3068", g: "#6246a0" },
    { x: 120, y: 360, s: 1.1, c: "#352a60", g: "#4c3680" },
  ];

  return (
    <AbsoluteFill style={{ opacity: vis }}>
      <AbsoluteFill style={{ background: "radial-gradient(130% 120% at 50% 55%, #221a46 0%, #100c26 65%, #060418 100%)" }} />
      {new Array(50).fill(0).map((_, i) => (
        <div key={i} style={{ position: "absolute", left: random("dx" + i) * W, top: random("dy" + i) * H, width: 2, height: 2, borderRadius: "50%", background: "#d6c7ff", opacity: 0.25 + 0.5 * Math.abs(Math.sin(frame / 18 + i)), filter: "blur(0.4px)" }} />
      ))}
      <AbsoluteFill style={{ transform: `scale(${zoom})`, transformOrigin: "480px 340px" }}>
        {clouds.map((c, i) => {
          const drift = Math.sin(frame / 40 + i) * 16;
          return (
            <div key={i} style={{ position: "absolute", left: c.x + drift, top: c.y, width: 360 * c.s, height: 210 * c.s, borderRadius: "50%", background: `radial-gradient(60% 60% at 45% 40%, ${c.g}, ${c.c} 60%, transparent 78%)`, filter: "blur(6px)", opacity: 0.95 }} />
          );
        })}
      </AbsoluteFill>
      <AbsoluteFill style={{ background: "radial-gradient(60% 50% at 50% 60%, rgba(130,95,200,0.2), transparent 70%)" }} />
    </AbsoluteFill>
  );
};

/* ----------------------------------------------------- composición */
export const Intro: React.FC = () => {
  const frame = useCurrentFrame();
  const roomOut = 1 - ramp(frame, B.cloudsIn[0] + 10, B.cloudsIn[0] + 55);
  // al final nos sumergimos en la nube y oscurece para entregar al juego
  const endDark = ramp(frame, B.endFade[0], B.endFade[1]);

  return (
    <AbsoluteFill style={{ background: "#04060a" }}>
      <AbsoluteFill style={{ opacity: roomOut }}>
        <Bedroom />
      </AbsoluteFill>
      <DreamClouds />
      {/* fundido a la profundidad de la nube (entrega al juego) */}
      <AbsoluteFill style={{ background: "#07061a", opacity: endDark }} />
      {/* viñeta + grano para todo */}
      <AbsoluteFill style={{ boxShadow: "inset 0 0 240px 70px rgba(0,0,0,0.7)", pointerEvents: "none" }} />
      <Grain opacity={0.045} />
    </AbsoluteFill>
  );
};

export const MyComposition = () => {
  return (
    <Composition id="Intro" component={Intro} durationInFrames={DURATION} fps={FPS} width={W} height={H} />
  );
};
