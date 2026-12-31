-- Armas de la bodega: cómo vuela y se dibuja lo que lanza Yefferson. Sin arma, tira piedras.
local UI = require("ui")
local Audio = require("audio")
local A = {}
local lg = love.graphics

-- cad y vel multiplican la espera entre tiros y la rapidez; todo lo demás lo ponen las mejoras del jugador
A.datos = {
  resortera = { art = "metra", vel = 1.5, cad = 1.2, dmg = 2 },
  chapita = { art = "chapita", vel = 1.15, cad = 1.15, extra = 2, spread = 0.17, alcance = 250 },
  yoyo = { art = "yoyo", vel = 1.1, cad = 1, atraviesa = true, alcance = 215 },
  trompo = { art = "trompo", vel = 0.9, cad = 2, atraviesa = true, alcance = 150, baila = 2.1 },
}
-- Cartas que con esa arma no cambian nada: no se ofrecen
local SIN_EFECTO = {
  yoyo = { morral_ampliado = true, recarga_veloz = true, rapid_fire = true, roca_afilada = true, ricochet = true, rastreador_piedras = true },
  trompo = { roca_afilada = true, ricochet = true },
}
function A.sirve(carta, arma) return not (SIN_EFECTO[arma] and SIN_EFECTO[arma][carta]) end

local GOLPE = 0.7          -- cada cuánto vuelve a pegar el trompo que baila
A.RADIO_TROMPO = 26

local function dist(a, b) return math.sqrt((a.x - b.x) ^ 2 + (a.y - b.y) ^ 2) end

-- El yoyo no se lanza otra vez hasta que vuelve a la mano
function A.lista(stones, arma)
  if arma ~= "yoyo" then return true end
  for _, s in ipairs(stones) do if s.arma == "yoyo" then return false end end
  return true
end

-- ¿Hay algún trompo bailando? (mientras sí, zumba)
function A.baila(stones)
  for _, s in ipairs(stones or {}) do if s.baila then return true end end
  return false
end

-- Mueve un tiro según su arma. Devuelve true cuando hay que quitarlo.
function A.mueve(s, player, dt, ancho, alto)
  local d = A.datos[s.arma]
  local rapidez = math.sqrt(s.vx ^ 2 + s.vy ^ 2)
  if s.vuelve and dist(s, player) < rapidez * dt + 24 then Audio.playSfx("yoyo_mano"); return true end   -- ya llega a la mano en este paso
  local x, y = s.x + s.vx * dt, s.y + s.vy * dt
  if s.arma == "resortera" then s.x, s.y = x, y; return false end           -- fuera del mapa lo quita el juego
  s.x, s.y = math.max(0, math.min(ancho, x)), math.max(0, math.min(alto, y))
  s.andado = (s.andado or 0) + rapidez * dt
  local llego = s.andado >= d.alcance or s.x ~= x or s.y ~= y
  if s.arma == "chapita" then return llego end
  if s.arma == "yoyo" then
    if llego and not s.vuelve then s.vuelve, s.hitEnemies = true, {} end    -- de vuelta pega otra vez
    if not s.vuelve then return false end
    local m = math.max(1, dist(s, player))
    s.vx, s.vy = (player.x - s.x) / m * s.rapidez * 1.15, (player.y - 14 - s.y) / m * s.rapidez * 1.15
    return false
  end
  if llego and not s.baila then s.baila, s.golpe, s.vx, s.vy, s.radius = d.baila, 0, 0, 0, A.RADIO_TROMPO end
  if not s.baila then return false end
  s.baila, s.golpe = s.baila - dt, s.golpe - dt
  if s.golpe <= 0 then s.golpe, s.hitEnemies = GOLPE, {} end
  return s.baila <= 0
end

local quads = {}
local function cuadro(name, i, x, y)
  local im = UI.img[name]
  local w, h = im:getWidth() / 4, im:getHeight()
  quads[name] = quads[name] or { lg.newQuad(0, 0, w, h, im), lg.newQuad(w, 0, w, h, im), lg.newQuad(w * 2, 0, w, h, im), lg.newQuad(w * 3, 0, w, h, im) }
  lg.draw(im, quads[name][math.floor(i) % 4 + 1], math.floor(x), math.floor(y), 0, 1, 1, math.floor(w / 2), math.floor(h / 2))
end

function A.dibuja(s, player, t)
  if s.arma == "yoyo" then                                                    -- la guaya, a puntos
    local x0, y0 = player.x, player.y - 20
    local n = math.max(1, math.floor(dist(s, { x = x0, y = y0 }) / 5))
    lg.setColor(0.93, 0.90, 0.80, 0.85)
    for i = 1, n - 1 do lg.rectangle("fill", math.floor(x0 + (s.x - x0) * i / n), math.floor(y0 + (s.y - y0) * i / n), 2, 2) end
  end
  lg.setColor(1, 1, 1, (s.baila or 1) < 0.5 and math.floor(t * 12) % 2 == 0 and 0.4 or 1)      -- el trompo parpadea antes de caerse
  if s.baila then cuadro("trompo_giro", t * 12, s.x, s.y + 5) end
  cuadro("arma_" .. A.datos[s.arma].art, t * 14, s.x, s.y - (s.baila and 5 or 0))
end

return A
