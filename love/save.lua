-- save.lua — guardado en disco: ajustes y mejor récord.
-- Formato: un archivo Lua que devuelve una tabla (patrón estándar de LÖVE),
-- escrito en la carpeta de guardado del juego.
-- shortcut: el archivo es Lua ejecutable, así que un save manipulado podría correr
-- código; es un juego local de un jugador, se asume confiable. Si algún día se
-- sincroniza en la nube o se comparte, cambiar a un formato de datos puro.
local Save = {}

local FILE = "progreso.sav"
local RUN_FILE = "partida.sav"   -- partida a medias, aparte para no arriesgar el progreso

-- nil en musicVol/sfxVol = usar el valor por defecto del audio.
-- shop = niveles comprados en La bodega (perks permanentes).
Save.data = {
  musicVol = nil, sfxVol = nil, muted = false,
  difficulty = "majomeno",
  bestWave = 0, bestTime = 0,
  lochas = 0,
  shop = { revive = 0, ventaja = 0, reroll = 0, cana = 0 },
  tutorialSeen = false,
  bestiary = {},   -- leyendas desbloqueadas: { [clave] = true }
  tiene = {},      -- armas y ropa compradas: { [clave] = true }; arma y ropa = lo que lleva puesto (nil = lo de siempre)
}

-- Lista fija: las claves iniciadas en nil no existen en Save.data, así que no se
-- pueden recorrer con pairs; hay que nombrarlas para poder cargarlas del archivo.
local KEYS = { "musicVol", "sfxVol", "muted", "difficulty", "bestWave", "bestTime", "lochas", "shop", "bestiary", "tutorialSeen", "tiene", "arma", "ropa" }

-- Tabla (anidada) de números, textos y booleanos -> texto Lua
local function dump(v)
  if type(v) == "table" then
    local out = {}
    for k, x in pairs(v) do out[#out + 1] = "[" .. dump(k) .. "] = " .. dump(x) end
    return "{ " .. table.concat(out, ", ") .. " }"
  elseif type(v) == "string" then return string.format("%q", v)
  end
  return tostring(v)
end

function Save.serialize(d) return "return " .. dump(d) .. "\n" end

function Save.writeRun(run) love.filesystem.write(RUN_FILE, "return " .. dump(run) .. "\n") end
function Save.clearRun() love.filesystem.remove(RUN_FILE) end

-- Lee un archivo propio que devuelve una tabla; nil si no existe o quedó dañado
-- (love.filesystem.load lanza error con un archivo a medias, por eso va dentro del pcall)
local function readTable(file)
  if not love.filesystem.getInfo(file) then return nil end
  local ok, t = pcall(function() return love.filesystem.load(file)() end)
  return ok and type(t) == "table" and t or nil
end

-- Devuelve la partida guardada, o nil si no hay o el archivo quedó dañado
function Save.loadRun()
  local run = readTable(RUN_FILE)
  if not run then return nil end
  for _, k in ipairs({ "wave", "fear", "elapsed", "revivesUsed" }) do
    if type(run[k]) ~= "number" then return nil end
  end
  for _, k in ipairs({ "upgrades", "unlocked", "equipped", "bossSkills", "abilityUses", "abilityEvolved" }) do
    if type(run[k]) ~= "table" then return nil end
  end
  return run
end

function Save.load()
  local t = readTable(FILE)
  if t then
    for _, k in ipairs(KEYS) do
      if t[k] ~= nil then Save.data[k] = t[k] end
    end
    if type(Save.data.tiene) ~= "table" then Save.data.tiene = {} end
  end
  return Save.data
end

function Save.write()
  love.filesystem.write(FILE, Save.serialize(Save.data))
end

-- Guarda el récord si esta partida lo superó. Devuelve true si hubo récord nuevo.
function Save.recordRun(wave, time)
  local nuevo = false
  if (wave or 0) > (Save.data.bestWave or 0) then
    Save.data.bestWave = wave
    Save.data.bestTime = math.floor(time or 0)
    nuevo = true
  elseif (wave or 0) == (Save.data.bestWave or 0) and (time or 0) > (Save.data.bestTime or 0) then
    Save.data.bestTime = math.floor(time or 0)
    nuevo = true
  end
  if nuevo then Save.write() end
  return nuevo
end

-- Chequeo rápido: serializar y volver a leer da los mismos valores.
function Save.selfTest()
  local src = { musicVol = 0.3, sfxVol = 0.7, muted = true, difficulty = "arrecho", bestWave = 12, bestTime = 95,
    lochas = 340, shop = { revive = 1, ventaja = 2, reroll = 0, cana = 3 },
    bestiary = { larva = true, candileja = true }, tutorialSeen = true, tiene = { yoyo = true }, arma = "yoyo" }
  local f = assert(load(Save.serialize(src)))
  local back = f()
  assert(math.abs(back.musicVol - 0.3) < 1e-3 and back.muted == true
    and back.difficulty == "arrecho" and back.bestWave == 12 and back.bestTime == 95
    and back.lochas == 340 and back.shop.revive == 1 and back.shop.ventaja == 2 and back.shop.cana == 3
    and back.tutorialSeen == true and back.bestiary.larva == true and back.bestiary.candileja == true
    and back.tiene.yoyo == true and back.arma == "yoyo" and back.ropa == nil,
    "save roundtrip")
  return true
end

return Save
