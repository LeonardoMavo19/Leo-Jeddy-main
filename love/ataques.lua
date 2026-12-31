-- Dibujo de los ataques en pixel art: proyectiles, ondas, golpes y marcas del suelo. 1 px del dibujo = 1 unidad.
local UI = require("ui")
local Audio = require("audio")
local lg = love.graphics
local A = {}
local TAU = math.pi * 2

-- Hojas: columnas (cuadros), filas (direcciones) y punto de apoyo si no es el centro
local HOJA = {
  at_silbido = { 3, 16 }, at_grito = { 3, 16 }, at_onda = { 3, 16 }, at_animas = { 3, 16 }, at_hojas = { 3, 16 }, at_aviso = { 3, 16 },
  at_nota = { 3, 1 }, at_lamento = { 4, 1 }, at_trampa = { 4, 1, 24, 26 }, at_charco = { 4, 1 }, at_tunel = { 4, 1, 20, 14 }, at_cirio = { 4, 1 },
  at_trampa_fin = { 6, 1, 32, 44 }, at_poof = { 6, 1 }, at_azote = { 6, 1 }, at_explosion = { 7, 1 }, at_agarre = { 6, 1 },
  at_polvo = { 6, 1, 32, 40 }, at_brote = { 6, 1, 32, 52 }, at_cura = { 5, 1, 16, 40 },
}
local TIRO = {
  silbon = "at_hueso", llorona = "at_lagrima", cabron = "at_tajo", duendes = "at_moneda", animas = "at_anima", brujas = "at_estrella",
  beast_spit = "at_escupitajo_", wraith_bolt = "at_orbe", eye_beam = "at_mirada",
}
-- Efecto de un solo dibujo; los que no están en SUELO van por encima de los personajes
local TIRA = { golem_slam = "at_azote", dust_burst = "at_polvo", claw_slash = "at_zarpazo", beast_ember = "at_brasa", duende_poof = "at_poof" }
local SUELO = { at_azote = true, at_polvo = true, at_brote = true, at_explosion = true }
local SECO = { at_azote = true, at_explosion = true }      -- hacen daño al instante: el dibujo llega casi de golpe a su tamaño
-- Ondas: pieza que se repite en círculo, a qué fracciones del radio, lo que viaja con ella y opacidad
local ONDA = {
  silbon_whistle = { "at_silbido", { 1 }, "at_nota", 0.5 },     -- no hace daño: tenue, que resalten los huesos
  player_silbon_whistle = { "at_silbido", { 1, 0.7 }, "at_nota" },
  llorona_scream = { "at_grito", { 1, 0.66, 0.33 }, "at_lamento" }, player_llorona_tsunami = { "at_grito", { 1, 0.7 } },
  player_animas_nova = { "at_animas", { 1, 0.7 } }, ability_burst = { "at_onda", { 1 } }, curacion = { "at_hojas", { 1 } },
}
-- Golpe cuerpo a cuerpo de cada monstruo (los demás arañan)
-- Lo que se oye cuando nace cada efecto
local SONIDO = { at_mordisco = "mordisco", at_picada = "picada", at_rasguno = "rasguno", at_punetazo = "punetazo", at_llamarada = "llamarada",
  at_brote = "brota", at_agarre = "agarre", at_explosion = "explosion", at_trampa_fin = "trampa",
  golem_slam = "azote", curacion = "curacion", claw_slash = "golpe_cabron" }

local GOLPE = { larva = "at_mordisco", fauces = "at_mordisco", arana = "at_picada", golem = "at_punetazo", candileja = "at_llamarada" }

local quads = {}
local function celda(name, col, row, x, y, flip)
  local im, q = UI.img[name], quads[name]
  if not q then
    local h = HOJA[name] or (im:getHeight() > 100 and { 4, 16 } or { 5, 1 })     -- proyectil, o golpe de 5 cuadros
    q = { n = h[1], w = im:getWidth() / h[1], h = im:getHeight() / h[2] }
    q.ax, q.ay = h[3] or q.w / 2, h[4] or q.h / 2
    for r = 0, h[2] - 1 do
      for c = 0, h[1] - 1 do q[r * h[1] + c] = lg.newQuad(c * q.w, r * q.h, q.w, q.h, im:getDimensions()) end
    end
    quads[name] = q
  end
  -- col entre 0 y 1 (sin llegar a 1) = avance del efecto; col entero = cuadro que se repite
  lg.draw(im, q[row * q.n + (col < 1 and math.floor(col * q.n) or col % q.n)], math.floor(x), math.floor(y), 0, flip or 1, 1, q.ax, q.ay)
end

local function fila(dx, dy) return math.floor(math.atan2(dy, dx) / TAU * 16 + 0.5) % 16 end

-- Aro de piezas iguales, cada una mirando hacia afuera
local function aro(name, x, y, r, t)
  local n = math.max(6, math.floor(TAU * r / 22 + 0.5))
  for i = 0, n - 1 do
    local a = i / n * TAU
    celda(name, 3 + math.floor(t * 10) % 3, math.floor(i / n * 16 + 0.5) % 16, x + math.cos(a) * r, y + math.sin(a) * r)
  end
end

local function hojaTiro(shot) return TIRO[shot.shotType] .. (shot.shotType == "beast_spit" and shot.variant or "") end

-- Recién lanzados van por debajo de los personajes: así salen del monstruo en vez de amontonarse encima
function A.tiros(lista, cerca)
  lg.setColor(1, 1, 1, 1)
  for _, shot in ipairs(lista) do
    local edad = shot.animTime or 0
    local lento = not shot.alto and edad * math.sqrt(shot.vx ^ 2 + shot.vy ^ 2) < 45
    if lento == cerca and not shot.oculto then
      celda(hojaTiro(shot), 4 + math.floor(edad * 12 + (shot.ang or 0) * 4) % 4, fila(shot.vx, shot.vy), shot.x, shot.y - (shot.alto or 0))
    end
  end
end

-- Efecto que deja un proyectil al reventar
function A.impacto(shot) return { art = hojaTiro(shot) .. "_fin", x = shot.x, y = shot.y, life = 0.3 } end

-- Golpe cuerpo a cuerpo: acompaña al jugador, del lado de quien pega. Uno a la vez y con pausa, para no taparlo
function A.golpe(lista, enemy, player, t)
  if t - (player.golpeT or -1) < 0.7 then return end
  player.golpeT = t
  local dx, dy = enemy.x - player.x, enemy.y - player.y
  local d = math.max(1, math.sqrt(dx * dx + dy * dy))
  table.insert(lista, { art = GOLPE[enemy.typeKey] or "at_rasguno", sigue = player, x = dx / d * 14, y = dy / d * 14 - 16, life = 0.35 })
end

function A.envejecer(lista, dt, player)
  for i = #lista, 1, -1 do
    local e = lista[i]
    if not e.oido then
      e.oido = true
      Audio.playSfx(SONIDO[e.art or e.kind], 1, e.sigue and e.x or e.x - player.x)
    end
    e.life = e.life - dt
    if e.maxRadius then
      local rapidez = (e.kind == "llorona_scream" or e.kind == "silbon_whistle") and 4 or 6
      e.radius = e.radius + (e.maxRadius - e.radius) * rapidez * dt
    end
    if e.life <= 0 then table.remove(lista, i) end
  end
end

function A.efectos(lista, t, suelo)
  for _, e in ipairs(lista) do
    e.total = e.total or e.life
    local art, onda = e.art or TIRA[e.kind], ONDA[e.kind]
    if art and suelo == (SUELO[art] or false) then
      local s, p = e.sigue, 1 - e.life / e.total
      if SECO[art] then p = math.sqrt(p) end
      lg.setColor(1, 1, 1, 1)
      celda(art, math.min(0.999, p), 0, e.x + (s and s.x or 0), e.y + (s and s.y or 0))
    elseif onda and suelo then
      local c, a = e.color or { 1, 1, 1 }, math.min(1, math.ceil(e.life / e.total * 9) / 3)   -- se apaga en tres escalones
      lg.setColor(c[1], c[2], c[3], a * (onda[4] or 1))
      if e.limite then aro(onda[1], e.x, e.y, e.limite, t) end      -- hasta dónde duele, desde el primer instante
      for k, f in ipairs(onda[2]) do
        if e.radius * f > 14 then aro(onda[1], e.x, e.y, e.radius * f, t + k * 0.1) end
      end
      if onda[3] and e.radius > 40 then
        for i = 0, 7 do
          local ang = (i + 0.5) / 8 * TAU
          celda(onda[3], 12 + (onda[3] == "at_nota" and i or math.floor(t * 8) + i), 0, e.x + math.cos(ang) * e.radius * 0.84, e.y + math.sin(ang) * e.radius * 0.84)
        end
      end
    end
  end
end

-- Peligros pegados al suelo: trampas, charcos, y dónde van a caer el puño de la mole, las monedas y las lágrimas
function A.peligros(trampas, enemigos, tiros, t)
  for _, s in ipairs(tiros) do
    if s.alto then
      lg.setColor(1, 1, 1, s.vuelo - s.animTime < 0.3 and 1 or 0.6)
      aro("at_aviso", s.tx, s.ty, 22, t)
    end
  end
  for _, tr in ipairs(trampas) do
    lg.setColor(1, 1, 1, (tr.arma or 0) <= 0 and (tr.life > 2 or math.floor(tr.life * 8) % 2 == 0) and 1 or 0.45)       -- parpadea antes de irse
    celda(tr.charco and "at_charco" or "at_trampa", 4 + math.floor(t * 4 + tr.x) % 4, 0, tr.x, tr.y)
  end
  for _, e in ipairs(enemigos) do
    if e.gstate == "windup" then
      lg.setColor(1, 1, 1, e.stateTimer < 0.25 and 1 or 0.66)
      aro("at_aviso", e.x, e.y, 80, t)
    end
  end
end

function A.tunel(enemy, t)
  lg.setColor(1, 1, 1, 1)
  celda("at_tunel", 4 + math.floor(t * 10) % 4, 0, enemy.x, enemy.y, (enemy.facingX or 0) < 0 and -1 or 1)
end

function A.cirio(x, y, t, alcance)
  lg.setColor(1, 1, 1, 1)
  for i = 0, 5 do                                                 -- brasas que marcan hasta dónde quema
    local a = i / 6 * TAU + t * 2
    celda("at_brasa", 5 + math.floor(t * 8 + i) % 5, 0, x + math.cos(a) * alcance, y + math.sin(a) * alcance)
  end
  celda("at_cirio", 4 + math.floor(t * 10) % 4, 0, x, y)
end

return A
