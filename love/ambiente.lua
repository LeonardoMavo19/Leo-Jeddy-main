-- El bosque se va pudriendo: cada cinco oleadas hay más árboles secos, ruinas, niebla y ceniza, y menos luz.
local lg = love.graphics
local A = {}

-- Tinte de cada etapa (el pasto de cada una ya viene más oscuro); entre una y otra se pasa poco a poco.
-- Los árboles y lo que está de pie llevan el suyo, para que no se pierdan. La última fila es el modo infinito.
local SUELO = { [0] = { 1, 1, 1 }, { 0.96, 0.93, 0.86 }, { 0.95, 0.92, 0.88 }, { 0.90, 0.82, 0.80 }, { 0.94, 0.90, 0.94 }, { 0.86, 0.76, 0.84 }, { 0.90, 0.62, 0.70 } }
local DE_PIE = { [0] = { 1, 1, 1 }, { 0.97, 0.95, 0.92 }, { 0.94, 0.92, 0.90 }, { 0.88, 0.85, 0.86 }, { 0.84, 0.80, 0.84 }, { 0.78, 0.73, 0.78 }, { 0.80, 0.64, 0.68 } }

function A.etapa(wave) return math.min(5, math.floor(((wave or 1) - 1) / 5)) end
function A.ruina(wave) return math.max(0, math.min(1, ((wave or 1) - 1) / 29)) end      -- de 0 (oleada 1) a 1 (oleada 30)

function A.luz(wave, dePie)
  local p = math.min(6, ((wave or 1) - 1) / 5)
  local i = math.min(5, math.floor(p))
  local luz = dePie and DE_PIE or SUELO
  local a, b, f = luz[i], luz[i + 1], p - i
  return a[1] + (b[1] - a[1]) * f, a[2] + (b[2] - a[2]) * f, a[3] + (b[3] - a[3]) * f
end

function A.oscurece(wave, w, h)
  lg.setBlendMode("multiply", "premultiplied")
  lg.setColor(A.luz(wave))
  lg.rectangle("fill", 0, 0, w, h)
  lg.setBlendMode("alpha")
end

-- Ceniza que cae sobre la pantalla: cada copo sale de su número, sin guardar nada
function A.ceniza(wave, t, w, h, camX, camY)
  for i = 1, math.floor(A.ruina(wave) * 70) do
    local cae = 14 + i * 7 % 22
    local x = (i * 197.3 + math.sin(t * 0.8 + i) * 16 - t * 9 - camX) % w
    local y = (i * 131.7 + t * cae - camY) % h
    local brasa = i % 6 == 0
    lg.setColor(brasa and 1 or 0.66, brasa and 0.45 or 0.62, brasa and 0.22 or 0.64, brasa and 0.55 + 0.35 * math.sin(t * 5 + i) or 0.42)
    lg.rectangle("fill", math.floor(x), math.floor(y), 2, 2)
  end
end

return A
