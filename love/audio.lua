-- audio.lua — Audio 100% procedural (sin archivos externos).
-- Sintetiza efectos de sonido y una música ambiental en bucle para el
-- bosque maldito. Expone control de volumen/silencio para los ajustes.

local Audio = {
  master = 0.85,
  musicVol = 0.55,
  menuMusicBoost = 1.45,   -- realce extra solo para la música del menú principal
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
local function saw(f, t) local x = f * t; return 2 * (x - math.floor(x + 0.5)) end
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

-- EL SILBÓN: silbido realista de la escala do-re-mi-fa-sol-la-si.
-- Fase integrada para un glissando continuo entre notas; la última baja (cola fantasmal).
local function buildWhistle()
  local dur = 1.75
  local n = math.floor(dur * SR)
  local sd = love.sound.newSoundData(n, SR, 16, 1)
  local notes = { 523.25, 587.33, 659.25, 698.46, 783.99, 880.00, 987.77 }
  local nn = #notes
  local noteLen = dur / nn
  local phase = 0
  for i = 0, n - 1 do
    local t = i / SR
    local idx = math.min(nn, math.floor(t / noteLen) + 1)
    local lt = t - (idx - 1) * noteLen
    local target = notes[idx]
    local prev = notes[math.max(1, idx - 1)]
    local f = prev + (target - prev) * math.min(1, lt / 0.045) -- glissando de entrada
    if idx == nn and lt > noteLen * 0.5 then                   -- la última nota se apaga cayendo
      f = target * (1 - 0.18 * (lt - noteLen * 0.5) / (noteLen * 0.5))
    end
    local vib = 0.006 + 0.010 * math.min(1, lt / 0.12)         -- vibrato que crece
    f = f * (1 + vib * math.sin(TAU * 5.6 * t))
    phase = phase + TAU * f / SR
    local tone = math.sin(phase) * 0.80 + math.sin(2 * phase) * 0.05 -- timbre casi puro
    local chiff = nz() * 0.09 * math.exp(-lt * 42)              -- soplido en el ataque
    local artic = 0.62 + 0.38 * math.min(1, lt / 0.03) * math.min(1, (noteLen - lt) / 0.03)
    local master = math.min(1, t / 0.03) * math.min(1, (dur - t) / 0.14)
    sd:setSample(i, clampv((tone * artic + chiff) * master * 0.52))
  end
  return love.audio.newSource(sd, "static")
end

-- LA LLORONA: alarido desgarrado. Grito que sube rápido, se sostiene agudo y
-- tembloroso, y cae en un sollozo largo; voz con armónicos y aspereza.
local function buildWail()
  local dur = 1.75
  local n = math.floor(dur * SR)
  local sd = love.sound.newSoundData(n, SR, 16, 1)
  local phase = 0
  for i = 0, n - 1 do
    local t = i / SR
    local prog = t / dur
    local base
    if prog < 0.16 then
      base = 330 + (620 - 330) * (prog / 0.16)            -- "¡AY!" sube de golpe
    elseif prog < 0.52 then
      base = 620 - 45 * math.sin(TAU * 1.5 * t)           -- sostenido agudo
    else
      base = 620 * (1 - 0.58 * (prog - 0.52) / 0.48)      -- caída larga (desgarro)
    end
    local sob = 1 + 0.045 * math.sin(TAU * 6.8 * t)       -- sollozo
    local f = base * sob
    phase = phase + TAU * f / SR
    local voice = math.sin(phase) * 0.5 + math.sin(2 * phase) * 0.26
      + math.sin(3 * phase) * 0.14 + math.sin(4 * phase) * 0.06
    local detune = math.sin(phase * 1.011) * 0.12         -- batido inquietante
    local rasp = nz() * 0.09 * (0.5 + 0.5 * math.sin(TAU * 6.8 * t)) -- aspereza del grito
    local trem = 0.72 + 0.28 * math.sin(TAU * 6.8 * t)
    local env = math.min(1, t / 0.05) * math.min(1, (dur - t) / 0.3)
    sd:setSample(i, clampv((voice * trem + detune + rasp) * env * 0.5))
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

  -- Impacto de piedra en monstruo (gruñido/rugido breve)
  S.hit = build(0.10, function(t)
    local e = math.exp(-t * 38) * fin(t, 0.002)
    return (nz() * 0.6 + sine(95, t) * 0.5) * e * 0.6
  end)

  -- Rugido/gruñido del monstruo al ser golpeado (rango audible en altavoces pequeños)
  S.roar = build(0.22, function(t)
    local e = math.exp(-t * 11) * fin(t, 0.002)
    local growl = 0.55 + 0.45 * math.sin(TAU * 38 * t) -- textura de gruñido "rrr"
    local f = 240 - 70 * (t / 0.22)                    -- cae de 240 a 170 Hz
    local body = saw(f, t) * 0.40 + sine(f, t) * 0.35 + sine(2 * f, t) * 0.15
    return (body * growl + nz() * 0.28 * growl) * e * 0.72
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

  -- ===== SONIDOS DE JEFE (leyendas venezolanas) =====

  -- EL SILBÓN: su mítico silbido en escala do-re-mi-fa-sol-la-si (síntesis dedicada)
  S.boss_silbon = buildWhistle()

  -- LA LLORONA: alarido desgarrado (grito que sube, se sostiene y cae en sollozo)
  S.boss_llorona = buildWail()

  -- EL CAMBIAFORMAS: rugido grave y feroz de bestia
  S.boss_cambiaformas = build(1.2, function(t)
    local dur = 1.2
    local f = 78 + 34 * math.sin(math.pi * (t / dur))
    local growl = 0.55 + 0.45 * math.sin(TAU * 27 * t)
    local body = (saw(f, t) * 0.5 + math.sin(TAU * f * t) * 0.3) * growl
    local env = math.min(1, t / 0.04) * math.min(1, (dur - t) / 0.3)
    return (body + nz() * 0.35 * growl) * env * 0.6
  end)

  -- LOS DUENDES: risitas traviesas "hi-hi-hi"
  S.boss_duendes = build(1.1, function(t)
    local gate = (math.sin(TAU * 7 * t) > 0.1) and 1 or 0.12
    local hop = math.floor((t * 7) % 3)
    local f = 760 + hop * 140 + 40 * math.sin(TAU * 12 * t)
    local body = math.sin(TAU * f * t) * 0.5 + tri(f, t) * 0.18
    local env = math.min(1, t / 0.03) * math.min(1, (1.1 - t) / 0.2)
    return body * gate * env * 0.42
  end)

  -- LAS ÁNIMAS: coro de almas en pena con un tañido de campana
  S.boss_animas = build(1.5, function(t)
    local dur = 1.5
    local vib = 1 + 0.01 * math.sin(TAU * 4.5 * t)
    local voices = (math.sin(TAU * 220 * vib * t) + math.sin(TAU * 261.6 * vib * t) * 0.9
      + math.sin(TAU * 329.6 * vib * t) * 0.8 + math.sin(TAU * 219 * t) * 0.5) * 0.17
    local bell = math.sin(TAU * 880 * t) * math.exp(-t * 2.2) * 0.14
      + math.sin(TAU * 1318 * t) * math.exp(-t * 3) * 0.07
    local env = math.min(1, t / 0.25) * math.min(1, (dur - t) / 0.4)
    return (voices + bell + nz() * 0.02) * env * 0.5
  end)

  -- LAS BRUJAS: carcajada descendente "ja-ja-ja" con chillido
  S.boss_brujas = build(1.2, function(t)
    local dur = 1.2
    local prog = t / dur
    local gate = (math.sin(TAU * 6 * t) > 0) and 1 or 0.1
    local f = (520 - 180 * prog) * (1 + 0.05 * math.sin(TAU * 7.5 * t))
    local nasal = math.sin(TAU * f * t) * 0.4 + squ(f, t) * 0.12 + math.sin(TAU * 2.5 * f * t) * 0.08
    local shrill = math.sin(TAU * (1400 + 400 * prog) * t) * 0.05
    local env = math.min(1, t / 0.03) * math.min(1, (dur - t) / 0.2)
    return (nasal * gate + shrill) * env * 0.45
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

-- ===================== AMBIENTE DE BOSQUE (partida) =====================
-- Lecho suave: viento filtrado con rachas, grillos tenues y un zumbido grave.
-- Sin melodía, para que no distraiga del juego.
local function buildAmbience()
  local dur, rate = 16.0, 16000
  local n = math.floor(dur * rate)
  local sd = love.sound.newSoundData(n, rate, 16, 1)
  local lp, lp2 = 0, 0
  for i = 0, n - 1 do
    local t = i / rate
    local white = nz()
    lp = lp + (white - lp) * 0.05       -- viento (paso-bajo)
    lp2 = lp2 + (white - lp2) * 0.018   -- brisa grave
    local windAmp = 0.30 + 0.18 * math.sin(TAU * (1 / 8) * t) -- rachas (2 por bucle)
    local wind = (lp * 0.45 + lp2 * 0.9) * windAmp
    -- Grillos: trinos agudos y tenues
    local cri = math.sin(TAU * 4300 * t) * ((math.sin(TAU * 24 * t) > 0.45) and 1 or 0) * 0.018
      + math.sin(TAU * 5600 * t) * ((math.sin(TAU * 19 * t + 1.0) > 0.55) and 1 or 0) * 0.012
    -- Zumbido grave muy sutil (calidez del bosque)
    local hum = math.sin(TAU * 55 * t) * 0.035 * (0.6 + 0.4 * math.sin(TAU * (1 / 16) * t))
    sd:setSample(i, clampv(wind + cri + hum))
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
    Audio.ambience = buildAmbience()
  end)
  Audio.ready = ok and true or false
end

local function musicGain()
  -- Música del menú con un realce extra (acotado a 1.0), sin afectar el ambiente del juego
  return math.min(1, Audio.musicVol * Audio.master * (Audio.menuMusicBoost or 1)) * (Audio.muted and 0 or 1)
end
local function ambGain()
  return Audio.musicVol * 0.9 * Audio.master * (Audio.muted and 0 or 1)
end

function Audio.applyMusicVol()
  -- Corte maestro del motor: silencia TODO (música, ambiente y cualquier efecto en curso)
  if love.audio and love.audio.setVolume then
    love.audio.setVolume(Audio.muted and 0 or 1)
  end
  if Audio.music then Audio.music:setVolume(musicGain()) end
  if Audio.ambience then Audio.ambience:setVolume(ambGain()) end
end

-- Cambia la capa de fondo: "menu" (música melódica) o "game" (bosque suave)
function Audio.setScene(scene)
  Audio.scene = scene
  if not Audio.ready then return end
  if scene == "game" then
    if Audio.music then Audio.music:stop() end
    if Audio.ambience then
      Audio.ambience:setVolume(ambGain())
      if not Audio.ambience:isPlaying() then Audio.ambience:play() end
    end
  else
    if Audio.ambience then Audio.ambience:stop() end
    if Audio.music then
      Audio.music:setVolume(musicGain())
      if not Audio.music:isPlaying() then Audio.music:play() end
    end
  end
end

-- Compatibilidad: arrancar la música del menú
function Audio.startMusic() Audio.setScene("menu") end

function Audio.stopMusic()
  if Audio.music then Audio.music:stop() end
  if Audio.ambience then Audio.ambience:stop() end
end

function Audio.playSfx(name, vol)
  if not Audio.ready or Audio.muted then return end
  local base = Audio.sfx[name]
  if not base then return end
  local s = base:clone()
  s:setVolume((vol or 1) * Audio.sfxVol * Audio.master)
  s:play()
end

-- Sonido característico de cada jefe (por id de VENEZUELAN_BOSSES)
local BOSS_SFX = {
  el_silbon = "boss_silbon",
  la_llorona = "boss_llorona",
  el_cabron = "boss_cambiaformas",
  duendes = "boss_duendes",
  las_animas = "boss_animas",
  brujas = "boss_brujas",
}

function Audio.playBoss(id)
  Audio.playSfx(BOSS_SFX[id] or "bossAppear", 0.95)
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
