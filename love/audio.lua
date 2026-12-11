-- audio.lua — Audio 100% procedural (sin archivos externos).
-- Sintetiza efectos de sonido y una música ambiental en bucle para el
-- bosque maldito. Expone control de volumen/silencio para los ajustes.

local Audio = {
  master = 0.85,
  musicVol = 0.55,
  sfxVol = 0.85,
  muted = false,
  sfx = {},
  music = nil,
  ready = false,
}

local SR = 22050
local TAU = math.pi * 2

local function clampv(v)
  if v < -1 then return -1 elseif v > 1 then return 1 end
  return v
end

-- Osciladores
local function sine(f, t) return math.sin(TAU * f * t) end
local function squ(f, t) return math.sin(TAU * f * t) >= 0 and 1 or -1 end
local function tri(f, t) local x = f * t; return 2 * math.abs(2 * (x - math.floor(x + 0.5))) - 1 end
local function nz() return love.math.random() * 2 - 1 end

-- Pequeño fundido de entrada para evitar clics
local function fin(t, a) return math.min(1, t / (a or 0.004)) end

-- Construye una fuente estática a partir de una función de muestra fn(t)
local function build(dur, fn, rate)
  rate = rate or SR
  local n = math.max(1, math.floor(dur * rate))
  local sd = love.sound.newSoundData(n, rate, 16, 1)
  for i = 0, n - 1 do
    sd:setSample(i, clampv(fn(i / rate)))
  end
  return love.audio.newSource(sd, "static")
end

-- ===================== EFECTOS =====================
local function buildSfx()
  local S = {}

  -- Lanzar piedra: silbido breve descendente
  S.throw = build(0.14, function(t)
    local f = 540 - 320 * (t / 0.14)
    local e = math.exp(-t * 20) * fin(t)
    return (tri(f, t) * 0.6 + nz() * 0.15 * math.exp(-t * 30)) * e * 0.5
  end)

  -- Impacto de piedra en monstruo
  S.hit = build(0.10, function(t)
    local e = math.exp(-t * 38) * fin(t, 0.002)
    return (nz() * 0.6 + sine(95, t) * 0.5) * e * 0.6
  end)

  -- Monstruo derrotado: tono que cae + puff
  S.enemyDeath = build(0.30, function(t)
    local f = 270 - 175 * (t / 0.30)
    local e = math.exp(-t * 8) * fin(t)
    return (sine(f, t) * 0.55 + nz() * 0.25 * math.exp(-t * 18)) * e * 0.5
  end)

  -- Aparición de jefe: retumbo grave disonante con trémolo
  S.bossAppear = build(1.35, function(t)
    local e = fin(t, 0.05) * math.min(1, (1.35 - t) / 0.35)
    local base = sine(56, t) * 0.5 + sine(84, t) * 0.32 + sine(89, t) * 0.18
    local trem = 0.78 + 0.22 * math.sin(TAU * 5.5 * t)
    local boom = math.exp(-t * 3) * nz() * 0.28
    return (base * trem + boom) * e * 0.6
  end)

  -- Pulso de miedo alto (disonante, batido)
  S.fearPulse = build(0.32, function(t)
    local e = fin(t, 0.01) * math.exp(-t * 4)
    return (sine(158, t) * 0.5 + sine(169, t) * 0.5) * e * 0.5
  end)

  -- Clic de interfaz
  S.uiClick = build(0.06, function(t)
    return squ(840, t) * math.exp(-t * 55) * fin(t, 0.002) * 0.35
  end)

  -- Elegir mejora: dos campanas ascendentes
  S.upgrade = build(0.36, function(t)
    local n1 = sine(523, t) * math.exp(-t * 8)
    local n2 = (t > 0.12) and sine(784, t - 0.12) * math.exp(-(t - 0.12) * 8) or 0
    return (n1 + n2) * fin(t) * 0.42
  end)

  -- Inicio de oleada: arpegio ascendente A-C-E
  S.waveStart = build(0.52, function(t)
    local notes = { 220, 262, 330 }
    local seg = 0.15
    local idx = math.min(3, math.floor(t / seg) + 1)
    local lt = t - (idx - 1) * seg
    return sine(notes[idx], lt) * math.exp(-lt * 7) * fin(lt, 0.004) * 0.45
  end)

  -- Fin de partida: lamento descendente
  S.gameOver = build(1.15, function(t)
    local f = 300 * math.exp(-t * 0.9)
    local vib = 1 + 0.02 * math.sin(TAU * 5 * t)
    local e = fin(t, 0.01) * math.min(1, (1.15 - t) / 0.3)
    return (sine(f * vib, t) * 0.5 + sine(f * 0.5, t) * 0.3) * e * 0.5
  end)

  -- Daño al jugador
  S.playerHurt = build(0.18, function(t)
    local e = math.exp(-t * 16) * fin(t, 0.002)
    return (squ(135, t) * 0.4 + nz() * 0.4) * e * 0.5
  end)

  -- Recoger oro / piedra
  S.pickup = build(0.18, function(t)
    local f = (t < 0.07) and 1046 or 1568
    local lt = (t < 0.07) and t or (t - 0.07)
    return sine(f, lt) * math.exp(-lt * 12) * fin(lt, 0.003) * 0.35
  end)

  return S
end

-- ===================== MÚSICA AMBIENTAL =====================
-- Bucle de 16 s. Las frecuencias graves cumplen ciclos enteros en 16 s
-- (55, 82.5, 110 Hz) para que el bucle sea continuo sin clic.
local function buildMusic()
  local dur, rate = 16.0, 16000
  local n = math.floor(dur * rate)
  local sd = love.sound.newSoundData(n, rate, 16, 1)
  local scale = { 220.00, 261.63, 293.66, 329.63, 392.00 } -- A menor: A C D E G
  local seq = { 1, 3, 5, 3, 2, 4, 5, 4, 1, 3, 4, 3, 5, 4, 2, 1, 1, 5, 4, 3 } -- 20 notas
  local noteLen = dur / #seq
  for i = 0, n - 1 do
    local t = i / rate
    -- Drones graves (bucle continuo)
    local droneLfo = 0.6 + 0.4 * math.sin(TAU * (1 / dur) * t)
    local drone = (math.sin(TAU * 55 * t) * 0.5
      + math.sin(TAU * 82.5 * t) * 0.3
      + math.sin(TAU * 110 * t) * 0.15) * droneLfo * 0.14
    -- Arpegio etéreo (una octava arriba, campanas que decaen)
    local slot = math.floor(t / noteLen)
    local lt = t - slot * noteLen
    local nf = scale[seq[(slot % #seq) + 1]] * 2
    local note = math.sin(TAU * nf * lt) * math.exp(-lt * 3.6) * 0.09
    -- Viento tenue
    local wind = nz() * 0.012 * (0.5 + 0.5 * math.sin(TAU * (1 / 8) * t))
    sd:setSample(i, clampv(drone + note + wind))
  end
  local src = love.audio.newSource(sd, "static")
  src:setLooping(true)
  return src
end

-- ===================== API =====================
function Audio.init()
  if Audio.ready then return end
  local ok = pcall(function()
    Audio.sfx = buildSfx()
    Audio.music = buildMusic()
  end)
  Audio.ready = ok and true or false
end

local function musicGain()
  return Audio.musicVol * Audio.master * (Audio.muted and 0 or 1)
end

function Audio.applyMusicVol()
  if Audio.music then Audio.music:setVolume(musicGain()) end
end

function Audio.startMusic()
  if not Audio.ready or not Audio.music then return end
  Audio.applyMusicVol()
  if not Audio.music:isPlaying() then Audio.music:play() end
end

function Audio.stopMusic()
  if Audio.music then Audio.music:stop() end
end

function Audio.playSfx(name, vol)
  if not Audio.ready or Audio.muted then return end
  local base = Audio.sfx[name]
  if not base then return end
  local s = base:clone()
  s:setVolume((vol or 1) * Audio.sfxVol * Audio.master)
  s:play()
end

-- Controles para los ajustes (se usarán en el menú de pausa)
local function clamp01(v) return math.max(0, math.min(1, v)) end

function Audio.setMaster(v) Audio.master = clamp01(v); Audio.applyMusicVol() end
function Audio.setMusicVol(v) Audio.musicVol = clamp01(v); Audio.applyMusicVol() end
function Audio.setSfxVol(v) Audio.sfxVol = clamp01(v) end
function Audio.getMaster() return Audio.master end
function Audio.getMusicVol() return Audio.musicVol end
function Audio.getSfxVol() return Audio.sfxVol end
function Audio.isMuted() return Audio.muted end
function Audio.toggleMute()
  Audio.muted = not Audio.muted
  Audio.applyMusicVol()
  return Audio.muted
end
function Audio.setMuted(m)
  Audio.muted = m and true or false
  Audio.applyMusicVol()
end

return Audio
