-- save.lua — guardado en disco: ajustes y mejor récord.
-- Formato: un archivo Lua que devuelve una tabla (patrón estándar de LÖVE),
-- escrito en la carpeta de guardado del juego.
-- shortcut: el archivo es Lua ejecutable, así que un save manipulado podría correr
-- código; es un juego local de un jugador, se asume confiable. Si algún día se
-- sincroniza en la nube o se comparte, cambiar a un formato de datos puro.
local Save = {}

local FILE = "progreso.sav"

-- nil en musicVol/sfxVol = usar el valor por defecto del audio.
-- shop = niveles comprados en La pulpería (perks permanentes).
Save.data = {
  musicVol = nil, sfxVol = nil, muted = false,
  difficulty = "majomeno",
  bestWave = 0, bestTime = 0,
  lochas = 0,
  shop = { revive = 0, ventaja = 0, reroll = 0, cana = 0 },
  bestiary = {},   -- leyendas desbloqueadas: { [clave] = true }
}

-- Lista fija: las claves iniciadas en nil no existen en Save.data, así que no se
-- pueden recorrer con pairs; hay que nombrarlas para poder cargarlas del archivo.
local KEYS = { "musicVol", "sfxVol", "muted", "difficulty", "bestWave", "bestTime", "lochas", "shop", "bestiary" }
local SHOP_KEYS = { "revive", "ventaja", "reroll", "cana" }

function Save.serialize(d)
  local s = d.shop or {}
  -- bestiary es un set con claves dinámicas: se arma aparte.
  local best = {}
  for k, v in pairs(d.bestiary or {}) do
    if v then best[#best + 1] = string.format("[%q] = true", tostring(k)) end
  end
  local bestStr = "{ " .. table.concat(best, ", ") .. " }"
  return string.format(
    "return {\n  musicVol = %s,\n  sfxVol = %s,\n  muted = %s,\n  difficulty = %q,\n"
    .. "  bestWave = %d,\n  bestTime = %d,\n  lochas = %d,\n"
    .. "  shop = { revive = %d, ventaja = %d, reroll = %d, cana = %d },\n  bestiary = %s,\n}\n",
    d.musicVol and string.format("%.4f", d.musicVol) or "nil",
    d.sfxVol and string.format("%.4f", d.sfxVol) or "nil",
    d.muted and "true" or "false",
    tostring(d.difficulty or "majomeno"),
    math.floor(d.bestWave or 0),
    math.floor(d.bestTime or 0),
    math.floor(d.lochas or 0),
    math.floor(s.revive or 0), math.floor(s.ventaja or 0),
    math.floor(s.reroll or 0), math.floor(s.cana or 0),
    bestStr)
end

function Save.load()
  if love.filesystem.getInfo(FILE) then
    local chunk = love.filesystem.load(FILE)          -- archivo propio en la carpeta de guardado
    if chunk then
      local ok, t = pcall(chunk)
      if ok and type(t) == "table" then
        for _, k in ipairs(KEYS) do
          if t[k] ~= nil then Save.data[k] = t[k] end
        end
      end
    end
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
    bestiary = { larva = true, candileja = true } }
  local f = assert(load(Save.serialize(src)))
  local back = f()
  assert(math.abs(back.musicVol - 0.3) < 1e-3 and back.muted == true
    and back.difficulty == "arrecho" and back.bestWave == 12 and back.bestTime == 95
    and back.lochas == 340 and back.shop.revive == 1 and back.shop.ventaja == 2 and back.shop.cana == 3
    and back.bestiary.larva == true and back.bestiary.candileja == true,
    "save roundtrip")
  return true
end

return Save
