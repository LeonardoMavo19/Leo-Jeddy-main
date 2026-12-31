local Audio = require("audio")
local Save = require("save")
local UI = require("ui")
local Ataques = require("ataques")
local Patrones = require("patrones")
local Armas = require("armas")
local Tienda = require("tienda")
local Ambiente = require("ambiente")
local TENDERO_X, TENDERO_Y = 584, 110   -- dónde va el bodeguero sobre el fondo

local BOSS_LEGENDARY_SKILLS = {
  el_silbon = {
    id = "boss_silbon",
    bossId = "el_silbon",
    name = "Silbido del Silbón",
    category = "HABILIDAD DE JEFE",
    icon = "[SILBATO]",
    color = { 0.96, 0.85, 0.35 },
    desc = "Toca su botón y el silbido paraliza 2,5s a los monstruos cercanos. Recarga: 14s.",
    apply = function(player, game)
      player.bossSkills = player.bossSkills or {}
      player.bossSkills["boss_silbon"] = true
    end,
  },
  la_llorona = {
    id = "boss_llorona",
    bossId = "la_llorona",
    name = "Alarido de la Llorona",
    category = "HABILIDAD DE JEFE",
    icon = "[LLANTO]",
    color = { 0.45, 0.85, 1.00 },
    desc = "Toca su botón y una ola empuja a los monstruos y te baja un 30% el culillo. Recarga: 11s.",
    apply = function(player, game)
      player.bossSkills = player.bossSkills or {}
      player.bossSkills["boss_llorona"] = true
    end,
  },
  el_cabron = {
    id = "boss_cabron",
    bossId = "el_cabron",
    name = "Garras del Cambiaformas",
    category = "HABILIDAD DE JEFE",
    icon = "[GARRAS]",
    color = { 1.00, 0.35, 0.28 },
    desc = "Te vuelves bestia por 8s. Toca EMBESTIR y atropella a todos. Recarga: 12s.",
    apply = function(player, game)
      player.bossSkills = player.bossSkills or {}
      player.bossSkills["boss_cabron"] = true
    end,
  },
  duendes = {
    id = "boss_duendes",
    bossId = "duendes",
    name = "Fortuna y Evasión Duende",
    category = "HABILIDAD DE JEFE",
    icon = "[DUENDE]",
    color = { 0.48, 0.95, 0.45 },
    desc = "Toca su botón para desaparecer, salir lejos del peligro y calmarte un poco. Recarga: 7s.",
    apply = function(player, game)
      player.bossSkills = player.bossSkills or {}
      player.bossSkills["boss_duendes"] = true
    end,
  },
  las_animas = {
    id = "boss_animas",
    bossId = "las_animas",
    name = "Cirio de las Ánimas",
    category = "HABILIDAD DE JEFE",
    icon = "[CIRIO]",
    color = { 0.88, 0.94, 0.98 },
    desc = "Toca su botón y un cirio bendito gira a tu alrededor quemando lo que toca. Recarga: 9s.",
    apply = function(player, game)
      player.bossSkills = player.bossSkills or {}
      player.bossSkills["boss_animas"] = true
    end,
  },
  brujas = {
    id = "boss_brujas",
    bossId = "brujas",
    name = "Estrellas del Aquelarre",
    category = "HABILIDAD DE JEFE",
    icon = "[ESTRELLAS]",
    color = { 0.88, 0.48, 0.98 },
    desc = "Toca su botón y una lluvia de estrellas aturde e hiere a los monstruos cercanos. Recarga: 8s.",
    apply = function(player, game)
      player.bossSkills = player.bossSkills or {}
      player.bossSkills["boss_brujas"] = true
    end,
  },
}

-- =============================================================================
-- HABILIDADES ACTIVAS CON BOTÓN Y RECARGA (más fuerte = más recarga)
-- =============================================================================
local ABILITY_DEFS = {
  { key = "silbon",  bossId = "el_silbon",  name = "Silbón",       color = { 0.96, 0.85, 0.35 }, cooldown = 14 },
  { key = "llorona", bossId = "la_llorona", name = "Llorona",      color = { 0.45, 0.85, 1.00 }, cooldown = 11 },
  { key = "cabron",  bossId = "el_cabron",  name = "Cambiaformas", color = { 1.00, 0.35, 0.28 }, cooldown = 12 },
  { key = "duendes", bossId = "duendes",    name = "Duendes",      color = { 0.48, 0.95, 0.45 }, cooldown = 7  },
  { key = "animas",  bossId = "las_animas", name = "Ánimas",       color = { 1.00, 0.95, 0.60 }, cooldown = 9  },
  { key = "brujas",  bossId = "brujas",     name = "Brujas",       color = { 0.88, 0.48, 0.98 }, cooldown = 8  },
}
local ABILITY_BY_KEY, ABILITY_KEY_BY_BOSS = {}, {}
for _, d in ipairs(ABILITY_DEFS) do ABILITY_BY_KEY[d.key] = d; ABILITY_KEY_BY_BOSS[d.bossId] = d.key end
local STARTER_ABILITIES = { "silbon", "llorona", "animas" }   -- desbloqueadas y equipadas al empezar

-- =============================================================================
-- NIVELES DE DIFICULTAD (en criollo): Papaya (fácil), Majomeno (medio), Arrecho (difícil)
-- Cada uno ajusta cantidad/velocidad/daño de enemigos y vida de los jefes.
-- =============================================================================
local DIFFICULTIES = {
  { key = "papaya",   name = "Papaya",   sub = "Suave",   desc = "Pa' pasar el rato. Los espantos vienen flojitos.",   enemyMul = 0.70, speedMul = 0.86, dmgMul = 0.68, bossHpMul = 0.78, spawnMul = 1.30, color = { 0.55, 0.90, 0.45 } },
  { key = "majomeno", name = "Majomeno", sub = "Normal",  desc = "Ni muy muy ni tan tan. Lo normalito.",                enemyMul = 1.00, speedMul = 1.00, dmgMul = 1.00, bossHpMul = 1.00, spawnMul = 1.00, color = { 0.96, 0.82, 0.35 } },
  { key = "arrecho",  name = "Arrecho",  sub = "Candela", desc = "Pa' los guapos. Candela pura, te van a dar duro.",    enemyMul = 1.38, speedMul = 1.16, dmgMul = 1.40, bossHpMul = 1.32, spawnMul = 0.78, color = { 1.00, 0.38, 0.32 } },
}
local DIFF_BY_KEY = {}
for _, d in ipairs(DIFFICULTIES) do DIFF_BY_KEY[d.key] = d end
-- curDiff() se define más abajo (tras declarar `game`), para leer game.difficulty.
local curDiff

local UPGRADE_CATALOG = {
  {
    id = "morral_ampliado",
    name = "Morral Campesino",
    category = "MUNICION",
    maxLevel = 4,
    getDesc = function(lvl)
      local add = lvl == 1 and "+2 piedras" or (lvl == 2 and "+3 piedras" or "+4 piedras")
      return "Te caben más piedras en el morral (" .. add .. ")."
    end,
    apply = function(player, game, lvl)
      player.maxStones = (player.maxStones or 5) + (lvl == 1 and 2 or (lvl == 2 and 3 or 4))
      player.stones = player.maxStones
    end,
  },
  {
    id = "recarga_veloz",
    name = "Manos Ágiles",
    category = "MUNICION",
    maxLevel = 3,
    getDesc = function(lvl)
      return "Recargas piedras un " .. (lvl * 30) .. "% más rápido."
    end,
    apply = function(player, game, lvl)
      player.reloadInterval = math.max(0.25, (player.reloadInterval or 0.85) * 0.70)
    end,
  },
  {
    id = "multi_stone",
    name = "Lluvia de Cascajo",
    category = "OFENSIVA",
    maxLevel = 3,
    getDesc = function(lvl)
      return "Lanzas " .. (lvl == 1 and "una piedra más" or lvl .. " piedras más") .. " en cada tiro, en abanico."
    end,
    apply = function(player, game, lvl)
      player.projectileCount = (player.projectileCount or 1) + 1
    end,
  },
  {
    id = "rapid_fire",
    name = "Lanzamiento Rápido",
    category = "CADENCIA",
    maxLevel = 3,
    getDesc = function(lvl)
      return "Lanzas más seguido: cadencia +" .. (lvl * 25) .. "%."
    end,
    apply = function(player, game, lvl)
      player.fireCooldown = math.max(0.12, (player.fireCooldown or 0.38) * 0.75)
    end,
  },
  {
    id = "roca_afilada",
    name = "Guijarros Afilados",
    category = "OFENSIVA",
    maxLevel = 3,
    getDesc = function(lvl)
      return "Tus piedras atraviesan a " .. (lvl == 1 and "un monstruo más" or lvl .. " monstruos más") .. " antes de romperse."
    end,
    apply = function(player, game, lvl)
      player.stonePierce = (player.stonePierce or 1) + 1
    end,
  },
  {
    id = "heavy_rocks",
    name = "Peñasco Contundente",
    category = "POTENCIA",
    maxLevel = 3,
    getDesc = function(lvl)
      return "Piedras más pesadas (" .. (lvl * 35) .. "% más grandes) que empujan a los monstruos."
    end,
    apply = function(player, game, lvl)
      player.stoneRadius = (player.stoneRadius or 7) + 2.5
      player.stoneKnockback = (player.stoneKnockback or 1.0) + 0.6
    end,
  },
  {
    id = "stone_speed",
    name = "Honda Llanera",
    category = "ALCANCE",
    maxLevel = 3,
    getDesc = function(lvl)
      return "Más tensión en la honda: velocidad de tiro +" .. (lvl * 30) .. "%."
    end,
    apply = function(player, game, lvl)
      player.stoneSpeed = (player.stoneSpeed or 390) * 1.30
    end,
  },
  {
    id = "ricochet",
    name = "Rebote de Río",
    category = "TACTICA",
    maxLevel = 2,
    getDesc = function(lvl)
      return "Tus piedras rebotan hacia otro monstruo cercano tras el impacto."
    end,
    apply = function(player, game, lvl)
      player.stoneBounce = (player.stoneBounce or 0) + 1
    end,
  },
  {
    id = "swift_boots",
    name = "Alpargatas Ligeras",
    category = "MOVILIDAD",
    maxLevel = 3,
    getDesc = function(lvl)
      return "Corres más rápido: velocidad +" .. (lvl * 18) .. "%."
    end,
    apply = function(player, game, lvl)
      player.speed = (player.speed or 160) * 1.18
    end,
  },
  {
    id = "sprint_emergencia",
    name = "Escape del Asombro",
    category = "MOVILIDAD",
    maxLevel = 2,
    getDesc = function(lvl)
      return "Si un monstruo se te acerca a menos de " .. (40 + lvl * 50) .. " pasos, corres un 45% más rápido."
    end,
    apply = function(player, game, lvl)
      player.sprintRange = 40 + lvl * 50
    end,
  },
  {
    id = "fear_calm",
    name = "Respiración Serena",
    category = "SUPERVIVENCIA",
    maxLevel = 3,
    getDesc = function(lvl)
      return "Te baja el culillo un 40% y desde ahora recibes un 25% menos."
    end,
    apply = function(player, game, lvl)
      game.fear = math.max(0, game.fear - 40)
      player.fearResistance = (player.fearResistance or 1.0) * 0.75
    end,
  },
  {
    id = "oracion_abuela",
    name = "Oración de la Abuela",
    category = "SUPERVIVENCIA",
    maxLevel = 3,
    getDesc = function(lvl)
      return "Protección divina: reduce todo el miedo que recibes un " .. (lvl * 20) .. "%."
    end,
    apply = function(player, game, lvl)
      player.fearResistance = (player.fearResistance or 1.0) * 0.80
    end,
  },
  {
    id = "candil_luciernagas",
    name = "Farol de Luciérnagas",
    category = "SUPERVIVENCIA",
    maxLevel = 2,
    getDesc = function(lvl)
      return (lvl == 1 and "Un farol te alumbra" or "Tu farol alumbra más lejos") .. " y frena un 35% a los monstruos que entren en su luz."
    end,
    apply = function(player, game, lvl)
      player.lightRadius = 90 + lvl * 40
    end,
  },
  {
    id = "azabache_protector",
    name = "Amuleto de Azabache",
    category = "SUPERVIVENCIA",
    maxLevel = 2,
    getDesc = function(lvl)
      return "Emite un pulso protector cada " .. (8 - lvl * 2) .. "s que repele a los monstruos cercanos."
    end,
    apply = function(player, game, lvl)
      player.amuletInterval = 8 - lvl * 2
    end,
  },
  {
    id = "rastreador_piedras",
    name = "Ojo de Explorador",
    category = "MUNICION",
    maxLevel = 2,
    getDesc = function(lvl)
      return "Los monstruos derrotados siempre sueltan " .. (lvl == 1 and "una piedra" or lvl .. " piedras") .. " en el suelo para recargar."
    end,
    apply = function(player, game, lvl)
      player.stoneDrops = lvl
    end,
  },
  {
    id = "vital_relief",
    name = "Coraje Heroico",
    category = "SUPERVIVENCIA",
    maxLevel = 2,
    getDesc = function(lvl)
      return "Te quita TODO el culillo de una vez."
    end,
    apply = function(player, game, lvl)
      game.fear = 0
    end,
  },
}

local game = {
  state = "menu",
  fear = 0,
  elapsed = 0,
  spawnTimer = 0,
  stoneCooldown = 0,
  wave = 1,
  enemiesDefeated = 0,
  enemiesTotal = 5,
  enemiesSpawned = 0,
  waveBannerTimer = 0,
  upgradeOptions = {},
  enemies = {},
  stones = {},
  fearShots = {},
  trees = {},
  groundMarks = {},
  fireflies = {},
  touches = {},
  mouseJoysticks = {},
  mouseFiring = false,
  activeMouseButton = nil,
  moveInput = { x = 0, y = 0 },
  aimInput = { x = 0, y = 0 },
  maxEnemies = 4,
  spawnInterval = 3.0,
  difficulty = "majomeno",     -- Papaya / Majomeno / Arrecho
}

-- Nivel de dificultad activo (lee game.difficulty, declarado arriba como forward).
function curDiff() return DIFF_BY_KEY[game.difficulty] or DIFFICULTIES[2] end

-- Lochas ganadas al terminar una partida (según oleada, con bono de Caña e'plata).
local function earnLochas()
  local base = (game.wave or 1) * 10
  local ganadas = math.floor(base * (1 + 0.25 * Tienda.nivel("cana")))
  Save.data.lochas = (Save.data.lochas or 0) + ganadas
  Save.write()
  return ganadas
end

local function length(x, y)
  return math.sqrt(x * x + y * y)
end

local function normalized(x, y)
  local magnitude = length(x, y)
  if magnitude == 0 then return 0, 0 end
  if magnitude > 1 then return x / magnitude, y / magnitude end
  return x, y
end

local function clamp(value, minimum, maximum)
  return math.max(minimum, math.min(value, maximum))
end

-- === Escalado virtual: diseño de alto fijo, el ancho rellena la pantalla ===
local DESIGN_H = 640
local FLOAT_RADIUS = 74  -- radio del joystick táctil flotante (espacio virtual)

local function updateScale()
  local rw, rh = love.graphics.getDimensions()
  game.scale = rh / DESIGN_H
  game.vw = rw / game.scale
  game.vh = DESIGN_H
end

-- Dimensiones del lienzo virtual (lo que usa todo el layout)
local function screenDims()
  return game.vw or 960, game.vh or DESIGN_H
end

-- Medida según la vista: en el teléfono 1 unidad virtual es ~0,56 dp, así que textos
-- y botones necesitan más tamaño (48 dp de zona táctil son ~85 unidades)
local function ui(desktop, mobile)
  return game.isMobile and mobile or desktop
end

local function loadFonts()
  game.fonts = {
    hero = love.graphics.newFont(ui(34, 36)),
    title = love.graphics.newFont(ui(26, 28)),
    body = love.graphics.newFont(ui(16, 19)),
    button = love.graphics.newFont(ui(17, 20)),
    hud = love.graphics.newFont(ui(15, 18)),
    small = love.graphics.newFont(ui(13, 17)),
    badge = love.graphics.newFont(ui(11, 15)),
  }
  -- Filtro suave en las fuentes para que escalen nítidas (los sprites siguen en nearest)
  for _, f in pairs(game.fonts) do f:setFilter("linear", "linear") end
end

-- Convierte coordenadas reales de puntero/táctil al espacio virtual
local function toVirtual(x, y)
  local s = game.scale or 1
  return x / s, y / s
end

local function overlapsCircleRect(x, y, radius, left, top, width, height)
  local closestX = clamp(x, left, left + width)
  local closestY = clamp(y, top, top + height)
  return length(x - closestX, y - closestY) <= radius
end

local function joystickGeometry()
  local width, height = screenDims()
  local radius = math.min(70, height * 0.11)
  local inset = radius + 20
  return inset, width - inset, height - inset, radius
end

-- Centro de reposo del joystick derecho (flotante en móvil, fijo en PC)
local function rightStickRef()
  local width, height = screenDims()
  if game.isMobile then
    return width - FLOAT_RADIUS - 24, height - FLOAT_RADIUS - 24, FLOAT_RADIUS
  end
  local _, rightX, centerY, radius = joystickGeometry()
  return rightX, centerY, radius
end

-- Botón de habilidad i: arco por encima-izquierda del joystick derecho
local ABILITY_ANGLES = { math.rad(184), math.rad(231), math.rad(278) }
local function abilityButtonRect(i)
  local cx, cy, r = rightStickRef()
  local br = ui(26, 36)
  local ring = r + br + 18
  local a = ABILITY_ANGLES[i] or math.rad(200)
  return cx + math.cos(a) * ring, cy + math.sin(a) * ring, br
end

-- Botón de EMBESTIR: solo existe mientras eres bestia, por fuera del arco de habilidades
local function beastDashButtonRect()
  local cx, cy, r = rightStickRef()
  local ring, a = r + ui(116, 124), math.rad(207)
  return cx + math.cos(a) * ring, cy + math.sin(a) * ring, ui(34, 38)
end

local function joystickValue(x, y, centerX, centerY, radius)
  local dx, dy = x - centerX, y - centerY
  local magnitude = length(dx, dy)
  local deadzone = radius * 0.12
  local travel = radius * 0.66
  if magnitude <= deadzone then return 0, 0 end
  local strength = math.min(1, (magnitude - deadzone) / (travel - deadzone))
  return dx / magnitude * strength, dy / magnitude * strength
end

local function mouseJoystickFor(side)
  for _, joystick in pairs(game.mouseJoysticks) do
    if joystick.side == side then return joystick end
  end
end

local function refreshJoystickInput(side)
  local target = side == "left" and game.moveInput or game.aimInput
  local touch = game[side .. "Touch"]
  local mouseJoystick = mouseJoystickFor(side)
  if touch then
    target.x, target.y = touch.x, touch.y
  elseif mouseJoystick then
    target.x, target.y = mouseJoystick.x, mouseJoystick.y
  else
    target.x, target.y = 0, 0
  end
end

local function setJoystickInput(side, x, y)
  local leftX, rightX, centerY, radius = joystickGeometry()
  local centerX = side == "left" and leftX or rightX
  local inputX, inputY = joystickValue(x, y, centerX, centerY, radius)
  local target = side == "left" and game.moveInput or game.aimInput
  target.x, target.y = inputX, inputY
  local mouseJoystick = mouseJoystickFor(side)
  if mouseJoystick then mouseJoystick.x, mouseJoystick.y = inputX, inputY end
end

local function playerBoundsAt(x, y)
  local player = game.player
  return x - player.width / 2, y - player.height, player.width, player.height
end

local function treeBlocksPlayer(tree, x, y)
  local player = game.player
  local playerLeft = x - player.width / 2
  local playerRight = x + player.width / 2
  local trunkLeft = tree.x - 6
  local trunkRight = tree.x + 6
  local trunkTop = tree.y - 9
  return playerLeft < trunkRight
    and playerRight > trunkLeft
    and y - 6 < tree.y
    and y > trunkTop
end

local function pick3RandomUpgrades()
  local pool = {}
  game.playerUpgrades = game.playerUpgrades or {}
  local result = {}

  -- Si acabamos de vencer a un Boss folclorico, la tarjeta 1 es su HABILIDAD LEGENDARIA
  if game.defeatedBossReward and BOSS_LEGENDARY_SKILLS[game.defeatedBossReward]
    and not game.player.unlocked[ABILITY_KEY_BY_BOSS[game.defeatedBossReward]] then
    local bSkill = BOSS_LEGENDARY_SKILLS[game.defeatedBossReward]
    table.insert(result, {
      id = bSkill.id,
      bossId = bSkill.bossId,
      name = bSkill.name,
      category = bSkill.category,
      desc = bSkill.desc,
      icon = bSkill.icon,
      color = bSkill.color,
      isBossSkill = true,
      apply = bSkill.apply,
    })
  end

  -- Reunir habilidades normales que aun no hayan alcanzado su nivel maximo
  for _, u in ipairs(UPGRADE_CATALOG) do
    local curLvl = game.playerUpgrades[u.id] or 0
    if curLvl < (u.maxLevel or 3) and Armas.sirve(u.id, game.player.arma) then
      local nextLvl = curLvl + 1
      table.insert(pool, {
        id = u.id,
        name = u.name .. (nextLvl > 1 and (" (Nv. " .. nextLvl .. ")") or ""),
        baseName = u.name,
        category = u.category,
        desc = u.getDesc and u.getDesc(nextLvl) or u.desc,
        level = nextLvl,
        maxLevel = u.maxLevel or 3,
        apply = u.apply,
      })
    end
  end

  while #result < 3 and #pool > 0 do
    local idx = love.math.random(1, #pool)
    table.insert(result, pool[idx])
    table.remove(pool, idx)
  end
  if #result == 0 then                     -- modo infinito con todo al máximo: siempre queda una carta
    for _, u in ipairs(UPGRADE_CATALOG) do
      if u.id == "vital_relief" then
        result[1] = { id = u.id, name = u.name, baseName = u.name, category = u.category, desc = u.getDesc(), level = u.maxLevel, maxLevel = u.maxLevel, apply = u.apply }
      end
    end
  end

  return result
end

-- Otorga una mejora normal al azar (no al tope). Para "Ventaja de arranque".
local function grantRandomUpgrade()
  local pool = {}
  game.playerUpgrades = game.playerUpgrades or {}
  for _, u in ipairs(UPGRADE_CATALOG) do
    if (game.playerUpgrades[u.id] or 0) < (u.maxLevel or 3) and Armas.sirve(u.id, game.player.arma) then table.insert(pool, u) end
  end
  if #pool == 0 then return end
  local u = pool[love.math.random(1, #pool)]
  local nextLvl = (game.playerUpgrades[u.id] or 0) + 1
  game.playerUpgrades[u.id] = nextLvl
  if u.apply then u.apply(game.player, game, nextLvl) end
end

-- tall = alto del dibujo sobre el suelo (para poner la barra de vida)
local VENEZUELAN_BOSSES = {
  {
    id = "el_silbon",
    name = "EL SILBÓN",
    subtitle = "El silbador errante de los llanos",
    lore = "Si se escucha lejos... ya está a tu lado",
    baseHp = 22,
    speed = 52,
    tall = 123,
    assetKey = "el_silbon",
    color = { 0.96, 0.82, 0.40 },
  },
  {
    id = "la_llorona",
    name = "LA LLORONA",
    subtitle = "El espectro del río y los sauces",
    lore = "Su alarido hiela el bosque e intenta atraparte con sus manos",
    baseHp = 36,
    speed = 46,
    tall = 108,
    assetKey = "la_llorona",
    color = { 0.45, 0.85, 1.00 },
  },
  {
    id = "el_cabron",
    name = "EL CAMBIAFORMAS",
    subtitle = "La bestia salvaje de los montes",
    lore = "Corre en feroz embestida y ataca con brutales garras",
    baseHp = 52,
    speed = 64,
    tall = 115,
    assetKey = "el_cabron",
    color = { 1.00, 0.35, 0.30 },
  },
  {
    id = "duendes",
    name = "LOS DUENDES",
    subtitle = "Espíritus traviesos de los hongos",
    lore = "Embaucan a los caminantes y lanzan oro maldito",
    baseHp = 60,
    speed = 64,
    tall = 92,
    assetKey = "duendes",
    color = { 0.48, 0.95, 0.45 },
  },
  {
    id = "las_animas",
    name = "LAS ÁNIMAS",
    subtitle = "Procesión de almas con cirios encendidos",
    lore = "Almas en pena con velas. No las mires de frente",
    baseHp = 76,
    speed = 42,
    tall = 110,
    assetKey = "las_animas",
    color = { 0.88, 0.94, 0.98 },
  },
  {
    id = "brujas",
    name = "LAS BRUJAS",
    subtitle = "Hechiceras de la noche sobre la luna",
    lore = "Surcan el firmamento nocturno en escobas mágicas",
    baseHp = 92,
    speed = 60,
    tall = 113,
    assetKey = "brujas",
    color = { 0.88, 0.48, 0.98 },
  },
}

-- Mapa id->datos del jefe, para saber qué jefe te derrotó realmente
local BOSS_DATA_BY_ID = {}
for _, b in ipairs(VENEZUELAN_BOSSES) do BOSS_DATA_BY_ID[b.id] = b end

-- Después de la oleada 30 empieza el modo infinito: cuántas oleadas van de ahí en adelante
local function infinito() return math.max(0, (game.wave or 1) - #VENEZUELAN_BOSSES * 5) end

local function spawnBoss()
  local edge = love.math.random(1, 4)
  local x = edge == 1 and 0 or (edge == 2 and game.worldWidth or love.math.random() * game.worldWidth)
  local y = edge == 3 and 0 or (edge == 4 and game.worldHeight or love.math.random() * game.worldHeight)
  local bossTier = math.floor(game.wave / 5)
  local bossIndex = ((bossTier - 1) % #VENEZUELAN_BOSSES) + 1
  local loop = math.floor((bossTier - 1) / #VENEZUELAN_BOSSES)
  local data = VENEZUELAN_BOSSES[bossIndex]
  local bHp = math.floor((data.baseHp + loop * 30) * 1.6 * curDiff().bossHpMul)   -- vida según dificultad

  table.insert(game.enemies, {
    isBoss = true,
    bossId = data.id,
    name = data.name,
    subtitle = data.subtitle,
    lore = data.lore,
    color = data.color,
    assetKey = data.assetKey,
    x = x,
    y = y,
    width = 36,
    height = 46,
    bodyW = 50, bodyH = 80,                           -- donde pegan las piedras
    speed = data.speed * 1.18 * curDiff().speedMul,   -- más rápido según dificultad
    vuelta = loop,
    hp = bHp,
    maxHp = bHp,
    shootTimer = 1.0,
    hitFlash = 0,
    walkTimer = 0,
  })
end

-- Estirpes de monstruos: cada una con su paleta para romper la monotonia de la horda
local ENEMY_VARIANTS = {
  { -- 1. Carmesi (pesadilla roja)
    aura = { 0.35, 0.05, 0.12 }, bodyDark = { 0.26, 0.10, 0.15 }, body = { 0.48, 0.16, 0.22 },
    rim = { 0.95, 0.55, 0.55 }, spine = { 0.18, 0.06, 0.10 }, belly = { 0.80, 0.15, 0.28 },
    headDark = { 0.32, 0.10, 0.16 }, head = { 0.55, 0.18, 0.24 }, horn = { 0.14, 0.04, 0.08 },
    hornEdge = { 0.70, 0.20, 0.30 }, eyeGlow = { 1.0, 0.65, 0.10 }, eye = { 1.0, 0.85, 0.15 }, eyeInner = { 0.60, 0.05, 0.05 },
  },
  { -- 2. Sombra (espectro violeta, ojos cian)
    aura = { 0.20, 0.10, 0.35 }, bodyDark = { 0.14, 0.10, 0.24 }, body = { 0.26, 0.18, 0.42 },
    rim = { 0.65, 0.70, 1.0 }, spine = { 0.10, 0.07, 0.18 }, belly = { 0.45, 0.55, 1.0 },
    headDark = { 0.16, 0.12, 0.28 }, head = { 0.30, 0.22, 0.48 }, horn = { 0.08, 0.06, 0.14 },
    hornEdge = { 0.45, 0.40, 0.70 }, eyeGlow = { 0.30, 0.75, 1.0 }, eye = { 0.55, 0.95, 1.0 }, eyeInner = { 0.10, 0.25, 0.55 },
  },
  { -- 3. Ponzona (duende toxico verde, ojos amarillos)
    aura = { 0.12, 0.30, 0.10 }, bodyDark = { 0.10, 0.20, 0.08 }, body = { 0.20, 0.38, 0.14 },
    rim = { 0.70, 1.0, 0.55 }, spine = { 0.07, 0.14, 0.05 }, belly = { 0.60, 1.0, 0.25 },
    headDark = { 0.12, 0.24, 0.10 }, head = { 0.24, 0.44, 0.18 }, horn = { 0.06, 0.10, 0.04 },
    hornEdge = { 0.45, 0.70, 0.25 }, eyeGlow = { 0.70, 1.0, 0.20 }, eye = { 0.90, 1.0, 0.40 }, eyeInner = { 0.25, 0.45, 0.05 },
  },
  { -- 4. Ceniza (aparecido palido, ojos naranja brasa)
    aura = { 0.30, 0.28, 0.26 }, bodyDark = { 0.20, 0.19, 0.20 }, body = { 0.40, 0.38, 0.38 },
    rim = { 1.0, 0.98, 0.92 }, spine = { 0.14, 0.13, 0.14 }, belly = { 1.0, 0.55, 0.20 },
    headDark = { 0.24, 0.23, 0.23 }, head = { 0.48, 0.46, 0.45 }, horn = { 0.12, 0.11, 0.11 },
    hornEdge = { 0.65, 0.62, 0.60 }, eyeGlow = { 1.0, 0.50, 0.10 }, eye = { 1.0, 0.75, 0.25 }, eyeInner = { 0.55, 0.15, 0.02 },
  },
}

-- Factor global de dificultad ULTRA (toda la partida es ultradifícil)
local ULTRA_SPEED = 1.28
local ULTRA_SHOT = 0.80   -- disparan más seguido (intervalo * este factor)

-- Bestiario tenebroso: cada tipo tiene forma, vida, velocidad y conducta propias.
-- shoot = segundos entre disparos de miedo (0 = cuerpo a cuerpo, no dispara).
-- touchDmg = miedo infligido al tocar al jugador.  weight = probabilidad relativa.
-- body = ancho y alto del dibujo donde pegan las piedras (el roce con el jugador usa width/height, más chico).
local ENEMY_TYPES = {
  { key = "larva",  name = "Larva del mal sueño", shape = "larva",  hp = 1, speedMul = 1.36, body = { 24, 20 }, scale = 0.66, shoot = 0,   touchDmg = 6,  minWave = 1, weight = 5,
    col = { aura = {0.46,0.12,0.16}, dark = {0.26,0.09,0.13}, body = {0.52,0.17,0.23}, light = {0.82,0.32,0.36}, eye = {1.0,0.58,0.20}, glow = {1.0,0.34,0.14} } },
  { key = "bestia", name = "Bestia peluda", shape = "beast",  hp = 2, speedMul = 1.00, body = { 32, 34 }, scale = 0.72, shoot = 2.2, touchDmg = 7,  minWave = 1, weight = 4 },
  { key = "arana",  name = "Araña peluda", shape = "spider", hp = 2, speedMul = 1.52, body = { 32, 24 }, scale = 0.62, shoot = 0,   touchDmg = 8,  minWave = 1, weight = 4,
    col = { aura = {0.14,0.05,0.20}, dark = {0.07,0.06,0.11}, body = {0.17,0.13,0.23}, light = {0.36,0.30,0.46}, eye = {0.98,0.15,0.20}, glow = {1.0,0.20,0.25} } },
  { key = "espectro", name = "Espectro llorón", shape = "wraith", hp = 3, speedMul = 1.12, body = { 26, 40 }, scale = 0.86, shoot = 2.6, touchDmg = 9,  minWave = 2, weight = 3,
    col = { aura = {0.18,0.38,0.46}, dark = {0.10,0.16,0.20}, body = {0.18,0.28,0.34}, light = {0.42,0.62,0.68}, eye = {0.55,0.98,1.0}, glow = {0.30,0.80,1.0} } },
  { key = "ojo",    name = "Ojo que todo lo ve", shape = "eye",    hp = 3, speedMul = 0.72, body = { 28, 32 }, scale = 0.74, shoot = 1.3, touchDmg = 5,  minWave = 3, weight = 3,
    col = { aura = {0.34,0.10,0.40}, dark = {0.14,0.05,0.18}, body = {0.32,0.10,0.38}, light = {0.90,0.86,0.82}, eye = {1.0,0.90,0.30}, glow = {0.80,0.30,0.95} } },
  { key = "fauces", name = "Bocón tragón", shape = "maw",    hp = 5, speedMul = 0.90, body = { 34, 32 }, scale = 0.98, shoot = 0,   touchDmg = 14, minWave = 3, weight = 2,
    col = { aura = {0.42,0.08,0.08}, dark = {0.16,0.04,0.05}, body = {0.36,0.08,0.09}, light = {0.62,0.16,0.16}, eye = {1.0,0.80,0.20}, glow = {1.0,0.35,0.15} } },
  { key = "golem",  name = "Mole de piedra", shape = "golem",  hp = 9, speedMul = 0.56, body = { 44, 42 }, scale = 1.20, shoot = 0,   touchDmg = 18, minWave = 4, weight = 1,
    col = { aura = {0.20,0.26,0.20}, dark = {0.14,0.15,0.13}, body = {0.30,0.32,0.28}, light = {0.52,0.54,0.48}, eye = {0.55,1.0,0.60}, glow = {0.40,1.0,0.50} } },
  -- Tajada 4: espantos con mañas (reusan formas existentes, paleta propia)
  { key = "candileja", name = "La Candileja", shape = "maw", hp = 3, speedMul = 0.95, body = { 26, 34 }, scale = 0.90, shoot = 0, touchDmg = 10, minWave = 3, weight = 2, explodes = true,
    col = { aura = {0.45,0.14,0.04}, dark = {0.22,0.06,0.03}, body = {0.52,0.14,0.06}, light = {1.0,0.55,0.18}, eye = {1.0,0.85,0.30}, glow = {1.0,0.45,0.12} } },
  { key = "rebullon", name = "El Rebullón", shape = "wraith", hp = 3, speedMul = 1.15, body = { 30, 32 }, scale = 0.84, shoot = 0, touchDmg = 8, minWave = 4, weight = 2, splits = 2,
    col = { aura = {0.28,0.10,0.40}, dark = {0.12,0.05,0.18}, body = {0.30,0.14,0.44}, light = {0.70,0.45,0.95}, eye = {0.85,0.50,1.0}, glow = {0.70,0.30,1.0} } },
  { key = "ensalmadora", name = "La Ensalmadora", shape = "eye", hp = 4, speedMul = 0.80, body = { 28, 40 }, scale = 0.80, shoot = 0, touchDmg = 6, minWave = 5, weight = 2, heals = true,
    col = { aura = {0.10,0.34,0.14}, dark = {0.06,0.16,0.08}, body = {0.14,0.38,0.18}, light = {0.45,1.0,0.50}, eye = {0.80,1.0,0.40}, glow = {0.35,1.0,0.45} } },
}

local function pickEnemyType()
  local pool, total = {}, 0
  for _, ty in ipairs(ENEMY_TYPES) do
    if (game.wave or 1) >= (ty.minWave or 1) then total = total + ty.weight; pool[#pool + 1] = ty end
  end
  if total <= 0 then return ENEMY_TYPES[1] end
  local r = love.math.random() * total
  for _, ty in ipairs(pool) do
    r = r - ty.weight
    if r <= 0 then return ty end
  end
  return pool[#pool]
end

local function spawnEnemy()
  if game.tutorial and game.tutorial.step < 3 then return end   -- enemigos en pausa durante el tutorial
  if game.enemiesSpawned >= game.enemiesTotal then return end
  local isBossWave = (game.wave % 5 == 0)
  -- En oleada de jefe, el primer enemigo generado es el Jefe
  if isBossWave and game.enemiesSpawned == 0 then
    spawnBoss()
    game.enemiesSpawned = game.enemiesSpawned + 1
    return
  end

  local edge = love.math.random(1, 4)
  local x = edge == 1 and 0 or (edge == 2 and game.worldWidth or love.math.random() * game.worldWidth)
  local y = edge == 3 and 0 or (edge == 4 and game.worldHeight or love.math.random() * game.worldHeight)

  local ty = pickEnemyType()
  local baseSpeed = 52 + math.min(34, game.wave * 2.3)
  local hp = ty.hp + math.floor(game.wave / 8)        -- se endurecen con las oleadas
  -- Tajada 4: encopetados (élites) — grandes, aguantadores y pegan más; sueltan botín
  local isElite = (game.wave or 1) >= 3 and love.math.random() < 0.08 + math.min(0.17, infinito() * 0.01)
  local eScale = isElite and 1.5 or 1
  if isElite then hp = math.ceil(hp * 3.5) end
  local variant, palette
  if ty.shape == "beast" then
    variant = (love.math.random() < 0.5) and 1 or love.math.random(2, #ENEMY_VARIANTS)
    palette = ENEMY_VARIANTS[variant]
  else
    palette = ty.col
  end
  local ranged = (ty.shoot or 0) > 0
  table.insert(game.enemies, {
    isBoss = false,
    x = x,
    y = y,
    bodyW = ty.body[1] * eScale, bodyH = ty.body[2] * eScale,
    width = 26 * ty.scale * eScale,
    height = 34 * ty.scale * eScale,
    scale = ty.scale * (0.92 + love.math.random() * 0.16) * eScale,
    speed = baseSpeed * (ty.speedMul or 1) * ULTRA_SPEED * curDiff().speedMul,
    hp = hp,
    maxHp = hp,
    elite = isElite,
    shape = ty.shape,
    ranged = ranged,
    shootInterval = ranged and (ty.shoot * ULTRA_SHOT) or 0,
    shootTimer = ranged and (ty.shoot * ULTRA_SHOT) or 999,
    touchDmg = (ty.touchDmg or 8) * (isElite and 1.4 or 1),
    touchCD = 0,
    hitFlash = 0,
    walkTimer = 0,
    variant = variant,
    palette = palette,
    typeKey = ty.key,
    explodes = ty.explodes,
    splits = ty.splits,
    heals = ty.heals,
    healTimer = ty.heals and 3 or nil,
  })
  game.enemiesSpawned = game.enemiesSpawned + 1
end

-- Punto de guardado de la partida: al empezar cada oleada y al elegir mejora (pending).
-- shortcut: no guarda enemigos ni posición, así que al volver se repite la oleada en curso;
-- ampliar si eso molesta o si alguien lo usa para no morir, juntar botín o cambiar cartas.
local function saveRun(pending)
  local p = game.player
  local run = {
    wave = game.wave, pending = pending, difficulty = game.difficulty,
    fear = game.fear, elapsed = game.elapsed, victoryDone = game.victoryDone,
    bossReward = game.defeatedBossReward, upgrades = game.playerUpgrades,
    unlocked = p.unlocked, equipped = p.equipped, bossSkills = p.bossSkills,
    abilityUses = p.abilityUses, abilityEvolved = p.abilityEvolved,
    revivesUsed = p.metaRevivesUsed,
  }
  Save.writeRun(run)
  game.savedRun = Save.loadRun() or run     -- copia aparte: lo que pase en la oleada no la toca
end

-- Oleada en la que se retoma la partida guardada
local function savedWave()
  return game.savedRun.wave + (game.savedRun.pending and 1 or 0)
end

local function clearRun()
  game.savedRun = nil
  Save.clearRun()
end

local function startWave(waveNumber)
  if Ambiente.etapa(waveNumber) ~= Ambiente.etapa(game.wave) and game.groundImg then
    game.groundImg:release()                           -- el bosque decayó: se vuelve a hornear el suelo
    game.groundImg = nil
  end
  game.wave = waveNumber
  game.enemiesDefeated = 0
  game.enemiesSpawned = 0
  game.fearShots = {}                                  -- lo que dejó en el aire un jefe muerto no pasa a la otra oleada
  game.waveBannerTimer = 3.6
  local d = curDiff()
  local isBossWave = (game.wave % 5 == 0)
  if isBossWave then
    local bossTier = math.floor(game.wave / 5)
    local bossIndex = ((bossTier - 1) % #VENEZUELAN_BOSSES) + 1
    game.currentBossData = VENEZUELAN_BOSSES[bossIndex]
    local minions = math.max(1, math.ceil(math.min(8, 2 + bossTier) * d.enemyMul))
    game.enemiesTotal = 1 + minions                            -- 1 Jefe + esbirros (según dificultad)
    game.spawnInterval = 1.5 * d.spawnMul
    game.maxEnemies = math.max(4, math.ceil(7 * d.enemyMul))
  else
    game.currentBossData = nil
    -- Más enemigos, más rápido y más a la vez (escalado por dificultad)
    game.enemiesTotal = math.max(4, math.ceil((7 + math.min(30, game.wave) * 3) * d.enemyMul))     -- en el infinito crecen la vida y el daño, no la fila
    game.spawnInterval = math.max(0.4, (2.3 - game.wave * 0.14) * d.spawnMul)
    game.maxEnemies = math.min(22, math.max(4, math.ceil((6 + game.wave) * d.enemyMul)))
  end
  game.spawnTimer = 0.5
  Audio.setScene(isBossWave and "jefe" or "game")
  if isBossWave then Audio.playBoss(game.currentBossData.id) else Audio.playSfx("oleada") end
  saveRun()
end

local VICTORY_PANEL_AT = 9.0            -- segundo en que aparece el resumen (tras el video de ~5s)
local VICTORY_LOCHA_BONUS = 500        -- bono gordo por terminar la campaña

-- Final del juego: se llama al vencer al 6º jefe (oleada 30).
local function triggerVictory()
  game.victoryDone = true
  saveRun(true)                                    -- se puede seguir soñando luego; victoryDone evita repetir el premio
  game.state = "victory"
  game.victory = { t = 0 }
  if game.victoryVideo == nil then                 -- video del final (amanece y despierta)
    local okv, vv = pcall(love.graphics.newVideo, "assets/victoria.ogv", { audio = true })
    game.victoryVideo = (okv and vv) or false
  end
  -- marca los 6 espantos en el bestiario
  if Save.data.bestiary then
    for _, b in ipairs(VENEZUELAN_BOSSES) do if b.id then Save.data.bestiary[b.id] = true end end
  end
  -- recompensas de campaña
  game.newRecord = (Save.recordRun and Save.recordRun(game.wave or 30, game.elapsed or 0)) or false
  game.lochasGanadas = earnLochas() + VICTORY_LOCHA_BONUS
  Save.data.lochas = (Save.data.lochas or 0) + VICTORY_LOCHA_BONUS
  Save.write()
  Audio.setScene("fin")
end

local function triggerWaveUpgrade()
  game.state = "upgrade"
  Audio.setScene("game")
  Audio.playSfx("mejora")
  game.uiCooldown = 0.4                          -- que un toque de combate no elija carta sin querer
  game.upgradeOptions = pick3RandomUpgrades()
  game.rerollsLeft = game.rerollBase or 0        -- Buena estrella: rerolls de esta oleada
  saveRun(true)
end

-- Vuelve a tirar las cartas de mejora (perk Buena estrella).
local function rerollUpgrades()
  if (game.rerollsLeft or 0) <= 0 then return end
  game.rerollsLeft = game.rerollsLeft - 1
  game.uiCooldown = 0.4                          -- hasta que las cartas nuevas estén a la vista
  game.upgradeOptions = pick3RandomUpgrades()
  Audio.playSfx("clic")
end

local function selectUpgrade(index)
  local option = game.upgradeOptions and game.upgradeOptions[index]
  if option then
    Audio.playSfx("clic")
    if option.isBossSkill then
      -- Elegir la habilidad del jefe: aplica su perk pasivo Y desbloquea/equipa su botón activo
      if option.apply then option.apply(game.player, game) end
      local aKey = ABILITY_KEY_BY_BOSS[option.bossId]
      if aKey and game.player.unlocked and not game.player.unlocked[aKey] then
        game.player.unlocked[aKey] = true
        if game.player.equipped and #game.player.equipped < 3 then
          table.insert(game.player.equipped, aKey)
        end
      end
    else
      local nextLvl = (game.playerUpgrades[option.id] or 0) + 1
      game.playerUpgrades[option.id] = nextLvl
      if option.apply then option.apply(game.player, game, nextLvl) end
    end
  end
  -- La habilidad del jefe se ofrece UNA sola vez: elijas lo que elijas, ya no reaparece.
  -- Si no la elegiste, no se desbloquea.
  game.defeatedBossReward = nil
  startWave(game.wave + 1)
  game.state = "playing"
end

-- Carga al niño con la ropa que lleva puesta: quieto, caminar (8) y lanzar (4), de frente y de espaldas, y agachado
local function loadBoy()
  local ropa = Tienda.puesto("ropa")
  local dir = ropa and "assets/player/ropa/" .. ropa .. "/" or "assets/player/boy_"
  local mano = Tienda.puesto("arma") and "_sin_piedra" or ""                  -- con otra arma no se le ve la piedra
  local sp = { walk = {}, backwalk = {}, throw = {}, backthrow = {}, ropa = ropa }
  local ok = pcall(function()
    local function L(name) return love.graphics.newImage(dir .. name .. ".png") end
    sp.front, sp.back, sp.scared = L("front"), L("back"), L("scared")
    for i = 1, 8 do sp.walk[i], sp.backwalk[i] = L("walk" .. i), L("backwalk" .. i) end
    for i = 1, 3 do sp.throw[i], sp.backthrow[i] = L("throw" .. i .. mano), L("backthrow" .. i .. mano) end
    sp.throw[4], sp.backthrow[4] = L("throw4"), L("backthrow4")
  end)
  if ok then game.playerSprites, game.scaredSprite = sp, sp.scared end
end

-- Empieza una partida nueva, o retoma la guardada si se pasa `run`
local function resetGame(run)
  Audio.playSfx("clic")
  local width, height = screenDims()
  local mapScale = 1.7
  game.worldWidth, game.worldHeight = width * mapScale, height * mapScale
  game.player = {
    x = game.worldWidth / 2,
    y = game.worldHeight / 2,
    width = 20,
    height = 35,
    scale = 0.72,
    speed = 160,
    facingX = 0,
    facingY = 1,
    isMoving = false,
    walkTimer = 0,
    projectileCount = 1,
    fireCooldown = 0.38,
    stoneSpeed = 390,
    stoneRadius = 7,
    stonePierce = 1,
    stoneBounce = 0,
    fearResistance = 1.0,
    maxStones = 5,
    stones = 5,
    reloadInterval = 0.85,
    reloadTimer = 0,
    bossSkills = {},
    abilityUses = {},          -- usos por habilidad en esta partida
    abilityEvolved = {},       -- habilidades ya evolucionadas (por partida)
    emptyPouchFlash = 0,
    abilityCD = { 0, 0, 0 },   -- recarga restante de cada slot (0 = lista)
    unlocked = {},             -- todas bloqueadas al empezar; se desbloquean venciendo jefes
    equipped = {},             -- hasta 3 habilidades activas (se equipan al desbloquear)
  }
  game.player.arma = Tienda.puesto("arma")
  loadBoy()
  game.fear = 0
  game.elapsed = 0
  game.stoneCooldown = 0
  game.enemies = {}
  game.stones = {}
  game.fearShots = {}
  game.droppedPebbles = {}
  game.duendeTraps = {}
  game.bossEffects = {}
  game.groundFlames = {}
  game.floatingTexts = {}
  game.screenShake = 0
  game.playerUpgrades = {}
  game.defeatedBossReward = nil
  game.victoryDone = false       -- aún no se ha visto el final (los 6 espantos)
  game.victory = nil
  game.lastBossData = nil
  game.gameOverAt = nil        -- reinicia la entrada "se agacha" del niño del miedo
  game.touches = {}
  game.leftTouch = nil
  game.rightTouch = nil
  game.mouseJoysticks = {}
  game.mouseFiring = false
  game.activeMouseButton = nil
  game.moveInput.x, game.moveInput.y = 0, 0
  game.aimInput.x, game.aimInput.y = 0, 0

  if game.groundImg then game.groundImg:release() end
  game.groundImg = nil                                 -- se vuelve a hornear con el mapa nuevo
  game.groundMarks = {}
  for _ = 1, 420 do
    table.insert(game.groundMarks, {
      x = love.math.random() * game.worldWidth,
      y = love.math.random() * game.worldHeight,
      kind = love.math.random(1, 4),
      shade = love.math.random(),
    })
  end

  -- Decoración estática del mapa (claros, rocas, raíces, hongos, flores)
  game.groundDecor = {}
  local function randPos() return love.math.random() * game.worldWidth, love.math.random() * game.worldHeight end
  for _ = 1, 11 do
    local x, y = randPos()
    table.insert(game.groundDecor, { kind = "clearing", x = x, y = y,
      rx = 55 + love.math.random() * 90, ry = 36 + love.math.random() * 55, sh = love.math.random() })
  end
  for _ = 1, 26 do
    local x, y = randPos()
    table.insert(game.groundDecor, { kind = "rock", x = x, y = y, s = 4 + love.math.random() * 5, sh = love.math.random() })
  end
  local ponds = {}
  local function nearPond(x, y)
    for _, p in ipairs(ponds) do if math.abs(p.x - x) < 60 and math.abs(p.y - y) < 35 then return true end end
    return false
  end
  local function dryPos()
    local x, y = randPos()
    for _ = 1, 8 do if not nearPond(x, y) then break end; x, y = randPos() end
    return x, y
  end
  for i = 1, 18 do
    local x, y = randPos()
    local d = { kind = "root", x = x, y = y, art = ({ "charco_1", "tronco", "hueso_1", "charco_2", "hueso_2", "hojas_1" })[i % 6 + 1] }
    if d.art:find("charco") then table.insert(ponds, d) end
    table.insert(game.groundDecor, d)
  end
  for _ = 1, 24 do
    local x, y = dryPos()
    table.insert(game.groundDecor, { kind = "mushroom", x = x, y = y, h = 5 + love.math.random() * 4, seed = love.math.random() * 20 })
  end
  for _ = 1, 20 do
    local x, y = dryPos()
    table.insert(game.groundDecor, { kind = "flower", x = x, y = y, seed = love.math.random() * 20 })
  end
  -- Ruinas que van apareciendo a medida que el bosque decae
  local ruinas = { "grieta_1", "raiz_1", "craneo_1", "mancha_1", "cruz_1", "grieta_2", "cerca_1", "vela_1", "raiz_2", "lapida_1", "mancha_2", "craneo_2", "cruz_2", "grieta_3" }
  for i = 1, 70 do
    local x, y = dryPos()
    table.insert(game.groundDecor, { kind = "ruina", x = x, y = y, art = ruinas[i % #ruinas + 1], desde = (i - 1) % 5 + 1 })
  end
  -- Bancos de niebla que se arrastran por el bosque (atmósfera tenebrosa)
  game.fogBanks = {}
  for _ = 1, 10 do
    table.insert(game.fogBanks, {
      x = love.math.random() * game.worldWidth,
      y = love.math.random() * game.worldHeight,
      rx = 180 + love.math.random() * 170,
      ry = 72 + love.math.random() * 78,
      drift = (love.math.random() < 0.5 and -1 or 1) * (5 + love.math.random() * 9),
      seed = love.math.random() * 30,
      a = 0.030 + love.math.random() * 0.030,
    })
  end

  game.fireflies = {}
  for _ = 1, 35 do
    table.insert(game.fireflies, {
      x = love.math.random() * game.worldWidth,
      y = love.math.random() * game.worldHeight,
      speed = 1.0 + love.math.random() * 1.8,
      seed = love.math.random() * 50,
      size = 1.2 + love.math.random() * 1.2,
    })
  end

  -- Bosque DENSO: muchos árboles dispersos, más grandes hacia los bordes para
  -- enmarcar el claro central (donde aparece el jugador) y que lea como bosque.
  game.trees = {}
  do
    local cx, cy = game.worldWidth / 2, game.worldHeight / 2
    local target, placed, attempts = 32, 0, 0
    while placed < target and attempts < 500 do
      attempts = attempts + 1
      local x = 36 + love.math.random() * (game.worldWidth - 72)
      local y = 36 + love.math.random() * (game.worldHeight - 72)
      if length(x - cx, y - cy) > 185 then                 -- deja despejado el claro inicial
        local edge = math.min(x, game.worldWidth - x, y, game.worldHeight - y)
        local big = edge < 170
        local sc = big and (1.15 + love.math.random() * 0.55) or (0.72 + love.math.random() * 0.48)
        local ok = not nearPond(x, y)
        for _, tr in ipairs(game.trees) do
          if length(tr.x - x, tr.y - y) < 76 then ok = false; break end
        end
        if ok then
          table.insert(game.trees, {
            x = x, y = y, width = 22 * sc, height = 50 * sc, scale = sc * 0.8,
          })
          placed = placed + 1
        end
      end
    end
  end

  -- Perks de La pulpería (permanentes)
  local shop = Save.data.shop or {}
  game.player.metaRevives = shop.revive or 0        -- Segunda vida: revividas disponibles
  game.player.metaRevivesUsed = 0
  game.rerollBase = shop.reroll or 0                -- Buena estrella: rerolls por oleada
  game.rerollsLeft = 0
  game.state = "playing"
  if run then
    local p = game.player
    game.difficulty = run.difficulty
    game.playerUpgrades = run.upgrades
    for _, u in ipairs(UPGRADE_CATALOG) do
      for lvl = 1, run.upgrades[u.id] or 0 do u.apply(p, game, lvl) end
    end
    p.unlocked, p.equipped, p.bossSkills = run.unlocked, run.equipped, run.bossSkills
    p.abilityUses, p.abilityEvolved = run.abilityUses, run.abilityEvolved
    p.metaRevivesUsed = run.revivesUsed
    game._audioFear = run.fear                           -- que no suene como un golpe
    game.fear, game.elapsed = run.fear, run.elapsed      -- después de las mejoras: algunas bajan el culillo
    game.victoryDone = run.victoryDone
    game.defeatedBossReward = run.bossReward
    if run.pending then
      game.wave, game.waveBannerTimer = run.wave, 0
      triggerWaveUpgrade()
    else
      startWave(run.wave)
    end
  else
    for _ = 1, (shop.ventaja or 0) do grantRandomUpgrade() end   -- Ventaja de arranque
    startWave(1)
  end
  game.tutorial = (not Save.data.tutorialSeen) and { step = 1, t = 0 } or nil   -- tutorial la 1ª vez
end

-- Proyectil de jefe. extra = campos propios de su manera de volar (ver patrones.lua)
local function addBossShot(x, y, ang, speed, shotType, extra)
  local s = {
    x = x, y = y,
    vx = math.cos(ang) * speed,
    vy = math.sin(ang) * speed,
    radius = 12,
    shotType = shotType,
    animTime = 0,
    ang = ang,
    speed = speed,
  }
  for k, v in pairs(extra or {}) do s[k] = v end
  table.insert(game.fearShots, s)
  if shotType ~= "cabron" then Audio.playSfx("ataque_" .. shotType, 1, x - game.player.x) end   -- el zarpazo ya suena
end

-- Animación de ataque de dur segundos. Cuadros 1-2 = preparación, 3-4 = golpe, 5-6 = recuperación;
-- con from = STRIKE arranca en el golpe, para ataques que ya hicieron efecto.
local STRIKE = 0.34
local function playAtk(enemy, dur, from)
  enemy.atkMax = dur
  enemy.atkAnim = dur * (1 - (from or 0))
end

-- Disparo PROPIO de cada monstruo a distancia (nada de "bola morada" genérica).
-- Cada tipo tiene su proyectil y conducta distinta.
local TIRO_SFX = { beast = "tiro_escupitajo", wraith = "tiro_orbe", eye = "tiro_mirada" }
local function fireMonsterShot(enemy)
  local dx, dy = game.player.x - enemy.x, game.player.y - enemy.y
  local m = length(dx, dy)
  if m == 0 then return end
  if (enemy.atkAnim or 0) <= 0 then playAtk(enemy, 0.5, STRIKE) end
  local ang = math.atan2(dy, dx)
  Audio.playSfx(TIRO_SFX[enemy.shape], 1, -dx)
  if enemy.shape == "beast" then
    -- BESTIA: doble escupitajo tóxico veloz
    for s = -1, 1, 2 do
      local a = ang + s * 0.11
      table.insert(game.fearShots, {
        x = enemy.x, y = enemy.y - 10,
        vx = math.cos(a) * 235, vy = math.sin(a) * 235,
        radius = 9, shotType = "beast_spit", variant = enemy.variant or 1, animTime = 0,
      })
    end
  elseif enemy.shape == "wraith" then
    -- ESPECTRO: orbe anímico lento que PERSIGUE
    table.insert(game.fearShots, {
      x = enemy.x, y = enemy.y - 16,
      vx = math.cos(ang) * 150, vy = math.sin(ang) * 150,
      radius = 11, shotType = "wraith_bolt", animTime = 0,
      ang = ang, speed = 150, homing = 0.55, homeFor = 1.3,
    })
  elseif enemy.shape == "eye" then
    -- OJO: rayo de mirada recto y muy veloz
    table.insert(game.fearShots, {
      x = enemy.x, y = enemy.y - 14,
      vx = math.cos(ang) * 310, vy = math.sin(ang) * 310,
      radius = 8, shotType = "eye_beam", animTime = 0,
    })
  end
end

local function updateKeyboardInput()
  local moveX, moveY = 0, 0
  if love.keyboard.isDown("a", "left") then moveX = moveX - 1 end
  if love.keyboard.isDown("d", "right") then moveX = moveX + 1 end
  if love.keyboard.isDown("w", "up") then moveY = moveY - 1 end
  if love.keyboard.isDown("s", "down") then moveY = moveY + 1 end
  if game.leftTouch then
    moveX, moveY = game.leftTouch.x, game.leftTouch.y
  else
    local mouseJoystick = mouseJoystickFor("left")
    if mouseJoystick then moveX, moveY = mouseJoystick.x, mouseJoystick.y end
  end
  game.moveInput.x, game.moveInput.y = normalized(moveX, moveY)

  local aimX, aimY = 0, 0
  if love.keyboard.isDown("j", "kp4") then aimX = aimX - 1 end
  if love.keyboard.isDown("l", "kp6") then aimX = aimX + 1 end
  if love.keyboard.isDown("i", "kp8") then aimY = aimY - 1 end
  if love.keyboard.isDown("k", "kp2") then aimY = aimY + 1 end
  local mouseAim = mouseJoystickFor("right")
  if game.rightTouch then
    aimX, aimY = game.rightTouch.x, game.rightTouch.y
  elseif mouseAim then
    aimX, aimY = mouseAim.x, mouseAim.y
  elseif game.mouseFiring and love.mouse.isDown(1) then
    local screenX, screenY = toVirtual(love.mouse.getPosition())
    aimX = screenX + (game.cameraX or 0) - game.player.x
    aimY = screenY + (game.cameraY or 0) - game.player.y
  end
  game.aimInput.x, game.aimInput.y = normalized(aimX, aimY)
end

local BEAST_MORPH = 0.42   -- segundos que tarda el niño en volverse bestia

-- Se abalanza hacia donde apunta la flecha de la bestia (si la embestida está lista)
local function startBeastDash()
  local b = game.player.beast
  if not b or b.morph > 0 or b.dashCD > 0 or game.player.beastDash then
    Audio.playSfx("no_listo")
    return
  end
  local time = b.evo and 0.58 or 0.48
  b.dashCD = b.evo and 1.3 or 1.6
  game.player.beastDash = {
    dirX = b.aimX, dirY = b.aimY,
    windup = 0.12,                -- se agazapa antes de saltar
    time = time, total = time,
    speed = b.evo and 640 or 560, -- media: arranca a 1.5x y frena a 0.5x
    dmg = b.evo and 8 or 5,
    radius = b.evo and 54 or 44,
    dust = 0, hit = {},
  }
  Audio.playSfx("embestida")
end

-- Forma de bestia: reloj, puntería y embestida. Devuelve true si controla el movimiento.
local function updateBeast(player, dt)
  local b, bd = player.beast, player.beastDash
  -- La puntería se recuerda un momento: en el teléfono hay que soltar el stick para tocar el botón
  local ax, ay = game.aimInput.x, game.aimInput.y
  b.aimHold = b.aimHold - dt
  if length(ax, ay) > 0.2 then
    b.aimHold = 1.0
  elseif b.aimHold <= 0 then
    ax, ay = player.facingX, player.facingY
  else
    ax, ay = b.aimX, b.aimY
  end
  local m = length(ax, ay)
  if m > 0 then b.aimX, b.aimY = ax / m, ay / m end

  if b.morph > 0 then
    b.morph = b.morph - dt
    player.isMoving = false
    return true
  end
  b.time = b.time - dt
  b.dashCD = math.max(0, b.dashCD - dt)

  if not bd then
    if b.time <= 0 then            -- vuelve a ser niño; aquí empieza a contar la recarga
      player.beast = nil
      Audio.playSfx("transforma", 0.5)
      table.insert(game.bossEffects, { kind = "ability_burst", x = player.x, y = player.y - 14, color = { 1.0, 0.5, 0.3 }, radius = 14, maxRadius = 60, life = 0.4 })
    end
    return false
  end

  if bd.windup > 0 then
    bd.windup = bd.windup - dt
    player.isMoving = false
    return true
  end
  bd.time = bd.time - dt
  if bd.time <= 0 then player.beastDash = nil; return true end
  player.facingX, player.facingY = bd.dirX, bd.dirY
  player.isMoving = true
  player.walkTimer = (player.walkTimer or 0) + dt * 30
  local step = bd.speed * (0.5 + bd.time / bd.total) * dt
  player.x = clamp(player.x + bd.dirX * step, player.width / 2, game.worldWidth - player.width / 2)
  player.y = clamp(player.y + bd.dirY * step, player.height, game.worldHeight)
  bd.dust = bd.dust - dt
  if bd.dust <= 0 then
    bd.dust = 0.07
    table.insert(game.bossEffects, { kind = "dust_burst", x = player.x, y = player.y, life = 0.4 })
  end
  for _, enemy in ipairs(game.enemies) do
    if not bd.hit[enemy] and length(player.x - enemy.x, player.y - enemy.y) < bd.radius + (enemy.width or 20) / 2 then
      bd.hit[enemy] = true
      enemy.hp = (enemy.hp or 1) - bd.dmg
      enemy.hitFlash = 0.3
      enemy.stunTimer = math.max(enemy.stunTimer or 0, enemy.isBoss and 0.3 or 0.8)
      game.screenShake = math.max(game.screenShake or 0, 0.2)
      Audio.playSfx("golpe_bestia", 1, enemy.x - player.x)
      local px, py = enemy.x - player.x, enemy.y - player.y
      local d = length(px, py); d = d > 0 and d or 1
      enemy.x = clamp(enemy.x + (px / d) * 55, 20, game.worldWidth - 20)
      enemy.y = clamp(enemy.y + (py / d) * 55, 40, game.worldHeight - 20)
    end
  end
  return true
end

local function movePlayer(dt)
  local player = game.player
  if player.beast and updateBeast(player, dt) then return end
  local dx, dy = normalized(game.moveInput.x, game.moveInput.y)
  if dx ~= 0 or dy ~= 0 then
    player.facingX, player.facingY = dx, dy
    player.isMoving = true
    player.walkTimer = (player.walkTimer or 0) + dt * 14
  else
    player.isMoving = false
  end
  local speed = (player.speed or 160) * (player.beast and 1.35 or (player.frenado or 0) > 0 and 0.5 or 1)      -- los charcos de la Llorona frenan
  if player.sprintRange and not player.beast then          -- Escape del Asombro
    for _, enemy in ipairs(game.enemies) do
      if length(player.x - enemy.x, player.y - enemy.y) < player.sprintRange then speed = speed * 1.45; break end
    end
  end
  local nextX = clamp(player.x + dx * speed * dt, player.width / 2, game.worldWidth - player.width / 2)
  local nextY = clamp(player.y + dy * speed * dt, player.height, game.worldHeight)

  -- Un árbol en el que ya estás metido (embestida o salto duende) no frena: si no, quedas atrapado
  local x0, y0 = player.x, player.y
  local blocked = false
  for _, tree in ipairs(game.trees) do
    if treeBlocksPlayer(tree, nextX, y0) and not treeBlocksPlayer(tree, x0, y0) then blocked = true; break end
  end
  if not blocked then player.x = nextX end

  blocked = false
  for _, tree in ipairs(game.trees) do
    if treeBlocksPlayer(tree, player.x, nextY) and not treeBlocksPlayer(tree, x0, y0) then blocked = true; break end
  end
  if not blocked then player.y = nextY end
end

local function addFloatingText(text, x, y, col)
  game.floatingTexts = game.floatingTexts or {}
  table.insert(game.floatingTexts, {
    text = text,
    x = x,
    y = y,
    col = col or { 1.0, 0.88, 0.30 },
    life = 1.6,
  })
end

-- Aplica MIEDO al jugador (por disparo o por contacto). Respeta resistencia,
-- el revivir del Cirio de las Ánimas y provoca el Game Over al llegar a 100.
local function damagePlayerFear(amount, source)
  local player = game.player
  if not player or game.state ~= "playing" or (player.respiro or 0) > 0 then return end
  local dmg = math.floor(amount * (player.fearResistance or 1.0) * curDiff().dmgMul * (1 + 0.02 * infinito()))
  game.fear = math.min(100, game.fear + dmg)
  if game.fear >= 100 then
    if (player.metaRevives or 0) > (player.metaRevivesUsed or 0) then
      -- Segunda vida (perk de La pulpería): revive con medio tanque de culillo.
      player.metaRevivesUsed = (player.metaRevivesUsed or 0) + 1
      Audio.playSfx("segunda_vida")
      game.fear = 50
      player.respiro = 1.2                             -- segundos sin recibir daño: un ataque de muchos tiros no gasta dos vidas
      game.screenShake = 0.45
      addFloatingText("¡OTRA VIDA, MI PANA!", player.x, player.y - 50, { 0.55, 0.95, 0.55 })
      table.insert(game.bossEffects, { kind = "player_animas_nova", x = player.x, y = player.y, radius = 30, maxRadius = 300, life = 1.0 })
    else
      -- Registra quién te derrotó: el jefe de la fuente, o un jefe aún vivo en pantalla.
      -- Si no hay jefe involucrado (p. ej. oleada normal), no se nombra ninguno.
      local killer = (source and source.isBoss) and source or nil
      if not killer then
        for _, e in ipairs(game.enemies) do
          if e.isBoss then killer = e; break end
        end
      end
      game.lastBossData = (killer and BOSS_DATA_BY_ID[killer.bossId]) or nil
      game.state = "gameover"
    end
  end
end

-- Dispara el efecto de una habilidad activa (control de masas + daño leve)
local function fireAbility(def)
  local player, g = game.player, game
  local key = def.key
  -- Maestría: cuenta los usos y evoluciona al 5º (si tiene la pasiva del jefe).
  player.abilityUses = player.abilityUses or {}
  player.abilityEvolved = player.abilityEvolved or {}
  player.abilityUses[key] = (player.abilityUses[key] or 0) + 1
  if not player.abilityEvolved[key] and player.abilityUses[key] >= 5
     and player.bossSkills and player.bossSkills["boss_" .. key] then
    player.abilityEvolved[key] = true
    addFloatingText("¡" .. def.name .. " EVOLUCIONÓ!", player.x, player.y - 65, { 1.0, 0.85, 0.30 })
  end
  local evo = player.abilityEvolved[key]

  if key == "silbon" then
    Audio.playSfx("jefe_silbon", 0.8)
    addFloatingText(evo and "¡SILBIDO INFERNAL!" or "¡SILBIDO DEL SILBÓN!", player.x, player.y - 45, def.color)
    local R = evo and 460 or 320
    table.insert(g.bossEffects, { kind = "player_silbon_whistle", x = player.x, y = player.y, radius = 20, maxRadius = R, life = 1.3 })
    if evo then g.fear = math.max(0, g.fear - 12) end
    for _, enemy in ipairs(g.enemies) do
      if length(player.x - enemy.x, player.y - enemy.y) < R then
        enemy.stunTimer = evo and 4.5 or 2.5
        enemy.hp = (enemy.hp or 1) - (evo and 6 or 2)
        enemy.hitFlash = 0.25
      end
    end
  elseif key == "llorona" then
    Audio.playSfx("jefe_llorona", 0.8)
    g.fear = math.max(0, g.fear - (evo and 48 or 30))
    g.screenShake = 0.35
    addFloatingText(evo and "¡LLANTO DESGARRADOR!" or "¡ALARIDO DE LA LLORONA!", player.x, player.y - 45, def.color)
    local R = evo and 360 or 260
    local kb = evo and 230 or 140
    table.insert(g.bossEffects, { kind = "player_llorona_tsunami", x = player.x, y = player.y, radius = 25, maxRadius = R, life = 1.0 })
    for _, enemy in ipairs(g.enemies) do
      local d = length(player.x - enemy.x, player.y - enemy.y)
      if d < R then
        local nx, ny = (enemy.x - player.x) / (d > 0 and d or 1), (enemy.y - player.y) / (d > 0 and d or 1)
        enemy.x = clamp(enemy.x + nx * kb, 20, g.worldWidth - 20)
        enemy.y = clamp(enemy.y + ny * kb, 40, g.worldHeight - 20)
        enemy.hp = (enemy.hp or 1) - (evo and 6 or 2)
        enemy.hitFlash = 0.25
      end
    end
  elseif key == "cabron" then
    Audio.playSfx("transforma")
    g.screenShake = 0.4
    addFloatingText(evo and "¡BESTIA DESATADA!" or "¡TE VOLVISTE BESTIA!", player.x, player.y - 82, def.color)
    local time = evo and 11 or 8
    player.beast = { morph = BEAST_MORPH, time = time, total = time, dashCD = 0, aimHold = 0, aimX = 0, aimY = 1, evo = evo }
    table.insert(g.bossEffects, { kind = "ability_burst", color = def.color, x = player.x, y = player.y, radius = 8, maxRadius = 60, life = 0.35 })
  elseif key == "duendes" then
    Audio.playSfx("duende_salto")
    g.fear = math.max(0, g.fear - (evo and 35 or 20))
    addFloatingText(evo and "¡SALTO ENDIABLADO!" or "¡FORTUNA DUENDE!", player.x, player.y - 45, def.color)
    local ax, ay = g.aimInput.x, g.aimInput.y
    if ax * ax + ay * ay < 0.04 then ax, ay = player.facingX or 0, player.facingY or 1 end
    local m = length(ax, ay); if m > 0 then ax, ay = ax / m, ay / m end
    local ox, oy = player.x, player.y
    table.insert(g.bossEffects, { kind = "duende_poof", x = player.x, y = player.y - 14, life = 0.5 })
    player.x = clamp(player.x + ax * (evo and 210 or 130), 30, g.worldWidth - 30)
    player.y = clamp(player.y + ay * (evo and 210 or 130), 50, g.worldHeight - 30)
    table.insert(g.bossEffects, { kind = "duende_poof", x = player.x, y = player.y - 14, life = 0.5 })
    if evo then
      -- deja un estallido que daña a quien queda en el punto de salida
      table.insert(g.bossEffects, { kind = "ability_burst", color = def.color, x = ox, y = oy, radius = 16, maxRadius = 170, life = 0.6 })
      for _, enemy in ipairs(g.enemies) do
        if length(ox - enemy.x, oy - enemy.y) < 170 then
          enemy.hp = (enemy.hp or 1) - 6
          enemy.hitFlash = 0.3
          enemy.stunTimer = math.max(enemy.stunTimer or 0, 1.0)
        end
      end
    end
  elseif key == "animas" then
    Audio.playSfx("jefe_animas", 0.8)
    addFloatingText(evo and "¡CIRIO DEL JUICIO!" or "¡CIRIO DE LAS ÁNIMAS!", player.x, player.y - 45, def.color)
    g.fear = math.max(0, g.fear - (evo and 20 or 8))
    -- Cirio bendito orbitante: gira unos segundos y quema todo lo que toca
    player.candle = {
      time = evo and 9 or 6,
      angle = (player.candle and player.candle.angle) or 0,
      evo = evo,
    }
  elseif key == "brujas" then
    Audio.playSfx("jefe_brujas", 0.8)
    g.screenShake = 0.25
    addFloatingText(evo and "¡AQUELARRE MAYOR!" or "¡ESTRELLAS DEL AQUELARRE!", player.x, player.y - 45, def.color)
    local R = evo and 410 or 300
    table.insert(g.bossEffects, { kind = "ability_burst", color = def.color, x = player.x, y = player.y, radius = 24, maxRadius = R, life = 0.8 })
    for _, enemy in ipairs(g.enemies) do
      if length(player.x - enemy.x, player.y - enemy.y) < R then
        enemy.hp = (enemy.hp or 1) - (evo and 11 or 5)
        enemy.hitFlash = 0.3
        enemy.stunTimer = math.max(enemy.stunTimer or 0, evo and 2.6 or 1.2)
      end
    end
    if evo then
      -- estrellas arcanas extra que salen en todas direcciones
      for si = 1, 6 do
        local a = (si / 6) * math.pi * 2
        table.insert(g.stones, {
          x = player.x, y = player.y,
          vx = math.cos(a) * 360, vy = math.sin(a) * 360,
          radius = 9, pierce = 3, bounce = 2, isArcaneStar = true, hitEnemies = {},
          rotation = love.math.random() * math.pi * 2, spin = 16,
        })
      end
    end
  end
end

-- Detecta un toque/clic sobre un botón de habilidad; dispara si está lista
local function tryActivateAbility(vx, vy)
  if game.state ~= "playing" or not game.player then return false end
  local p = game.player
  local cd, eq = p.abilityCD, p.equipped
  if not cd or not eq then return false end
  if p.beast then
    local bx, by, br = beastDashButtonRect()
    if length(vx - bx, vy - by) <= br + 6 then startBeastDash(); return true end
  end
  for i = 1, #eq do
    local def = ABILITY_BY_KEY[eq[i]]
    if def then
      local bx, by, br = abilityButtonRect(i)
      if length(vx - bx, vy - by) <= br + 4 then
        if (cd[i] or 0) <= 0 then
          fireAbility(def)
          cd[i] = def.cooldown
        else
          Audio.playSfx("no_listo")   -- aún en recarga
        end
        return true
      end
    end
  end
  return false
end

-- IA independiente por tipo de monstruo: cada uno se mueve y ataca a su manera.
local function updateMonster(enemy, dt)
  local player = game.player
  enemy.atkAnim = math.max(0, (enemy.atkAnim or 0) - dt)   -- cuenta atrás de la animación de ataque
  local dx, dy = player.x - enemy.x, player.y - enemy.y
  local dist = length(dx, dy)
  local nx, ny = 0, 0
  if dist > 0 then nx, ny = dx / dist, dy / dist end

  local function face() if dist > 0 then enemy.facingX, enemy.facingY = nx, ny end end
  local function step(mul)
    local sp = (enemy.speed or 55) * (mul or 1)
    enemy.x = clamp(enemy.x + nx * sp * dt, 10, game.worldWidth - 10)
    enemy.y = clamp(enemy.y + ny * sp * dt, 20, game.worldHeight - 20)
    enemy.walkTimer = (enemy.walkTimer or 0) + dt * 11
    face()
  end
  local function contact(dmg, cd)
    enemy.touchCD = math.max(0, (enemy.touchCD or 0) - dt)
    if enemy.touchCD <= 0 then
      local pl, pt, pw, ph = playerBoundsAt(player.x, player.y)
      if overlapsCircleRect(enemy.x, enemy.y - (enemy.height or 24) * 0.4, (enemy.width or 20) * 0.55, pl, pt, pw, ph) then
        damagePlayerFear(dmg or enemy.touchDmg or 8, enemy)
        enemy.touchCD = cd or 1.0
        Ataques.golpe(game.bossEffects, enemy, player, game.elapsed or 0)
        if (enemy.atkAnim or 0) <= 0 then playAtk(enemy, 0.5, STRIKE) end    -- el golpe se ve en el dibujo
        enemy.hitFlash = math.max(enemy.hitFlash or 0, 0.1)
        return true
      end
    end
    return false
  end
  local function dust(art, life)
    table.insert(game.bossEffects, { art = art, x = enemy.x, y = enemy.y, life = life })
  end

  local shape = enemy.shape

  if shape == "larva" then
    -- SANGUIJUELA: se arrastra, EXCAVA bajo tierra (marca en el piso) y EMERGE a morder
    enemy.lstate = enemy.lstate or "crawl"
    if enemy.lstate == "crawl" then
      step(1.0)
      enemy.burrowCD = (enemy.burrowCD or (2.5 + love.math.random() * 2)) - dt
      if enemy.burrowCD <= 0 and dist > 50 and dist < 340 then
        enemy.lstate = "burrow"; enemy.burrowed = true; enemy.stateTimer = 1.3
        dust("at_polvo", 0.4)
        Audio.playSfx("excava", 1, -dx)
      end
      contact()
    elseif enemy.lstate == "burrow" then
      step(1.7)                                   -- túnel veloz hacia el jugador
      enemy.stateTimer = enemy.stateTimer - dt
      if enemy.stateTimer <= 0 or dist < 24 then
        enemy.lstate = "erupt"; enemy.burrowed = false
        enemy.stateTimer = 0.45; enemy.eruptPop = 0; playAtk(enemy, 0.5)
        dust("at_brote", 0.5)
      end
    elseif enemy.lstate == "erupt" then
      enemy.stateTimer = enemy.stateTimer - dt
      enemy.eruptPop = math.min(1, (enemy.eruptPop or 0) + dt * 5)
      enemy.walkTimer = (enemy.walkTimer or 0) + dt * 14
      contact(enemy.touchDmg, 0.6)
      if enemy.stateTimer <= 0 then
        enemy.lstate = "crawl"; enemy.burrowCD = 3 + love.math.random() * 2.5
      end
    end

  elseif shape == "spider" then
    -- ARAÑA: acecha y se ABALANZA de un salto rápido
    enemy.sstate = enemy.sstate or "stalk"
    if enemy.sstate == "stalk" then
      step(1.0)
      enemy.lungeCD = (enemy.lungeCD or (2 + love.math.random() * 1.5)) - dt
      if enemy.lungeCD <= 0 and dist > 36 and dist < 240 then
        enemy.sstate = "crouch"; enemy.stateTimer = 0.32; playAtk(enemy, 0.96)   -- salta en el cuadro 3
      end
      contact()
    elseif enemy.sstate == "crouch" then
      enemy.stateTimer = enemy.stateTimer - dt
      face(); enemy.crouchNx, enemy.crouchNy = nx, ny
      if enemy.stateTimer <= 0 then
        enemy.sstate = "pounce"; enemy.stateTimer = 0.38
        dust("at_polvo", 0.4)
        Audio.playSfx("salto", 1, -dx)
        enemy.pounceVx = (enemy.crouchNx or nx) * 430
        enemy.pounceVy = (enemy.crouchNy or ny) * 430
      end
    elseif enemy.sstate == "pounce" then
      enemy.stateTimer = enemy.stateTimer - dt
      enemy.x = clamp(enemy.x + enemy.pounceVx * dt, 10, game.worldWidth - 10)
      enemy.y = clamp(enemy.y + enemy.pounceVy * dt, 20, game.worldHeight - 20)
      enemy.walkTimer = (enemy.walkTimer or 0) + dt * 20
      if contact(enemy.touchDmg, 0.8) or enemy.stateTimer <= 0 then
        enemy.sstate = "recover"; enemy.stateTimer = 0.5
      end
    else -- recover
      enemy.stateTimer = enemy.stateTimer - dt
      step(0.35)
      if enemy.stateTimer <= 0 then enemy.sstate = "stalk"; enemy.lungeCD = 1.8 + love.math.random() * 1.5 end
    end

  elseif shape == "maw" then
    -- FAUCES: avanza lento e implacable y da una MORDIDA-embestida al acercarse
    enemy.mstate = enemy.mstate or "chase"
    if enemy.mstate == "chase" then
      step(1.0)
      if dist < 62 then
        enemy.lungeCD = (enemy.lungeCD or 0) - dt
        if enemy.lungeCD <= 0 then enemy.mstate = "bite"; enemy.stateTimer = 0.5; playAtk(enemy, 0.5); enemy.biteNx, enemy.biteNy = nx, ny end
      end
      contact()
    else -- bite
      enemy.stateTimer = enemy.stateTimer - dt
      enemy.x = clamp(enemy.x + (enemy.biteNx or nx) * 160 * dt, 10, game.worldWidth - 10)
      enemy.y = clamp(enemy.y + (enemy.biteNy or ny) * 160 * dt, 20, game.worldHeight - 20)
      enemy.walkTimer = (enemy.walkTimer or 0) + dt * 18
      contact(enemy.touchDmg, 0.7)
      if enemy.stateTimer <= 0 then enemy.mstate = "chase"; enemy.lungeCD = 1.6 end
    end

  elseif shape == "golem" then
    -- OSARIO: camina pesado y AZOTA el suelo con onda expansiva
    enemy.gstate = enemy.gstate or "chase"
    if enemy.gstate == "chase" then
      step(1.0)
      if dist < 95 then
        enemy.slamCD = (enemy.slamCD or 0) - dt
        if enemy.slamCD <= 0 then enemy.gstate = "windup"; enemy.stateTimer = 0.65; playAtk(enemy, 1.95); Audio.playSfx("aviso_mole", 1.4, -dx) end   -- alza los puños
      end
      contact()
    elseif enemy.gstate == "windup" then
      enemy.stateTimer = enemy.stateTimer - dt
      enemy.walkTimer = (enemy.walkTimer or 0) + dt * 3
      if enemy.stateTimer <= 0 then
        enemy.gstate = "slam"; enemy.stateTimer = 0.3
        playAtk(enemy, 0.92, STRIKE)                -- y los baja justo con la onda
        game.screenShake = math.max(game.screenShake or 0, 0.32)
        table.insert(game.bossEffects, {
          kind = "golem_slam", x = enemy.x, y = enemy.y, life = 0.5,
        })
        if dist < 80 then damagePlayerFear(enemy.touchDmg or 8, enemy); enemy.touchCD = 1.2 end
      end
    else -- slam recovery
      enemy.stateTimer = enemy.stateTimer - dt
      if enemy.stateTimer <= 0 then enemy.gstate = "chase"; enemy.slamCD = 2.4 end
    end

  elseif enemy.ranged then
    -- BESTIA / ESPECTRO / OJO: mantienen distancia (kiting) y disparan su proyectil propio
    local prefer = (shape == "wraith" and 200) or (shape == "eye" and 230) or 160
    if dist > prefer then step(1.0)
    elseif dist < prefer * 0.68 then step(-0.55)
    else
      face()
      if shape ~= "beast" then enemy.walkTimer = (enemy.walkTimer or 0) + dt * 11 end   -- los que flotan no se congelan
    end
    enemy.shootTimer = (enemy.shootTimer or 2.5) - dt
    if enemy.shootTimer <= 0.17 and (enemy.atkAnim or 0) <= 0 then playAtk(enemy, 0.5) end   -- avisa antes de disparar
    if enemy.shootTimer <= 0 then
      fireMonsterShot(enemy)
      enemy.shootTimer = enemy.shootInterval or 2.5
    end
    contact()

  else
    step(1.0)
    contact()
  end

  -- Ensalmadora: cura a los espantos cercanos cada ~3s (Tajada 4)
  if enemy.heals then
    enemy.healTimer = (enemy.healTimer or 3) - dt
    if enemy.healTimer <= 0 then
      enemy.healTimer = 3
      local healed = false
      for _, oe in ipairs(game.enemies) do
        if oe ~= enemy and not oe.isBoss and (oe.hp or 0) < (oe.maxHp or 1)
           and length(oe.x - enemy.x, oe.y - enemy.y) < 120 then
          oe.hp = math.min(oe.maxHp, oe.hp + 1)
          table.insert(game.bossEffects, { art = "at_cura", x = oe.x, y = oe.y, life = 0.7 })
          healed = true
        end
      end
      if healed then
        playAtk(enemy, 0.7, STRIKE)
        table.insert(game.bossEffects, { kind = "curacion", x = enemy.x, y = enemy.y, radius = 10, maxRadius = 120, life = 0.5 })
      end
    end
  end
end

local function updateVenezuelanBoss(enemy, dt)
  local player = game.player
  local dx, dy = player.x - enemy.x, player.y - enemy.y
  local dist = length(dx, dy)
  local normX, normY = 0, 0
  if dist > 0 then
    normX, normY = dx / dist, dy / dist
    enemy.facingX = normX
    enemy.facingY = normY
  end
  enemy.walkTimer = (enemy.walkTimer or 0) + dt * 10
  enemy.aiTimer = (enemy.aiTimer or 2.8) - dt
  enemy.attackAnim = math.max(0, (enemy.attackAnim or 0) - dt)

  local id = enemy.bossId or "el_silbon"
  -- Avisa antes de atacar: cuadros 1-2 = preparación, y el ataque sale en el 3
  if id ~= "el_cabron" and (enemy.state or "drift") == "drift" and enemy.aiTimer <= 0.24 and enemy.attackAnim <= 0 then
    enemy.attackSet, enemy.attackAnim, enemy.attackAnimMax = "atk", 0.7, 0.7
  end

  if id == "el_cabron" then
    -- =========================================================================
    -- EL CAMBIAFORMAS: Bestia salvaje. Embiste y clava las garras donde cae;
    -- una de cada dos veces, si estás lejos, da un zarpazo que barre en abanico.
    -- =========================================================================
    enemy.state = enemy.state or "stalk"

    if enemy.state == "stalk" then
      local spd = enemy.speed or 64
      enemy.x = enemy.x + normX * spd * dt
      enemy.y = enemy.y + normY * spd * dt
      if enemy.aiTimer <= 0 then
        enemy.state = "telegraph"
        enemy.stateTimer = 0.55
        enemy.attackSet, enemy.attackAnim, enemy.attackAnimMax = "tel", 0.55, 0.55
        Audio.playSfx("ataque_cabron", 1, -dx)
        game.screenShake = 0.15
      end

    elseif enemy.state == "telegraph" then
      enemy.stateTimer = enemy.stateTimer - dt
      if enemy.stateTimer <= 0 then
        enemy.zarpazo = not enemy.zarpazo and dist > 110
        enemy.state = "charge"
        enemy.stateTimer = 1.15
        if enemy.zarpazo then
          Patrones.ataca(enemy, player, addBossShot)
          table.insert(game.bossEffects, { kind = "claw_slash", sigue = enemy, x = normX * 30, y = -30, life = 0.40 })
          enemy.state = "fatigue"
          enemy.attackSet, enemy.attackAnim, enemy.attackAnimMax = "hit", 0.48, 0.48
        end
        enemy.chargeVx = normX * 240
        enemy.chargeVy = normY * 240
        game.screenShake = 0.28
      end

    elseif enemy.state == "charge" then
      enemy.stateTimer = enemy.stateTimer - dt
      enemy.x = clamp(enemy.x + enemy.chargeVx * dt, 20, game.worldWidth - 20)
      enemy.y = clamp(enemy.y + enemy.chargeVy * dt, 40, game.worldHeight - 20)

      if love.math.random() < 0.45 then
        table.insert(game.bossEffects, {
          kind = "beast_ember",
          x = enemy.x + (love.math.random() - 0.5) * 24,
          y = enemy.y + (love.math.random() - 0.5) * 20,
          life = 0.45,
        })
      end

      if dist < 38 then
        damagePlayerFear(22, enemy)
        player.x = clamp(player.x + normX * 65, 20, game.worldWidth - 20)
        player.y = clamp(player.y + normY * 65, 40, game.worldHeight - 20)
        game.screenShake = 0.40
        table.insert(game.bossEffects, {
          kind = "claw_slash",
          sigue = player,
          x = 0,
          y = -20,
          life = 0.40,
        })
        -- Al impactar suelta garras que se clavan alrededor
        Patrones.ataca(enemy, player, addBossShot)
        enemy.state = "fatigue"
        enemy.stateTimer = 1.3
        enemy.attackSet, enemy.attackAnim, enemy.attackAnimMax = "hit", 0.31, 0.48   -- entra ya en el zarpazo
      elseif enemy.stateTimer <= 0 then
        Patrones.ataca(enemy, player, addBossShot)          -- si falla, igual clava las garras donde cae
        enemy.state = "fatigue"
        enemy.stateTimer = 1.1
      end

    elseif enemy.state == "fatigue" then
      enemy.stateTimer = enemy.stateTimer - dt
      enemy.x = enemy.x + normX * 26 * dt
      enemy.y = enemy.y + normY * 26 * dt
      if enemy.stateTimer <= 0 then
        enemy.state = "stalk"
        enemy.aiTimer = 2.6
      end
    end

  elseif id == "la_llorona" then
    -- =========================================================================
    -- LA LLORONA: No lanza proyectiles normales.
    -- Lanza alaridos desgarradores e intenta agarrar al nino.
    -- =========================================================================
    enemy.state = enemy.state or "drift"

    if enemy.state == "drift" then
      local spd = enemy.speed or 46
      enemy.x = enemy.x + normX * spd * dt
      enemy.y = enemy.y + normY * spd * dt
      if enemy.aiTimer <= 0 then
        enemy.state = "scream"
        enemy.stateTimer = 0.95
        enemy.screamTick = 0
        game.screenShake = 0.22
        table.insert(game.bossEffects, {
          kind = "llorona_scream",
          x = enemy.x,
          y = enemy.y,
          limite = 162,        -- el alarido alcanza 175 desde los pies
          radius = 20,
          maxRadius = 120,
          life = 0.95,
        })
        Patrones.ataca(enemy, player, addBossShot)
      end

    elseif enemy.state == "scream" then
      enemy.stateTimer = enemy.stateTimer - dt
      if dist < 175 then
        player.x = clamp(player.x + normX * 50 * dt, 20, game.worldWidth - 20)
        player.y = clamp(player.y + normY * 50 * dt, 40, game.worldHeight - 20)
        enemy.screamTick = enemy.screamTick - dt            -- por golpes: cuadro a cuadro se redondeaba a 0
        if enemy.screamTick <= 0 then enemy.screamTick = 0.3; damagePlayerFear(4, enemy) end
      end
      if enemy.stateTimer <= 0 then
        enemy.state = "grab_lunge"
        enemy.stateTimer = 1.6
      end

    elseif enemy.state == "grab_lunge" then
      enemy.stateTimer = enemy.stateTimer - dt
      local lungeSpeed = 150
      enemy.x = enemy.x + normX * lungeSpeed * dt
      enemy.y = enemy.y + normY * lungeSpeed * dt

      if dist < 26 then
        damagePlayerFear(18, enemy)
        table.insert(game.bossEffects, { art = "at_agarre", sigue = player, x = 0, y = -20, life = 0.5 })
        player.x = clamp(player.x - normX * 45, 20, game.worldWidth - 20)
        player.y = clamp(player.y - normY * 45, 40, game.worldHeight - 20)
        enemy.state = "drift"
        enemy.aiTimer = 2.9
      elseif enemy.stateTimer <= 0 then
        enemy.state = "drift"
        enemy.aiTimer = 2.7
      end
    end

  elseif id == "el_silbon" then
    -- =========================================================================
    -- EL SILBON: Silbido macabro y lanzamiento de Femur Boomerang
    -- =========================================================================
    local spd = enemy.speed or 52
    enemy.x = enemy.x + normX * spd * dt
    enemy.y = enemy.y + normY * spd * dt

    if enemy.aiTimer <= 0 then
      table.insert(game.bossEffects, {
        kind = "silbon_whistle",
        x = enemy.x,
        y = enemy.y - 35,
        radius = 20,
        maxRadius = 220,
        life = 1.2,
      })
      enemy.aiTimer = Patrones.ataca(enemy, player, addBossShot, game.duendeTraps)
    end

  elseif id == "duendes" then
    -- =========================================================================
    -- LOS DUENDES: trampas de hongos y monedas de oro malditas
    -- =========================================================================
    local spd = enemy.speed or 64
    enemy.x = enemy.x + normX * spd * dt
    enemy.y = enemy.y + normY * spd * dt

    if enemy.aiTimer <= 0 then
      enemy.aiTimer = Patrones.ataca(enemy, player, addBossShot, game.duendeTraps)
    end

  elseif id == "las_animas" then
    -- =========================================================================
    -- LAS ANIMAS: Procesion con cirios
    -- =========================================================================
    local spd = enemy.speed or 42
    enemy.x = enemy.x + normX * spd * dt
    enemy.y = enemy.y + normY * spd * dt

    if enemy.aiTimer <= 0 then
      enemy.aiTimer = Patrones.ataca(enemy, player, addBossShot, game.duendeTraps)
    end

  elseif id == "brujas" then
    -- =========================================================================
    -- LAS BRUJAS: Vuelo en escoba y estrellas magicas
    -- =========================================================================
    local spd = enemy.speed or 68
    local perpX, perpY = -normY, normX
    local wobble = math.sin((game.elapsed or 0) * 4) * 45
    enemy.x = enemy.x + (normX * spd + perpX * wobble) * dt
    enemy.y = enemy.y + (normY * spd + perpY * wobble) * dt

    if enemy.aiTimer <= 0 then
      enemy.aiTimer = Patrones.ataca(enemy, player, addBossShot, game.duendeTraps)
    end
  end
end

-- ====== TUTORIAL contextual (solo la primera partida) ======
local function finishTutorial()
  if not game.tutorial then return end
  game.tutorial = nil
  Save.data.tutorialSeen = true
  Save.write()
end

local function updateTutorial(dt)
  local tut = game.tutorial
  if not tut then return end
  tut.t = (tut.t or 0) + dt
  if tut.step == 1 then                                 -- aprende a moverse
    if length(game.moveInput.x, game.moveInput.y) > 0.25 then
      tut.moveT = (tut.moveT or 0) + dt
      if tut.moveT > 0.6 then tut.step = 2; tut.t = 0 end
    end
  elseif tut.step == 2 then                             -- aprende a lanzar
    if tut.shotFired then tut.step = 3; tut.t = 0 end
  elseif tut.step == 3 then                             -- nota del miedo, luego a jugar
    if tut.t > 3.2 then finishTutorial() end
  end
end

-- Muerte de un enemigo: recompensas, botín, mañas y fin de oleada
local function defeatEnemy(index)
  local defeated = game.enemies[index]
  Audio.playSfx(defeated.isBoss and "jefe_muerte" or "m_" .. defeated.typeKey .. "_muere", 1, defeated.x - game.player.x)
  if defeated.isBoss then
    game.fear = math.max(0, game.fear - 35)
    -- Marca su recompensa: la habilidad se OFRECE en la pantalla de mejora y
    -- solo se desbloquea si el jugador la elige (ver selectUpgrade). No es automática.
    game.defeatedBossReward = defeated.bossId
  end
  -- Tajada 4: desbloquear la ficha del bestiario del jefe (primera vez que lo derrotás)
  if defeated.isBoss and defeated.bossId and Save.data.bestiary
     and not Save.data.bestiary[defeated.bossId] then
    Save.data.bestiary[defeated.bossId] = true
    Save.write()
  end
  -- Soltar piedras en el suelo
  for i = 1, game.player.stoneDrops or (love.math.random() < 0.45 and 1 or 0) do
    table.insert(game.droppedPebbles, {
      x = defeated.x + (i - 1) * 12,
      y = defeated.y,
      life = 20,
    })
  end
  -- Tajada 4: mañas al morir
  if defeated.explodes then
    game.screenShake = math.max(game.screenShake or 0, 0.3)
    table.insert(game.bossEffects, { art = "at_explosion", x = defeated.x, y = defeated.y, life = 0.6 })
    if length(game.player.x - defeated.x, game.player.y - defeated.y) < 95 then
      damagePlayerFear(14)
    end
    for _, oe in ipairs(game.enemies) do
      if oe ~= defeated and length(oe.x - defeated.x, oe.y - defeated.y) < 95 then
        oe.hp = (oe.hp or 1) - 2; oe.hitFlash = 0.25
      end
    end
  end
  -- Tajada 4: los encopetados sueltan botín
  if defeated.elite then
    table.insert(game.droppedPebbles, { x = defeated.x, y = defeated.y, isLoot = true, lochas = 20, life = 18 })
    if love.math.random() < 0.5 then
      table.insert(game.droppedPebbles, { x = defeated.x + 12, y = defeated.y, isGold = true, life = 18 })
    end
  end
  if defeated.splits then
    game.enemiesTotal = game.enemiesTotal + defeated.splits            -- las crías también cuentan para la oleada
    game.enemiesSpawned = game.enemiesSpawned + defeated.splits
    for _ = 1, defeated.splits do
      local ang = love.math.random() * math.pi * 2
      table.insert(game.enemies, {
        isBoss = false,
        x = clamp(defeated.x + math.cos(ang) * 14, 20, game.worldWidth - 20),
        y = clamp(defeated.y + math.sin(ang) * 14, 40, game.worldHeight - 20),
        width = 26 * 0.5, height = 34 * 0.5, scale = 0.5, bodyW = 16, bodyH = 14,
        speed = (defeated.speed or 80) * 1.25,
        hp = 1, maxHp = 1, shape = "larva",
        ranged = false, shootInterval = 0, shootTimer = 999,
        touchDmg = 5, touchCD = 0, hitFlash = 0, walkTimer = 0,
        palette = defeated.palette, typeKey = "cria",
      })
    end
  end
  table.remove(game.enemies, index)
  game.enemiesDefeated = game.enemiesDefeated + 1
  if game.state == "playing" and game.enemiesDefeated >= game.enemiesTotal and #game.enemies == 0 then
    if game.currentBossData and not game.victoryDone
       and math.floor((game.wave or 0) / 5) >= #VENEZUELAN_BOSSES then
      triggerVictory()                 -- venciste a los 6 espantos: ¡el final!
    else
      triggerWaveUpgrade()
    end
  end
end

local function cameraOffset()
  local width, height = screenDims()
  return clamp(game.player.x - width / 2, 0, math.max(0, game.worldWidth - width)),
    clamp(game.player.y - height / 2, 0, math.max(0, game.worldHeight - height))
end

local function updateGame(dt)
  if game.tutorial then updateTutorial(dt) end
  updateKeyboardInput()
  movePlayer(dt)
  game.elapsed = game.elapsed + dt
  game.waveBannerTimer = math.max(0, game.waveBannerTimer - dt)

  game.spawnTimer = game.spawnTimer + dt
  if game.spawnTimer >= game.spawnInterval then
    game.spawnTimer = 0
    if game.enemiesSpawned < game.enemiesTotal and #game.enemies < game.maxEnemies then
      spawnEnemy()
    end
  end

  -- Actualizar enemigos
  for _, enemy in ipairs(game.enemies) do
    if enemy.hitFlash and enemy.hitFlash > 0 then
      enemy.hitFlash = enemy.hitFlash - dt
    end
    -- Si el enemigo esta aturdido por el Silbido del Silbon
    if enemy.stunTimer and enemy.stunTimer > 0 then
      enemy.stunTimer = enemy.stunTimer - dt
      -- No se mueve ni ataca mientras esta aturdido
    else
      -- Farol de Luciernagas: dentro de su luz el tiempo les corre más lento (a los jefes, menos)
      local edt = dt
      if game.player.lightRadius and length(game.player.x - enemy.x, game.player.y - enemy.y) < game.player.lightRadius then
        edt = dt * (enemy.isBoss and 0.85 or 0.65)
      end
      if enemy.isBoss then updateVenezuelanBoss(enemy, edt) else updateMonster(enemy, edt) end
    end
  end

  -- Amuleto de Azabache: guarda el pulso hasta que haya a quién empujar
  local amulet = game.player.amuletInterval
  if amulet then
    local p, fired = game.player, false
    p.amuletTimer = (p.amuletTimer or 0) + dt
    if p.amuletTimer >= amulet then
      for _, enemy in ipairs(game.enemies) do
        local ex, ey = enemy.x - p.x, enemy.y - p.y
        local d = length(ex, ey)
        if d < 110 and d > 0 then
          local push = enemy.isBoss and 30 or 90
          enemy.x = clamp(enemy.x + ex / d * push, 20, game.worldWidth - 20)
          enemy.y = clamp(enemy.y + ey / d * push, 40, game.worldHeight - 20)
          fired = true
        end
      end
    end
    if fired then
      p.amuletTimer = 0
      table.insert(game.bossEffects, { kind = "ability_burst", color = { 0.55, 0.75, 1.0 }, x = p.x, y = p.y - 14, radius = 14, maxRadius = 110, life = 0.6 })
    end
  end

  -- =========================================================================
  -- HABILIDADES: recarga de las activas (botón) + pasivas desbloqueadas
  -- =========================================================================
  local player = game.player

  -- Habilidades activas (Silbón / Llorona / Nova): se disparan con botón, aquí solo bajan la recarga
  if player.abilityCD then
    for i = 1, #player.abilityCD do
      if player.beast and player.equipped[i] == "cabron" then
        player.abilityCD[i] = ABILITY_BY_KEY.cabron.cooldown   -- la recarga empieza al volver a ser niño
      else
        player.abilityCD[i] = math.max(0, (player.abilityCD[i] or 0) - dt)
      end
    end
  end

  -- Cirio de las Ánimas (habilidad activa): orbita unos segundos y quema lo que toca
  if player.candle then
    player.candle.time = player.candle.time - dt
    if player.candle.time <= 0 then
      player.candle = nil
    else
      local evo = player.candle.evo
      local reach = evo and 78 or 65
      local hitR = evo and 36 or 30
      local dps = evo and 7 or 4
      player.candle.angle = (player.candle.angle or 0) + dt * 3.4
      Audio.playSfx("zumbido_cirio")
      local cx = player.x + math.cos(player.candle.angle) * reach
      local cy = player.y + math.sin(player.candle.angle) * reach
      for _, enemy in ipairs(game.enemies) do
        local distC = length(cx - enemy.x, cy - enemy.y)
        if distC < hitR then
          enemy.hp = (enemy.hp or 1) - (dps * dt)
          enemy.hitFlash = 0.12
          local cDx, cDy = (enemy.x - cx) / (distC > 0 and distC or 1), (enemy.y - cy) / (distC > 0 and distC or 1)
          enemy.x = clamp(enemy.x + cDx * 45 * dt, 20, game.worldWidth - 20)
          enemy.y = clamp(enemy.y + cDy * 45 * dt, 40, game.worldHeight - 20)
        end
      end
    end
  end


  -- Actualizar textos flotantes
  for ti = #(game.floatingTexts or {}), 1, -1 do
    local ft = game.floatingTexts[ti]
    ft.life = ft.life - dt
    ft.y = ft.y - 25 * dt
    if ft.life <= 0 then
      table.remove(game.floatingTexts, ti)
    end
  end

  -- Actualizar efectos visuales de jefes y temblor de pantalla
  game.screenShake = math.max(0, (game.screenShake or 0) - dt * 2.5)
  Ataques.envejecer(game.bossEffects, dt, game.player)

  game.player.respiro = math.max(0, (game.player.respiro or 0) - dt)
  game.player.frenado = math.max(0, (game.player.frenado or 0) - dt)

  -- Trampas de duendes (la que sale a tus pies tarda un momento en armarse) y charcos de la Llorona
  for ti = #(game.duendeTraps or {}), 1, -1 do
    local tr = game.duendeTraps[ti]
    tr.life = tr.life - dt
    tr.arma = (tr.arma or 0) - dt
    local dTr = length(game.player.x - tr.x, game.player.y - tr.y)
    if tr.charco and tr.life > 0 then
      if ((game.player.x - tr.x) / 34) ^ 2 + ((game.player.y - tr.y) / 17) ^ 2 < 1 then game.player.frenado = 0.15 end
    elseif not tr.charco and dTr < 22 and tr.arma <= 0 then
      damagePlayerFear(10)
      table.insert(game.bossEffects, { art = "at_trampa_fin", x = tr.x, y = tr.y, life = 0.5 })
      table.remove(game.duendeTraps, ti)
    elseif tr.life <= 0 then
      table.remove(game.duendeTraps, ti)
    end
  end

  -- Recoleccion de piedras sueltas en el suelo (soltadas por monstruos)
  local player = game.player
  for pi = #(game.droppedPebbles or {}), 1, -1 do
    local peb = game.droppedPebbles[pi]
    peb.life = (peb.life or 15) - dt
    local distP = length(player.x - peb.x, player.y - peb.y)
    if distP < 28 then
      Audio.playSfx(peb.isLoot and "moneda" or peb.isGold and "oro" or "recoge")
      if peb.isLoot then
        local n = peb.lochas or 20
        Save.data.lochas = (Save.data.lochas or 0) + n
        Save.write()
        addFloatingText("¡+" .. n .. " lochas!", player.x, player.y - 40, { 1.0, 0.85, 0.30 })
      elseif peb.isGold then
        game.fear = math.max(0, game.fear - 25)
      else
        if (player.stones or 0) < (player.maxStones or 5) then
          player.stones = math.min(player.maxStones or 5, (player.stones or 0) + 1)
        end
      end
      table.remove(game.droppedPebbles, pi)
    elseif peb.life <= 0 then
      table.remove(game.droppedPebbles, pi)
    end
  end

  -- Recarga pasiva continua de piedras en el morral
  if (player.stones or 5) < (player.maxStones or 5) then
    player.reloadTimer = (player.reloadTimer or 0) + dt
    local rInterval = player.reloadInterval or 0.85
    if player.reloadTimer >= rInterval then
      player.stones = math.min(player.maxStones or 5, (player.stones or 0) + 1)
      player.reloadTimer = 0
    end
  else
    player.reloadTimer = 0
  end

  -- Tick continuo del cooldown de disparo (NUNCA SE RESETEA AL SOLTAR EL RATON)
  game.stoneCooldown = math.max(0, (game.stoneCooldown or 0) - dt)
  player.throwTimer = math.max(0, (player.throwTimer or 0) - dt)

  local arma = Armas.datos[player.arma] or {}
  if not player.beast and length(game.aimInput.x, game.aimInput.y) > 0 then   -- la bestia no lanza piedras
    if game.stoneCooldown <= 0 and Armas.lista(game.stones, player.arma) then
      if (player.stones or 0) > 0 then
        if player.arma ~= "yoyo" then player.stones = player.stones - 1 end
        Audio.playSfx(player.arma and "lanza_" .. player.arma or "lanza")
        player.throwTimer = 0.28 -- secuencia de lanzamiento (4 cuadros)
        player.aimFacingX, player.aimFacingY = game.aimInput.x, game.aimInput.y
        local count = (player.projectileCount or 1) + (arma.extra or 0)
        local speed = (player.stoneSpeed or 390) * (arma.vel or 1)
        local baseVx = game.aimInput.x * speed
        local baseVy = game.aimInput.y * speed
        local baseAngle = math.atan2(baseVy, baseVx)
        local spread = arma.spread or 0.22
        local startAngle = baseAngle - (count - 1) * spread / 2

        if game.tutorial then game.tutorial.shotFired = true end
        for i = 1, count do
          local angle = (count == 1) and baseAngle or (startAngle + (i - 1) * spread)
          table.insert(game.stones, {
            x = player.x,
            y = player.y,
            vx = math.cos(angle) * speed,
            vy = math.sin(angle) * speed,
            radius = player.stoneRadius or 7,
            pierce = arma.atraviesa and math.huge or player.stonePierce or 1,
            arma = player.arma, dmg = arma.dmg, rapidez = speed,
            bounce = player.stoneBounce or 0,
            hitEnemies = {},
            rotation = love.math.random() * math.pi * 2,
            spin = (love.math.random() > 0.5 and 1 or -1) * (10 + love.math.random() * 8),
          })
        end


        game.stoneCooldown = (player.fireCooldown or 0.38) * (arma.cad or 1)
      else
        player.emptyPouchFlash = 0.25
        Audio.playSfx("sin_piedras")
        game.stoneCooldown = 0.16
      end
    end
  end

  local playerLeft, playerTop, playerWidth, playerHeight = playerBoundsAt(game.player.x, game.player.y)
  local camX, camY = cameraOffset()
  local verW, verH = screenDims()
  local vuelo = { player = player, vista = { x = camX, y = camY, w = verW, h = verH }, lanza = addBossShot, trampas = game.duendeTraps }
  for index = #game.fearShots, 1, -1 do
    local shot = game.fearShots[index]
    local listo = shot.modo and Patrones.mueve(shot, dt, vuelo)
    if shot.homing and (shot.animTime or 0) < (shot.homeFor or 1.6) then
      -- Perseguidor: gira su velocidad hacia el jugador SOLO al inicio; luego sigue recto y sale
      local hx, hy = game.player.x - shot.x, game.player.y - shot.y
      local hm = length(hx, hy)
      if hm > 0 then
        local sp = length(shot.vx, shot.vy)
        if sp < 1 then sp = shot.speed or 140 end
        shot.vx = shot.vx + (hx / hm * sp - shot.vx) * shot.homing * dt
        shot.vy = shot.vy + (hy / hm * sp - shot.vy) * shot.homing * dt
      end
    end
    shot.x = shot.x + shot.vx * dt
    shot.y = shot.y + shot.vy * dt
    shot.animTime = (shot.animTime or 0) + dt
    local maxLife = shot.dura or shot.homing and 4.0 or 5.5
    if listo then
      table.remove(game.fearShots, index)
    elseif shot.animTime > maxLife then
      -- Caducidad: ningún proyectil se queda flotando para siempre
      table.insert(game.bossEffects, Ataques.impacto(shot))
      table.remove(game.fearShots, index)
    elseif not shot.aire and overlapsCircleRect(shot.x, shot.y, shot.radius, playerLeft, playerTop, playerWidth, playerHeight) then
      damagePlayerFear(20, shot)
      Audio.playSfx("impacto_tiro")
      table.insert(game.bossEffects, Ataques.impacto(shot))
      table.remove(game.fearShots, index)
    elseif not shot.modo and (shot.x < 0 or shot.x > game.worldWidth or shot.y < 0 or shot.y > game.worldHeight) then      -- los que vuelven o esperan pueden asomarse afuera
      table.remove(game.fearShots, index)
    end
  end

  for index = #game.stones, 1, -1 do
    local stone = game.stones[index]
    -- Si es Estrella Arcana de Las Brujas, persigue al monstruo mas cercano
    if stone.isArcaneStar then
      local nearestE
      local minStarDist = 380
      for _, e in ipairs(game.enemies) do
        local d = length(e.x - stone.x, e.y - stone.y)
        if d < minStarDist then
          minStarDist = d
          nearestE = e
        end
      end
      if nearestE then
        local tdx, tdy = (nearestE.x - stone.x) / minStarDist, (nearestE.y - stone.y) / minStarDist
        local curSpeed = length(stone.vx, stone.vy)
        stone.vx = stone.vx + (tdx * curSpeed - stone.vx) * 8 * dt
        stone.vy = stone.vy + (tdy * curSpeed - stone.vy) * 8 * dt
      end
    end

    local gastada = false
    local x0, y0 = stone.x, stone.y
    if stone.arma then
      gastada = Armas.mueve(stone, player, dt, game.worldWidth, game.worldHeight)
    else
      stone.x = stone.x + stone.vx * dt
      stone.y = stone.y + stone.vy * dt
    end
    stone.rotation = (stone.rotation or 0) + (stone.spin or 12) * dt
    local rx, ry = stone.x - x0, stone.y - y0          -- lo recorrido en este cuadro
    local largo = math.max(1e-6, rx * rx + ry * ry)
    for _, enemy in ipairs(game.enemies) do
      local bw, bh = enemy.bodyW or enemy.width, enemy.bodyH or enemy.height
      local left, top = enemy.x - bw / 2, enemy.y - bh
      -- se mira el punto del recorrido más cercano al enemigo: a pocos cuadros por segundo, un tiro rápido lo saltaba
      local k = clamp(((enemy.x - x0) * rx + (enemy.y - bh / 2 - y0) * ry) / largo, 0, 1)
      if not enemy.burrowed and (enemy.hp or 1) > 0 and not stone.hitEnemies[enemy] and overlapsCircleRect(x0 + rx * k, y0 + ry * k, stone.radius, left, top, bw, bh) then
        stone.hitEnemies[enemy] = true
        local dmg = stone.isBeastClaw and 2 or stone.dmg or 1
        enemy.hp = (enemy.hp or 1) - dmg
        enemy.hitFlash = 0.18
        Audio.playSfx(stone.arma and "pega_" .. stone.arma or "pega", 1, enemy.x - player.x)
        if enemy.typeKey then Audio.playSfx("m_" .. enemy.typeKey, 1, enemy.x - player.x) end

        -- Empuje: grande si es Garra del Cambiaformas, según nivel con Peñasco Contundente
        local push = stone.isBeastClaw and 85
          or 25 * ((player.stoneKnockback or 1) - 1) * (enemy.isBoss and 0.3 or 1)
        if push > 0 then
          local ex, ey = stone.vx, stone.vy
          if stone.baila then ex, ey = enemy.x - stone.x, enemy.y - stone.y end      -- el trompo quieto empuja hacia afuera
          if stone.vuelve then ex, ey = enemy.x - player.x, enemy.y - player.y end   -- y el yoyo de vuelta, lejos del niño
          local sMag = length(ex, ey)
          local sNormX = sMag > 0 and (ex / sMag) or 1
          local sNormY = sMag > 0 and (ey / sMag) or 0
          enemy.x = clamp(enemy.x + sNormX * push, 20, game.worldWidth - 20)
          enemy.y = clamp(enemy.y + sNormY * push, 40, game.worldHeight - 20)
        end

        -- Si es Garra de Bestia tiene perforación infinita
        if not stone.isBeastClaw then
          stone.pierce = (stone.pierce or 1) - 1
        end
        if stone.pierce <= 0 then
          if (stone.bounce or 0) > 0 then
            stone.bounce = stone.bounce - 1
            stone.pierce = 1
            -- Rebote hacia otro enemigo si hay
            local nearestEnemy
            local minDist = 99999
            for _, otherE in ipairs(game.enemies) do
              if otherE ~= enemy and not stone.hitEnemies[otherE] then
                local d = length(otherE.x - stone.x, otherE.y - stone.y)
                if d < minDist then minDist = d; nearestEnemy = otherE end
              end
            end
            if nearestEnemy then
              local bdx, bdy = nearestEnemy.x - stone.x, nearestEnemy.y - stone.y
              local bMag = length(bdx, bdy)
              local bSpeed = length(stone.vx, stone.vy)
              stone.vx = (bdx / bMag) * bSpeed
              stone.vy = (bdy / bMag) * bSpeed
            else
              table.remove(game.stones, index)
            end
          else
            table.remove(game.stones, index)
          end
        end
        if not stone.baila then break end                    -- el trompo golpea a todos los que tenga encima
      end
    end
    -- la piedra pudo gastarse (y salir de la lista) en el golpe
    if game.stones[index] == stone and (gastada or stone.x < 0 or stone.x > game.worldWidth or stone.y < 0 or stone.y > game.worldHeight) then
      table.remove(game.stones, index)
    end
  end

  -- Muere todo el que quedó sin vida, sea por piedra, embestida, cirio u otra habilidad
  for index = #game.enemies, 1, -1 do
    if (game.enemies[index].hp or 1) <= 0 then defeatEnemy(index) end
  end
end

-- Helpers pixel-art (marco duro, disco y anillo de bloques). Definidos aquí arriba
-- para que todo el dibujo del mundo y las pantallas que siguen puedan usarlos.
local function pxFrame(x, y, w, h, fill, border, hi)
  x, y, w, h = math.floor(x), math.floor(y), math.floor(w), math.floor(h)
  love.graphics.setColor(border)
  love.graphics.rectangle("fill", x, y, w, h)
  love.graphics.setColor(fill)
  love.graphics.rectangle("fill", x + 2, y + 2, w - 4, h - 4)
  if hi then
    love.graphics.setColor(hi)
    love.graphics.rectangle("fill", x + 2, y + 2, w - 4, 2)
  end
end

local function pxDisc(cx, cy, r, cell, ry)           -- ry: alto distinto (elipse)
  cell = cell or 3; ry = ry or r
  local x0 = math.floor((cx - r) / cell) * cell
  local y0 = math.floor((cy - ry) / cell) * cell
  local ox = cx - cell / 2 - x0
  for yy = y0, cy + ry, cell do                       -- una franja por fila (no un rect por celda)
    local dy = (yy + cell / 2 - cy) * r / ry
    local h2 = r * r - dy * dy
    if h2 >= 0 then
      local h = math.sqrt(h2)
      local a, b = math.ceil((ox - h) / cell), math.floor((ox + h) / cell)
      if b >= a then love.graphics.rectangle("fill", x0 + a * cell, yy, (b - a + 1) * cell, cell) end
    end
  end
end

local function pxRing(cx, cy, r, cell, thick, ry)
  cell = cell or 3; thick = thick or cell + 1; ry = ry or r
  local x0 = math.floor((cx - r) / cell) * cell
  local y0 = math.floor((cy - ry) / cell) * cell
  local ox = cx - cell / 2 - x0
  local function span(yy, a, b)
    if b >= a then love.graphics.rectangle("fill", x0 + a * cell, yy, (b - a + 1) * cell, cell) end
  end
  for yy = y0, cy + ry, cell do
    local dy = (yy + cell / 2 - cy) * r / ry
    local h2 = r * r - dy * dy
    if h2 >= 0 then
      local h = math.sqrt(h2)
      local a, b = math.ceil((ox - h) / cell), math.floor((ox + h) / cell)
      local i2 = (r - thick) * (r - thick) - dy * dy
      if i2 <= 0 then
        span(yy, a, b)
      else
        local i = math.sqrt(i2)
        span(yy, a, math.floor((ox - i) / cell))
        span(yy, math.ceil((ox + i) / cell), b)
      end
    end
  end
end

-- Silueta blanca del sprite al recibir daño. Pintarlo encima con color blanco no se nota:
-- el color multiplica, así que hace falta un shader que ignore los colores del dibujo.
local function drawHitFlash(enemy, img, ...)
  local f = enemy.hitFlash or 0
  if f <= 0 or not game.flashShader then return end
  love.graphics.setShader(game.flashShader)
  love.graphics.setColor(1, 1, 1, math.min(0.85, f * 5))
  love.graphics.draw(img, ...)
  love.graphics.setShader()
end

-- Pinta fn() UNA vez en una imagen (1 px por unidad) para no redibujarla cada cuadro.
-- Se pasa a Image porque Android puede vaciar los Canvas al volver de segundo plano.
-- El resultado lleva alfa premultiplicado: dibujar con setBlendMode("alpha", "premultiplied").
local function bakeImage(w, h, ox, oy, fn)
  local cv = love.graphics.newCanvas(math.ceil(w), math.ceil(h), { dpiscale = 1 })
  love.graphics.push("all")
  love.graphics.setCanvas(cv)
  love.graphics.origin()
  love.graphics.setScissor()
  love.graphics.setBlendMode("alpha")
  love.graphics.clear(0, 0, 0, 0)
  love.graphics.translate(ox, oy)
  fn()
  love.graphics.pop()
  local img = love.graphics.newImage(cv:newImageData())
  img:setFilter("nearest", "nearest")
  cv:release()
  return img
end

-- Tamaño y especie salen de la escala y la posición; la copa va aparte para que se meza.
local TREE_KINDS = { { 1, 2 }, { 3, 4, 5, 3 }, { 6, 7, 8 }, { 9 }, { 11, 10, 11, 11 }, { 12, 13 } }      -- los tres últimos, secos
local function drawTree(tree)
  local etapa = Ambiente.etapa(game.wave)
  if tree.etapa ~= etapa then                          -- cada etapa se secan más árboles; en la última, todos
    local talla = tree.scale < 0.76 and 1 or (tree.scale < 1.02 and 2 or 3)
    local set = TREE_KINDS[math.floor(tree.x * 3 + tree.y * 7) % 10 < etapa * 2 and talla + 3 or talla]
    tree.kind, tree.etapa = set[math.floor(tree.x * 7 + tree.y * 13) % #set + 1], etapa
  end
  local trunk, crown = UI.img["arbol_" .. tree.kind .. "_tronco"], UI.img["arbol_" .. tree.kind .. "_copa"]
  local x, y = math.floor(tree.x - trunk:getWidth() / 2), math.floor(tree.y - trunk:getHeight() + 8)
  love.graphics.setColor(Ambiente.luz(game.wave, true))
  love.graphics.draw(trunk, x, y)
  love.graphics.draw(crown, x + math.floor(math.sin((game.elapsed or 0) * 0.6 + tree.x) * 1.4 + 0.5), y)
end

local function drawStone(stone)
  if stone.arma then return Armas.dibuja(stone, game.player, game.elapsed or 0) end
  local img, angle, sc = UI.img.piedra, math.floor((stone.rotation or 0) / (math.pi / 2)) * math.pi / 2, math.max(2, math.floor(stone.radius / 3.5 + 0.5))
  if stone.isBeastClaw then img, angle, sc = UI.img.garra, math.atan2(stone.vy, stone.vx), 2
  elseif stone.isArcaneStar then img, angle, sc = UI.img["astro_" .. (math.floor((game.elapsed or 0) * 12) % 2 + 1)], 0, 2 end
  love.graphics.setColor(1, 1, 1, 1)
  love.graphics.draw(img, math.floor(stone.x), math.floor(stone.y), angle, sc, sc, math.floor(img:getWidth() / 2), math.floor(img:getHeight() / 2))
end

local drawScaredBoy   -- (definido más abajo) niño del miedo agachado; se usa en la derrota

-- Cuadro de la bestia según lo que hace: transformarse, agazaparse, embestir, galopar o esperar
local function beastFrame(player, mp)
  local b, bd, sp = player.beast, player.beastDash, game.beastSprites
  local t = game.elapsed or 0
  if b.morph > 0 then return sp.morph[clamp(math.floor(mp * #sp.morph) + 1, 1, #sp.morph)] end
  if bd and bd.windup > 0 then return sp.crouch[bd.windup > 0.06 and 1 or 2] end
  if bd then
    local p = 1 - bd.time / bd.total
    return sp.ram[p < 0.18 and 1 or p > 0.85 and 4 or 2 + math.floor(t * 12) % 2]
  end
  if player.isMoving then return sp.run[math.floor((player.walkTimer or 0) * 1.2) % #sp.run + 1] end
  return sp.idle[math.floor(t * 5) % #sp.idle + 1]
end

local function drawBeast(player)
  local b, bd = player.beast, player.beastDash
  local x, y = player.x, player.y
  local morphing = b.morph > 0
  local mp = morphing and clamp(1 - b.morph / BEAST_MORPH, 0, 1) or 1
  local lookX = bd and bd.dirX or (b.aimHold > 0 and b.aimX or player.facingX or 0)
  if math.abs(lookX) > 0.15 then b.flip = lookX < 0 and -1 or 1 end
  local flip = b.flip or 1
  local img = game.beastSprites and beastFrame(player, mp)

  local hop = (bd and bd.windup <= 0) and math.sin((1 - bd.time / bd.total) * math.pi) * 24 or 0   -- salta al embestir

  -- Sombra de contacto (se encoge al despegar)
  love.graphics.setColor(0.02, 0.05, 0.03, 0.5)
  pxDisc(x, y - 1, 44 - hop * 0.6, 3, 9 - hop * 0.12)

  -- Flecha en el suelo: hacia dónde saldrá la embestida
  if not morphing and not bd then
    local ready = b.dashCD <= 0
    love.graphics.setColor(1.0, ready and 0.45 or 0.6, ready and 0.25 or 0.5, ready and 0.85 or 0.25)
    local function dot(along, side)
      love.graphics.rectangle("fill", math.floor(x + b.aimX * along - b.aimY * side) - 3, math.floor(y - 8 + b.aimY * along + b.aimX * side) - 3, 6, 6)
    end
    for d = 76, 100, 12 do dot(d, 0) end
    dot(114, 0); dot(107, 7); dot(107, -7); dot(100, 14); dot(100, -14)
  end

  local function sprite(ox, oy, r, g, bl, a)
    love.graphics.setColor(r, g, bl, a)
    love.graphics.draw(img, math.floor(x + ox), math.floor(y - hop + oy), 0, flip, 1, img:getWidth() / 2, img:getHeight() - 1)
  end

  if img then
    if bd and bd.windup <= 0 then      -- estela
      for i = 3, 1, -1 do sprite(-bd.dirX * i * 20, -bd.dirY * i * 20, 1.0, 0.50, 0.25, 0.50 - i * 0.11) end
    end
    if not morphing then
      -- Aura roja para distinguirte del jefe; parpadea cuando se acaba la forma
      local ending = b.time < 1.8 and math.sin(b.time * 18) > 0
      love.graphics.setBlendMode("add")
      for _, o in ipairs({ { -2, 0 }, { 2, 0 }, { 0, -2 }, { 0, 2 } }) do
        sprite(o[1], o[2], 0.85, ending and 0.85 or 0.28, ending and 0.7 or 0.12, ending and 0.5 or 0.22)
      end
      love.graphics.setBlendMode("alpha")
    end
    sprite(0, 0, 1, 1, 1, 1)
  else
    love.graphics.setColor(0.16, 0.13, 0.11)
    love.graphics.ellipse("fill", x, y - 14, 24, 16)
  end

  -- Ráfaga de transformación: cuadritos rojos que estallan
  if morphing then
    local r = 12 + mp * 46
    love.graphics.setColor(0.9, 0.3, 0.16, 0.9 * (1 - mp))
    for i = 1, 12 do
      local a = (i / 12) * math.pi * 2
      love.graphics.rectangle("fill", math.floor(x + math.cos(a) * r) - 3, math.floor(y - 20 + math.sin(a) * r) - 3, 6, 6)
    end
  end
  love.graphics.setColor(1, 1, 1, 1)
end

local THROW_ORDER = { 2, 3, 3, 4 }   -- la piedra sale al instante: se empieza con el brazo arriba
local function drawPlayer(player)
  local x, y = player.x, player.y
  -- En la DERROTA, el personaje se agacha abrazando las rodillas y tiembla,
  -- aquí mismo en el campo (la cámara le hace zoom en drawWorld).
  if game.state == "gameover" then
    drawScaredBoy(x, y, 0.60)
    return
  end
  if player.beast then
    drawBeast(player)
    return
  end
  local s = player.scale or 0.72
  love.graphics.push()
  love.graphics.translate(x, y)
  love.graphics.scale(s, s)

  -- Animación de caminata (balanceo de piernas y cuerpo)
  local legSwing = 0
  local bodyBob = 0
  if player.isMoving then
    local phase = player.walkTimer or 0
    legSwing = math.sin(phase) * 3.5
    bodyBob = math.abs(math.sin(phase)) * 1.5
  end

  -- Determinar si está de espaldas: cuando camina hacia arriba o diagonales superiores
  local facingX = player.facingX or 0
  local facingY = player.facingY or 1
  local isFacingUp = facingY < -0.25

  -- 1. Sombra de contacto
  love.graphics.setColor(0.05, 0.13, 0.08, 0.45)
  pxDisc(0, -1, 16, 2, 5)
  love.graphics.setColor(0.04, 0.10, 0.06, 0.30)
  pxDisc(0, -1, 20, 2, 7)

  -- Si hay sprites pixel-art del niño, se animan y se omite el personaje por formas
  if game.playerSprites then
    local sp = game.playerSprites
    local img, flipRef, hondaX, hondaY
    if (player.throwTimer or 0) > 0 then
      local prog = 1 - (player.throwTimer / 0.28)
      local fi = THROW_ORDER[clamp(math.floor(prog * 4) + 1, 1, 4)]
      local ay = player.aimFacingY or 0
      local atras = ay < -0.25 or (isFacingUp and ay < 0.25)
      if player.arma == "resortera" then fi, hondaX, hondaY = 3, atras and 5 or 6, atras and 57 or 44 end      -- estira la goma: un solo gesto
      img = (atras and sp.backthrow or sp.throw)[fi]
      flipRef = (player.aimFacingX ~= 0 and player.aimFacingX) or facingX
    elseif player.isMoving then
      local fi = (math.floor((player.walkTimer or 0) * 0.95) % 8) + 1
      img = (isFacingUp and sp.backwalk or sp.walk)[fi]
      flipRef = facingX
    else
      img = isFacingUp and sp.back or sp.front
      flipRef = facingX
    end
    local iw, ih = img:getWidth(), img:getHeight()
    local spr = 1 / s                                    -- 1 px del dibujo = 1 unidad: pixeles parejos
    local flip = ((flipRef or 0) < -0.15) and -1 or 1
    love.graphics.setColor(1, 1, 1, (player.respiro or 0) * 10 % 2 > 1 and 0.4 or 1)      -- parpadea recién revivido
    love.graphics.draw(img, 0, 0, 0, flip * spr, spr, iw / 2, ih - 2)      -- con sombrero el dibujo es más alto
    if hondaX then love.graphics.draw(UI.img.mano_resortera, 0, 0, 0, flip * spr, spr, -hondaX, hondaY) end
    love.graphics.pop()
    return
  end

  -- 2. Piernas y Botas animadas (zancada alterna)
  local leftLegY = -legSwing
  local rightLegY = legSwing

  -- Bota izquierda
  love.graphics.setColor(0.14, 0.20, 0.30)
  love.graphics.rectangle("fill", -10, -20 + leftLegY * 0.6, 8, 12, 2, 2)
  love.graphics.setColor(0.20, 0.30, 0.44)
  love.graphics.rectangle("fill", -9, -20 + leftLegY * 0.6, 7, 10, 2, 2)
  love.graphics.setColor(0.38, 0.24, 0.16)
  love.graphics.rectangle("fill", -12, -12 + leftLegY, 9, 8, 3, 3)
  love.graphics.setColor(0.78, 0.74, 0.65)
  love.graphics.rectangle("fill", -12, -4 + leftLegY, 9, 4, 1, 1)
  love.graphics.setColor(0.92, 0.88, 0.80)
  love.graphics.line(-10, -9 + leftLegY, -6, -7 + leftLegY)

  -- Bota derecha
  love.graphics.setColor(0.14, 0.20, 0.30)
  love.graphics.rectangle("fill", 2, -20 + rightLegY * 0.6, 8, 12, 2, 2)
  love.graphics.setColor(0.20, 0.30, 0.44)
  love.graphics.rectangle("fill", 2, -20 + rightLegY * 0.6, 7, 10, 2, 2)
  love.graphics.setColor(0.38, 0.24, 0.16)
  love.graphics.rectangle("fill", 3, -12 + rightLegY, 9, 8, 3, 3)
  love.graphics.setColor(0.78, 0.74, 0.65)
  love.graphics.rectangle("fill", 3, -4 + rightLegY, 9, 4, 1, 1)
  love.graphics.setColor(0.92, 0.88, 0.80)
  love.graphics.line(5, -9 + rightLegY, 9, -7 + rightLegY)

  -- Trasladar torso y cabeza según el bamboleo de paso
  love.graphics.push()
  love.graphics.translate(0, -bodyBob)

  if isFacingUp then
    -- ==========================================
    -- VISTA DE ESPALDA (caminando hacia arriba)
    -- ==========================================
    -- Torso trasero chaqueta
    love.graphics.setColor(0.18, 0.40, 0.26)
    love.graphics.rectangle("fill", -11, -37, 22, 17, 5, 5)
    love.graphics.setColor(0.24, 0.50, 0.32)
    love.graphics.rectangle("fill", -9, -37, 18, 16, 4, 4)

    -- Brazos hacia arriba/costados
    love.graphics.setColor(0.18, 0.40, 0.26)
    love.graphics.rectangle("fill", -14, -36, 6, 17, 3, 3)
    love.graphics.rectangle("fill", 8, -36, 6, 17, 3, 3)
    love.graphics.setColor(0.26, 0.54, 0.36)
    love.graphics.rectangle("fill", -13, -35, 5, 14, 2, 2)
    love.graphics.rectangle("fill", 8, -35, 5, 14, 2, 2)

    -- Mochila aventurera grande y detallada en la espalda
    love.graphics.setColor(0.42, 0.22, 0.12)
    love.graphics.rectangle("fill", -11, -38, 22, 20, 5, 5)
    love.graphics.setColor(0.55, 0.30, 0.16)
    love.graphics.rectangle("fill", -9, -36, 18, 16, 4, 4)
    -- Bolsillo trasero de la mochila
    love.graphics.setColor(0.38, 0.20, 0.10)
    love.graphics.rectangle("fill", -7, -29, 14, 8, 3, 3)
    love.graphics.setColor(0.75, 0.72, 0.65)
    love.graphics.line(-7, -25, 7, -25) -- Cremallera bolsillo

    -- Capucha doblada en la espalda
    love.graphics.setColor(0.16, 0.36, 0.24)
    love.graphics.ellipse("fill", 0, -39, 10, 4)

    -- Nuca y cabello abundante desde atrás
    love.graphics.setColor(0.22, 0.14, 0.09)
    love.graphics.circle("fill", 0, -45, 11)
    love.graphics.setColor(0.36, 0.20, 0.13)
    love.graphics.circle("fill", 0, -46, 10.5)
    -- Mechones traseros
    love.graphics.polygon("fill", -10, -45, -5, -40, -1, -45)
    love.graphics.polygon("fill", 0, -45, 5, -40, 10, -45)
    love.graphics.polygon("fill", -8, -52, -2, -56, 3, -52)
    love.graphics.polygon("fill", 2, -52, 7, -56, 11, -49)
    love.graphics.setColor(0.52, 0.32, 0.20)
    love.graphics.ellipse("fill", 0, -50, 7, 3)

  else
    -- =========================================================
    -- VISTA DE FRENTE / 3/4 (abajo, diagonales inferiores o lados)
    -- =========================================================
    -- 1. Cabello trasero (capa detrás de la cabeza)
    love.graphics.setColor(0.24, 0.15, 0.10)
    love.graphics.circle("fill", 0, -45, 11)
    love.graphics.setColor(0.34, 0.20, 0.13)
    love.graphics.circle("fill", 0, -46, 10.5)

    -- Mochila discretamente detrás
    love.graphics.setColor(0.38, 0.20, 0.10)
    love.graphics.rectangle("fill", -11, -37, 22, 16, 4, 4)

    -- 2. Torso frontal y chaqueta
    love.graphics.setColor(0.18, 0.40, 0.26)
    love.graphics.rectangle("fill", -11, -37, 22, 17, 5, 5)
    love.graphics.setColor(0.28, 0.58, 0.38)
    love.graphics.rectangle("fill", -9, -37, 18, 16, 4, 4)

    -- Brazos
    love.graphics.setColor(0.18, 0.40, 0.26)
    love.graphics.rectangle("fill", -14, -36, 6, 17, 3, 3)
    love.graphics.rectangle("fill", 8, -36, 6, 17, 3, 3)
    love.graphics.setColor(0.26, 0.54, 0.36)
    love.graphics.rectangle("fill", -13, -35, 5, 14, 2, 2)
    love.graphics.rectangle("fill", 8, -35, 5, 14, 2, 2)
    -- Puños y Manos
    love.graphics.setColor(0.18, 0.36, 0.24)
    love.graphics.rectangle("fill", -14, -22, 6, 3)
    love.graphics.rectangle("fill", 8, -22, 6, 3)
    love.graphics.setColor(0.88, 0.65, 0.46)
    love.graphics.circle("fill", -11, -18, 3)
    love.graphics.circle("fill", 11, -18, 3)

    -- Tirantes de mochila sobre el pecho
    love.graphics.setColor(0.42, 0.24, 0.12)
    love.graphics.rectangle("fill", -8, -37, 3, 16)
    love.graphics.rectangle("fill", 5, -37, 3, 16)
    love.graphics.setColor(0.70, 0.68, 0.60)
    love.graphics.rectangle("fill", -8.5, -30, 4, 3)
    love.graphics.rectangle("fill", 4.5, -30, 4, 3)

    -- Cremallera y bolsillos
    love.graphics.setColor(0.75, 0.75, 0.72)
    love.graphics.line(0, -36, 0, -22)
    love.graphics.setColor(0.20, 0.44, 0.30)
    love.graphics.rectangle("fill", -7, -27, 5, 4, 1, 1)
    love.graphics.rectangle("fill", 2, -27, 5, 4, 1, 1)

    -- Pañuelo rojo en el cuello
    love.graphics.setColor(0.80, 0.22, 0.20)
    love.graphics.polygon("fill", -6, -37, 6, -37, 0, -33)
    love.graphics.setColor(0.95, 0.35, 0.30)
    love.graphics.circle("fill", 0, -36, 2.5)

    -- 3. Cuello
    love.graphics.setColor(0.78, 0.54, 0.38)
    love.graphics.rectangle("fill", -3, -40, 6, 4)

    -- 4. Rostro (Cara despejada y piel cálida)
    love.graphics.setColor(0.92, 0.68, 0.48)
    love.graphics.circle("fill", 0, -43, 9.8)

    -- Orejas a los costados
    love.graphics.setColor(0.88, 0.62, 0.44)
    love.graphics.circle("fill", -9.5, -43, 2.8)
    love.graphics.circle("fill", 9.5, -43, 2.8)
    love.graphics.setColor(0.75, 0.48, 0.35)
    love.graphics.circle("fill", -9.5, -43, 1.3)
    love.graphics.circle("fill", 9.5, -43, 1.3)

    -- Mejillas sonrosadas
    love.graphics.setColor(0.95, 0.45, 0.45, 0.45)
    love.graphics.ellipse("fill", -5.5, -41, 2.5, 1.5)
    love.graphics.ellipse("fill", 5.5, -41, 2.5, 1.5)

    -- Dirección dinámica de la mirada: hacia donde camina
    local lookX = clamp(facingX * 2.2, -2.4, 2.4)
    local lookY = clamp(facingY * 1.5, -0.6, 1.6)

    -- 5. Ojos grandes y vivos
    -- Esclerótica blanca
    love.graphics.setColor(1, 1, 1, 0.98)
    love.graphics.ellipse("fill", -4 + lookX * 0.4, -43.5 + lookY * 0.3, 3.2, 3.8)
    love.graphics.ellipse("fill", 4 + lookX * 0.4, -43.5 + lookY * 0.3, 3.2, 3.8)
    -- Iris castaño
    love.graphics.setColor(0.36, 0.22, 0.14)
    love.graphics.circle("fill", -4 + lookX, -43.5 + lookY, 2.2)
    love.graphics.circle("fill", 4 + lookX, -43.5 + lookY, 2.2)
    -- Pupila
    love.graphics.setColor(0.08, 0.06, 0.06)
    love.graphics.circle("fill", -4 + lookX, -43.5 + lookY, 1.3)
    love.graphics.circle("fill", 4 + lookX, -43.5 + lookY, 1.3)
    -- Brillo especular blanco
    love.graphics.setColor(1, 1, 1, 0.98)
    love.graphics.circle("fill", -4.8 + lookX, -44.2 + lookY * 0.5, 0.8)
    love.graphics.circle("fill", 3.2 + lookX, -44.2 + lookY * 0.5, 0.8)

    -- Cejas expresivas
    love.graphics.setColor(0.30, 0.18, 0.12)
    love.graphics.setLineWidth(1.2)
    love.graphics.line(-6.5 + lookX * 0.3, -47 + lookY * 0.2, -2 + lookX * 0.3, -47.5 + lookY * 0.2)
    love.graphics.line(2 + lookX * 0.3, -47.5 + lookY * 0.2, 6.5 + lookX * 0.3, -47 + lookY * 0.2)

    -- Nariz y boca
    love.graphics.setColor(0.72, 0.45, 0.32)
    love.graphics.circle("fill", lookX * 0.4, -41 + lookY * 0.3, 1)
    love.graphics.setColor(0.55, 0.24, 0.20)
    love.graphics.arc("line", lookX * 0.4, -38.5 + lookY * 0.3, 2.2, 0.2, math.pi - 0.2)

    -- 6. Flequillo y coronilla superior (SOLO ARRIBA DE LA FRENTE, SIN TAPAR LOS OJOS)
    love.graphics.setColor(0.38, 0.22, 0.14)
    -- Coronilla semicircular superior
    love.graphics.arc("fill", 0, -46, 10.2, math.pi, math.pi * 2)
    love.graphics.circle("fill", 0, -50, 7.5)
    -- Mechones de flequillo peinado hacia los lados arriba de las cejas
    love.graphics.polygon("fill", -9, -47, -4 + lookX * 0.4, -46, -1, -49)
    love.graphics.polygon("fill", -3, -49, 2 + lookX * 0.4, -46, 6, -48)
    love.graphics.polygon("fill", 4, -48, 8 + lookX * 0.4, -46, 10, -47)
    -- Mechones laterales
    love.graphics.polygon("fill", -10, -47, -8, -44, -9, -50)
    love.graphics.polygon("fill", 10, -47, 8, -44, 9, -50)
    -- Highlight coronilla
    love.graphics.setColor(0.55, 0.35, 0.22, 0.8)
    love.graphics.ellipse("fill", -2 + lookX * 0.4, -51, 5.5, 2.2)
  end

  love.graphics.pop() -- fin de bodyBob
  love.graphics.pop() -- fin de drawPlayer
end

-- Cuadro del jefe según lo que está haciendo
local function bossFrame(enemy, spr)
  local t, st = (enemy.walkTimer or 0) / 10, enemy.state   -- este reloj se detiene si lo aturden
  local once = (enemy.attackAnim or 0) > 0 and spr[enemy.attackSet or "atk"]
  if once then
    return once[clamp(math.floor((1 - enemy.attackAnim / enemy.attackAnimMax) * #once) + 1, 1, #once)]
  elseif st == "scream" then return spr.atk[3 + math.floor(t * 10) % 4]      -- sigue gritando
  elseif st == "grab_lunge" then return spr.grab[math.floor(t * 9) % #spr.grab + 1]
  elseif st == "charge" then return spr.run[math.floor(t * 15) % #spr.run + 1]
  elseif st == "fatigue" then return spr.tired[math.floor(t * 6) % #spr.tired + 1]
  end
  return spr.walk[math.floor((enemy.walkTimer or 0) * 0.9) % #spr.walk + 1]
end

local function drawVenezuelanBoss(enemy)
  local x, y = enemy.x, enemy.y
  local spr = game.bossSprites and game.bossSprites[enemy.bossId]
  if spr then                                          -- 1 px del dibujo = 1 unidad, como los monstruos
    local img = bossFrame(enemy, spr)
    local flip = (enemy.facingX or 0) < -0.15 and -1 or 1
    x, y = math.floor(x), math.floor(y)
    love.graphics.setColor(0.02, 0.02, 0.03, 0.55)
    pxDisc(x, y - 1, 38, 3, 11)
    love.graphics.setColor(1, 1, 1, 1)
    love.graphics.draw(img, x, y, 0, flip, 1, img:getWidth() / 2, img:getHeight() - 1)
    drawHitFlash(enemy, img, x, y, 0, flip, 1, img:getWidth() / 2, img:getHeight() - 1)
    if (enemy.maxHp or 0) > 1 then
      local c, top = enemy.color or { 1.0, 0.35, 0.40 }, y - BOSS_DATA_BY_ID[enemy.bossId].tall - 16
      love.graphics.setColor(0.06, 0.08, 0.10, 0.88)
      love.graphics.rectangle("fill", x - 42, top, 84, 10)
      love.graphics.setColor(c[1], c[2], c[3])
      love.graphics.rectangle("fill", x - 40, top + 2, math.floor(80 * clamp(enemy.hp / enemy.maxHp, 0, 1)), 6)
    end
    return
  end
  local s = enemy.scale or 1.75
  local id = enemy.bossId or "el_silbon"
  local t = (game.elapsed or 0) * 5
  local phase = enemy.walkTimer or 0
  local swing = math.sin(phase) * 3.8
  local bob = math.abs(math.sin(phase)) * 1.6

  -- Dirección hacia donde mira el boss
  local mFacingX = enemy.facingX or 0
  local lookDir = mFacingX < -0.15 and -1 or (mFacingX > 0.15 and 1 or 1)

  love.graphics.push()
  love.graphics.translate(x, y)
  love.graphics.scale(s, s)
  love.graphics.push()
  love.graphics.scale(lookDir, 1)

  if id == "el_silbon" then
    -- =========================================================================
    -- 1. EL SILBÓN (El silbador errante de los llanos con su saco de huesos)
    -- =========================================================================
    -- Sombra doble realista sobre el suelo llanero
    love.graphics.setColor(0.015, 0.03, 0.02, 0.65)
    love.graphics.ellipse("fill", 0, 0, 24, 7)
    love.graphics.setColor(0.01, 0.02, 0.01, 0.35)
    love.graphics.ellipse("fill", 0, 0, 32, 10)

    -- Piernas largas y enjutas campesinas (con zancadas y tendones)
    -- Pierna izquierda
    love.graphics.setColor(0.16, 0.18, 0.22)
    love.graphics.polygon("fill", -7, -22, -3, -22, -5 + swing * 0.9, -4, -9 + swing * 0.9, -4)
    -- Pierna derecha
    love.graphics.setColor(0.20, 0.22, 0.26)
    love.graphics.polygon("fill", 3, -22, 7, -22, 9 - swing * 0.9, -4, 5 - swing * 0.9, -4)

    -- Pantorrillas y tobillos con tono tostado de sol llanero
    love.graphics.setColor(0.68, 0.46, 0.32)
    love.graphics.rectangle("fill", -8 + swing * 0.9, -4, 4, 4)
    love.graphics.rectangle("fill", 5 - swing * 0.9, -4, 4, 4)
    -- Pies descalzos polvorientos con dedos marcados
    love.graphics.setColor(0.72, 0.50, 0.36)
    love.graphics.polygon("fill", -9 + swing * 0.9, 0, -3 + swing * 0.9, 0, -4 + swing * 0.9, -3, -8 + swing * 0.9, -3)
    love.graphics.polygon("fill", 4 - swing * 0.9, 0, 10 - swing * 0.9, 0, 9 - swing * 0.9, -3, 5 - swing * 0.9, -3)

    love.graphics.push()
    love.graphics.translate(0, -bob)

    -- Pantalones de campesino arremangados y rotos
    love.graphics.setColor(0.22, 0.24, 0.28)
    love.graphics.rectangle("fill", -9, -24, 8, 16, 2, 2)
    love.graphics.rectangle("fill", 1, -24, 8, 16, 2, 2)
    -- Desgarros y parches en las rodillas
    love.graphics.setColor(0.32, 0.35, 0.40)
    love.graphics.rectangle("fill", -8, -16, 4, 4)
    love.graphics.setColor(0.14, 0.16, 0.18)
    love.graphics.line(-9, -10, -7, -7, -5, -10)
    love.graphics.line(1, -10, 3, -7, 5, -10)

    -- Cinturón / faja campesina rústica
    love.graphics.setColor(0.38, 0.24, 0.14)
    love.graphics.rectangle("fill", -10, -25, 20, 3.5, 1, 1)

    -- Torso alto campesino (camisa andrajosa blanca/crema de llanero)
    love.graphics.setColor(0.82, 0.78, 0.70)
    love.graphics.rectangle("fill", -10, -42, 20, 20, 3, 3)
    -- Pliegues de tela y sombras de costillas insinuadas bajo la camisa
    love.graphics.setColor(0.70, 0.65, 0.56)
    love.graphics.line(-4, -40, -4, -26)
    love.graphics.line(-7, -35, -2, -37)
    love.graphics.line(2, -37, 7, -35)
    love.graphics.line(-7, -31, -2, -33)
    love.graphics.line(2, -33, 7, -31)
    -- Dobladillo desgarrado en picos de la camisa
    love.graphics.setColor(0.76, 0.72, 0.64)
    love.graphics.polygon("fill", -10, -22, -7, -19, -4, -22, -1, -19, 2, -22, 5, -19, 8, -22, 10, -24, -10, -24)

    -- Gran Saco de Huesos Macabro a la espalda (yute/arpillera marrón con cuerda)
    love.graphics.setColor(0.40, 0.25, 0.14)
    love.graphics.ellipse("fill", -15, -34, 15, 20)
    love.graphics.setColor(0.55, 0.36, 0.20)
    love.graphics.ellipse("fill", -14, -35, 12, 17)
    -- Textura de tejido tosco y parches de arpillera en el saco
    love.graphics.setColor(0.32, 0.18, 0.10)
    love.graphics.line(-20, -38, -8, -38)
    love.graphics.line(-22, -32, -6, -32)
    love.graphics.line(-20, -26, -8, -26)
    -- Cuerda de cáñamo con nudo atada en el cuello del saco
    love.graphics.setColor(0.82, 0.76, 0.55)
    love.graphics.rectangle("fill", -18, -46, 10, 3.5, 1, 1)
    love.graphics.line(-18, -44, -22, -39)

    -- Múltiples huesos saliendo por la boca del saco
    love.graphics.setColor(0.96, 0.94, 0.88)
    -- 1. Gran Fémur humano detallado
    love.graphics.setLineWidth(3)
    love.graphics.line(-16, -46, -11, -56)
    love.graphics.setLineWidth(1)
    love.graphics.circle("fill", -13, -56, 3)
    love.graphics.circle("fill", -9, -55, 3)
    -- 2. Costilla curvada
    love.graphics.setColor(0.92, 0.90, 0.84)
    love.graphics.arc("line", -18, -50, 6, 0.4, math.pi * 0.85)
    -- 3. Cráneo humano asomando entre los huesos
    love.graphics.setColor(0.94, 0.92, 0.86)
    love.graphics.circle("fill", -18, -42, 5)
    love.graphics.setColor(0.12, 0.10, 0.10)
    love.graphics.circle("fill", -19, -42, 1.2) -- Ojo cráneo
    love.graphics.circle("fill", -16, -42, 1.2)
    love.graphics.rectangle("fill", -18.5, -39, 3, 1.5)

    -- Brazo derecho huesudo campesino
    love.graphics.setColor(0.68, 0.46, 0.32)
    love.graphics.line(9, -38, 12, -26)
    love.graphics.circle("fill", 12, -26, 2.5) -- Codo

    -- Cuello y rostro cadavérico demacrado
    love.graphics.setColor(0.65, 0.44, 0.30)
    love.graphics.rectangle("fill", -3.5, -46, 7, 6)
    -- Rostro alargado y mandíbula marcada
    love.graphics.polygon("fill", -7, -54, 7, -54, 5, -45, -5, -45)
    love.graphics.circle("fill", 0, -51, 7.5)

    -- Rasgos faciales siniestros
    -- Cuencas de ojos profundas en sombra
    love.graphics.setColor(0.18, 0.10, 0.08)
    love.graphics.ellipse("fill", -3.5, -52, 2.4, 2)
    love.graphics.ellipse("fill", 3.5, -52, 2.4, 2)
    -- Brillo blanco espectral vigilante en la mirada
    love.graphics.setColor(1, 1, 1, 0.95)
    love.graphics.circle("fill", -2.8, -52, 1)
    love.graphics.circle("fill", 4.2, -52, 1)

    -- Pómulos y sombras cadavéricas
    love.graphics.setColor(0.50, 0.32, 0.22)
    love.graphics.line(-5, -48, -2, -47)
    love.graphics.line(5, -48, 2, -47)

    -- Nariz afilada y boca fruncida silbando
    love.graphics.setColor(0.45, 0.26, 0.18)
    love.graphics.polygon("fill", 0, -52, -1.5, -49, 1.5, -49)
    love.graphics.circle("fill", 0, -47, 1.4) -- Boca silbando

    -- Mano izquierda huesuda levantada con dedos a los labios en pose de silbido
    love.graphics.setColor(0.68, 0.46, 0.32)
    love.graphics.line(-7, -38, -3, -47)
    love.graphics.line(-3, -47, 0, -47)
    love.graphics.circle("fill", 0, -47, 2)

    -- Gran Sombrero de Paja de Cogollo Llanero Tejido
    -- Copa del sombrero con hendidura de llanero
    love.graphics.setColor(0.76, 0.62, 0.34)
    love.graphics.polygon("fill", -10, -56, -8, -68, -2, -66, 0, -68, 2, -66, 8, -68, 10, -56)
    love.graphics.setColor(0.88, 0.74, 0.44)
    love.graphics.line(-7, -65, 7, -65)
    love.graphics.line(-8, -61, 8, -61)
    -- Ala ancha curvada tejida de llanero
    love.graphics.setColor(0.78, 0.65, 0.36)
    love.graphics.ellipse("fill", 0, -56, 26, 6)
    love.graphics.setColor(0.88, 0.76, 0.44)
    love.graphics.ellipse("fill", 0, -57, 24, 4.5)
    -- Cinta de cuero marrón oscuro con hebilla plateada
    love.graphics.setColor(0.35, 0.18, 0.10)
    love.graphics.rectangle("fill", -9.5, -58, 19, 3, 1, 1)
    love.graphics.setColor(0.85, 0.85, 0.90)
    love.graphics.rectangle("line", -2, -58.5, 4, 4)

    -- Notas musicales doradas flotantes animadas (Silbido maldito)
    for ni = 1, 3 do
      local noteCycle = (t * 2.5 + ni * 2) % 6
      local noteX = 8 + math.sin(t * 3 + ni * 1.5) * 8
      local noteY = -48 - noteCycle * 7
      local noteAlpha = math.max(0, 1.0 - noteCycle / 5.5)
      love.graphics.setColor(1.0, 0.88, 0.30, 0.9 * noteAlpha)
      love.graphics.circle("fill", noteX, noteY, 2.2)
      love.graphics.setLineWidth(1.2)
      love.graphics.line(noteX + 1.8, noteY, noteX + 1.8, noteY - 6)
      love.graphics.line(noteX + 1.8, noteY - 6, noteX + 5, noteY - 4)
      love.graphics.setLineWidth(1)
    end

    love.graphics.pop() -- fin de bob

  elseif id == "la_llorona" then
    -- =========================================================================
    -- 2. LA LLORONA (El espectro del río y los sauces con velo translúcido)
    -- =========================================================================
    local floatY = math.sin(t * 1.6) * 5 - 8
    -- Ondas concéntricas de agua espectral cian bajo sus pies flotantes
    local ripple = (t * 2) % 3
    love.graphics.setColor(0.25, 0.70, 0.95, 0.35 * (1.0 - ripple / 3))
    love.graphics.ellipse("line", 0, 0, 16 + ripple * 14, 5 + ripple * 4)
    love.graphics.setColor(0.12, 0.35, 0.50, 0.4)
    love.graphics.ellipse("fill", 0, 0, 18, 6)

    love.graphics.push()
    love.graphics.translate(0, floatY)

    -- Gran aura gélida azulada pulsante
    local auraPulse = 1.0 + math.sin(t * 2.8) * 0.12
    love.graphics.setBlendMode("add")
    love.graphics.setColor(0.25, 0.70, 1.0, 0.16 * auraPulse)
    love.graphics.ellipse("fill", 0, -24, 30 * auraPulse, 38 * auraPulse)
    love.graphics.setColor(0.45, 0.85, 1.0, 0.10 * auraPulse)
    love.graphics.ellipse("fill", 0, -24, 42 * auraPulse, 50 * auraPulse)
    love.graphics.setBlendMode("alpha")

    -- Vestido de novia largo con múltiples pliegues de seda ondeando al viento
    -- Capa trasera oscura
    love.graphics.setColor(0.62, 0.76, 0.88, 0.85)
    love.graphics.polygon("fill", -12, -32, 12, -32, 18 + math.sin(t * 2.2) * 4, 4, -18 + math.cos(t * 2.2) * 4, 4)
    -- Capa frontal iluminada por la luna
    love.graphics.setColor(0.88, 0.94, 1.0, 0.92)
    love.graphics.polygon("fill", -10, -32, 10, -32, 14 + math.sin(t * 2) * 3, 2, -14 + math.cos(t * 2) * 3, 2)
    -- Pliegues verticales de seda
    love.graphics.setColor(0.72, 0.85, 0.95, 0.6)
    love.graphics.line(-5, -30, -7 + math.sin(t * 2) * 2, 0)
    love.graphics.line(0, -30, math.sin(t * 2.1) * 2, 2)
    love.graphics.line(5, -30, 7 + math.sin(t * 2) * 2, 0)
    -- Jirones desvanecientes en la base del vestido (niebla en vez de pies)
    love.graphics.setColor(0.55, 0.82, 0.98, 0.45)
    love.graphics.polygon("fill", -16, 2, -11, -3, -7, 3, -2, -2, 3, 3, 8, -2, 13, 3, 17, 2, 14, 6, -14, 6)

    -- Cabello largo negro medianoche cayendo a los lados de los hombros hasta la cintura
    love.graphics.setColor(0.06, 0.08, 0.12)
    love.graphics.polygon("fill", -10, -42, -15, -16 + math.sin(t * 2) * 2, -7, -18)
    love.graphics.polygon("fill", 10, -42, 15, -16 - math.sin(t * 2) * 2, 7, -18)
    love.graphics.circle("fill", 0, -40, 10)

    -- Torso y cuello blanco pálido
    love.graphics.setColor(0.85, 0.92, 0.96)
    love.graphics.rectangle("fill", -3, -44, 6, 6)
    love.graphics.circle("fill", 0, -42, 8.5)

    -- Manos pálidas fantasmales cubriéndose el rostro en llanto desgarrador
    love.graphics.setColor(0.82, 0.90, 0.96)
    love.graphics.circle("fill", -3.5, -38, 3.5)
    love.graphics.circle("fill", 3.5, -38, 3.5)
    love.graphics.setColor(0.70, 0.80, 0.88)
    love.graphics.line(-4, -40, -4, -36)
    love.graphics.line(4, -40, 4, -36)

    -- Gran Velo translúcido de encaje nupcial cayendo desde la cabeza
    love.graphics.setColor(0.88, 0.95, 1.0, 0.65)
    love.graphics.polygon("fill", -8, -48, 8, -48, 16 + math.sin(t * 1.8) * 3, -12, -16 + math.cos(t * 1.8) * 3, -12)
    love.graphics.setColor(1, 1, 1, 0.45)
    love.graphics.ellipse("fill", 0, -48, 10, 4) -- Coronilla del velo

    -- Lágrimas espectrales de agua y luz cian brotando continuamente
    for di = 1, 4 do
      local dropCycle = (t * 4 + di * 2) % 8
      local dropX = (di % 2 == 0) and (3.5 + math.sin(di) * 1.5) or (-3.5 - math.sin(di) * 1.5)
      local dropY = -36 + dropCycle * 4.5
      love.graphics.setColor(0.40, 0.90, 1.0, math.max(0, 0.95 - dropCycle / 7.5))
      love.graphics.circle("fill", dropX, dropY, 1.8)
    end

    love.graphics.pop() -- fin de floatY

  elseif id == "el_cabron" then
    -- =========================================================================
    -- 3. EL CAMBIAFORMAS: Bestia salvaje feroz (SIN MACHETE Y SIN MORRAL)
    -- =========================================================================
    local isCharging = (enemy.state == "charge")
    local isFatigued = (enemy.state == "fatigue")

    -- Sombra pesada en el suelo
    love.graphics.setColor(0.12, 0.02, 0.04, 0.75)
    love.graphics.ellipse("fill", 0, 0, 28, 9)

    -- Aura ardiente de furia si esta embistiendo
    if isCharging then
      local chargePulse = 1.0 + math.sin(t * 8) * 0.18
      love.graphics.setBlendMode("add")
      love.graphics.setColor(1.0, 0.30, 0.10, 0.32)
      love.graphics.ellipse("fill", 0, -26, 38 * chargePulse, 46 * chargePulse)
      love.graphics.setColor(1.0, 0.65, 0.20, 0.20)
      love.graphics.ellipse("fill", 0, -26, 48 * chargePulse, 56 * chargePulse)
      love.graphics.setBlendMode("alpha")
    end

    -- Patas digitigradas musculosas con pezunas hendidas pesadas
    love.graphics.setColor(0.18, 0.10, 0.08)
    love.graphics.polygon("fill", -13, -18, -16 + swing, 0, -9 + swing, 0, -7, -18)
    love.graphics.setColor(0.24, 0.14, 0.10)
    love.graphics.polygon("fill", 7, -18, 9 - swing, 0, 16 - swing, 0, 13, -18)
    -- Pezunas negras pesadas con hendidura
    love.graphics.setColor(0.06, 0.03, 0.03)
    love.graphics.rectangle("fill", -16 + swing, -3.5, 7, 3.5, 1, 1)
    love.graphics.rectangle("fill", 9 - swing, -3.5, 7, 3.5, 1, 1)

    love.graphics.push()
    love.graphics.translate(0, -bob)

    -- Torso bestial hipertrofiado con pelaje espeso oscuro y pecho robusto
    love.graphics.setColor(0.22, 0.12, 0.09)
    love.graphics.rectangle("fill", -16, -42, 32, 28, 8, 8)
    love.graphics.setColor(0.32, 0.18, 0.13)
    love.graphics.rectangle("fill", -13, -39, 26, 23, 6, 6)
    -- Definicion muscular en el pecho
    love.graphics.setColor(0.14, 0.08, 0.06)
    love.graphics.line(0, -39, 0, -18)
    love.graphics.line(-10, -29, 10, -29)
    love.graphics.line(-8, -23, 8, -23)
    -- Mechones de pelaje salvaje en hombros y espalda
    love.graphics.setColor(0.16, 0.09, 0.07)
    love.graphics.polygon("fill", -16, -40, -22, -45, -15, -34)
    love.graphics.polygon("fill", 16, -40, 22, -45, 15, -34)
    love.graphics.polygon("fill", -14, -30, -20, -34, -13, -26)
    love.graphics.polygon("fill", 14, -30, 20, -34, 13, -26)

    -- Brazos musculosos de bestia con garras negras afiladas (SIN ARMA NI BOLSO)
    -- Brazo izquierdo
    love.graphics.setColor(0.24, 0.14, 0.10)
    love.graphics.polygon("fill", -15, -38, -24, -22, -18, -20, -11, -34)
    -- Garras brazo izquierdo
    love.graphics.setColor(0.06, 0.03, 0.03)
    love.graphics.polygon("fill", -24, -22, -28, -17, -22, -19)
    love.graphics.polygon("fill", -21, -20, -25, -15, -19, -18)

    -- Brazo derecho (brazo de zarpazo)
    love.graphics.setColor(0.28, 0.16, 0.12)
    local rArmY = isCharging and (-18 + math.sin(t * 8) * 6) or -22
    love.graphics.polygon("fill", 14, -38, 26, rArmY, 21, rArmY + 4, 11, -34)
    -- Garras negras afiladas con punta carmesi
    love.graphics.setColor(0.06, 0.03, 0.03)
    love.graphics.polygon("fill", 26, rArmY, 32, rArmY - 4, 26, rArmY + 3)
    love.graphics.polygon("fill", 24, rArmY + 3, 30, rArmY, 24, rArmY + 6)
    love.graphics.polygon("fill", 22, rArmY + 6, 27, rArmY + 4, 21, rArmY + 9)
    love.graphics.setColor(1.0, 0.20, 0.15)
    love.graphics.circle("fill", 32, rArmY - 4, 1.4) -- Sangre/furia en la punta de la garra
    love.graphics.circle("fill", 30, rArmY, 1.4)

    -- Efecto visual de zarpazo arqueado al embestir
    if isCharging then
      love.graphics.setColor(1.0, 0.25, 0.15, 0.85)
      love.graphics.setLineWidth(3.5)
      love.graphics.arc("line", 22, rArmY, 16, -0.6, 0.8)
      love.graphics.setLineWidth(1)
    end

    -- Cabeza de bestia cornuda / macho cabrio demoniaco
    love.graphics.setColor(0.20, 0.12, 0.09)
    love.graphics.circle("fill", 0, -48, 12)
    -- Hocico de fiera y barba de chivo
    love.graphics.setColor(0.14, 0.08, 0.06)
    love.graphics.polygon("fill", -7, -44, 7, -44, 3, -32, -3, -32)
    love.graphics.setColor(0.28, 0.16, 0.12)
    love.graphics.polygon("fill", -3, -34, 3, -34, 0, -26) -- Barba

    -- Colmillos de fiera
    love.graphics.setColor(0.96, 0.94, 0.88)
    love.graphics.polygon("fill", -4, -40, -2, -40, -3, -36)
    love.graphics.polygon("fill", 2, -40, 4, -40, 3, -36)

    -- Enormes Cuernos Curvados Retorcidos con anillos
    love.graphics.setColor(0.28, 0.20, 0.16)
    love.graphics.polygon("fill", -8, -54, -24, -72, -15, -75, -3, -55)
    love.graphics.polygon("fill", 8, -54, 24, -72, 15, -75, 3, -55)
    love.graphics.setColor(0.48, 0.36, 0.28)
    love.graphics.line(-7, -56, -10, -60)
    love.graphics.line(-12, -62, -16, -66)
    love.graphics.line(7, -56, 10, -60)
    love.graphics.line(12, -62, 16, -66)

    -- Ojos de fiera incandescentes (amarillo fuego y rojo sangre)
    love.graphics.setColor(1.0, 0.15, 0.10)
    love.graphics.circle("fill", -5, -49, 3.2)
    love.graphics.circle("fill", 5, -49, 3.2)
    love.graphics.setColor(1.0, 0.88, 0.20)
    love.graphics.circle("fill", -5, -49, 1.4)
    love.graphics.circle("fill", 5, -49, 1.4)
    love.graphics.setColor(1, 1, 1)
    love.graphics.circle("fill", -5.5, -50, 0.7)
    love.graphics.circle("fill", 4.5, -50, 0.7)

    -- Brasas ardientes cayendo
    local emberY = -28 + (t * 8 % 16)
    love.graphics.setColor(1.0, 0.40, 0.10, 0.75)
    love.graphics.circle("fill", -12 + math.sin(t * 3) * 4, emberY, 1.5)
    love.graphics.circle("fill", 12 - math.sin(t * 3) * 4, emberY - 4, 1.2)

    love.graphics.pop() -- fin de bob

  elseif id == "duendes" then
    -- =========================================================================
    -- 4. LOS DUENDES (El Rey Duende con oro y hongos mágicos)
    -- =========================================================================
    love.graphics.setColor(0.03, 0.08, 0.04, 0.6)
    love.graphics.ellipse("fill", 0, 0, 20, 6)

    -- Gran Hongo Amanita Muscaria rojo decorativo en el suelo
    love.graphics.setColor(0.92, 0.90, 0.85)
    love.graphics.rectangle("fill", -19, -10, 5, 10, 1, 1) -- Pie hongo
    love.graphics.setColor(0.95, 0.22, 0.18)
    love.graphics.arc("fill", -16.5, -10, 10, math.pi, math.pi * 2) -- Sombrerillo rojo
    love.graphics.setColor(1, 1, 1, 0.95)
    love.graphics.circle("fill", -20, -14, 1.8)
    love.graphics.circle("fill", -14, -15, 2.0)
    love.graphics.circle("fill", -16.5, -17, 1.6)

    local duendeHop = math.abs(math.sin(t * 3.6)) * 4
    love.graphics.push()
    love.graphics.translate(0, -duendeHop)

    -- Piernas verdes con zapatitos campesinos marrones de punta curvada
    love.graphics.setColor(0.35, 0.65, 0.30)
    love.graphics.rectangle("fill", -7, -12, 5, 8)
    love.graphics.rectangle("fill", 2, -12, 5, 8)
    -- Botas con punta rizada hacia arriba
    love.graphics.setColor(0.48, 0.28, 0.16)
    love.graphics.polygon("fill", -10, -5, -2, -5, -1, -2, -11, -2)
    love.graphics.polygon("fill", 1, -5, 9, -5, 10, -2, 0, -2)

    -- Torso verde rechoncho con chaleco de corteza y faja roja
    love.graphics.setColor(0.38, 0.70, 0.32)
    love.graphics.circle("fill", 0, -20, 10.5)
    -- Chaleco marrón con botones dorados
    love.graphics.setColor(0.48, 0.30, 0.18)
    love.graphics.rectangle("fill", -8, -25, 16, 12, 3, 3)
    love.graphics.setColor(0.85, 0.20, 0.20)
    love.graphics.rectangle("fill", -8, -16, 16, 3) -- Faja roja
    love.graphics.setColor(1.0, 0.85, 0.20)
    love.graphics.circle("fill", 0, -21, 1.3)
    love.graphics.circle("fill", 0, -18, 1.3)

    -- Gran Pepita / Esfera de Oro Puro en las manos con destellos en cruz
    love.graphics.setColor(1.0, 0.85, 0.18)
    love.graphics.circle("fill", 0, -19, 6.5)
    love.graphics.setColor(1.0, 0.98, 0.65)
    love.graphics.circle("fill", -2, -21, 2.8)
    -- Destello en cruz de oro
    love.graphics.setColor(1.0, 1.0, 0.90, 0.95)
    love.graphics.line(-4, -19, 4, -19)
    love.graphics.line(0, -23, 0, -15)

    -- Cabeza verde duende con orejas largas puntiagudas
    love.graphics.setColor(0.40, 0.74, 0.34)
    love.graphics.circle("fill", 0, -31, 8.5)
    -- Orejas duende largas con zarcillo dorado
    love.graphics.polygon("fill", -8, -32, -18, -37, -7, -29)
    love.graphics.polygon("fill", 8, -32, 18, -37, 7, -29)
    love.graphics.setColor(1.0, 0.85, 0.20)
    love.graphics.circle("fill", -16, -35, 1.5) -- Pendiente

    -- Ojos negros pícaros, nariz bulbosa y colmillos
    love.graphics.setColor(0.08, 0.12, 0.08)
    love.graphics.circle("fill", -3, -32, 2)
    love.graphics.circle("fill", 3, -32, 2)
    love.graphics.setColor(1, 1, 1)
    love.graphics.circle("fill", -2.5, -32.5, 0.8)
    love.graphics.circle("fill", 3.5, -32.5, 0.8)
    -- Nariz bulbosa
    love.graphics.setColor(0.48, 0.82, 0.40)
    love.graphics.circle("fill", 0, -30, 2.2)
    -- Sonrisa pícara con colmillos
    love.graphics.setColor(0.20, 0.10, 0.10)
    love.graphics.arc("fill", 0, -27.5, 3.5, 0.2, math.pi - 0.2)
    love.graphics.setColor(1, 1, 1)
    love.graphics.polygon("fill", -2, -28, -1, -28, -1.5, -26)
    love.graphics.polygon("fill", 1, -28, 2, -28, 1.5, -26)

    -- Gorro puntiagudo marrón de duende con cascabel dorado en la punta
    love.graphics.setColor(0.55, 0.35, 0.20)
    love.graphics.polygon("fill", -9, -35, 9, -35, 16, -50, 4, -38)
    love.graphics.setColor(1.0, 0.85, 0.20)
    love.graphics.circle("fill", 16, -50, 2.5) -- Cascabel

    -- Polvo de oro y esporas mágicas flotando
    for pi = 1, 3 do
      local pX = math.sin(t * 3 + pi * 2) * 14
      local pY = -25 + math.cos(t * 2.5 + pi * 2) * 12
      love.graphics.setColor(1.0, 0.88, 0.20, 0.8)
      love.graphics.circle("fill", pX, pY, 1.2)
    end

    love.graphics.pop() -- fin de duendeHop

  elseif id == "las_animas" then
    -- =========================================================================
    -- 5. LAS ÁNIMAS (Procesión solemne con cirios encendidos)
    -- =========================================================================
    local animFloat = math.sin(t * 1.8) * 3 - 6
    love.graphics.setColor(0.08, 0.12, 0.16, 0.45)
    love.graphics.ellipse("fill", 0, 0, 24, 7)

    love.graphics.push()
    love.graphics.translate(0, animFloat)

    -- Dos ánimas acompañantes fantasmales detrás en procesión solemne
    -- Ánima izquierda
    love.graphics.setColor(0.85, 0.90, 0.96, 0.35)
    love.graphics.polygon("fill", -24, -34, -14, -34, -12, 0, -26, 0)
    love.graphics.circle("fill", -19, -40, 6)
    love.graphics.setColor(1.0, 0.85, 0.30, 0.5)
    love.graphics.circle("fill", -16, -34, 2) -- Vela menor
    -- Ánima derecha
    love.graphics.setColor(0.85, 0.90, 0.96, 0.35)
    love.graphics.polygon("fill", 14, -34, 24, -34, 26, 0, 12, 0)
    love.graphics.circle("fill", 19, -40, 6)
    love.graphics.setColor(1.0, 0.85, 0.30, 0.5)
    love.graphics.circle("fill", 16, -34, 2)

    -- Gran Ánima Guía: Túnica mortuoria de lino blanco con pliegues profundos
    love.graphics.setColor(0.72, 0.80, 0.88, 0.85)
    love.graphics.polygon("fill", -12, -36, 12, -36, 16, 4, -16, 4)
    love.graphics.setColor(0.88, 0.94, 1.0, 0.95)
    love.graphics.polygon("fill", -10, -36, 10, -36, 13, 2, -13, 2)
    -- Pliegues sombreados
    love.graphics.setColor(0.65, 0.74, 0.82, 0.7)
    love.graphics.line(-5, -34, -6, 2)
    love.graphics.line(5, -34, 6, 2)

    -- Capucha blanca cónica que cubre la cabeza en sombra
    love.graphics.setColor(0.88, 0.94, 1.0)
    love.graphics.circle("fill", 0, -42, 10)
    love.graphics.polygon("fill", -9, -42, 9, -42, 0, -55) -- Pico de la capucha

    -- Rostro en profunda penumbra abisal
    love.graphics.setColor(0.10, 0.14, 0.18, 0.98)
    love.graphics.circle("fill", 0, -40, 7)
    -- Ojos de alma en pena (fuegos fatuos azul cian)
    love.graphics.setColor(0.40, 0.88, 1.0, 0.95)
    love.graphics.circle("fill", -3, -40, 1.6)
    love.graphics.circle("fill", 3, -40, 1.6)
    love.graphics.setColor(1, 1, 1)
    love.graphics.circle("fill", -2.8, -40.5, 0.7)
    love.graphics.circle("fill", 3.2, -40.5, 0.7)

    -- Manos esqueléticas sosteniendo el gran cirio bendito
    love.graphics.setColor(0.88, 0.90, 0.88)
    love.graphics.circle("fill", 4, -32, 2.5)
    love.graphics.circle("fill", 8, -32, 2.5)
    -- Cirio de cera blanca con lágrimas de cera goteando
    love.graphics.setColor(0.94, 0.92, 0.85)
    love.graphics.rectangle("fill", 4.5, -33, 5, 18, 1, 1)
    love.graphics.setColor(0.85, 0.82, 0.75)
    love.graphics.circle("fill", 4.5, -28, 1.2) -- Gota cera
    love.graphics.circle("fill", 9.5, -24, 1.2)

    -- Llama dorada viva titilante del cirio
    local flameFlicker = math.sin(t * 9) * 1.2
    -- Halo cálido envolvente de luz de vela (luminoso/aditivo)
    love.graphics.setBlendMode("add")
    love.graphics.setColor(1.0, 0.80, 0.30, 0.30)
    love.graphics.circle("fill", 7, -38, 20)
    love.graphics.setColor(1.0, 0.88, 0.40, 0.22)
    love.graphics.circle("fill", 7, -38, 12)
    love.graphics.setBlendMode("alpha")
    love.graphics.setColor(1.0, 0.88, 0.30)
    love.graphics.polygon("fill", 4.5, -33, 9.5, -33, 7 + flameFlicker, -44)
    love.graphics.setColor(1.0, 0.98, 0.70)
    love.graphics.circle("fill", 7, -35, 2.5)

    love.graphics.pop() -- fin de animFloat

  elseif id == "brujas" then
    -- =========================================================================
    -- 6. LAS BRUJAS (Hechiceras surcando el cielo nocturno en escoba mágica)
    -- =========================================================================
    local witchFloat = math.sin(t * 2.2) * 5 - 12
    love.graphics.setColor(0.06, 0.03, 0.08, 0.45)
    love.graphics.ellipse("fill", 0, 0, 24, 7)

    love.graphics.push()
    love.graphics.translate(0, witchFloat)

    -- Escoba mágica de palo retorcido con ataduras de soga
    love.graphics.setColor(0.48, 0.30, 0.16)
    love.graphics.setLineWidth(3.5)
    love.graphics.line(-28, -14, 26, -18)
    love.graphics.setLineWidth(1)
    -- Haz de paja y espigas secas en la popa de la escoba
    love.graphics.setColor(0.82, 0.68, 0.30)
    love.graphics.polygon("fill", -24, -18, -36, -24, -38, -8, -24, -10)
    love.graphics.setColor(0.65, 0.50, 0.22)
    love.graphics.line(-26, -16, -34, -20)
    love.graphics.line(-26, -12, -34, -12)

    -- Capa y vestido gótico morado oscuro ondeando al viento
    love.graphics.setColor(0.18, 0.08, 0.26)
    love.graphics.polygon("fill", -8, -34, 8, -34, 14, -14, -18 + math.sin(t * 3) * 4, -14)
    love.graphics.setColor(0.32, 0.14, 0.44)
    love.graphics.polygon("fill", -6, -34, 6, -34, 10, -14, -12, -14)

    -- Cabello cano plateado desmelenado por el viento
    love.graphics.setColor(0.75, 0.75, 0.80)
    love.graphics.polygon("fill", -4, -38, -14, -34 + math.sin(t * 3) * 2, -6, -30)
    love.graphics.circle("fill", 2, -38, 8)

    -- Rostro de bruja anciana con nariz ganchuda y barbilla curva
    love.graphics.setColor(0.76, 0.70, 0.62)
    love.graphics.circle("fill", 3, -38, 7.5)
    love.graphics.polygon("fill", 8, -39, 14, -37, 9, -35) -- Nariz aguileña
    love.graphics.circle("fill", 13.5, -37, 1) -- Verruga
    love.graphics.polygon("fill", 7, -33, 11, -32, 7, -31) -- Barbilla ganchuda
    -- Ojos amarillos brillantes pícaros
    love.graphics.setColor(1.0, 0.88, 0.20)
    love.graphics.circle("fill", 6, -39, 1.8)
    love.graphics.setColor(0.1, 0.1, 0.1)
    love.graphics.circle("fill", 6.5, -39, 0.9)

    -- Sombrero clásico de bruja negro con lazo morado y hebilla dorada
    love.graphics.setColor(0.12, 0.08, 0.16)
    love.graphics.ellipse("fill", 3, -44, 18, 4.5) -- Ala ancha
    love.graphics.polygon("fill", -6, -44, 11, -44, 16, -62, 5, -44) -- Copa picuda torcida
    love.graphics.setColor(0.70, 0.25, 0.90)
    love.graphics.rectangle("fill", -3, -47, 13, 3) -- Cinta morada
    love.graphics.setColor(1.0, 0.85, 0.25)
    love.graphics.rectangle("line", 2, -47.5, 4, 4) -- Hebilla dorada

    -- Orbe de energía arcana mágica en la mano libre (luminoso/aditivo)
    love.graphics.setBlendMode("add")
    love.graphics.setColor(0.70, 0.30, 1.0, 0.40)
    love.graphics.circle("fill", 16, -26, 9)
    love.graphics.setBlendMode("alpha")
    love.graphics.setColor(0.95, 0.60, 1.0, 0.95)
    love.graphics.circle("fill", 16, -26, 3)

    -- Constelaciones de estrellitas mágicas de 4 puntas girando en órbita
    for si = 1, 3 do
      local sAngle = t * 3 + si * 2.1
      local sx = math.cos(sAngle) * 18
      local sy = -28 + math.sin(sAngle) * 12
      love.graphics.setColor(0.92, 0.60, 1.0, 0.85)
      love.graphics.polygon("fill", sx, sy - 4, sx + 1.2, sy - 1, sx + 4, sy, sx + 1.2, sy + 1, sx, sy + 4, sx - 1.2, sy + 1, sx - 4, sy, sx - 1.2, sy - 1)
    end

    love.graphics.pop() -- fin de witchFloat
  end

  -- Flash blanco al recibir daño
  if enemy.hitFlash and enemy.hitFlash > 0 then
    love.graphics.setColor(1, 1, 1, 0.75)
    love.graphics.circle("fill", 0, -26, 26)
  end

  love.graphics.pop() -- fin de scale lookDir

  -- Mini barra de vida sobre la cabeza del Boss
  if enemy.maxHp and enemy.maxHp > 1 then
    local hpPct = clamp(enemy.hp / enemy.maxHp, 0, 1)
    local bCol = enemy.color or { 1.0, 0.35, 0.40 }
    love.graphics.setColor(0.06, 0.08, 0.10, 0.88)
    love.graphics.rectangle("fill", -24, -66, 48, 6)
    love.graphics.setColor(bCol[1], bCol[2], bCol[3])
    love.graphics.rectangle("fill", -23, -65, 46 * hpPct, 4)
  end

  love.graphics.pop() -- fin de translate(x, y)
end

-- Barra de vida compacta sobre TODO enemigo (oculta solo si va bajo tierra)
local function drawMiniHpBar(enemy, top)               -- top: alto del dibujo
  if not enemy.maxHp or enemy.burrowed then return end
  local pct = clamp((enemy.hp or 0) / enemy.maxHp, 0, 1)
  local w = math.min(40, 20 + enemy.maxHp * 1.2)
  local bx = enemy.x - w / 2
  local by = enemy.y - (top and top + 5 or (enemy.height or 24) + 12)
  love.graphics.setColor(0.05, 0.07, 0.09, 0.85)
  love.graphics.rectangle("fill", math.floor(bx), math.floor(by), math.floor(w), 4)
  local r, g, b = 0.95, 0.25, 0.28
  if pct > 0.6 then r, g, b = 0.70, 0.90, 0.40 elseif pct > 0.3 then r, g, b = 0.98, 0.80, 0.30 end
  love.graphics.setColor(r, g, b)
  love.graphics.rectangle("fill", math.floor(bx + 1), math.floor(by + 1), math.floor((w - 2) * pct), 2)
end

-- Monstruos tenebrosos, detallados y ANIMADOS (el que llama ya aplicó translate+scale).
-- w = fase de marcha (avanza al moverse); tt = segundos reales (ciclos de idle).
local function drawCreepyMonster(enemy, t)
  local p = enemy.palette or { aura = {0.3,0.1,0.1}, dark = {0.2,0.08,0.1}, body = {0.4,0.14,0.18}, light = {0.7,0.3,0.3}, eye = {1,0.6,0.2}, glow = {1,0.3,0.1} }
  local function C(c, a) love.graphics.setColor(c[1], c[2], c[3], a or 1) end
  local function L(wd) love.graphics.setLineWidth(wd) end
  local function mix(a, b, f) return { a[1] + (b[1]-a[1])*f, a[2] + (b[2]-a[2])*f, a[3] + (b[3]-a[3])*f } end
  local w = enemy.walkTimer or 0
  local tt = t / 6
  local look = enemy.facingX or 0
  local lx = look < -0.15 and -1 or (look > 0.15 and 1 or 0)
  local dir = (lx ~= 0) and lx or 1
  local breath = math.sin(tt * 2.2)
  local BLK, WHT = { 0, 0, 0 }, { 1, 1, 1 }
  local shade   = mix(p.dark, BLK, 0.4)      -- sombra profunda (volumen)
  local midtone = mix(p.dark, p.body, 0.55)  -- medio tono
  local hi      = mix(p.light, WHT, 0.4)     -- luz alta
  local rim     = mix(p.light, p.glow, 0.45) -- luz de borde cálida
  local throat  = { 0.04, 0.0, 0.0 }
  local bone    = { 0.96, 0.94, 0.87 }

  if enemy.shape == "larva" then
    -- SANGUIJUELA: cuerpo segmentado y húmedo que ondula, boca-ventosa con garganta y dientes
    C(p.glow, 0.07); love.graphics.ellipse("fill", -dir * 9, 0.5, 12, 2.6)          -- charco de baba
    C(rim, 0.16); love.graphics.circle("fill", -dir * 11, 0.5 + math.sin(tt * 3) * 0.5, 1.2)
    for i = 4, 0, -1 do
      local px = dir * (7 - i * 3.4)
      local py = -4.6 + math.sin(w * 2.2 - i * 0.95) * 2.0 - i * 0.15
      local r = 6.4 - i * 0.72
      C(shade);   love.graphics.ellipse("fill", px, py + 1.6, r + 1.1, r * 0.86 + 1.2)   -- vientre en sombra
      C(p.dark);  love.graphics.ellipse("fill", px, py + 0.4, r + 0.3, r * 0.86)
      C(p.body);  love.graphics.ellipse("fill", px, py - 0.3, r, r * 0.8)
      C(midtone, 0.8); love.graphics.ellipse("fill", px, py - r * 0.3, r * 0.78, r * 0.5) -- lomo
      C(shade, 0.55); love.graphics.ellipse("line", px + r * 0.72, py, 1.1, r * 0.72)     -- surco entre anillos
      C(hi, 0.5);  love.graphics.ellipse("fill", px - 1.2, py - r * 0.55, r * 0.5, 1.5)   -- brillo húmedo
    end
    local hx, hy = dir * 8.6, -6 + math.sin(w * 2.2 + 0.6) * 1.7
    C(shade);  love.graphics.circle("fill", hx, hy + 1.4, 5.7)
    C(p.dark); love.graphics.circle("fill", hx, hy + 0.3, 5.3)
    C(p.body); love.graphics.circle("fill", hx, hy - 0.4, 4.9)
    C(hi, 0.45); love.graphics.ellipse("fill", hx - 1.6, hy - 2.6, 2.2, 1.3)
    C(midtone); L(1.6)                                                              -- pinzas mandibulares
    local pinch = math.sin(w * 3) * 1.1
    love.graphics.line(hx + dir * 3, hy - 1, hx + dir * 6.5, hy - 3 - pinch)
    love.graphics.line(hx + dir * 3, hy + 1.5, hx + dir * 6.5, hy + 3.5 + pinch)
    local gape = 1.5 + (math.sin(w * 3) * 0.5 + 0.5) * 1.8
    local mx = hx + dir * 1.3
    C(shade);  love.graphics.circle("fill", mx, hy, gape + 1.6)
    C(throat); love.graphics.circle("fill", mx, hy, gape + 0.9)                     -- garganta negra
    C({ 0.45, 0.08, 0.1 }, 0.7); love.graphics.circle("fill", mx, hy, gape * 0.5)   -- carne interna
    C(bone)                                                                         -- aro de dientes
    for k = 0, 9 do
      local a = k / 10 * math.pi * 2
      local rr = gape + 1.2
      love.graphics.polygon("fill",
        mx + math.cos(a - 0.12) * rr, hy + math.sin(a - 0.12) * rr,
        mx + math.cos(a + 0.12) * rr, hy + math.sin(a + 0.12) * rr,
        mx + math.cos(a) * (rr - 1.3), hy + math.sin(a) * (rr - 1.3))
    end
    C(p.glow, 0.5); love.graphics.circle("fill", hx - dir * 1.9, hy - 3.7, 1.8)
    C(p.eye); love.graphics.circle("fill", hx - dir * 1.9, hy - 3.7, 1.1)
    C(BLK); love.graphics.circle("fill", hx - dir * 1.6, hy - 3.7, 0.55)
    C(WHT, 0.85); love.graphics.circle("fill", hx - dir * 2.3, hy - 4.2, 0.35)
    C(p.dark); L(1)                                                                 -- antena luminiscente
    local aw = math.sin(tt * 9) * 1.7
    love.graphics.line(hx + dir * 2, hy - 3.5, hx + dir * 5.5, hy - 7 + aw)
    C(p.glow, 0.6); love.graphics.circle("fill", hx + dir * 5.5, hy - 7 + aw, 0.9)

  elseif enemy.shape == "spider" then
    -- ARAÑA: 8 patas articuladas y vellosas, abdomen con marca de reloj de arena, 8 ojos
    local bobY = -9 + math.abs(math.sin(w * 2)) * 1.1
    for i = 1, 4 do
      for _, sgn in ipairs({ -1, 1 }) do
        local gait = math.sin(w * 2 + (i % 2) * math.pi + (sgn > 0 and math.pi or 0))
        local spread = 9 + i * 1.7
        local kneeX, kneeY = sgn * (spread * 0.55), bobY - 6 - math.abs(gait) * 1.7
        local footX, footY = sgn * (spread + 2), -1 + gait * 2.7
        C(shade);  L(3); love.graphics.line(sgn * 3, bobY + 1, kneeX, kneeY)        -- fémur
        C(p.dark); L(2); love.graphics.line(kneeX, kneeY, footX, footY)            -- tibia
        C(p.dark); love.graphics.circle("fill", kneeX, kneeY, 1.6)                 -- rodilla
        C(midtone, 0.6); L(1)                                                      -- vello
        for h = 0.35, 0.85, 0.25 do
          local hxp, hyp = kneeX + (footX - kneeX) * h, kneeY + (footY - kneeY) * h
          love.graphics.line(hxp, hyp, hxp + sgn * 1.5, hyp - 1.5)
        end
      end
    end
    L(1)
    C(shade);  love.graphics.ellipse("fill", -dir * 2, bobY + 1.5, 10, 9)          -- abdomen
    C(p.dark); love.graphics.ellipse("fill", -dir * 2, bobY, 9.3, 8.3)
    C(p.body); love.graphics.ellipse("fill", -dir * 2, bobY - 0.6, 8, 6.8)
    C(midtone, 0.7); love.graphics.ellipse("fill", -dir * 2, bobY - 2, 5.5, 4)
    C(hi, 0.3); love.graphics.ellipse("fill", -dir * 2 - 2.5, bobY - 3.5, 3, 1.8)
    C(p.glow, 0.8)                                                                 -- marca de reloj de arena
    love.graphics.polygon("fill", -dir * 2 - 2.4, bobY - 2, -dir * 2 + 2.4, bobY - 2, -dir * 2, bobY)
    love.graphics.polygon("fill", -dir * 2 - 2.4, bobY + 2.6, -dir * 2 + 2.4, bobY + 2.6, -dir * 2, bobY)
    C(shade, 0.6); L(1)                                                            -- vello dorsal
    for k = -2, 2 do love.graphics.line(-dir * 2 + k * 1.6, bobY - 5, -dir * 2 + k * 2.4, bobY - 9) end
    local chx = dir * 5.5                                                          -- cefalotórax
    C(shade);  love.graphics.circle("fill", chx, bobY - 2.5, 5.4)
    C(p.dark); love.graphics.circle("fill", chx, bobY - 3, 4.8)
    C(p.body); love.graphics.circle("fill", chx, bobY - 3.6, 3.6)
    local fang = (math.sin(w * 4) * 0.5 + 0.5) * 1.8
    C(midtone)                                                                     -- quelíceros
    love.graphics.polygon("fill", chx - 2.6, bobY, chx - 0.6, bobY, chx - 2, bobY + 2)
    love.graphics.polygon("fill", chx + 2.6, bobY, chx + 0.6, bobY, chx + 2, bobY + 2)
    C(bone)
    love.graphics.polygon("fill", chx - 2, bobY + 1, chx - 1, bobY + 1, chx - 1.6, bobY + 4 + fang)
    love.graphics.polygon("fill", chx + 2, bobY + 1, chx + 1, bobY + 1, chx + 1.6, bobY + 4 + fang)
    C(p.glow, 0.3 + 0.3 * math.sin(tt * 6)); love.graphics.circle("fill", chx, bobY - 4.3, 4.3)
    C(p.eye)
    for _, o in ipairs({ {-2.2,-6,1.5},{2.2,-6,1.5},{-3.4,-4,0.8},{3.4,-4,0.8},{-1.3,-3.3,0.7},{1.3,-3.3,0.7},{-2.6,-2.3,0.6},{2.6,-2.3,0.6} }) do
      love.graphics.circle("fill", chx + o[1], bobY + o[2], o[3])
    end
    C(WHT, 0.9); love.graphics.circle("fill", chx - 2.6, bobY - 6.4, 0.5); love.graphics.circle("fill", chx + 1.8, bobY - 6.4, 0.5)

  elseif enemy.shape == "wraith" then
    -- ESPECTRO: manto estratificado con dobleces y jirones, rostro craneal, manos óseas
    local fy = -8 + math.sin(tt * 1.8) * 2.2
    love.graphics.push(); love.graphics.translate(0, fy); love.graphics.rotate(math.sin(tt * 1.1) * 0.07)
    C(p.aura, 0.14)
    for k = -1, 1 do love.graphics.circle("fill", k * 6 + math.sin(tt * 2 + k) * 2, -34 - ((tt * 14 + k * 7) % 16), 2.6) end
    C(p.aura, 0.18); love.graphics.ellipse("fill", 0, -16, 16, 21)                 -- halo
    local poly = { 12, -14 }                                                       -- manto exterior ondeante
    local n = 8
    for i = 0, n do
      local fx = 12 - (i / n) * 24
      local tip = (i % 2 == 0) and (3 + math.sin(tt * 4 + i) * 3) or (-5 + math.sin(tt * 5 + i) * 2)
      poly[#poly + 1] = fx; poly[#poly + 1] = tip
    end
    poly[#poly + 1] = -12; poly[#poly + 1] = -14
    C(shade);  love.graphics.polygon("fill", poly)
    C(p.dark); love.graphics.polygon("fill", -9, -15, 0, -31, 9, -15, 7, -5, 3, -11, 0, -4, -3, -11, -7, -5)
    C(midtone, 0.8); love.graphics.polygon("fill", -6, -17, 0, -29, 6, -17, 4, -9, 0, -13, -4, -9)   -- pecho con luz
    C(hi, 0.3);  L(1.3); love.graphics.line(-7, -16, -2.5, -28)
    C(rim, 0.3); L(1);   love.graphics.line(7.5, -15, 3, -27)
    C(shade);  love.graphics.ellipse("fill", lx * 1.5, -24, 8.5, 9.5)              -- capucha
    C(p.dark); love.graphics.ellipse("fill", lx * 1.5, -24.5, 7.5, 8.5)
    C({ 0.02, 0.03, 0.05 }); love.graphics.ellipse("fill", lx * 1.5, -22.5, 6, 7.2)
    C(mix(p.light, p.dark, 0.3), 0.5)                                              -- pómulos del cráneo
    love.graphics.ellipse("fill", -2.6 + lx, -24.5, 2.3, 3); love.graphics.ellipse("fill", 2.6 + lx, -24.5, 2.3, 3)
    love.graphics.polygon("fill", lx - 0.8, -21.5, lx + 0.8, -21.5, lx, -19.5)     -- cavidad nasal
    local flick = 0.55 + 0.45 * math.abs(math.sin(tt * 7))
    C(p.glow, 0.55 * flick); love.graphics.circle("fill", -2.6 + lx, -23, 2.8); love.graphics.circle("fill", 2.6 + lx, -23, 2.8)
    C(p.eye, flick); love.graphics.circle("fill", -2.6 + lx, -23, 1.3); love.graphics.circle("fill", 2.6 + lx, -23, 1.3)
    C(WHT, 0.5 * flick); love.graphics.circle("fill", -2.6 + lx, -23, 0.5); love.graphics.circle("fill", 2.6 + lx, -23, 0.5)
    C(p.light, 0.85); L(1.3)                                                       -- manos óseas con dedos
    local claw = math.sin(tt * 2) * 1.5
    for f = -1, 1 do love.graphics.line(-9 - f * 0.5, -12, -12 - f, -7 + claw + f) end
    for f = -1, 1 do love.graphics.line(9 + f * 0.5, -12, 12 + f, -7 - claw + f) end
    C(midtone); love.graphics.circle("fill", -9, -12.5, 1.6); love.graphics.circle("fill", 9, -12.5, 1.6)
    love.graphics.pop()

  elseif enemy.shape == "eye" then
    -- OJO: esclerótica sombreada, venas ramificadas, iris con estrías, pupila, parpadeo, lágrima
    local fy = -14 + math.sin(tt * 1.6) * 2.2
    C(p.dark); L(2.6)                                                              -- tentáculos
    for i = -2, 2 do
      local bx = i * 3.6
      love.graphics.line(bx, fy + 6, bx + math.sin(tt * 2 + i) * 3, fy + 12, bx + math.sin(tt * 2 + i + 1) * 5, fy + 20)
    end
    C(shade); for i = -2, 2 do local bx = i * 3.6; love.graphics.circle("fill", bx + math.sin(tt * 2 + i + 1) * 5, fy + 20, 1.3) end
    L(1)
    C(shade);  love.graphics.circle("fill", 0, fy + 0.6, 11.8)
    C(mix(p.light, p.dark, 0.5)); love.graphics.circle("fill", 0, fy, 11)          -- oclusión de borde
    C(p.light); love.graphics.circle("fill", 0, fy, 10)
    C(hi, 0.45); love.graphics.circle("fill", -2.5, fy - 2.5, 5)                   -- gradiente claro
    local vp = 0.35 + 0.25 * math.sin(tt * 5)                                      -- venas ramificadas
    C(p.glow, vp); L(1.2)
    love.graphics.line(-9, fy + 1, -5, fy + 0.5, -3, fy + 2); love.graphics.line(-5, fy + 0.5, -4, fy - 2)
    love.graphics.line(9, fy - 1, 5, fy - 0.5, 4, fy + 2); love.graphics.line(5, fy - 0.5, 6, fy + 3)
    love.graphics.line(-4, fy - 8, -2, fy - 4); love.graphics.line(5, fy + 7, 2, fy + 4)
    local ox = lx * 3.2
    C(mix(p.body, BLK, 0.3)); love.graphics.circle("fill", ox, fy, 5.4)            -- iris
    C(p.body); love.graphics.circle("fill", ox, fy, 4.8)
    C(p.eye);  love.graphics.circle("fill", ox, fy, 3.8)
    C(mix(p.eye, BLK, 0.4), 0.7); L(0.8)                                           -- estrías radiales
    for k = 0, 11 do
      local a = k / 12 * math.pi * 2
      love.graphics.line(ox + math.cos(a) * 1.8, fy + math.sin(a) * 1.8, ox + math.cos(a) * 3.6, fy + math.sin(a) * 3.6)
    end
    local dil = 1.8 + (math.sin(tt * 3) * 0.5 + 0.5) * 1.3                         -- pupila
    C(BLK); love.graphics.circle("fill", ox, fy, dil)
    C(rim, 0.5); L(0.8); love.graphics.circle("line", ox, fy, dil)
    C(WHT, 0.9); love.graphics.circle("fill", ox - 1.8, fy - 2, 1.2)
    C(WHT, 0.5); love.graphics.circle("fill", ox + 1.5, fy + 1.3, 0.6)
    C(rim, 0.4); love.graphics.ellipse("fill", ox - 6, fy + 8 + (tt * 6 % 6), 1, 2) -- lágrima
    local bt = tt % 3.0                                                            -- parpadeo con párpados
    local lid = (bt < 0.24) and (1 - math.abs(bt - 0.12) / 0.12) or 0
    if lid > 0 then
      C(mix(p.dark, p.body, 0.3))
      love.graphics.ellipse("fill", 0, fy - 10 + lid * 10, 11, lid * 10 + 0.5)
      love.graphics.ellipse("fill", 0, fy + 10 - lid * 10, 11, lid * 10 + 0.5)
    end

  elseif enemy.shape == "maw" then
    -- DEVORADOR: cuerpo verrugoso, encía, garganta, lengua, dientes variados, babas que gotean
    local bob = math.abs(breath) * 1.2
    local open = 2.5 + (math.sin(w * 3) * 0.5 + 0.5) * 7
    local my = -10 - bob
    C(shade);  love.graphics.ellipse("fill", 0, -10 - bob, 15.5, 13.5)
    C(p.dark); love.graphics.ellipse("fill", 0, -11 - bob, 14.5, 12.5)
    C(p.body); love.graphics.ellipse("fill", 0, -12 - bob, 13, 11)
    C(midtone, 0.7); love.graphics.ellipse("fill", 0, -15 - bob, 9, 6)
    C(hi, 0.3); love.graphics.ellipse("fill", -4, -19 - bob, 5, 2.4)
    for _, b in ipairs({ {-9,-10,1.4},{8,-8,1.6},{-6,-16,1.2},{9,-15,1.1},{2,-6,1.3} }) do   -- verrugas
      C(shade, 0.6); love.graphics.circle("fill", b[1], b[2] - bob, b[3])
      C(hi, 0.22); love.graphics.circle("fill", b[1] - 0.4, b[2] - 0.5 - bob, b[3] * 0.45)
    end
    C(mix(p.body, p.glow, 0.5)); love.graphics.ellipse("fill", 0, my, 10, open + 1.5)         -- encía
    C(throat); love.graphics.ellipse("fill", 0, my, 9, open)                                  -- garganta
    C({ 0.5, 0.1, 0.12 }); love.graphics.ellipse("fill", 0, my + open * 0.45, 4.5, open * 0.35) -- lengua
    C({ 0.72, 0.2, 0.22 }, 0.6); love.graphics.ellipse("fill", 0, my + open * 0.45, 2, open * 0.2)
    C(bone)                                                                                    -- dientes variados
    for k = 0, 13 do
      local a = k / 14 * math.pi * 2
      local sz = (k % 7 == 0) and 2.3 or 1.5
      local ox2, oy2 = math.cos(a) * 9, my + math.sin(a) * open
      local ix2, iy2 = math.cos(a) * (6 - sz * 0.3), my + math.sin(a) * (open * 0.48)
      love.graphics.polygon("fill", ox2 - math.sin(a) * sz * 0.7, oy2 + math.cos(a) * sz * 0.7, ox2 + math.sin(a) * sz * 0.7, oy2 - math.cos(a) * sz * 0.7, ix2, iy2)
    end
    C({ 0.82, 0.86, 0.72 }, 0.55); L(1.3)                                                      -- babas con gota
    for _, d in ipairs({ -5, 2, 6 }) do
      local dl = 3 + (math.sin(tt * 2 + d) * 0.5 + 0.5) * 4.5
      love.graphics.line(d, my + open * 0.7, d, my + open * 0.7 + dl)
      love.graphics.circle("fill", d, my + open * 0.7 + dl, 1.1)
    end
    C(p.glow, 0.5); love.graphics.circle("fill", -5, -21.5 - bob, 2.4); love.graphics.circle("fill", 5, -21.5 - bob, 2.4)
    C(p.eye); love.graphics.circle("fill", -5, -21.5 - bob, 1.4); love.graphics.circle("fill", 5, -21.5 - bob, 1.4)
    C(BLK); love.graphics.circle("fill", -5 + lx * 0.5, -21.5 - bob, 0.7); love.graphics.circle("fill", 5 + lx * 0.5, -21.5 - bob, 0.7)
    C(WHT, 0.8); love.graphics.circle("fill", -5.6, -22.2 - bob, 0.4); love.graphics.circle("fill", 4.4, -22.2 - bob, 0.4)
    C(p.dark); love.graphics.ellipse("fill", -5, -23.4 - bob, 2.6, 1.1); love.graphics.ellipse("fill", 5, -23.4 - bob, 2.6, 1.1) -- ceño

  elseif enemy.shape == "golem" then
    -- OSARIO: brazos con hombro y puño, torso con costillas, núcleo ardiente, cráneo con pómulos
    local lumber = math.sin(w * 1.6)
    love.graphics.push(); love.graphics.rotate(lumber * 0.06)
    C(shade)                                                                       -- brazos (contrafase)
    love.graphics.ellipse("fill", -15, -13 + lumber * 2.6, 6, 10.5); love.graphics.ellipse("fill", 15, -13 - lumber * 2.6, 6, 10.5)
    C(p.dark)
    love.graphics.ellipse("fill", -15, -14 + lumber * 2.6, 5, 9); love.graphics.ellipse("fill", 15, -14 - lumber * 2.6, 5, 9)
    C(midtone, 0.6); love.graphics.circle("fill", -15, -18 + lumber * 2.6, 3.5); love.graphics.circle("fill", 15, -18 - lumber * 2.6, 3.5)  -- hombros
    C(shade); love.graphics.circle("fill", -16, -3.5 + lumber * 2.6, 4.3); love.graphics.circle("fill", 16, -3.5 - lumber * 2.6, 4.3)
    C(p.dark); love.graphics.circle("fill", -16, -4 + lumber * 2.6, 3.8); love.graphics.circle("fill", 16, -4 - lumber * 2.6, 3.8)
    C(midtone, 0.7); for k = -1, 1 do love.graphics.circle("fill", -16 + k * 1.4, -6 + lumber * 2.6, 0.9); love.graphics.circle("fill", 16 + k * 1.4, -6 - lumber * 2.6, 0.9) end
    C(shade);  love.graphics.ellipse("fill", 0, -15, 17, 15.5)                     -- torso
    C(p.dark); love.graphics.ellipse("fill", 0, -16, 15.5, 13.5)
    C(p.body); love.graphics.ellipse("fill", 0, -17, 13.5, 11.5)
    C(midtone, 0.6); love.graphics.ellipse("fill", 0, -20, 8, 5)
    C(hi, 0.25); love.graphics.ellipse("fill", -5, -22, 4, 2)
    C(shade, 0.8); L(1.6)                                                          -- costillas
    for k = -1, 1 do love.graphics.line(-8, -18 + k * 4.5, -1, -18 + k * 4.5); love.graphics.line(1, -18 + k * 4.5, 8, -18 + k * 4.5) end
    C(shade); L(2); love.graphics.line(0, -24, 0, -9)                              -- esternón
    local gl = 0.4 + 0.35 * (math.sin(tt * 3) * 0.5 + 0.5)                         -- núcleo + grietas ardientes
    C(p.glow, gl); love.graphics.circle("fill", 0, -16, 3)
    C(rim, gl); love.graphics.circle("fill", 0, -16, 1.6)
    C(p.glow, gl * 0.9); L(1.7)
    love.graphics.line(-5, -23, -1, -17, -3, -9); love.graphics.line(6, -22, 2, -16, 7, -8); love.graphics.line(-7, -14, -2, -16)
    local sky = -31                                                               -- cráneo detallado
    C(shade); love.graphics.circle("fill", lx * 1.5, sky + 1.2, 8.8)
    C(mix(p.light, p.dark, 0.25)); love.graphics.circle("fill", lx * 1.5, sky + 0.3, 8.3)
    C(p.light); love.graphics.circle("fill", lx * 1.5, sky - 0.3, 7.8)
    C(hi, 0.4); love.graphics.ellipse("fill", lx * 1.5 - 3, sky - 3, 3, 1.8)
    C(shade, 0.5); love.graphics.ellipse("fill", lx * 1.5 - 5, sky + 2, 2, 2.5); love.graphics.ellipse("fill", lx * 1.5 + 5, sky + 2, 2, 2.5)  -- pómulos
    C(mix(p.light, p.dark, 0.25)); love.graphics.rectangle("fill", lx * 1.5 - 4, sky + 5.5, 8, 4.5, 1.5, 1.5)  -- mandíbula
    C({ 0.02, 0.03, 0.02 }); love.graphics.ellipse("fill", -3 + lx, sky, 2.8, 3.4); love.graphics.ellipse("fill", 3 + lx, sky, 2.8, 3.4)
    C(p.glow, 0.5 + 0.3 * math.sin(tt * 4)); love.graphics.circle("fill", -3 + lx, sky + 0.3, 1.5); love.graphics.circle("fill", 3 + lx, sky + 0.3, 1.5)
    C(WHT, 0.5); love.graphics.circle("fill", -3 + lx, sky, 0.5); love.graphics.circle("fill", 3 + lx, sky, 0.5)
    C({ 0.02, 0.03, 0.02 }); love.graphics.polygon("fill", lx * 1.5 - 1, sky + 3, lx * 1.5 + 1, sky + 3, lx * 1.5, sky + 5)   -- nariz
    C(shade); L(1); for k = -2, 2 do love.graphics.line(lx * 1.5 + k * 1.7, sky + 6, lx * 1.5 + k * 1.7, sky + 9.5) end
    love.graphics.pop()
  end

  L(1)
  if (enemy.hitFlash or 0) > 0 then
    love.graphics.setColor(1, 1, 1, 0.55)
    love.graphics.circle("fill", 0, -16, 17)
  end
end

-- Efectos en el motor para los monstruos sprite: brillo emisivo de ojos + partícula propia.
-- Se dibuja dentro del contexto ya trasladado/escalado del enemigo (origen = su punto de suelo).
-- eyes = centro de cada ojo en el dibujo (px, mirando a la derecha); calm = sin brillo al atacar (los ojos se mueven).
local MONSTER_FX = {
  bestia1 = { part = "none", eyes = { { 26, 17 }, { 34, 17 } } },
  bestia2 = { part = "none", eyes = { { 26, 17 }, { 34, 17 } } },
  bestia3 = { part = "none", eyes = { { 26, 17 }, { 34, 17 } } },
  bestia4 = { part = "none", eyes = { { 26, 17 }, { 34, 17 } } },
  larva = { calm = true, part = "drip", eyes = { { 24, 4 }, { 16, 5 } } },
  spider = { part = "none", eyes = { { 29, 15 }, { 32, 15 } } },
  wraith = { part = "mist", eyes = { { 16, 13 }, { 21, 13 } } },
  rebullon = { part = "mist", eyes = { { 26, 16 }, { 31, 16 } } },
  cria = { part = "none", eyes = { { 8, 9 }, { 13, 9 } } },
  eye = { part = "mist", eyes = {  } },
  ensalmadora = { calm = true, part = "ember", eyes = { { 19, 16 } } },
  maw = { calm = true, part = "drip", eyes = { { 29, 11 } } },
  candileja = { part = "ember", eyes = {  } },
  golem = { part = "ember", eyes = { { 34, 21 }, { 40, 21 } } }
}
local function monsterKey(enemy)
  if enemy.shape == "beast" then return "bestia" .. (enemy.variant or 1) end
  local own = enemy.typeKey
  return MONSTER_FX[own] and own or enemy.shape
end

-- Se dibuja con el origen en el punto de suelo del monstruo, en unidades de su sprite.
local function drawMonsterFx(enemy, fx, iw, ih, flip, attacking)
  local pal, t = enemy.palette or {}, game.elapsed or 0
  local gl = pal.glow or pal.eyeGlow or pal.eye or { 1, 1, 1 }
  local seed = enemy.fxSeed
  if not seed then seed = love.math.random() * 10; enemy.fxSeed = seed end
  love.graphics.setBlendMode("add")
  local base = attacking and 1.0 or (0.45 + 0.30 * math.sin(t * 4 + seed))
  for _, e in ipairs((attacking and fx.calm) and {} or fx.eyes) do
    local ex, ey = (e[1] + 0.5 - iw / 2) * flip, e[2] + 1.5 - ih
    love.graphics.setColor(gl[1], gl[2], gl[3], 0.32 * base)
    pxDisc(ex, ey, attacking and 6 or 4, 2)
  end
  if fx.part == "ember" then                 -- brasas que ascienden
    for i = 1, 3 do
      local ph = (t * 0.5 + i * 0.37 + seed) % 1
      love.graphics.setColor(gl[1], gl[2], gl[3], (1 - ph) * 0.75)
      love.graphics.rectangle("fill", math.floor(math.sin(seed * 5 + i * 2.1) * iw * 0.25), math.floor(-ih * (0.45 + ph * 0.6)), 2, 2)
    end
  elseif fx.part == "mist" then              -- bruma que se disipa
    for i = 1, 3 do
      local ph = (t * 0.35 + i * 0.33 + seed) % 1
      love.graphics.setColor(gl[1], gl[2], gl[3], (1 - ph) * 0.16)
      pxDisc(math.sin(seed * 3 + i * 1.7) * iw * 0.28, -ih * (0.1 + ph * 0.5), 2 + ph * 3, 2)
    end
  end
  love.graphics.setBlendMode("alpha")
  if fx.part == "drip" then                  -- gota que cae
    local ph = (t * 0.7 + seed) % 1
    love.graphics.setColor(0.9, 0.95, 0.95, (1 - ph) * 0.8)
    love.graphics.rectangle("fill", math.floor(iw * 0.18) * flip, math.floor(-ih * 0.4 * (1 - ph)) - 2, 2, 3)
  end
end

local function drawEnemy(enemy)
  if enemy.stunTimer and enemy.stunTimer > 0 then
    -- Aura dorada suave de aturdimiento (sin íconos ni texto)
    love.graphics.setColor(1.0, 0.85, 0.35, 0.16)
    pxDisc(enemy.x, enemy.y - 8, 20, 3)
  end

  -- Tajada 4: aro palpitante del encopetado (élite)
  if enemy.elite then
    local pulse = 0.55 + 0.45 * math.sin((game.elapsed or 0) * 4)
    local rr = 20 * (enemy.scale or 1) + 6
    love.graphics.setColor(1.0, 0.82, 0.25, 0.75 * pulse)
    pxRing(enemy.x, enemy.y - 6, rr, 3, 3)
  end

  if enemy.isBoss then
    drawVenezuelanBoss(enemy)
    return
  end

  if enemy.burrowed then
    Ataques.tunel(enemy, game.elapsed or 0)
    return
  end

  local x, y = enemy.x, enemy.y
  local s = enemy.scale or 0.72
  local t = (game.elapsed or 0) * 6
  local p = enemy.palette or ENEMY_VARIANTS[1]

  -- Sprite animado de la criatura; si falta, respaldo por formas
  local key = monsterKey(enemy)
  local set = game.monsterSprites and game.monsterSprites[key]
  if set then
    local atk = enemy.atkAnim or 0
    local img
    if atk > 0 then
      img = set.atk[clamp(math.floor((1 - atk / (enemy.atkMax or atk)) * 6) + 1, 1, 6)]
    else
      img = set.walk[math.floor((enemy.walkTimer or 0) * 0.9) % 8 + 1]
    end
    local iw, ih = img:getDimensions()
    local px = enemy.elite and 1.5 or 1      -- 1 px del dibujo = 1 unidad: pixeles parejos
    local flip = ((enemy.facingX or 0) < -0.15) and -1 or 1
    love.graphics.push()
    love.graphics.translate(math.floor(x), math.floor(y))
    love.graphics.scale(px, px)
    love.graphics.setColor(0.03, 0.02, 0.04, 0.5)
    pxDisc(0, -1, iw * 0.34, 2, iw * 0.12)
    love.graphics.setColor(p.aura[1], p.aura[2], p.aura[3], 0.22)
    pxDisc(0, -1, iw * 0.46, 2, iw * 0.16)
    love.graphics.setColor(1, 1, 1, 1)
    love.graphics.draw(img, 0, 0, 0, flip, 1, iw / 2, ih - 1)
    drawHitFlash(enemy, img, 0, 0, 0, flip, 1, iw / 2, ih - 1)
    drawMonsterFx(enemy, MONSTER_FX[key], iw, ih, flip, atk > 0)
    love.graphics.pop()
    drawMiniHpBar(enemy, ih * px)
    return
  end

  love.graphics.push()
  love.graphics.translate(x, y)
  love.graphics.scale(s, s)

  -- Animación de zancadas y garras monstruosas
  local phase = enemy.walkTimer or 0
  local clawSwing = math.sin(phase) * 3.5
  local monsterBob = math.abs(math.sin(phase)) * 1.3

  -- 1. Sombra de contacto + aura en el color de la estirpe
  love.graphics.setColor(0.03, 0.02, 0.04, 0.5)
  pxDisc(0, -1, 16, 3, 6)
  love.graphics.setColor(p.aura[1], p.aura[2], p.aura[3], 0.22)
  pxDisc(0, -1, 22, 3, 8)

  -- Monstruos tenebrosos con forma propia (larva, araña, espectro, ojo, fauces, osario)
  if enemy.shape and enemy.shape ~= "beast" then
    drawCreepyMonster(enemy, t)
    love.graphics.pop()
    drawMiniHpBar(enemy)
    return
  end

  -- 2. Garras inferiores animadas (pasos de monstruo)
  love.graphics.setColor(p.bodyDark[1], p.bodyDark[2], p.bodyDark[3])
  love.graphics.polygon("fill", -10, -6 - clawSwing, -13, -1 - clawSwing, -7, -4 - clawSwing)
  love.graphics.polygon("fill", -4, -4 - clawSwing * 0.5, -5, 0 - clawSwing * 0.5, -2, -3 - clawSwing * 0.5)
  love.graphics.polygon("fill", 10, -6 + clawSwing, 13, -1 + clawSwing, 7, -4 + clawSwing)
  love.graphics.polygon("fill", 4, -4 + clawSwing * 0.5, 5, 0 + clawSwing * 0.5, 2, -3 + clawSwing * 0.5)

  -- Trasladar cuerpo y cabeza con monsterBob
  love.graphics.push()
  love.graphics.translate(0, -monsterBob)

  -- 3. Espinas en la espalda y hombros
  love.graphics.setColor(p.spine[1], p.spine[2], p.spine[3])
  love.graphics.polygon("fill", -13, -22, -18, -26, -11, -16)
  love.graphics.polygon("fill", 13, -22, 18, -26, 11, -16)
  love.graphics.polygon("fill", -12, -14, -17, -17, -10, -9)
  love.graphics.polygon("fill", 12, -14, 17, -17, 10, -9)

  -- 4. Cuerpo con sombreado y luz de borde para separarlo del fondo
  love.graphics.setColor(p.bodyDark[1], p.bodyDark[2], p.bodyDark[3])
  love.graphics.ellipse("fill", 0, -16, 15, 18)
  love.graphics.setColor(p.body[1], p.body[2], p.body[3])
  love.graphics.ellipse("fill", 0, -16, 13, 16)
  love.graphics.setColor(p.rim[1], p.rim[2], p.rim[3], 0.32)
  love.graphics.ellipse("fill", -3.5, -24, 6, 3.5) -- brillo superior del cuerpo

  -- Vientre / grietas de energía
  love.graphics.setColor(p.belly[1], p.belly[2], p.belly[3], 0.65 + math.sin(t * 1.5) * 0.25)
  love.graphics.line(-4, -18, 0, -14, 3, -19)
  love.graphics.line(-2, -12, 1, -9, 4, -13)
  love.graphics.circle("fill", 0, -14, 2)

  -- Dirección de mirada del monstruo hacia el jugador
  local mFacingX = enemy.facingX or 0
  local mLookX = mFacingX < -0.15 and -1.8 or (mFacingX > 0.15 and 1.8 or 0)

  -- 5. Cabeza monstruosa
  love.graphics.setColor(p.headDark[1], p.headDark[2], p.headDark[3])
  love.graphics.circle("fill", mLookX * 0.3, -23, 12)
  love.graphics.setColor(p.head[1], p.head[2], p.head[3])
  love.graphics.circle("fill", mLookX * 0.3, -23, 10.5)
  love.graphics.setColor(p.rim[1], p.rim[2], p.rim[3], 0.30)
  love.graphics.ellipse("fill", mLookX * 0.3 - 3, -28, 4.5, 2.4) -- brillo superior de la cabeza

  -- Cuernos espectrales curvados
  love.graphics.setColor(p.horn[1], p.horn[2], p.horn[3])
  love.graphics.polygon("fill", -8 + mLookX * 0.3, -27, -14 + mLookX * 0.5, -36, -3 + mLookX * 0.3, -29)
  love.graphics.polygon("fill", 8 + mLookX * 0.3, -27, 14 + mLookX * 0.5, -36, 3 + mLookX * 0.3, -29)
  love.graphics.setColor(p.hornEdge[1], p.hornEdge[2], p.hornEdge[3])
  love.graphics.line(-8 + mLookX * 0.3, -27, -14 + mLookX * 0.5, -36)
  love.graphics.line(8 + mLookX * 0.3, -27, 14 + mLookX * 0.5, -36)

  -- Boca oscura y colmillos
  love.graphics.setColor(0.06, 0.02, 0.05)
  love.graphics.polygon("fill", -7 + mLookX * 0.4, -17, 7 + mLookX * 0.4, -17, 5 + mLookX * 0.4, -12, -5 + mLookX * 0.4, -12)

  love.graphics.setColor(0.96, 0.94, 0.88)
  love.graphics.polygon("fill", -6 + mLookX * 0.4, -17, -4 + mLookX * 0.4, -17, -5 + mLookX * 0.4, -14)
  love.graphics.polygon("fill", -2 + mLookX * 0.4, -17, 0 + mLookX * 0.4, -17, -1 + mLookX * 0.4, -13.5)
  love.graphics.polygon("fill", 2 + mLookX * 0.4, -17, 4 + mLookX * 0.4, -17, 3 + mLookX * 0.4, -14)
  love.graphics.polygon("fill", 5 + mLookX * 0.4, -17, 7 + mLookX * 0.4, -17, 6 + mLookX * 0.4, -13)
  love.graphics.polygon("fill", -4 + mLookX * 0.4, -12, -2 + mLookX * 0.4, -12, -3 + mLookX * 0.4, -15)
  love.graphics.polygon("fill", 1 + mLookX * 0.4, -12, 3 + mLookX * 0.4, -12, 2 + mLookX * 0.4, -15)

  -- Ojos incandescentes orientados al jugador
  love.graphics.setColor(p.eyeGlow[1], p.eyeGlow[2], p.eyeGlow[3], 0.45)
  love.graphics.circle("fill", -4.5 + mLookX, -24, 4)
  love.graphics.circle("fill", 4.5 + mLookX, -24, 4)
  love.graphics.setColor(p.eye[1], p.eye[2], p.eye[3])
  love.graphics.ellipse("fill", -4.5 + mLookX, -24, 2.5, 3)
  love.graphics.ellipse("fill", 4.5 + mLookX, -24, 2.5, 3)
  love.graphics.setColor(p.eyeInner[1], p.eyeInner[2], p.eyeInner[3])
  love.graphics.ellipse("fill", -4.5 + mLookX, -24, 0.9, 2.5)
  love.graphics.ellipse("fill", 4.5 + mLookX, -24, 0.9, 2.5)
  love.graphics.setColor(1, 1, 1, 0.9)
  love.graphics.circle("fill", -5 + mLookX, -25, 0.7)
  love.graphics.circle("fill", 4 + mLookX, -25, 0.7)

  -- Flash blanco al recibir daño
  if enemy.hitFlash and enemy.hitFlash > 0 then
    love.graphics.setColor(1, 1, 1, 0.65)
    love.graphics.circle("fill", 0, -18, 16)
  end

  love.graphics.pop() -- fin de monsterBob

  -- Mini barra de vida sobre el enemigo si es Boss
  if enemy.isBoss and enemy.maxHp and enemy.maxHp > 1 then
    local hpPct = clamp(enemy.hp / enemy.maxHp, 0, 1)
    love.graphics.setColor(0.06, 0.08, 0.10, 0.85)
    love.graphics.rectangle("fill", -20, -48, 40, 5, 2, 2)
    love.graphics.setColor(0.95, 0.20, 0.25)
    love.graphics.rectangle("fill", -19, -47, 38 * hpPct, 3, 1, 1)
  end

  love.graphics.pop() -- fin de drawEnemy
  if not enemy.isBoss then drawMiniHpBar(enemy) end
end

local ALTOS = { roca_1 = true, roca_2 = true, tronco = true, cruz_1 = true, cruz_2 = true, lapida_1 = true, cerca_1 = true }
local function paintGround()
  local ww, wh = game.worldWidth, game.worldHeight
  local lg = love.graphics
  local etapa = Ambiente.etapa(game.wave)
  lg.setColor(1, 1, 1, 1)
  for y = 0, wh + 40, 256 do
    for x = 0, ww, 256 do lg.draw(UI.img[etapa < 2 and "pasto" or etapa < 4 and "pasto_2" or "pasto_3"], x, y) end
  end
  local function put(name, x, y, flip)
    local im = UI.img[name]
    lg.draw(im, math.floor(x), math.floor(y), 0, flip and -1 or 1, 1, math.floor(im:getWidth() / 2), math.floor(im:getHeight() / 2))
  end
  local function pick(d, n) return math.floor(d.x * 3 + d.y * 5) % n + 1 end
  game.tallDecor = {}                                    -- rocas grandes y troncos: tapan a quien pasa por detrás
  local function putTall(name, x, y)
    if not ALTOS[name] then return put(name, x, y) end
    local w, h = UI.img[name]:getDimensions()
    table.insert(game.tallDecor, { name = name, x = math.floor(x) - math.floor(w / 2), top = math.floor(y) - math.floor(h / 2),
      y = math.floor(y) - math.floor(h / 2) + h - 3 })
  end
  for _, d in ipairs(game.groundDecor) do
    if d.kind == "clearing" and etapa < 4 then put("claro_" .. pick(d, 3), d.x, d.y) end
  end
  for i, m in ipairs(game.groundMarks) do
    if m.kind == 4 then
      if i % 3 == 0 then put("hojas_" .. pick(m, 2), m.x, m.y, m.shade < 0.5) end
    else
      local seca = math.floor(m.x + m.y) % 4 < etapa
      put(seca and "seca_" .. pick(m, 4) or "mata_" .. pick(m, 6), m.x, m.y, m.shade < 0.5)
    end
  end
  for _, d in ipairs(game.groundDecor) do
    local flip = d.x % 2 < 1
    if d.kind == "rock" then putTall("roca_" .. pick(d, 4), d.x, d.y)
    elseif d.kind == "root" then putTall(d.art, d.x, d.y)
    elseif d.kind == "ruina" then if etapa >= d.desde then putTall(d.art, d.x, d.y) end
    elseif d.kind == "flower" and math.floor(d.x) % 4 < etapa then put("seca_" .. pick(d, 4), d.x, d.y, flip)      -- las flores se marchitan
    elseif d.kind == "flower" then put("flor_" .. pick(d, 3), d.x, d.y, flip)
    elseif d.kind == "mushroom" then put("hongo_" .. pick(d, 2), d.x, d.y, flip) end
  end
end

local function drawGround()
  local ww, wh = game.worldWidth, game.worldHeight
  local t = game.elapsed or 0

  -- Suelo estático: se hornea una vez por partida (resetGame lo descarta).
  -- Si el dispositivo no admite una textura tan grande, se pinta en vivo.
  if game.groundImg == nil then
    local ok, img = pcall(bakeImage, ww, wh + 40, 0, 0, paintGround)
    game.groundImg = ok and img or false
  end
  if game.groundImg then
    love.graphics.setColor(1, 1, 1, 1)
    love.graphics.draw(game.groundImg, 0, 0)
  else
    paintGround()
  end

  Ambiente.oscurece(game.wave, ww, wh)

  for _, d in ipairs(game.groundDecor or {}) do          -- resplandor de los hongos
    if d.kind == "mushroom" then
      love.graphics.setColor(0.30, 0.90, 0.55, 0.07 + 0.05 * math.sin(t * 1.3 + d.seed))
      pxDisc(d.x, d.y, 12, 2)
    end
  end

  -- Niebla baja que se arrastra por el suelo del bosque: más espesa cada oleada
  local ruina = Ambiente.ruina(game.wave)
  for _, fb in ipairs(game.fogBanks or {}) do
    local fx = (fb.x + t * fb.drift) % (ww + 420) - 210
    local fy = fb.y + math.sin(t * 0.25 + fb.seed) * 12
    local pulse = 0.78 + 0.22 * math.sin(t * 0.4 + fb.seed)
    love.graphics.setColor(0.44, 0.53 - 0.19 * ruina, 0.56 - 0.12 * ruina, fb.a * pulse * (1 + ruina))
    UI.fog(fx, fy, fb)
  end

  -- Muro de bosque: borde oscuro envolvente del área de combate
  local bw = 70
  for i = 0, bw, 4 do
    local a = (1 - i / bw); a = a * a * 0.5
    love.graphics.setColor(0.0, 0.01, 0.015, a)
    love.graphics.rectangle("fill", 0, i, ww, 4)                 -- arriba
    love.graphics.rectangle("fill", 0, wh - i - 4, ww, 4)       -- abajo
    love.graphics.rectangle("fill", i, 0, 4, wh)                -- izquierda
    love.graphics.rectangle("fill", ww - i - 4, 0, 4, wh)      -- derecha
  end
end

local function drawWorld()
  game.cameraX, game.cameraY = cameraOffset()
  local isOver = game.state == "gameover"
  local shakeX = (not isOver) and (game.screenShake or 0) > 0 and ((love.math.random() - 0.5) * 16 * game.screenShake) or 0
  local shakeY = (not isOver) and (game.screenShake or 0) > 0 and ((love.math.random() - 0.5) * 16 * game.screenShake) or 0

  love.graphics.push()
  -- DERROTA: todo congelado, la cámara hace zoom lento hacia el personaje.
  if isOver and game.player then
    local since = love.timer.getTime() - (game.gameOverAt or love.timer.getTime())
    local zt = clamp((since - 0.1) / 1.15, 0, 1)
    zt = 1 - (1 - zt) * (1 - zt)                       -- easeOut
    local z = 1 + 1.7 * zt                             -- 1.0 -> ~2.7 (zoom al personaje)
    local fx = game.player.x - game.cameraX            -- foco: jugador en pantalla
    local fy = game.player.y - game.cameraY
    local sw, sh = screenDims()                        -- y lo lleva a un lado: el aviso sale al otro
    local side = game.player.x > game.worldWidth / 2 and 0.78 or 0.22
    local px, py, m = game.player.x, game.player.y, 24 * z
    local tx = clamp(sw * side, sw - (game.worldWidth - px) * z - m, px * z + m)   -- sin enseñar fuera del mapa
    local ty = clamp(sh * 0.62, sh - (game.worldHeight - py) * z - m, py * z + m)
    love.graphics.translate(fx + (tx - fx) * zt, fy + (ty - fy) * zt)
    love.graphics.scale(z, z)
    love.graphics.translate(-fx, -fy)
  end
  love.graphics.translate(-game.cameraX + shakeX, -game.cameraY + shakeY)
  drawGround()

  -- Luz del Farol de Luciernagas: marca hasta dónde frena
  if game.player and game.player.lightRadius then
    local px, py, pr = game.player.x, game.player.y, game.player.lightRadius
    love.graphics.setColor(1.0, 0.85, 0.40, 0.09)
    pxDisc(px, py, pr, 6)
    pxDisc(px, py, pr * 0.6, 6)
  end

  -- Dibujar llamas en el suelo (Garras del Cambiaformas)
  for _, fl in ipairs(game.groundFlames or {}) do
    love.graphics.setColor(1.0, 0.40, 0.10, 0.45 * math.min(1.0, fl.life))
    pxDisc(fl.x, fl.y, 14, 3)
    love.graphics.setColor(1.0, 0.85, 0.20, 0.85 * math.min(1.0, fl.life))
    pxDisc(fl.x, fl.y, 6, 2)
  end

  -- Dibujar piedras sueltas y pepitas de oro en el suelo
  for _, peb in ipairs(game.droppedPebbles or {}) do
    if peb.isLoot then
      -- Moneda de lochas del encopetado
      UI.icon("ic_locha", peb.x, peb.y, 1)
    elseif peb.isGold then
      -- Pepita de oro brillante
      love.graphics.setColor(1.0, 0.85, 0.20)
      pxDisc(peb.x, peb.y, 6, 2)
      love.graphics.setColor(1, 1, 1, 0.8)
      pxDisc(peb.x - 1.5, peb.y - 1.5, 2.2, 2)
    else
      -- Guijarro de río
      love.graphics.setColor(0.85, 0.95, 0.80, 0.16 + 0.10 * math.sin((game.elapsed or 0) * 4 + peb.x))
      pxDisc(peb.x, peb.y, 11, 2)
      UI.icon("piedra", peb.x, peb.y, 2)
    end
  end

  -- Ataques a ras de suelo: trampas, avisos y ondas
  Ataques.peligros(game.duendeTraps or {}, game.enemies, game.fearShots, game.elapsed or 0)
  Ataques.efectos(game.bossEffects or {}, game.elapsed or 0, true)
  Ataques.tiros(game.fearShots, true)
  if isOver then Ataques.tiros(game.fearShots, false) end      -- que no tapen al niño en la derrota

  for _, stone in ipairs(game.stones) do
    drawStone(stone)
  end

  local drawOrder = {}
  for _, tree in ipairs(game.trees) do table.insert(drawOrder, { entity = tree, draw = drawTree }) end
  local function drawTall(d) love.graphics.setColor(Ambiente.luz(game.wave, true)); love.graphics.draw(UI.img[d.name], d.x, d.top) end
  for _, d in ipairs(game.tallDecor or {}) do table.insert(drawOrder, { entity = d, draw = drawTall }) end
  table.insert(drawOrder, { entity = game.player, draw = drawPlayer })
  for _, enemy in ipairs(game.enemies) do table.insert(drawOrder, { entity = enemy, draw = drawEnemy }) end
  table.sort(drawOrder, function(a, b) return a.entity.y < b.entity.y end)
  for _, item in ipairs(drawOrder) do item.draw(item.entity) end

  -- Por encima de todos: golpes y proyectiles (lo que hace daño siempre se ve)
  Ataques.efectos(game.bossEffects or {}, game.elapsed or 0, false)
  if not isOver then Ataques.tiros(game.fearShots, false) end

  -- Jirones de niebla altos que pasan por delante (vela sutilmente a las criaturas)
  do
    local tt = game.elapsed or 0
    for _, fb in ipairs(game.fogBanks or {}) do
      local fx = (fb.x * 1.27 - tt * fb.drift * 0.7) % (game.worldWidth + 420) - 210
      local fy = fb.y * 0.82 + math.cos(tt * 0.3 + fb.seed) * 10
      love.graphics.setColor(0.56, 0.63, 0.66, fb.a * 0.5)
      UI.fog(fx, fy, fb)
    end
  end


  -- Cirio de las Ánimas (habilidad activa): vela encendida que orbita al jugador
  if game.player and game.player.candle then
    local reach = game.player.candle.evo and 78 or 65
    local cx = game.player.x + math.cos(game.player.candle.angle or 0) * reach
    local cy = game.player.y + math.sin(game.player.candle.angle or 0) * reach
    Ataques.cirio(cx, cy, game.elapsed or 0, game.player.candle.evo and 34 or 28)
  end

  -- Dibujar textos flotantes en el mundo (se elevan, con sombra y desvanecido)
  love.graphics.setFont(game.fonts.button)
  for _, ft in ipairs(game.floatingTexts or {}) do
    local life = ft.life or 1.0
    local age = 1.6 - life
    local rise = -age * 22                                   -- se eleva al desvanecerse
    local pop = math.min(1.0, age * 7)                       -- pequeño impulso de entrada
    local a = math.min(1.0, life * 1.3)
    local yy = ft.y + rise
    love.graphics.setColor(0.02, 0.03, 0.02, a * 0.8)        -- sombra
    love.graphics.printf(ft.text, ft.x - 219, yy + 1.5, 440, "center")
    love.graphics.setColor(ft.col[1], ft.col[2], ft.col[3], a)
    love.graphics.printf(ft.text, ft.x - 220, yy, 440, "center")
  end

  -- Luciérnagas flotantes en la noche
  local t = game.elapsed or 0
  if game.fireflies then
    for i = 1, math.floor(#game.fireflies * (1 - 0.85 * Ambiente.ruina(game.wave))) do       -- las luciérnagas se van apagando
      local ff = game.fireflies[i]
      local fx = (ff.x + math.sin(t * ff.speed + ff.seed) * 22) % game.worldWidth
      local fy = (ff.y + math.cos(t * ff.speed * 0.7 + ff.seed) * 18) % game.worldHeight
      local glow = 0.5 + 0.5 * math.sin(t * 3.2 + ff.seed)
      love.graphics.setColor(0.80, 0.95, 0.35, 0.18 * glow)
      pxDisc(fx, fy, 6 * glow + 2, 2)
      love.graphics.setColor(1.0, 1.0, 0.65, 0.85 * glow)
      love.graphics.rectangle("fill", math.floor(fx) - 1, math.floor(fy) - 1, 2, 2)
    end
  end

  love.graphics.pop()
  if not isOver then local w, h = screenDims(); Ambiente.ceniza(game.wave, t, w, h, game.cameraX, game.cameraY) end
end

-- Viñeta cinematográfica de noche profunda en pantalla
local function drawNightVignette()
  local w, h = screenDims()
  UI.vignette(w, h)
  UI.vignette(w, h, Ambiente.ruina(game.wave) * 0.9)        -- y la noche se cierra desde los bordes
end

local function drawJoystick(x, y, radius, inputX, inputY, a)
  UI.icon("joy_base", x, y, 2, 1, 1, 1, a or 0.85)
  UI.icon("joy_perilla", x + inputX * radius * 0.66, y + inputY * radius * 0.66, 2, 1, 1, 1, a or 0.95)
end

local function drawMinimap()
  local width, height = screenDims()
  local t = game.elapsed or 0
  local mapW = 120
  local mapH = math.floor(clamp(mapW * game.worldHeight / math.max(1, game.worldWidth), 56, 84))
  local mapX, mapY = math.floor(width / 2 - mapW / 2), height - mapH - 16       -- abajo al centro, entre las dos palancas
  local A = 0.6                                                                 -- se ve el juego a través
  UI.frame("hud", mapX - 6, mapY - 6, mapW + 12, mapH + 12, 1, 1, 1, A * 0.8)
  love.graphics.setColor(0.07, 0.14, 0.14, A * 0.6)
  love.graphics.rectangle("fill", mapX, mapY, mapW, mapH)

  local scaleX, scaleY = mapW / game.worldWidth, mapH / game.worldHeight
  local function dot(wx, wy, s)
    love.graphics.rectangle("fill", math.floor(mapX + wx * scaleX - s / 2), math.floor(mapY + wy * scaleY - s / 2), s, s)
  end
  love.graphics.setColor(0.20, 0.40, 0.32, A)
  for _, tree in ipairs(game.trees) do dot(tree.x, tree.y, 4) end
  love.graphics.setColor(1.0, 0.85, 0.25, 0.9)
  for _, peb in ipairs(game.droppedPebbles or {}) do if peb.isGold then dot(peb.x, peb.y, 4) end end

  -- Lo que ve la cámara
  local cx, cy = math.floor(mapX + (game.cameraX or 0) * scaleX), math.floor(mapY + (game.cameraY or 0) * scaleY)
  local cw, ch = math.floor(math.min(width, game.worldWidth) * scaleX), math.floor(math.min(height, game.worldHeight) * scaleY)
  love.graphics.setColor(0.85, 0.95, 1.0, 0.30)
  love.graphics.rectangle("fill", cx, cy, cw, 2)              -- 2 de grosor: con 1 se pierden lados en ventanas chicas
  love.graphics.rectangle("fill", cx, cy + ch - 2, cw, 2)
  love.graphics.rectangle("fill", cx, cy + 2, 2, ch - 4)
  love.graphics.rectangle("fill", cx + cw - 2, cy + 2, 2, ch - 4)

  for _, enemy in ipairs(game.enemies) do
    if enemy.isBoss then                                  -- el jefe late en dorado
      love.graphics.setColor(1.0, 0.85, 0.30, 0.9)
      dot(enemy.x, enemy.y, math.sin(t * 5) > 0 and 10 or 8)
      local bc = enemy.color or { 1.0, 0.35, 0.40 }
      love.graphics.setColor(bc[1], bc[2], bc[3], 0.9)
      dot(enemy.x, enemy.y, 4)
    else
      love.graphics.setColor(1, 0.36, 0.36, 0.9)
      dot(enemy.x, enemy.y, 4)
    end
  end

  -- Yefferson y hacia dónde mira
  local p = game.player
  local fl = math.max(0.01, length(p.facingX or 0, p.facingY or 1))
  love.graphics.setColor(0.55, 1.0, 0.68, 0.9)
  dot(p.x, p.y, 6)
  love.graphics.setColor(1, 1, 1, 0.9)
  love.graphics.rectangle("fill", math.floor(mapX + p.x * scaleX + (p.facingX or 0) / fl * 5) - 1, math.floor(mapY + p.y * scaleY + (p.facingY or 1) / fl * 5) - 1, 2, 2)
end

-- Icono dibujado de cada habilidad (sin texto/fuentes raras)
-- Cara minimalista de cada jefe (sin fuentes raras; escala con el radio r)
local function drawBossFace(key, cx, cy, r, bright)
  local f = bright and 1 or 0.42
  local spr = game.faceSprites and game.faceSprites[key]
  if spr then
    love.graphics.setColor(f, f, f, 1)
    local sc = r / 20
    love.graphics.draw(spr, cx, cy, 0, sc, sc, 16, 16)
    love.graphics.setColor(1, 1, 1, 1)
    return
  end
  local def = ABILITY_BY_KEY[key]
  local col = def and def.color or { 0.8, 0.8, 0.8 }
  local function C(rr, gg, bb, aa) love.graphics.setColor(rr * f, gg * f, bb * f, aa or 1) end
  local s = r / 20
  local lw = math.max(1, 1.5 * s)
  if key == "silbon" then                       -- calavera llanera con sombrero de ala ancha
    -- Sombrero (detrás)
    C(col[1] * 0.55, col[2] * 0.46, col[3] * 0.18)
    love.graphics.ellipse("fill", cx, cy - 4.5 * s, 14.5 * s, 3.4 * s)                          -- ala
    C(col[1], col[2], col[3])
    love.graphics.polygon("fill", cx - 6.5 * s, cy - 4.5 * s, cx + 6.5 * s, cy - 4.5 * s, cx + 4.3 * s, cy - 12 * s, cx - 4.3 * s, cy - 12 * s)  -- copa
    C(col[1] * 0.5, col[2] * 0.42, col[3] * 0.16)
    love.graphics.rectangle("fill", cx - 6.5 * s, cy - 6 * s, 13 * s, 1.8 * s)                  -- cinta
    -- Cráneo + mandíbula
    C(0.95, 0.93, 0.85)
    love.graphics.circle("fill", cx, cy + 3 * s, 9 * s)
    love.graphics.rectangle("fill", cx - 3.5 * s, cy + 9 * s, 7 * s, 4.5 * s, 2 * s, 2 * s)
    C(0.78, 0.75, 0.66); love.graphics.setLineWidth(lw)
    love.graphics.circle("line", cx, cy + 3 * s, 9 * s)
    -- Cuencas, nariz, dientes
    C(0.09, 0.10, 0.13)
    love.graphics.ellipse("fill", cx - 3.6 * s, cy + 2.4 * s, 2.5 * s, 3.1 * s)
    love.graphics.ellipse("fill", cx + 3.6 * s, cy + 2.4 * s, 2.5 * s, 3.1 * s)
    love.graphics.polygon("fill", cx - 1.1 * s, cy + 6 * s, cx + 1.1 * s, cy + 6 * s, cx, cy + 8 * s)
    C(0.74, 0.72, 0.63); love.graphics.setLineWidth(math.max(1, s))
    love.graphics.line(cx - 2 * s, cy + 9.5 * s, cx - 2 * s, cy + 12.8 * s)
    love.graphics.line(cx, cy + 9.5 * s, cx, cy + 12.8 * s)
    love.graphics.line(cx + 2 * s, cy + 9.5 * s, cx + 2 * s, cy + 12.8 * s)

  elseif key == "llorona" then                  -- rostro doliente enmarcado por un manto cian
    C(col[1] * 0.78, col[2] * 0.88, col[3])
    love.graphics.circle("fill", cx, cy + 1 * s, 10.5 * s)                                       -- capucha
    C(col[1], col[2], col[3]); love.graphics.setLineWidth(lw)
    love.graphics.circle("line", cx, cy + 1 * s, 10.5 * s)
    C(0.91, 0.93, 0.91)
    love.graphics.circle("fill", cx, cy + 3 * s, 7.6 * s)                                        -- rostro
    C(0.12, 0.16, 0.22); love.graphics.setLineWidth(math.max(1, 1.3 * s))
    love.graphics.arc("line", "open", cx - 3 * s, cy + 1.6 * s, 2.3 * s, math.pi * 0.15, math.pi * 0.85)
    love.graphics.arc("line", "open", cx + 3 * s, cy + 1.6 * s, 2.3 * s, math.pi * 0.15, math.pi * 0.85)
    C(0.60, 0.92, 1.0)
    love.graphics.polygon("fill", cx - 3 * s, cy + 4 * s, cx - 4.2 * s, cy + 7.5 * s, cx - 1.8 * s, cy + 7.5 * s)  -- lágrima

  elseif key == "cabron" then                   -- bestia cambiaformas con cuernos
    C(col[1] * 0.9, col[2] * 0.5, col[3] * 0.4)
    love.graphics.polygon("fill", cx - 5 * s, cy - 4.5 * s, cx - 10 * s, cy - 13 * s, cx - 2.5 * s, cy - 6.5 * s)  -- cuernos
    love.graphics.polygon("fill", cx + 5 * s, cy - 4.5 * s, cx + 10 * s, cy - 13 * s, cx + 2.5 * s, cy - 6.5 * s)
    C(col[1] * 0.5, col[2] * 0.2, col[3] * 0.18)
    love.graphics.circle("fill", cx, cy + 2 * s, 9 * s)
    C(col[1], col[2], col[3]); love.graphics.setLineWidth(lw)
    love.graphics.circle("line", cx, cy + 2 * s, 9 * s)
    C(1.0, 0.82, 0.18)                                                                           -- ojos furiosos
    love.graphics.polygon("fill", cx - 6 * s, cy, cx - 1.8 * s, cy + 1.6 * s, cx - 6 * s, cy + 2.8 * s)
    love.graphics.polygon("fill", cx + 6 * s, cy, cx + 1.8 * s, cy + 1.6 * s, cx + 6 * s, cy + 2.8 * s)
    C(0.10, 0.05, 0.05); love.graphics.ellipse("fill", cx, cy + 7 * s, 4 * s, 2.2 * s)           -- hocico
    C(0.96, 0.95, 0.9)                                                                           -- colmillos
    love.graphics.polygon("fill", cx - 2.4 * s, cy + 6.4 * s, cx - 1.4 * s, cy + 6.4 * s, cx - 1.9 * s, cy + 9 * s)
    love.graphics.polygon("fill", cx + 2.4 * s, cy + 6.4 * s, cx + 1.4 * s, cy + 6.4 * s, cx + 1.9 * s, cy + 9 * s)

  elseif key == "duendes" then                  -- duende travieso con gorro flojo
    C(0.45, 0.78, 0.4)                                                                           -- orejas
    love.graphics.polygon("fill", cx - 6.5 * s, cy + 1 * s, cx - 11 * s, cy - 1 * s, cx - 6 * s, cy + 4.5 * s)
    love.graphics.polygon("fill", cx + 6.5 * s, cy + 1 * s, cx + 11 * s, cy - 1 * s, cx + 6 * s, cy + 4.5 * s)
    C(0.58, 0.88, 0.5); love.graphics.circle("fill", cx, cy + 3 * s, 7.8 * s)                    -- cara
    C(0.34, 0.64, 0.3); love.graphics.setLineWidth(lw)
    love.graphics.circle("line", cx, cy + 3 * s, 7.8 * s)
    C(col[1], col[2], col[3])                                                                    -- gorro inclinado
    love.graphics.polygon("fill", cx - 7 * s, cy - 2 * s, cx + 7 * s, cy - 2 * s, cx + 9 * s, cy - 13 * s)
    C(0.92, 1.0, 0.86); love.graphics.circle("fill", cx + 9 * s, cy - 13 * s, 2 * s)             -- pompón
    C(0.08, 0.14, 0.06)
    love.graphics.circle("fill", cx - 3 * s, cy + 2.5 * s, 1.5 * s)
    love.graphics.circle("fill", cx + 3 * s, cy + 2.5 * s, 1.5 * s)
    love.graphics.setLineWidth(math.max(1, 1.3 * s))
    love.graphics.arc("line", "open", cx, cy + 4 * s, 3.3 * s, math.pi * 0.12, math.pi * 0.88)

  elseif key == "animas" then                   -- ánima: espíritu con cirio flotante
    C(col[1], col[2], col[3], 0.16 * f); love.graphics.circle("fill", cx, cy + 1 * s, 11 * s)    -- aura
    C(0.90, 0.93, 0.97)
    love.graphics.circle("fill", cx, cy + 1 * s, 8 * s)
    love.graphics.polygon("fill", cx - 8 * s, cy + 1 * s, cx + 8 * s, cy + 1 * s, cx + 8 * s, cy + 8 * s,
      cx + 4.5 * s, cy + 5.5 * s, cx + 1.5 * s, cy + 8 * s, cx - 1.5 * s, cy + 5.5 * s, cx - 4.5 * s, cy + 8 * s, cx - 8 * s, cy + 5.5 * s)
    C(0.28, 0.34, 0.42)
    love.graphics.ellipse("fill", cx - 3 * s, cy, 1.5 * s, 2 * s)
    love.graphics.ellipse("fill", cx + 3 * s, cy, 1.5 * s, 2 * s)
    C(1.0, 0.72, 0.22)                                                                           -- llama (exterior)
    love.graphics.polygon("fill", cx, cy - 13.5 * s, cx + 3 * s, cy - 8 * s, cx, cy - 5.5 * s, cx - 3 * s, cy - 8 * s)
    C(1.0, 0.96, 0.6)                                                                            -- llama (interior)
    love.graphics.polygon("fill", cx, cy - 11.5 * s, cx + 1.4 * s, cy - 8 * s, cx, cy - 6.5 * s, cx - 1.4 * s, cy - 8 * s)

  elseif key == "brujas" then                   -- bruja con sombrero y nariz ganchuda
    C(0.66, 0.78, 0.55); love.graphics.circle("fill", cx, cy + 4 * s, 7.2 * s)                   -- cara
    C(0.42, 0.55, 0.34); love.graphics.setLineWidth(lw)
    love.graphics.circle("line", cx, cy + 4 * s, 7.2 * s)
    C(0.58, 0.68, 0.46)                                                                          -- nariz ganchuda
    love.graphics.polygon("fill", cx, cy + 3 * s, cx + 5 * s, cy + 5 * s, cx + 1 * s, cy + 6.5 * s)
    C(0.08, 0.12, 0.06); love.graphics.circle("fill", cx - 2.5 * s, cy + 3 * s, 1.6 * s)         -- ojo
    love.graphics.setLineWidth(math.max(1, 1.2 * s))
    love.graphics.arc("line", "open", cx - 1 * s, cy + 6.5 * s, 2 * s, math.pi * 1.15, math.pi * 1.85)  -- boca
    C(col[1] * 0.72, col[2] * 0.38, col[3] * 0.82)
    love.graphics.ellipse("fill", cx, cy - 2 * s, 12 * s, 2.8 * s)                               -- ala del sombrero
    C(col[1], col[2], col[3])
    love.graphics.polygon("fill", cx - 6.5 * s, cy - 2 * s, cx + 4.5 * s, cy - 2 * s, cx + 1 * s, cy - 11 * s, cx - 3 * s, cy - 13 * s)  -- cono doblado
    C(col[1] * 0.58, col[2] * 0.3, col[3] * 0.68)
    love.graphics.rectangle("fill", cx - 5.5 * s, cy - 3.6 * s, 9 * s, 1.8 * s)                  -- cinta
  end
  love.graphics.setLineWidth(1)
end

-- Botones de las 3 habilidades EQUIPADAS, en arco alrededor del joystick derecho
local function drawAbilityButtons()
  if game.state ~= "playing" or not game.player then return end
  local p = game.player
  local cd, eq = p.abilityCD or {}, p.equipped or {}
  for i = 1, #eq do
    local def = ABILITY_BY_KEY[eq[i]]
    if def then
      local bx, by, br = abilityButtonRect(i)
      local beast = def.key == "cabron" and p.beast   -- transformado: el botón muestra lo que queda de forma
      local remain = beast and math.max(0, beast.time) or cd[i] or 0
      local ready = not beast and remain <= 0
      love.graphics.setColor(0.05, 0.07, 0.07, 0.85)
      pxDisc(bx, by, br, 3)
      if ready then
        local pulse = 0.5 + 0.5 * math.sin((game.elapsed or 0) * 4 + i)
        love.graphics.setColor(def.color[1], def.color[2], def.color[3], 0.14 * pulse)
        pxDisc(bx, by, br + 3, 3)
      end
      drawBossFace(def.key, bx, by, br * 0.74, ready or beast)
      if not ready then
        local frac = beast and 1 - remain / beast.total or math.min(1, remain / (def.cooldown or 1))
        love.graphics.setColor(0.0, 0.0, 0.0, 0.60)
        UI.cooldown(bx, by, br - 2, frac)
        love.graphics.setFont(game.fonts.small)
        love.graphics.setColor(0.96, 0.98, 0.96, 0.95)
        love.graphics.printf(tostring(math.ceil(remain)), bx - br, by - 7, br * 2, "center")
      end
      love.graphics.setColor(def.color[1], def.color[2], def.color[3], ready and 0.95 or 0.45)
      pxRing(bx, by, br, 3, ready and 4 or 3)
      -- Evolucionada: aro dorado palpitante alrededor del botón
      if p.abilityEvolved and p.abilityEvolved[eq[i]] then
        local gp = 0.6 + 0.4 * math.sin((game.elapsed or 0) * 5 + i)
        love.graphics.setColor(1.0, 0.82, 0.25, 0.85 * gp)
        pxRing(bx, by, br + 4, 3, 3)
      end
    end
  end

  -- EMBESTIR: aparece solo mientras eres bestia
  local b = p.beast
  if b then
    local bx, by, br = beastDashButtonRect()
    local ready = b.dashCD <= 0 and b.morph <= 0
    local pulse = 0.5 + 0.5 * math.sin((game.elapsed or 0) * 8)
    if ready then
      love.graphics.setColor(1.0, 0.45, 0.20, 0.25 + 0.25 * pulse)
      pxDisc(bx, by, br + 6, 3)
    end
    love.graphics.setColor(ready and 0.78 or 0.40, ready and 0.34 or 0.18, ready and 0.18 or 0.12, 0.95)
    pxDisc(bx, by, br, 3)
    if game.beastSprites then
      local c = ready and 1 or 0.45
      love.graphics.setColor(c, c, c, 1)
      love.graphics.draw(game.beastSprites.icon, math.floor(bx - 30), math.floor(by - 30), 0, 1.5, 1.5)
    end
    if not ready then
      love.graphics.setColor(0, 0, 0, 0.55)
      UI.cooldown(bx, by, br - 2, math.min(1, b.dashCD / 1.6))
    end
    love.graphics.setColor(1.0, 0.55, 0.25, ready and 1 or 0.5)
    pxRing(bx, by, br, 3, 4)
    love.graphics.setFont(game.fonts.small)
    love.graphics.setColor(0, 0, 0, 0.8)
    love.graphics.printf("EMBESTIR", bx - 59, by - br - 21, 120, "center")
    love.graphics.setColor(1.0, 0.85, 0.65, ready and 1 or 0.6)
    love.graphics.printf("EMBESTIR", bx - 60, by - br - 22, 120, "center")
  end
end

local function pauseBtnRect()           -- botón de pausa en el HUD (esquina sup. der.)
  local width = screenDims()
  local sz = ui(38, 66)
  return width - sz - 12, 12, sz, sz
end

-- Placa del culillo, arriba a la izquierda (el morral va debajo)
local function hudFearRect() return 12, 12, ui(204, 240), ui(46, 50) end

local function drawHud()
  local width, height = screenDims()
  local fonts = game.fonts
  local elapsed = game.elapsed or 0
  local currentBoss
  for _, e in ipairs(game.enemies) do
    if e.isBoss then currentBoss = e; break end
  end

  -- 1. Vida del jefe, o el reloj
  if currentBoss then
    local barW = math.floor(clamp(width - ui(600, 640), 120, ui(360, 460)) / 2) * 2
    local barX, barY = math.floor(width / 2 - barW / 2 + 26), 34
    local c = currentBoss.color or { 1.0, 0.35, 0.40 }
    local face = game.bossAssets and game.bossAssets[(currentBoss.assetKey or "") .. "_face"]
    UI.frame("hud", barX - 68, 4, barW + 80, 54)
    if face then
      love.graphics.setColor(1, 1, 1)
      love.graphics.draw(face, barX - 58, 9, 0, 2, 2)
    end
    local name, subtitle = currentBoss.name or "", currentBoss.subtitle or ""
    UI.text(name, fonts.button:getWidth(name) > barW and fonts.small or fonts.button, barX, 21, barW, "left", c[1], c[2], c[3])
    local nameW = fonts.button:getWidth(name) + 14
    if fonts.badge:getWidth(subtitle) <= barW - nameW then                   -- en pantallas casi cuadradas no cabe
      UI.text(subtitle, fonts.badge, barX + nameW, 22, barW - nameW, "left", 0.86, 0.92, 0.92)
    end
    UI.bar(barX, barY, barW, 20, currentBoss.hp / currentBoss.maxHp, c[1], c[2], c[3])
  else
    UI.frame("hud", width / 2 - 66, 10, 132, 42)
    UI.icon("ic_reloj", width / 2 - 40, 31)
    UI.text(string.format("%02d:%02d", math.floor(elapsed / 60), math.floor(elapsed) % 60), fonts.hud, width / 2 - 24, 31, 80, "center")
  end

  -- 2. Culillo y, debajo, el morral: a la izquierda, para dejar libre el centro
  local x, y, w, h = hudFearRect()
  local fear = game.fear or 0
  local hi = fear >= 75
  local pulse = 0.5 + 0.5 * math.sin(elapsed * 6)
  UI.frame("hud", x, y, w, h, 1, hi and 0.62 + 0.38 * pulse or 1, hi and 0.62 + 0.38 * pulse or 1, 0.88)
  UI.icon(hi and "ic_miedo_alto" or "ic_miedo", x + 26, y + h / 2 + (hi and math.floor(pulse * 2) * 2 or 0))
  UI.text("Culillo", fonts.small, x + 48, y + 16, 120, "left")
  UI.text(fear .. "%", fonts.small, x + 48, y + 16, w - 60, "right", 1, hi and 0.55 or 0.94, hi and 0.5 or 0.84)
  local c = hi and { 0.94, 0.30, 0.30 } or { 0.71, 0.44, 0.90 }
  UI.bar(x + 48, y + h - 22, w - 60, 12, fear / 100, c[1], c[2], c[3])
  love.graphics.setColor(0.96, 0.69, 0.27)                                  -- desde aquí hay peligro
  love.graphics.rectangle("fill", x + 48 + math.floor((w - 60) * 0.75), y + h - 24, 2, 16)

  local p = game.player
  local stones, max = p.stones or 0, p.maxStones or 5
  local my = y + h + 4
  UI.frame("hud", x, my, w, 42, 1, 1, 1, 0.88)
  if (p.emptyPouchFlash or 0) > 0 then
    p.emptyPouchFlash = p.emptyPouchFlash - 0.016
    love.graphics.setColor(0.79, 0.19, 0.23, 0.55)
    love.graphics.rectangle("fill", x + 8, my + 8, w - 16, 26)
  end
  if p.arma == "yoyo" then                                                  -- no gasta: está en la mano o está volando
    local lista = Armas.lista(game.stones, p.arma)
    UI.icon("muni_yoyo", x + 24, my + 21, 2, 1, 1, 1, lista and 1 or 0.35)
    UI.text(lista and "Yoyo en la mano" or "Yoyo volando", fonts.small, x + 42, my + 20, w - 50, "left")
  else
    local full = stones >= max
    UI.text(stones .. "/" .. max, fonts.small, x, my + 17, w - 12, "right", full and 0.60 or 0.97, full and 0.92 or 0.94, full and 0.55 or 0.84)
    -- Las piedras se achican si el morral creció y ya no caben al doble
    local pitch = math.min(20, math.floor((w - 62) / max))
    local muni = Armas.datos[p.arma] and "muni_" .. Armas.datos[p.arma].art or "piedra"
    for i = 1, max do UI.icon(i <= stones and muni or "piedra_vacia", x + 10 + (i - 0.5) * pitch, my + 17, pitch >= 17 and 2 or 1) end
    if not full then UI.bar(x + 10, my + 28, w - 20, 8, (p.reloadTimer or 0) / (p.reloadInterval or 0.85), 0.62, 0.82, 0.78) end
  end

  -- 3. Oleada, junto a la pausa. Faltan = los que no han salido más los que siguen vivos
  local isBossWave = (game.wave or 1) % 5 == 0
  local total, done = game.enemiesTotal or 0, game.enemiesDefeated or 0
  local ww, wh = ui(150, 188), ui(66, 74)
  local wx, wy = pauseBtnRect() - ww - 8, 12
  local a = isBossWave and { 0.94, 0.38, 0.36 } or { 0.41, 0.79, 0.37 }
  UI.frame("hud", wx, wy, ww, wh, 1, 1, 1, 0.88)
  UI.icon(isBossWave and "ic_calavera" or infinito() > 0 and "ic_infinito" or "ic_luna", wx + 24, wy + 24)
  UI.text((isBossWave and "Jefe " or "Oleada ") .. (game.wave or 1), fonts.button, wx + 44, wy + 17, ww - 48, "left", 0.98, 0.86, 0.48)
  UI.text("Faltan " .. total - done, fonts.small, wx + 44, wy + ui(34, 38), ww - 48, "left", 0.86, 0.92, 0.90)
  UI.bar(wx + 10, wy + ui(46, 52), ww - 20, 12, done / math.max(1, total), a[1], a[2], a[3])

  -- 4. Anuncio de oleada
  local banner = (game.waveBannerTimer or 0) > 0 and not (game.tutorial and game.tutorial.step == 3)   -- ahí habla el tutorial
  if banner then
    local alpha = math.min(1.0, game.waveBannerTimer)
    local b = isBossWave and game.currentBossData
    if b then
      local bc = b.color or { 1.0, 0.35, 0.40 }
      local appear = clamp((3.6 - game.waveBannerTimer) / 0.4, 0, 1)
      local art = game.bossAssets and game.bossAssets[b.assetKey]
      local ay = math.floor(height * 0.30)
      if art then
        local aw, ah = art:getWidth() * 2, art:getHeight() * 2                -- al doble exacto
        local ax = math.floor(width / 2 - aw / 2)
        ay = ay + math.floor((1 - appear) ^ 2 * 60)
        UI.frame("panel", ax - 20, ay - 20, aw + 40, ah + 40, 1, 1, 1, alpha)
        love.graphics.setColor(1, 1, 1, alpha)
        love.graphics.draw(art, ax, ay, 0, 2, 2)
        UI.frame("cinta", width / 2 - 62, ay - 36, 124, 28, bc[1], bc[2], bc[3], alpha)
        UI.text("EL DURO", fonts.badge, width / 2 - 62, ay - 23, 124, "center", 1, 0.97, 0.88, alpha)
        ay = ay + ah + 14
      end
      UI.title(b.name, 0, ay, width, bc[1], bc[2], bc[3], alpha)
      UI.text(b.subtitle, fonts.button, 0, ay + 62, width, "center", 0.97, 0.94, 0.84, alpha)
      UI.text("\"" .. b.lore .. "\"", fonts.small, 0, ay + 88, width, "center", bc[1], bc[2], bc[3], alpha)
    else
      local bw, bh = 500, 132
      local bx, by = math.floor(width / 2 - bw / 2), math.floor(height * 0.33)
      UI.frame("panel", bx, by, bw, bh, 1, 1, 1, alpha)
      UI.title("OLEADA " .. game.wave, bx, by + 20, bw, 0.98, 0.85, 0.45, alpha)
      UI.text(infinito() > 0 and "Modo infinito: aguanta todo lo que puedas" or "Acaba con todos los espantos de la pesadilla", fonts.small, bx, by + 88, bw, "center", 0.90, 0.94, 0.94, alpha)
    end
  end

  -- 5. Aviso de miedo crítico
  if fear >= 90 and not currentBoss and not banner then
    UI.frame("boton_rojo", width / 2 - 150, 60, 300, 38, 1, 0.75 + 0.25 * pulse, 0.75 + 0.25 * pulse)
    UI.text("¡TE COME EL CULILLO!", fonts.button, width / 2 - 150, 77, 300, "center", 1, 0.90, 0.70 + 0.3 * pulse)
  end

  drawMinimap()

  if game.isMobile then
    -- Palancas flotantes: tenues en reposo, firmes bajo el pulgar
    local hintY = height - FLOAT_RADIUS - 24
    if game.leftTouch then drawJoystick(game.leftTouch.cx, game.leftTouch.cy, FLOAT_RADIUS, game.leftTouch.x, game.leftTouch.y)
    else drawJoystick(FLOAT_RADIUS + 24, hintY, FLOAT_RADIUS, 0, 0, 0.35) end
    if game.rightTouch then drawJoystick(game.rightTouch.cx, game.rightTouch.cy, FLOAT_RADIUS, game.rightTouch.x, game.rightTouch.y)
    else drawJoystick(width - FLOAT_RADIUS - 24, hintY, FLOAT_RADIUS, 0, 0, 0.35) end
  else
    local leftX, rightX, centerY, radius = joystickGeometry()
    drawJoystick(leftX, centerY, radius, game.moveInput.x, game.moveInput.y, 0.6)
    drawJoystick(rightX, centerY, radius, game.aimInput.x, game.aimInput.y, 0.6)
  end
  drawAbilityButtons()
end

-- Columna del menú, bajo el logo: SEGUIR (si hay partida), JUGAR, y La bodega | Bestiario
local function menuSlotRect(i)
  local w, h = ui(300, 344), ui(48, 62)
  return math.floor(math.max(24, screenDims() * 0.04)), 244 + (i - 1) * (h + 10), w, h
end
local function menuContinueRect() return menuSlotRect(1) end
local function menuPlayButtonRect() return menuSlotRect(game.savedRun and 2 or 1) end

-- Pantalla de dificultad: 3 cartas ilustradas, una al lado de la otra.
local function difficultyButtonRect(i)
  local width, height = screenDims()
  local gap = 18
  local cw = math.floor(math.min(ui(280, 336), (width - 40 - 2 * gap) / 3) / 2) * 2
  local ch = 384
  return math.floor(width / 2 + (i - 2) * (cw + gap) - cw / 2), math.floor(height * 0.25), cw, ch
end

-- Botón "Pa'l menú" (volver) en la esquina de la pantalla de dificultad.
local function difficultyBackRect()
  return 20, 16, ui(150, 186), ui(42, 60)
end

-- La pulpería: botón en el menú (esquina sup. izq.) y layout de la pantalla.
local function menuShopButtonRect()
  local x, y, w, h = menuSlotRect(game.savedRun and 3 or 2)
  return x, y, w / 2 - 5, h
end
-- 244 a la derecha: el sitio del bodeguero
local function pulperiaRowRect(i)
  local width = screenDims()
  local cw = math.max(math.min(ui(560, 740), width - 290), math.min(540, width - 48))
  return math.floor(math.max(24, math.min(width / 2 - cw / 2, width - 244 - cw))), 172 + (i - 1) * 100, cw, 92
end
local function pulperiaTabRect(i)
  local rx, _, rw = pulperiaRowRect(1)
  local w = math.floor((rw - 16) / #Tienda.pestanas)
  return rx + (i - 1) * (w + 8), 118, w, 46
end
local function pulperiaBuyRect(i)
  local rx, ry, rw, rh = pulperiaRowRect(i)
  local bw, bh = ui(130, 156), ui(48, 62)
  return rx + rw - bw - 16, ry + rh / 2 - bh / 2, bw, bh
end
local function pulperiaBackRect()
  return 20, 16, ui(150, 186), ui(42, 60)
end
local function menuBestiaryButtonRect()
  local x, y, w, h = menuShopButtonRect()
  return x + w + 10, y, w, h
end
local function bestiaryBackRect()
  return 20, 16, ui(150, 186), ui(42, 60)
end
local function bestiaryCardRect(i)
  local width, height = screenDims()
  local gap, gapY = 14, 10
  local cardW = math.floor(math.min(ui(280, 392), (width - 40 - 2 * gap) / 3))
  local y0 = math.floor(height * 0.17)
  local cardH = math.floor((height - y0 - gapY - 12) / 2)
  local c, r = (i - 1) % 3, math.floor((i - 1) / 3)
  return math.floor(width / 2 + (c - 1) * (cardW + gap) - cardW / 2), y0 + r * (cardH + gapY), cardW, cardH
end

local function isInsideRect(px, py, rx, ry, rw, rh)
  return px >= rx and px <= rx + rw and py >= ry and py <= ry + rh
end

-- ====================== PAUSA Y AJUSTES ======================
local function menuGearRect()           -- botón de ajustes en el menú (esquina sup. der.)
  local width = screenDims()
  local sz = ui(38, 66)
  return width - sz - 14, 14, sz, sz
end

local function pauseButtonRect(i)       -- 1 Reanudar, 2 Habilidades, 3 Ajustes, 4 Menú principal
  local width, height = screenDims()
  local bw, bh, gap = ui(264, 320), ui(48, 64), 10
  return math.floor(width / 2 - bw / 2), math.floor(height / 2 - ui(92, 120)) + (i - 1) * (bh + gap), bw, bh
end

local function settingsPanelRect()
  local width, height = screenDims()
  local pw = math.min(430, width - 40)
  local ph = ui(344, 408)
  return math.floor(width / 2 - pw / 2), math.floor(height / 2 - ph / 2), pw, ph
end

local function settingsSliderRect(i)    -- 1 Música, 2 Efectos
  local px, py, pw = settingsPanelRect()
  return px + 40, py + 122 + (i - 1) * 58, pw - 80, 8
end

local function settingsMuteRect()
  local px, py, pw, ph = settingsPanelRect()
  return px + 36, py + ph - ui(130, 160), pw - 72, ui(46, 60)
end

local function settingsBackRect()
  local px, py, pw, ph = settingsPanelRect()
  return px + 36, py + ph - ui(76, 92), pw - 72, ui(46, 60)
end

local function pauseGame()
  game.state = "paused"
  game.moveInput.x, game.moveInput.y = 0, 0
  game.aimInput.x, game.aimInput.y = 0, 0
  game.mouseFiring = false
  game.leftTouch, game.rightTouch = nil, nil
  game.touches = {}
  game.mouseJoysticks = {}
  game.activeMouseButton = nil
  game.uiCooldown = 0.2
  Audio.playSfx("clic")
end

local function openSettings(from)
  game.settingsReturn = from
  game.state = "settings"
  game.uiCooldown = 0.2
  Audio.playSfx("clic")
end

local function settingsSetFromX(key, vx)
  local i = (key == "music") and 1 or 2
  local tx, _, tw = settingsSliderRect(i)
  local v = clamp((vx - tx) / tw, 0, 1)
  if key == "music" then Audio.setMusicVol(v) else Audio.setSfxVol(v) end
end

-- Pantalla de selección de habilidades (caras de los jefes)
local function abilitiesPanelRect()
  local width, height = screenDims()
  local pw = math.min(560, width - 24)
  local ph = ui(444, 470)
  return math.floor(width / 2 - pw / 2), math.floor(height / 2 - ph / 2), pw, ph
end

local function abilityCellRect(i)       -- i: 1..6 (centro + radio de la cara)
  local px, py, pw = abilitiesPanelRect()
  local col = (i - 1) % 3
  local row = math.floor((i - 1) / 3)
  local cx = px + pw * (col + 0.5) / 3
  local cy = py + 148 + row * 126
  return cx, cy, 40
end

local function abilitiesBackRect()
  local px, py, pw, ph = abilitiesPanelRect()
  return math.floor(px + pw / 2 - 100), py + ph - ui(74, 86), 200, ui(46, 58)
end

local function openAbilities()
  game.state = "abilities"
  game.uiCooldown = 0.2
  Audio.playSfx("clic")
end

-- Equipa/desequipa una habilidad (solo si está desbloqueada; máximo 3 equipadas)
local function toggleEquip(key)
  local p = game.player
  if not p or not p.unlocked or not p.unlocked[key] then
    Audio.playSfx("no_listo"); return         -- bloqueada: no se puede
  end
  local eq = p.equipped
  for idx, k in ipairs(eq) do
    if k == key then
      table.remove(eq, idx); p.abilityCD = { 0, 0, 0 }; Audio.playSfx("clic"); return
    end
  end
  if #eq >= 3 then table.remove(eq, 1) end   -- lleno: intercambia (saca la más antigua y mete la nueva)
  table.insert(eq, key)
  p.abilityCD = { 0, 0, 0 }
  Audio.playSfx("clic")
end

-- Procesa un toque/clic sobre los overlays de pausa o ajustes. Devuelve true si lo consumió.
-- Vuelca los ajustes de audio al guardado (se llama al salir de Ajustes).
local function persistSettings()
  Save.data.musicVol = Audio.getMusicVol()
  Save.data.sfxVol = Audio.getSfxVol()
  Save.data.muted = Audio.isMuted()
  Save.write()
end

local function handleOverlayPress(vx, vy)
  if (game.uiCooldown or 0) > 0 then return true end   -- ignora el toque heredado tras cambiar de pantalla
  if game.state == "paused" then
    local x1, y1, w1, h1 = pauseButtonRect(1)
    if isInsideRect(vx, vy, x1, y1, w1, h1) then game.state = "playing"; game.uiCooldown = 0.2; Audio.playSfx("clic"); return true end
    local x2, y2, w2, h2 = pauseButtonRect(2)
    if isInsideRect(vx, vy, x2, y2, w2, h2) then openAbilities(); return true end
    local x3, y3, w3, h3 = pauseButtonRect(3)
    if isInsideRect(vx, vy, x3, y3, w3, h3) then openSettings("paused"); return true end
    local x4, y4, w4, h4 = pauseButtonRect(4)
    if isInsideRect(vx, vy, x4, y4, w4, h4) then game.state = "menu"; game.uiCooldown = 0.2; Audio.setScene("menu"); Audio.playSfx("clic"); return true end
    return true
  elseif game.state == "abilities" then
    for i = 1, #ABILITY_DEFS do
      local cx, cy, cr = abilityCellRect(i)
      if length(vx - cx, vy - cy) <= cr + 14 then toggleEquip(ABILITY_DEFS[i].key); return true end
    end
    local bx, by, bw, bh = abilitiesBackRect()
    if isInsideRect(vx, vy, bx, by, bw, bh) then game.state = "paused"; game.uiCooldown = 0.2; Audio.playSfx("clic"); return true end
    return true
  elseif game.state == "settings" then
    for _, key in ipairs({ "music", "sfx" }) do
      local i = (key == "music") and 1 or 2
      local tx, ty, tw, th = settingsSliderRect(i)
      if isInsideRect(vx, vy, tx - 14, ty - 22, tw + 28, th + 44) then
        game.sliderDrag = key
        settingsSetFromX(key, vx)
        return true
      end
    end
    local mx, my, mw, mh = settingsMuteRect()
    if isInsideRect(vx, vy, mx, my, mw, mh) then Audio.toggleMute(); game.uiCooldown = 0.2; Audio.playSfx("clic"); return true end
    local bx, by, bw, bh = settingsBackRect()
    if isInsideRect(vx, vy, bx, by, bw, bh) then persistSettings(); game.state = game.settingsReturn or "menu"; game.uiCooldown = 0.2; Audio.playSfx("clic"); return true end
    return true
  end
  return false
end

local function handleOverlayDrag(vx)
  if game.state == "settings" and game.sliderDrag then
    settingsSetFromX(game.sliderDrag, vx)
  end
end

local function drawPauseMenu()
  local width, height = screenDims()
  love.graphics.setColor(0.02, 0.03, 0.06, 0.66)
  love.graphics.rectangle("fill", 0, 0, width, height)
  local x1, y1, w1 = pauseButtonRect(1)
  local _, y4, _, h4 = pauseButtonRect(4)
  local pw, py = w1 + 92, y1 - 86
  UI.frame("panel", width / 2 - pw / 2, py, pw, y4 + h4 + 72 - py)
  UI.title("ESPÉRATE", 0, py + 26, width, 0.98, 0.85, 0.45)
  local items = { { "Seguir dándole", "verde", "ic_mano" }, { "Poderes", "morado", "ic_estrella" },
    { "Ajustes", "azul", "ic_ajustes" }, { "Pa'l menú", "gris", "ic_flecha" } }
  local mx, my = toVirtual(love.mouse.getPosition())
  for i, it in ipairs(items) do
    local x, y, w, h = pauseButtonRect(i)
    UI.button(x, y, w, h, it[1], game.fonts.button, it[2], not game.realMobile and isInsideRect(mx, my, x, y, w, h), it[3])
  end
  UI.text("Se guarda al comienzo de la oleada", game.fonts.small, x1 - 14, y4 + h4 + 28, w1 + 28, "center", 0.78, 0.84, 0.86)
end

local function drawSettings()
  local width, height = screenDims()
  love.graphics.setColor(0.02, 0.03, 0.06, 0.70)
  love.graphics.rectangle("fill", 0, 0, width, height)
  local px, py, pw, ph = settingsPanelRect()
  UI.frame("panel", px, py, pw, ph)
  UI.title("AJUSTES", px, py + 24, pw, 0.98, 0.85, 0.45)

  local mx, my = toVirtual(love.mouse.getPosition())
  local function over(x, y, w, h) return not game.realMobile and isInsideRect(mx, my, x, y, w, h) end
  local muted = Audio.isMuted()
  local vals = { Audio.getMusicVol(), Audio.getSfxVol() }
  local names, icons = { "Música", "Efectos" }, { "ic_musica", "ic_sonido" }
  for i = 1, 2 do
    local tx, ty, tw, th = settingsSliderRect(i)
    UI.icon(icons[i], tx + 14, ty - 20)
    UI.text(names[i], game.fonts.body, tx + 38, ty - 20, tw, "left")
    UI.text(math.floor(vals[i] * 100 + 0.5) .. "%", game.fonts.body, tx, ty - 20, tw, "right", 0.98, 0.85, 0.45)
    local c = muted and { 0.38, 0.42, 0.48 } or { 0.41, 0.79, 0.37 }
    UI.bar(tx, ty - 3, tw, 14, vals[i], c[1], c[2], c[3])
    UI.icon("joy_perilla", tx + tw * vals[i], ty + th / 2, 1)
  end

  local sx, sy, sw, sh = settingsMuteRect()
  UI.button(sx, sy, sw, sh, muted and "Sin sonido" or "Con sonido", game.fonts.button, muted and "rojo" or "azul", over(sx, sy, sw, sh), muted and "ic_mudo" or "ic_sonido")
  local bx, by, bw, bh = settingsBackRect()
  UI.button(bx, by, bw, bh, "Pa' atrás", game.fonts.button, "verde", over(bx, by, bw, bh), "ic_flecha")
end

-- Pantalla para ver y elegir las habilidades de los jefes
local function drawAbilitiesScreen()
  local width, height = screenDims()
  love.graphics.setColor(0.02, 0.03, 0.06, 0.70)
  love.graphics.rectangle("fill", 0, 0, width, height)
  local px, py, pw, ph = abilitiesPanelRect()
  UI.frame("panel", px, py, pw, ph)
  UI.title("PODERES", px, py + 22, pw, 0.98, 0.85, 0.45)

  local p = game.player
  UI.text("Toca pa' ponerte o quitarte  ·  " .. (p and p.equipped and #p.equipped or 0) .. "/3 activas",
    game.fonts.small, px, py + 82, pw, "center", 0.78, 0.84, 0.86)

  for i, def in ipairs(ABILITY_DEFS) do
    local cx, cy, cr = abilityCellRect(i)
    local unlocked = p and p.unlocked and p.unlocked[def.key]
    local equipped = false
    for _, k in ipairs(p and p.equipped or {}) do equipped = equipped or k == def.key end
    local c = equipped and def.color or (unlocked and { 0.62, 0.66, 0.70 } or { 0.34, 0.36, 0.42 })
    if equipped then
      love.graphics.setColor(c[1], c[2], c[3], 0.22)
      pxDisc(cx, cy, 54, 4)
    end
    UI.icon("medallon", cx, cy, 2, c[1], c[2], c[3])
    drawBossFace(def.key, cx, cy, cr, unlocked)
    if not unlocked then
      love.graphics.setColor(0.02, 0.03, 0.05, 0.6)
      pxDisc(cx, cy, cr + 2, 2)
      UI.icon("ic_candado", cx, cy)
    elseif equipped then
      UI.icon("ic_visto", cx + 32, cy - 32)
    end
    local l = unlocked and 1 or 0.55
    UI.text(def.name, game.fonts.small, cx - 80, cy + 58, 160, "center", 0.97 * l, 0.94 * l, 0.84 * l)
  end

  local mx, my = toVirtual(love.mouse.getPosition())
  local bx, by, bw, bh = abilitiesBackRect()
  UI.button(bx, by, bw, bh, "Pa' atrás", game.fonts.button, "verde", not game.realMobile and isInsideRect(mx, my, bx, by, bw, bh), "ic_flecha")
end

local function drawMenu()
  local width, height = screenDims()
  local t = game.menuTime or 0
  local mx, my = toVirtual(love.mouse.getPosition())
  UI.cover(game.cover, width, height, t, true)

  -- Luciérnagas
  if not game.menuFireflies then
    game.menuFireflies = {}
    for _ = 1, 18 do
      table.insert(game.menuFireflies, {
        x = love.math.random(), y = 0.45 + love.math.random() * 0.5,
        speed = 0.9 + love.math.random() * 1.5, seed = love.math.random() * 30,
      })
    end
  end
  for _, ff in ipairs(game.menuFireflies) do
    local fx = math.floor(((ff.x * width + math.sin(t * ff.speed + ff.seed) * 22) % width) / 2) * 2
    local fy = math.floor((ff.y * height + math.cos(t * ff.speed * 0.8 + ff.seed) * 16) / 2) * 2
    local glow = 0.5 + 0.5 * math.sin(t * 3.5 + ff.seed)
    love.graphics.setColor(0.85, 0.98, 0.40, 0.22 * glow)
    love.graphics.rectangle("fill", fx - 2, fy - 2, 6, 6)
    love.graphics.setColor(1.0, 1.0, 0.70, 0.85 * glow)
    love.graphics.rectangle("fill", fx, fy, 2, 2)
  end

  -- Logo, lema y mejor marca
  local colX, _, colW = menuSlotRect(1)
  if game.cover then
    local logo = game.cover.logo
    love.graphics.setColor(1, 1, 1, 1)
    love.graphics.draw(logo, math.floor(colX + colW / 2 - logo:getWidth()), 184 - logo:getHeight() * 2, 0, 2, 2)
  end
  local best = Save.data.bestWave or 0
  if width < 850 then                                  -- pantalla casi cuadrada: el texto cae sobre la luna
    love.graphics.setColor(0.02, 0.04, 0.07, 0.72)
    love.graphics.rectangle("fill", colX, 188, colW, 50)
  end
  UI.text("¿Sueños o no?", game.fonts.body, colX, best > 0 and 200 or 212, colW, "center", 0.86, 0.95, 0.92)
  if best > 0 then
    UI.text("Tu mejor vaina: Oleada " .. best, game.fonts.small, colX, 224, colW, "center", 0.98, 0.84, 0.38)
  end

  local function button(rect, label, font, color, icon)
    local x, y, w, h = rect()
    UI.button(x, y, w, h, label, font, color, not game.realMobile and isInsideRect(mx, my, x, y, w, h), icon)
  end
  if game.savedRun then
    button(menuContinueRect, (savedWave() > 30 and "INFINITO  ·  Oleada " or "SEGUIR  ·  Oleada ") .. savedWave(), game.fonts.button, "dorado")
  end
  button(menuPlayButtonRect, game.savedRun and "PARTIDA NUEVA" or "JUGAR AHORA", game.fonts.button, "verde")
  button(menuShopButtonRect, "La bodega", game.fonts.small, "rojo", "ic_locha")
  button(menuBestiaryButtonRect, "Bestiario", game.fonts.small, "morado", "ic_calavera")

  -- Guía rápida en una franja al pie
  local tips = {
    { game.isMobile and "Joystick izquierdo: mover" or "WASD: mover", 0.62, 0.92, 0.72 },
    { game.isMobile and "Joystick derecho: lanzar piedras" or "Clic: lanzar piedras", 0.62, 0.92, 0.72 },
    { "Que el culillo no llegue a 100%", 1.0, 0.62, 0.58 },
  }
  local font, total = game.fonts.small, 0
  local function measure()
    total = 0
    for _, tip in ipairs(tips) do total = total + font:getWidth(tip[1]) + 48 end
  end
  measure()
  if total > width then font = game.fonts.badge; measure() end
  while total > width and #tips > 1 do table.remove(tips); measure() end
  local fh = font:getHeight()
  local barH = fh + 14
  love.graphics.setColor(0.02, 0.04, 0.05, 0.78)
  love.graphics.rectangle("fill", 0, height - barH, width, barH)
  love.graphics.setFont(font)
  local tx = math.floor((width - total) / 2)
  for _, tip in ipairs(tips) do
    love.graphics.setColor(tip[2], tip[3], tip[4])
    love.graphics.rectangle("fill", tx + 14, math.floor(height - barH / 2 - 4), 8, 8)
    love.graphics.print(tip[1], tx + 32, math.floor(height - barH / 2 - fh / 2))
    tx = tx + font:getWidth(tip[1]) + 48
  end

  button(menuGearRect, "", game.fonts.small, "azul")
  local gx, gy, gw, gh = menuGearRect()
  UI.icon("ic_ajustes", gx + gw / 2, gy + gh / 2 - 2)
end

-- Pantalla de selección de dificultad: sale tras pulsar JUGAR AHORA y, al elegir,
-- arranca la animación de intro y luego el juego.
local function drawBackButton(rect)
  local x, y, w, h = rect()
  local mx, my = toVirtual(love.mouse.getPosition())
  UI.button(x, y, w, h, "Pa'l menú", game.fonts.small, "azul", not game.realMobile and isInsideRect(mx, my, x, y, w, h), "ic_flecha")
end

local function drawDifficulty()
  local width, height = screenDims()
  local mx, my = toVirtual(love.mouse.getPosition())
  UI.cover(game.cover, width, height, game.menuTime or 0)
  love.graphics.setColor(0.03, 0.05, 0.10, 0.45)
  love.graphics.rectangle("fill", 0, 0, width, height)

  local bx, _, bw = difficultyBackRect()
  local tx = width < 1000 and bx + bw + 8 or 0                 -- pantalla angosta: el título va al lado del botón
  UI.title("¿CÓMO LO QUIERES, PUES?", tx, height * (tx > 0 and 0.04 or 0.105), width - tx)
  local subY = tx > 0 and height * 0.04 + 82 or height * 0.105 + 66
  if game.savedRun then
    local msg = "¡Ojo! Si empiezas otra, se borra tu partida de la oleada " .. savedWave()
    UI.icon("ic_alerta", width / 2 - game.fonts.body:getWidth(msg) / 2 - 22, subY)
    UI.text(msg, game.fonts.body, 0, subY, width, "center", 1.0, 0.76, 0.40)
  else
    UI.text("Pícale a una vaina y arranca la pesadilla", game.fonts.body, 0, subY, width, "center", 0.84, 0.92, 0.94)
  end

  local frames = { "carta_movilidad", "carta_tactica", "carta_ofensiva" }
  local buttons = { "verde", "dorado", "rojo" }
  for i, dd in ipairs(DIFFICULTIES) do
    local x, y, w, h = difficultyButtonRect(i)
    local hov = not game.realMobile and isInsideRect(mx, my, x, y, w, h)
    local c = dd.color
    if hov then y = y - 6 end
    if hov or game.difficulty == dd.key then
      UI.frame("carta_sel", x - 4, y - 4, w + 8, h + 8, c[1], c[2], c[3], hov and 1 or 0.75)
    end
    UI.frame(frames[i], x, y, w, h)
    UI.text(dd.sub, game.fonts.body, x, y + 27, w, "center")

    -- Ilustración al doble, recortada a los lados si la carta es angosta
    local art = UI.img["dif_" .. dd.key]
    local aw = math.min(art:getWidth(), math.floor((w - 28) / 2))
    game.difQuad = game.difQuad or love.graphics.newQuad(0, 0, 1, 1, art:getDimensions())
    game.difQuad:setViewport(math.floor((art:getWidth() - aw) / 2), 0, aw, art:getHeight())
    local ax = math.floor(x + w / 2 - aw)
    love.graphics.setColor(0.05, 0.035, 0.06)
    love.graphics.rectangle("fill", ax - 2, y + 54, aw * 2 + 4, art:getHeight() * 2 + 4)
    love.graphics.setColor(1, 1, 1)
    love.graphics.draw(art, game.difQuad, ax, y + 56, 0, 2, 2)

    UI.title(dd.name:upper(), x + 20, y + 222, w - 40, c[1], c[2], c[3], 1, "MAJOMENO")
    love.graphics.setFont(game.fonts.small)
    love.graphics.setColor(0.90, 0.92, 0.90)
    love.graphics.printf(dd.desc, x + 24, y + 264, w - 48, "center")
    local bh = ui(40, 48)
    UI.button(x + 28, y + h - bh - 20, w - 56, bh, game.isMobile and "¡Dale!" or "¡Dale!  [" .. i .. "]", game.fonts.button, buttons[i], hov)
  end
  drawBackButton(difficultyBackRect)
end

-- La bodega: tienda de perks permanentes (se paga con lochas).
local function leaveToMenu()
  game.state = "menu"
  game.uiCooldown = 0.2
  Audio.setScene("menu")
  Audio.playSfx("clic")
end

local function pulperiaPress(x, y)
  if isInsideRect(x, y, pulperiaBackRect()) then leaveToMenu(); return end
  if (game.uiCooldown or 0) > 0 then return end
  for i = 1, #Tienda.pestanas do
    if isInsideRect(x, y, pulperiaTabRect(i)) then Tienda.pestana = i; Audio.playSfx("clic"); return end
  end
  for i, p in ipairs(Tienda.lista()) do
    if isInsideRect(x, y, pulperiaBuyRect(i)) then Audio.playSfx(Tienda.pulsa(p)); return end
  end
end

local function drawPulperia()
  local width, height = screenDims()
  local t = game.menuTime or 0
  local mx, my = toVirtual(love.mouse.getPosition())
  local bg = UI.img.fondo_bodega
  local bx0 = math.floor(math.min(width / 2 - bg:getWidth(), width - 1412))     -- 1412: borde derecho del bodeguero
  love.graphics.setColor(0.05, 0.035, 0.03)
  love.graphics.rectangle("fill", 0, 0, width, height)
  love.graphics.setColor(1, 1, 1)
  local by0 = height - bg:getHeight() * 2
  love.graphics.draw(bg, bx0, by0, 0, 2, 2)
  if bx0 > 0 then                                              -- pantalla ultra ancha: la pared sigue en espejo
    love.graphics.draw(bg, bx0, by0, 0, -2, 2)
    love.graphics.draw(bg, bx0 + bg:getWidth() * 4, by0, 0, -2, 2)
  end
  local pose = t % 3.7 < 0.15 and 4 or ({ 1, 2, 3, 2 })[math.floor(t * 2.5) % 4 + 1]    -- respira y a ratos parpadea
  love.graphics.draw(UI.img["tendero_" .. pose], bx0 + TENDERO_X * 2, by0 + TENDERO_Y * 2, 0, 2, 2)

  local rx0, _, rw0 = pulperiaRowRect(1)
  local left = math.max(rx0, 214)                              -- a la derecha del botón de volver
  local tw0 = rx0 + rw0 - left
  UI.title("LA BODEGA", left, 20, tw0)
  local money = "Tienes " .. (Save.data.lochas or 0) .. " lochas"
  UI.icon("ic_locha", left + tw0 / 2 - game.fonts.body:getWidth(money) / 2 - 22, 90)
  UI.text(money, game.fonts.body, left, 90, tw0, "center", 0.98, 0.90, 0.62)

  for i, tab in ipairs(Tienda.pestanas) do
    local x, y, w, h = pulperiaTabRect(i)
    UI.button(x, y, w, h, tab.nombre, game.fonts.button, i == Tienda.pestana and "dorado" or "azul",
      not game.realMobile and isInsideRect(mx, my, x, y, w, h), tab.icono)
  end

  local ranura = Tienda.pestanas[Tienda.pestana].ranura
  for i, p in ipairs(Tienda.lista()) do
    local rx, ry, rw, rh = pulperiaRowRect(i)
    local cost = Tienda.costo(p)
    local bx, by, bw, bh = pulperiaBuyRect(i)
    UI.frame("hud", rx, ry, rw, rh)
    UI.icon("tienda_" .. p.key, rx + 54, ry + rh / 2)
    local tx = rx + 96
    local tw = bx - tx - 10
    UI.text(p.name, game.fonts.button:getWidth(p.name) > tw - (p.max or 0) * 20 - 12 and game.fonts.small or game.fonts.button, tx, ry + 25, tw, "left", 0.98, 0.85, 0.45)
    for k = 1, p.max or 0 do UI.icon(k <= Tienda.nivel(p.key) and "pip_on" or "pip_off", bx - 22 - (p.max - k) * 20, ry + 25) end
    love.graphics.setFont(game.fonts.small)
    love.graphics.setColor(0.86, 0.89, 0.90)
    love.graphics.printf(p.desc, tx, ry + 40, tw, "left")
    local canBuy = cost and (Save.data.lochas or 0) >= cost
    local hov = (canBuy or not cost and ranura) and not game.realMobile and isInsideRect(mx, my, bx, by, bw, bh)
    if cost then
      UI.button(bx, by, bw, bh, canBuy and tostring(cost) or "Faltan " .. cost - (Save.data.lochas or 0),
        canBuy and game.fonts.button or game.fonts.small, canBuy and "dorado" or "gris", hov, "ic_locha")
    elseif not ranura then
      UI.button(bx, by, bw, bh, "Al tope", game.fonts.small, "gris", false, "ic_visto")
    elseif Tienda.puesto(ranura) == p.key then
      UI.button(bx, by, bw, bh, "Quitar", game.fonts.small, "verde", hov, "ic_visto")
    else
      UI.button(bx, by, bw, bh, ranura == "arma" and "Llevar" or "Ponerme", game.fonts.small, "azul", hov)
    end
  end
  drawBackButton(pulperiaBackRect)
end

-- Tajada 4: Bestiario — solo los 6 jefes (reusan su nombre y lore); se desbloquean al derrotarlos.
local function bestiaryList()
  local list = {}
  for _, b in ipairs(VENEZUELAN_BOSSES) do
    list[#list + 1] = { key = b.id, name = b.name, lore = b.lore or b.subtitle or "", boss = true }
  end
  return list
end

local function openBestiary()
  Audio.playSfx("clic")
  game.state = "bestiary"
  game.uiCooldown = 0.15
end

local function drawBestiary()
  local width, height = screenDims()
  UI.cover(game.cover, width, height, game.menuTime or 0)
  love.graphics.setColor(0.05, 0.03, 0.10, 0.62)
  love.graphics.rectangle("fill", 0, 0, width, height)

  local got = Save.data.bestiary or {}
  local unlocked = 0
  for _, b in ipairs(VENEZUELAN_BOSSES) do if got[b.id] then unlocked = unlocked + 1 end end
  UI.title("BESTIARIO", 0, height * 0.02, width, 0.90, 0.76, 1.0)
  UI.text("Derrota a cada jefe pa' llenar su ficha  ·  " .. unlocked .. "/" .. #VENEZUELAN_BOSSES, game.fonts.small,
    0, height * 0.02 + 64, width, "center", 0.85, 0.86, 0.95)

  for i, b in ipairs(VENEZUELAN_BOSSES) do
    local x, y, w, h = bestiaryCardRect(i)
    local open = got[b.id]
    UI.frame(open and "carta_supervivencia" or "carta_alcance", x, y, w, h, open and 1 or 0.55, open and 1 or 0.58, open and 1 or 0.66)
    UI.text(open and b.name or "¿...?", game.fonts.body, x, y + 27, w, "center", 1, open and 0.88 or 0.8, open and 0.55 or 0.85)
    -- Ventana de la ilustración: lo que quede entre la cabecera y el texto
    local lore = open and (b.lore or b.subtitle) or "Derrótalo pa' saber quién es"
    local _, lines = game.fonts.small:getWrap(lore, w - 48)
    local textH = math.max(2, #lines) * game.fonts.small:getHeight()
    local ax, ay, aw, ah = x + 22, y + 54, math.max(0, w - 44), math.max(0, h - 54 - textH - 28)
    love.graphics.setColor(0.04, 0.04, 0.07)
    love.graphics.rectangle("fill", ax, ay, aw, ah)
    local s = game.scale or 1
    love.graphics.setScissor(ax * s, ay * s, aw * s, ah * s)
    local art = game.bossAssets[b.assetKey]
    if open and art then
      local k = math.max(2, math.ceil(aw / art:getWidth()))
      love.graphics.setColor(1, 1, 1)
      love.graphics.draw(art, math.floor(ax + aw / 2 - art:getWidth() * k / 2), math.floor(ay + (ah - art:getHeight() * k) * 0.35), 0, k, k)
    elseif game.bossSprites[b.id] then                         -- todavía no lo vences: solo su sombra
      local im = game.bossSprites[b.id].walk[1]
      love.graphics.setColor(0.16, 0.20, 0.30)
      love.graphics.rectangle("fill", ax, ay, aw, ah)
      love.graphics.setColor(0.03, 0.04, 0.07)
      love.graphics.draw(im, math.floor(ax + aw / 2 - im:getWidth() / 2), math.floor(ay + ah - im:getHeight() + 14))
    end
    love.graphics.setScissor()
    love.graphics.setFont(game.fonts.small)
    love.graphics.setColor(0.90, 0.90, 0.92, open and 1 or 0.7)
    love.graphics.printf(lore, x + 24, y + h - textH - 23, w - 48, "center")
  end
  drawBackButton(bestiaryBackRect)
end

-- El niño del MIEDO: derrotado, se agacha ABRAZANDO LAS RODILLAS, con la cabeza
-- hundida sobre ellas, temblando de terror. Usa la ropa real del sprite del jugador.
-- (footX, footY) es el punto donde quedan los pies (posición del jugador).
-- Se usa dentro del mundo (la cámara le hace zoom en la derrota).
function drawScaredBoy(footX, footY, scale)
  local t = love.timer.getTime()
  -- Progreso de "agacharse": arranca 0.35s tras la derrota y tarda ~0.6s.
  local since = t - (game.gameOverAt or t)
  local ap = clamp((since - 0.35) / 0.6, 0, 1)
  ap = 1 - (1 - ap) * (1 - ap)           -- easeOut: se asienta suave
  -- Temblor en píxeles de mundo (visible aún con el zoom). Arranca al agacharse.
  local shX = (math.sin(t * 47) * 1.5 + math.sin(t * 71) * 0.7) * ap
  local shY = math.sin(t * 58) * 0.9 * ap
  local armSh = math.sin(t * 63) * 1.3 * ap   -- los brazos tiemblan un poco distinto
  -- "Se agacha": empieza estirado (de pie) y se pliega hacia la cuclilla.
  -- Con los pies fijos, al reducir la altura la cabeza baja -> lee como agacharse.
  local sx = scale * (0.84 + 0.16 * ap)
  local sy = scale * (1.30 - 0.30 * ap)

  -- Paleta tomada del sprite real del jugador (assets/player/boy_front.png):
  -- camisa blanca sin mangas, brazos desnudos, banda marrón cruzada, jeans azules.
  local outline = { 0.10, 0.09, 0.11 }
  local hairDk  = { 0.22, 0.13, 0.06 }
  local hair    = { 0.40, 0.26, 0.13 }
  local hairHi  = { 0.55, 0.38, 0.20 }
  local skin    = { 0.88, 0.69, 0.50 }
  local skinDk  = { 0.74, 0.50, 0.36 }
  local shirt   = { 0.90, 0.90, 0.94 }
  local shirtSh = { 0.74, 0.78, 0.82 }
  local strap   = { 0.42, 0.28, 0.15 }
  local pants   = { 0.32, 0.40, 0.58 }
  local pantsDk = { 0.20, 0.28, 0.42 }
  local shoe    = { 0.40, 0.27, 0.13 }
  local shoeHi  = { 0.54, 0.37, 0.19 }

  love.graphics.push()
  love.graphics.translate(footX + shX, footY + shY)
  love.graphics.scale(sx, sy)
  love.graphics.translate(0, -60)        -- los pies (y local +60) quedan en footY
  love.graphics.setLineJoin("bevel")

  -- Sombra de contacto (se afianza al asentarse)
  love.graphics.setColor(0, 0, 0, 0.38 * ap)
  pxDisc(0, 57, 36, 3, 7)

  -- Sprite pixel-art del niño acurrucado (el temblor shX/shY y el aplaste sx/sy siguen vivos).
  if game.scaredSprite then
    local spr = game.scaredSprite
    local sw, sh = spr:getWidth(), spr:getHeight()
    love.graphics.setColor(1, 1, 1, 1)
    love.graphics.draw(spr, 0, 58, 0, 1, 1, sw / 2, sh)
    love.graphics.setLineJoin("miter")
    love.graphics.pop()
    return
  end

  -- ===== Torso acurrucado (camisa blanca), detrás de las rodillas =====
  love.graphics.setColor(outline)
  love.graphics.ellipse("fill", 0, 8, 26, 28)
  love.graphics.setColor(shirt)
  love.graphics.ellipse("fill", 0, 8, 23, 25)
  love.graphics.setColor(shirtSh)
  love.graphics.ellipse("fill", 9, 12, 12, 19)      -- sombra del costado
  -- Banda marrón cruzada (la correa del morral) sobre la espalda encorvada
  love.graphics.setLineWidth(5)
  love.graphics.setColor(strap)
  love.graphics.line(-15, -4, 13, 20)
  love.graphics.setLineWidth(1)

  -- ===== Cabeza agachada apoyada en las rodillas (sobre todo cabello) =====
  love.graphics.setColor(outline)
  love.graphics.circle("fill", 0, -12, 15)
  love.graphics.setColor(hairDk)
  love.graphics.circle("fill", 0, -12, 13.5)
  love.graphics.setColor(hair)
  love.graphics.circle("fill", 0, -13.5, 12)
  love.graphics.setColor(hairHi)
  love.graphics.ellipse("fill", -4, -19, 6, 3)
  love.graphics.ellipse("fill", 5, -18, 4.5, 2.4)
  -- Orejas asomando a los lados
  love.graphics.setColor(skin)
  love.graphics.circle("fill", -13, -11, 2.8)
  love.graphics.circle("fill", 13, -11, 2.8)
  love.graphics.setColor(skinDk)
  love.graphics.circle("fill", -13, -10.5, 1.3)
  love.graphics.circle("fill", 13, -10.5, 1.3)
  -- Mechones en la nuca
  love.graphics.setColor(hairDk)
  love.graphics.polygon("fill", -12, -3, -7, -8, -4, -2)
  love.graphics.polygon("fill", 12, -3, 7, -8, 4, -2)

  -- ===== Rodillas levantadas al frente, espinillas y zapatos (jeans azules) =====
  -- Espinillas hacia los pies
  love.graphics.setColor(outline)
  love.graphics.rectangle("fill", -23, 26, 16, 30, 5, 5)
  love.graphics.rectangle("fill", 7, 26, 16, 30, 5, 5)
  love.graphics.setColor(pantsDk)
  love.graphics.rectangle("fill", -21, 26, 12, 28, 4, 4)
  love.graphics.rectangle("fill", 9, 26, 12, 28, 4, 4)
  love.graphics.setColor(pants)
  love.graphics.rectangle("fill", -20, 27, 6, 25, 3, 3)
  love.graphics.rectangle("fill", 10, 27, 6, 25, 3, 3)
  -- Zapatos marrones
  love.graphics.setColor(outline)
  love.graphics.ellipse("fill", -15, 56, 12, 7)
  love.graphics.ellipse("fill", 15, 56, 12, 7)
  love.graphics.setColor(shoe)
  love.graphics.ellipse("fill", -15, 55, 10, 5.5)
  love.graphics.ellipse("fill", 15, 55, 10, 5.5)
  love.graphics.setColor(shoeHi)
  love.graphics.ellipse("fill", -15, 53, 7, 2.6)
  love.graphics.ellipse("fill", 15, 53, 7, 2.6)
  -- Rodillas (encima de las espinillas)
  love.graphics.setColor(outline)
  love.graphics.ellipse("fill", -15, 16, 16, 16)
  love.graphics.ellipse("fill", 15, 16, 16, 16)
  love.graphics.setColor(pantsDk)
  love.graphics.ellipse("fill", -15, 16, 14, 14)
  love.graphics.ellipse("fill", 15, 16, 14, 14)
  love.graphics.setColor(pants)
  love.graphics.ellipse("fill", -15, 13, 11.5, 11)
  love.graphics.ellipse("fill", 15, 13, 11.5, 11)
  love.graphics.setColor(pants[1] + 0.10, pants[2] + 0.10, pants[3] + 0.10, 0.7)
  love.graphics.ellipse("fill", -15, 9, 6, 5)
  love.graphics.ellipse("fill", 15, 9, 6, 5)

  -- ===== Brazos DESNUDOS abrazando las rodillas: hombro -> afuera de la rodilla
  --       -> manos entrelazadas al frente de las espinillas =====
  love.graphics.setLineWidth(8)
  love.graphics.setColor(skinDk)
  love.graphics.line(-17, -1 + armSh, -27, 14 + armSh, -2, 24 + armSh)
  love.graphics.line(17, -1 - armSh, 27, 14 - armSh, 2, 24 - armSh)
  love.graphics.setLineWidth(6.5)
  love.graphics.setColor(skin)
  love.graphics.line(-17, -1 + armSh, -27, 14 + armSh, -2, 24 + armSh)
  love.graphics.line(17, -1 - armSh, 27, 14 - armSh, 2, 24 - armSh)
  love.graphics.setLineWidth(1)
  -- Manos entrelazadas al frente
  love.graphics.setColor(skin)
  love.graphics.circle("fill", -3, 24 + armSh * 0.4, 4.6)
  love.graphics.circle("fill", 3, 24 - armSh * 0.4, 4.6)
  love.graphics.setColor(skinDk)
  love.graphics.circle("fill", 0, 24.5, 1.6)

  love.graphics.setLineJoin("miter")
  love.graphics.pop()
end

-- Segundos desde que empezó la cinemática de derrota.
local function gameOverElapsed()
  return love.timer.getTime() - (game.gameOverAt or love.timer.getTime())
end

-- El AVISO de derrota: aparece con desvanecido DESPUÉS del zoom al personaje.
-- (El niño agachado y temblando es el personaje real en el campo; lo dibuja drawPlayer
--  dentro del mundo, y drawWorld le hace zoom.)
-- ====== TUTORIAL: dibujo contextual ======
local function tutorialSkipRect()
  local width = screenDims()
  return width - ui(104, 130), ui(86, 94), ui(92, 118), ui(30, 60)         -- debajo de la oleada y la pausa
end

local function drawTutorial()
  local tut = game.tutorial
  if not tut then return end
  local width, height = screenDims()
  local leftX, rightX, cy, r = joystickGeometry()
  local t = game.elapsed or 0
  local pulse = 0.5 + 0.5 * math.sin(t * 4)

  -- globo de texto (se mantiene dentro de la pantalla)
  local function speech(cx, ty, w, lines, accent)
    local bx = clamp(cx - w / 2, 6, width - w - 6)
    local lh = ui(20, 24)
    local h = 22 + #lines * lh
    UI.frame("hud", bx, ty, w, h)
    love.graphics.setFont(game.fonts.body)
    for i, ln in ipairs(lines) do
      love.graphics.setColor(0.96, 0.96, 0.95, 1)
      love.graphics.printf(ln, bx + 8, ty + 10 + (i - 1) * lh, w - 16, "center")
    end
  end

  -- joystick fantasma: "arrastra aquí"
  local function ghostStick(sx, sy, accent)
    local kx = sx + math.cos(t * 2.2) * r * 0.45
    local ky = sy + math.sin(t * 2.2) * r * 0.45
    love.graphics.setColor(accent[1], accent[2], accent[3], 0.14 + 0.14 * pulse)
    pxDisc(sx, sy, r + 6 * pulse, 4)
    love.graphics.setColor(accent[1], accent[2], accent[3], 0.55)
    pxRing(sx, sy, r, 4, 5)
    love.graphics.setColor(0.95, 0.96, 0.95, 0.9)
    pxDisc(kx, ky, r * 0.42, 4)
    love.graphics.setColor(accent[1], accent[2], accent[3], 0.9)
    pxRing(kx, ky, r * 0.42, 4, 4)
  end

  if tut.step == 1 then
    local acc = { 0.55, 0.88, 0.65 }
    ghostStick(leftX, cy, acc)
    speech(leftX, cy - r - ui(70, 80), ui(224, 280), { "Arrastra en esta mitad", "para MOVERTE" }, acc)
  elseif tut.step == 2 then
    local acc = { 0.98, 0.78, 0.35 }
    ghostStick(rightX, cy, acc)
    speech(rightX, cy - r - ui(70, 80), ui(248, 320), { "Arrastra en esta mitad para", "APUNTAR y LANZAR piedras" }, acc)
  elseif tut.step == 3 then
    local acc = { 0.95, 0.46, 0.50 }
    local x, y, w, h = hudFearRect()
    love.graphics.setColor(1, 1, 1)                                     -- flecha a la barra de miedo
    love.graphics.draw(UI.img.ic_flecha, x + w + 20 + math.floor(pulse * 2) * 2, y + h / 2, 0, 2, 2, 8, 8)
    speech(x + w + 44 + ui(170, 230), 160, ui(340, 460), { "Si el MIEDO se llena, te gana el culillo.", "¡Esquiva a los espantos!" }, acc)
  end

  -- botón Saltar
  local sx, sy, sw, sh = tutorialSkipRect()
  UI.button(sx, sy, sw, sh, "Saltar", game.fonts.small, "azul")
  love.graphics.setColor(1, 1, 1, 1)
end

-- ====== FINAL DEL JUEGO (victoria tras los 6 jefes) ======

local function victoryPanelRect()
  local width, height = screenDims()
  local pw, ph = ui(470, 520), ui(392, 424)
  return math.floor(width / 2 - pw / 2), math.floor(height / 2 - ph / 2), pw, ph
end

-- Dos botones apilados al pie del panel (táctiles).
local function victoryButtonRect(i)
  local px, py, pw, ph = victoryPanelRect()
  local bw, bh, gap = 310, ui(46, 58), 8
  return math.floor(px + pw / 2 - bw / 2), py + ph - 26 - bh - (2 - i) * (bh + gap), bw, bh
end

-- Escena del cuarto: Yefferson despierta al amanecer.
local function drawVictoryBedroom(a, wokeT, coverT)
  local width, height = screenDims()
  local woke = clamp(wokeT, 0, 1)
  local cover = clamp(coverT or 1, 0, 1)
  local OL = { 0.07, 0.05, 0.08, a }                         -- contorno oscuro común

  -- Pared y piso de madera con tablones
  love.graphics.setColor(0.13, 0.11, 0.15, a)
  love.graphics.rectangle("fill", 0, 0, width, height)
  local floorY = math.floor(height * 0.70)
  love.graphics.setColor(0.22, 0.16, 0.14, a)
  love.graphics.rectangle("fill", 0, floorY, width, height - floorY)
  love.graphics.setColor(0.28, 0.20, 0.17, a)
  love.graphics.rectangle("fill", 0, floorY, width, 5)                            -- zócalo
  love.graphics.setColor(0.10, 0.08, 0.08, a * 0.45)
  for i = 1, 7 do love.graphics.rectangle("fill", math.floor(width * i / 8), floorY + 5, 2, height - floorY) end

  -- Ventana (arriba a la derecha): amanecer, crucetas, repisa y haz de luz
  local ww, wh = math.floor(width * 0.22), math.floor(height * 0.30)
  local wx, wy = math.floor(width * 0.62), math.floor(height * 0.12)
  pxFrame(wx - 7, wy - 7, ww + 14, wh + 14, { 0.32, 0.23, 0.19, a }, OL, { 0.44, 0.31, 0.24, a })  -- marco
  love.graphics.setColor(1.0, 0.87, 0.55, a)
  love.graphics.rectangle("fill", wx, wy, ww, math.floor(wh * 0.5))               -- cielo alto
  love.graphics.setColor(0.99, 0.65, 0.33, a)
  love.graphics.rectangle("fill", wx, wy + math.floor(wh * 0.5), ww, math.ceil(wh * 0.5))  -- cielo cálido
  local sux, suy = wx + ww * 0.5, wy + wh * 0.58
  love.graphics.setColor(1.0, 0.95, 0.70, a * 0.45); pxDisc(sux, suy, 24, 3)       -- halo del sol
  love.graphics.setColor(1.0, 0.98, 0.80, a);        pxDisc(sux, suy, 15, 3)       -- sol
  love.graphics.setColor(0.18, 0.13, 0.14, a)                                      -- crucetas
  love.graphics.rectangle("fill", math.floor(wx + ww / 2 - 1), wy, 3, wh)
  love.graphics.rectangle("fill", wx, math.floor(wy + wh / 2 - 1), ww, 3)
  pxFrame(wx - 12, wy + wh + 7, ww + 24, 11, { 0.34, 0.25, 0.21, a }, OL)          -- repisa
  love.graphics.setColor(1.0, 0.84, 0.48, 0.10 * a)                                -- haz de luz
  love.graphics.polygon("fill", wx, wy + wh, wx + ww, wy + wh, width * 0.52, height, width * 0.10, height)

  -- Cama (vista 3/4, cabecera a la izquierda)
  local bw, bh = math.floor(width * 0.42), math.floor(height * 0.16)
  local bx, by = math.floor(width * 0.27), math.floor(height * 0.50)
  love.graphics.setColor(OL)
  love.graphics.rectangle("fill", bx + 8, by + bh, 13, 24)                         -- patas
  love.graphics.rectangle("fill", bx + bw - 21, by + bh, 13, 24)
  pxFrame(bx - 2, by - math.floor(bh * 0.55), 26, math.floor(bh * 1.55), { 0.36, 0.24, 0.18, a }, OL, { 0.48, 0.33, 0.24, a })  -- cabecera
  pxFrame(bx, by + math.floor(bh * 0.42), bw, math.floor(bh * 0.62), { 0.30, 0.20, 0.16, a }, OL, { 0.40, 0.28, 0.22, a })       -- base
  pxFrame(bx + 18, by + math.floor(bh * 0.12), bw - 22, math.floor(bh * 0.42), { 0.84, 0.82, 0.78, a }, OL)                       -- colchón
  pxFrame(bx + 14, by + math.floor(bh * 0.04), math.floor(bw * 0.28), math.floor(bh * 0.34), { 0.95, 0.94, 0.90, a }, OL, { 1.0, 1.0, 0.98, a })  -- almohada (bajo la cabeza)

  -- Yefferson en la cama. Acostado: la cabeza descansa en la almohada y el cuerpo es un
  -- BULTO de sábana con volumen (hombro, cadera, rodillas, pies). Al despertar se incorpora.
  local bedBoy = game.pajamaSprite or (game.playerSprites and game.playerSprites.front)
  local function sstep(e0, e1, x) local t = clamp((x - e0) / (e1 - e0), 0, 1); return t * t * (3 - 2 * t) end
  local lyingA = a * (1 - sstep(0.15, 0.78, woke))                                -- visible mientras duerme
  local sitA   = a * sstep(0.22, 0.88, woke)                                      -- visible al despertar

  local headX   = bx + math.floor(bw * 0.18)
  local bottomY = by + math.floor(bh * 0.95)                                      -- borde frontal de la cama
  local topRef  = by + math.floor(bh * 0.30)                                      -- nivel de sábana plana
  local bodyX0  = bx + math.floor(bw * 0.26)
  local bodyX1  = bx + math.floor(bw * 0.97)

  -- ===== ACOSTADO =====
  if lyingA > 0.01 then
    local function bump(t, c, wdt, hgt) local d = (t - c) / wdt; return hgt * math.max(0, 1 - d * d) end
    local peak = bh * 0.55
    local cell = 3
    local wlen = bodyX1 - bodyX0
    for sx = bodyX0, bodyX1, cell do
      local t = (sx - bodyX0) / wlen
      local prof = 0.32
        + bump(t, 0.09, 0.14, 0.60)   -- hombro
        + bump(t, 0.48, 0.18, 0.30)   -- cadera
        + bump(t, 0.74, 0.11, 0.44)   -- rodillas
        + bump(t, 0.94, 0.06, 0.24)   -- pies
      prof = math.min(prof, 1.0)
      local reach = clamp((cover - (1 - t) * 0.5) / 0.5, 0, 1)                    -- la sábana sube de los pies a la cabeza
      local hgt = math.floor(peak * prof * (0.22 + 0.78 * reach))
      local colTop = topRef - hgt
      love.graphics.setColor(0.42, 0.48, 0.68, lyingA)                            -- sábana
      love.graphics.rectangle("fill", math.floor(sx), colTop, cell, bottomY - colTop)
      love.graphics.setColor(0.56, 0.62, 0.82, lyingA)                            -- cresta iluminada
      love.graphics.rectangle("fill", math.floor(sx), colTop, cell, 3)
    end
    love.graphics.setColor(0.28, 0.33, 0.50, lyingA)                              -- sombra del borde frontal
    love.graphics.rectangle("fill", bodyX0, bottomY - 4, wlen, 4)
    -- Cabeza descansando en la almohada (solo la cabeza del sprite)
    if bedBoy then
      local iw, ih = bedBoy:getDimensions()
      local hf = 0.26
      local q = love.graphics.newQuad(0, 0, iw, ih * hf, iw, ih)
      local hsc = (bh * 0.42) / (ih * hf)
      love.graphics.setColor(1, 1, 1, lyingA)
      love.graphics.draw(bedBoy, q, headX, by + bh * 0.2, 0, hsc, hsc, iw / 2, ih * hf)
    end
    if woke < 0.5 then
      love.graphics.setFont(game.fonts.title)
      love.graphics.setColor(0.75, 0.80, 0.95, lyingA * (1 - woke * 2))
      love.graphics.print("z Z", headX + bw * 0.10, by - bh * 0.4)
    end
  end

  -- ===== DESPIERTO: se incorpora (pijama) y la sábana queda en el regazo =====
  if sitA > 0.01 and bedBoy then
    local iw, ih = bedBoy:getDimensions()
    local visFrac = 0.40 + woke * 0.26
    local q = love.graphics.newQuad(0, 0, iw, ih * visFrac, iw, ih)
    local sc = (bh * 1.5) / ih
    local cutY = by + bh * 0.30
    love.graphics.setColor(1, 1, 1, sitA)
    love.graphics.draw(bedBoy, q, bx + bw * 0.26, cutY, 0, sc, sc, iw / 2, ih * visFrac)
    pxFrame(bx + math.floor(bw * 0.28), by + math.floor(bh * 0.30), math.floor(bw * 0.70), math.floor(bh * 0.66),
      { 0.40, 0.46, 0.68, sitA }, { 0.07, 0.05, 0.08, sitA }, { 0.56, 0.62, 0.82, sitA })
  end
  love.graphics.setFont(game.fonts.body)
  love.graphics.setColor(1.0, 0.92, 0.72, a * clamp(woke * 2, 0, 1))
  love.graphics.printf("Amaneció. La pesadilla terminó.", 0, height * 0.86, width, "center")
end

local function drawVictory()
  local width, height = screenDims()
  local vt = (game.victory and game.victory.t) or 0
  local DAWN0, DAWN1, ROOM0, PANEL0 = 0.3, 3.2, 3.9, VICTORY_PANEL_AT

  -- 1) Amanecer sobre el campo congelado (los espantos se disuelven en la luz)
  if vt < ROOM0 then
    local dawn = clamp((vt - DAWN0) / (DAWN1 - DAWN0), 0, 1)
    love.graphics.setColor(1.0, 0.78, 0.42, 0.82 * dawn)
    love.graphics.rectangle("fill", 0, 0, width, height)
    local flash = clamp(1 - vt / 0.6, 0, 1)
    if flash > 0 then
      love.graphics.setColor(1, 1, 1, flash)
      love.graphics.rectangle("fill", 0, 0, width, height)
    end
    local sunY = height * (0.98 - dawn * 0.58)
    love.graphics.setColor(1.0, 0.90, 0.55, 0.22 * dawn)
    love.graphics.circle("fill", width / 2, sunY, 72 + dawn * 28)
    love.graphics.setColor(1.0, 0.96, 0.72, 0.92 * dawn)
    love.graphics.circle("fill", width / 2, sunY, 34 + dawn * 10)
    love.graphics.setFont(game.fonts.title)
    love.graphics.setColor(0.24, 0.17, 0.10, clamp((vt - 1.6) / 1.0, 0, 1))
    love.graphics.printf("Venciste la pesadilla", 0, height * 0.28, width, "center")
    if vt >= DAWN1 then                                                          -- fundido a negro
      love.graphics.setColor(0, 0, 0, clamp((vt - DAWN1) / (ROOM0 - DAWN1), 0, 1))
      love.graphics.rectangle("fill", 0, 0, width, height)
    end
  end

  -- base negra estable para cuarto + resumen
  if vt >= ROOM0 then
    love.graphics.setColor(0, 0, 0, 1)
    love.graphics.rectangle("fill", 0, 0, width, height)
  end

  -- 2) El cuarto: video del final (o cuarto procedural de respaldo si no hay video)
  if vt >= ROOM0 and vt < PANEL0 then
    local v = game.victoryVideo
    if v and v ~= false then
      local vw, vh = v:getWidth(), v:getHeight()
      local s = math.max(width / vw, height / vh)              -- cubrir toda la pantalla
      love.graphics.setColor(1, 1, 1, 1)
      love.graphics.draw(v, (width - vw * s) / 2, (height - vh * s) / 2, 0, s, s)
    else
      local appear = clamp((vt - ROOM0) / 0.5, 0, 1)
      local coverT = clamp((vt - ROOM0 - 0.3) / 1.1, 0, 1)
      local wokeT  = clamp((vt - ROOM0 - 1.7) / 1.3, 0, 1)
      drawVictoryBedroom(appear, wokeT, coverT)
    end
  end

  -- 3) Resumen: los 6 espantos vencidos, medalla, bono y botones
  if vt >= PANEL0 then
    local a = clamp((vt - PANEL0) / 0.5, 0, 1)
    local px, py, pw, ph = victoryPanelRect()
    UI.frame("panel", px, py, pw, ph, 1, 1, 1, a)
    UI.title("¡DESPERTASTE!", px, py + 22, pw, 1, 0.86, 0.42, a)
    UI.text("Venciste a los 6 espantos de la pesadilla", game.fonts.small, px, py + 86, pw, "center", 0.84, 0.90, 0.92, a)
    for i, def in ipairs(ABILITY_DEFS) do
      if a >= 1 then drawBossFace(def.key, math.floor(px + pw / 2 + (i - 3.5) * 66), py + 134, 40, true) end
    end
    local label = "Vencedor de la pesadilla"
    UI.icon("ic_medalla", px + pw / 2 - game.fonts.body:getWidth(label) / 2 - 20, py + 194, 2, 1, 1, 1, a)
    UI.text(label, game.fonts.body, px, py + 194, pw, "center", 0.98, 0.86, 0.42, a)
    local secs = math.floor(game.elapsed or 0)
    UI.text(string.format("Oleada %d   ·   %02d:%02d   ·   %s   ·   +%d lochas", game.wave or 30, math.floor(secs / 60), secs % 60,
      curDiff().name, game.lochasGanadas or 0), game.fonts.small, px, py + 226, pw, "center", 0.84, 0.90, 0.92, a)

    local mx, my = toVirtual(love.mouse.getPosition())
    for i, it in ipairs({ { "Modo infinito", "morado", "ic_infinito" }, { "Volver al menú", "azul", "ic_flecha" } }) do
      local bx, by, bw, bh = victoryButtonRect(i)
      UI.button(bx, by, bw, bh, it[1], game.fonts.button, it[2], not game.realMobile and isInsideRect(mx, my, bx, by, bw, bh), it[3], a)
    end
  end

  -- pista para saltar la cinemática
  if vt < PANEL0 then
    love.graphics.setFont(game.fonts.small)
    love.graphics.setColor(1, 1, 1, 0.42)
    love.graphics.printf("toca para continuar", 0, height - 28, width, "center")
  end
  love.graphics.setColor(1, 1, 1, 1)
end

local function gameOverPanelRect()
  local width, height = screenDims()
  local pw, ph = ui(480, 510), ui(352, 392)
  local side = game.player and game.player.x > game.worldWidth / 2 and 0.34 or 0.66   -- al otro lado llora Yefferson
  return math.floor(clamp(width * side - pw / 2, 8, math.max(8, width - pw - 8))), math.floor(height / 2 - ph / 2), pw, ph
end

local function gameOverButtonRect(i)    -- 1 Otra vez (arriba, ancho), 2 La bodega, 3 Menú
  local px, py, pw, ph = gameOverPanelRect()
  local bh, gap = ui(46, 60), 8
  local x, w, y = px + 30, pw - 60, py + ph - 26 - bh
  if i == 1 then return x, y - gap - bh, w, bh end
  local half = math.floor((w - gap) / 2)
  return x + (i - 2) * (half + gap), y, half, bh
end

-- Los botones responden cuando el aviso ya se ve entero
local function gameOverPress(x, y)
  if gameOverElapsed() < 1.8 then return end
  for i = 1, 3 do
    local bx, by, bw, bh = gameOverButtonRect(i)
    if isInsideRect(x, y, bx, by, bw, bh) then
      if i == 1 then resetGame() else leaveToMenu() end
      if i == 2 then game.state = "pulperia" end
      return
    end
  end
end

local function drawGameOver()
  local width, height = screenDims()
  local bData = game.lastBossData

  -- Desvanecido de entrada del aviso (tras ~1.2s de zoom + agacharse + temblar)
  local a = clamp((gameOverElapsed() - 1.2) / 0.6, 0, 1)
  a = 1 - (1 - a) * (1 - a)                 -- easeOut
  if a <= 0 then return end                 -- aún se ve solo la cinemática

  love.graphics.setColor(0, 0, 0, 0.35 * a)
  love.graphics.rectangle("fill", 0, 0, width, height)

  local rise = math.floor((1 - a) * 14)      -- el panel sube un poco al aparecer
  local px, py, pw, ph = gameOverPanelRect()
  py = py + rise
  UI.frame("panel", px, py, pw, ph, 1, 1, 1, a)
  UI.title("SE ACABÓ LA VAINA", px + 20, py + 24, pw - 40, 1.0, 0.45, 0.42, a)

  local cy, step = py + 98, ui(26, 29)
  UI.text(bData and "Te agarró " .. bData.name or "Te ganó el culillo", game.fonts.body, px, cy, pw, "center", 0.97, 0.94, 0.84, a)
  local secs = math.floor(game.elapsed or 0)
  UI.text(string.format("Oleada %d   ·   %02d:%02d   ·   %s", game.wave or 1, math.floor(secs / 60), secs % 60, curDiff().name),
    game.fonts.small, px, cy + step, pw, "center", 0.72, 0.82, 0.84, a)
  if game.newRecord then
    UI.text("¡Récord nuevo, qué arrecho!", game.fonts.small, px, cy + step * 2, pw, "center", 0.98, 0.82, 0.30, a)
  elseif (Save.data.bestWave or 0) > 0 then
    UI.text("Tu mejor: Oleada " .. Save.data.bestWave, game.fonts.small, px, cy + step * 2, pw, "center", 0.66, 0.74, 0.78, a)
  end
  if (game.lochasGanadas or 0) > 0 then
    local msg = "+" .. game.lochasGanadas .. " lochas"
    UI.icon("ic_locha", px + pw / 2 - game.fonts.body:getWidth(msg) / 2 - 20, cy + step * 3 + 4, 2, 1, 1, 1, a)
    UI.text(msg, game.fonts.body, px, cy + step * 3 + 4, pw, "center", 0.98, 0.86, 0.35, a)
  end

  local mx, my = toVirtual(love.mouse.getPosition())
  local items = { { game.isMobile and "Otra vez, pues" or "Otra vez, pues  [R]", "verde" }, { "La bodega", "dorado" }, { "Pa'l menú", "azul" } }
  for i, it in ipairs(items) do
    local bx, by, bw, bh = gameOverButtonRect(i)
    UI.button(bx, by + rise, bw, bh, it[1], game.fonts.button, it[2], not game.realMobile and isInsideRect(mx, my, bx, by, bw, bh), nil, a)
  end
end

local function upgradeCardRect(index)
  local width, height = screenDims()
  local gap = 18
  local cardW = math.floor(math.min(ui(280, 336), (width - 40 - 2 * gap) / 3) / 2) * 2
  local cardH = 384
  return math.floor(width / 2 + (index - 2) * (cardW + gap) - cardW / 2), math.floor(height * 0.22), cardW, cardH
end

local function rerollButtonRect()
  local width, height = screenDims()
  local rw, rh = ui(230, 280), ui(40, 58)
  return math.floor(width / 2 - rw / 2), height - ui(98, 104), rw, rh
end

-- Cómo se ve la carta de cada categoría
local UPGRADE_STYLE = {
  ["HABILIDAD DE JEFE"] = { label = "Poder de jefe", frame = "jefe", button = "dorado", color = { 1.00, 0.84, 0.25 } },
  MUNICION = { label = "Munición", frame = "municion", button = "dorado", color = { 0.85, 0.72, 0.45 } },
  OFENSIVA = { label = "Ofensiva", frame = "ofensiva", button = "rojo", color = { 0.95, 0.32, 0.30 } },
  CADENCIA = { label = "Cadencia", frame = "cadencia", button = "azul", color = { 0.30, 0.82, 0.95 } },
  MOVILIDAD = { label = "Movilidad", frame = "movilidad", button = "verde", color = { 0.40, 0.92, 0.55 } },
  POTENCIA = { label = "Potencia", frame = "potencia", button = "dorado", color = { 1.00, 0.58, 0.18 } },
  SUPERVIVENCIA = { label = "Supervivencia", frame = "supervivencia", button = "morado", color = { 0.86, 0.46, 0.95 } },
  ALCANCE = { label = "Alcance", frame = "alcance", button = "azul", color = { 0.38, 0.72, 1.00 } },
  TACTICA = { label = "Táctica", frame = "tactica", button = "dorado", color = { 0.98, 0.80, 0.28 } },
}

local function drawUpgradeMenu()
  local width, height = screenDims()
  local mx, my = toVirtual(love.mouse.getPosition())
  local T = love.timer.getTime()
  local options = game.upgradeOptions or {}
  if game.dealt ~= options then game.dealt, game.dealtAt = options, T end    -- cartas nuevas: se reparten
  love.graphics.setColor(0.02, 0.03, 0.06, 0.74)
  love.graphics.rectangle("fill", 0, 0, width, height)

  local wasBoss = (game.wave or 1) % 5 == 0
  local ty = math.floor(height * 0.06)
  if wasBoss then UI.title("¡ACABASTE CON EL DURO!", 0, ty, width, 1.0, 0.45, 0.45)
  else UI.title("¡OLEADA " .. (game.wave or 1) .. " RESUELTA!", 0, ty, width) end
  UI.text("Escoge una bendición pa' la próxima oleada", game.fonts.body, 0, ty + 68, width, "center", 0.86, 0.93, 0.94)

  for i, opt in ipairs(options) do
    local x, y, w, h = upgradeCardRect(i)
    local st = UPGRADE_STYLE[opt.category]
    local boss, c = opt.isBossSkill, opt.isBossSkill and opt.color or st.color
    local hov = not game.realMobile and isInsideRect(mx, my, x, y, w, h)
    local k = clamp((T - game.dealtAt - (i - 1) * 0.09) / 0.28, 0, 1)
    y = y + math.floor((1 - k) ^ 2 * (height - y)) - (hov and 6 or 0)

    if hov or boss then
      local pulse = boss and 0.65 + 0.35 * math.sin(T * 3) or 1
      UI.frame("carta_sel", x - 4, y - 4, w + 8, h + 8, c[1], c[2], c[3], pulse)
    end
    UI.frame("carta_" .. st.frame, x, y, w, h)
    UI.text(st.label, game.fonts.small, x, y + 27, w, "center")

    -- Dibujo de la mejora sobre su medallón
    local cx, cy = math.floor(x + w / 2), y + 108
    local bob = math.floor(math.sin(T * 2 + i) * 1.5 + 0.5) * 2
    if boss then UI.icon("medallon_jefe", cx, cy)
    else UI.icon("medallon", cx, cy, 2, c[1], c[2], c[3]) end
    UI.icon("mej_" .. opt.id, cx, cy + bob)

    -- Nombre en una línea (con la letra más grande que quepa) y gemas de nivel
    local name = opt.baseName or opt.name
    local nameFont = game.fonts.button:getWidth(name) <= w - 56 and game.fonts.button
      or game.fonts.small:getWidth(name) <= w - 36 and game.fonts.small or game.fonts.badge
    UI.text(name, nameFont, x + 14, y + 174, w - 28, "center",
      boss and 1.0 or 0.99, boss and 0.86 or 0.95, boss and 0.45 or 0.84)
    if opt.level then UI.pips(cx, y + 199, opt.level, opt.maxLevel)
    else UI.text("LEGENDARIA", game.fonts.badge, x, y + 199, w, "center", c[1], c[2], c[3]) end

    local bh = ui(38, 48)
    local _, lines = game.fonts.hud:getWrap(opt.desc, w - 52)
    local tall = 212 + #lines * game.fonts.hud:getHeight() > h - bh - 22
    love.graphics.setFont(tall and game.fonts.small or game.fonts.hud)
    love.graphics.setColor(0.88, 0.91, 0.91)
    love.graphics.printf(opt.desc, x + 26, y + 212, w - 52, "center")
    UI.button(x + 28, y + h - bh - 18, w - 56, bh, game.isMobile and "Agarrar" or "Agarrar  [" .. i .. "]", game.fonts.button, st.button, hov)
  end

  if (game.rerollsLeft or 0) > 0 then
    local x, y, w, h = rerollButtonRect()
    UI.button(x, y, w, h, "Otras cartas (" .. game.rerollsLeft .. ")" .. ui("  [R]", ""), game.fonts.small, "azul",
      not game.realMobile and isInsideRect(mx, my, x, y, w, h), "ic_dado")
  end
  UI.text(ui("Pícale al [1], [2] o [3], o dale clic a la que quieras", "Toca la que quieras"), game.fonts.small, 0, height - 24, width, "center", 0.70, 0.78, 0.82)
end

function love.load()
  love.graphics.setDefaultFilter("nearest", "nearest")
  love.math.setRandomSeed(os.time())
  local osname = love.system and love.system.getOS() or "Unknown"
  game.realMobile = (osname == "Android" or osname == "iOS")  -- plataforma real
  game.isMobile = game.realMobile                             -- vista actual (F2 la alterna en PC)
  if game.realMobile then love.window.setFullscreen(true, "desktop") end  -- pantalla completa inmersiva: oculta las barras de Android
  updateScale()
  loadFonts()

  Audio.init()

  -- Progreso guardado: ajustes, dificultad y mejor récord
  Save.load()
  if Save.data.musicVol then Audio.setMusicVol(Save.data.musicVol) end
  if Save.data.sfxVol then Audio.setSfxVol(Save.data.sfxVol) end
  Audio.setMuted(Save.data.muted)
  game.difficulty = Save.data.difficulty or "majomeno"
  game.savedRun = Save.loadRun()

  Audio.setScene("menu")

  UI.load()

  loadBoy()

  -- Sprite de la bestia del Cambiaformas (forma en la que se transforma el jugador)
  do
    local function B(name)
      local ok, im = pcall(love.graphics.newImage, "assets/player/beast_" .. name .. ".png")
      if ok and im then im:setFilter("nearest", "nearest"); return im end
    end
    local beast = { icon = B("icon") }
    for k, n in pairs({ idle = 4, run = 8, crouch = 2, ram = 4, morph = 6 }) do
      beast[k] = {}
      for i = 1, n do beast[k][i] = B(k .. "_" .. i) end
    end
    if beast.icon and #beast.morph == 6 then game.beastSprites = beast end
  end
  -- Portada: capas, niño animado y logo
  do
    local cover, ok = { nino = {} }, true
    local function C(name)
      local good, im = pcall(love.graphics.newImage, "assets/portada/" .. name .. ".png")
      ok = ok and good
      if good then im:setFilter("nearest", "nearest"); return im end
    end
    for _, n in ipairs({ "cielo", "espantos", "ojos", "bosque", "frente", "logo" }) do cover[n] = C(n) end
    for i = 1, 8 do cover.nino[i] = C("nino_" .. i) end
    if ok then game.cover = cover end
    local okp, pjImg = pcall(love.graphics.newImage, "assets/player/boy_pajama.png")
    if okp and pjImg then pjImg:setFilter("nearest", "nearest"); game.pajamaSprite = pjImg end
  end
  -- Caritas pixel-art de los jefes (iconos de habilidad)
  do
    game.faceSprites = {}
    for _, k in ipairs({ "silbon", "llorona", "cabron", "duendes", "animas", "brujas" }) do
      local okf, fimg = pcall(love.graphics.newImage, "assets/abilities/face_" .. k .. ".png")
      if okf and fimg then fimg:setFilter("nearest", "nearest"); game.faceSprites[k] = fimg end
    end
  end

  -- Sprites pixel-art de los monstruos: 8 cuadros de marcha + 6 de ataque
  game.monsterSprites = {}
  for key in pairs(MONSTER_FX) do
    local set = { walk = {}, atk = {} }
    local ok = pcall(function()
      for f = 1, 8 do set.walk[f] = love.graphics.newImage("assets/enemies/" .. key .. "_" .. f .. ".png") end
      for f = 1, 6 do set.atk[f] = love.graphics.newImage("assets/enemies/" .. key .. "_atk_" .. f .. ".png") end
    end)
    if ok then
      for _, l in pairs(set) do for _, im in ipairs(l) do im:setFilter("nearest", "nearest") end end
      game.monsterSprites[key] = set
    end
  end

  local okSh, sh = pcall(love.graphics.newShader,
    "vec4 effect(vec4 c, Image tex, vec2 uv, vec2 sc) { return vec4(c.rgb, c.a * Texel(tex, uv).a); }")
  game.flashShader = okSh and sh or nil

  game.bossAssets = {}
  local bossNames = { "el_silbon", "la_llorona", "el_cabron", "duendes", "las_animas", "brujas" }
  for _, name in ipairs(bossNames) do
    local cardPath = "assets/bosses/" .. name .. ".png"
    local facePath = "assets/bosses/" .. name .. "_face.png"
    local ok1, img1 = pcall(love.graphics.newImage, cardPath)
    if ok1 and img1 then
      img1:setFilter("nearest", "nearest")
      game.bossAssets[name] = img1
    end
    local ok2, img2 = pcall(love.graphics.newImage, facePath)
    if ok2 and img2 then
      img2:setFilter("nearest", "nearest")
      game.bossAssets[name .. "_face"] = img2
    end
  end

  -- Sprites pixel-art animados de los jefes: set de locomocion + set de ataque
  game.bossSprites = {}
  local function loadBossSet(name, suffix)
    local frames = {}
    for f = 1, 12 do
      local path = "assets/bosses/ingame/" .. name .. suffix .. f .. ".png"
      local ok, im = pcall(love.graphics.newImage, path)
      if ok and im then
        im:setFilter("nearest", "nearest")
        frames[#frames + 1] = im
      else
        break
      end
    end
    return frames
  end
  for _, name in ipairs(bossNames) do
    local set = { walk = loadBossSet(name, "_") }
    for _, k in ipairs({ "atk", "grab", "tel", "run", "hit", "tired" }) do
      local frames = loadBossSet(name, "_" .. k .. "_")
      if #frames > 0 then set[k] = frames end
    end
    if #set.walk > 0 then game.bossSprites[name] = set end
  end
end

-- Intro cinematográfica (video) que se reproduce antes de empezar a jugar.
-- El niño se acuesta, sueña, y a través de sus sueños batalla con las leyendas.
local function startIntro()
  if game.introVideo == nil then
    local ok, v = pcall(love.graphics.newVideo, "assets/intro.ogv", { audio = true })
    game.introVideo = (ok and v) or false
  end
  if not game.introVideo then
    resetGame()                      -- sin video disponible: arranca directo
    return
  end
  local v = game.introVideo
  pcall(function() v:rewind() end)
  v:play()
  game.introStarted = love.timer.getTime()
  game.state = "intro"
  Audio.stopMusic()                  -- silencia la música: suena solo el audio del video
end

local function finishIntro()
  if game.introVideo then pcall(function() game.introVideo:pause() end) end
  resetGame()
end

local function introSkip()
  if (love.timer.getTime() - (game.introStarted or 0)) > 0.4 then finishIntro() end
end

-- Abre la pantalla de dificultad (tras pulsar JUGAR AHORA).
local function openDifficulty()
  Audio.playSfx("clic")
  game.state = "difficulty"
  game.uiCooldown = game.savedRun and 0.6 or 0.15   -- un doble toque no debe borrar la partida guardada
end

-- Abre La pulpería (tienda de perks permanentes).
local function openPulperia()
  Audio.playSfx("clic")
  game.state = "pulperia"
  game.uiCooldown = 0.15
end

-- Elige una dificultad y arranca la animación de intro.
local function pickDifficulty(i)
  local dd = DIFFICULTIES[i]
  if not dd then return end
  game.difficulty = dd.key
  Save.data.difficulty = dd.key
  Save.write()
  Audio.playSfx("clic")
  startIntro()
end

local function drawIntroVideo()
  local w, h = screenDims()
  love.graphics.setColor(0, 0, 0, 1)
  love.graphics.rectangle("fill", 0, 0, w, h)
  local v = game.introVideo
  if v then
    local vw, vh = v:getWidth(), v:getHeight()
    local s = math.max(w / vw, h / vh)              -- cubrir toda la pantalla
    love.graphics.setColor(1, 1, 1, 1)
    love.graphics.draw(v, (w - vw * s) / 2, (h - vh * s) / 2, 0, s, s)
  end
  love.graphics.setColor(0.9, 0.95, 1.0, 0.4 + 0.15 * math.sin(love.timer.getTime() * 3))
  love.graphics.setFont(game.fonts.small)
  love.graphics.printf("Toca pa' saltar", 0, h - 42, w, "center")
end

-- Llamada, otra app o pantalla apagada: la partida queda en pausa
function love.focus(focused)
  if not focused and game.state == "playing" then pauseGame() end
end

function love.update(dt)
  Audio.update(dt)
  Audio.sostiene("trompo_baila", game.state == "playing" and Armas.baila(game.stones))
  dt = math.min(dt, 0.1)                   -- un tirón largo no debe teletransportar a nadie
  updateScale()
  game.uiCooldown = math.max(0, (game.uiCooldown or 0) - dt)   -- anti-rebote entre overlays
  if game.state == "intro" then
    local v = game.introVideo
    local elapsed = love.timer.getTime() - (game.introStarted or 0)
    local pos = (v and v.tell) and v:tell() or 0        -- posición de reproducción (s)
    -- termina al llegar casi al final, o por tope de seguridad (no por isPlaying,
    -- que puede dar un falso 'false' momentáneo durante la decodificación)
    if (not v) or (elapsed > 0.8 and pos >= 4.9) or elapsed > 6.0 then
      finishIntro()
    end
    return
  end
  if game.state == "playing" then
    updateGame(dt)
  else
    game.menuTime = (game.menuTime or 0) + dt
  end
  if game.state == "gameover" then Ataques.envejecer(game.bossEffects, dt, game.player) end      -- el último golpe termina de verse
  if game.state == "victory" and game.victory then
    game.victory.t = (game.victory.t or 0) + dt       -- avanza la cinemática del final
    local v = game.victoryVideo
    if v and v ~= false then
      local vt = game.victory.t
      if vt >= 3.9 and vt < VICTORY_PANEL_AT and not game.victory.vidOn then
        pcall(function() v:rewind() end); v:play()    -- arranca al entrar al cuarto (ROOM0=3.9)
        game.victory.vidOn = true
        Audio.stopMusic()                             -- deja sonar solo el audio del video
      elseif vt >= VICTORY_PANEL_AT and game.victory.vidOn then
        pcall(function() v:pause() end); game.victory.vidOn = false
      end
    end
    if game.victory.t >= VICTORY_PANEL_AT and not game.victory.sono then
      game.victory.sono = true
      Audio.setScene("fin")
      Audio.playSfx("victoria")
    end
  end

  -- Reacciones de audio centralizadas (daño, miedo alto, game over)
  local f = game.fear or 0
  local pf = game._audioFear or 0
  if f > pf + 0.5 then
    Audio.playSfx("herido", math.min(1, 0.6 + (f - pf) * 0.02))
  end
  if f >= 80 and game.state == "playing" then Audio.playSfx("latido") end      -- a punto de perder
  game._audioFear = f
  if game.state == "gameover" then
    if not game._overPlayed then
      game._overPlayed = true
      game.gameOverAt = love.timer.getTime()   -- inicia la cinemática de derrota
      clearRun()
      game.newRecord = Save.recordRun(game.wave or 1, game.elapsed or 0)
      game.lochasGanadas = earnLochas()
      Audio.setScene("fin")
      Audio.playSfx("derrota")
    end
  else
    game._overPlayed = false
  end
end

function love.resize()
  updateScale()
end

function love.draw()
  updateScale()
  love.graphics.push()
  love.graphics.scale(game.scale or 1)
  if game.state == "intro" then
    drawIntroVideo()
  elseif game.state == "menu" then
    drawMenu()
  elseif game.state == "difficulty" then
    drawDifficulty()
  elseif game.state == "pulperia" then
    drawPulperia()
  elseif game.state == "bestiary" then
    drawBestiary()
  elseif game.state == "settings" and game.settingsReturn == "menu" then
    drawMenu()
    drawSettings()
  else
    drawWorld()
    drawNightVignette()
    if game.state == "playing" then
      drawHud()
      local pbx, pby, pbw, pbh = pauseBtnRect()
      UI.frame("boton_azul", pbx, pby, pbw, pbh)
      UI.icon("ic_pausa", pbx + pbw / 2, pby + pbh / 2 - 2)
      if game.tutorial then drawTutorial() end
    elseif game.state == "upgrade" then
      drawUpgradeMenu()
    elseif game.state == "gameover" then
      drawGameOver()
    elseif game.state == "victory" then
      drawVictory()
    elseif game.state == "paused" then
      drawPauseMenu()
    elseif game.state == "abilities" then
      drawAbilitiesScreen()
    elseif game.state == "settings" then
      drawSettings()
    end
  end
  love.graphics.pop()
end

-- Toque/clic en la pantalla de victoria: salta la cinemática o pulsa un botón.
local function victoryButtonPress(x, y)
  local vt = (game.victory and game.victory.t) or 0
  if vt < VICTORY_PANEL_AT then
    if game.victory then game.victory.t = VICTORY_PANEL_AT end       -- saltar a el resumen
    return
  end
  for i = 1, 2 do
    local bx, by, bw, bh = victoryButtonRect(i)
    if isInsideRect(x, y, bx, by, bw, bh) then
      if i == 1 then triggerWaveUpgrade()                            -- Modo infinito
      else game.state = "menu"; game.uiCooldown = 0.2; Audio.setScene("menu") end
      return
    end
  end
end

function love.keypressed(key)
  if game.state == "intro" then
    if key == "escape" then game.introVideo:pause(); leaveToMenu() else introSkip() end   -- Atrás cancela
    return
  end
  if key == "f2" then                        -- vista previa de la interfaz móvil en PC
    game.isMobile = not game.isMobile
    loadFonts()
    return
  end
  if key == "space" and game.state == "playing" then   -- embestida de la bestia en PC
    if game.player.beast then startBeastDash() end
    return
  end
  if key == "p" then                         -- pausa rápida con teclado
    if game.state == "playing" then pauseGame()
    elseif game.state == "paused" then game.state = "playing" end
    return
  end
  if game.state == "menu" and (key == "return" or key == "space") then
    openDifficulty()
  elseif game.state == "difficulty" then
    if key == "escape" then leaveToMenu()
    elseif key == "1" or key == "kp1" then pickDifficulty(1)
    elseif key == "2" or key == "kp2" then pickDifficulty(2)
    elseif key == "3" or key == "kp3" then pickDifficulty(3)
    elseif key == "return" or key == "space" then
      -- Enter confirma la dificultad ya marcada
      for i, dd in ipairs(DIFFICULTIES) do if dd.key == game.difficulty then pickDifficulty(i); break end end
    end
  elseif game.state == "gameover" then
    if gameOverElapsed() >= 1.8 then
      if key == "r" or key == "return" then resetGame()
      elseif key == "escape" then leaveToMenu() end        -- botón Atrás de Android
    end
  elseif game.state == "victory" then
    local vt = (game.victory and game.victory.t) or 0
    if vt < VICTORY_PANEL_AT then
      if game.victory then game.victory.t = VICTORY_PANEL_AT end
    elseif key == "1" or key == "return" or key == "space" then
      triggerWaveUpgrade()
    elseif key == "2" or key == "escape" then
      game.state = "menu"; game.uiCooldown = 0.2; Audio.setScene("menu")
    end
  elseif game.state == "upgrade" then
    if (game.uiCooldown or 0) > 0 then return end
    if key == "1" or key == "kp1" then
      selectUpgrade(1)
    elseif key == "2" or key == "kp2" then
      selectUpgrade(2)
    elseif key == "3" or key == "kp3" then
      selectUpgrade(3)
    elseif key == "r" then
      rerollUpgrades()
    end
  elseif key == "escape" then
    if game.state == "playing" then pauseGame()
    elseif game.state == "paused" then game.state = "playing"
    elseif game.state == "abilities" then game.state = "paused"; game.uiCooldown = 0.2
    elseif game.state == "pulperia" then game.state = "menu"
    elseif game.state == "bestiary" then game.state = "menu"
    elseif game.state == "settings" then persistSettings(); game.state = game.settingsReturn or "menu"
    else love.event.quit() end
  end
end

-- istouch: copia del toque que manda el sistema como si fuera ratón; ya lo atiende love.touchpressed
function love.mousepressed(x, y, button, istouch)
  if istouch then return end
  if game.state == "intro" then introSkip(); return end
  if game.realMobile then return end        -- en móvil real mandan los eventos táctiles
  if button ~= 1 and button ~= 2 then return end
  x, y = toVirtual(x, y)
  local width, height = screenDims()
  if game.state == "menu" and button == 1 then
    if (game.uiCooldown or 0) > 0 then return end   -- anti-rebote al volver de un submenú
    local gx, gy, gw, gh = menuGearRect()
    if isInsideRect(x, y, gx, gy, gw, gh) then openSettings("menu"); return end
    local shx, shy, shw, shh = menuShopButtonRect()
    if isInsideRect(x, y, shx, shy, shw, shh) then openPulperia(); return end
    local bbx, bby, bbw, bbh = menuBestiaryButtonRect()
    if isInsideRect(x, y, bbx, bby, bbw, bbh) then openBestiary(); return end
    local cx, cy, cw, ch = menuContinueRect()
    if game.savedRun and isInsideRect(x, y, cx, cy, cw, ch) then resetGame(game.savedRun); return end
    local btnX, btnY, btnW, btnH = menuPlayButtonRect()
    if isInsideRect(x, y, btnX, btnY, btnW, btnH) then
      openDifficulty()
    end
    return
  elseif game.state == "difficulty" and button == 1 then
    local qx, qy, qw, qh = difficultyBackRect()
    if isInsideRect(x, y, qx, qy, qw, qh) then leaveToMenu(); return end
    if (game.uiCooldown or 0) > 0 then return end
    for i = 1, #DIFFICULTIES do
      local bx, by, bw, bh = difficultyButtonRect(i)
      if isInsideRect(x, y, bx, by, bw, bh) then pickDifficulty(i); return end
    end
    return
  elseif game.state == "pulperia" and button == 1 then
    pulperiaPress(x, y)
    return
  elseif game.state == "bestiary" and button == 1 then
    local qx, qy, qw, qh = bestiaryBackRect()
    if isInsideRect(x, y, qx, qy, qw, qh) then leaveToMenu() end
    return
  elseif (game.state == "paused" or game.state == "settings" or game.state == "abilities") and button == 1 then
    handleOverlayPress(x, y)
    return
  elseif game.state == "gameover" and button == 1 then
    gameOverPress(x, y)
    return
  elseif game.state == "victory" and button == 1 then
    victoryButtonPress(x, y)
    return
  elseif game.state == "upgrade" and button == 1 then
    if (game.uiCooldown or 0) > 0 then return end
    if (game.rerollsLeft or 0) > 0 then
      local rx, ry, rw, rh = rerollButtonRect()
      if isInsideRect(x, y, rx, ry, rw, rh) then rerollUpgrades(); return end
    end
    for i = 1, 3 do
      local cx, cy, cw, ch = upgradeCardRect(i)
      if isInsideRect(x, y, cx, cy, cw, ch) then
        selectUpgrade(i)
        return
      end
    end
    return
  elseif game.state ~= "playing" then
    return
  end

  if button == 1 then
    local pbx, pby, pbw, pbh = pauseBtnRect()
    if isInsideRect(x, y, pbx, pby, pbw, pbh) then pauseGame(); return end
    if game.tutorial then
      local sx, sy, sw, sh = tutorialSkipRect()
      if isInsideRect(x, y, sx, sy, sw, sh) then finishTutorial(); return end
    end
    if tryActivateAbility(x, y) then return end
  end

  local leftX, rightX, centerY, radius = joystickGeometry()
  local leftDistance = length(x - leftX, y - centerY)
  local rightDistance = length(x - rightX, y - centerY)
  if math.min(leftDistance, rightDistance) <= radius * 1.25 then
    local side = leftDistance <= rightDistance and "left" or "right"
    game.mouseJoysticks[button] = { side = side, x = 0, y = 0 }
    game.activeMouseButton = button
    setJoystickInput(side, x, y)
  elseif button == 1 then
    game.mouseFiring = true
  end
end

function love.mousemoved(x, y, _, _, istouch)
  if istouch or game.realMobile then return end
  x, y = toVirtual(x, y)
  if game.state == "settings" then handleOverlayDrag(x); return end
  local button = game.activeMouseButton
  local joystick = button and game.mouseJoysticks[button]
  if game.state ~= "playing" or not joystick then return end
  local leftX, rightX, centerY, radius = joystickGeometry()
  local centerX = joystick.side == "left" and leftX or rightX
  if length(x - centerX, y - centerY) <= radius * 1.25 then
    setJoystickInput(joystick.side, x, y)
  else
    game.activeMouseButton = nil
  end
end

function love.mousereleased(_, _, button)
  game.sliderDrag = nil
  if button == 1 then game.mouseFiring = false end
  local joystick = game.mouseJoysticks[button]
  if not joystick then return end
  game.mouseJoysticks[button] = nil
  if game.activeMouseButton == button then
    game.activeMouseButton = game.mouseJoysticks[1] and 1 or (game.mouseJoysticks[2] and 2 or nil)
  end
  refreshJoystickInput(joystick.side)
end

function love.touchpressed(id, x, y)
  if game.state == "intro" then introSkip(); return end
  local screenX, screenY = toVirtual(x, y)
  local width, height = screenDims()
  if game.state == "menu" then
    if (game.uiCooldown or 0) > 0 then return end   -- anti-rebote al volver de un submenú
    local gx, gy, gw, gh = menuGearRect()
    if isInsideRect(screenX, screenY, gx, gy, gw, gh) then openSettings("menu"); return end
    local shx, shy, shw, shh = menuShopButtonRect()
    if isInsideRect(screenX, screenY, shx, shy, shw, shh) then openPulperia(); return end
    local bbx, bby, bbw, bbh = menuBestiaryButtonRect()
    if isInsideRect(screenX, screenY, bbx, bby, bbw, bbh) then openBestiary(); return end
    local cx, cy, cw, ch = menuContinueRect()
    if game.savedRun and isInsideRect(screenX, screenY, cx, cy, cw, ch) then resetGame(game.savedRun); return end
    local btnX, btnY, btnW, btnH = menuPlayButtonRect()
    if isInsideRect(screenX, screenY, btnX, btnY, btnW, btnH) then
      openDifficulty()
    end
    return
  elseif game.state == "difficulty" then
    local qx, qy, qw, qh = difficultyBackRect()
    if isInsideRect(screenX, screenY, qx, qy, qw, qh) then leaveToMenu(); return end
    if (game.uiCooldown or 0) > 0 then return end
    for i = 1, #DIFFICULTIES do
      local bx, by, bw, bh = difficultyButtonRect(i)
      if isInsideRect(screenX, screenY, bx, by, bw, bh) then pickDifficulty(i); return end
    end
    return
  elseif game.state == "pulperia" then
    pulperiaPress(screenX, screenY)
    return
  elseif game.state == "bestiary" then
    local qx, qy, qw, qh = bestiaryBackRect()
    if isInsideRect(screenX, screenY, qx, qy, qw, qh) then leaveToMenu() end
    return
  elseif game.state == "paused" or game.state == "settings" or game.state == "abilities" then
    handleOverlayPress(screenX, screenY)
    return
  elseif game.state == "gameover" then
    gameOverPress(screenX, screenY)
    return
  elseif game.state == "victory" then
    victoryButtonPress(screenX, screenY)
    return
  elseif game.state == "upgrade" then
    if (game.uiCooldown or 0) > 0 then return end
    if (game.rerollsLeft or 0) > 0 then
      local rx, ry, rw, rh = rerollButtonRect()
      if isInsideRect(screenX, screenY, rx, ry, rw, rh) then rerollUpgrades(); return end
    end
    for i = 1, 3 do
      local cx, cy, cw, ch = upgradeCardRect(i)
      if isInsideRect(screenX, screenY, cx, cy, cw, ch) then
        selectUpgrade(i)
        return
      end
    end
    return
  elseif game.state ~= "playing" then
    return
  end

  local pbx, pby, pbw, pbh = pauseBtnRect()
  if isInsideRect(screenX, screenY, pbx, pby, pbw, pbh) then pauseGame(); return end
  if game.tutorial then
    local sx, sy, sw, sh = tutorialSkipRect()
    if isInsideRect(screenX, screenY, sx, sy, sw, sh) then finishTutorial(); return end
  end
  if tryActivateAbility(screenX, screenY) then return end

  -- Joystick flotante: la mitad de pantalla decide el lado y aparece bajo el pulgar
  local side = screenX < width / 2 and "left" or "right"
  if game[side .. "Touch"] then return end     -- ese pulgar ya está en uso
  local touch = { side = side, cx = screenX, cy = screenY, x = 0, y = 0 }
  game.touches[id] = touch
  game[side .. "Touch"] = touch
  refreshJoystickInput(side)
end

function love.touchmoved(id, x, y)
  if game.state == "settings" then
    local vx = toVirtual(x, y)
    handleOverlayDrag(vx)
    return
  end
  local touch = game.touches[id]
  if not touch then return end
  local vx, vy = toVirtual(x, y)
  touch.x, touch.y = joystickValue(vx, vy, touch.cx, touch.cy, FLOAT_RADIUS)
  refreshJoystickInput(touch.side)
end

function love.touchreleased(id)
  game.sliderDrag = nil
  local touch = game.touches[id]
  if not touch then return end
  if game[touch.side .. "Touch"] == touch then
    game[touch.side .. "Touch"] = nil
    refreshJoystickInput(touch.side)
  end
  game.touches[id] = nil
end