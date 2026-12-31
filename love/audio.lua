-- audio.lua: carga y mezcla los sonidos de assets/sonidos (originales del juego, hechos por síntesis).
-- nombre_1, nombre_2... son tomas del mismo sonido: se elige una al azar. mus_* y ambiente suenan en bucle.
local Audio = { master = 0.85, musicVol = 0.55, sfxVol = 0.85, muted = false, sfx = {}, pistas = {}, ready = false }

local DIR = "assets/sonidos/"
local FUNDIDO = 1.2                               -- segundos que tarda una música en dar paso a otra
local AZAR = love.math.newRandomGenerator(7)      -- propio: el sonido no altera el azar del combate
local ESCENA = {
  menu = { mus_menu = 1.35 },
  game = { mus_pelea = 1, ambiente = 1 },
  jefe = { mus_jefe = 1, ambiente = 0.6 },
  fin = { ambiente = 1 },
}
local PAUSA = { sin_piedras = 1.5, tiro_escupitajo = 0.5, tiro_mirada = 0.5, tiro_orbe = 0.5, herido = 0.35, zumbido_cirio = 0.55, latido = 1.1 }     -- mínimo entre dos veces del mismo sonido
local VOCES = 3                                   -- copias del mismo sonido sonando a la vez

function Audio.init()
  if Audio.ready then return end
  for _, f in ipairs(love.filesystem.getDirectoryItems(DIR)) do
    local name = f:match("^(.+)%.ogg$")
    local bucle = name and (name == "ambiente" or name:find("^mus_"))
    local ok, src = pcall(love.audio.newSource, DIR .. f, bucle and "stream" or "static")
    if name and ok then
      if bucle then
        src:setLooping(true)
        Audio.pistas[name] = { src = src, nivel = 0 }
      else
        local grupo = name:match("^(.+)_%d$") or name
        Audio.sfx[grupo] = Audio.sfx[grupo] or { t = -9 }
        table.insert(Audio.sfx[grupo], { src })
      end
    end
  end
  Audio.ready = true
end

-- dx = a cuánto del jugador ocurre (izquierda negativo): se oye de ese lado y se apaga con la distancia
function Audio.playSfx(name, vol, dx)
  local g = Audio.sfx[name]
  if not g or Audio.muted then return end
  local now = love.timer.getTime()
  if now - g.t < (PAUSA[name] or 0.04) then return end
  local toma = g[AZAR:random(#g)]
  local s
  for _, c in ipairs(toma) do if not c:isPlaying() then s = c; break end end
  if not s then
    if #toma >= VOCES then return end
    s = toma[1]:clone()
    table.insert(toma, s)
  end
  g.t = now
  dx = dx or 0
  local lejos = math.max(0.25, math.min(1, 1.4 - math.abs(dx) / 900))
  s:setVolume(math.min(1, (vol or 1) * lejos * Audio.sfxVol * Audio.master))
  if s:getChannelCount() == 1 then
    s:setPitch(0.95 + AZAR:random() * 0.1)
    local lado = math.max(-0.7, math.min(0.7, dx / 700))
    s:setRelative(true)
    s:setPosition(lado, 0, -math.sqrt(1 - lado * lado))
  end
  s:play()
end

-- Sonido que dura mientras pasa algo: se llama en cada cuadro y suena en bucle solo si suena = true
function Audio.sostiene(name, suena)
  local s = Audio.sfx[name] and Audio.sfx[name][1][1]
  if not s then return end
  if not suena then s:stop(); return end
  s:setVolume(Audio.sfxVol * Audio.master)
  if not s:isPlaying() then s:setLooping(true); s:play() end
end

-- Llamada con la que se presenta cada jefe
function Audio.playBoss(id) Audio.playSfx("jefe_" .. id:match("[^_]+$")) end      -- el_silbon -> jefe_silbon

-- Música de fondo: "menu", "game", "jefe" o "fin" (solo la noche)
function Audio.setScene(scene)
  Audio.scene = scene
  if scene == "fin" then return end
  for _, n in ipairs({ "derrota", "victoria" }) do       -- duran varios segundos: no deben seguir en la pantalla nueva
    for _, toma in ipairs(Audio.sfx[n] or {}) do
      for _, s in ipairs(toma) do s:stop() end
    end
  end
end

-- Corta todo de golpe (los videos traen su propio audio)
function Audio.stopMusic()
  Audio.scene = nil
  for _, p in pairs(Audio.pistas) do p.nivel = 0; p.src:stop() end
end

function Audio.update(dt)
  local quiere = ESCENA[Audio.scene] or {}
  for name, p in pairs(Audio.pistas) do
    local meta = quiere[name] or 0
    p.nivel = p.nivel < meta and math.min(meta, p.nivel + dt / FUNDIDO) or math.max(meta, p.nivel - dt / FUNDIDO)
    if p.nivel > 0 then
      p.src:setVolume(math.min(1, p.nivel * math.sqrt(Audio.musicVol) * Audio.master * 0.85))
      if not p.src:isPlaying() then p.src:play() end
    elseif p.src:isPlaying() then
      p.src:stop()
    end
  end
end

-- Controles de los ajustes
local function clamp01(v) return math.max(0, math.min(1, v)) end
function Audio.setMusicVol(v) Audio.musicVol = clamp01(v) end
function Audio.setSfxVol(v) Audio.sfxVol = clamp01(v) end
function Audio.getMusicVol() return Audio.musicVol end
function Audio.getSfxVol() return Audio.sfxVol end
function Audio.isMuted() return Audio.muted end
function Audio.setMuted(m)
  Audio.muted = m and true or false
  love.audio.setVolume(Audio.muted and 0 or 1)      -- corte general: música, efectos y videos
end
function Audio.toggleMute() Audio.setMuted(not Audio.muted) end

return Audio
