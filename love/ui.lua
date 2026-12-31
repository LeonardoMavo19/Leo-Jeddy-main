-- Piezas de interfaz en pixel art: 1 px del dibujo = 2 unidades de pantalla.
local UI = { img = {}, baked = {}, count = 0 }
local lg = love.graphics

-- Márgenes fijos de cada marco (izq, arriba, der, abajo); lo de adentro se repite
local INSETS = {
  panel = { 16, 16, 16, 16 }, hud = { 8, 8, 8, 8 }, boton = { 7, 6, 7, 7 }, carta = { 14, 26, 14, 16 },
  carta_sel = { 16, 28, 16, 18 }, cinta = { 9, 4, 9, 4 }, riel = { 4, 3, 4, 3 },
}
local GLYPHS = " ABCDEFGHIJKLMNÑOPQRSTUVWXYZÁÉÍÓÚÜ0123456789¡!¿?.,:'-+%/()"

function UI.load()
  for _, dir in ipairs({ "assets/ui/", "assets/mundo/", "assets/ataques/" }) do
    for _, f in ipairs(love.filesystem.getDirectoryItems(dir)) do
      local name = f:match("^(.+)%.png$")
      if name and name ~= "letras" then
        local im = lg.newImage(dir .. f)
        im:setFilter("nearest", "nearest")
        UI.img[name] = im
      end
    end
  end
  UI.font = lg.newImageFont("assets/ui/letras.png", GLYPHS)
  UI.font:setFilter("nearest", "nearest")
end

-- Pinta fn() una vez en una imagen de w x h. Image y no Canvas: Android los vacía al volver de segundo plano.
local function bake(w, h, fn)
  local cv = lg.newCanvas(w, h, { dpiscale = 1 })
  lg.push("all")
  lg.reset()
  lg.setCanvas(cv)
  fn()
  lg.pop()
  local im = lg.newImage(cv:newImageData())
  im:setFilter("nearest", "nearest")
  cv:release()
  return im
end

local function nineSlice(img, ins, w, h)
  local iw, ih = img:getDimensions()
  local l, t, r, b = ins[1], ins[2], ins[3], ins[4]
  local q = lg.newQuad(0, 0, 1, 1, iw, ih)
  local cols = { { 0, l, 0, l }, { l, iw - l - r, l, w - l - r }, { iw - r, r, w - r, r } }
  local rows = { { 0, t, 0, t }, { t, ih - t - b, t, h - t - b }, { ih - b, b, h - b, b } }
  return bake(w, h, function()
    for _, ro in ipairs(rows) do
      for _, co in ipairs(cols) do
        for oy = 0, ro[4] - 1, ro[2] do
          for ox = 0, co[4] - 1, co[2] do
            q:setViewport(co[1], ro[1], math.min(co[2], co[4] - ox), math.min(ro[2], ro[4] - oy))
            lg.draw(img, q, co[3] + ox, ro[3] + oy)
          end
        end
      end
    end
  end)
end

-- Marco estirable. Cada tamaño se arma una sola vez y queda guardado.
function UI.frame(name, x, y, w, h, r, g, b, a)
  local img = UI.img[name]
  local ins = INSETS[name] or INSETS[name:match("^%a+")]
  local aw, ah = math.max(math.floor(w / 2), ins[1] + ins[3]), math.max(math.floor(h / 2), ins[2] + ins[4])
  local key = name .. aw .. "x" .. ah
  local im = UI.baked[key]
  if not im then
    if UI.count > 150 then UI.baked, UI.count = {}, 0 end     -- ventana que cambia mucho de tamaño
    im = nineSlice(img, ins, aw, ah)
    UI.baked[key], UI.count = im, UI.count + 1
  end
  lg.setColor(r or 1, g or 1, b or 1, a or 1)
  lg.draw(im, math.floor(x), math.floor(y), 0, 2, 2)
end

function UI.icon(name, cx, cy, s, r, g, b, a)
  local im = UI.img[name]
  s = s or 2
  lg.setColor(r or 1, g or 1, b or 1, a or 1)
  lg.draw(im, math.floor(cx - im:getWidth() * s / 2), math.floor(cy - im:getHeight() * s / 2), 0, s, s)
end

-- Texto con sombra, centrado en vertical sobre cy
function UI.text(str, font, x, cy, w, align, r, g, b, a)
  lg.setFont(font)
  local y = math.floor(cy - font:getHeight() / 2)
  lg.setColor(0.02, 0.03, 0.05, 0.85 * (a or 1))
  lg.printf(str, x + 1, y + 2, w, align)
  lg.setColor(r or 0.97, g or 0.94, b or 0.84, a or 1)
  lg.printf(str, x, y, w, align)
end

-- Título con las letras talladas del logo (solo mayúsculas); si no cabe, baja de tamaño
function UI.title(str, x, y, w, r, g, b, a, longest)      -- longest: para que varios títulos queden del mismo tamaño
  local s = UI.font:getWidth(longest or str) * 2 <= w and 2 or 1
  lg.setFont(UI.font)
  lg.setColor(r or 1, g or 0.86, b or 0.42, a or 1)
  lg.printf(str, math.floor(x), math.floor(y + (2 - s) * 12), math.floor(w / s), "center", 0, s, s)
end

function UI.button(x, y, w, h, label, font, color, hover, icon, a)
  UI.frame("boton_" .. color .. (hover and "_h" or ""), x, y, w, h, 1, 1, 1, a)
  local cy, shift = y + h / 2 - 2, 0
  if icon then
    local tw = font:getWidth(label)
    shift = 18
    UI.icon(icon, x + w / 2 - tw / 2 - 6, cy, 2, 1, 1, 1, a)
  end
  UI.text(label, font, x + shift, cy, w, "center", 1, 0.97, 0.88, a)
end

function UI.bar(x, y, w, h, frac, r, g, b)
  UI.frame("riel", x, y, w, h)
  local fw = math.floor((w - 4) * math.max(0, math.min(1, frac)) / 2) * 2
  if fw <= 0 then return end
  x, y = math.floor(x) + 2, math.floor(y) + 2
  lg.setColor(r, g, b)
  lg.rectangle("fill", x, y, fw, h - 4)
  lg.setColor(1, 1, 1, 0.35)
  lg.rectangle("fill", x, y, fw, 2)
  lg.setColor(0, 0, 0, 0.25)
  lg.rectangle("fill", x, y + h - 6, fw, 2)
end

-- Sombra de recarga sobre un botón redondo: baja por franjas a medida que queda menos
function UI.cooldown(cx, cy, r, frac)
  for oy = r - 3, math.floor(r - 2 * r * frac), -3 do
    local h = math.floor(math.sqrt(math.max(0, r * r - oy * oy)) / 3) * 3
    lg.rectangle("fill", math.floor(cx) - h, math.floor(cy) + oy, h * 2, 3)
  end
end

-- Niveles de una mejora: gemas encendidas y huecos
function UI.pips(cx, cy, level, max)
  for i = 1, max do UI.icon(i <= level and "pip_on" or "pip_off", cx + (i - (max + 1) / 2) * 22, cy) end
end

-- Jirón de niebla en bloques de 4 (el color y la opacidad los pone quien llama)
function UI.fog(x, y, bank)
  local im = UI.img.niebla
  lg.draw(im, math.floor(x), math.floor(y), 0, bank.drift < 0 and -4 or 4, 4, im:getWidth() / 2, im:getHeight() / 2)
end

-- Paisaje de la portada, pegado a la derecha. full = con los espantos y Yefferson
function UI.cover(c, width, height, t, full)
  lg.setColor(0.03, 0.05, 0.09)
  lg.rectangle("fill", 0, 0, width, height)
  if not c then return end
  local x0, y0 = math.floor(width - c.cielo:getWidth() * 2), math.floor(height - c.cielo:getHeight() * 2)
  local sway = math.floor(math.sin(t * 0.7) + 1.5) * 2   -- solo hacia la derecha: a la izquierda abriria un hueco
  local function layer(img, dx, a)
    lg.setColor(1, 1, 1, a or 1)
    lg.draw(img, x0 + dx, y0, 0, 2, 2)
    if x0 > 0 and dx == 0 then lg.draw(img, x0, y0, 0, -2, 2) end   -- pantallas ultra anchas: el paisaje sigue en espejo
  end
  layer(c.cielo, 0)
  if full then
    layer(c.espantos, sway)
    layer(c.ojos, sway, 0.72 + 0.28 * math.sin(t * 2.4))
  end
  layer(c.bosque, 0)
  if full then
    lg.setColor(1, 1, 1, 1)
    lg.draw(c.nino[math.floor(t * 7) % #c.nino + 1], x0 + 578 * 2, y0 + 124 * 2, 0, 2, 2)
  end
  layer(c.frente, 0)
end

-- Bordes oscuros de la noche, en escalones con trama (bloques de 4). Se calcula una vez por tamaño.
local BAYER = { 0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5 }
function UI.vignette(w, h, a)
  local cw, ch = math.ceil(w / 4), math.ceil(h / 4)
  if not UI.vig or UI.vig:getWidth() ~= cw or UI.vig:getHeight() ~= ch then
    local d = love.image.newImageData(cw, ch)
    d:mapPixel(function(x, y)
      local u, v = (x + 0.5) / cw * 2 - 1, (y + 0.5) / ch * 2 - 1
      local k = math.max(0, (u * u + v * v - 0.75) / 1.25) * 5
      local step = math.floor(k + BAYER[(y % 4) * 4 + x % 4 + 1] / 16)
      return 0.01, 0.02, 0.05, math.min(5, step) * 0.12
    end)
    UI.vig = lg.newImage(d)
    UI.vig:setFilter("nearest", "nearest")
  end
  lg.setColor(1, 1, 1, a or 1)
  lg.draw(UI.vig, 0, 0, 0, 4, 4)
end

return UI
