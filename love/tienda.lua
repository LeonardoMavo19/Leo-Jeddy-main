-- La bodega: lo que se compra con lochas (mejoras permanentes, armas y ropa) y lo que está puesto.
local Save = require("save")
local T = { pestana = 1 }

-- costs[i] = cuánto cuesta subir AL nivel i. Armas y ropa se compran una vez (cost) y se ponen o se quitan.
T.pestanas = {
  { nombre = "Mejoras", icono = "ic_mejoras", lista = {
    { key = "revive",  name = "Segunda vida",        desc = "Revives si se llena el culillo, con medio tanque", max = 2, costs = { 400, 900 } },
    { key = "ventaja", name = "Ventaja de arranque", desc = "Empiezas la partida con mejoras puestas",     max = 3, costs = { 150, 300, 500 } },
    { key = "reroll",  name = "Buena estrella",      desc = "Cambias las cartas que te salen en cada oleada",            max = 2, costs = { 200, 450 } },
    { key = "cana",    name = "Caña e'plata",        desc = "+25% lochas por partida",                       max = 3, costs = { 120, 250, 420 } },
  } },
  { nombre = "Armas", icono = "ic_armas", ranura = "arma", lista = {
    { key = "chapita",   name = "Chapitas",  desc = "Tres de un golpe: duro de cerca, pero no llegan lejos", cost = 300 },
    { key = "resortera", name = "Resortera", desc = "Dispara metras: vuelan más rápido y hacen el doble de daño", cost = 450 },
    { key = "yoyo",      name = "Yoyo",      desc = "Atraviesa a todos, pega de ida y de vuelta, y no gasta munición", cost = 700 },
    { key = "trompo",    name = "Trompo",    desc = "Se queda bailando en el suelo y golpea a todo el que se arrime", cost = 1000 },
  } },
  { nombre = "Ropa", icono = "ic_ropa", ranura = "ropa", lista = {
    { key = "pijama",     name = "Pijama de estrellas", desc = "Pa' soñar cómodo, con gorro y pantuflas", cost = 150 },
    { key = "vinotinto",  name = "La vinotinto",        desc = "Franela de fútbol con el 10 en la espalda", cost = 300 },
    { key = "liquiliqui", name = "Liquiliqui",          desc = "El traje de gala del llano, con su sombrero", cost = 500 },
    { key = "diablo",     name = "Diablo Danzante",     desc = "Traje rojo y máscara de cachos, como en Yare", cost = 900 },
  } },
}

function T.lista() return T.pestanas[T.pestana].lista end
function T.nivel(key) return Save.data.shop and Save.data.shop[key] or 0 end
function T.puesto(ranura)                                        -- nil = lo de siempre: piedras y su ropa
  for _, tab in ipairs(T.pestanas) do
    for _, p in ipairs(tab.ranura == ranura and tab.lista or {}) do if p.key == Save.data[ranura] then return p.key end end
  end
end

-- Lo que cuesta el siguiente paso; nil si ya no hay nada que comprar
function T.costo(p)
  if p.costs then return p.costs[T.nivel(p.key) + 1] end
  return not Save.data.tiene[p.key] and p.cost or nil
end

-- Toque en el botón de un artículo: compra, o pone y quita lo que ya es tuyo. Devuelve el sonido que toca.
function T.pulsa(p)
  local ranura, cost = T.pestanas[T.pestana].ranura, T.costo(p)
  if cost then
    if (Save.data.lochas or 0) < cost then return "no_listo" end
    Save.data.lochas = Save.data.lochas - cost
    if p.costs then Save.data.shop[p.key] = T.nivel(p.key) + 1
    else Save.data.tiene[p.key], Save.data[ranura] = true, p.key end          -- recién comprado, ya va puesto
    Save.write()
    return "compra"
  end
  if not ranura then return "no_listo" end
  Save.data[ranura] = Save.data[ranura] ~= p.key and p.key or nil
  Save.write()
  return "clic"
end

return T
