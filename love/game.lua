local Audio = require("audio")
local Save = require("save")

local BOSS_LEGENDARY_SKILLS = {
  el_silbon = {
    id = "boss_silbon",
    bossId = "el_silbon",
    name = "Silbido del Silbon",
    category = "HABILIDAD DE JEFE",
    icon = "[SILBATO]",
    color = { 0.96, 0.85, 0.35 },
    desc = "Habilidad activa: toca su botón para soltar el silbido ancestral llanero y paralizar a los monstruos cercanos durante 2.5s. Recarga: 14s.",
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
    desc = "Habilidad activa: toca su botón para desatar el alarido, un tsunami de agua cian que empuja a los enemigos y baja un 30% el miedo. Recarga: 11s.",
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
    desc = "Habilidad activa: te vuelves bestia por 8s y corres más rápido. Toca EMBESTIR para abalanzarte hacia donde apuntas y atropellar a todos. Recarga: 12s.",
    apply = function(player, game)
      player.bossSkills = player.bossSkills or {}
      player.bossSkills["boss_cabron"] = true
    end,
  },
  duendes = {
    id = "boss_duendes",
    bossId = "duendes",
    name = "Fortuna y Evasion Duende",
    category = "HABILIDAD DE JEFE",
    icon = "[DUENDE]",
    color = { 0.48, 0.95, 0.45 },
    desc = "Habilidad activa: toca su botón para parpadear (teletransporte) y escapar del peligro, bajando además algo de miedo. Recarga: 7s.",
    apply = function(player, game)
      player.bossSkills = player.bossSkills or {}
      player.bossSkills["boss_duendes"] = true
    end,
  },
  las_animas = {
    id = "boss_animas",
    bossId = "las_animas",
    name = "Cirio Protector de las Animas",
    category = "HABILIDAD DE JEFE",
    icon = "[CIRIO]",
    color = { 0.88, 0.94, 0.98 },
    desc = "Habilidad activa: toca su botón para encender un cirio bendito que orbita a tu alrededor unos segundos, quemando a todo lo que toca. Recarga: 9s.",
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
    desc = "Habilidad activa: toca su botón para invocar un aquelarre de estrellas moradas que aturde e hiere a todos los enemigos cercanos. Recarga: 8s.",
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
      return "Aumenta la capacidad maxima de piedras en el morral (" .. add .. ")."
    end,
    apply = function(player, game, lvl)
      player.maxStones = (player.maxStones or 5) + (lvl == 1 and 2 or (lvl == 2 and 3 or 4))
      player.stones = player.maxStones
    end,
  },
  {
    id = "recarga_veloz",
    name = "Manos Agiles",
    category = "MUNICION",
    maxLevel = 3,
    getDesc = function(lvl)
      return "Recargas piedras un " .. (lvl * 30) .. "% mas rapido en tu morral."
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
      return "Lanzas +" .. lvl .. " piedra(s) adicional(es) por disparo en abanico."
    end,
    apply = function(player, game, lvl)
      player.projectileCount = (player.projectileCount or 1) + 1
    end,
  },
  {
    id = "rapid_fire",
    name = "Lanzamiento Rapido",
    category = "CADENCIA",
    maxLevel = 3,
    getDesc = function(lvl)
      return "Cadencia de disparo +" .. (lvl * 25) .. "% (menor tiempo entre tiros)."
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
      return "Tus piedras perforan +" .. lvl .. " enemigo(s) adicional(es) antes de romperse."
    end,
    apply = function(player, game, lvl)
      player.stonePierce = (player.stonePierce or 1) + 1
    end,
  },
  {
    id = "heavy_rocks",
    name = "Penasco Contundente",
    category = "POTENCIA",
    maxLevel = 3,
    getDesc = function(lvl)
      return "Piedras mas pesadas (" .. (lvl * 35) .. "% mas grandes) que empujan monstruos."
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
      return "Mayor tension en la honda: velocidad de tiro +" .. (lvl * 30) .. "%."
    end,
    apply = function(player, game, lvl)
      player.stoneSpeed = (player.stoneSpeed or 390) * 1.30
    end,
  },
  {
    id = "ricochet",
    name = "Rebote de Rio",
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
      return "Velocidad de movimiento del nino +" .. (lvl * 18) .. "%."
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
      return "Si un enemigo esta a menos de 80px, corres un 45% mas rapido para huir."
    end,
    apply = function(player, game, lvl)
      player.emergencySprint = true
    end,
  },
  {
    id = "fear_calm",
    name = "Respiracion Serena",
    category = "SUPERVIVENCIA",
    maxLevel = 3,
    getDesc = function(lvl)
      return "Disminuye el Miedo acumulado un 40% y recibes 25% menos de miedo."
    end,
    apply = function(player, game, lvl)
      game.fear = math.max(0, game.fear - 40)
      player.fearResistance = (player.fearResistance or 1.0) * 0.75
    end,
  },
  {
    id = "oracion_abuela",
    name = "Oracion de la Abuela",
    category = "SUPERVIVENCIA",
    maxLevel = 3,
    getDesc = function(lvl)
      return "Proteccion divina: reduce todo el dano de Miedo recibido un " .. (lvl * 20) .. "%."
    end,
    apply = function(player, game, lvl)
      player.fearResistance = (player.fearResistance or 1.0) * 0.80
    end,
  },
  {
    id = "candil_luciernagas",
    name = "Farol de Luciernagas",
    category = "SUPERVIVENCIA",
    maxLevel = 2,
    getDesc = function(lvl)
      return "Amplia el circulo de luz nocturna y ralentiza a los monstruos cercanos."
    end,
    apply = function(player, game, lvl)
      player.lightRadiusBonus = (player.lightRadiusBonus or 0) + 40
      player.slowAura = true
    end,
  },
  {
    id = "azabache_protector",
    name = "Amuleto de Azabache",
    category = "SUPERVIVENCIA",
    maxLevel = 2,
    getDesc = function(lvl)
      return "Emite un pulso protector cada 6s que repele a los monstruos cercanos."
    end,
    apply = function(player, game, lvl)
      player.hasAmulet = true
    end,
  },
  {
    id = "rastreador_piedras",
    name = "Ojo de Explorador",
    category = "MUNICION",
    maxLevel = 2,
    getDesc = function(lvl)
      return "Los monstruos derrotados siempre sueltan piedras en el suelo para recargar."
    end,
    apply = function(player, game, lvl)
      player.stoneDropBonus = (player.stoneDropBonus or 0) + 0.5
    end,
  },
  {
    id = "vital_relief",
    name = "Coraje Heroico",
    category = "SUPERVIVENCIA",
    maxLevel = 2,
    getDesc = function(lvl)
      return "Limpia TODO el miedo a 0% de inmediato y cura el alma."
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

-- =============================================================================
-- LA PULPERÍA: perks permanentes comprados con "lochas" (guardados en save.lua).
-- costs[i] = cuánto cuesta subir AL nivel i.
-- =============================================================================
local PULPERIA = {
  { key = "revive",  name = "Segunda vida",        desc = "Revivís al llenarse el culillo (medio tanque)", max = 2, costs = { 400, 900 } },
  { key = "ventaja", name = "Ventaja de arranque", desc = "Empezás la partida con mejoras ya tomadas",     max = 3, costs = { 150, 300, 500 } },
  { key = "reroll",  name = "Buena estrella",      desc = "Rerollás las cartas de cada oleada",            max = 2, costs = { 200, 450 } },
  { key = "cana",    name = "Caña e'plata",        desc = "+25% lochas por partida",                       max = 3, costs = { 120, 250, 420 } },
}
local function perkLevel(key) return (Save.data.shop and Save.data.shop[key]) or 0 end
local function perkNextCost(p)
  local lvl = perkLevel(p.key)
  if lvl >= p.max then return nil end       -- al tope
  return p.costs[lvl + 1]
end
-- Compra un nivel del perk si hay saldo y no está al tope. Devuelve true si compró.
local function pulperiaBuy(p)
  local cost = perkNextCost(p)
  if not cost or (Save.data.lochas or 0) < cost then return false end
  Save.data.lochas = Save.data.lochas - cost
  Save.data.shop[p.key] = perkLevel(p.key) + 1
  Save.write()
  return true
end
-- Lochas ganadas al terminar una partida (según oleada, con bono de Caña e'plata).
local function earnLochas()
  local base = (game.wave or 1) * 10
  local ganadas = math.floor(base * (1 + 0.25 * perkLevel("cana")))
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
local ABILITY_BTN_R = 26
local ABILITY_ANGLES = { math.rad(184), math.rad(231), math.rad(278) }
local function abilityButtonRect(i)
  local cx, cy, r = rightStickRef()
  local ring = r + ABILITY_BTN_R + 18
  local a = ABILITY_ANGLES[i] or math.rad(200)
  return cx + math.cos(a) * ring, cy + math.sin(a) * ring, ABILITY_BTN_R
end

-- Botón de EMBESTIR: solo existe mientras eres bestia, por fuera del arco de habilidades
local function beastDashButtonRect()
  local cx, cy, r = rightStickRef()
  local ring, a = r + 116, math.rad(207)
  return cx + math.cos(a) * ring, cy + math.sin(a) * ring, 34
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
  if game.defeatedBossReward and BOSS_LEGENDARY_SKILLS[game.defeatedBossReward] then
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
    if curLvl < (u.maxLevel or 3) then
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

  return result
end

-- Otorga una mejora normal al azar (no al tope). Para "Ventaja de arranque".
local function grantRandomUpgrade()
  local pool = {}
  game.playerUpgrades = game.playerUpgrades or {}
  for _, u in ipairs(UPGRADE_CATALOG) do
    if (game.playerUpgrades[u.id] or 0) < (u.maxLevel or 3) then table.insert(pool, u) end
  end
  if #pool == 0 then return end
  local u = pool[love.math.random(1, #pool)]
  local nextLvl = (game.playerUpgrades[u.id] or 0) + 1
  game.playerUpgrades[u.id] = nextLvl
  if u.apply then u.apply(game.player, game, nextLvl) end
end

local VENEZUELAN_BOSSES = {
  {
    id = "el_silbon",
    name = "EL SILBON",
    subtitle = "El silbador errante de los llanos",
    lore = "Si se escucha lejos... ya esta a tu lado",
    baseHp = 22,
    speed = 52,
    scale = 1.6,
    shotType = "silbon",
    assetKey = "el_silbon",
    color = { 0.96, 0.82, 0.40 },
  },
  {
    id = "la_llorona",
    name = "LA LLORONA",
    subtitle = "El espectro del rio y los sauces",
    lore = "Su alarido hiela el bosque e intenta atraparte con sus manos",
    baseHp = 36,
    speed = 46,
    scale = 1.6,
    shotType = "scream_grab",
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
    scale = 1.85,
    shotType = "melee",
    assetKey = "el_cabron",
    color = { 1.00, 0.35, 0.30 },
  },
  {
    id = "duendes",
    name = "LOS DUENDES",
    subtitle = "Espiritus traviesos de los hongos",
    lore = "Embaucan a los caminantes y lanzan oro maldito",
    baseHp = 60,
    speed = 64,
    scale = 1.45,
    shotType = "duendes",
    assetKey = "duendes",
    color = { 0.48, 0.95, 0.45 },
  },
  {
    id = "las_animas",
    name = "LAS ANIMAS",
    subtitle = "Procesion de almas con cirios encendidos",
    lore = "Almas en pena con velas. No las mires de frente",
    baseHp = 76,
    speed = 42,
    scale = 1.65,
    shotType = "animas",
    assetKey = "las_animas",
    color = { 0.88, 0.94, 0.98 },
  },
  {
    id = "brujas",
    name = "LAS BRUJAS",
    subtitle = "Hechiceras de la noche sobre la luna",
    lore = "Surcan el firmamento nocturno en escobas magicas",
    baseHp = 92,
    speed = 60,
    scale = 1.6,
    shotType = "brujas",
    assetKey = "brujas",
    color = { 0.88, 0.48, 0.98 },
  },
}

-- Mapa id->datos del jefe, para saber qué jefe te derrotó realmente
local BOSS_DATA_BY_ID = {}
for _, b in ipairs(VENEZUELAN_BOSSES) do BOSS_DATA_BY_ID[b.id] = b end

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
    shotType = data.shotType,
    assetKey = data.assetKey,
    x = x,
    y = y,
    width = 36,
    height = 46,
    scale = data.scale,
    speed = data.speed * 1.18 * curDiff().speedMul,   -- más rápido según dificultad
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
local ENEMY_TYPES = {
  { key = "larva",  name = "Larva del mal sueño", shape = "larva",  hp = 1, speedMul = 1.36, scale = 0.66, shoot = 0,   touchDmg = 6,  minWave = 1, weight = 5,
    col = { aura = {0.46,0.12,0.16}, dark = {0.26,0.09,0.13}, body = {0.52,0.17,0.23}, light = {0.82,0.32,0.36}, eye = {1.0,0.58,0.20}, glow = {1.0,0.34,0.14} } },
  { key = "bestia", name = "Bestia peluda", shape = "beast",  hp = 2, speedMul = 1.00, scale = 0.72, shoot = 2.2, touchDmg = 7,  minWave = 1, weight = 4 },
  { key = "arana",  name = "Araña peluda", shape = "spider", hp = 2, speedMul = 1.52, scale = 0.62, shoot = 0,   touchDmg = 8,  minWave = 1, weight = 4,
    col = { aura = {0.14,0.05,0.20}, dark = {0.07,0.06,0.11}, body = {0.17,0.13,0.23}, light = {0.36,0.30,0.46}, eye = {0.98,0.15,0.20}, glow = {1.0,0.20,0.25} } },
  { key = "espectro", name = "Espectro llorón", shape = "wraith", hp = 3, speedMul = 1.12, scale = 0.86, shoot = 2.6, touchDmg = 9,  minWave = 2, weight = 3,
    col = { aura = {0.18,0.38,0.46}, dark = {0.10,0.16,0.20}, body = {0.18,0.28,0.34}, light = {0.42,0.62,0.68}, eye = {0.55,0.98,1.0}, glow = {0.30,0.80,1.0} } },
  { key = "ojo",    name = "Ojo que todo lo ve", shape = "eye",    hp = 3, speedMul = 0.72, scale = 0.74, shoot = 1.3, touchDmg = 5,  minWave = 3, weight = 3,
    col = { aura = {0.34,0.10,0.40}, dark = {0.14,0.05,0.18}, body = {0.32,0.10,0.38}, light = {0.90,0.86,0.82}, eye = {1.0,0.90,0.30}, glow = {0.80,0.30,0.95} } },
  { key = "fauces", name = "Bocón tragón", shape = "maw",    hp = 5, speedMul = 0.90, scale = 0.98, shoot = 0,   touchDmg = 14, minWave = 3, weight = 2,
    col = { aura = {0.42,0.08,0.08}, dark = {0.16,0.04,0.05}, body = {0.36,0.08,0.09}, light = {0.62,0.16,0.16}, eye = {1.0,0.80,0.20}, glow = {1.0,0.35,0.15} } },
  { key = "golem",  name = "Mole de piedra", shape = "golem",  hp = 9, speedMul = 0.56, scale = 1.20, shoot = 0,   touchDmg = 18, minWave = 4, weight = 1,
    col = { aura = {0.20,0.26,0.20}, dark = {0.14,0.15,0.13}, body = {0.30,0.32,0.28}, light = {0.52,0.54,0.48}, eye = {0.55,1.0,0.60}, glow = {0.40,1.0,0.50} } },
  -- Tajada 4: espantos con mañas (reusan formas existentes, paleta propia)
  { key = "candileja", name = "La Candileja", shape = "maw", hp = 3, speedMul = 0.95, scale = 0.90, shoot = 0, touchDmg = 10, minWave = 3, weight = 2, explodes = true,
    col = { aura = {0.45,0.14,0.04}, dark = {0.22,0.06,0.03}, body = {0.52,0.14,0.06}, light = {1.0,0.55,0.18}, eye = {1.0,0.85,0.30}, glow = {1.0,0.45,0.12} } },
  { key = "rebullon", name = "El Rebullón", shape = "wraith", hp = 3, speedMul = 1.15, scale = 0.84, shoot = 0, touchDmg = 8, minWave = 4, weight = 2, splits = 2,
    col = { aura = {0.28,0.10,0.40}, dark = {0.12,0.05,0.18}, body = {0.30,0.14,0.44}, light = {0.70,0.45,0.95}, eye = {0.85,0.50,1.0}, glow = {0.70,0.30,1.0} } },
  { key = "ensalmadora", name = "La Ensalmadora", shape = "eye", hp = 4, speedMul = 0.80, scale = 0.80, shoot = 0, touchDmg = 6, minWave = 5, weight = 2, heals = true,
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
  local isElite = (game.wave or 1) >= 3 and love.math.random() < 0.08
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

local function startWave(waveNumber)
  game.wave = waveNumber
  game.enemiesDefeated = 0
  game.enemiesSpawned = 0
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
    game.enemiesTotal = math.max(4, math.ceil((7 + game.wave * 3) * d.enemyMul))
    game.spawnInterval = math.max(0.4, (2.3 - game.wave * 0.14) * d.spawnMul)
    game.maxEnemies = math.min(22, math.max(4, math.ceil((6 + game.wave) * d.enemyMul)))
  end
  game.spawnTimer = 0.5
  if isBossWave then Audio.playBoss(game.currentBossData and game.currentBossData.id) else Audio.playSfx("waveStart", 0.6) end
end

local VICTORY_PANEL_AT = 9.0            -- segundo en que aparece el resumen (tras el video de ~5s)
local VICTORY_LOCHA_BONUS = 500        -- bono gordo por terminar la campaña

-- Final del juego: se llama al vencer al 6º jefe (oleada 30).
local function triggerVictory()
  game.victoryDone = true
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
  Audio.playSfx("upgrade", 1.0)
end

local function triggerWaveUpgrade()
  game.state = "upgrade"
  game.uiCooldown = 0.4                          -- que un toque de combate no elija carta sin querer
  game.upgradeOptions = pick3RandomUpgrades()
  game.rerollsLeft = game.rerollBase or 0        -- Buena estrella: rerolls de esta oleada
end

-- Vuelve a tirar las cartas de mejora (perk Buena estrella).
local function rerollUpgrades()
  if (game.rerollsLeft or 0) <= 0 then return end
  game.rerollsLeft = game.rerollsLeft - 1
  game.upgradeOptions = pick3RandomUpgrades()
  Audio.playSfx("uiClick")
end

local function selectUpgrade(index)
  local option = game.upgradeOptions and game.upgradeOptions[index]
  if option then
    Audio.playSfx("upgrade")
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

local function resetGame()
  Audio.playSfx("uiClick")
  Audio.setScene("game")  -- al jugar: quita la música del menú y pone el bosque suave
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
  for _ = 1, 18 do
    local x, y = randPos()
    table.insert(game.groundDecor, { kind = "root", x = x, y = y,
      len = 14 + love.math.random() * 22, ang = love.math.random() * math.pi })
  end
  for _ = 1, 24 do
    local x, y = randPos()
    table.insert(game.groundDecor, { kind = "mushroom", x = x, y = y, h = 5 + love.math.random() * 4, seed = love.math.random() * 20 })
  end
  for _ = 1, 20 do
    local x, y = randPos()
    table.insert(game.groundDecor, { kind = "flower", x = x, y = y, seed = love.math.random() * 20 })
  end
  -- Charcos de luz de luna que rompen la oscuridad
  game.moonPools = {}
  for _ = 1, 4 do
    local x, y = randPos()
    table.insert(game.moonPools, { x = x, y = y, rx = 150 + love.math.random() * 120, ry = 100 + love.math.random() * 90 })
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
        local ok = true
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
  for _ = 1, (shop.ventaja or 0) do grantRandomUpgrade() end   -- Ventaja de arranque

  startWave(1)
  game.state = "playing"
  game.tutorial = (not Save.data.tutorialSeen) and { step = 1, t = 0 } or nil   -- tutorial la 1ª vez
end

local function fireFearShot(enemy)
  local dx, dy = game.player.x - enemy.x, game.player.y - enemy.y
  local magnitude = length(dx, dy)
  if magnitude == 0 then return end
  local baseAngle = math.atan2(dy, dx)
  local shots = enemy.isBoss and 3 or 1
  local spread = 0.28
  local startAngle = baseAngle - (shots - 1) * spread / 2
  for i = 1, shots do
    local angle = (shots == 1) and baseAngle or (startAngle + (i - 1) * spread)
    table.insert(game.fearShots, {
      x = enemy.x,
      y = enemy.y,
      vx = math.cos(angle) * (enemy.isBoss and 165 or 145),
      vy = math.sin(angle) * (enemy.isBoss and 165 or 145),
      radius = enemy.isBoss and 13 or 10,
      shotType = enemy.shotType or "fear",
      color = enemy.color or { 0.81, 0.44, 1.0 },
    })
  end
end

-- Proyectil de jefe con patrones avanzados (ondas serpenteantes, anillos, perseguidores).
-- extra: { radius, waveAmp, waveFreq, phase, homing, isBoomerang }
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
  if extra then
    if extra.radius then s.radius = extra.radius end
    s.waveAmp = extra.waveAmp
    s.waveFreq = extra.waveFreq
    s.phase = extra.phase
    s.homing = extra.homing
    s.isBoomerang = extra.isBoomerang
  end
  table.insert(game.fearShots, s)
end

-- Disparo PROPIO de cada monstruo a distancia (nada de "bola morada" genérica).
-- Cada tipo tiene su proyectil, teñido con su paleta, y conducta distinta.
local function fireMonsterShot(enemy)
  local dx, dy = game.player.x - enemy.x, game.player.y - enemy.y
  local m = length(dx, dy)
  if m == 0 then return end
  enemy.atkAnim = 0.5                       -- dispara su animación de ataque
  local ang = math.atan2(dy, dx)
  local pal = enemy.palette or {}
  local g = pal.glow or pal.eyeGlow or { 0.9, 0.4, 0.3 }
  local col = { g[1], g[2], g[3] }
  if enemy.shape == "beast" then
    -- BESTIA: doble escupitajo tóxico veloz
    for s = -1, 1, 2 do
      local a = ang + s * 0.11
      table.insert(game.fearShots, {
        x = enemy.x, y = enemy.y - 10,
        vx = math.cos(a) * 235, vy = math.sin(a) * 235,
        radius = 9, shotType = "beast_spit", color = col, animTime = 0,
      })
    end
  elseif enemy.shape == "wraith" then
    -- ESPECTRO: orbe anímico lento que PERSIGUE
    table.insert(game.fearShots, {
      x = enemy.x, y = enemy.y - 16,
      vx = math.cos(ang) * 150, vy = math.sin(ang) * 150,
      radius = 11, shotType = "wraith_bolt", color = col, animTime = 0,
      ang = ang, speed = 150, homing = 0.55, homeFor = 1.3,
    })
  elseif enemy.shape == "eye" then
    -- OJO: rayo de mirada recto y muy veloz
    table.insert(game.fearShots, {
      x = enemy.x, y = enemy.y - 14,
      vx = math.cos(ang) * 310, vy = math.sin(ang) * 310,
      radius = 8, shotType = "eye_beam", color = col, animTime = 0,
    })
  else
    fireFearShot(enemy)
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

local BEAST_MORPH = 0.35   -- segundos que tarda el niño en volverse bestia

-- Se abalanza hacia donde apunta la flecha de la bestia (si la embestida está lista)
local function startBeastDash()
  local b = game.player.beast
  if not b or b.morph > 0 or b.dashCD > 0 or game.player.beastDash then
    Audio.playSfx("uiClick", 0.35)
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
  Audio.playSfx("boss_cambiaformas", 0.6)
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
      table.insert(game.bossEffects, { kind = "dust_burst", x = player.x, y = player.y - 14, color = { 0.7, 0.4, 0.25 }, radius = 10, maxRadius = 46, life = 0.5 })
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
    table.insert(game.bossEffects, { kind = "dust_burst", x = player.x, y = player.y, color = { 0.6, 0.45, 0.3 }, radius = 6, maxRadius = 24, life = 0.4 })
  end
  for _, enemy in ipairs(game.enemies) do
    if not bd.hit[enemy] and length(player.x - enemy.x, player.y - enemy.y) < bd.radius + (enemy.width or 20) / 2 then
      bd.hit[enemy] = true
      enemy.hp = (enemy.hp or 1) - bd.dmg
      enemy.hitFlash = 0.3
      enemy.stunTimer = math.max(enemy.stunTimer or 0, enemy.isBoss and 0.3 or 0.8)
      game.screenShake = math.max(game.screenShake or 0, 0.2)
      Audio.playSfx("roar", 0.7)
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
  local speed = (player.speed or 160) * (player.beast and 1.35 or 1)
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
  if not player then return end
  local dmg = math.floor(amount * (player.fearResistance or 1.0) * curDiff().dmgMul)
  game.fear = math.min(100, game.fear + dmg)
  if game.fear >= 100 then
    if (player.metaRevives or 0) > (player.metaRevivesUsed or 0) then
      -- Segunda vida (perk de La pulpería): revive con medio tanque de culillo.
      player.metaRevivesUsed = (player.metaRevivesUsed or 0) + 1
      game.fear = 50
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
    Audio.playSfx("boss_silbon", 0.9)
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
    Audio.playSfx("boss_llorona", 0.9)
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
    Audio.playSfx("boss_cambiaformas", 0.9)
    g.screenShake = 0.4
    addFloatingText(evo and "¡BESTIA DESATADA!" or "¡TE VOLVISTE BESTIA!", player.x, player.y - 45, def.color)
    local time = evo and 11 or 8
    player.beast = { morph = BEAST_MORPH, time = time, total = time, dashCD = 0, aimHold = 0, aimX = 0, aimY = 1, evo = evo }
    table.insert(g.bossEffects, { kind = "ability_burst", color = def.color, x = player.x, y = player.y, radius = 8, maxRadius = 60, life = 0.35 })
  elseif key == "duendes" then
    Audio.playSfx("boss_duendes", 0.9)
    g.fear = math.max(0, g.fear - (evo and 35 or 20))
    addFloatingText(evo and "¡SALTO ENDIABLADO!" or "¡FORTUNA DUENDE!", player.x, player.y - 45, def.color)
    local ax, ay = g.aimInput.x, g.aimInput.y
    if ax * ax + ay * ay < 0.04 then ax, ay = player.facingX or 0, player.facingY or 1 end
    local m = length(ax, ay); if m > 0 then ax, ay = ax / m, ay / m end
    local ox, oy = player.x, player.y
    table.insert(g.bossEffects, { kind = "duende_poof", x = player.x, y = player.y, radius = 18, maxRadius = 18, life = 0.5 })
    player.x = clamp(player.x + ax * (evo and 210 or 130), 30, g.worldWidth - 30)
    player.y = clamp(player.y + ay * (evo and 210 or 130), 50, g.worldHeight - 30)
    table.insert(g.bossEffects, { kind = "duende_poof", x = player.x, y = player.y, radius = 18, maxRadius = 18, life = 0.5 })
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
    Audio.playSfx("boss_animas", 0.9)
    addFloatingText(evo and "¡CIRIO DEL JUICIO!" or "¡CIRIO DE LAS ÁNIMAS!", player.x, player.y - 45, def.color)
    g.fear = math.max(0, g.fear - (evo and 20 or 8))
    -- Cirio bendito orbitante: gira unos segundos y quema todo lo que toca
    player.candle = {
      time = evo and 9 or 6,
      angle = (player.candle and player.candle.angle) or 0,
      evo = evo,
    }
  elseif key == "brujas" then
    Audio.playSfx("boss_brujas", 0.9)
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
          Audio.playSfx("uiClick", 0.35)   -- aún en recarga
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
        enemy.hitFlash = math.max(enemy.hitFlash or 0, 0.1)
        return true
      end
    end
    return false
  end
  local function dust(r, mr, life)
    table.insert(game.bossEffects, {
      kind = "dust_burst", x = enemy.x, y = enemy.y,
      color = (enemy.palette and (enemy.palette.light or enemy.palette.body)) or { 0.5, 0.4, 0.3 },
      radius = r, maxRadius = mr, life = life,
    })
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
        dust(6, 24, 0.4)
      end
      contact()
    elseif enemy.lstate == "burrow" then
      step(1.7)                                   -- túnel veloz hacia el jugador
      enemy.stateTimer = enemy.stateTimer - dt
      if enemy.stateTimer <= 0 or dist < 24 then
        enemy.lstate = "erupt"; enemy.burrowed = false
        enemy.stateTimer = 0.45; enemy.eruptPop = 0; enemy.atkAnim = 0.5
        dust(8, 32, 0.5)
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
        enemy.sstate = "crouch"; enemy.stateTimer = 0.32; enemy.atkAnim = 0.72
      end
      contact()
    elseif enemy.sstate == "crouch" then
      enemy.stateTimer = enemy.stateTimer - dt
      face(); enemy.crouchNx, enemy.crouchNy = nx, ny
      if enemy.stateTimer <= 0 then
        enemy.sstate = "pounce"; enemy.stateTimer = 0.38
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
        if enemy.lungeCD <= 0 then enemy.mstate = "bite"; enemy.stateTimer = 0.5; enemy.atkAnim = 0.5; enemy.biteNx, enemy.biteNy = nx, ny end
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
        if enemy.slamCD <= 0 then enemy.gstate = "windup"; enemy.stateTimer = 0.65; enemy.atkAnim = 1.0 end
      end
      contact()
    elseif enemy.gstate == "windup" then
      enemy.stateTimer = enemy.stateTimer - dt
      enemy.walkTimer = (enemy.walkTimer or 0) + dt * 3
      if enemy.stateTimer <= 0 then
        enemy.gstate = "slam"; enemy.stateTimer = 0.3
        game.screenShake = math.max(game.screenShake or 0, 0.32)
        table.insert(game.bossEffects, {
          kind = "golem_slam", x = enemy.x, y = enemy.y,
          color = (enemy.palette and enemy.palette.glow) or { 0.5, 1, 0.5 },
          radius = 12, maxRadius = 95, life = 0.5,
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
    else face() end
    enemy.shootTimer = (enemy.shootTimer or 2.5) - dt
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
          healed = true
        end
      end
      if healed then
        table.insert(game.bossEffects, { kind = "ability_burst", color = { 0.35, 1.0, 0.45 }, x = enemy.x, y = enemy.y, radius = 10, maxRadius = 120, life = 0.5 })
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

  if id == "el_cabron" then
    -- =========================================================================
    -- EL CAMBIAFORMAS: Bestia salvaje. NO DISPARA PROYECTILES.
    -- Corre hacia ti en embestida salvaje y te golpea con brutales garras.
    -- =========================================================================
    enemy.state = enemy.state or "stalk"

    if enemy.state == "stalk" then
      local spd = enemy.speed or 64
      enemy.x = enemy.x + normX * spd * dt
      enemy.y = enemy.y + normY * spd * dt
      if enemy.aiTimer <= 0 then
        enemy.state = "telegraph"
        enemy.stateTimer = 0.55
        enemy.attackAnim = 0.55; enemy.attackAnimMax = 0.55
        game.screenShake = 0.15
      end

    elseif enemy.state == "telegraph" then
      enemy.stateTimer = enemy.stateTimer - dt
      if enemy.stateTimer <= 0 then
        enemy.state = "charge"
        enemy.stateTimer = 1.15
        enemy.attackAnim = 1.15; enemy.attackAnimMax = 1.15
        enemy.chargeVx = normX * 240
        enemy.chargeVy = normY * 240
        game.screenShake = 0.28
      end

    elseif enemy.state == "charge" then
      enemy.stateTimer = enemy.stateTimer - dt
      enemy.x = enemy.x + enemy.chargeVx * dt
      enemy.y = enemy.y + enemy.chargeVy * dt

      if love.math.random() < 0.45 then
        table.insert(game.bossEffects, {
          kind = "beast_ember",
          x = enemy.x + (love.math.random() - 0.5) * 24,
          y = enemy.y + (love.math.random() - 0.5) * 20,
          life = 0.45,
        })
      end

      if dist < 38 then
        local dmg = math.floor(22 * (player.fearResistance or 1.0))
        game.fear = math.min(100, game.fear + dmg)
        player.x = clamp(player.x + normX * 65, 20, game.worldWidth - 20)
        player.y = clamp(player.y + normY * 65, 40, game.worldHeight - 20)
        game.screenShake = 0.40
        table.insert(game.bossEffects, {
          kind = "claw_slash",
          x = player.x,
          y = player.y - 15,
          life = 0.40,
        })
        -- ONDA DE GARRAS: al impactar libera un anillo de tajos carmesí
        for k = 0, 5 do
          addBossShot(enemy.x, enemy.y - 10, k / 6 * math.pi * 2, 165, "cabron", { radius = 11 })
        end
        enemy.state = "fatigue"
        enemy.stateTimer = 1.3
        if game.fear >= 100 then game.state = "gameover" end
      elseif enemy.stateTimer <= 0 then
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
        enemy.attackAnim = 0.95; enemy.attackAnimMax = 0.95
        game.screenShake = 0.22
        table.insert(game.bossEffects, {
          kind = "llorona_scream",
          x = enemy.x,
          y = enemy.y - 20,
          radius = 20,
          maxRadius = 180,
          life = 0.95,
        })
        -- REMOLINO DE LÁGRIMAS: espiral de agua cian; algunas gotas te persiguen
        local base = math.atan2(dy, dx)
        for k = 0, 7 do
          addBossShot(enemy.x, enemy.y - 20, base + k / 8 * math.pi * 2 + 0.2, 100 + k * 8, "llorona",
            { radius = 11, homing = (k % 4 == 0) and 0.7 or nil })
        end
      end

    elseif enemy.state == "scream" then
      enemy.stateTimer = enemy.stateTimer - dt
      if dist < 175 then
        player.x = clamp(player.x + normX * 50 * dt, 20, game.worldWidth - 20)
        player.y = clamp(player.y + normY * 50 * dt, 40, game.worldHeight - 20)
        local dmg = math.floor(14 * (player.fearResistance or 1.0) * dt)
        game.fear = math.min(100, game.fear + dmg)
      end
      if enemy.stateTimer <= 0 then
        enemy.state = "grab_lunge"
        enemy.stateTimer = 1.6
        enemy.attackAnim = 1.6; enemy.attackAnimMax = 1.6
      end

    elseif enemy.state == "grab_lunge" then
      enemy.stateTimer = enemy.stateTimer - dt
      local lungeSpeed = 150
      enemy.x = enemy.x + normX * lungeSpeed * dt
      enemy.y = enemy.y + normY * lungeSpeed * dt

      if dist < 26 then
        local dmg = math.floor(18 * (player.fearResistance or 1.0))
        game.fear = math.min(100, game.fear + dmg)
        player.x = clamp(player.x - normX * 45, 20, game.worldWidth - 20)
        player.y = clamp(player.y - normY * 45, 40, game.worldHeight - 20)
        enemy.state = "drift"
        enemy.aiTimer = 2.9
        if game.fear >= 100 then game.state = "gameover" end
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
      enemy.atkCount = (enemy.atkCount or 0) + 1
      enemy.attackAnim = 0.7; enemy.attackAnimMax = 0.7
      table.insert(game.bossEffects, {
        kind = "silbon_whistle",
        x = enemy.x,
        y = enemy.y - 35,
        radius = 20,
        maxRadius = 220,
        life = 1.2,
      })
      local base = math.atan2(dy, dx)
      if enemy.atkCount % 3 == 0 then
        -- SILBIDO ESPIRAL: anillo de huesos en todas direcciones (hay que moverse)
        enemy.aiTimer = 3.8
        for k = 0, 9 do
          addBossShot(enemy.x, enemy.y - 25, base + k / 10 * math.pi * 2, 150, "silbon", { radius = 11 })
        end
      else
        -- OLEADA SERPENTEANTE: abanico de 5 huesos que ondulan como olas
        enemy.aiTimer = 2.3
        for k = -2, 2 do
          addBossShot(enemy.x, enemy.y - 25, base + k * 0.20, 185, "silbon",
            { waveAmp = 85, waveFreq = 7.5, phase = k * 0.7, radius = 12, isBoomerang = true })
        end
      end
    end

  elseif id == "duendes" then
    -- =========================================================================
    -- LOS DUENDES: Saltos, trampa de hongos y monedas de oro malditas
    -- =========================================================================
    local spd = enemy.speed or 64
    enemy.x = enemy.x + normX * spd * dt
    enemy.y = enemy.y + normY * spd * dt

    if enemy.aiTimer <= 0 then
      enemy.atkCount = (enemy.atkCount or 0) + 1
      enemy.attackAnim = 0.7; enemy.attackAnimMax = 0.7
      table.insert(game.duendeTraps, { x = enemy.x, y = enemy.y, life = 25 })
      local base = math.atan2(dy, dx)
      if enemy.atkCount % 2 == 0 then
        -- LLUVIA DE ORO: abanico amplio de 7 monedas
        enemy.aiTimer = 2.4
        for k = -3, 3 do
          addBossShot(enemy.x, enemy.y - 12, base + k * 0.26, 205, "duendes", { radius = 10 })
        end
      else
        -- MONEDAS CAZADORAS: 3 monedas que te persiguen + trampa bajo tus pies
        enemy.aiTimer = 2.6
        for k = -1, 1 do
          addBossShot(enemy.x, enemy.y - 12, base + k * 0.4, 175, "duendes", { radius = 10, homing = 1.4 })
        end
        table.insert(game.duendeTraps, {
          x = player.x + (love.math.random() - 0.5) * 60,
          y = player.y + (love.math.random() - 0.5) * 60,
          life = 20,
        })
      end
    end

  elseif id == "las_animas" then
    -- =========================================================================
    -- LAS ANIMAS: Procesion con cirios
    -- =========================================================================
    local spd = enemy.speed or 42
    enemy.x = enemy.x + normX * spd * dt
    enemy.y = enemy.y + normY * spd * dt

    if enemy.aiTimer <= 0 then
      enemy.atkCount = (enemy.atkCount or 0) + 1
      enemy.attackAnim = 0.7; enemy.attackAnimMax = 0.7
      local base = math.atan2(dy, dx)
      if enemy.atkCount % 2 == 0 then
        -- PROCESIÓN DE CIRIOS: muralla circular de llamas lentas que se expande
        enemy.aiTimer = 3.8
        for k = 0, 7 do
          addBossShot(enemy.x, enemy.y - 20, base + k / 8 * math.pi * 2, 95, "animas", { radius = 12 })
        end
      else
        -- ALMAS EN PENA: 2 cirios que te persiguen lentamente
        enemy.aiTimer = 2.8
        for k = -1, 1, 2 do
          addBossShot(enemy.x, enemy.y - 20, base + k * 0.3, 120, "animas", { radius = 12, homing = 0.9 })
        end
      end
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
      enemy.atkCount = (enemy.atkCount or 0) + 1
      enemy.attackAnim = 0.7; enemy.attackAnimMax = 0.7
      local base = math.atan2(dy, dx)
      if enemy.atkCount % 3 == 0 then
        -- ESTRELLA PERSEGUIDORA: una estrella mágica que te caza
        enemy.aiTimer = 2.2
        addBossShot(enemy.x, enemy.y - 15, base, 170, "brujas", { radius = 12, homing = 1.6 })
      else
        -- LLUVIA DE ESTRELLAS: abanico de 4 estrellas veloces
        enemy.aiTimer = 2.3
        for k = 0, 3 do
          addBossShot(enemy.x, enemy.y - 15, base + (k - 1.5) * 0.24, 225, "brujas", { radius = 12 })
        end
      end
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
  Audio.playSfx("enemyDeath", defeated.isBoss and 1.0 or 0.7)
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
  if love.math.random() < 0.45 or (game.player.stoneDropBonus and love.math.random() < 0.9) then
    table.insert(game.droppedPebbles, {
      x = defeated.x,
      y = defeated.y,
      life = 20,
    })
  end
  -- Tajada 4: mañas al morir
  if defeated.explodes then
    game.screenShake = math.max(game.screenShake or 0, 0.3)
    Audio.playSfx("boss_cambiaformas", 0.55)
    table.insert(game.bossEffects, { kind = "ability_burst", color = { 1.0, 0.45, 0.12 }, x = defeated.x, y = defeated.y, radius = 16, maxRadius = 120, life = 0.5 })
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
    for _ = 1, defeated.splits do
      local ang = love.math.random() * math.pi * 2
      table.insert(game.enemies, {
        isBoss = false,
        x = clamp(defeated.x + math.cos(ang) * 14, 20, game.worldWidth - 20),
        y = clamp(defeated.y + math.sin(ang) * 14, 40, game.worldHeight - 20),
        width = 26 * 0.5, height = 34 * 0.5, scale = 0.5,
        speed = (defeated.speed or 80) * 1.25,
        hp = 1, maxHp = 1, shape = "larva",
        ranged = false, shootInterval = 0, shootTimer = 999,
        touchDmg = 5, touchCD = 0, hitFlash = 0, walkTimer = 0,
        palette = defeated.palette,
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
    elseif enemy.isBoss then
      updateVenezuelanBoss(enemy, dt)
    else
      updateMonster(enemy, dt)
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
  for ei = #(game.bossEffects or {}), 1, -1 do
    local eff = game.bossEffects[ei]
    eff.life = eff.life - dt
    if eff.kind == "llorona_scream" or eff.kind == "silbon_whistle" then
      eff.radius = eff.radius + ((eff.maxRadius or 180) - eff.radius) * 4 * dt
    elseif eff.kind == "golem_slam" or eff.kind == "dust_burst" then
      eff.radius = eff.radius + ((eff.maxRadius or 90) - eff.radius) * 6 * dt
    end
    if eff.life <= 0 then
      table.remove(game.bossEffects, ei)
    end
  end

  -- Trampas de duendes
  for ti = #(game.duendeTraps or {}), 1, -1 do
    local tr = game.duendeTraps[ti]
    tr.life = tr.life - dt
    local dTr = length(game.player.x - tr.x, game.player.y - tr.y)
    if dTr < 22 then
      local dmg = math.floor(10 * (game.player.fearResistance or 1.0))
      game.fear = math.min(100, game.fear + dmg)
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
      Audio.playSfx("pickup", (peb.isGold or peb.isLoot) and 0.8 or 0.45)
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

  if not player.beast and length(game.aimInput.x, game.aimInput.y) > 0 then   -- la bestia no lanza piedras
    if game.stoneCooldown <= 0 then
      if (player.stones or 0) > 0 then
        player.stones = player.stones - 1
        Audio.playSfx("throw", 0.5)
        player.throwTimer = 0.28 -- secuencia de lanzamiento (4 cuadros)
        player.aimFacingX = game.aimInput.x
        local count = player.projectileCount or 1
        local speed = player.stoneSpeed or 390
        local baseVx = game.aimInput.x * speed
        local baseVy = game.aimInput.y * speed
        local baseAngle = math.atan2(baseVy, baseVx)
        local spread = 0.22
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
            pierce = player.stonePierce or 1,
            bounce = player.stoneBounce or 0,
            hitEnemies = {},
            rotation = love.math.random() * math.pi * 2,
            spin = (love.math.random() > 0.5 and 1 or -1) * (10 + love.math.random() * 8),
          })
        end


        game.stoneCooldown = player.fireCooldown or 0.38
      else
        player.emptyPouchFlash = 0.25
        game.stoneCooldown = 0.16
      end
    end
  end

  local playerLeft, playerTop, playerWidth, playerHeight = playerBoundsAt(game.player.x, game.player.y)
  for index = #game.fearShots, 1, -1 do
    local shot = game.fearShots[index]
    -- Movimiento especial de proyectiles de jefe
    if shot.waveAmp then
      -- Avance serpenteante: oscila perpendicular al rumbo (olas)
      shot.phase = (shot.phase or 0) + (shot.waveFreq or 6) * dt
      local fx, fy = math.cos(shot.ang or 0), math.sin(shot.ang or 0)
      local perp = math.cos(shot.phase) * shot.waveAmp
      shot.vx = fx * (shot.speed or 160) - fy * perp
      shot.vy = fy * (shot.speed or 160) + fx * perp
    elseif shot.homing and (shot.animTime or 0) < (shot.homeFor or 1.6) then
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
    local maxLife = shot.homing and 4.0 or 5.5
    if shot.animTime > maxLife then
      -- Caducidad: ningún proyectil se queda flotando para siempre
      table.remove(game.fearShots, index)
    elseif overlapsCircleRect(shot.x, shot.y, shot.radius, playerLeft, playerTop, playerWidth, playerHeight) then
      damagePlayerFear(20, shot)
      table.remove(game.fearShots, index)
    elseif shot.x < 0 or shot.x > game.worldWidth or shot.y < 0 or shot.y > game.worldHeight then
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

    stone.x = stone.x + stone.vx * dt
    stone.y = stone.y + stone.vy * dt
    stone.rotation = (stone.rotation or 0) + (stone.spin or 12) * dt
    for _, enemy in ipairs(game.enemies) do
      local left, top = enemy.x - enemy.width / 2, enemy.y - enemy.height
      if not enemy.burrowed and (enemy.hp or 1) > 0 and not stone.hitEnemies[enemy] and overlapsCircleRect(stone.x, stone.y, stone.radius, left, top, enemy.width, enemy.height) then
        stone.hitEnemies[enemy] = true
        local dmg = stone.isBeastClaw and 2 or 1
        enemy.hp = (enemy.hp or 1) - dmg
        enemy.hitFlash = 0.18
        Audio.playSfx("roar", 0.7)

        -- Gran empuje si es Garra del Cambiaformas
        if stone.isBeastClaw then
          local sMag = length(stone.vx, stone.vy)
          local sNormX = sMag > 0 and (stone.vx / sMag) or 1
          local sNormY = sMag > 0 and (stone.vy / sMag) or 0
          enemy.x = clamp(enemy.x + sNormX * 85, 20, game.worldWidth - 20)
          enemy.y = clamp(enemy.y + sNormY * 85, 40, game.worldHeight - 20)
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
        break
      end
    end
    -- la piedra pudo gastarse (y salir de la lista) en el golpe
    if game.stones[index] == stone and (stone.x < 0 or stone.x > game.worldWidth or stone.y < 0 or stone.y > game.worldHeight) then
      table.remove(game.stones, index)
    end
  end

  -- Muere todo el que quedó sin vida, sea por piedra, embestida, cirio u otra habilidad
  for index = #game.enemies, 1, -1 do
    if (game.enemies[index].hp or 1) <= 0 then defeatEnemy(index) end
  end
end

local function cameraOffset()
  local width, height = screenDims()
  return clamp(game.player.x - width / 2, 0, math.max(0, game.worldWidth - width)),
    clamp(game.player.y - height / 2, 0, math.max(0, game.worldHeight - height))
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

local function pxDisc(cx, cy, r, cell)
  cell = cell or 3
  local x0 = math.floor((cx - r) / cell) * cell
  local y0 = math.floor((cy - r) / cell) * cell
  local ox = cx - cell / 2 - x0
  for yy = y0, cy + r, cell do                       -- una franja por fila (no un rect por celda)
    local dy = yy + cell / 2 - cy
    local h2 = r * r - dy * dy
    if h2 >= 0 then
      local h = math.sqrt(h2)
      local a, b = math.ceil((ox - h) / cell), math.floor((ox + h) / cell)
      if b >= a then love.graphics.rectangle("fill", x0 + a * cell, yy, (b - a + 1) * cell, cell) end
    end
  end
end

local function pxRing(cx, cy, r, cell, thick)
  cell = cell or 3; thick = thick or cell + 1
  local x0 = math.floor((cx - r) / cell) * cell
  local y0 = math.floor((cy - r) / cell) * cell
  local ox = cx - cell / 2 - x0
  local function span(yy, a, b)
    if b >= a then love.graphics.rectangle("fill", x0 + a * cell, yy, (b - a + 1) * cell, cell) end
  end
  for yy = y0, cy + r, cell do
    local dy = yy + cell / 2 - cy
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

local function paintTrunk(scale)
  local x, y, cx = 0, 0, 0

  -- Sombra nocturna profunda sobre el suelo
  love.graphics.setColor(0.010, 0.026, 0.022, 0.62)
  love.graphics.ellipse("fill", x, y - 2 * scale, 29 * scale, 8.5 * scale)

  -- Halo frío de luna detrás de la copa: separa la silueta del fondo negro
  love.graphics.setColor(0.09, 0.16, 0.17, 0.10)
  love.graphics.circle("fill", cx * 0.5 + x * 0.5, y - 54 * scale, 38 * scale)

  -- Raíces que se aferran al suelo
  love.graphics.setColor(0.085, 0.064, 0.050)
  love.graphics.setLineWidth(math.max(1.5, 2.3 * scale))
  for i = -1, 1 do
    love.graphics.line(x + i * 2 * scale, y - 8 * scale, x + i * 9 * scale, y + 2 * scale)
  end
  love.graphics.setLineWidth(1)

  -- Tronco cónico (más ancho en la base) con corteza y lados de luz/sombra
  local tw = 8 * scale
  local topY = y - 30 * scale
  love.graphics.setColor(0.125, 0.092, 0.070)                 -- corteza media
  love.graphics.polygon("fill", x - tw, y + 1, x - tw * 0.5, topY, x + tw * 0.5, topY, x + tw, y + 1)
  love.graphics.setColor(0.195, 0.145, 0.105)                 -- lado iluminado (izq)
  love.graphics.polygon("fill", x - tw, y + 1, x - tw * 0.5, topY, x - tw * 0.12, topY, x - tw * 0.42, y + 1)
  love.graphics.setColor(0.065, 0.047, 0.036)                 -- lado en sombra (der)
  love.graphics.polygon("fill", x + tw, y + 1, x + tw * 0.5, topY, x + tw * 0.18, topY, x + tw * 0.5, y + 1)
  love.graphics.setColor(0.048, 0.034, 0.027)                 -- grieta vertical
  love.graphics.setLineWidth(math.max(1, 1.1 * scale))
  love.graphics.line(x - 0.5 * scale, y - 4 * scale, x + 0.5 * scale, y - 26 * scale)
  love.graphics.setLineWidth(1)
  love.graphics.circle("fill", x + 2.5 * scale, y - 17 * scale, 1.5 * scale)  -- nudo

end

local function paintCanopy(scale, seed)
  local y, cx = 0, 0
  -- Follaje: masa densa con borde irregular (grumos de pino), en capas de tono
  local function clump(ox, oy, r, c)
    love.graphics.setColor(c[1], c[2], c[3])
    pxDisc(cx + ox * scale, y + oy * scale, r * scale, 3)
  end
  local shad = { 0.020, 0.052, 0.041 }      -- sombra profunda (más oscura = más contraste)
  local base = { 0.044, 0.098, 0.077 }
  local mid  = { 0.078, 0.152, 0.118 }
  local lit  = { 0.140, 0.240, 0.188 }      -- luz de luna (más brillante = resalta)
  -- sombra inferior (densifica la base)
  clump(0, -30, 25, shad); clump(-15, -34, 15, shad); clump(15, -34, 15, shad)
  -- masa base
  clump(0, -37, 24, base); clump(-16, -41, 15, base); clump(16, -41, 15, base)
  -- borde irregular: tufos de aguja alrededor
  for i = 0, 11 do
    local a = i / 12 * math.pi * 2
    local rr = 22 + math.sin(seed + i * 1.7) * 5
    clump(math.cos(a) * rr * 0.92, -43 + math.sin(a) * rr * 0.55, 5.5 + (i % 3), base)
  end
  -- capa media
  clump(-4, -50, 18, mid); clump(12, -48, 12, mid); clump(2, -45, 16, mid)
  -- copa iluminada + borde de luz de luna (rim-light) en el arco superior-izq
  clump(-2, -60, 13, mid); clump(-7, -62, 9, lit); clump(-12, -56, 7, lit)
  clump(-16, -48, 6, lit); clump(2, -64, 7, lit); clump(-9, -52, 5, lit)
  -- huecos oscuros interiores (dan profundidad)
  love.graphics.setColor(shad[1], shad[2], shad[3], 0.7)
  pxDisc(cx + 7 * scale, y - 44 * scale, 4 * scale, 3)
  pxDisc(cx - 10 * scale, y - 38 * scale, 3 * scale, 3)

  -- Ramitas secas que asoman por encima de la copa (toque tenebroso)
  love.graphics.setColor(0.055, 0.045, 0.040, 0.9)
  love.graphics.setLineWidth(math.max(1, 1.1 * scale))
  love.graphics.line(cx - 4 * scale, y - 60 * scale, cx - 11 * scale, y - 72 * scale, cx - 15 * scale, y - 70 * scale)
  love.graphics.line(cx - 11 * scale, y - 72 * scale, cx - 9 * scale, y - 78 * scale)
  love.graphics.line(cx + 5 * scale, y - 61 * scale, cx + 12 * scale, y - 73 * scale, cx + 16 * scale, y - 71 * scale)
  love.graphics.setLineWidth(1)

  -- Destellos de luna en el borde superior-izquierdo (volumen y brillo)
  love.graphics.setColor(0.32, 0.50, 0.44, 0.78)
  pxDisc(cx - 10 * scale, y - 64 * scale, 3.2 * scale, 2)
  pxDisc(cx - 15 * scale, y - 54 * scale, 2.4 * scale, 2)
  pxDisc(cx - 4 * scale, y - 66 * scale, 2.2 * scale, 2)
  love.graphics.setColor(0.46, 0.62, 0.54, 0.55)
  pxDisc(cx - 8 * scale, y - 67 * scale, 1.5 * scale, 2)
  pxDisc(cx - 13 * scale, y - 58 * scale, 1.3 * scale, 2)
end

-- El tronco y la copa se hornean una vez por árbol; la copa se balancea al dibujarla.
local function drawTree(tree)
  local scale = tree.scale
  local seed = tree.seed or (tree.x * 0.13 + tree.y * 0.07)
  local ox, oy = math.ceil(40 * scale) + 4, math.ceil(94 * scale) + 4
  if not tree.trunkImg then
    local w, h = ox * 2, oy + math.ceil(8 * scale) + 4
    tree.trunkImg = bakeImage(w, h, ox, oy, function() paintTrunk(scale) end)
    tree.canopyImg = bakeImage(w, h, ox, oy, function() paintCanopy(scale, seed) end)
  end
  local sway = math.sin((game.elapsed or 0) * 0.6 + seed) * 1.3 * scale
  love.graphics.setColor(1, 1, 1, 1)
  love.graphics.setBlendMode("alpha", "premultiplied")
  love.graphics.draw(tree.trunkImg, tree.x, tree.y, 0, 1, 1, ox, oy)
  love.graphics.draw(tree.canopyImg, tree.x + sway, tree.y, 0, 1, 1, ox, oy)
  love.graphics.setBlendMode("alpha")
end

local function drawStone(stone)
  love.graphics.push()
  love.graphics.translate(stone.x, stone.y)

  if stone.isBeastClaw then
    local angle = math.atan2(stone.vy, stone.vx)
    love.graphics.rotate(angle)
    love.graphics.setColor(1.0, 0.25, 0.10, 0.38)
    pxDisc(0, 0, stone.radius * 1.8, 3)
    love.graphics.setColor(1.0, 0.15, 0.12)
    love.graphics.polygon("fill", -14, -10, 16, -6, -8, -3)
    love.graphics.polygon("fill", -16, 0, 18, 0, -10, 3)
    love.graphics.polygon("fill", -14, 10, 16, 6, -8, 3)
    love.graphics.setColor(1.0, 0.88, 0.30)
    love.graphics.polygon("fill", -8, -3, 10, 0, -8, 3)
  elseif stone.isArcaneStar then
    love.graphics.rotate(stone.rotation or 0)
    love.graphics.setColor(0.85, 0.30, 1.0, 0.40)
    pxDisc(0, 0, 14, 3)
    love.graphics.setColor(0.95, 0.60, 1.0)
    love.graphics.polygon("fill", 0, -12, 3, -3, 12, 0, 3, 3, 0, 12, -3, 3, -12, 0, -3, -3)
    love.graphics.setColor(1, 1, 1, 0.95)
    pxDisc(0, 0, 3, 2)
  else
    love.graphics.rotate(stone.rotation or 0)
    local r = stone.radius
    local p1x, p1y = -r * 0.85, -r * 0.55
    local p2x, p2y = -r * 0.25, -r * 0.95
    local p3x, p3y =  r * 0.65, -r * 0.80
    local p4x, p4y =  r * 0.95, -r * 0.15
    local p5x, p5y =  r * 0.75,  r * 0.70
    local p6x, p6y =  r * 0.10,  r * 0.95
    local p7x, p7y = -r * 0.70,  r * 0.75
    local p8x, p8y = -r * 0.95,  r * 0.05

    love.graphics.setColor(0.48, 0.46, 0.44)
    love.graphics.polygon("fill", p1x, p1y, p2x, p2y, p3x, p3y, p4x, p4y, p5x, p5y, p6x, p6y, p7x, p7y, p8x, p8y)

    love.graphics.setColor(0.28, 0.27, 0.26)
    love.graphics.polygon("fill", 0, 0, p4x, p4y, p5x, p5y, p6x, p6y)
    love.graphics.polygon("fill", 0, 0, p6x, p6y, p7x, p7y)

    love.graphics.setColor(0.68, 0.66, 0.63)
    love.graphics.polygon("fill", 0, 0, p1x, p1y, p2x, p2y, p3x, p3y)

    love.graphics.setColor(0.82, 0.80, 0.77)
    love.graphics.polygon("fill", 0, 0, p2x, p2y, p3x * 0.7, p3y * 0.7)

    love.graphics.setColor(0.20, 0.19, 0.18, 0.85)
    love.graphics.setLineWidth(1)
    love.graphics.line(0, 0, p1x * 0.7, p1y * 0.7)
    love.graphics.line(0, 0, p5x * 0.75, p5y * 0.75)
    love.graphics.line(p2x * 0.5, p2y * 0.5, p8x * 0.5, p8y * 0.5)

    love.graphics.setColor(0.90, 0.88, 0.85, 0.8)
    love.graphics.points(r * 0.25, -r * 0.2, -r * 0.3, r * 0.15)
    love.graphics.setColor(0.15, 0.14, 0.13, 0.8)
    love.graphics.points(-r * 0.1, -r * 0.4, r * 0.35, r * 0.3)

    love.graphics.setColor(0.24, 0.23, 0.22)
    love.graphics.polygon("line", p1x, p1y, p2x, p2y, p3x, p3y, p4x, p4y, p5x, p5y, p6x, p6y, p7x, p7y, p8x, p8y)
  end

  love.graphics.pop()
end

local function drawFearShot(shot)
  local x, y, r = shot.x, shot.y, shot.radius
  local t = (shot.animTime or game.elapsed or 0) * 8
  local dirX, dirY = shot.vx or 0, shot.vy or 0
  local mag = length(dirX, dirY)
  local normX, normY = 0, 0
  if mag > 0 then normX, normY = dirX / mag, dirY / mag end

  local sType = shot.shotType or "fear"

  if sType == "silbon" then
    -- Proyectil de El Silbón: fragmento de hueso giratorio y estela de silbido dorada
    love.graphics.setColor(1, 0.85, 0.35, 0.3)
    pxDisc(x - normX * 8, y - normY * 8, r * 0.8, 2)
    love.graphics.push()
    love.graphics.translate(x, y)
    love.graphics.rotate(t * 2.2)
    love.graphics.setColor(0.96, 0.94, 0.88)
    love.graphics.rectangle("fill", -7, -2.5, 14, 5)
    pxDisc(-7, -3, 3, 2)
    pxDisc(-7, 3, 3, 2)
    pxDisc(7, -3, 3, 2)
    pxDisc(7, 3, 3, 2)
    love.graphics.pop()
    return

  elseif sType == "llorona" then
    -- Proyectil de La Llorona: lágrima espectral cian con estela de agua luminosa
    love.graphics.setColor(0.30, 0.80, 1.0, 0.28)
    pxDisc(x, y, r * 1.5, 2)
    love.graphics.setColor(0.55, 0.90, 1.0, 0.85)
    pxDisc(x, y, r * 0.85, 2)
    love.graphics.setColor(1, 1, 1, 0.95)
    pxDisc(x - normX * 3, y - normY * 3, r * 0.4, 2)
    return

  elseif sType == "cabron" then
    -- Proyectil de El Cabrón: tajo de fuego carmesí
    love.graphics.setColor(1.0, 0.25, 0.15, 0.35)
    pxDisc(x, y, r * 1.5, 2)
    love.graphics.push()
    love.graphics.translate(x, y)
    love.graphics.rotate(math.atan2(dirY, dirX))
    love.graphics.setColor(1.0, 0.38, 0.20)
    love.graphics.polygon("fill", -13, -6, 12, 0, -13, 6)
    love.graphics.setColor(1.0, 0.88, 0.35)
    pxDisc(3, 0, 3, 2)
    love.graphics.pop()
    return

  elseif sType == "duendes" then
    -- Proyectil de Los Duendes: moneda de oro giratoria y esporas verdes
    love.graphics.setColor(0.4, 0.92, 0.4, 0.32)
    pxDisc(x - normX * 8, y - normY * 8, r * 0.75, 2)
    love.graphics.setColor(1.0, 0.85, 0.20, 0.95)
    pxDisc(x, y, r * 0.8, 2)
    love.graphics.setColor(0.85, 0.65, 0.10)
    pxRing(x, y, r * 0.8, 2)
    love.graphics.setColor(1, 1, 0.8, 0.9)
    pxDisc(x - 2, y - 2, r * 0.3, 2)
    return

  elseif sType == "animas" then
    -- Proyectil de Las Ánimas: cirio espectral con llama dorada
    love.graphics.setColor(1.0, 0.88, 0.40, 0.38)
    pxDisc(x, y, r * 1.5, 2)
    love.graphics.setColor(1.0, 0.82, 0.25, 0.95)
    pxDisc(x, y, r * 0.8, 2)
    love.graphics.setColor(1, 1, 1, 0.98)
    pxDisc(x, y, r * 0.4, 2)
    return

  elseif sType == "brujas" then
    -- Proyectil de Las Brujas: estrella mágica púrpura de 4 puntas
    love.graphics.setColor(0.85, 0.35, 1.0, 0.35)
    pxDisc(x, y, r * 1.5, 2)
    love.graphics.push()
    love.graphics.translate(x, y)
    love.graphics.rotate(t * 3)
    love.graphics.setColor(0.92, 0.60, 1.0, 0.95)
    love.graphics.polygon("fill", 0, -11, 3, -3, 11, 0, 3, 3, 0, 11, -3, 3, -11, 0, -3, -3)
    love.graphics.setColor(1, 1, 1, 0.9)
    pxDisc(0, 0, 2.5, 2)
    love.graphics.pop()
    return

  elseif sType == "beast_spit" then
    -- BESTIA: escupitajo tóxico con estela de gotas, teñido con su color
    local c = shot.color or { 1.0, 0.5, 0.2 }
    love.graphics.setColor(c[1], c[2], c[3], 0.28); pxDisc(x - normX * 7, y - normY * 7, r * 0.55, 2)
    love.graphics.setColor(c[1], c[2], c[3], 0.30); pxDisc(x, y, r * 1.6, 2)
    love.graphics.setColor(c[1], c[2], c[3], 0.96); pxDisc(x, y, r, 2)
    love.graphics.setColor(0.08, 0.04, 0.02, 0.8); pxDisc(x + normX * 1.5, y + normY * 1.5, r * 0.45, 2)
    love.graphics.setColor(1, 1, 1, 0.85); pxDisc(x - normX * 2.5, y - normY * 2.5, r * 0.35, 2)
    return

  elseif sType == "wraith_bolt" then
    -- ESPECTRO: orbe anímico perseguidor con cola fantasmal y cuencas huecas
    local c = shot.color or { 0.4, 0.9, 1.0 }
    for i = 1, 3 do
      local o = i * r * 0.65
      love.graphics.setColor(c[1], c[2], c[3], 0.30 - i * 0.08)
      pxDisc(x - normX * o, y - normY * o, r * (0.95 - i * 0.22), 2)
    end
    love.graphics.setColor(c[1], c[2], c[3], 0.35); pxDisc(x, y, r * 1.5, 2)
    love.graphics.setColor(c[1], c[2], c[3], 0.92); pxDisc(x, y, r * 0.9, 2)
    local ex = normX * r * 0.25
    love.graphics.setColor(0.02, 0.04, 0.06, 0.85)
    pxDisc(x - normY * 2.6 + ex, y + normX * 2.6, r * 0.3, 2)
    pxDisc(x + normY * 2.6 + ex, y - normX * 2.6, r * 0.3, 2)
    return

  elseif sType == "eye_beam" then
    -- OJO: dardo de mirada alargado y veloz en su color
    local c = shot.color or { 0.85, 0.35, 1.0 }
    love.graphics.push(); love.graphics.translate(x, y); love.graphics.rotate(math.atan2(dirY, dirX))
    love.graphics.setColor(c[1], c[2], c[3], 0.30); love.graphics.ellipse("fill", -r * 0.6, 0, r * 2.6, r * 0.95)
    love.graphics.setColor(c[1], c[2], c[3], 0.95); love.graphics.ellipse("fill", 0, 0, r * 1.7, r * 0.55)
    love.graphics.setColor(1, 1, 1, 0.92); pxDisc(r * 0.7, 0, r * 0.42, 2)
    love.graphics.pop()
    return
  end

  -- Estela de miedo ondulante (3 colas espectrales detrás)
  for i = 1, 3 do
    local offset = i * (r * 0.75)
    local wave = math.sin(t + i * 1.5) * (r * 0.4)
    local perpX, perpY = -normY * wave, normX * wave
    local trailX = x - normX * offset + perpX
    local trailY = y - normY * offset + perpY
    local alpha = 0.45 - i * 0.12
    love.graphics.setColor(0.65, 0.25, 0.95, alpha)
    pxDisc(trailX, trailY, r * (0.85 - i * 0.2), 2)
    love.graphics.setColor(0.35, 0.05, 0.60, alpha * 0.8)
    pxDisc(trailX, trailY, r * (0.55 - i * 0.15), 2)
  end

  -- Halo exterior pulsante de miedo (resplandor espectral)
  local pulse = 1 + math.sin(t * 1.2) * 0.15
  love.graphics.setColor(0.85, 0.35, 1.0, 0.35)
  pxDisc(x, y, r * 1.45 * pulse, 2)
  love.graphics.setColor(0.68, 0.18, 0.90, 0.6)
  pxDisc(x, y, r * 1.15 * pulse, 2)

  -- Manto de pesadilla
  love.graphics.setColor(0.45, 0.08, 0.70)
  pxDisc(x, y, r, 2)

  -- Núcleo abisal oscuro
  love.graphics.setColor(0.12, 0.02, 0.22, 0.95)
  pxDisc(x, y, r * 0.65, 2)

  -- Ojos espectrales que miran hacia adelante
  local eyeOffX = normX * (r * 0.25)
  local eyeOffY = normY * (r * 0.25)
  local perpX, perpY = -normY * (r * 0.35), normX * (r * 0.35)

  love.graphics.setColor(1.0, 0.2, 0.3, 0.95)
  pxDisc(x + eyeOffX + perpX, y + eyeOffY + perpY, 1.8, 2)
  pxDisc(x + eyeOffX - perpX, y + eyeOffY - perpY, 1.8, 2)
  love.graphics.setColor(1.0, 0.9, 0.95)
  pxDisc(x + eyeOffX + perpX + normX * 0.5, y + eyeOffY + perpY + normY * 0.5, 0.8, 2)
  pxDisc(x + eyeOffX - perpX + normX * 0.5, y + eyeOffY - perpY + normY * 0.5, 0.8, 2)
end

local drawScaredBoy   -- (definido más abajo) niño del miedo agachado; se usa en la derrota

-- Cambiaformas: cuerpo fijo + 4 patas que galopan (recortes del mismo sprite)
local BEAST_LEGS = { { 2, 8, 0 }, { 10, 8, 2.2 }, { 29, 9, 3.4 }, { 38, 13, 5.4 } }   -- x, ancho, desfase
local function drawBeastSprite(img, phase, swing)
  local iw, ih = img:getDimensions()
  if not game.beastQuads then
    local q = { body = love.graphics.newQuad(0, 0, iw, 22, iw, ih), snout = love.graphics.newQuad(52, 22, 12, 4, iw, ih) }
    for i, l in ipairs(BEAST_LEGS) do q[i] = love.graphics.newQuad(l[1], 21, l[2], ih - 21, iw, ih) end
    game.beastQuads = q
  end
  local q = game.beastQuads
  for i, l in ipairs(BEAST_LEGS) do
    local lift = math.floor(math.max(0, math.cos(phase + l[3])) * swing * 0.7 + 0.5)
    love.graphics.draw(img, q[i], l[1] - iw / 2 + math.floor(math.sin(phase + l[3]) * swing + 0.5), 21 - ih - lift)
  end
  love.graphics.draw(img, q.body, -iw / 2, -ih)
  love.graphics.draw(img, q.snout, 52 - iw / 2, 22 - ih)
end

local function drawBeast(player)
  local b, bd = player.beast, player.beastDash
  local x, y = player.x, player.y
  local morphing = b.morph > 0
  local mp = morphing and clamp(1 - b.morph / BEAST_MORPH, 0, 1) or 1
  local lookX = bd and bd.dirX or (b.aimHold > 0 and b.aimX or player.facingX or 0)
  if math.abs(lookX) > 0.15 then b.flip = lookX < 0 and -1 or 1 end
  local flip = b.flip or 1
  local img = game.beastSprite
  local phase = player.walkTimer or 0

  -- Pose: galope normal, agazapado antes del salto, y salto en arco durante la embestida
  local hop, tilt, sx, sy, swing = 0, 0, 2, 2, player.isMoving and 3 or 0
  if bd and bd.windup > 0 then
    sx, sy, x = 2.15, 1.6, x - bd.dirX * 7
  elseif bd then
    local p = 1 - bd.time / bd.total
    hop, tilt, sx, swing = math.sin(p * math.pi) * 24, (p - 0.5) * 0.45, 2.2, 5
  elseif player.isMoving then
    hop, tilt = math.abs(math.sin(phase * 0.5)) * 5, math.sin(phase) * 0.05
  end

  -- Sombra de contacto (se encoge al despegar)
  love.graphics.setColor(0.02, 0.05, 0.03, 0.5)
  love.graphics.ellipse("fill", x, y - 1, 44 - hop * 0.6, 9 - hop * 0.12)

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

  local function sprite(ox, oy, r, g, bl, a, grow)
    love.graphics.push()
    love.graphics.translate(math.floor(x + ox), math.floor(y - hop + oy))
    love.graphics.scale(flip * sx * grow, sy * grow)
    love.graphics.rotate(tilt)
    love.graphics.setColor(r, g, bl, a)
    drawBeastSprite(img, phase, swing)
    love.graphics.pop()
  end

  if morphing and mp < 0.45 and game.playerSprites then
    -- Primera mitad: el niño se encoge, tiembla y se oscurece
    local boy = game.playerSprites.front
    local jitter = math.sin((game.elapsed or 0) * 70) * (2 * mp)
    local bs = 1.0 * (1 + mp * 0.25)
    love.graphics.setColor(1 - mp * 0.55, 1 - mp * 0.65, 1 - mp * 0.65, 1)
    love.graphics.draw(boy, x + jitter, y, 0, flip * bs, bs, boy:getWidth() / 2, 57)
  elseif img then
    if bd and bd.windup <= 0 then      -- estela
      for i = 3, 1, -1 do sprite(-bd.dirX * i * 20, -bd.dirY * i * 20, 1.0, 0.50, 0.25, 0.50 - i * 0.11, 1) end
    end
    if not morphing then
      -- Aura roja para distinguirte del jefe; parpadea cuando se acaba la forma
      local ending = b.time < 1.8 and math.sin(b.time * 18) > 0
      love.graphics.setBlendMode("add")
      for _, o in ipairs({ { -3, 0 }, { 3, 0 }, { 0, -3 }, { 0, 3 } }) do
        sprite(o[1], o[2], 0.85, ending and 0.85 or 0.28, ending and 0.7 or 0.12, ending and 0.5 or 0.22, 1)
      end
      love.graphics.setBlendMode("alpha")
    end
    sprite(0, 0, 1, 1, 1, 1, morphing and (0.65 + (mp - 0.45) / 0.55 * 0.35) or 1)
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

local function drawPlayer(player)
  local x, y = player.x, player.y
  -- En la DERROTA, el personaje se agacha abrazando las rodillas y tiembla,
  -- aquí mismo en el campo (la cámara le hace zoom en drawWorld).
  if game.state == "gameover" then
    drawScaredBoy(x, y, 0.40)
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

  -- 1. Sombra suave de contacto
  love.graphics.setColor(0.05, 0.13, 0.08, 0.45)
  love.graphics.ellipse("fill", 0, -1, 16, 5)
  love.graphics.setColor(0.04, 0.10, 0.06, 0.30)
  love.graphics.ellipse("fill", 0, -1, 20, 6.5)

  -- Si hay sprites pixel-art del niño, se animan y se omite el personaje por formas
  if game.playerSprites then
    local sp = game.playerSprites
    local img, flipRef
    if (player.throwTimer or 0) > 0 then
      local prog = 1 - (player.throwTimer / 0.28)
      local fi = math.min(4, math.max(1, math.floor(prog * 4) + 1))
      img = sp.throw[fi]
      flipRef = (player.aimFacingX ~= 0 and player.aimFacingX) or facingX
    elseif player.isMoving then
      local fi = (math.floor((player.walkTimer or 0) * 0.95) % 6) + 1
      img = sp.walk[fi]
      flipRef = facingX
    else
      img = sp.front
      flipRef = facingX
    end
    local iw, ih = img:getWidth(), img:getHeight()
    local spr = 1.4 -- escala del sprite (44x60) a un tamano acorde en pantalla
    local flip = ((flipRef or 0) < -0.15) and -1 or 1
    love.graphics.setColor(1, 1, 1, 1)
    love.graphics.draw(img, 0, -bodyBob, 0, flip * spr, spr, iw / 2, 57)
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

local function drawVenezuelanBoss(enemy)
  local x, y = enemy.x, enemy.y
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

  -- === Sprite pixel-art del jefe (si existe); si no, respaldo por formas ===
  local bossSpr = game.bossSprites and game.bossSprites[id]
  if bossSpr then
    -- Elegir set segun el estado: ataque (lanzar/zarpazo/hechizo) o locomocion
    local frames, img
    local atkSet = bossSpr.attack
    if atkSet and #atkSet > 0 and (enemy.attackAnim or 0) > 0 then
      local maxA = enemy.attackAnimMax or enemy.attackAnim
      local prog = 1 - (enemy.attackAnim / maxA)
      local fi = math.min(#atkSet, math.max(1, math.floor(prog * #atkSet) + 1))
      img = atkSet[fi]
    else
      frames = bossSpr.walk
      local fi = (math.floor(phase * 0.6) % #frames) + 1
      img = frames[fi]
    end
    local iw, ih = img:getWidth(), img:getHeight()
    local bscale = 62 / ih
    -- Sombra de contacto bajo el jefe
    love.graphics.setColor(0.02, 0.02, 0.03, 0.55)
    love.graphics.ellipse("fill", 0, -1, 22, 7)
    love.graphics.setColor(1, 1, 1, 1)
    love.graphics.draw(img, 0, 1, 0, bscale, bscale, iw / 2, ih)
    -- Flash blanco al recibir daño
    if enemy.hitFlash and enemy.hitFlash > 0 then
      love.graphics.setColor(1, 1, 1, 0.6)
      love.graphics.draw(img, 0, 1, 0, bscale, bscale, iw / 2, ih)
    end
    love.graphics.pop() -- fin de scale lookDir
    -- Mini barra de vida sobre la cabeza del Boss
    if enemy.maxHp and enemy.maxHp > 1 then
      local hpPct = clamp(enemy.hp / enemy.maxHp, 0, 1)
      local bCol = enemy.color or { 1.0, 0.35, 0.40 }
      love.graphics.setColor(0.06, 0.08, 0.10, 0.88)
      love.graphics.rectangle("fill", -24, -66, 48, 6, 2, 2)
      love.graphics.setColor(bCol[1], bCol[2], bCol[3])
      love.graphics.rectangle("fill", -23, -65, 46 * hpPct, 4, 1, 1)
    end
    love.graphics.pop() -- fin de translate(x, y)
    return
  end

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
    love.graphics.rectangle("fill", -24, -66, 48, 6, 2, 2)
    love.graphics.setColor(bCol[1], bCol[2], bCol[3])
    love.graphics.rectangle("fill", -23, -65, 46 * hpPct, 4, 1, 1)
  end

  love.graphics.pop() -- fin de translate(x, y)
end

-- Barra de vida compacta sobre TODO enemigo (oculta solo si va bajo tierra)
local function drawMiniHpBar(enemy)
  if not enemy.maxHp or enemy.burrowed then return end
  local pct = clamp((enemy.hp or 0) / enemy.maxHp, 0, 1)
  local w = math.min(40, 20 + enemy.maxHp * 1.2)
  local bx = enemy.x - w / 2
  local by = enemy.y - (enemy.height or 24) - 12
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

-- Marca de tierra removida mientras un monstruo viaja bajo tierra (larva excavando)
local function drawBurrowMark(enemy)
  local x, y = enemy.x, enemy.y
  local p = enemy.palette or ENEMY_VARIANTS[1]
  local t = game.elapsed or 0
  love.graphics.setColor(0.10, 0.08, 0.06, 0.5)
  love.graphics.ellipse("fill", x, y, 16, 7)                       -- tierra suelta
  love.graphics.setColor(0.17, 0.13, 0.09, 0.9)
  love.graphics.ellipse("fill", x, y - 1.5, 12, 5.5)
  love.graphics.setColor(0.25, 0.18, 0.12, 0.95)
  love.graphics.ellipse("fill", x, y - 2.5 + math.sin(t * 10) * 0.6, 8, 3.8)   -- montículo que empuja
  love.graphics.setColor(0.07, 0.05, 0.03, 0.8); love.graphics.setLineWidth(1.4)
  for k = 0, 5 do                                                  -- grietas radiales
    local a = k / 6 * math.pi * 2 + t * 0.6
    love.graphics.line(x, y - 1, x + math.cos(a) * 13, y - 1 + math.sin(a) * 6)
  end
  love.graphics.setLineWidth(1)
  for k = -1, 1 do                                                 -- terrones saltando
    local bx = x + k * 5
    local by = y - 3 - (math.sin(t * 9 + k) * 0.5 + 0.5) * 3
    love.graphics.setColor(0.22, 0.16, 0.11, 0.85); love.graphics.circle("fill", bx, by, 1.4)
  end
  local gl = p.glow or p.eyeGlow or { 1, 0.4, 0.2 }
  love.graphics.setColor(gl[1], gl[2], gl[3], 0.35 + 0.2 * math.sin(t * 8))    -- brillo acechante
  love.graphics.circle("fill", x, y - 2, 1.6)
end

-- Efectos en el motor para los monstruos sprite: brillo emisivo de ojos + partícula propia.
-- Se dibuja dentro del contexto ya trasladado/escalado del enemigo (origen = su punto de suelo).
local CREEPY_FX = {
  larva  = { ex = 5, frac = 0.20, single = false, part = "drip"  },
  spider = { ex = 2, frac = 0.22, single = false, part = "none"  },
  eye    = { ex = 0, frac = 0.40, single = true,  part = "tear"  },
  wraith = { ex = 3, frac = 0.24, single = false, part = "mist"  },
  maw    = { ex = 6, frac = 0.27, single = false, part = "drool" },
  golem  = { ex = 3, frac = 0.52, single = false, part = "ember" },
}
local function drawCreepyFx(enemy, iw, ih, espr, t, attacking)
  local fx = CREEPY_FX[enemy.shape]; if not fx then return end
  local pal = enemy.palette or {}
  local gl = pal.glow or pal.eyeGlow or pal.eye or { 1, 1, 1 }
  local seed = (enemy.x or 0) * 0.13 + (enemy.y or 0) * 0.07
  local eyeY = (ih * fx.frac - (ih - 1)) * espr
  local eyeX = fx.ex * espr
  -- Brillo emisivo (aditivo) en los ojos; pulsa, y más intenso al atacar
  love.graphics.setBlendMode("add")
  local pulse = 0.5 + 0.5 * math.sin(t * 4 + seed)
  local base = attacking and 1.0 or (0.40 + 0.35 * pulse)
  local R = (attacking and 7 or 5) * espr
  local sides = fx.single and { 0 } or { -1, 1 }
  for _, s in ipairs(sides) do
    love.graphics.setColor(gl[1], gl[2], gl[3], 0.55 * base)
    love.graphics.circle("fill", s * eyeX, eyeY, R)
    love.graphics.setColor(gl[1], gl[2], gl[3], 0.22 * base)
    love.graphics.circle("fill", s * eyeX, eyeY, R * 1.9)
  end
  love.graphics.setBlendMode("alpha")
  -- Partícula de ambiente propia de cada estirpe
  local p = fx.part
  if p == "ember" then                      -- golem: brasas que ascienden
    love.graphics.setBlendMode("add")
    for i = 1, 3 do
      local ph = (t * 0.5 + i * 0.37 + seed) % 1
      local px = (math.sin(seed * 5 + i * 2.1) * 6) * espr
      local py = eyeY + (0.4 - ph) * 30 * espr
      love.graphics.setColor(gl[1], gl[2], gl[3], (1 - ph) * 0.75)
      love.graphics.circle("fill", px, py, 1.6 * espr)
    end
    love.graphics.setBlendMode("alpha")
  elseif p == "mist" then                   -- espectro: bruma que se eleva y disipa
    love.graphics.setBlendMode("add")
    for i = 1, 3 do
      local ph = (t * 0.35 + i * 0.33 + seed) % 1
      local px = (math.sin(seed * 3 + i * 1.7) * 7) * espr
      love.graphics.setColor(gl[1], gl[2], gl[3], (1 - ph) * 0.18)
      love.graphics.circle("fill", px, eyeY + (0.2 - ph) * 24 * espr, (2 + ph * 3) * espr)
    end
    love.graphics.setBlendMode("alpha")
  elseif p == "drip" or p == "drool" then   -- larva/fauces: gota que cae
    local col = (p == "drool") and { 0.9, 0.95, 0.95 } or { gl[1], gl[2], gl[3] }
    local ph = (t * 0.7 + seed) % 1
    local dy = eyeY + ih * 0.35 * espr + ph * 16 * espr
    love.graphics.setColor(col[1], col[2], col[3], (1 - ph) * 0.8)
    love.graphics.circle("fill", (fx.single and 0 or 1) * espr, dy, (1.4 - ph * 0.6) * espr)
  elseif p == "tear" then                   -- ojo: lágrima ocasional
    local ph = (t * 0.4 + seed) % 1
    if ph < 0.5 then
      love.graphics.setColor(gl[1], gl[2], gl[3], (0.5 - ph) * 1.2)
      love.graphics.circle("fill", 2 * espr, eyeY + (ph * 2) * 18 * espr, 1.4 * espr)
    end
  end
end

local function drawEnemy(enemy)
  if enemy.stunTimer and enemy.stunTimer > 0 then
    -- Aura dorada suave de aturdimiento (sin íconos ni texto)
    love.graphics.setColor(1.0, 0.85, 0.35, 0.16)
    love.graphics.circle("fill", enemy.x, enemy.y - 8, 20)
  end

  -- Tajada 4: aro palpitante del encopetado (élite)
  if enemy.elite then
    local pulse = 0.55 + 0.45 * math.sin((game.elapsed or 0) * 4)
    local rr = 20 * (enemy.scale or 1) + 6
    love.graphics.setColor(1.0, 0.82, 0.25, 0.75 * pulse)
    love.graphics.setLineWidth(2.5)
    love.graphics.circle("line", enemy.x, enemy.y - 6, rr)
    love.graphics.setLineWidth(1)
  end

  if enemy.isBoss then
    drawVenezuelanBoss(enemy)
    return
  end

  if enemy.burrowed then
    drawBurrowMark(enemy)
    return
  end

  local x, y = enemy.x, enemy.y
  local s = enemy.scale or 0.72
  local t = (game.elapsed or 0) * 6
  local p = enemy.palette or ENEMY_VARIANTS[1]
  love.graphics.push()
  love.graphics.translate(x, y)
  love.graphics.scale(s, s)

  -- Animación de zancadas y garras monstruosas
  local phase = enemy.walkTimer or 0
  local clawSwing = math.sin(phase) * 3.5
  local monsterBob = math.abs(math.sin(phase)) * 1.3

  -- 1. Sombra de contacto + aura pulsante en el color de la estirpe
  local pulse = 1 + math.sin(t) * 0.08
  love.graphics.setColor(0.03, 0.02, 0.04, 0.5)
  love.graphics.ellipse("fill", 0, -1, 16 * pulse, 6 * pulse)
  love.graphics.setColor(p.aura[1], p.aura[2], p.aura[3], 0.22)
  love.graphics.ellipse("fill", 0, -1, 22 * pulse, 8 * pulse)

  -- Monstruos tenebrosos con forma propia (larva, araña, espectro, ojo, fauces, osario)
  if enemy.shape and enemy.shape ~= "beast" then
    local cset = game.creepySprites and game.creepySprites[enemy.shape]
    if cset then
      -- Set de ataque si el monstruo está en su telegrafía; si no, caminar (12 cuadros)
      local attacking = (enemy.atkAnim or 0) > 0
      local aset = attacking and game.creepyAtk and game.creepyAtk[enemy.shape] or nil
      local useset = aset or cset
      local spd = attacking and 9 or 2.4
      local fi = (math.floor((enemy.walkTimer or 0) * spd) % #useset) + 1
      local img = useset[fi]
      local iw, ih = img:getWidth(), img:getHeight()
      local espr = 1.12
      local flip = ((enemy.facingX or 0) < -0.15) and -1 or 1
      -- Respiración (animación secundaria): se infla/desinfla sutil
      local bt = (game.elapsed or 0) * 2.6 + (enemy.x or 0) * 0.07
      local by = 1 + 0.045 * math.sin(bt)
      local bx = 1 - 0.03 * math.sin(bt)
      love.graphics.setColor(1, 1, 1, 1)
      love.graphics.draw(img, 0, 0, 0, flip * espr * bx, espr * by, iw / 2, ih - 1)
      if enemy.hitFlash and enemy.hitFlash > 0 then
        love.graphics.setColor(1, 1, 1, math.min(0.6, enemy.hitFlash))
        love.graphics.circle("fill", 0, -ih * 0.4 * espr, 14)
      end
      drawCreepyFx(enemy, iw, ih, espr, (game.elapsed or 0), attacking)
      love.graphics.pop()
      drawMiniHpBar(enemy)
      return
    end
    drawCreepyMonster(enemy, t)
    love.graphics.pop()
    drawMiniHpBar(enemy)
    return
  end

  -- Sprite pixel-art animado de la estirpe (si existe); si no, respaldo por formas
  if game.enemySprites and enemy.variant and game.enemySprites[enemy.variant] then
    local set = game.enemySprites[enemy.variant]
    local fi = (math.floor((enemy.walkTimer or 0) * 0.7) % #set) + 1
    local img = set[fi]
    local iw, ih = img:getWidth(), img:getHeight()
    local espr = 1.2
    local flip = ((enemy.facingX or 0) < -0.15) and -1 or 1
    love.graphics.setColor(1, 1, 1, 1)
    love.graphics.draw(img, 0, 0, 0, flip * espr, espr, iw / 2, ih - 2)
    if enemy.hitFlash and enemy.hitFlash > 0 then
      love.graphics.setColor(1, 1, 1, 0.55)
      love.graphics.circle("fill", 0, -20, 15)
    end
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

local function paintGround()
  local ww, wh = game.worldWidth, game.worldHeight

  -- Bosque nocturno profundo (verde abeto / medianoche) con degradado vertical
  for y = 0, wh, 40 do
    local f = y / wh
    love.graphics.setColor(0.062 - f * 0.016, 0.106 - f * 0.028, 0.086 - f * 0.022)
    love.graphics.rectangle("fill", 0, y, ww, 40)
  end

  -- Charcos de luz de luna (rompen la oscuridad, muy sutiles)
  for _, mp in ipairs(game.moonPools or {}) do
    love.graphics.setColor(0.40, 0.55, 0.60, 0.020)
    love.graphics.ellipse("fill", mp.x, mp.y, mp.rx, mp.ry)
    love.graphics.setColor(0.45, 0.60, 0.62, 0.022)
    love.graphics.ellipse("fill", mp.x, mp.y, mp.rx * 0.55, mp.ry * 0.55)
  end

  -- Claros de tierra desgastada: degradado suave (bordes difuminados) en tono frío
  -- que se funde con el bosque, en vez de un disco marrón de borde duro.
  for _, d in ipairs(game.groundDecor or {}) do
    if d.kind == "clearing" then
      local rings = 8
      for k = rings, 1, -1 do
        love.graphics.setColor(0.108, 0.122, 0.092, 0.034)
        love.graphics.ellipse("fill", d.x, d.y, d.rx * k / rings, d.ry * k / rings)
      end
    end
  end

  -- Marcas base del suelo (musgo, hierba, tierra, guijarros)
  for _, mark in ipairs(game.groundMarks) do
    if mark.kind == 1 then
      love.graphics.setColor(0.035, 0.065, 0.055, 0.50)
      love.graphics.ellipse("fill", mark.x, mark.y, 13, 5)
    elseif mark.kind == 2 then
      love.graphics.setColor(0.12, 0.20, 0.17, 0.45)
      love.graphics.line(mark.x - 3, mark.y + 3, mark.x, mark.y - 3, mark.x + 4, mark.y + 2)
    elseif mark.kind == 3 then
      love.graphics.setColor(0.02, 0.035, 0.03, 0.55)
      pxDisc(mark.x, mark.y, 3 + mark.shade * 5, 2)
    else
      love.graphics.setColor(0.18, 0.24, 0.26, 0.35)
      pxDisc(mark.x, mark.y, 1.5, 2)
    end
  end

  -- Decoración que no se mueve (rocas, raíces)
  for _, d in ipairs(game.groundDecor or {}) do
    if d.kind == "rock" then
      love.graphics.setColor(0.02, 0.03, 0.03, 0.5)
      love.graphics.ellipse("fill", d.x, d.y + d.s * 0.5, d.s * 1.2, d.s * 0.5)   -- sombra
      love.graphics.setColor(0.16 + d.sh * 0.06, 0.20 + d.sh * 0.06, 0.22 + d.sh * 0.06)
      pxDisc(d.x, d.y, d.s, 2)
      love.graphics.setColor(0.28, 0.33, 0.35, 0.7)
      pxDisc(d.x - d.s * 0.3, d.y - d.s * 0.3, d.s * 0.4, 2)  -- brillo lunar
    elseif d.kind == "root" then
      love.graphics.setColor(0.04, 0.05, 0.04, 0.6)
      local dx, dy = math.cos(d.ang) * d.len, math.sin(d.ang) * d.len
      love.graphics.setLineWidth(2)
      love.graphics.line(d.x - dx, d.y - dy, d.x, d.y, d.x + dx * 0.7, d.y + dy * 0.7 - 4)
      love.graphics.setLineWidth(1)
    end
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

  -- Decoración animada (hongos luminosos, flores pálidas)
  for _, d in ipairs(game.groundDecor or {}) do
    if d.kind == "mushroom" then
      local sway = math.sin(t * 1.3 + d.seed) * 1.2
      love.graphics.setColor(0.02, 0.03, 0.03, 0.5)
      love.graphics.ellipse("fill", d.x, d.y + 1, 4, 1.6)
      love.graphics.setColor(0.78, 0.80, 0.70)                     -- tallo pálido
      love.graphics.rectangle("fill", d.x - 1 + sway * 0.4, d.y - d.h, 2, d.h)
      love.graphics.setColor(0.30, 0.90, 0.55, 0.22)               -- resplandor
      pxDisc(d.x + sway, d.y - d.h, 6, 2)
      love.graphics.setColor(0.45, 0.95, 0.60)                     -- sombrero bioluminiscente
      pxDisc(d.x + sway, d.y - d.h, 4, 2)
    elseif d.kind == "flower" then
      local glow = 0.5 + 0.5 * math.sin(t * 2.0 + d.seed)
      love.graphics.setColor(0.60, 0.70, 0.95, 0.5 + 0.3 * glow)
      for a = 0, 5 do
        local an = a * math.pi / 2.5
        pxDisc(d.x + math.cos(an) * 2.2, d.y + math.sin(an) * 2.2, 1.3, 2)
      end
      love.graphics.setColor(0.95, 0.90, 0.55)
      pxDisc(d.x, d.y, 1.3, 2)
    end
  end

  -- Niebla baja que se arrastra por el suelo del bosque (atmósfera)
  for _, fb in ipairs(game.fogBanks or {}) do
    local fx = (fb.x + t * fb.drift) % (ww + 420) - 210
    local fy = fb.y + math.sin(t * 0.25 + fb.seed) * 12
    local pulse = 0.78 + 0.22 * math.sin(t * 0.4 + fb.seed)
    love.graphics.setColor(0.44, 0.53, 0.56, fb.a * pulse)
    love.graphics.ellipse("fill", fx, fy, fb.rx, fb.ry)
    love.graphics.setColor(0.52, 0.60, 0.62, fb.a * 0.55 * pulse)
    love.graphics.ellipse("fill", fx, fy, fb.rx * 0.58, fb.ry * 0.58)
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
    love.graphics.translate(fx, fy)
    love.graphics.scale(z, z)
    love.graphics.translate(-fx, -fy)
  end
  love.graphics.translate(-game.cameraX + shakeX, -game.cameraY + shakeY)
  drawGround()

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
      local r = 7 + math.sin((game.elapsed or 0) * 6) * 0.8
      love.graphics.setColor(1.0, 0.82, 0.18)
      pxDisc(peb.x, peb.y, r, 2)
      love.graphics.setColor(0.70, 0.50, 0.05)
      pxRing(peb.x, peb.y, r, 2)
      love.graphics.setColor(1, 1, 1, 0.85)
      pxDisc(peb.x - 2, peb.y - 2, 2, 2)
    elseif peb.isGold then
      -- Pepita de oro brillante
      love.graphics.setColor(1.0, 0.85, 0.20)
      pxDisc(peb.x, peb.y, 6, 2)
      love.graphics.setColor(1, 1, 1, 0.8)
      pxDisc(peb.x - 1.5, peb.y - 1.5, 2.2, 2)
    else
      -- Guijarro de río
      love.graphics.setColor(0.65, 0.62, 0.58)
      pxDisc(peb.x, peb.y, 4, 2)
      love.graphics.setColor(0.85, 0.82, 0.78)
      love.graphics.points(peb.x - 1, peb.y - 1)
    end
  end

  -- Dibujar trampas de hongos de duendes
  for _, tr in ipairs(game.duendeTraps or {}) do
    love.graphics.setColor(0.95, 0.25, 0.20)
    love.graphics.arc("fill", tr.x, tr.y, 8, math.pi, math.pi * 2)
    love.graphics.setColor(1, 1, 1)
    pxDisc(tr.x - 3, tr.y - 4, 1.4, 2)
    pxDisc(tr.x + 3, tr.y - 4, 1.4, 2)
  end

  -- Dibujar efectos expansivos (Silbato, Alarido de Llorona, Nova de Ánimas, etc.)
  for _, eff in ipairs(game.bossEffects or {}) do
    if eff.kind == "player_silbon_whistle" or eff.kind == "silbon_whistle" then
      love.graphics.setColor(1.0, 0.88, 0.35, 0.40 * math.min(1.0, eff.life))
      love.graphics.circle("line", eff.x, eff.y, eff.radius)
      love.graphics.circle("line", eff.x, eff.y, eff.radius * 0.75)
    elseif eff.kind == "player_llorona_tsunami" or eff.kind == "llorona_scream" then
      love.graphics.setColor(0.40, 0.85, 1.0, 0.50 * math.min(1.0, eff.life))
      love.graphics.setLineWidth(3)
      love.graphics.circle("line", eff.x, eff.y, eff.radius)
      love.graphics.setLineWidth(1)
      love.graphics.setColor(0.60, 0.95, 1.0, 0.18 * math.min(1.0, eff.life))
      love.graphics.circle("fill", eff.x, eff.y, eff.radius)
    elseif eff.kind == "player_animas_nova" then
      love.graphics.setColor(1.0, 0.95, 0.65, 0.60 * math.min(1.0, eff.life))
      love.graphics.circle("fill", eff.x, eff.y, eff.radius)
    elseif eff.kind == "duende_poof" then
      love.graphics.setColor(0.45, 0.95, 0.45, 0.65 * math.min(1.0, eff.life))
      love.graphics.circle("fill", eff.x, eff.y, 18)
    elseif eff.kind == "claw_slash" then
      love.graphics.setColor(1.0, 0.20, 0.15, 0.85 * math.min(1.0, eff.life))
      love.graphics.setLineWidth(4)
      love.graphics.line(eff.x - 16, eff.y - 12, eff.x + 16, eff.y + 12)
      love.graphics.line(eff.x - 12, eff.y - 16, eff.x + 20, eff.y + 8)
      love.graphics.setLineWidth(1)
    elseif eff.kind == "ability_burst" then
      local c = eff.color or { 1, 1, 1 }
      love.graphics.setColor(c[1], c[2], c[3], 0.55 * math.min(1.0, eff.life))
      love.graphics.setLineWidth(3)
      love.graphics.circle("line", eff.x, eff.y, eff.radius)
      love.graphics.setLineWidth(1)
      love.graphics.setColor(c[1], c[2], c[3], 0.12 * math.min(1.0, eff.life))
      love.graphics.circle("fill", eff.x, eff.y, eff.radius)
    elseif eff.kind == "golem_slam" then
      -- Onda sísmica del Osario: anillo de polvo + grietas en el suelo
      local a = math.min(1.0, eff.life / 0.5)
      local c = eff.color or { 0.5, 1, 0.5 }
      love.graphics.setColor(0.20, 0.15, 0.10, 0.5 * a)
      love.graphics.ellipse("fill", eff.x, eff.y, eff.radius, eff.radius * 0.5)
      love.graphics.setColor(c[1], c[2], c[3], 0.6 * a); love.graphics.setLineWidth(3)
      love.graphics.ellipse("line", eff.x, eff.y, eff.radius, eff.radius * 0.5)
      love.graphics.setLineWidth(1.6); love.graphics.setColor(0.08, 0.06, 0.04, 0.7 * a)
      for k = 0, 6 do
        local ang = k / 7 * math.pi * 2
        love.graphics.line(eff.x, eff.y, eff.x + math.cos(ang) * eff.radius, eff.y + math.sin(ang) * eff.radius * 0.5)
      end
      love.graphics.setLineWidth(1)
    elseif eff.kind == "dust_burst" then
      -- Polvareda al excavar/emerger
      local a = math.min(1.0, eff.life / 0.5)
      local c = eff.color or { 0.5, 0.4, 0.3 }
      love.graphics.setColor(0.22, 0.17, 0.12, 0.5 * a)
      pxDisc(eff.x, eff.y - 2, eff.radius, 4)
      love.graphics.setColor(c[1], c[2], c[3], 0.25 * a)
      pxRing(eff.x, eff.y - 2, eff.radius, 4, 4)
    end
  end

  for _, shot in ipairs(game.fearShots) do
    drawFearShot(shot)
  end
  for _, stone in ipairs(game.stones) do
    drawStone(stone)
  end

  local drawOrder = {}
  for _, tree in ipairs(game.trees) do table.insert(drawOrder, { entity = tree, draw = drawTree }) end
  table.insert(drawOrder, { entity = game.player, draw = drawPlayer })
  for _, enemy in ipairs(game.enemies) do table.insert(drawOrder, { entity = enemy, draw = drawEnemy }) end
  table.sort(drawOrder, function(a, b) return a.entity.y < b.entity.y end)
  for _, item in ipairs(drawOrder) do item.draw(item.entity) end

  -- Jirones de niebla altos que pasan por delante (vela sutilmente a las criaturas)
  do
    local tt = game.elapsed or 0
    for _, fb in ipairs(game.fogBanks or {}) do
      local fx = (fb.x * 1.27 - tt * fb.drift * 0.7) % (game.worldWidth + 420) - 210
      local fy = fb.y * 0.82 + math.cos(tt * 0.3 + fb.seed) * 10
      love.graphics.setColor(0.56, 0.63, 0.66, fb.a * 0.5)
      love.graphics.ellipse("fill", fx, fy, fb.rx * 0.9, fb.ry * 0.68)
    end
  end


  -- Cirio de las Ánimas (habilidad activa): vela encendida que orbita al jugador
  if game.player and game.player.candle then
    local reach = game.player.candle.evo and 78 or 65
    local cx = game.player.x + math.cos(game.player.candle.angle or 0) * reach
    local cy = game.player.y + math.sin(game.player.candle.angle or 0) * reach
    love.graphics.setColor(1.0, 0.88, 0.35, 0.28)
    love.graphics.circle("fill", cx, cy, 32)
    love.graphics.setColor(0.95, 0.92, 0.85)
    love.graphics.rectangle("fill", cx - 2.5, cy - 8, 5, 14, 1, 1)
    love.graphics.setColor(1.0, 0.85, 0.20)
    love.graphics.polygon("fill", cx - 2.5, cy - 8, cx + 2.5, cy - 8, cx, cy - 18)
    love.graphics.setColor(1.0, 1.0, 0.8)
    love.graphics.circle("fill", cx, cy - 10, 2)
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
    love.graphics.printf(ft.text, ft.x - 149, yy + 1.5, 300, "center")
    love.graphics.setColor(ft.col[1], ft.col[2], ft.col[3], a)
    love.graphics.printf(ft.text, ft.x - 150, yy, 300, "center")
  end

  -- Luciérnagas flotantes en la noche
  local t = game.elapsed or 0
  if game.fireflies then
    for _, ff in ipairs(game.fireflies) do
      local fx = (ff.x + math.sin(t * ff.speed + ff.seed) * 22) % game.worldWidth
      local fy = (ff.y + math.cos(t * ff.speed * 0.7 + ff.seed) * 18) % game.worldHeight
      local glow = 0.5 + 0.5 * math.sin(t * 3.2 + ff.seed)
      love.graphics.setColor(0.80, 0.95, 0.35, 0.18 * glow)
      love.graphics.circle("fill", fx, fy, 6 * glow + 2)
      love.graphics.setColor(1.0, 1.0, 0.65, 0.85 * glow)
      love.graphics.circle("fill", fx, fy, ff.size)
    end
  end

  love.graphics.pop()
end

-- Viñeta cinematográfica de noche profunda en pantalla
local function drawNightVignette()
  local width, height = screenDims()
  -- Tinte azul noche sutil global
  love.graphics.setColor(0.015, 0.030, 0.060, 0.18)
  love.graphics.rectangle("fill", 0, 0, width, height)

  -- Marco de oscuridad envolvente en los bordes
  for i = 1, 6 do
    local inset = (6 - i) * 12
    local alpha = 0.05 * i
    love.graphics.setColor(0.01, 0.02, 0.04, alpha)
    love.graphics.rectangle("line", inset, inset, width - inset * 2, height - inset * 2, 24, 24)
  end
end

local function drawJoystick(x, y, radius, inputX, inputY, color)
  love.graphics.setColor(color[1], color[2], color[3], 0.35)
  pxDisc(x, y, radius, 4)
  love.graphics.setColor(1, 1, 1, 0.20)
  pxRing(x, y, radius, 4, 4)
  love.graphics.setColor(0.92, 0.96, 0.96, 0.9)
  pxDisc(x + inputX * radius * 0.66, y + inputY * radius * 0.66, radius * 0.31, 3)
end

local function drawMinimap()
  local width, height = screenDims()
  local t = game.elapsed or 0
  local mapW = 120
  local aspectRatio = game.worldWidth / math.max(1, game.worldHeight)
  local mapH = math.floor(clamp(mapW / aspectRatio, 64, 84))
  local mapX = 16
  local headH = 15
  local mapY = 16 + headH

  -- Cabecera del minimapa
  love.graphics.setColor(0.05, 0.10, 0.12, 0.92)
  love.graphics.rectangle("fill", mapX, 16, mapW, headH)
  love.graphics.setFont(game.fonts.small)
  love.graphics.setColor(0.55, 0.85, 0.92, 0.9)
  love.graphics.print("MAPA", mapX + 7, 17)
  -- Brújula (N)
  love.graphics.setColor(0.70, 0.85, 0.90, 0.8)
  love.graphics.print("N", mapX + mapW - 14, 17)
  love.graphics.polygon("fill", mapX + mapW - 18, 24, mapX + mapW - 20, 28, mapX + mapW - 16, 28)

  -- Cuerpo del mapa
  love.graphics.setColor(0.03, 0.06, 0.08, 0.78)
  love.graphics.rectangle("fill", mapX, mapY, mapW, mapH)

  -- Rejilla tenue
  love.graphics.setColor(0.20, 0.42, 0.48, 0.10)
  for gx = 1, 3 do love.graphics.line(mapX + gx * mapW / 4, mapY + 2, mapX + gx * mapW / 4, mapY + mapH - 2) end
  for gy = 1, 2 do love.graphics.line(mapX + 2, mapY + gy * mapH / 3, mapX + mapW - 2, mapY + gy * mapH / 3) end

  local scaleX = mapW / game.worldWidth
  local scaleY = mapH / game.worldHeight

  -- Árboles
  love.graphics.setColor(0.22, 0.42, 0.26, 0.6)
  for _, tree in ipairs(game.trees) do
    love.graphics.rectangle("fill", math.floor(mapX + tree.x * scaleX), math.floor(mapY + tree.y * scaleY), 2, 2)
  end
  -- Pepitas de oro visibles en el mapa
  for _, peb in ipairs(game.droppedPebbles or {}) do
    if peb.isGold then
      love.graphics.setColor(1.0, 0.85, 0.25, 0.9)
      love.graphics.rectangle("fill", math.floor(mapX + peb.x * scaleX), math.floor(mapY + peb.y * scaleY), 2, 2)
    end
  end

  -- Viewport de la cámara
  local camLeft = (game.cameraX or 0) * scaleX
  local camTop = (game.cameraY or 0) * scaleY
  love.graphics.setColor(1, 1, 1, 0.05)
  love.graphics.rectangle("fill", mapX + camLeft, mapY + camTop, width * scaleX, height * scaleY)
  love.graphics.setColor(0.85, 0.95, 1.0, 0.22)
  love.graphics.rectangle("line", mapX + camLeft, mapY + camTop, width * scaleX, height * scaleY)

  -- Enemigos (el jefe destaca como diamante dorado que late)
  for _, enemy in ipairs(game.enemies) do
    local ex = mapX + enemy.x * scaleX
    local ey = mapY + enemy.y * scaleY
    if enemy.isBoss then
      local pulse = 0.6 + 0.4 * math.sin(t * 5)
      local bc = enemy.color or { 1.0, 0.35, 0.40 }
      love.graphics.setColor(bc[1], bc[2], bc[3], 0.30 * pulse)
      love.graphics.rectangle("fill", math.floor(ex) - 6, math.floor(ey) - 6, 12, 12)
      love.graphics.setColor(1.0, 0.85, 0.30, 0.95)
      local r = 4.2
      love.graphics.polygon("fill", ex, ey - r, ex + r, ey, ex, ey + r, ex - r, ey)
      love.graphics.setColor(bc[1], bc[2], bc[3], 1.0)
      love.graphics.polygon("fill", ex, ey - r * 0.6, ex + r * 0.6, ey, ex, ey + r * 0.6, ex - r * 0.6, ey)
    else
      love.graphics.setColor(1, 0.36, 0.36, 0.92)
      love.graphics.rectangle("fill", math.floor(ex) - 2, math.floor(ey) - 2, 4, 4)
    end
  end

  -- Jugador: flecha direccional con anillo que late
  local px = mapX + game.player.x * scaleX
  local py = mapY + game.player.y * scaleY
  local ppulse = 0.5 + 0.5 * math.sin(t * 4)
  love.graphics.setColor(0.48, 0.89, 0.58, 0.22 + 0.18 * ppulse)
  love.graphics.circle("line", px, py, 5 + ppulse)
  local fx, fy = game.player.facingX or 0, game.player.facingY or 1
  local fl = math.sqrt(fx * fx + fy * fy)
  if fl < 0.01 then fx, fy, fl = 0, 1, 1 end
  fx, fy = fx / fl, fy / fl
  local px2, py2 = -fy, fx   -- perpendicular
  love.graphics.setColor(0.55, 1.0, 0.68, 1.0)
  love.graphics.polygon("fill",
    px + fx * 4.5, py + fy * 4.5,
    px - fx * 2.5 + px2 * 3, py - fy * 2.5 + py2 * 3,
    px - fx * 2.5 - px2 * 3, py - fy * 2.5 - py2 * 3)
  love.graphics.setColor(1, 1, 1, 0.95)
  love.graphics.rectangle("fill", math.floor(px) - 1, math.floor(py) - 1, 2, 2)

  -- Borde del panel
  love.graphics.setColor(0.35, 0.65, 0.78, 0.6)
  love.graphics.setLineWidth(2)
  love.graphics.rectangle("line", mapX, mapY, mapW, mapH)
  love.graphics.setLineWidth(1)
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
        love.graphics.arc("fill", "pie", bx, by, br - 1, -math.pi / 2, -math.pi / 2 + 2 * math.pi * frac)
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
    if game.beastSprite then
      local c = ready and 1 or 0.45
      love.graphics.setColor(c, c, c, 1)
      love.graphics.draw(game.beastSprite, math.floor(bx - 28), math.floor(by - 14), 0, 0.875, 0.875)
    end
    if not ready then
      love.graphics.setColor(0, 0, 0, 0.55)
      love.graphics.arc("fill", "pie", bx, by, br - 1, -math.pi / 2, -math.pi / 2 + 2 * math.pi * math.min(1, b.dashCD / 1.6))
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

local function drawHud()
  local width, height = screenDims()
  love.graphics.setFont(game.fonts.hud)
  local seconds = math.floor(game.elapsed)
  local timeText = string.format("%02d:%02d", math.floor(seconds / 60), seconds % 60)

  -- 1. Pastilla de tiempo central (o barra de jefe si está presente)
  local currentBoss
  for _, e in ipairs(game.enemies) do
    if e.isBoss then currentBoss = e; break end
  end

  if currentBoss then
    -- Gran Barra de Vida del Jefe en la parte superior
    local barW = math.min(360, width - 110)
    local barH = 15
    local barX = math.floor(width / 2 - barW / 2 + 18)
    local barY = 32
    local bCol = currentBoss.color or { 1.0, 0.35, 0.40 }

    -- Retrato miniatura del Boss (de la colección de arte)
    local portraitImg = game.bossAssets and game.bossAssets[(currentBoss.assetKey or "") .. "_face"]
    local pSize = 42
    local pX = barX - pSize - 10
    local pY = barY - 14

    love.graphics.setColor(0.04, 0.06, 0.08, 0.95)
    love.graphics.rectangle("fill", math.floor(pX - 2), math.floor(pY - 2), pSize + 4, pSize + 4)
    if portraitImg then
      love.graphics.setColor(1, 1, 1, 1)
      local sx = pSize / portraitImg:getWidth()
      local sy = pSize / portraitImg:getHeight()
      love.graphics.draw(portraitImg, pX, pY, 0, sx, sy)
    else
      love.graphics.setColor(bCol[1], bCol[2], bCol[3], 0.35)
      love.graphics.rectangle("fill", math.floor(pX), math.floor(pY), pSize, pSize)
      love.graphics.setFont(game.fonts.badge or game.fonts.small)
      love.graphics.setColor(1, 1, 1)
      love.graphics.printf("DURO", pX, pY + 14, pSize, "center")
    end
    love.graphics.setColor(bCol[1], bCol[2], bCol[3], 0.95)
    love.graphics.setLineWidth(2)
    love.graphics.rectangle("line", math.floor(pX - 2), math.floor(pY - 2), pSize + 4, pSize + 4)
    love.graphics.setLineWidth(1)

    -- Nombre y subtítulo del Boss
    love.graphics.setFont(game.fonts.button)
    love.graphics.setColor(bCol[1], bCol[2], bCol[3])
    love.graphics.print(currentBoss.name or "JEFE DE PESADILLA", barX, barY - 20)
    love.graphics.setFont(game.fonts.badge or game.fonts.small)
    love.graphics.setColor(0.85, 0.92, 0.90, 0.85)
    love.graphics.print(currentBoss.subtitle or "Leyenda Venezolana", barX + 175, barY - 17)

    -- Barra de salud
    pxFrame(barX - 3, barY - 3, barW + 6, barH + 6, { 0.20, 0.04, 0.07 }, { 0.85, 0.70, 0.30 })
    local hpPct = clamp(currentBoss.hp / currentBoss.maxHp, 0, 1)
    love.graphics.setColor(bCol[1], bCol[2], bCol[3])
    love.graphics.rectangle("fill", math.floor(barX), math.floor(barY), math.floor(barW * hpPct), barH)
  else
    local tpW, tpX, tpY = 168, width / 2 - 84, 18
    pxFrame(tpX, tpY, tpW, 42, { 0.06, 0.09, 0.11, 0.9 }, { 0.40, 0.70, 0.55, 0.6 })
    -- Icono de reloj
    local ccx, ccy = tpX + 26, tpY + 21
    love.graphics.setColor(0.48, 0.90, 0.62, 0.9)
    pxRing(ccx, ccy, 9, 2, 2)
    love.graphics.setLineWidth(2)
    love.graphics.line(ccx, ccy, ccx, ccy - 5)
    love.graphics.line(ccx, ccy, ccx + 4, ccy + 1)
    love.graphics.setLineWidth(1)
    love.graphics.setFont(game.fonts.hud)
    love.graphics.setColor(0.92, 0.96, 0.96)
    love.graphics.printf(timeText, tpX + 30, tpY + 11, tpW - 40, "center")
  end

  -- 2. Barra de Miedo
  local barWidth, barX = 220, width / 2 - 110
  local fearHi = (game.fear or 0) >= 75
  local fpulse = 0.5 + 0.5 * math.sin((game.elapsed or 0) * 6)
  local fearBorder = fearHi and { 1.0, 0.35, 0.38, 0.4 + 0.45 * fpulse } or { 0.50, 0.40, 0.65, 0.5 }
  pxFrame(barX, 68, barWidth, 54, { 0.06, 0.09, 0.11, 0.9 }, fearBorder)
  local fearColor = fearHi and { 1, 0.42, 0.42 } or { 0.81, 0.44, 1 }
  -- Icono de fantasma/miedo
  local gx, gy = barX + 20, 83
  love.graphics.setColor(fearColor[1], fearColor[2], fearColor[3], fearHi and (0.6 + 0.4 * fpulse) or 0.85)
  pxDisc(gx, gy - 1, 7, 2)
  love.graphics.rectangle("fill", gx - 7, gy - 1, 14, 8)
  for wv = 0, 2 do love.graphics.polygon("fill", gx - 7 + wv * 5, gy + 7, gx - 4 + wv * 5, gy + 4, gx - 2 + wv * 5, gy + 7) end
  love.graphics.setColor(0.05, 0.07, 0.09)
  love.graphics.rectangle("fill", gx - 4, gy - 2, 2, 2)
  love.graphics.rectangle("fill", gx + 2, gy - 2, 2, 2)
  love.graphics.setFont(game.fonts.hud)
  love.graphics.setColor(0.92, 0.96, 0.96)
  love.graphics.print("Culillo", barX + 34, 76)
  love.graphics.printf((game.fear or 0) .. "%", barX, 76, barWidth - 12, "right")
  -- Riel y relleno
  love.graphics.setColor(1, 1, 1, 0.14)
  love.graphics.rectangle("fill", barX + 12, 99, barWidth - 24, 8)
  love.graphics.setColor(fearColor[1], fearColor[2], fearColor[3])
  love.graphics.rectangle("fill", barX + 12, 99, math.floor((barWidth - 24) * (game.fear or 0) / 100), 8)
  -- Marca de umbral de peligro (75%)
  love.graphics.setColor(1.0, 0.75, 0.30, 0.6)
  love.graphics.rectangle("fill", barX + 12 + (barWidth - 24) * 0.75, 97, 1.5, 12)

  -- 2.1 MORRAL DE PIEDRAS DEL NINO (Municion y Recarga en tiempo real)
  local pouchY = 126
  local pStones = game.player.stones or 0
  local pMax = game.player.maxStones or 5
  local isFlash = (game.player.emptyPouchFlash or 0) > 0
  if game.player.emptyPouchFlash and game.player.emptyPouchFlash > 0 then
    game.player.emptyPouchFlash = game.player.emptyPouchFlash - (dt or 0.016)
  end

  pxFrame(barX, pouchY, barWidth, 40, isFlash and { 0.30, 0.06, 0.10, 0.94 } or { 0.06, 0.09, 0.11, 0.9 }, isFlash and { 1.0, 0.35, 0.35, 0.95 } or { 0.85, 0.72, 0.45, 0.65 })

  love.graphics.setFont(game.fonts.small)
  love.graphics.setColor(0.92, 0.92, 0.88)
  love.graphics.print("Morral: " .. pStones .. "/" .. pMax, barX + 10, pouchY + 3)

  -- Piedras en su propia fila: se achican lo justo para que quepan todas, sea cual sea la capacidad
  local rowW = barWidth - 20
  local pitch = math.min(18, math.floor(rowW / pMax))
  local cell = math.min(10, pitch - 2)
  local rowX, rowY = barX + 10, pouchY + 21
  for ii = 1, pMax do
    local ix = rowX + (ii - 1) * pitch
    if ii <= pStones then
      love.graphics.setColor(0.55, 0.45, 0.30)
      love.graphics.rectangle("fill", ix, rowY, cell, cell)
      love.graphics.setColor(0.96, 0.88, 0.68)
      love.graphics.rectangle("fill", ix + 1, rowY + 1, cell - 2, cell - 2)
      love.graphics.setColor(1, 1, 1, 0.8)
      love.graphics.rectangle("fill", ix + 2, rowY + 2, 3, 3)
    else
      love.graphics.setColor(0.40, 0.48, 0.50, 0.6)
      love.graphics.rectangle("fill", ix, rowY, cell, cell)
      love.graphics.setColor(0.20, 0.25, 0.28, 0.5)
      love.graphics.rectangle("fill", ix + 1, rowY + 1, cell - 2, cell - 2)
    end
  end

  -- Barra de recarga pasiva de la siguiente piedra
  if pStones < pMax then
    local rPct = clamp((game.player.reloadTimer or 0) / (game.player.reloadInterval or 0.85), 0, 1)
    love.graphics.setColor(0.12, 0.18, 0.20, 0.8)
    love.graphics.rectangle("fill", rowX, pouchY + 33, rowW, 3)
    love.graphics.setColor(0.45, 0.90, 0.70)
    love.graphics.rectangle("fill", rowX, pouchY + 33, math.floor(rowW * rPct), 3)
  else
    love.graphics.setFont(game.fonts.badge or game.fonts.small)
    love.graphics.setColor(0.45, 0.85, 0.60, 0.85)
    love.graphics.printf("MORRAL FULL", barX, pouchY + 5, barWidth - 10, "right")
  end

  -- 3. Información de Oleada y progreso de enemigos (esquina superior izquierda)
  local isBossWave = ((game.wave or 1) % 5 == 0)
  local enemiesLeft = math.max(0, (game.enemiesTotal or 0) - (game.enemiesDefeated or 0))
  local wvX, wvY, wvW = 16, 124, 140
  local accent = isBossWave and { 1.0, 0.35, 0.40 } or { 0.48, 0.95, 0.65 }
  pxFrame(wvX, wvY, wvW, 52, { 0.05, 0.10, 0.08, 0.9 }, { accent[1], accent[2], accent[3], 0.6 })

  -- Icono (calavera en jefe, luna en oleada normal)
  local icx, icy = wvX + 15, wvY + 15
  if isBossWave then
    love.graphics.setColor(1.0, 0.40, 0.45)
    pxDisc(icx, icy - 1, 6, 2)
    love.graphics.rectangle("fill", icx - 4, icy + 3, 8, 4)
    love.graphics.setColor(0.15, 0, 0)
    love.graphics.rectangle("fill", icx - 3, icy - 2, 2, 2)
    love.graphics.rectangle("fill", icx + 1, icy - 2, 2, 2)
  else
    love.graphics.setColor(0.88, 0.95, 0.70)
    pxDisc(icx, icy, 6, 2)
    love.graphics.setColor(0.05, 0.10, 0.08)
    pxDisc(icx + 2.5, icy - 1.5, 5, 2)
  end

  love.graphics.setFont(game.fonts.button)
  love.graphics.setColor(accent[1], accent[2], accent[3])
  love.graphics.print(isBossWave and ("JEFE " .. (game.wave or 1)) or ("Oleada " .. (game.wave or 1)), wvX + 28, wvY + 6)

  love.graphics.setFont(game.fonts.small)
  love.graphics.setColor(0.85, 0.92, 0.90)
  love.graphics.print("Faltan: " .. enemiesLeft .. " / " .. (game.enemiesTotal or 0), wvX + 10, wvY + 26)

  -- Barra de progreso de la oleada
  local wvProg = clamp((game.enemiesDefeated or 0) / math.max(1, game.enemiesTotal or 1), 0, 1)
  love.graphics.setColor(0.12, 0.18, 0.16, 0.8)
  love.graphics.rectangle("fill", wvX + 10, wvY + 42, wvW - 20, 5)
  love.graphics.setColor(accent[1], accent[2], accent[3], 0.9)
  love.graphics.rectangle("fill", wvX + 10, wvY + 42, math.floor((wvW - 20) * wvProg), 5)

  -- 4. Anuncio cinematográfico en pantalla de Oleada
  if (game.waveBannerTimer or 0) > 0 then
    local alpha = math.min(1.0, game.waveBannerTimer)
    local bannerY = height * 0.24
    local bData = game.currentBossData
    if isBossWave and bData then
      local bCol = bData.color or { 1.0, 0.35, 0.40 }
      local artImg = game.bossAssets and game.bossAssets[bData.assetKey]

      -- Animacion de entrada: la ilustracion crece y aparece de golpe
      local appear = clamp((3.6 - (game.waveBannerTimer or 0)) / 0.4, 0, 1)
      local pop = 0.82 + 0.18 * appear

      if artImg then
        local baseW = 232
        local artW = baseW * pop
        local artH = artW * (artImg:getHeight() / artImg:getWidth())
        local artX = width / 2 - artW / 2
        local artY = math.floor(height * 0.30) -- bajo el arte para no chocar con el HUD de Miedo/Morral

        -- Halo de color del jefe (resplandor aditivo)
        love.graphics.setBlendMode("add")
        love.graphics.setColor(bCol[1], bCol[2], bCol[3], 0.16 * alpha)
        love.graphics.rectangle("fill", artX - 16, artY - 16, artW + 32, artH + 32)
        love.graphics.setBlendMode("alpha")

        -- Marco oscuro de fondo
        love.graphics.setColor(0.02, 0.03, 0.05, 0.85 * alpha)
        love.graphics.rectangle("fill", math.floor(artX - 6), math.floor(artY - 6), math.floor(artW + 12), math.floor(artH + 12))

        -- Ilustracion del jefe
        love.graphics.setColor(1, 1, 1, alpha)
        love.graphics.draw(artImg, artX, artY, 0, artW / artImg:getWidth(), artH / artImg:getHeight())

        -- Borde resplandeciente en el color del jefe
        love.graphics.setLineWidth(2)
        love.graphics.setColor(bCol[1], bCol[2], bCol[3], alpha)
        love.graphics.rectangle("line", math.floor(artX - 6), math.floor(artY - 6), math.floor(artW + 12), math.floor(artH + 12))
        love.graphics.setLineWidth(1)

        -- Etiqueta flotante "JEFE" sobre la ilustracion
        local tagW = 110
        local tagX = width / 2 - tagW / 2
        local tagY = artY - 24
        love.graphics.setColor(bCol[1], bCol[2], bCol[3], alpha)
        love.graphics.rectangle("fill", math.floor(tagX), math.floor(tagY), tagW, 20)
        love.graphics.polygon("fill", tagX + 12, tagY + 10, tagX + 16, tagY + 5, tagX + 20, tagY + 10, tagX + 16, tagY + 15)
        love.graphics.polygon("fill", tagX + tagW - 20, tagY + 10, tagX + tagW - 16, tagY + 5, tagX + tagW - 12, tagY + 10, tagX + tagW - 16, tagY + 15)
        love.graphics.setFont(game.fonts.badge or game.fonts.small)
        love.graphics.setColor(0.04, 0.04, 0.06, alpha)
        love.graphics.printf("EL DURO", tagX, tagY + 4, tagW, "center")

        -- Subtitulo y lore bajo la ilustracion (el nombre ya va en el arte)
        love.graphics.setFont(game.fonts.button)
        love.graphics.setColor(0.03, 0.04, 0.06, 0.9 * alpha)
        love.graphics.printf(bData.subtitle, width / 2 - 229, artY + artH + 11, 460, "center")
        love.graphics.setColor(0.96, 0.97, 0.93, alpha)
        love.graphics.printf(bData.subtitle, width / 2 - 230, artY + artH + 10, 460, "center")
        love.graphics.setFont(game.fonts.small)
        love.graphics.setColor(bCol[1], bCol[2], bCol[3], alpha * 0.92)
        love.graphics.printf("\"" .. bData.lore .. "\"", width / 2 - 230, artY + artH + 32, 460, "center")
      else
        -- Respaldo sin ilustracion: tarjeta de texto
        local cardW = 460
        local cardH = 68
        local cardX = math.floor(width / 2 - cardW / 2)
        pxFrame(cardX, bannerY - 14, cardW, cardH, { 0.04, 0.08, 0.07, 0.92 * alpha }, { bCol[1], bCol[2], bCol[3], alpha })
        love.graphics.setFont(game.fonts.hero or game.fonts.title)
        love.graphics.setColor(bCol[1], bCol[2], bCol[3], alpha)
        love.graphics.printf("¡" .. bData.name .. "!", cardX, bannerY - 6, cardW, "center")
        love.graphics.setFont(game.fonts.button)
        love.graphics.setColor(0.95, 0.96, 0.92, alpha)
        love.graphics.printf(bData.subtitle, cardX, bannerY + 28, cardW, "center")
      end
    else
      local appear = clamp((3.6 - (game.waveBannerTimer or 0)) / 0.35, 0, 1)
      local bw2 = 420
      local bh2 = 74
      local bx2 = width / 2 - bw2 / 2
      local by2 = math.floor(height * 0.37)   -- bajo el HUD de Miedo/Morral

      -- Resplandor esmeralda de fondo
      love.graphics.setBlendMode("add")
      love.graphics.setColor(0.20, 0.80, 0.45, 0.10 * alpha * appear)
      love.graphics.rectangle("fill", bx2 - 14, by2 - 14, bw2 + 28, bh2 + 28)
      love.graphics.setBlendMode("alpha")

      -- Panel
      pxFrame(bx2, by2, bw2, bh2, { 0.04, 0.08, 0.07, 0.90 * alpha }, { 0.48, 0.95, 0.65, alpha })

      -- Luna creciente decorativa a la izquierda
      local mcx, mcy = bx2 + 40, by2 + 32
      love.graphics.setColor(0.48, 0.95, 0.65, 0.18 * alpha)
      pxDisc(mcx, mcy, 18, 3)
      love.graphics.setColor(0.90, 0.96, 0.80, alpha)
      pxDisc(mcx, mcy, 13, 3)
      love.graphics.setColor(0.04, 0.08, 0.07, alpha)
      pxDisc(mcx + 5, mcy - 3, 11, 3)

      -- Título y subtítulo
      love.graphics.setFont(game.fonts.hero or game.fonts.title)
      love.graphics.setColor(0.03, 0.06, 0.04, 0.9 * alpha)
      love.graphics.printf("OLEADA " .. game.wave, 2, by2 + 11, width, "center")
      love.graphics.setColor(0.48, 0.95, 0.65, alpha)
      love.graphics.printf("OLEADA " .. game.wave, 0, by2 + 9, width, "center")
      love.graphics.setFont(game.fonts.small)
      love.graphics.setColor(0.92, 0.96, 0.94, alpha)
      love.graphics.printf("Acaba con todos los espantos de la pesadilla", 0, by2 + 48, width, "center")
    end
  end

  -- 5. Aviso contextual de miedo crítico
  if (game.fear or 0) >= 90 and not currentBoss then
    local tt = game.elapsed or 0
    local pulse = 0.5 + 0.5 * math.sin(tt * 7)
    local wW, wH = 300, 30
    local wX, wY = width / 2 - wW / 2, 172   -- bajo el morral
    pxFrame(wX, wY, wW, wH, { 0.22, 0.03, 0.05, 0.9 }, { 1.0, 0.30, 0.32, 0.5 + 0.5 * pulse })
    love.graphics.setFont(game.fonts.button)
    love.graphics.setColor(1.0, 0.55 + 0.3 * pulse, 0.55 + 0.3 * pulse)
    love.graphics.printf("¡TE COME EL CULILLO!", wX, wY + 7, wW, "center")
  end

  drawMinimap()

  if game.isMobile then
    -- Controles táctiles flotantes: pista en cada esquina + joystick bajo el pulgar
    local moveCol = { 0.35, 0.44, 0.50 }
    local aimCol = { 0.34, 0.42, 0.32 }
    local hintY = height - FLOAT_RADIUS - 24
    local leftHintX, rightHintX = FLOAT_RADIUS + 24, width - FLOAT_RADIUS - 24
    if not game.leftTouch then
      love.graphics.setColor(moveCol[1], moveCol[2], moveCol[3], 0.12)
      love.graphics.circle("line", leftHintX, hintY, FLOAT_RADIUS)
      love.graphics.setColor(1, 1, 1, 0.10)
      love.graphics.printf("MOVER", leftHintX - 40, hintY - 7, 80, "center")
    end
    if not game.rightTouch then
      love.graphics.setColor(aimCol[1], aimCol[2], aimCol[3], 0.12)
      love.graphics.circle("line", rightHintX, hintY, FLOAT_RADIUS)
      love.graphics.setColor(1, 1, 1, 0.10)
      love.graphics.printf("APUNTAR", rightHintX - 45, hintY - 7, 90, "center")
    end
    if game.leftTouch then
      drawJoystick(game.leftTouch.cx, game.leftTouch.cy, FLOAT_RADIUS, game.leftTouch.x, game.leftTouch.y, moveCol)
    end
    if game.rightTouch then
      drawJoystick(game.rightTouch.cx, game.rightTouch.cy, FLOAT_RADIUS, game.rightTouch.x, game.rightTouch.y, aimCol)
    end
  else
    local leftX, rightX, centerY, radius = joystickGeometry()
    drawJoystick(leftX, centerY, radius, game.moveInput.x, game.moveInput.y, { 0.35, 0.44, 0.50 })
    drawJoystick(rightX, centerY, radius, game.aimInput.x, game.aimInput.y, { 0.34, 0.42, 0.32 })
  end
  drawAbilityButtons()
end

local function menuPlayButtonRect()
  local width, height = screenDims()
  local btnW = 240
  local btnH = 46
  local btnX = math.floor(width / 2 - btnW / 2)
  local btnY = math.floor(height * 0.30)
  return btnX, btnY, btnW, btnH
end

-- Pantalla de dificultad: 3 tarjetas grandes apiladas verticalmente.
local function difficultyButtonRect(i)
  local width, height = screenDims()
  local cw = math.min(480, width - 60)
  local ch, gap = 78, 16
  local cx = math.floor(width / 2 - cw / 2)
  local startY = math.floor(height * 0.34)
  return cx, startY + (i - 1) * (ch + gap), cw, ch
end

-- Botón "Pa'l menú" (volver) en la esquina de la pantalla de dificultad.
local function difficultyBackRect()
  return 24, 20, 128, 36
end

-- La pulpería: botón en el menú (esquina sup. izq.) y layout de la pantalla.
local function menuShopButtonRect()
  return 16, 16, 150, 36
end
local function pulperiaRowRect(i)
  local width, height = screenDims()
  local cw = math.min(560, width - 48)
  local ch, gap = 74, 14
  local cx = math.floor(width / 2 - cw / 2)
  local startY = math.floor(height * 0.26)
  return cx, startY + (i - 1) * (ch + gap), cw, ch
end
local function pulperiaBuyRect(i)
  local rx, ry, rw, rh = pulperiaRowRect(i)
  local bw, bh = 134, 42
  return rx + rw - bw - 14, ry + rh / 2 - bh / 2, bw, bh
end
local function pulperiaBackRect()
  return 24, 20, 128, 36
end
local function menuBestiaryButtonRect()
  return 16, 58, 150, 36
end
local function bestiaryBackRect()
  return 24, 20, 128, 36
end
local function bestiaryCardRect(i)
  local width, height = screenDims()
  local cols = 4
  local margin, gap = 30, 14
  local cardW = math.floor((width - 2 * margin - (cols - 1) * gap) / cols)
  local cardH, gapY = 108, 10
  local startY = math.floor(height * 0.20)
  local c = (i - 1) % cols
  local r = math.floor((i - 1) / cols)
  return margin + c * (cardW + gap), startY + r * (cardH + gapY), cardW, cardH
end

local function isInsideRect(px, py, rx, ry, rw, rh)
  return px >= rx and px <= rx + rw and py >= ry and py <= ry + rh
end

-- ====================== PAUSA Y AJUSTES ======================
local function pauseBtnRect()           -- botón de pausa en el HUD (esquina sup. der.)
  local width = screenDims()
  local sz = 38
  return width - sz - 12, 12, sz, sz
end

local function menuGearRect()           -- botón de ajustes en el menú (esquina sup. der.)
  local width = screenDims()
  local sz = 38
  return width - sz - 14, 14, sz, sz
end

local function pauseButtonRect(i)       -- 1 Reanudar, 2 Habilidades, 3 Ajustes, 4 Menú principal
  local width, height = screenDims()
  local bw, bh, gap = 250, 46, 12
  local x = math.floor(width / 2 - bw / 2)
  local y0 = math.floor(height / 2 - 86)
  return x, y0 + (i - 1) * (bh + gap), bw, bh
end

local function settingsPanelRect()
  local width, height = screenDims()
  local pw = math.min(430, width - 40)
  local ph = 300
  return math.floor(width / 2 - pw / 2), math.floor(height / 2 - ph / 2), pw, ph
end

local function settingsSliderRect(i)    -- 1 Música, 2 Efectos
  local px, py, pw = settingsPanelRect()
  return px + 36, py + 96 + (i - 1) * 62, pw - 72, 8
end

local function settingsMuteRect()
  local px, py, pw, ph = settingsPanelRect()
  return px + 36, py + ph - 108, pw - 72, 40
end

local function settingsBackRect()
  local px, py, pw, ph = settingsPanelRect()
  return px + 36, py + ph - 56, pw - 72, 42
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
  Audio.playSfx("uiClick")
end

local function openSettings(from)
  game.settingsReturn = from
  game.state = "settings"
  game.uiCooldown = 0.2
  Audio.playSfx("uiClick")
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
  local ph = 400
  return math.floor(width / 2 - pw / 2), math.floor(height / 2 - ph / 2), pw, ph
end

local function abilityCellRect(i)       -- i: 1..6 (centro + radio de la cara)
  local px, py, pw = abilitiesPanelRect()
  local col = (i - 1) % 3
  local row = math.floor((i - 1) / 3)
  local cx = px + pw * (col + 0.5) / 3
  local cy = py + 120 + row * 130
  return cx, cy, 30
end

local function abilitiesBackRect()
  local px, py, pw, ph = abilitiesPanelRect()
  return math.floor(px + pw / 2 - 100), py + ph - 52, 200, 42
end

local function openAbilities()
  game.state = "abilities"
  game.uiCooldown = 0.2
  Audio.playSfx("uiClick")
end

-- Equipa/desequipa una habilidad (solo si está desbloqueada; máximo 3 equipadas)
local function toggleEquip(key)
  local p = game.player
  if not p or not p.unlocked or not p.unlocked[key] then
    Audio.playSfx("uiClick", 0.3); return         -- bloqueada: no se puede
  end
  local eq = p.equipped
  for idx, k in ipairs(eq) do
    if k == key then
      table.remove(eq, idx); p.abilityCD = { 0, 0, 0 }; Audio.playSfx("uiClick"); return
    end
  end
  if #eq >= 3 then table.remove(eq, 1) end   -- lleno: intercambia (saca la más antigua y mete la nueva)
  table.insert(eq, key)
  p.abilityCD = { 0, 0, 0 }
  Audio.playSfx("uiClick")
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
    if isInsideRect(vx, vy, x1, y1, w1, h1) then game.state = "playing"; game.uiCooldown = 0.2; Audio.playSfx("uiClick"); return true end
    local x2, y2, w2, h2 = pauseButtonRect(2)
    if isInsideRect(vx, vy, x2, y2, w2, h2) then openAbilities(); return true end
    local x3, y3, w3, h3 = pauseButtonRect(3)
    if isInsideRect(vx, vy, x3, y3, w3, h3) then openSettings("paused"); return true end
    local x4, y4, w4, h4 = pauseButtonRect(4)
    if isInsideRect(vx, vy, x4, y4, w4, h4) then game.state = "menu"; game.uiCooldown = 0.2; Audio.setScene("menu"); Audio.playSfx("uiClick"); return true end
    return true
  elseif game.state == "abilities" then
    for i = 1, #ABILITY_DEFS do
      local cx, cy, cr = abilityCellRect(i)
      if length(vx - cx, vy - cy) <= cr + 14 then toggleEquip(ABILITY_DEFS[i].key); return true end
    end
    local bx, by, bw, bh = abilitiesBackRect()
    if isInsideRect(vx, vy, bx, by, bw, bh) then game.state = "paused"; game.uiCooldown = 0.2; Audio.playSfx("uiClick"); return true end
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
    if isInsideRect(vx, vy, mx, my, mw, mh) then Audio.toggleMute(); game.uiCooldown = 0.2; Audio.playSfx("uiClick"); return true end
    local bx, by, bw, bh = settingsBackRect()
    if isInsideRect(vx, vy, bx, by, bw, bh) then persistSettings(); game.state = game.settingsReturn or "menu"; game.uiCooldown = 0.2; Audio.playSfx("uiClick"); return true end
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
  love.graphics.setColor(0.02, 0.04, 0.05, 0.72)
  love.graphics.rectangle("fill", 0, 0, width, height)
  love.graphics.setFont(game.fonts.hero or game.fonts.title)
  love.graphics.setColor(0.48, 0.95, 0.62)
  love.graphics.printf("ESPÉRATE", 0, math.floor(height / 2 - 140), width, "center")
  local labels = { "Seguir dándole", "Poderes", "Ajustes", "Pa'l menú" }
  local mx, my = toVirtual(love.mouse.getPosition())
  for i = 1, 4 do
    local x, y, w, h = pauseButtonRect(i)
    local hover = (not game.realMobile) and isInsideRect(mx, my, x, y, w, h)
    pxFrame(x, y, w, h, { 0.10, 0.30, 0.18, 0.95 }, { hover and 0.55 or 0.36, hover and 0.95 or 0.70, hover and 0.62 or 0.46, 0.9 })
    love.graphics.setFont(game.fonts.button)
    love.graphics.setColor(0.92, 0.98, 0.94)
    love.graphics.printf(labels[i], x, y + h / 2 - 10, w, "center")
  end
end

local function drawSettings()
  local width, height = screenDims()
  love.graphics.setColor(0.02, 0.04, 0.05, 0.80)
  love.graphics.rectangle("fill", 0, 0, width, height)
  local px, py, pw, ph = settingsPanelRect()
  pxFrame(px, py, pw, ph, { 0.05, 0.09, 0.08, 0.98 }, { 0.35, 0.70, 0.48, 0.7 })
  love.graphics.setFont(game.fonts.title or game.fonts.button)
  love.graphics.setColor(0.48, 0.95, 0.62)
  love.graphics.printf("AJUSTES", px, py + 16, pw, "center")

  local mx, my = toVirtual(love.mouse.getPosition())
  local muted = Audio.isMuted()
  local vals = { Audio.getMusicVol(), Audio.getSfxVol() }
  local names = { "Música", "Efectos" }
  for i = 1, 2 do
    local tx, ty, tw, th = settingsSliderRect(i)
    love.graphics.setFont(game.fonts.small)
    love.graphics.setColor(0.86, 0.93, 0.90)
    love.graphics.print(names[i], tx, ty - 22)
    love.graphics.printf(math.floor(vals[i] * 100 + 0.5) .. "%", tx, ty - 22, tw, "right")
    love.graphics.setColor(0.14, 0.20, 0.18, 0.9)
    love.graphics.rectangle("fill", math.floor(tx), math.floor(ty), math.floor(tw), th)
    if muted then love.graphics.setColor(0.33, 0.40, 0.37) else love.graphics.setColor(0.40, 0.85, 0.55) end
    love.graphics.rectangle("fill", math.floor(tx), math.floor(ty), math.floor(tw * vals[i]), th)
    local kx = tx + tw * vals[i]
    love.graphics.setColor(0.92, 0.99, 0.95)
    pxDisc(kx, ty + th / 2, 9, 3)
    love.graphics.setColor(0.30, 0.58, 0.42)
    pxRing(kx, ty + th / 2, 9, 3, 3)
  end

  local sx, sy, sw, sh = settingsMuteRect()
  pxFrame(sx, sy, sw, sh, muted and { 0.46, 0.13, 0.13, 0.96 } or { 0.10, 0.28, 0.18, 0.95 },
    { muted and 0.95 or 0.45, muted and 0.45 or 0.75, muted and 0.45 or 0.52, 0.85 })
  -- icono de bocina (tachada cuando está silenciado)
  local icx, icy = sx + 34, sy + sh / 2
  love.graphics.setColor(0.96, 0.98, 0.96)
  love.graphics.rectangle("fill", icx - 11, icy - 4, 5, 8)
  love.graphics.polygon("fill", icx - 6, icy - 4, icx, icy - 10, icx, icy + 10, icx - 6, icy + 4)
  if muted then
    love.graphics.setColor(1.0, 0.62, 0.62)
    love.graphics.setLineWidth(2.6)
    love.graphics.line(icx + 4, icy - 9, icx + 15, icy + 9)
    love.graphics.setLineWidth(1)
  else
    love.graphics.setColor(0.62, 0.96, 0.74)
    love.graphics.setLineWidth(2.2)
    love.graphics.arc("line", "open", icx + 2, icy, 7, -0.55, 0.55)
    love.graphics.arc("line", "open", icx + 2, icy, 11, -0.55, 0.55)
    love.graphics.setLineWidth(1)
  end
  love.graphics.setFont(game.fonts.button)
  love.graphics.setColor(0.97, 0.99, 0.97)
  love.graphics.printf(muted and "SONIDO SILENCIADO" or "Sonido activado", sx + 28, sy + sh / 2 - 10, sw - 52, "center")

  local bx, by, bw, bh = settingsBackRect()
  local hover = (not game.realMobile) and isInsideRect(mx, my, bx, by, bw, bh)
  pxFrame(bx, by, bw, bh, { 0.10, 0.30, 0.18, 0.95 }, { hover and 0.55 or 0.35, 0.80, 0.50, 0.8 })
  love.graphics.setColor(0.92, 0.98, 0.94)
  love.graphics.printf("Pa' atrás", bx, by + bh / 2 - 10, bw, "center")
end

-- Pantalla para ver y elegir las habilidades de los jefes (caras minimalistas)
local function drawAbilitiesScreen()
  local width, height = screenDims()
  love.graphics.setColor(0.02, 0.04, 0.05, 0.82)
  love.graphics.rectangle("fill", 0, 0, width, height)
  local px, py, pw, ph = abilitiesPanelRect()
  pxFrame(px, py, pw, ph, { 0.05, 0.09, 0.08, 0.97 }, { 0.35, 0.70, 0.48, 0.5 })
  love.graphics.setFont(game.fonts.title or game.fonts.button)
  love.graphics.setColor(0.48, 0.95, 0.62)
  love.graphics.printf("PODERES", px, py + 14, pw, "center")

  local p = game.player
  local eqCount = (p and p.equipped) and #p.equipped or 0
  love.graphics.setFont(game.fonts.small)
  love.graphics.setColor(0.78, 0.86, 0.82)
  love.graphics.printf("Toca pa' ponerte o quitarte  ·  " .. eqCount .. "/3 activas", px, py + 50, pw, "center")

  for i = 1, #ABILITY_DEFS do
    local def = ABILITY_DEFS[i]
    local cx, cy, cr = abilityCellRect(i)
    local unlocked = p and p.unlocked and p.unlocked[def.key]
    local equipped = false
    if p and p.equipped then for _, k in ipairs(p.equipped) do if k == def.key then equipped = true end end end

    love.graphics.setColor(0.09, 0.12, 0.12, 0.9)
    pxDisc(cx, cy, cr + 8, 3)
    drawBossFace(def.key, cx, cy, cr, unlocked)

    if not unlocked then                     -- velo oscuro + candado
      love.graphics.setColor(0.02, 0.03, 0.03, 0.55)
      pxDisc(cx, cy, cr + 8, 3)
      love.graphics.setColor(0.85, 0.88, 0.86, 0.95)
      love.graphics.rectangle("fill", cx - 7, cy - 1, 14, 11)
      love.graphics.setLineWidth(2.4)
      love.graphics.arc("line", "open", cx, cy - 1, 5, math.pi, 2 * math.pi)
      love.graphics.setLineWidth(1)
    end

    if equipped then                         -- aro fuerte + check
      love.graphics.setColor(def.color[1], def.color[2], def.color[3], 1)
      pxRing(cx, cy, cr + 8, 3, 4)
      pxDisc(cx + cr, cy - cr - 2, 8, 2)
      love.graphics.setColor(0.05, 0.08, 0.06)
      love.graphics.setLineWidth(2.4)
      love.graphics.line(cx + cr - 3.5, cy - cr - 2, cx + cr - 1, cy - cr + 1, cx + cr + 4, cy - cr - 5)
      love.graphics.setLineWidth(1)
    elseif unlocked then
      love.graphics.setColor(0.45, 0.70, 0.52, 0.7)
      pxRing(cx, cy, cr + 8, 3, 3)
    else
      love.graphics.setColor(0.30, 0.33, 0.33, 0.7)
      pxRing(cx, cy, cr + 8, 3, 3)
    end

    love.graphics.setFont(game.fonts.small)
    love.graphics.setColor(unlocked and 0.92 or 0.5, unlocked and 0.96 or 0.52, unlocked and 0.94 or 0.5)
    love.graphics.printf(def.name, cx - 60, cy + cr + 14, 120, "center")
  end

  local mx, my = toVirtual(love.mouse.getPosition())
  local bx, by, bw, bh = abilitiesBackRect()
  local hover = (not game.realMobile) and isInsideRect(mx, my, bx, by, bw, bh)
  pxFrame(bx, by, bw, bh, { 0.10, 0.30, 0.18, 0.92 }, { hover and 0.55 or 0.35, 0.80, 0.50, 0.8 })
  love.graphics.setFont(game.fonts.button)
  love.graphics.setColor(0.92, 0.98, 0.94)
  love.graphics.printf("Pa' atrás", bx, by + bh / 2 - 10, bw, "center")
end

-- Dibuja al niño sentado en la hierba contemplando la luna en el cielo
local function drawSittingPlayer(x, y, scale)
  local s = scale or 1.2
  love.graphics.push()
  love.graphics.translate(x, y)

  -- Sombra suave en la hierba
  love.graphics.setColor(0.02, 0.04, 0.03, 0.6)
  love.graphics.ellipse("fill", 2 * s, 0, 24 * s, 7 * s)

  -- Mochila aventurera apoyada en el suelo detrás de él (a la izquierda)
  love.graphics.setColor(0.38, 0.20, 0.10)
  love.graphics.rectangle("fill", -22 * s, -16 * s, 13 * s, 15 * s, 3 * s, 3 * s)
  love.graphics.setColor(0.50, 0.27, 0.14)
  love.graphics.rectangle("fill", -20 * s, -15 * s, 10 * s, 13 * s, 2 * s, 2 * s)
  love.graphics.setColor(0.70, 0.68, 0.60)
  love.graphics.line(-20 * s, -10 * s, -12 * s, -10 * s)
  love.graphics.setColor(0.28, 0.14, 0.08)
  love.graphics.line(-16 * s, -14 * s, -10 * s, -3 * s)

  -- Piernas sentadas hacia adelante (hacia la derecha)
  love.graphics.setColor(0.14, 0.20, 0.30)
  love.graphics.rectangle("fill", -6 * s, -12 * s, 17 * s, 8 * s, 3 * s, 3 * s)
  love.graphics.setColor(0.20, 0.30, 0.44)
  love.graphics.rectangle("fill", -5 * s, -11 * s, 15 * s, 6 * s, 2 * s, 2 * s)

  -- Pierna baja y rodillas dobladas en el pasto
  love.graphics.setColor(0.14, 0.20, 0.30)
  love.graphics.rectangle("fill", 6 * s, -9 * s, 12 * s, 7 * s, 2 * s, 2 * s)

  -- Botas de cuero marrón sobre la hierba
  love.graphics.setColor(0.38, 0.24, 0.16)
  love.graphics.rectangle("fill", 14 * s, -9 * s, 10 * s, 7 * s, 2 * s, 2 * s)
  love.graphics.setColor(0.78, 0.74, 0.65)
  love.graphics.rectangle("fill", 14 * s, -3 * s, 10 * s, 3 * s, 1 * s, 1 * s)
  love.graphics.setColor(0.92, 0.88, 0.80)
  love.graphics.line(16 * s, -6 * s, 20 * s, -5 * s)

  -- Torso con franelilla (camiseta sin mangas) clara
  love.graphics.setColor(0.70, 0.73, 0.76)
  love.graphics.rectangle("fill", -10 * s, -28 * s, 16 * s, 18 * s, 4 * s, 4 * s)
  love.graphics.setColor(0.86, 0.89, 0.92)
  love.graphics.rectangle("fill", -8 * s, -27 * s, 13 * s, 16 * s, 3 * s, 3 * s)
  -- Hombros desnudos a los lados (la franelilla no tiene mangas)
  love.graphics.setColor(0.86, 0.62, 0.44)
  love.graphics.rectangle("fill", -10 * s, -26 * s, 3.5 * s, 7 * s, 2 * s, 2 * s)
  love.graphics.rectangle("fill", 2.5 * s, -26 * s, 3.5 * s, 7 * s, 2 * s, 2 * s)

  -- Brazos DESNUDOS (apoyados en el suelo y sobre la rodilla)
  love.graphics.setLineWidth(2.4)
  love.graphics.setColor(0.88, 0.65, 0.46)
  love.graphics.line(-8 * s, -23 * s, -13 * s, -4 * s)
  love.graphics.circle("fill", -13 * s, -3 * s, 2.8 * s)
  love.graphics.line(2 * s, -23 * s, 7 * s, -11 * s)
  love.graphics.circle("fill", 7 * s, -11 * s, 2.8 * s)
  love.graphics.setLineWidth(1)

  -- Pañuelo rojo en el cuello
  love.graphics.setColor(0.80, 0.22, 0.20)
  love.graphics.polygon("fill", -4 * s, -29 * s, 4 * s, -28 * s, 0 * s, -24 * s)

  -- Cuello
  love.graphics.setColor(0.78, 0.54, 0.38)
  love.graphics.rectangle("fill", -2 * s, -33 * s, 6 * s, 5 * s)

  -- Cabeza mirando hacia la luna (inclinada arriba-derecha)
  love.graphics.setColor(0.24, 0.15, 0.10)
  love.graphics.circle("fill", -2 * s, -41 * s, 11 * s)
  love.graphics.setColor(0.34, 0.20, 0.13)
  love.graphics.circle("fill", -2 * s, -42 * s, 10.5 * s)

  -- Rostro sereno mirando hacia la luna
  love.graphics.setColor(0.92, 0.68, 0.48)
  love.graphics.ellipse("fill", 2 * s, -40 * s, 9.5 * s, 10 * s)

  -- Oreja
  love.graphics.setColor(0.88, 0.62, 0.44)
  love.graphics.circle("fill", -6 * s, -39 * s, 2.6 * s)

  -- Mejilla sonrosada
  love.graphics.setColor(0.95, 0.45, 0.45, 0.45)
  love.graphics.ellipse("fill", 4 * s, -38 * s, 2.5 * s, 1.6 * s)

  -- Nariz apuntando hacia la luna (arriba-derecha)
  love.graphics.setColor(0.85, 0.58, 0.42)
  love.graphics.circle("fill", 8 * s, -41 * s, 1.4 * s)

  -- Sonrisa tranquila
  love.graphics.setColor(0.60, 0.28, 0.22)
  love.graphics.arc("line", 5 * s, -36.5 * s, 2.4 * s, 0.2, math.pi - 0.4)

  -- Ojo grande mirando directamente a la luna
  love.graphics.setColor(1, 1, 1, 0.98)
  love.graphics.ellipse("fill", 4.5 * s, -42.5 * s, 3.4 * s, 4.0 * s)
  love.graphics.setColor(0.36, 0.22, 0.14)
  love.graphics.circle("fill", 5.6 * s, -43.8 * s, 2.3 * s)
  love.graphics.setColor(0.08, 0.06, 0.06)
  love.graphics.circle("fill", 5.6 * s, -43.8 * s, 1.3 * s)
  -- Brillo blanco reflejando la luna llena
  love.graphics.setColor(1, 1, 1, 0.98)
  love.graphics.circle("fill", 6.3 * s, -44.8 * s, 1.1 * s)
  love.graphics.circle("fill", 4.8 * s, -43.2 * s, 0.6 * s)

  -- Ceja arqueada con curiosidad
  love.graphics.setColor(0.30, 0.18, 0.12)
  love.graphics.setLineWidth(1.2)
  love.graphics.line(2 * s, -46.5 * s, 7.5 * s, -47.8 * s)

  -- Flequillo y coronilla superior
  love.graphics.setColor(0.38, 0.22, 0.14)
  love.graphics.arc("fill", 0, -44 * s, 10.5 * s, math.pi * 0.95, math.pi * 1.95)
  love.graphics.circle("fill", -1 * s, -48 * s, 7 * s)
  love.graphics.polygon("fill", -9 * s, -44 * s, -4 * s, -45 * s, -7 * s, -50 * s)
  love.graphics.polygon("fill", -4 * s, -47 * s, 2 * s, -46 * s, -1 * s, -52 * s)
  love.graphics.polygon("fill", 2 * s, -46 * s, 7 * s, -44 * s, 4 * s, -50 * s)

  -- Reflejo plateado de la luna en su cabello
  love.graphics.setColor(0.65, 0.78, 0.88, 0.55)
  love.graphics.ellipse("fill", 2 * s, -47 * s, 4.5 * s, 1.8 * s)

  love.graphics.pop()
end

local function drawMenu()
  local width, height = screenDims()
  local t = game.menuTime or 0
  local mx, my = love.mouse.getPosition()

  -- === Pase de fondo a baja resolución -> pixel art (se escala con nearest) ===
  local PX = 3
  local pcw, pch = math.ceil(width / PX), math.ceil(height / PX)
  if not game.menuPxCanvas or game.menuPxCanvas:getWidth() ~= pcw or game.menuPxCanvas:getHeight() ~= pch then
    game.menuPxCanvas = love.graphics.newCanvas(pcw, pch, { dpiscale = 1 }); game.menuPxCanvas:setFilter("nearest", "nearest")
  end
  love.graphics.setCanvas(game.menuPxCanvas)
  love.graphics.clear(0, 0, 0, 0)
  love.graphics.push()
  love.graphics.origin()                               -- sin esto hereda game.scale y no llena la pantalla
  love.graphics.scale(1 / PX)

  -- 1. Fondo degradado de noche profunda (cielo a bosque)
  for y = 0, height, 4 do
    local factor = y / height
    local r = 0.02 + factor * 0.025
    local g = 0.04 + factor * 0.045
    local b = 0.08 + factor * 0.015
    love.graphics.setColor(r, g, b)
    love.graphics.rectangle("fill", 0, y, width, 4)
  end

  local groundY = height * 0.74

  -- 2. Estrellas titilantes en el firmamento
  if not game.menuStars then
    game.menuStars = {}
    for _ = 1, 60 do
      table.insert(game.menuStars, {
        x = love.math.random(),
        y = love.math.random() * 0.60,
        speed = 1.5 + love.math.random() * 2.5,
        phase = love.math.random() * 10,
        size = love.math.random() < 0.25 and 1.8 or 1.1,
      })
    end
  end
  for _, star in ipairs(game.menuStars) do
    local alpha = 0.25 + 0.65 * (0.5 + 0.5 * math.sin(t * star.speed + star.phase))
    love.graphics.setColor(0.90, 0.95, 1.0, alpha)
    love.graphics.circle("fill", star.x * width, star.y * height, star.size)
  end

  -- 3. Luna llena brillante con halo amplio en la esquina superior derecha
  local moonX, moonY = width - 100, 86
  love.graphics.setColor(0.70, 0.86, 1.0, 0.04)
  love.graphics.circle("fill", moonX, moonY, 90)
  love.graphics.setColor(0.75, 0.88, 1.0, 0.07)
  love.graphics.circle("fill", moonX, moonY, 60)
  love.graphics.setColor(0.85, 0.94, 1.0, 0.13)
  love.graphics.circle("fill", moonX, moonY, 40)
  love.graphics.setColor(0.94, 0.96, 1.0, 0.96)
  love.graphics.circle("fill", moonX, moonY, 25)
  -- Cráteres lunares sutiles
  love.graphics.setColor(0.80, 0.85, 0.92, 0.8)
  love.graphics.circle("fill", moonX - 6, moonY - 5, 4.5)
  love.graphics.circle("fill", moonX + 7, moonY + 4, 3.2)
  love.graphics.circle("fill", moonX + 3, moonY - 8, 2.5)
  -- Jirones de nube cruzando la luna lentamente (velo tenue)
  for ci = 1, 2 do
    local cw = (t * (5 + ci * 3) + ci * 50) % (170) - 55
    love.graphics.setColor(0.05, 0.07, 0.11, 0.28)
    love.graphics.ellipse("fill", moonX - 30 + cw, moonY + (ci == 1 and 9 or 15), 22, 3.5)
  end

  -- 4. Colinas lejanas difusas tras el bosque
  love.graphics.setColor(0.02, 0.045, 0.05)
  love.graphics.ellipse("fill", width * 0.28, groundY + 6, width * 0.5, 54)
  love.graphics.ellipse("fill", width * 0.76, groundY + 10, width * 0.5, 60)

  -- Bosque en dos capas de profundidad (generado una vez)
  if not game.menuForest or game.menuForest.w ~= width then
    game.menuForest = { w = width, back = {}, front = {} }
    local x = -14
    while x < width + 20 do
      local pw = 13 + love.math.random() * 9
      table.insert(game.menuForest.back, { x = x, pw = pw * 0.85, ph = 30 + love.math.random() * 22 })
      x = x + pw * 1.05
    end
    x = -24
    while x < width + 30 do
      local pw = 19 + love.math.random() * 13
      table.insert(game.menuForest.front, { x = x, pw = pw, ph = 44 + love.math.random() * 32 })
      x = x + pw * 0.95
    end
  end
  local function pine(px, baseY, pw, ph, col)
    love.graphics.setColor(col)
    love.graphics.polygon("fill", px - pw, baseY, px + pw, baseY, px, baseY - ph)
    love.graphics.polygon("fill", px - pw * 0.72, baseY - ph * 0.42, px + pw * 0.72, baseY - ph * 0.42, px, baseY - ph * 1.12)
  end
  for _, p in ipairs(game.menuForest.back) do
    pine(p.x, groundY + 6, p.pw, p.ph, { 0.035, 0.065, 0.075 })
  end
  for _, p in ipairs(game.menuForest.front) do
    pine(p.x, groundY + 10, p.pw, p.ph, { 0.015, 0.038, 0.040 })
  end

  -- Ojos de monstruos acechando entre los árboles (parpadean y laten)
  if not game.menuEyes then
    game.menuEyes = {
      { x = 0.07, y = 0.645, r = 1, s = 1.7 }, { x = 0.205, y = 0.675, r = 0, s = 2.3 },
      { x = 0.305, y = 0.620, r = 1, s = 0.6 }, { x = 0.645, y = 0.660, r = 0, s = 3.1 },
      { x = 0.785, y = 0.632, r = 1, s = 1.2 }, { x = 0.905, y = 0.672, r = 0, s = 2.7 },
      { x = 0.705, y = 0.700, r = 1, s = 4.0 },
    }
  end
  for _, e in ipairs(game.menuEyes) do
    local blink = math.sin(t * 0.7 + e.s * 2.1)
    if blink > -0.85 then                                   -- cierra los ojos de vez en cuando
      local pulse = 0.55 + 0.45 * math.sin(t * 2.3 + e.s)
      local ex, ey = e.x * width, e.y * height
      local er, eg, eb = (e.r == 1) and 1.0 or 1.0, (e.r == 1) and 0.22 or 0.62, (e.r == 1) and 0.18 or 0.12
      love.graphics.setColor(er, eg, eb, 0.14 * pulse)
      love.graphics.circle("fill", ex, ey, 7)                -- resplandor
      love.graphics.setColor(er, eg, eb, 0.9 * pulse)
      love.graphics.circle("fill", ex - 3, ey, 1.6)
      love.graphics.circle("fill", ex + 3, ey, 1.6)
    end
  end

  -- Capa de suelo nocturno en primer plano
  love.graphics.setColor(0.035, 0.070, 0.055)
  love.graphics.rectangle("fill", 0, groundY, width, height - groundY)
  love.graphics.setColor(0.02, 0.04, 0.035)
  love.graphics.rectangle("fill", 0, groundY + 25, width, height - groundY - 25)

  -- Pinos enmarcando el horizonte en primer plano
  if not game.menuTrees or game.menuTrees.w ~= width then
    game.menuTrees = { w = width,
      { x = 45, y = groundY + 25, scale = 1.35 },
      { x = width - 45, y = groundY + 25, scale = 1.35 },
      { x = width - 120, y = groundY + 18, scale = 1.0 } }
  end
  for _, tr in ipairs(game.menuTrees) do drawTree(tr) end

  -- Briznas de hierba iluminadas
  love.graphics.setColor(0.10, 0.18, 0.14, 0.5)
  for gx = 20, width - 20, 28 do
    love.graphics.line(gx, groundY + 2, gx + 2, groundY - 5, gx + 5, groundY + 1)
  end

  -- Niebla a ras de suelo que se desplaza
  for mi = 1, 3 do
    local myy = groundY - 8 + mi * 9
    local mdx = (t * (7 + mi * 5)) % (width + 260) - 130
    love.graphics.setColor(0.52, 0.62, 0.64, 0.045)
    love.graphics.ellipse("fill", mdx, myy, 170, 15)
    love.graphics.ellipse("fill", width - mdx * 0.7, myy + 5, 150, 13)
  end

  -- Fin del pase de fondo: volcar el canvas pixelado a pantalla
  love.graphics.pop()
  love.graphics.setCanvas()
  love.graphics.setColor(1, 1, 1, 1)
  love.graphics.draw(game.menuPxCanvas, 0, 0, 0, PX, PX)

  -- 5. El niño sentado en la hierba mirando la luna (sprite pixel-art)
  if game.sittingSprite then
    local spr = game.sittingSprite
    local sw, sh = spr:getWidth(), spr:getHeight()
    local sc = 1.35
    love.graphics.setColor(0.02, 0.04, 0.03, 0.55)
    love.graphics.ellipse("fill", width * 0.16 + 4, groundY + 14, 26, 7)
    love.graphics.setColor(1, 1, 1, 1)
    love.graphics.draw(spr, width * 0.16, groundY + 14, 0, sc, sc, sw / 2, sh)
  else
    drawSittingPlayer(width * 0.16, groundY + 14, 1.25)
  end

  -- 6. Luciérnagas flotantes del menú
  if not game.menuFireflies then
    game.menuFireflies = {}
    for _ = 1, 26 do
      table.insert(game.menuFireflies, {
        x = love.math.random(),
        y = love.math.random() * 0.85,
        speed = 0.9 + love.math.random() * 1.5,
        seed = love.math.random() * 30,
        size = 1.2 + love.math.random() * 1.4,
      })
    end
  end
  for _, ff in ipairs(game.menuFireflies) do
    local fx = (ff.x * width + math.sin(t * ff.speed + ff.seed) * 22) % width
    local fy = (ff.y * height + math.cos(t * ff.speed * 0.8 + ff.seed) * 16) % height
    local glow = 0.5 + 0.5 * math.sin(t * 3.5 + ff.seed)
    local pfx, pfy = math.floor(fx / 3) * 3, math.floor(fy / 3) * 3
    love.graphics.setColor(0.85, 0.98, 0.40, 0.22 * glow)
    love.graphics.rectangle("fill", pfx - 3, pfy - 3, 9, 9)
    love.graphics.setColor(1.0, 1.0, 0.70, 0.85 * glow)
    love.graphics.rectangle("fill", pfx, pfy, 3, 3)
  end

  -- 6b. Viñeta cinematográfica que oscurece los bordes
  local vb = 115
  for i = 0, vb, 2 do
    local f = 1 - i / vb; local a = f * f * 0.42
    love.graphics.setColor(0.0, 0.01, 0.02, a)
    love.graphics.rectangle("fill", 0, i, width, 2)
    love.graphics.setColor(0.0, 0.005, 0.01, f * f * 0.52)
    love.graphics.rectangle("fill", 0, height - i - 2, width, 2)
  end
  local vx = 150
  for i = 0, vx, 2 do
    local f = 1 - i / vx; local a = f * f * 0.40
    love.graphics.setColor(0.0, 0.01, 0.02, a)
    love.graphics.rectangle("fill", i, 0, 2, height)
    love.graphics.rectangle("fill", width - i - 2, 0, 2, height)
  end

  -- 7. Título "SURVIVORS ARENA" con halo esmeralda y leve flotación
  local titleY = math.floor(height * 0.10) + math.sin(t * 0.8) * 2

  -- Halo de resplandor tras el título
  for gi = 5, 1, -1 do
    love.graphics.setColor(0.24, 0.90, 0.46, 0.022 * gi)
    love.graphics.ellipse("fill", width / 2, titleY + 22, 140 + gi * 40, 20 + gi * 7)
  end

  -- Insignia en forma de diamante esmeralda
  love.graphics.setColor(0.10, 0.25, 0.18, 0.8)
  love.graphics.polygon("fill", width / 2 - 24, titleY - 22, width / 2, titleY - 38, width / 2 + 24, titleY - 22, width / 2, titleY - 10)
  love.graphics.setColor(0.48, 0.95, 0.62)
  love.graphics.polygon("line", width / 2 - 24, titleY - 22, width / 2, titleY - 38, width / 2 + 24, titleY - 22, width / 2, titleY - 10)
  love.graphics.circle("fill", width / 2, titleY - 24, 4)

  -- Sombra proyectada del título
  love.graphics.setFont(game.fonts.hero or game.fonts.title)
  love.graphics.setColor(0.01, 0.02, 0.04, 0.95)
  love.graphics.printf("Yefferson José", 0, titleY + 3, width, "center")
  love.graphics.printf("Yefferson José", 2, titleY + 2, width, "center")

  -- Título en Verde Esmeralda resplandeciente
  love.graphics.setColor(0.48, 0.95, 0.62)
  love.graphics.printf("Yefferson José", 0, titleY, width, "center")

  -- Cápsula del subtítulo
  local subW = 280
  local subH = 26
  local subX = width / 2 - subW / 2
  local subY = titleY + 44
  pxFrame(subX, subY, subW, subH, { 0.06, 0.12, 0.10, 0.9 }, { 0.35, 0.70, 0.48, 0.85 })

  -- Diamantes decorativos a los lados (dibujados vectorialmente para evitar caracteres rotos)
  love.graphics.setColor(0.48, 0.95, 0.62)
  love.graphics.polygon("fill", subX + 16, subY + 13, subX + 19, subY + 9, subX + 22, subY + 13, subX + 19, subY + 17)
  love.graphics.polygon("fill", subX + subW - 22, subY + 13, subX + subW - 19, subY + 9, subX + subW - 16, subY + 13, subX + subW - 19, subY + 17)

  love.graphics.setFont(game.fonts.badge or game.fonts.small)
  love.graphics.setColor(0.85, 0.94, 0.90)
  love.graphics.printf("¿Sueños o no?", subX, subY + 6, subW, "center")

  -- Mejor marca guardada
  if (Save.data.bestWave or 0) > 0 then
    love.graphics.setFont(game.fonts.small)
    love.graphics.setColor(0.96, 0.82, 0.35, 0.95)
    love.graphics.printf("Tu mejor vaina: Oleada " .. Save.data.bestWave, 0, subY + 32, width, "center")
  end

  -- 8. Botón Principal "JUGAR AHORA"
  local btnX, btnY, btnW, btnH = menuPlayButtonRect()
  local isHover = isInsideRect(mx, my, btnX, btnY, btnW, btnH)

  -- Sombra plana del botón
  love.graphics.setColor(0.01, 0.03, 0.02, 0.6)
  love.graphics.rectangle("fill", math.floor(btnX), math.floor(btnY + 4), math.floor(btnW), math.floor(btnH))

  if isHover then
    pxFrame(btnX, btnY - 1, btnW, btnH, { 0.32, 0.80, 0.50 }, { 0.85, 1.0, 0.90 }, { 0.55, 0.95, 0.68 })
  else
    pxFrame(btnX, btnY, btnW, btnH, { 0.17, 0.46, 0.27 }, { 0.42, 0.82, 0.55, 0.75 + 0.22 * math.sin(t * 4) }, { 0.28, 0.62, 0.40 })
  end

  -- Icono vector de Play ▶ dibujado limpiamente sin depender de fuentes
  local triColor = isHover and { 1, 1, 1 } or { 0.92, 0.98, 0.94 }
  love.graphics.setColor(triColor[1], triColor[2], triColor[3])
  love.graphics.polygon("fill", btnX + 44, btnY + 16, btnX + 44, btnY + 30, btnX + 57, btnY + 23)

  -- Texto del botón (sin "[Enter]" en móvil)
  local playLabel = game.isMobile and "JUGAR AHORA" or "JUGAR AHORA  [Enter]"
  love.graphics.setFont(game.fonts.button)
  love.graphics.setColor(0.03, 0.08, 0.05, 0.85)
  love.graphics.printf(playLabel, btnX + 8, btnY + 15, btnW, "center")
  love.graphics.setColor(0.96, 0.99, 0.96)
  love.graphics.printf(playLabel, btnX + 8, btnY + 14, btnW, "center")

  -- 9. Tarjeta de Guía Rápida de Controles (con iconos y filas)
  local cardW = math.min(560, width - 40)
  local cardH = 128
  local cardX = math.floor(width / 2 - cardW / 2)
  local cardY = math.floor(height * 0.44)

  -- Panel translúcido estilizado con doble borde
  pxFrame(cardX, cardY, cardW, cardH, { 0.04, 0.08, 0.07, 0.94 }, { 0.30, 0.58, 0.42, 0.75 })

  -- Título de la tarjeta con diamantes a los lados
  love.graphics.setFont(game.fonts.body or game.fonts.button)
  love.graphics.setColor(0.48, 0.95, 0.65)
  love.graphics.printf("GUÍA PA' NO MORIR", cardX, cardY + 10, cardW, "center")
  local tcx = width / 2
  love.graphics.polygon("fill", tcx - 150, cardY + 19, tcx - 146, cardY + 15, tcx - 142, cardY + 19, tcx - 146, cardY + 23)
  love.graphics.polygon("fill", tcx + 142, cardY + 19, tcx + 146, cardY + 15, tcx + 150, cardY + 19, tcx + 146, cardY + 23)

  -- Línea divisoria sutil
  love.graphics.setColor(0.20, 0.40, 0.30, 0.35)
  love.graphics.line(cardX + 22, cardY + 33, cardX + cardW - 22, cardY + 33)

  -- Filas con icono + etiqueta + descripción
  love.graphics.setFont(game.fonts.small)
  local rowX, labelX, descX = cardX + 26, cardX + 48, cardX + 268
  local rows = { cardY + 46, cardY + 72, cardY + 98 }

  local function rowBg(ry, danger)
    if danger then love.graphics.setColor(0.18, 0.05, 0.05, 0.35)
    else love.graphics.setColor(0.08, 0.15, 0.11, 0.35) end
    love.graphics.rectangle("fill", math.floor(cardX + 14), math.floor(ry - 4), math.floor(cardW - 28), 20)
  end

  -- Fila 1: Movimiento (icono d-pad)
  rowBg(rows[1], false)
  local iy = rows[1] + 6
  love.graphics.setColor(0.45, 0.88, 0.60)
  love.graphics.rectangle("fill", rowX - 2, iy - 7, 5, 5, 1, 1)   -- W
  love.graphics.rectangle("fill", rowX - 9, iy, 5, 5, 1, 1)       -- A
  love.graphics.rectangle("fill", rowX - 2, iy, 5, 5, 1, 1)       -- S
  love.graphics.rectangle("fill", rowX + 5, iy, 5, 5, 1, 1)       -- D
  love.graphics.print(game.isMobile and "[ Joystick izquierdo ]" or "[ W, A, S, D  /  Joy Izq ]", labelX, rows[1])
  love.graphics.setColor(0.88, 0.94, 0.92)
  love.graphics.print("Mover al carajito", descX, rows[1])

  -- Fila 2: Disparo (icono mira)
  rowBg(rows[2], false)
  iy = rows[2] + 6
  love.graphics.setColor(0.45, 0.88, 0.60)
  love.graphics.circle("line", rowX, iy, 6)
  love.graphics.line(rowX, iy - 9, rowX, iy + 9)
  love.graphics.line(rowX - 9, iy, rowX + 9, iy)
  love.graphics.print(game.isMobile and "[ Joystick derecho ]" or "[ Clic y apuntar  /  Joy Der ]", labelX, rows[2])
  love.graphics.setColor(0.88, 0.94, 0.92)
  love.graphics.print("Darle piedra a los espantos", descX, rows[2])

  -- Fila 3: Alerta (icono calavera)
  rowBg(rows[3], true)
  iy = rows[3] + 6
  love.graphics.setColor(1.0, 0.45, 0.45)
  love.graphics.circle("fill", rowX, iy - 1, 6)
  love.graphics.rectangle("fill", rowX - 4, iy + 3, 8, 4, 1, 1)
  love.graphics.setColor(0.15, 0.0, 0.0)
  love.graphics.circle("fill", rowX - 2, iy - 1, 1.7)
  love.graphics.circle("fill", rowX + 2, iy - 1, 1.7)
  love.graphics.setColor(1.0, 0.45, 0.45)
  love.graphics.print("[ Pendiente del Culillo ]", labelX, rows[3])
  love.graphics.setColor(1.0, 0.78, 0.78)
  love.graphics.print("No dejes que el culillo llegue a 100%", descX, rows[3])

  -- Botón de La pulpería (esquina superior izquierda)
  local shx, shy, shw, shh = menuShopButtonRect()
  local shHover = (not game.realMobile) and isInsideRect(mx, my, shx, shy, shw, shh)
  pxFrame(shx, shy, shw, shh, { 0.10, 0.09, 0.04, 0.9 }, { 0.98, 0.86, 0.35, shHover and 0.95 or 0.6 })
  love.graphics.setColor(0.98, 0.84, 0.30)   -- moneda
  love.graphics.circle("fill", shx + 18, shy + shh / 2, 8)
  love.graphics.setColor(0.70, 0.55, 0.12)
  love.graphics.circle("line", shx + 18, shy + shh / 2, 8)
  love.graphics.setFont(game.fonts.small)
  love.graphics.setColor(0.98, 0.92, 0.72)
  love.graphics.printf("La bodega", shx + 30, shy + shh / 2 - 8, shw - 36, "center")

  -- Botón del Bestiario (debajo de La pulpería)
  local bbx, bby, bbw, bbh = menuBestiaryButtonRect()
  local bbHover = (not game.realMobile) and isInsideRect(mx, my, bbx, bby, bbw, bbh)
  pxFrame(bbx, bby, bbw, bbh, { 0.08, 0.06, 0.12, 0.9 }, { 0.78, 0.55, 0.95, bbHover and 0.95 or 0.6 })
  love.graphics.setColor(0.70, 0.50, 0.85)   -- librito
  love.graphics.rectangle("fill", bbx + 11, bby + bbh / 2 - 8, 14, 16, 2, 2)
  love.graphics.setColor(0.90, 0.80, 0.98)
  love.graphics.line(bbx + 18, bby + bbh / 2 - 8, bbx + 18, bby + bbh / 2 + 8)
  love.graphics.setFont(game.fonts.small)
  love.graphics.setColor(0.94, 0.88, 0.98)
  love.graphics.printf("Bestiario", bbx + 30, bby + bbh / 2 - 8, bbw - 36, "center")

  -- Botón de Ajustes (engranaje) en la esquina superior derecha del menú
  local gx, gy, gw, gh = menuGearRect()
  local gmx, gmy = toVirtual(love.mouse.getPosition())
  local ghover = (not game.realMobile) and isInsideRect(gmx, gmy, gx, gy, gw, gh)
  pxFrame(gx, gy, gw, gh, { 0.06, 0.12, 0.10, 0.9 }, { 0.35, 0.70, 0.48, ghover and 0.95 or 0.55 })
  love.graphics.setColor(0.70, 0.92, 0.78)
  love.graphics.setLineWidth(2)
  for li = 0, 2 do
    local ly = gy + 12 + li * 7
    love.graphics.line(gx + 9, ly, gx + gw - 9, ly)
    love.graphics.circle("fill", gx + 12 + (li % 2) * 13, ly, 2.6)
  end
  love.graphics.setLineWidth(1)

end

-- Pantalla de selección de dificultad: sale tras pulsar JUGAR AHORA y, al elegir,
-- arranca la animación de intro y luego el juego.
local function drawDifficulty()
  local width, height = screenDims()
  local t = game.menuTime or 0
  local mx, my = toVirtual(love.mouse.getPosition())

  -- Fondo nocturno degradado
  for y = 0, height, 4 do
    local factor = y / height
    love.graphics.setColor(0.02 + factor * 0.02, 0.04 + factor * 0.04, 0.08 + factor * 0.012)
    love.graphics.rectangle("fill", 0, y, width, 4)
  end
  -- Estrellas (reusa las del menú si existen)
  if game.menuStars then
    for _, star in ipairs(game.menuStars) do
      local alpha = 0.20 + 0.55 * (0.5 + 0.5 * math.sin(t * star.speed + star.phase))
      love.graphics.setColor(0.90, 0.95, 1.0, alpha)
      local ss = star.size > 1.5 and 2 or 1
      love.graphics.rectangle("fill", math.floor(star.x * width), math.floor(star.y * height), ss, ss)
    end
  end

  -- Título
  love.graphics.setFont(game.fonts.hero or game.fonts.title)
  local titleY = math.floor(height * 0.15)
  love.graphics.setColor(0.01, 0.02, 0.04, 0.95)
  love.graphics.printf("¿CÓMO LO QUIERES, PUES?", 2, titleY + 2, width, "center")
  love.graphics.setColor(0.48, 0.95, 0.62)
  love.graphics.printf("¿CÓMO LO QUIERES, PUES?", 0, titleY, width, "center")
  love.graphics.setFont(game.fonts.badge or game.fonts.small)
  love.graphics.setColor(0.80, 0.90, 0.86)
  love.graphics.printf("Pícale a una vaina y arranca la pesadilla", 0, titleY + 40, width, "center")

  -- Tarjetas de dificultad
  for i, dd in ipairs(DIFFICULTIES) do
    local bx, by, bw, bh = difficultyButtonRect(i)
    local sel = (game.difficulty == dd.key)
    local hov = (not game.realMobile) and isInsideRect(mx, my, bx, by, bw, bh)
    local c = dd.color
    local lit = sel or hov
    -- Fondo + borde
    local tint = sel and 0.26 or 0.13
    pxFrame(bx, by, bw, bh, { c[1] * tint, c[2] * tint, c[3] * tint, 0.94 }, { c[1], c[2], c[3], lit and 1.0 or 0.45 })
    -- Franja de color a la izquierda
    love.graphics.setColor(c[1], c[2], c[3], lit and 0.95 or 0.6)
    love.graphics.rectangle("fill", math.floor(bx), math.floor(by), 8, math.floor(bh))
    -- Nombre + subetiqueta
    love.graphics.setFont(game.fonts.button or game.fonts.body)
    love.graphics.setColor(c[1], c[2], c[3], 1.0)
    love.graphics.print(dd.name, bx + 24, by + 12)
    love.graphics.setFont(game.fonts.small)
    love.graphics.setColor(0.86, 0.93, 0.90, 0.85)
    love.graphics.print("(" .. dd.sub .. ")", bx + 24 + (game.fonts.button or game.fonts.body):getWidth(dd.name) + 10, by + 18)
    -- Descripción criolla
    love.graphics.setColor(0.82, 0.90, 0.86, 0.80)
    love.graphics.printf(dd.desc, bx + 24, by + 44, bw - 110, "left")
    -- Marca de seleccionada / número de atajo
    love.graphics.setFont(game.fonts.small)
    if sel then
      love.graphics.setColor(c[1], c[2], c[3], 1.0)
      love.graphics.printf("ELEGIDA", bx + bw - 108, by + bh / 2 - 8, 96, "right")
    else
      love.graphics.setColor(0.70, 0.82, 0.78, 0.6)
      love.graphics.printf("[" .. i .. "]", bx + bw - 108, by + bh / 2 - 8, 96, "right")
    end
  end

  -- Botón "Pa'l menú" (volver)
  local qx, qy, qw, qh = difficultyBackRect()
  local qhov = (not game.realMobile) and isInsideRect(mx, my, qx, qy, qw, qh)
  pxFrame(qx, qy, qw, qh, { 0.06, 0.12, 0.10, 0.85 }, { 0.35, 0.70, 0.48, qhov and 0.95 or 0.55 })
  love.graphics.setFont(game.fonts.small)
  love.graphics.setColor(0.86, 0.94, 0.90)
  love.graphics.printf("< Pa'l menú", qx, qy + qh / 2 - 8, qw, "center")
end

-- La pulpería: tienda de perks permanentes (se paga con lochas).
local function drawPulperia()
  local width, height = screenDims()
  local t = game.menuTime or 0
  local mx, my = toVirtual(love.mouse.getPosition())

  for y = 0, height, 4 do
    local f = y / height
    love.graphics.setColor(0.03 + f * 0.02, 0.05 + f * 0.03, 0.04 + f * 0.012)
    love.graphics.rectangle("fill", 0, y, width, 4)
  end
  if game.menuStars then
    for _, s in ipairs(game.menuStars) do
      local a = 0.18 + 0.5 * (0.5 + 0.5 * math.sin(t * s.speed + s.phase))
      love.graphics.setColor(0.9, 0.95, 1.0, a)
      local ss = s.size > 1.5 and 2 or 1
      love.graphics.rectangle("fill", math.floor(s.x * width), math.floor(s.y * height), ss, ss)
    end
  end

  -- Título + saldo
  love.graphics.setFont(game.fonts.hero or game.fonts.title)
  local ty = math.floor(height * 0.09)
  love.graphics.setColor(0.01, 0.02, 0.03, 0.9)
  love.graphics.printf("LA BODEGA", 2, ty + 2, width, "center")
  love.graphics.setColor(0.98, 0.86, 0.35)
  love.graphics.printf("LA BODEGA", 0, ty, width, "center")
  love.graphics.setFont(game.fonts.body)
  love.graphics.setColor(0.95, 0.92, 0.80)
  love.graphics.printf("Tienes " .. (Save.data.lochas or 0) .. " lochas", 0, ty + 40, width, "center")

  for i, p in ipairs(PULPERIA) do
    local rx, ry, rw, rh = pulperiaRowRect(i)
    local lvl = perkLevel(p.key)
    local cost = perkNextCost(p)
    pxFrame(rx, ry, rw, rh, { 0.07, 0.11, 0.10, 0.94 }, { 0.35, 0.55, 0.45, 0.6 })
    love.graphics.setFont(game.fonts.button or game.fonts.body)
    love.graphics.setColor(0.98, 0.86, 0.35)
    love.graphics.print(p.name, rx + 18, ry + 12)
    love.graphics.setFont(game.fonts.small)
    love.graphics.setColor(0.80, 0.88, 0.84)
    love.graphics.print("Nivel " .. lvl .. "/" .. p.max, rx + 18, ry + 42)
    love.graphics.setColor(0.72, 0.80, 0.78, 0.9)
    love.graphics.printf(p.desc, rx + 244, ry + 14, rw - 244 - 160, "left")

    local bx, by, bw, bh = pulperiaBuyRect(i)
    local maxed = (cost == nil)
    local canBuy = cost and (Save.data.lochas or 0) >= cost
    local hov = (not game.realMobile) and isInsideRect(mx, my, bx, by, bw, bh)
    local fillCol = maxed and { 0.18, 0.22, 0.20, 0.9 }
      or (canBuy and { 0.14, hov and 0.42 or 0.32, 0.20, 0.95 } or { 0.22, 0.10, 0.10, 0.8 })
    pxFrame(bx, by, bw, bh, fillCol, { 0.5, 0.8, 0.55, (canBuy and (hov and 0.95 or 0.7)) or 0.4 })
    love.graphics.setFont(game.fonts.small)
    love.graphics.setColor(0.95, 0.98, 0.95)
    local label
    if maxed then label = "AL TOPE"
    elseif canBuy then label = "Comprar\n" .. cost .. " lochas"
    else label = "Faltan\n" .. (cost - (Save.data.lochas or 0)) .. " lochas" end
    love.graphics.printf(label, bx, by + 6, bw, "center")
  end

  local qx, qy, qw, qh = pulperiaBackRect()
  local qhov = (not game.realMobile) and isInsideRect(mx, my, qx, qy, qw, qh)
  pxFrame(qx, qy, qw, qh, { 0.06, 0.12, 0.10, 0.85 }, { 0.35, 0.70, 0.48, qhov and 0.95 or 0.55 })
  love.graphics.setFont(game.fonts.small)
  love.graphics.setColor(0.86, 0.94, 0.90)
  love.graphics.printf("< Pa'l menú", qx, qy + qh / 2 - 8, qw, "center")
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
  game.state = "bestiary"
  game.uiCooldown = 0.15
end

local function drawBestiary()
  local width, height = screenDims()
  local t = game.menuTime or 0
  local mx, my = toVirtual(love.mouse.getPosition())

  for y = 0, height, 4 do
    local f = y / height
    love.graphics.setColor(0.03 + f * 0.02, 0.04 + f * 0.02, 0.06 + f * 0.02)
    love.graphics.rectangle("fill", 0, y, width, 4)
  end
  if game.menuStars then
    for _, s in ipairs(game.menuStars) do
      local a = 0.18 + 0.5 * (0.5 + 0.5 * math.sin(t * s.speed + s.phase))
      love.graphics.setColor(0.9, 0.95, 1.0, a)
      local ss = s.size > 1.5 and 2 or 1
      love.graphics.rectangle("fill", math.floor(s.x * width), math.floor(s.y * height), ss, ss)
    end
  end

  local list = bestiaryList()
  local unlocked = 0
  for _, e in ipairs(list) do
    if Save.data.bestiary and Save.data.bestiary[e.key] then unlocked = unlocked + 1 end
  end

  love.graphics.setFont(game.fonts.hero or game.fonts.title)
  local ty = math.floor(height * 0.055)
  love.graphics.setColor(0.01, 0.02, 0.03, 0.9)
  love.graphics.printf("BESTIARIO", 2, ty + 2, width, "center")
  love.graphics.setColor(0.86, 0.72, 0.98)
  love.graphics.printf("BESTIARIO", 0, ty, width, "center")
  love.graphics.setFont(game.fonts.small)
  love.graphics.setColor(0.85, 0.88, 0.95)
  love.graphics.printf("Derrotá a cada jefe pa' llenar su ficha  —  " .. unlocked .. "/" .. #list, 0, ty + 38, width, "center")

  for i, e in ipairs(list) do
    local rx, ry, rw, rh = bestiaryCardRect(i)
    local got = Save.data.bestiary and Save.data.bestiary[e.key]
    local cardFill = got and { e.boss and 0.16 or 0.10, 0.09, e.boss and 0.18 or 0.13, 0.92 } or { 0.06, 0.06, 0.08, 0.85 }
    pxFrame(rx, ry, rw, rh, cardFill, { got and 0.55 or 0.22, got and 0.45 or 0.22, got and 0.70 or 0.26, 0.6 })
    if got then
      love.graphics.setFont(game.fonts.button or game.fonts.small)
      love.graphics.setColor(e.boss and 1.0 or 0.92, e.boss and 0.80 or 0.88, e.boss and 0.35 or 0.95)
      love.graphics.printf(e.name, rx + 8, ry + 8, rw - 16, "left")
      love.graphics.setFont(game.fonts.small)
      love.graphics.setColor(0.80, 0.82, 0.88)
      love.graphics.printf(e.lore, rx + 8, ry + 34, rw - 16, "left")
    else
      love.graphics.setFont(game.fonts.hero or game.fonts.title)
      love.graphics.setColor(0.45, 0.45, 0.52, 0.8)
      love.graphics.printf("???", rx, ry + rh / 2 - 22, rw, "center")
      love.graphics.setFont(game.fonts.small)
      love.graphics.setColor(0.55, 0.55, 0.62, 0.7)
      love.graphics.printf("Derrótalo pa' saber", rx + 8, ry + rh - 24, rw - 16, "center")
    end
  end

  local qx, qy, qw, qh = bestiaryBackRect()
  local qhov = (not game.realMobile) and isInsideRect(mx, my, qx, qy, qw, qh)
  pxFrame(qx, qy, qw, qh, { 0.10, 0.08, 0.14, 0.85 }, { 0.6, 0.45, 0.75, qhov and 0.95 or 0.55 })
  love.graphics.setFont(game.fonts.small)
  love.graphics.setColor(0.90, 0.86, 0.95)
  love.graphics.printf("< Pa'l menú", qx, qy + qh / 2 - 8, qw, "center")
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
  love.graphics.ellipse("fill", 0, 62, 52, 11)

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
  return width - 154, 14, 92, 30                 -- a la izquierda del botón de pausa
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
    local h = 14 + #lines * 20
    pxFrame(bx, ty, w, h, { 0.05, 0.06, 0.09, 0.92 }, { accent[1], accent[2], accent[3], 0.8 })
    love.graphics.setFont(game.fonts.body)
    for i, ln in ipairs(lines) do
      love.graphics.setColor(0.96, 0.96, 0.95, 1)
      love.graphics.printf(ln, bx + 8, ty + 7 + (i - 1) * 20, w - 16, "center")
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
    speech(leftX, cy - r - 70, 224, { "Arrastra en esta mitad", "para MOVERTE" }, acc)
  elseif tut.step == 2 then
    local acc = { 0.98, 0.78, 0.35 }
    ghostStick(rightX, cy, acc)
    speech(rightX, cy - r - 70, 248, { "Arrastra en esta mitad para", "APUNTAR y LANZAR piedras" }, acc)
  elseif tut.step == 3 then
    local acc = { 0.95, 0.46, 0.50 }
    local fx = width / 2
    love.graphics.setColor(acc[1], acc[2], acc[3], 0.6 + 0.4 * pulse)   -- flecha a la barra de miedo
    love.graphics.setLineWidth(3)
    love.graphics.line(fx, 172, fx, 122)
    love.graphics.polygon("fill", fx - 7, 128, fx + 7, 128, fx, 110)
    love.graphics.setLineWidth(1)
    speech(fx, 180, 320, { "Si el MIEDO se llena, te gana el culillo.", "¡Esquiva a los espantos!" }, acc)
  end

  -- botón Saltar
  local sx, sy, sw, sh = tutorialSkipRect()
  pxFrame(sx, sy, sw, sh, { 0.10, 0.12, 0.14, 0.85 }, { 0.6, 0.65, 0.7, 0.6 })
  love.graphics.setFont(game.fonts.small)
  love.graphics.setColor(0.9, 0.92, 0.94, 1)
  love.graphics.printf("Saltar ›", sx, sy + sh / 2 - 8, sw, "center")
  love.graphics.setColor(1, 1, 1, 1)
end

-- ====== FINAL DEL JUEGO (victoria tras los 6 jefes) ======
local VICTORY_NAMES = { "El Silbón", "La Llorona", "Cambiaformas", "Los Duendes", "Las Ánimas", "Las Brujas" }

local function victoryPanelRect()
  local width, height = screenDims()
  local pw, ph = 430, 364
  return width / 2 - pw / 2, height / 2 - ph / 2, pw, ph
end

-- Dos botones apilados al pie del panel (táctiles).
local function victoryButtonRect(i)
  local px, py, pw, ph = victoryPanelRect()
  local bw, bh, gap = 290, 44, 10
  local firstY = py + ph - 14 - (bh * 2 + gap)
  return px + pw / 2 - bw / 2, firstY + (i - 1) * (bh + gap), bw, bh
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
    pxFrame(px, py, pw, ph, { 0.07, 0.08, 0.11, 0.99 * a }, { 0.98, 0.82, 0.35, 0.65 * a })

    local cy = py + 18
    love.graphics.setFont(game.fonts.title)
    love.graphics.setColor(1.0, 0.86, 0.38, a)
    love.graphics.printf("¡DESPERTASTE!", px, cy, pw, "center")
    cy = cy + 36
    love.graphics.setFont(game.fonts.small)
    love.graphics.setColor(0.82, 0.86, 0.90, a)
    love.graphics.printf("Venciste a los 6 espantos de la pesadilla", px, cy, pw, "center")
    cy = cy + 24

    -- chips de los 6 jefes (2 filas de 3) con su color y un ✓
    local chipW, chipH, gap = 124, 30, 8
    local startX = px + (pw - (chipW * 3 + gap * 2)) / 2
    for i = 1, 6 do
      local col = (VENEZUELAN_BOSSES[i] and VENEZUELAN_BOSSES[i].color) or { 0.8, 0.8, 0.8 }
      local cx = startX + ((i - 1) % 3) * (chipW + gap)
      local cyy = cy + math.floor((i - 1) / 3) * (chipH + gap)
      pxFrame(cx, cyy, chipW, chipH, { col[1] * 0.32, col[2] * 0.32, col[3] * 0.32, a }, { col[1], col[2], col[3], 0.85 * a })
      love.graphics.setColor(0.55, 0.95, 0.55, a)
      love.graphics.setLineWidth(2)
      love.graphics.line(cx + 8, cyy + chipH / 2 + 1, cx + 12, cyy + chipH / 2 + 5)
      love.graphics.line(cx + 12, cyy + chipH / 2 + 5, cx + 18, cyy + chipH / 2 - 5)
      love.graphics.setLineWidth(1)
      love.graphics.setFont(game.fonts.small)
      love.graphics.setColor(0.96, 0.96, 0.93, a)
      love.graphics.printf(VICTORY_NAMES[i], cx + 23, cyy + chipH / 2 - 7, chipW - 27, "left")
    end
    cy = cy + 2 * (chipH + gap) + 6

    -- medalla + texto
    love.graphics.setFont(game.fonts.body)
    local label = "Vencedor de la pesadilla"
    local tw = game.fonts.body:getWidth(label)
    local gx = px + pw / 2 - (tw + 24) / 2
    love.graphics.setColor(0.98, 0.80, 0.28, a)
    pxDisc(gx + 8, cy + 9, 8, 2)
    love.graphics.setColor(1.0, 0.95, 0.60, a)
    pxDisc(gx + 6, cy + 7, 3, 2)
    love.graphics.setColor(0.98, 0.86, 0.42, a)
    love.graphics.print(label, gx + 24, cy)
    cy = cy + 26

    local secs = math.floor(game.elapsed or 0)
    love.graphics.setFont(game.fonts.small)
    love.graphics.setColor(0.72, 0.80, 0.82, a)
    love.graphics.printf(string.format("Oleada %d   ·   %02d:%02d   ·   %s", game.wave or 30,
      math.floor(secs / 60), secs % 60, curDiff().name), px, cy, pw, "center")
    cy = cy + 18
    love.graphics.setFont(game.fonts.body)
    love.graphics.setColor(0.98, 0.86, 0.35, a)
    love.graphics.printf("+" .. (game.lochasGanadas or 0) .. " lochas", px, cy, pw, "center")

    -- botones
    local labels = { "Seguir soñando", "Volver al menú" }
    local fills = { { 0.30, 0.17, 0.44 }, { 0.14, 0.20, 0.22 } }
    local borders = { { 0.82, 0.52, 0.98 }, { 0.5, 0.72, 0.6 } }
    for i = 1, 2 do
      local bx, by, bw, bh = victoryButtonRect(i)
      pxFrame(bx, by, bw, bh, { fills[i][1], fills[i][2], fills[i][3], a }, { borders[i][1], borders[i][2], borders[i][3], 0.78 * a })
      love.graphics.setFont(game.fonts.button)
      love.graphics.setColor(0.97, 0.97, 0.95, a)
      love.graphics.printf(labels[i], bx, by + bh / 2 - 10, bw, "center")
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

local function drawGameOver()
  local width, height = screenDims()
  local bData = game.lastBossData
  local bCol = (bData and bData.color) or { 0.95, 0.35, 0.38 }

  -- Desvanecido de entrada del aviso (tras ~1.2s de zoom + agacharse + temblar)
  local a = clamp((gameOverElapsed() - 1.2) / 0.6, 0, 1)
  a = 1 - (1 - a) * (1 - a)                 -- easeOut
  if a <= 0 then return end                 -- aún se ve solo la cinemática

  -- Oscurece la escena suavemente al entrar el aviso
  love.graphics.setColor(0, 0, 0, 0.58 * a)
  love.graphics.rectangle("fill", 0, 0, width, height)

  local rise = (1 - a) * 14                  -- el panel sube un poco al aparecer
  local panelW = 388
  local panelH = 250
  local panelX = width / 2 - panelW / 2
  local panelY = height / 2 - panelH / 2 + rise

  -- Panel con borde en el color del jefe
  pxFrame(panelX, panelY, panelW, panelH, { 0.05, 0.07, 0.09, 0.97 * a }, { bCol[1], bCol[2], bCol[3], 0.55 * a })

  local cursorY = panelY + 24

  -- Titulo
  love.graphics.setFont(game.fonts.title)
  love.graphics.setColor(0.98, 0.42, 0.42, a)
  love.graphics.printf("SE ACABÓ LA VAINA", panelX, cursorY, panelW, "center")
  cursorY = cursorY + 40

  -- Causa de la derrota
  love.graphics.setFont(game.fonts.body)
  love.graphics.setColor(0.82, 0.86, 0.86, a)
  if bData then
    love.graphics.printf("Te agarró " .. bData.name, panelX + 12, cursorY, panelW - 24, "center")
  else
    love.graphics.printf("Te ganó el culillo.", panelX, cursorY, panelW, "center")
  end
  cursorY = cursorY + 30

  -- Estadisticas de la partida
  local secs = math.floor(game.elapsed or 0)
  local tStr = string.format("%02d:%02d", math.floor(secs / 60), secs % 60)
  love.graphics.setFont(game.fonts.small)
  love.graphics.setColor(0.70, 0.80, 0.80, a)
  love.graphics.printf("Oleada " .. (game.wave or 1) .. "   ·   " .. tStr .. "   ·   " .. curDiff().name, panelX, cursorY, panelW, "center")
  cursorY = cursorY + 24

  -- Mejor marca / récord nuevo
  if game.newRecord then
    love.graphics.setColor(0.98, 0.82, 0.30, a)
    love.graphics.printf("¡Récord nuevo, qué arrecho!", panelX, cursorY, panelW, "center")
  elseif (Save.data.bestWave or 0) > 0 then
    love.graphics.setColor(0.62, 0.72, 0.72, a)
    love.graphics.printf("Tu mejor: Oleada " .. Save.data.bestWave, panelX, cursorY, panelW, "center")
  end
  cursorY = cursorY + 24

  -- Lochas ganadas en esta partida
  if (game.lochasGanadas or 0) > 0 then
    love.graphics.setFont(game.fonts.body)
    love.graphics.setColor(0.98, 0.86, 0.35, a)
    love.graphics.printf("+" .. game.lochasGanadas .. " lochas", panelX, cursorY, panelW, "center")
    cursorY = cursorY + 28
  end

  -- Boton de reinicio
  local btnW, btnH = 240, 46
  local btnX = width / 2 - btnW / 2
  pxFrame(btnX, cursorY, btnW, btnH, { 0.2, 0.43, 0.28, a }, { 0.48, 0.89, 0.60, 0.7 * a })
  love.graphics.setFont(game.fonts.button)
  love.graphics.setColor(0.96, 0.97, 0.95, a)
  love.graphics.printf("Otra vez, pues  [R]", btnX, cursorY + 14, btnW, "center")
end

local function upgradeCardRect(index)
  local width, height = screenDims()
  local cardW = math.min(224, math.floor((width - 70) / 3))
  local cardH = math.min(310, math.floor(height * 0.58))
  local gap = 16
  local totalW = 3 * cardW + 2 * gap
  local startX = math.floor((width - totalW) / 2)
  local x = startX + (index - 1) * (cardW + gap)
  local y = math.floor(height * 0.31)
  return x, y, cardW, cardH
end

local function rerollButtonRect()
  local width, height = screenDims()
  local rw, rh = 220, 30
  return math.floor(width / 2 - rw / 2), height - 76, rw, rh
end

local UPGRADE_COLORS = {
  ["HABILIDAD DE JEFE"] = { 1.00, 0.84, 0.25 },
  MUNICION = { 0.85, 0.72, 0.45 },
  OFENSIVA = { 0.95, 0.32, 0.30 },
  CADENCIA = { 0.30, 0.82, 0.95 },
  MOVILIDAD = { 0.40, 0.92, 0.55 },
  POTENCIA = { 1.00, 0.58, 0.18 },
  SUPERVIVENCIA = { 0.86, 0.46, 0.95 },
  ALCANCE = { 0.38, 0.72, 1.00 },
  TACTICA = { 0.98, 0.80, 0.28 },
}

local function drawUpgradeIcon(id, cx, cy, col)
  love.graphics.setColor(col[1], col[2], col[3])
  if id == "multi_stone" then
    -- 3 piedras en abanico
    love.graphics.circle("fill", cx - 11, cy + 2, 4.5)
    love.graphics.circle("fill", cx, cy - 8, 5)
    love.graphics.circle("fill", cx + 11, cy + 2, 4.5)
    love.graphics.setColor(1, 1, 1, 0.7)
    love.graphics.circle("fill", cx, cy - 9, 2)
  elseif id == "rapid_fire" then
    -- Flechas dobles hacia la derecha >>
    love.graphics.polygon("fill", cx - 12, cy - 10, cx - 12, cy + 10, cx - 2, cy)
    love.graphics.polygon("fill", cx, cy - 10, cx, cy + 10, cx + 10, cy)
  elseif id == "swift_boots" then
    -- Alas / flechas ascendentes
    love.graphics.polygon("fill", cx, cy - 12, cx - 12, cy - 1, cx - 7, cy + 1, cx, cy - 5, cx + 7, cy + 1, cx + 12, cy - 1)
    love.graphics.polygon("fill", cx, cy - 2, cx - 10, cy + 8, cx - 6, cy + 10, cx, cy + 4, cx + 6, cy + 10, cx + 10, cy + 8)
  elseif id == "heavy_rocks" then
    -- Roca volcánica poligonal grande con núcleo brillante
    love.graphics.polygon("fill", cx - 12, cy - 4, cx - 6, cy - 12, cx + 6, cy - 11, cx + 12, cy - 3, cx + 9, cy + 10, cx - 7, cy + 11)
    love.graphics.setColor(1, 0.9, 0.4, 0.9)
    love.graphics.circle("fill", cx, cy, 3.5)
  elseif id == "fear_calm" then
    -- Escudo protector de paz
    love.graphics.circle("fill", cx, cy - 2, 9)
    love.graphics.polygon("fill", cx - 9, cy - 2, cx + 9, cy - 2, cx, cy + 11)
    love.graphics.setColor(1, 1, 1, 0.85)
    love.graphics.circle("fill", cx, cy - 2, 3.5)
  elseif id == "stone_speed" then
    -- Proyectil con estela de viento
    love.graphics.circle("fill", cx + 7, cy - 4, 5.5)
    love.graphics.setLineWidth(2.2)
    love.graphics.line(cx - 12, cy + 6, cx + 2, cy - 2)
    love.graphics.line(cx - 8, cy + 10, cx - 1, cy + 4)
  elseif id == "ricochet" then
    -- Rebote en zigzag
    love.graphics.setLineWidth(2.5)
    love.graphics.line(cx - 11, cy + 8, cx - 1, cy - 9, cx + 11, cy + 5)
    love.graphics.circle("fill", cx - 11, cy + 8, 3.5)
    love.graphics.circle("fill", cx - 1, cy - 9, 4)
    love.graphics.circle("fill", cx + 11, cy + 5, 3.5)
  elseif id == "vital_relief" then
    -- Estrella de coraje heroico
    love.graphics.polygon("fill", cx, cy - 12, cx + 3, cy - 3, cx + 12, cy, cx + 3, cy + 3, cx, cy + 12, cx - 3, cy + 3, cx - 12, cy, cx - 3, cy - 3)
    love.graphics.setColor(1, 1, 1, 0.9)
    love.graphics.circle("fill", cx, cy, 3)
  elseif id == "morral_ampliado" then
    -- Morral de municiones
    love.graphics.setColor(col[1], col[2], col[3])
    love.graphics.polygon("fill", cx - 9, cy - 3, cx + 9, cy - 3, cx + 11, cy + 10, cx - 11, cy + 10)
    love.graphics.setColor(col[1] * 1.3, col[2] * 1.3, col[3] * 1.3)
    love.graphics.rectangle("fill", cx - 6, cy - 9, 12, 5, 2, 2)
    love.graphics.setColor(0.3, 0.24, 0.14)
    love.graphics.line(cx - 7, cy - 3, cx + 7, cy - 3)
    love.graphics.setColor(0.95, 0.88, 0.68)
    love.graphics.circle("fill", cx - 3, cy + 3, 2)
    love.graphics.circle("fill", cx + 3, cy + 4, 2)
    love.graphics.circle("fill", cx, cy + 7, 1.6)
  elseif id == "recarga_veloz" then
    -- Flecha de recarga circular
    love.graphics.setColor(col[1], col[2], col[3])
    love.graphics.setLineWidth(2.6)
    love.graphics.arc("line", "open", cx, cy, 9, -2.2, 2.0)
    love.graphics.setLineWidth(1)
    love.graphics.polygon("fill", cx + 10, cy - 7, cx + 11, cy + 1, cx + 3, cy - 3)
  elseif id == "roca_afilada" then
    -- Esquirla afilada
    love.graphics.setColor(col[1], col[2], col[3])
    love.graphics.polygon("fill", cx, cy - 12, cx + 8, cy + 2, cx + 3, cy + 11, cx - 5, cy + 9, cx - 8, cy - 1)
    love.graphics.setColor(1, 1, 1, 0.4)
    love.graphics.line(cx, cy - 12, cx - 2, cy + 3)
    love.graphics.line(cx, cy - 12, cx + 5, cy + 4)
  elseif id == "sprint_emergencia" then
    -- Rayo de impulso
    love.graphics.setColor(col[1], col[2], col[3])
    love.graphics.polygon("fill", cx + 2, cy - 12, cx - 7, cy + 2, cx - 1, cy + 2, cx - 3, cy + 12, cx + 8, cy - 3, cx + 1, cy - 3)
  elseif id == "oracion_abuela" then
    -- Cruz con halo
    love.graphics.setColor(col[1], col[2], col[3], 0.3)
    love.graphics.circle("fill", cx, cy - 1, 11)
    love.graphics.setColor(col[1], col[2], col[3])
    love.graphics.rectangle("fill", cx - 2, cy - 11, 4, 20, 1, 1)
    love.graphics.rectangle("fill", cx - 7, cy - 5, 14, 4, 1, 1)
    love.graphics.setColor(1, 1, 1, 0.8)
    love.graphics.circle("fill", cx, cy - 3, 1.6)
  elseif id == "candil_luciernagas" then
    -- Candil con luciérnagas
    love.graphics.setColor(col[1], col[2], col[3], 0.28)
    love.graphics.circle("fill", cx, cy, 13)
    love.graphics.setColor(0.5, 0.42, 0.22)
    love.graphics.arc("line", "open", cx, cy - 10, 4, math.pi, 2 * math.pi)
    love.graphics.setColor(col[1] * 0.6, col[2] * 0.6, col[3] * 0.6)
    love.graphics.rectangle("fill", cx - 6, cy - 8, 12, 17, 2, 2)
    love.graphics.setColor(1.0, 0.95, 0.65)
    love.graphics.circle("fill", cx, cy + 1, 4)
    love.graphics.setColor(1, 1, 0.8, 0.9)
    love.graphics.circle("fill", cx - 9, cy - 5, 1.2)
    love.graphics.circle("fill", cx + 10, cy + 3, 1.2)
  elseif id == "azabache_protector" then
    -- Amuleto de ojo (azabache)
    love.graphics.setColor(col[1], col[2], col[3])
    love.graphics.ellipse("fill", cx, cy, 12, 8)
    love.graphics.setColor(0.95, 0.97, 1.0)
    love.graphics.ellipse("fill", cx, cy, 8, 5.5)
    love.graphics.setColor(0.20, 0.45, 0.90)
    love.graphics.circle("fill", cx, cy, 3.6)
    love.graphics.setColor(0.02, 0.03, 0.05)
    love.graphics.circle("fill", cx, cy, 1.7)
  elseif id == "rastreador_piedras" then
    -- Radar rastreador
    love.graphics.setColor(col[1], col[2], col[3])
    love.graphics.setLineWidth(2)
    for _, r in ipairs({ 5, 9, 13 }) do love.graphics.arc("line", "open", cx, cy + 5, r, math.pi, 2 * math.pi) end
    love.graphics.setLineWidth(1)
    love.graphics.circle("fill", cx, cy + 5, 2)
    love.graphics.setColor(1, 1, 1, 0.9)
    love.graphics.circle("fill", cx + 5, cy - 3, 1.7)
  elseif id == "boss_silbon" then
    -- Espiral de silbido ancestral
    love.graphics.setLineWidth(2.4)
    local pts = {}
    for a = 0.0, 6.2, 0.25 do
      local r = 1.5 + a * 1.55
      pts[#pts + 1] = cx + math.cos(a) * r
      pts[#pts + 1] = cy + math.sin(a) * r
    end
    love.graphics.line(pts)
    love.graphics.setLineWidth(1)
    love.graphics.setColor(1, 1, 0.85)
    love.graphics.circle("fill", cx, cy, 2)
  elseif id == "boss_llorona" then
    -- Lágrimas de agua con ondas
    for _, dx in ipairs({ -7, 0, 7 }) do
      love.graphics.setColor(col[1], col[2], col[3])
      love.graphics.polygon("fill", cx + dx, cy - 9, cx + dx - 3.2, cy + 1, cx + dx + 3.2, cy + 1)
      love.graphics.circle("fill", cx + dx, cy + 1, 3.2)
      love.graphics.setColor(1, 1, 1, 0.75)
      love.graphics.circle("fill", cx + dx - 1, cy, 1.1)
    end
  elseif id == "boss_cabron" then
    -- Tres zarpazos carmesí
    love.graphics.setLineWidth(3)
    for _, o in ipairs({ -8, 0, 8 }) do
      love.graphics.setColor(col[1], col[2], col[3])
      love.graphics.line(cx + o - 5, cy - 12, cx + o + 3, cy + 12)
      love.graphics.setColor(1, 0.9, 0.85, 0.5)
      love.graphics.line(cx + o - 3, cy - 10, cx + o + 4, cy + 9)
    end
    love.graphics.setLineWidth(1)
  elseif id == "boss_duendes" then
    -- Pepita/moneda de oro con destello
    love.graphics.setColor(0.70, 0.52, 0.12)
    love.graphics.circle("fill", cx, cy, 11)
    love.graphics.setColor(col[1], col[2], col[3])
    love.graphics.circle("fill", cx, cy, 9)
    love.graphics.setColor(1.0, 0.95, 0.60)
    love.graphics.circle("fill", cx - 2, cy - 2, 4)
    love.graphics.setColor(1, 1, 1, 0.9)
    love.graphics.polygon("fill", cx + 5, cy - 9, cx + 6.5, cy - 6, cx + 9, cy - 5, cx + 6.5, cy - 4, cx + 5, cy - 1, cx + 3.5, cy - 4, cx + 1, cy - 5, cx + 3.5, cy - 6)
  elseif id == "boss_animas" then
    -- Cirio bendito con llama
    love.graphics.setColor(0.92, 0.90, 0.82)
    love.graphics.rectangle("fill", cx - 3, cy - 4, 6, 15, 1, 1)
    love.graphics.setColor(0.75, 0.73, 0.65)
    love.graphics.rectangle("fill", cx + 1, cy - 4, 2, 15)
    love.graphics.setColor(1.0, 0.55, 0.15, 0.4)
    love.graphics.circle("fill", cx, cy - 8, 7)
    love.graphics.setColor(1.0, 0.80, 0.25)
    love.graphics.polygon("fill", cx - 3, cy - 5, cx + 3, cy - 5, cx, cy - 15)
    love.graphics.setColor(1.0, 1.0, 0.85)
    love.graphics.polygon("fill", cx - 1.3, cy - 6, cx + 1.3, cy - 6, cx, cy - 11)
  elseif id == "boss_brujas" then
    -- Estrellas mágicas teledirigidas con estela
    local function star(sx, sy, r, cc)
      love.graphics.setColor(cc[1], cc[2], cc[3])
      love.graphics.polygon("fill", sx, sy - r, sx + r * 0.3, sy - r * 0.3, sx + r, sy, sx + r * 0.3, sy + r * 0.3,
        sx, sy + r, sx - r * 0.3, sy + r * 0.3, sx - r, sy, sx - r * 0.3, sy - r * 0.3)
    end
    love.graphics.setColor(col[1], col[2], col[3], 0.5)
    love.graphics.setLineWidth(2)
    love.graphics.line(cx - 12, cy + 9, cx - 3, cy - 2)
    love.graphics.line(cx + 2, cy + 11, cx + 8, cy + 3)
    love.graphics.setLineWidth(1)
    star(cx - 2, cy - 4, 7, col)
    star(cx + 8, cy + 4, 5, { 1.0, 0.85, 1.0 })
  else
    love.graphics.circle("fill", cx, cy, 9)
  end
end

-- Pixela cualquier icono de mejora: lo dibuja en un canvas de baja resolución y lo
-- reescala con nearest (bloques de ICON_PF px), para no editar los ~30 iconos a mano.
local ICON_PF = 2
local function drawUpgradeIconPx(id, cx, cy, col)
  if not game.iconCv then
    game.iconCv = love.graphics.newCanvas(48, 48, { dpiscale = 1 })
    game.iconCv:setFilter("nearest", "nearest")
  end
  local cv = game.iconCv
  local prev = love.graphics.getCanvas()
  local pr, pg, pb, pa = love.graphics.getColor()
  love.graphics.setCanvas(cv)
  love.graphics.clear(0, 0, 0, 0)
  love.graphics.push()
  love.graphics.origin()
  love.graphics.translate(24, 24)
  love.graphics.scale(1 / ICON_PF, 1 / ICON_PF)
  drawUpgradeIcon(id, 0, 0, col)
  love.graphics.pop()
  love.graphics.setCanvas(prev)
  love.graphics.setColor(1, 1, 1, pa)
  love.graphics.draw(cv, cx, cy, 0, ICON_PF, ICON_PF, 24, 24)
  love.graphics.setColor(pr, pg, pb, pa)
end

local function drawUpgradeMenu()
  local width, height = screenDims()
  local mx, my = love.mouse.getPosition()

  -- 1. Capa de velo semitransparente sobre la batalla congelada
  love.graphics.setColor(0.01, 0.03, 0.04, 0.82)
  love.graphics.rectangle("fill", 0, 0, width, height)

  -- 2. Encabezado principal
  local wasBoss = ((game.wave or 1) % 5 == 0)
  local headerY = math.floor(height * 0.11)

  -- Decoración diamante / insignia
  local badgeCol = wasBoss and { 1.0, 0.35, 0.40 } or { 0.48, 0.95, 0.65 }
  love.graphics.setColor(badgeCol[1], badgeCol[2], badgeCol[3], 0.8)
  love.graphics.polygon("fill", width / 2 - 20, headerY - 18, width / 2, headerY - 32, width / 2 + 20, headerY - 18, width / 2, headerY - 8)
  love.graphics.circle("fill", width / 2, headerY - 20, 3.5)

  love.graphics.setFont(game.fonts.hero or game.fonts.title)
  if wasBoss then
    love.graphics.setColor(0.02, 0.04, 0.06, 0.9)
    love.graphics.printf("¡ACABASTE CON EL DURO!", 0, headerY + 2, width, "center")
    love.graphics.setColor(1.0, 0.40, 0.45)
    love.graphics.printf("¡ACABASTE CON EL DURO!", 0, headerY, width, "center")
  else
    love.graphics.setColor(0.02, 0.04, 0.06, 0.9)
    love.graphics.printf("¡OLEADA " .. (game.wave or 1) .. " RESUELTA!", 0, headerY + 2, width, "center")
    love.graphics.setColor(0.48, 0.95, 0.65)
    love.graphics.printf("¡OLEADA " .. (game.wave or 1) .. " RESUELTA!", 0, headerY, width, "center")
  end

  -- Subtítulo con instrucciones
  love.graphics.setFont(game.fonts.body or game.fonts.hud)
  love.graphics.setColor(0.85, 0.94, 0.92)
  local subText = wasBoss and "Has triunfado sobre el horror. Elige una bendición para continuar:"
                          or "Elige una bendición para fortalecerte y avanzar a la siguiente oleada:"
  love.graphics.printf(subText, 0, headerY + 44, width, "center")

  -- 3. Las 3 Tarjetas de Habilidad
  local T = love.timer.getTime()
  local gold = { 1.0, 0.84, 0.30 }
  local options = game.upgradeOptions or {}
  for i = 1, 3 do
    local opt = options[i]
    if opt then
      local cx, cy, cw, ch = upgradeCardRect(i)
      local isHover = isInsideRect(mx, my, cx, cy, cw, ch)
      local isBossCard = opt.isBossSkill
      local catColor = isBossCard and (opt.color or gold) or (UPGRADE_COLORS[opt.category] or { 0.48, 0.95, 0.65 })

      -- Elevación al pasar el ratón
      local oy = cy - (isHover and 5 or 0)
      local badgeFont = game.fonts.badge or game.fonts.small

      -- Halo resplandeciente (siempre en jefe, en hover para el resto)
      if isBossCard or isHover then
        local gp = 0.55 + 0.45 * math.sin(T * 3)
        love.graphics.setBlendMode("add")
        love.graphics.setColor(catColor[1], catColor[2], catColor[3], (isBossCard and 0.13 or 0.07) * gp)
        love.graphics.rectangle("fill", cx - 12, oy - 12, cw + 24, ch + 24)
        love.graphics.setBlendMode("alpha")
      end

      -- Sombra
      love.graphics.setColor(0.0, 0.0, 0.0, 0.55)
      love.graphics.rectangle("fill", math.floor(cx), math.floor(oy + 8), math.floor(cw), math.floor(ch))

      -- Fondo
      if isBossCard then
        love.graphics.setColor(0.14, 0.11, 0.045, 0.97)
      elseif isHover then
        love.graphics.setColor(0.06, 0.14, 0.12, 0.97)
      else
        love.graphics.setColor(0.04, 0.08, 0.08, 0.93)
      end
      love.graphics.rectangle("fill", math.floor(cx), math.floor(oy), math.floor(cw), math.floor(ch))

      -- Borde (doble y ornamentado en las de jefe)
      love.graphics.setLineWidth(isBossCard and 3 or (isHover and 2 or 1))
      love.graphics.setColor(catColor[1], catColor[2], catColor[3], isBossCard and 0.95 or (isHover and 0.95 or 0.40))
      love.graphics.rectangle("line", math.floor(cx), math.floor(oy), math.floor(cw), math.floor(ch))
      if isBossCard then
        love.graphics.setLineWidth(1)
        love.graphics.setColor(gold[1], gold[2], gold[3], 0.55)
        love.graphics.rectangle("line", cx + 4, oy + 4, cw - 8, ch - 8)
        for _, cnr in ipairs({ { cx + 11, oy + 11 }, { cx + cw - 11, oy + 11 }, { cx + 11, oy + ch - 11 }, { cx + cw - 11, oy + ch - 11 } }) do
          local dxp, dyp = cnr[1], cnr[2]
          love.graphics.setColor(gold[1], gold[2], gold[3], 0.9)
          love.graphics.polygon("fill", dxp, dyp - 4, dxp + 4, dyp, dxp, dyp + 4, dxp - 4, dyp)
        end
      else
        -- Cabecera tintada con el color de la categoría
        love.graphics.setColor(catColor[1], catColor[2], catColor[3], isHover and 0.16 or 0.09)
        love.graphics.rectangle("fill", cx + 3, oy + 3, cw - 6, 40)
        love.graphics.setColor(catColor[1], catColor[2], catColor[3], 0.30)
        love.graphics.line(cx + 10, oy + 42, cx + cw - 10, oy + 42)
        -- Marcas de esquina en L
        love.graphics.setColor(catColor[1], catColor[2], catColor[3], isHover and 0.85 or 0.45)
        local cl = 9
        for _, c in ipairs({ { cx + 8, oy + 8, 1, 1 }, { cx + cw - 8, oy + 8, -1, 1 }, { cx + 8, oy + ch - 8, 1, -1 }, { cx + cw - 8, oy + ch - 8, -1, -1 } }) do
          love.graphics.line(c[1], c[2], c[1] + cl * c[3], c[2])
          love.graphics.line(c[1], c[2], c[1], c[2] + cl * c[4])
        end
      end
      love.graphics.setLineWidth(1)

      -- Badge de categoría (ajustado al texto, sin partirse)
      love.graphics.setFont(badgeFont)
      local bW = math.min(cw - 10, badgeFont:getWidth(opt.category) + 24)
      local bH = 20
      local bX, bY = math.floor(cx + cw / 2 - bW / 2), oy + 14
      love.graphics.setColor(catColor[1], catColor[2], catColor[3], 0.20)
      love.graphics.rectangle("fill", bX, bY, bW, bH)
      love.graphics.setColor(catColor[1], catColor[2], catColor[3], 0.90)
      love.graphics.rectangle("line", bX, bY, bW, bH)
      love.graphics.setColor(catColor[1], catColor[2], catColor[3], 1.0)
      love.graphics.printf(opt.category, bX, bY + 4, bW, "center")

      -- Emblema circular con icono vectorial
      local emblemX, emblemY = math.floor(cx + cw / 2), oy + 74
      if isBossCard then
        -- chispas orbitando (sensación legendaria)
        for s = 0, 7 do
          local a = T * 1.3 + s * math.pi / 4
          local tw = 0.4 + 0.6 * (0.5 + 0.5 * math.sin(T * 3 + s))
          love.graphics.setColor(gold[1], gold[2], gold[3], tw)
          love.graphics.circle("fill", emblemX + math.cos(a) * 33, emblemY + math.sin(a) * 33, 1.6)
        end
      end
      love.graphics.setColor(catColor[1], catColor[2], catColor[3], isHover and 0.28 or 0.14)
      pxDisc(emblemX, emblemY, 26, 3)
      love.graphics.setColor(catColor[1], catColor[2], catColor[3], isHover and 0.90 or 0.50)
      pxRing(emblemX, emblemY, 26, 3, isBossCard and 4 or 3)
      if not isBossCard then
        -- Marcas alrededor del emblema
        love.graphics.setColor(catColor[1], catColor[2], catColor[3], isHover and 0.80 or 0.45)
        for a = 0, 3 do
          local an = a * math.pi / 2 + math.pi / 4
          love.graphics.line(emblemX + math.cos(an) * 28, emblemY + math.sin(an) * 28, emblemX + math.cos(an) * 32, emblemY + math.sin(an) * 32)
        end
      end

      drawUpgradeIconPx(opt.id, emblemX, emblemY, catColor)

      -- Nombre de la habilidad
      love.graphics.setFont(game.fonts.button)
      love.graphics.setColor(0.03, 0.05, 0.04, 0.8)
      love.graphics.printf(opt.name, cx + 9, oy + 113, cw - 16, "center")
      love.graphics.setColor(isBossCard and gold or { 0.96, 0.98, 0.96 })
      love.graphics.printf(opt.name, cx + 8, oy + 112, cw - 16, "center")

      -- Línea divisoria
      love.graphics.setColor(catColor[1], catColor[2], catColor[3], 0.35)
      love.graphics.line(cx + 20, oy + 144, cx + cw - 20, oy + 144)

      -- Descripción
      love.graphics.setFont(game.fonts.small)
      love.graphics.setColor(0.84, 0.91, 0.88)
      love.graphics.printf(opt.desc, cx + 14, oy + 154, cw - 28, "center")

      -- Botón de selección inferior
      local btnW, btnH = cw - 32, 34
      local btnX, btnY = math.floor(cx + 16), math.floor(oy + ch - 46)
      if isHover then
        love.graphics.setColor(catColor[1], catColor[2], catColor[3], 0.95)
        love.graphics.rectangle("fill", btnX, btnY, btnW, btnH)
        love.graphics.setColor(0.04, 0.08, 0.06)
        love.graphics.printf("AGARRA  [" .. i .. "]", btnX, btnY + 7, btnW, "center")
      else
        love.graphics.setColor(0.12, 0.26, 0.18, 0.9)
        love.graphics.rectangle("fill", btnX, btnY, btnW, btnH)
        love.graphics.setColor(catColor[1], catColor[2], catColor[3], 0.55)
        love.graphics.rectangle("line", btnX, btnY, btnW, btnH)
        love.graphics.setColor(0.90, 0.96, 0.92)
        love.graphics.printf("AGARRA  [" .. i .. "]", btnX, btnY + 7, btnW, "center")
      end
    end
  end

  -- Botón Rerollar (perk Buena estrella), solo si quedan rerolls
  if (game.rerollsLeft or 0) > 0 then
    local rx, ry, rw, rh = rerollButtonRect()
    local rhov = (not game.realMobile) and isInsideRect(mx, my, rx, ry, rw, rh)
    pxFrame(rx, ry, rw, rh, { 0.10, 0.18, 0.28, 0.92 }, { 0.45, 0.80, 0.95, rhov and 0.95 or 0.6 })
    love.graphics.setFont(game.fonts.small)
    love.graphics.setColor(0.85, 0.95, 1.0)
    love.graphics.printf("Rerollar (" .. game.rerollsLeft .. ")  [R]", rx, ry + rh / 2 - 8, rw, "center")
  end

  -- Pie de página con atajos
  love.graphics.setFont(game.fonts.small)
  love.graphics.setColor(0.65, 0.78, 0.74, 0.85)
  love.graphics.printf("Pícale al [1], [2] o [3], o dale clic a la vaina que quieras", 0, height - 36, width, "center")
end

function love.load()
  love.graphics.setDefaultFilter("nearest", "nearest")
  love.math.setRandomSeed(os.time())
  local osname = love.system and love.system.getOS() or "Unknown"
  game.realMobile = (osname == "Android" or osname == "iOS")  -- plataforma real
  game.isMobile = game.realMobile                             -- vista actual (F2 la alterna en PC)
  if game.realMobile then love.window.setFullscreen(true, "desktop") end  -- pantalla completa inmersiva: oculta las barras de Android
  updateScale()
  game.fonts = {
    hero = love.graphics.newFont(34),
    title = love.graphics.newFont(26),
    body = love.graphics.newFont(16),
    button = love.graphics.newFont(17),
    hud = love.graphics.newFont(15),
    small = love.graphics.newFont(13),
    badge = love.graphics.newFont(11),
  }
  -- Filtro suave en las fuentes para que escalen nítidas (los sprites siguen en nearest)
  for _, f in pairs(game.fonts) do f:setFilter("linear", "linear") end

  -- Audio procedural (efectos + música ambiental en bucle)
  Audio.init()

  -- Progreso guardado: ajustes, dificultad y mejor récord
  Save.load()
  if Save.data.musicVol then Audio.setMusicVol(Save.data.musicVol) end
  if Save.data.sfxVol then Audio.setSfxVol(Save.data.sfxVol) end
  Audio.setMuted(Save.data.muted)
  game.difficulty = Save.data.difficulty or "majomeno"

  Audio.setScene("menu")

  -- Sprites pixel-art del jugador: idle + caminar (6) + lanzar (4)
  game.playerSprites = nil
  do
    local okAll = true
    local function L(path)
      local ok, im = pcall(love.graphics.newImage, path)
      if ok and im then return im end
      okAll = false
      return nil
    end
    local sp = { walk = {}, throw = {} }
    sp.front = L("assets/player/boy_front.png")
    for i = 1, 6 do sp.walk[i] = L("assets/player/boy_walk" .. i .. ".png") end
    for i = 1, 4 do sp.throw[i] = L("assets/player/boy_throw" .. i .. ".png") end
    if okAll then game.playerSprites = sp end
  end

  -- Sprite de la bestia del Cambiaformas (forma en la que se transforma el jugador)
  do
    local okb, beastImg = pcall(love.graphics.newImage, "assets/player/beast_cabrio.png")
    if okb and beastImg then beastImg:setFilter("nearest", "nearest"); game.beastSprite = beastImg end
  end
  -- Sprite pixel-art del niño sentado (portada)
  do
    local oks, sitImg = pcall(love.graphics.newImage, "assets/player/boy_sitting.png")
    if oks and sitImg then sitImg:setFilter("nearest", "nearest"); game.sittingSprite = sitImg end
    local okc, scImg = pcall(love.graphics.newImage, "assets/player/boy_scared.png")
    if okc and scImg then scImg:setFilter("nearest", "nearest"); game.scaredSprite = scImg end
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

  -- Sprites pixel-art de las estirpes de monstruos (4 variantes x 4 cuadros)
  game.enemySprites = nil
  do
    local okAll, sets = true, {}
    for v = 1, 4 do
      local frames = {}
      for f = 1, 4 do
        local ok, im = pcall(love.graphics.newImage, "assets/enemies/enemy" .. v .. "_" .. f .. ".png")
        if ok and im then frames[f] = im else okAll = false end
      end
      sets[v] = frames
    end
    if okAll then game.enemySprites = sets end
  end

  -- Sprites pixel-art animados de los monstruos tenebrosos (12 caminar + 6 ataque)
  game.creepySprites = {}
  game.creepyAtk = {}
  do
    local function loadSet(shape, suf, count)
      local frames, okAll = {}, true
      for f = 1, count do
        local ok, im = pcall(love.graphics.newImage,
          "assets/enemies/creepy/" .. shape .. suf .. "_" .. f .. ".png")
        if ok and im then im:setFilter("nearest", "nearest"); frames[f] = im else okAll = false; break end
      end
      return okAll and frames or nil
    end
    for _, shape in ipairs({ "larva", "spider", "wraith", "eye", "maw", "golem" }) do
      local walk = loadSet(shape, "", 12)
      if walk then game.creepySprites[shape] = walk end
      local atk = loadSet(shape, "_atk", 6)
      if atk then game.creepyAtk[shape] = atk end
    end
  end

  game.bossAssets = {}
  local bossNames = { "el_silbon", "la_llorona", "el_cabron", "duendes", "las_animas", "brujas" }
  for _, name in ipairs(bossNames) do
    local cardPath = "assets/bosses/" .. name .. ".png"
    local facePath = "assets/bosses/" .. name .. "_face.png"
    local ok1, img1 = pcall(love.graphics.newImage, cardPath)
    if ok1 and img1 then
      img1:setFilter("linear", "linear") -- se escala a tamanos no enteros en la UI
      game.bossAssets[name] = img1
    end
    local ok2, img2 = pcall(love.graphics.newImage, facePath)
    if ok2 and img2 then
      img2:setFilter("linear", "linear")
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
    local walk = loadBossSet(name, "_")
    if #walk >= 2 then
      game.bossSprites[name] = { walk = walk, attack = loadBossSet(name, "_atk_") }
    end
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
  game.state = "difficulty"
  game.uiCooldown = 0.15
end

-- Abre La pulpería (tienda de perks permanentes).
local function openPulperia()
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
  Audio.playSfx("uiClick")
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

function love.update(dt)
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
  end

  -- Reacciones de audio centralizadas (daño, miedo alto, game over)
  local f = game.fear or 0
  local pf = game._audioFear or 0
  if f > pf + 0.5 then
    Audio.playSfx("playerHurt", math.min(0.85, 0.45 + (f - pf) * 0.02))
    if f >= 88 then Audio.playSfx("fearPulse", 0.55) end
  end
  game._audioFear = f
  if game.state == "gameover" then
    if not game._overPlayed then
      game._overPlayed = true
      game.gameOverAt = love.timer.getTime()   -- inicia la cinemática de derrota
      game.newRecord = Save.recordRun(game.wave or 1, game.elapsed or 0)
      game.lochasGanadas = earnLochas()
      Audio.playSfx("gameOver", 0.9)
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
    if game.state ~= "gameover" and game.state ~= "victory" then drawHud() end   -- HUD oculto en las cinemáticas
    if game.state == "playing" then
      local pbx, pby, pbw, pbh = pauseBtnRect()
      pxFrame(pbx, pby, pbw, pbh, { 0.06, 0.10, 0.09, 0.9 }, { 0.45, 0.80, 0.55, 0.75 })
      love.graphics.setColor(0.85, 0.95, 0.90)
      love.graphics.rectangle("fill", math.floor(pbx + pbw / 2 - 7), math.floor(pby + pbh / 2 - 8), 4, 16)
      love.graphics.rectangle("fill", math.floor(pbx + pbw / 2 + 3), math.floor(pby + pbh / 2 - 8), 4, 16)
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
      if i == 1 then triggerWaveUpgrade()                            -- Seguir soñando (Pesadilla sin fin)
      else game.state = "menu"; game.uiCooldown = 0.2; Audio.setScene("menu") end
      return
    end
  end
end

function love.keypressed(key)
  if game.state == "intro" then introSkip(); return end
  if key == "f2" then                        -- vista previa de la interfaz móvil en PC
    game.isMobile = not game.isMobile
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
    if key == "1" or key == "kp1" then pickDifficulty(1)
    elseif key == "2" or key == "kp2" then pickDifficulty(2)
    elseif key == "3" or key == "kp3" then pickDifficulty(3)
    elseif key == "return" or key == "space" then
      -- Enter confirma la dificultad ya marcada
      for i, dd in ipairs(DIFFICULTIES) do if dd.key == game.difficulty then pickDifficulty(i); break end end
    end
  elseif game.state == "gameover" and (key == "r" or key == "return") then
    if gameOverElapsed() > 1.35 then resetGame() end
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
    elseif game.state == "difficulty" then game.state = "menu"
    elseif game.state == "pulperia" then game.state = "menu"
    elseif game.state == "bestiary" then game.state = "menu"
    elseif game.state == "settings" then persistSettings(); game.state = game.settingsReturn or "menu"
    else love.event.quit() end
  end
end

function love.mousepressed(x, y, button)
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
    local btnX, btnY, btnW, btnH = menuPlayButtonRect()
    if isInsideRect(x, y, btnX, btnY, btnW, btnH) then
      openDifficulty()
    end
    return
  elseif game.state == "difficulty" and button == 1 then
    local qx, qy, qw, qh = difficultyBackRect()
    if isInsideRect(x, y, qx, qy, qw, qh) then game.state = "menu"; game.uiCooldown = 0.2; return end
    if (game.uiCooldown or 0) > 0 then return end
    for i = 1, #DIFFICULTIES do
      local bx, by, bw, bh = difficultyButtonRect(i)
      if isInsideRect(x, y, bx, by, bw, bh) then pickDifficulty(i); return end
    end
    return
  elseif game.state == "pulperia" and button == 1 then
    local qx, qy, qw, qh = pulperiaBackRect()
    if isInsideRect(x, y, qx, qy, qw, qh) then game.state = "menu"; game.uiCooldown = 0.2; return end
    if (game.uiCooldown or 0) > 0 then return end
    for i = 1, #PULPERIA do
      local bx, by, bw, bh = pulperiaBuyRect(i)
      if isInsideRect(x, y, bx, by, bw, bh) then
        if pulperiaBuy(PULPERIA[i]) then Audio.playSfx("upgrade") end
        return
      end
    end
    return
  elseif game.state == "bestiary" and button == 1 then
    local qx, qy, qw, qh = bestiaryBackRect()
    if isInsideRect(x, y, qx, qy, qw, qh) then game.state = "menu"; game.uiCooldown = 0.2 end
    return
  elseif (game.state == "paused" or game.state == "settings" or game.state == "abilities") and button == 1 then
    handleOverlayPress(x, y)
    return
  elseif game.state == "gameover" and button == 1 then
    if gameOverElapsed() > 1.35 then resetGame() end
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

function love.mousemoved(x, y)
  if game.realMobile then return end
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
    local btnX, btnY, btnW, btnH = menuPlayButtonRect()
    if isInsideRect(screenX, screenY, btnX, btnY, btnW, btnH) then
      openDifficulty()
    end
    return
  elseif game.state == "difficulty" then
    local qx, qy, qw, qh = difficultyBackRect()
    if isInsideRect(screenX, screenY, qx, qy, qw, qh) then game.state = "menu"; game.uiCooldown = 0.2; return end
    if (game.uiCooldown or 0) > 0 then return end
    for i = 1, #DIFFICULTIES do
      local bx, by, bw, bh = difficultyButtonRect(i)
      if isInsideRect(screenX, screenY, bx, by, bw, bh) then pickDifficulty(i); return end
    end
    return
  elseif game.state == "pulperia" then
    local qx, qy, qw, qh = pulperiaBackRect()
    if isInsideRect(screenX, screenY, qx, qy, qw, qh) then game.state = "menu"; game.uiCooldown = 0.2; return end
    if (game.uiCooldown or 0) > 0 then return end
    for i = 1, #PULPERIA do
      local bx, by, bw, bh = pulperiaBuyRect(i)
      if isInsideRect(screenX, screenY, bx, by, bw, bh) then
        if pulperiaBuy(PULPERIA[i]) then Audio.playSfx("upgrade") end
        return
      end
    end
    return
  elseif game.state == "bestiary" then
    local qx, qy, qw, qh = bestiaryBackRect()
    if isInsideRect(screenX, screenY, qx, qy, qw, qh) then game.state = "menu"; game.uiCooldown = 0.2 end
    return
  elseif game.state == "paused" or game.state == "settings" or game.state == "abilities" then
    handleOverlayPress(screenX, screenY)
    return
  elseif game.state == "gameover" then
    if gameOverElapsed() > 1.35 then resetGame() end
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