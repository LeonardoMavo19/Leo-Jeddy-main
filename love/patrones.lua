-- Ataques a distancia de los jefes. Cada uno se esquiva distinto:
--   Silbón: huesos que van y vuelven, y un saco de huesos que le gira alrededor y dispara de a uno
--   Llorona: crecientes, murallas de agua con un solo hueco, y lágrimas que dejan charcos que frenan
--   Cambiaformas: garras que se clavan y cierran el paso, y un zarpazo que barre en abanico de un lado al otro
--   Duendes: monedas que caen del cielo donde está la marca, y monedas que rebotan en los bordes de la pantalla
--   Ánimas: cerco de cirios que se cierra con una salida, y una procesión en fila que culebrea
--   Brujas: estrellas que se paran, apuntan y se lanzan, y una estrella grande que revienta en seis
-- Un tiro con .aire no toca al jugador. Un tiro con .modo se mueve con MODO; sin él, va derecho.
local Audio = require("audio")
local P = {}
local TAU = math.pi * 2
local azar = love.math.random

local function rumbo(s, x, y, rapidez)
  local dx, dy = x - s.x, y - s.y
  local m = math.max(1, math.sqrt(dx * dx + dy * dy))
  s.vx, s.vy = dx / m * rapidez, dy / m * rapidez
  return m
end

local MODO = {}

-- c = { player, vista = {x, y, w, h}, lanza = función que agrega un tiro, trampas = lo que queda en el suelo }. Devuelve true para quitar el tiro.
function MODO.vuelve(s, dt, c, t)
  if t < 0.95 or (s.jefe.hp or 0) <= 0 then
    local v = t < 0.95 and s.speed * math.cos(t / 0.95 * math.pi / 2) or math.max(120, s.speed)
    s.vx, s.vy = math.cos(s.ang) * v, math.sin(s.ang) * v
    return false
  end
  s.y = s.y + 25
  local m = rumbo(s, s.jefe.x, s.jefe.y, math.min(s.speed * 1.1, (t - 0.95) * 520))
  s.y = s.y - 25
  return m < 24
end

function MODO.saco(s, dt, c, t)
  if (s.jefe.hp or 0) <= 0 then return true end
  if t < s.sale then
    local r, a = 24 + math.min(1, t / 0.6) * 62, s.ang + t * 3.6
    local x, y = s.jefe.x + math.cos(a) * r, s.jefe.y - 25 + math.sin(a) * r
    s.vx, s.vy = (x - s.x) / dt, (y - s.y) / dt
  else
    s.modo = nil
    rumbo(s, c.player.x, c.player.y - 14, 300)
  end
end

function MODO.muro(s, dt, c, t)                  -- se abre desde el jefe hasta su lugar en la fila, y luego avanza pareja
  local lado = t < 0.6 and s.lado / 0.6 or 0
  s.vx = math.cos(s.ang) * s.speed - math.sin(s.ang) * lado
  s.vy = math.sin(s.ang) * s.speed + math.cos(s.ang) * lado
end

function MODO.clava(s, dt, c, t)
  local v = s.speed * math.exp(-4 * t)
  s.vx, s.vy = math.cos(s.ang) * v, math.sin(s.ang) * v
end

function MODO.cae(s, dt, c, t)
  if t < s.vuelo then
    s.vx, s.vy = (s.tx - s.x) / (s.vuelo - t), (s.ty - s.y) / (s.vuelo - t)
    local p = t / s.vuelo
    s.alto = 4 * 130 * p * (1 - p)
    return false
  end
  if s.aire then
    s.aire, s.alto, s.radius, s.vx, s.vy = nil, nil, 20, 0, 0.01
    if s.charco then
      table.insert(c.trampas, { charco = true, x = s.tx, y = s.ty + 8, life = 6 })
      Audio.playSfx("charco", 1, s.x - c.player.x)
    end
  end
end

function MODO.rebota(s, dt, c)
  if s.rebotes <= 0 then return end
  local v, x, y = c.vista, s.x + s.vx * dt, s.y + s.vy * dt
  if (x < v.x + 8 and s.vx < 0) or (x > v.x + v.w - 8 and s.vx > 0) then s.vx, s.rebotes = -s.vx, s.rebotes - 1 end
  if (y < v.y + 8 and s.vy < 0) or (y > v.y + v.h - 8 and s.vy > 0) then s.vy, s.rebotes = -s.vy, s.rebotes - 1 end
end

function MODO.cerco(s, dt, c, t)
  s.aire = t < 0.45 or nil                       -- prende antes de quemar
  local r = s.r0 * (1 - math.max(0, t - 0.45) / 2.7)
  if r < 12 then return true end
  local a = s.ang + t * 0.55
  s.vx, s.vy = (s.cx + math.cos(a) * r - s.x) / dt, (s.cy + math.sin(a) * r - s.y) / dt
end

function MODO.procesion(s, dt, c, t)
  s.aire = t < s.sale or nil
  if s.aire then                                 -- espera su turno detrás del jefe
    s.vx, s.vy = (s.jefe.x - s.x) / dt, (s.jefe.y - 20 - s.y) / dt
    s.oculto = true
    return (s.jefe.hp or 0) <= 0
  end
  s.oculto = nil
  local lado = math.cos((t - s.sale) * 3.4) * 150
  s.vx = math.cos(s.ang) * s.speed - math.sin(s.ang) * lado
  s.vy = math.sin(s.ang) * s.speed + math.cos(s.ang) * lado
end

function MODO.barrido(s, dt, c, t)               -- espera su turno en la garra y sale derecho
  if t < s.sale and (s.jefe.hp or 0) > 0 then
    s.vx, s.vy = (s.jefe.x - s.x) / dt, (s.jefe.y - 25 - s.y) / dt
    return false
  end
  s.modo, s.aire, s.oculto = nil, nil, nil
  s.vx, s.vy = math.cos(s.ang) * s.speed, math.sin(s.ang) * s.speed
  return (s.jefe.hp or 0) <= 0
end

function MODO.acecha(s, dt, c, t)
  if t < 0.55 then
    local v = s.speed * (1 - t / 0.55)
    s.vx, s.vy = math.cos(s.ang) * v, math.sin(s.ang) * v
  elseif t < s.sale then
    rumbo(s, c.player.x, c.player.y - 14, 1)      -- quieta, mirándote
  else
    s.modo = nil
    rumbo(s, c.player.x, c.player.y - 14, 390)
  end
end

function MODO.revienta(s, dt, c, t)
  if t < 0.8 then return false end
  for k = 0, 5 do c.lanza(s.x, s.y, s.ang + (k + 0.5) / 6 * TAU, 210, s.shotType, { radius = 10 }) end
  return true
end

function P.mueve(s, dt, c) return MODO[s.modo](s, math.max(dt, 1e-4), c, s.animTime or 0) end

-- Cada ataque recibe el jefe, el jugador, quién agrega tiros y las trampas del suelo, y devuelve la espera hasta el
-- siguiente. vuelta = cuántas veces ya salieron los seis (modo infinito): cada una trae más proyectiles.
local ATAQUE = {}

function ATAQUE.el_silbon(b, p, lanza, base, v)
  if b.atkCount % 3 == 0 then
    local n = 6 + v * 2
    for k = 0, n - 1 do lanza(b.x, b.y - 25, k / n * TAU, 150, "silbon", { radius = 11, modo = "saco", jefe = b, sale = 1 + k * 0.26, dura = 9 }) end
    return 3.9 + v * 0.4
  end
  local lejos = math.sqrt((p.x - b.x) ^ 2 + (p.y - b.y) ^ 2)
  for k = -1 - math.min(1, v), 1 + math.min(1, v) do
    lanza(b.x, b.y - 25, base + k * 0.36, math.max(300, math.min(560, lejos * 2.1)), "silbon", { radius = 12, modo = "vuelve", jefe = b })
  end
  return 2.6
end

-- Lágrimas (o monedas) que caen sobre su marca: la primera donde estás y las demás alrededor
local function lluvia(b, p, lanza, tipo, n, cerca, ancho, extra)
  for k = 0, n - 1 do
    local a, r = azar() * TAU, k == 0 and 0 or cerca + azar() * ancho
    local s = { radius = 10, modo = "cae", aire = true, vuelo = 0.95 + k * 0.13, dura = 1.15 + k * 0.13,
      tx = p.x + math.cos(a) * r, ty = p.y - 10 + math.sin(a) * r * 0.8 }
    for i, v in pairs(extra or {}) do s[i] = v end
    lanza(b.x, b.y - 12, 0, 0, tipo, s)
  end
end

function ATAQUE.la_llorona(b, p, lanza, base, v)
  if b.atkCount % 2 == 0 then return lluvia(b, p, lanza, "llorona", 5 + v, 60, 90, { charco = true }) end
  for fila = 0, (b.atkCount % 4 == 3 or v > 0) and 1 or 0 do      -- una de cada dos veces vienen dos crecientes seguidas
    local hueco = azar(-3, 1)
    for k = -6, 6 do
      if k < hueco or k > hueco + 2 then
        lanza(b.x, b.y - 20, base, 135 - fila * 45, "llorona", { radius = 11, modo = "muro", lado = k * 33 })
      end
    end
  end
end

function ATAQUE.el_cabron(b, p, lanza, base, v)
  if b.zarpazo then
    local n, lado = 7 + math.min(2, v), azar(0, 1) * 2 - 1             -- empieza por un lado y termina en el otro
    for k = 0, n - 1 do
      lanza(b.x, b.y - 25, base + lado * (k / (n - 1) - 0.5) * 1.9, 330, "cabron", { radius = 11, modo = "barrido", jefe = b, sale = 0.05 + k * 0.09, aire = true, oculto = true })
    end
    return
  end
  local n = 6 + math.min(2, v)
  for k = 0, n - 1 do lanza(b.x, b.y - 10, base + (k + 0.5) / n * TAU, 420, "cabron", { radius = 11, modo = "clava", dura = 2.6 }) end
end

function ATAQUE.duendes(b, p, lanza, base, v, trampas)
  table.insert(trampas, { x = b.x, y = b.y, life = 25 })
  if b.atkCount % 2 == 0 then
    lluvia(b, p, lanza, "duendes", 6 + v * 2, 45, 110)
    return 2.6
  end
  for k = -1.5, 1.5 + math.min(2, v) do lanza(b.x, b.y - 12, base + k * 0.5, 225, "duendes", { radius = 10, modo = "rebota", rebotes = 3, dura = 7 }) end
  table.insert(trampas, { x = p.x + (azar() - 0.5) * 60, y = p.y + (azar() - 0.5) * 60, life = 20, arma = 0.7 })
  return 2.8
end

function ATAQUE.las_animas(b, p, lanza, base, v)
  if b.atkCount % 2 == 0 then
    local n, salida, r = 14, azar(0, 13), 190
    for k = 0, n - 4 + math.min(1, v) do
      local a = (salida + k) / n * TAU
      lanza(p.x + math.cos(a) * r, p.y - 14 + math.sin(a) * r, a, 0, "animas", { radius = 12, modo = "cerco", r0 = r, cx = p.x, cy = p.y - 14, aire = true })
    end
    return 4.2
  end
  for k = 0, 6 + v * 2 do lanza(b.x, b.y - 20, base, 165, "animas", { radius = 12, modo = "procesion", jefe = b, sale = k * 0.2, aire = true, dura = 8 }) end
  return 3.4
end

function ATAQUE.brujas(b, p, lanza, base, v)
  if b.atkCount % 3 == 0 then
    for k = -math.min(1, v), math.min(1, v) do lanza(b.x, b.y - 15, base + k * 0.5, 215, "brujas", { radius = 13, modo = "revienta" }) end
    return 2.3
  end
  for k = 0, 3 + v do lanza(b.x, b.y - 15, base + (k - 1.5) * 0.75, 420, "brujas", { radius = 12, modo = "acecha", sale = 0.95 + k * 0.24 }) end
  return 2.6
end

function P.ataca(b, p, lanza, trampas)
  b.atkCount = (b.atkCount or 0) + 1
  return ATAQUE[b.bossId](b, p, lanza, math.atan2(p.y - b.y, p.x - b.x), math.min(3, b.vuelta or 0), trampas)
end

return P
