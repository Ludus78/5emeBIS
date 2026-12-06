local _, ns = ...
-- Choix des objets, sans interface : testé hors du jeu par tests/5emebis_test.py.
-- Une entrée de ns.BIS est { niveau effectif, score /gear, itemID }.

local Logic = {}
ns.Logic = Logic

local QUEST_KINDS = { Q = true, DQ = true }

-- "A", "H" si toutes les sources sont réservées à une faction, sinon nil
function Logic.FactionOf(id)
	local it = ns.ITEMS[id]
	if not it then return nil end
	local side
	for _, s in ipairs(it[6]) do
		local f = s[5]
		if f == "" then return nil end
		if side and side ~= f then return nil end
		side = f
	end
	return side
end

function Logic.IsQuest(id)
	local it = ns.ITEMS[id]
	if not it then return false end
	for _, s in ipairs(it[6]) do
		if QUEST_KINDS[s[1]] then return true end
	end
	return false
end

-- source : "ALL", "Q" (quêtes) ou "O" (le reste : donjons, artisanat, vendeurs, rares)
local function sourceOk(id, source)
	if source == "Q" then return Logic.IsQuest(id) end
	if source == "O" then
		for _, s in ipairs(ns.ITEMS[id][6]) do
			if not QUEST_KINDS[s[1]] then return true end
		end
		return false
	end
	return true
end

-- tranche de /gear d'un niveau : 10-19 (et en dessous), 20-29, ... 50-59, 60
local function bracket(level)
	if level >= 60 then return 6 end
	return math.max(1, math.floor(level / 10))
end
Logic.Bracket = bracket

-- à score égal : l'objet de la tranche la plus récente (comme /gear), puis le plus bas niveau, puis le plus petit ID
local function better(a, b)
	if a[2] ~= b[2] then return a[2] > b[2] end
	local ba, bb = bracket(a[1]), bracket(b[1])
	if ba ~= bb then return ba > bb end
	if a[1] ~= b[1] then return a[1] < b[1] end
	return a[3] < b[3]
end

function Logic.List(class, spec, variant, group)
	local c = ns.BIS[class]
	local s = c and c[spec]
	local v = s and s[variant]
	return v and v[group]
end

-- Objets portables à ce niveau, du meilleur au moins bon, sans doublon.
-- faction : "A", "H" ou "" (inconnue : on montre tout) ; exclude : itemID à écarter (arme déjà en main droite)
function Logic.Ranked(list, level, faction, source, exclude)
	local out, seen = {}, {}
	if not list then return out end
	for _, e in ipairs(list) do
		local id = e[3]
		if e[1] <= level and not seen[id] and id ~= exclude and ns.ITEMS[id] then
			local side = Logic.FactionOf(id)
			if (faction == "" or not side or side == faction) and sourceOk(id, source or "ALL") then
				seen[id] = true
				out[#out + 1] = e
			end
		end
	end
	table.sort(out, better)
	return out
end

-- Prochain objet qui fera mieux que le meilleur actuel : l'entrée et son niveau
function Logic.NextUpgrade(list, level, faction, source, current, exclude)
	if not list or not current then return nil end
	local best
	for _, e in ipairs(list) do
		local id = e[3]
		if e[1] > level and e[2] > current[2] and id ~= exclude and ns.ITEMS[id] then
			local side = Logic.FactionOf(id)
			if (faction == "" or not side or side == faction) and sourceOk(id, source or "ALL") then
				if not best or e[1] < best[1] or (e[1] == best[1] and better(e, best)) then best = e end
			end
		end
	end
	return best
end

function Logic.VariantKey(style, orient) return style .. "_" .. orient end
