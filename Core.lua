local ADDON, ns = ...
-- Le dossier s'appelle 5emeBIS ; la base de sauvegarde garde son ancien nom (CyclopBiSDB) pour ne pas perdre les réglages.

local db
local CLASS_ORDER = { "WARRIOR", "PALADIN", "HUNTER", "ROGUE", "PRIEST", "SHAMAN", "MAGE", "WARLOCK", "DRUID" }
local CLASS_RGB = {
	WARRIOR = { 0.78, 0.61, 0.43 }, PALADIN = { 0.96, 0.55, 0.73 }, HUNTER = { 0.67, 0.83, 0.45 }, ROGUE = { 1, 0.96, 0.41 },
	PRIEST = { 1, 1, 1 }, SHAMAN = { 0.0, 0.44, 0.87 }, MAGE = { 0.41, 0.8, 0.94 }, WARLOCK = { 0.58, 0.51, 0.79 }, DRUID = { 1, 0.49, 0.04 },
}
local QUALITY_RGB = { [1] = { 1, 1, 1 }, [2] = { 0.12, 1, 0 }, [3] = { 0, 0.44, 0.87 }, [4] = { 0.64, 0.21, 0.93 } }
local GOLD = { 1, 0.82, 0 }
local INV_SLOTS = { 1, 2, 3, 15, 5, 9, 10, 6, 7, 8, 11, 12, 13, 14, 16, 17, 18 }
local Logic = ns.Logic

----------------------------------------------------------------------
-- Langue : français si le client est en français, anglais sinon
----------------------------------------------------------------------
local LANG = (GetLocale and GetLocale() == "frFR") and "fr" or "en"
local T = ({
	fr = {
		settings = "Paramètres", priority = "Priorité", hint = "Passe la souris : où l'obtenir · Maj+clic : lien",
		mode = "Mode", autoOn = "Automatique : oui", autoOff = "Automatique : non",
		autoHint = "Classe, niveau et spé (d'après tes talents) détectés tout seuls",
		class = "Classe", spec = "Spé", level = "Niveau", style = "Style", oneStyle = "un seul style pour cette spé",
		source = "Source", srcAll = "Tout", srcQuest = "Quêtes", srcOther = "Hors quêtes",
		weapons = "Armes", preview = "Aperçu : ton personnage", levelWord = "niveau", equipped = "(équipé)",
		where = "Où l'obtenir", fromLevel = "à partir du niveau %d", others = "… et %d autre(s)",
		score = "Score pour cette spé : %s", upgrade = "Mieux au niveau %d : %s",
		altQuest = "Autre option (quête) : ", altOther = "Autre option (hors quête) : ", test = "PHASE DE TEST",
		D = "Donjon", DQ = "Quête de donjon", Q = "Quête", C = "Artisanat", V = "Vendeur", R = "Rare", W = "Monde",
		badge = { D = "D", DQ = "Q", Q = "Q", C = "A", V = "V", R = "R", W = "M" },
		slot = { head = "Tête", neck = "Cou", shoulder = "Épaules", back = "Dos", chest = "Torse", wrist = "Poignets",
			hands = "Mains", waist = "Taille", legs = "Jambes", feet = "Pieds", ring = "Doigt", trinket = "Bijou",
			mainhand = "Main droite", offhand = "Main gauche", twohand = "Deux mains", ranged = "Distance" },
		stat = { str = "Force", agi = "Agilité", sta = "Endurance", int = "Intelligence", spi = "Esprit", ap = "Puissance d'attaque",
			rap = "Puissance d'attaque à distance", sp = "Puissance des sorts", heal = "Soins", hit = "Toucher", crit = "Critique",
			spell_hit = "Toucher (sorts)", spell_crit = "Critique (sorts)", haste = "Hâte", exp = "Expertise", mp5 = "Mana/5 s",
			def = "Défense", dodge = "Esquive", parry = "Parade", block = "Blocage", bval = "Valeur de blocage", abonus = "Armure bonus",
			holy = "Dégâts Sacré", fire = "Dégâts Feu", frost = "Dégâts Givre", shadow = "Dégâts Ombre", nature = "Dégâts Nature", arcane = "Dégâts Arcanes" },
		armor = "Armure %d", dps = "%.1f dégâts par seconde (vitesse %.2f)", reqLevel = "Niveau %d requis",
		gearTab = "Équipement", upShort = "↑ niv. %d", atBest = "pièces au top", forever = "WoW : Forever",
		dataLine = "Données /gear · client %s", auto = "Auto", role = { dps = "DPS", heal = "Soins", tank = "Tank" },
	},
	en = {
		settings = "Settings", priority = "Priority", hint = "Hover: where to get it · Shift-click: link",
		mode = "Mode", autoOn = "Automatic: on", autoOff = "Automatic: off",
		autoHint = "Class, level and spec (from your talents) detected for you",
		class = "Class", spec = "Spec", level = "Level", style = "Style", oneStyle = "one style for this spec",
		source = "Source", srcAll = "All", srcQuest = "Quests", srcOther = "Not quests",
		weapons = "Weapons", preview = "Preview: your character", levelWord = "level", equipped = "(equipped)",
		where = "Where to get it", fromLevel = "from level %d", others = "… and %d more",
		score = "Score for this spec: %s", upgrade = "Better at level %d: %s",
		altQuest = "Other option (quest): ", altOther = "Other option (not a quest): ", test = "TEST PHASE",
		D = "Dungeon", DQ = "Dungeon quest", Q = "Quest", C = "Crafting", V = "Vendor", R = "Rare", W = "World",
		badge = { D = "D", DQ = "Q", Q = "Q", C = "C", V = "V", R = "R", W = "W" },
		slot = { head = "Head", neck = "Neck", shoulder = "Shoulders", back = "Back", chest = "Chest", wrist = "Wrists",
			hands = "Hands", waist = "Waist", legs = "Legs", feet = "Feet", ring = "Finger", trinket = "Trinket",
			mainhand = "Main hand", offhand = "Off hand", twohand = "Two-hand", ranged = "Ranged" },
		stat = { str = "Strength", agi = "Agility", sta = "Stamina", int = "Intellect", spi = "Spirit", ap = "Attack Power",
			rap = "Ranged Attack Power", sp = "Spell Power", heal = "Healing", hit = "Hit", crit = "Critical Strike",
			spell_hit = "Spell Hit", spell_crit = "Spell Critical Strike", haste = "Haste", exp = "Expertise", mp5 = "Mana per 5 sec.",
			def = "Defense", dodge = "Dodge", parry = "Parry", block = "Block", bval = "Block Value", abonus = "Bonus Armor",
			holy = "Holy Damage", fire = "Fire Damage", frost = "Frost Damage", shadow = "Shadow Damage", nature = "Nature Damage", arcane = "Arcane Damage" },
		armor = "%d Armor", dps = "%.1f damage per second (speed %.2f)", reqLevel = "Requires level %d",
		gearTab = "Gear", upShort = "↑ lvl %d", atBest = "pieces at their best", forever = "WoW: Forever",
		dataLine = "/gear data · client %s", auto = "Auto", role = { dps = "DPS", heal = "Heal", tank = "Tank" },
	},
})[LANG]
ns.LANG, ns.T = LANG, T
local function loc(t) return t and (t[LANG] or t.en or t.fr) or "" end

local factionCode
local function playerFaction()
	if factionCode == nil or factionCode == "" then
		local f = UnitFactionGroup and UnitFactionGroup("player")
		factionCode = (f == "Horde" and "H") or (f == "Alliance" and "A") or ""
	end
	return factionCode
end

local function currentList(group)
	return Logic.List(db.class, db.spec, Logic.VariantKey(db.style, db.orient), group)
end

-- Objets d'un emplacement pour (classe, spé, style/priorité, niveau, source), du meilleur au moins bon
local function pick(group, source, exclude)
	return Logic.Ranked(currentList(group), db.level, playerFaction(), source, exclude)
end

local function equippedSet()
	local s = {}
	for _, slot in ipairs(INV_SLOTS) do
		local id = GetInventoryItemID and GetInventoryItemID("player", slot)
		if id then s[id] = true end
	end
	return s
end

----------------------------------------------------------------------
-- Détection du joueur (classe, niveau, spé d'après les talents)
----------------------------------------------------------------------
local function detectSpecIndex()
	local best, bestPts = nil, 0
	local ok = pcall(function()
		local S = C_SpecializationInfo
		if S then
			if S.GetSpecializationInfo then
				for i = 1, 3 do
					local _, _, _, _, _, _, pts = S.GetSpecializationInfo(i)
					if type(pts) == "number" and pts > bestPts then best, bestPts = i, pts end
				end
			end
			if not best and S.GetSpecialization then
				local _, _, classID = UnitClass("player")
				local enabled = (not S.IsSpecSelectionEnabled) or (classID and S.IsSpecSelectionEnabled(classID))
				if enabled then
					local active = S.GetSpecialization()
					if type(active) == "number" and active >= 1 and active <= 3 then
						best = active
					end
				end
			end
			if best then return end
		end
		if GetNumTalentTabs and GetTalentTabInfo then
			for i = 1, GetNumTalentTabs() do
				local a, b, c, d, e = GetTalentTabInfo(i)
				local pts = (type(a) == "number" and type(b) == "string") and e or c -- selon la version du client
				if type(pts) == "number" and pts > bestPts then best, bestPts = i, pts end
			end
		end
	end)
	if not ok then return nil end
	return best
end

local function applyAuto()
	local _, cls = UnitClass("player")
	if not (cls and ns.CLASS_INFO[cls]) then return end
	db.class = cls
	db.level = math.min(60, math.max(1, UnitLevel("player") or db.level or 1))
	local idx = detectSpecIndex()
	local specs = ns.CLASS_INFO[cls].specs
	if idx and specs[idx] then
		db.spec = specs[idx].key
		db.lastSpec = db.spec
	else
		-- pas de talents (bas niveau) : on garde la dernière spé connue, sinon la première
		local keep = db.lastSpec
		local found
		for _, sp in ipairs(specs) do if sp.key == keep then found = true end end
		db.spec = found and keep or specs[1].key
	end
end

----------------------------------------------------------------------
-- Habillage : celui de l'appli WowAddons (wowaddons/src/skin.rs, assets/)
----------------------------------------------------------------------
local MEDIA = "Interface\\AddOns\\" .. ADDON .. "\\media\\"
local FONT_TITLE = MEDIA .. "Marcellus-Regular.ttf"
local FONT_TEXT = MEDIA .. "CrimsonText-Regular.ttf"
local FONT_BOLD = MEDIA .. "CrimsonText-Bold.ttf"
local FONT_MONO = MEDIA .. "GeistMono-Regular.ttf"

-- couleurs de l'appli (palette sombre, accent or)
local C = {
	main = { 0.086, 0.086, 0.082 }, head = { 0.118, 0.114, 0.106 }, side = { 0.106, 0.102, 0.094 },
	row = { 0.133, 0.129, 0.122 }, rowHover = { 0.161, 0.157, 0.145 }, rowEdge = { 0.188, 0.180, 0.165 },
	edge = { 0.239, 0.220, 0.196 }, field = { 0.071, 0.071, 0.067 },
	ink = { 0.922, 0.898, 0.824 }, faded = { 0.659, 0.647, 0.612 }, meta = { 0.522, 0.510, 0.478 },
	gold = { 0.851, 0.706, 0.373 }, green = { 0.643, 0.796, 0.655 }, nav = { 0.706, 0.643, 0.549 },
	parchmentInk = { 0.118, 0.094, 0.071 },
}

local function rgb(t) return t[1], t[2], t[3] end

-- majuscules avec les accents français (string.upper ne touche pas aux lettres accentuées)
local ACCENT_UP = { ["é"] = "É", ["è"] = "È", ["ê"] = "Ê", ["ë"] = "Ë", ["à"] = "À", ["â"] = "Â", ["ç"] = "Ç",
	["î"] = "Î", ["ï"] = "Ï", ["ô"] = "Ô", ["ù"] = "Ù", ["û"] = "Û" }
local function upper(s)
	s = s:upper()
	for lo, up in pairs(ACCENT_UP) do s = s:gsub(lo, up) end
	return s
end

local function solid(parent, layer, r, g, b, a)
	local t = parent:CreateTexture(nil, layer or "BACKGROUND")
	t:SetColorTexture(r, g, b, a or 1)
	return t
end

-- police de l'addon, sinon celle du jeu (fichier absent : addon copié pendant que le jeu tournait)
local function setFont(obj, font, size)
	local ok = obj:SetFont(font, size, "")
	if ok == false or not obj:GetFont() then obj:SetFont(STANDARD_TEXT_FONT, size, "") end
end

local function label(parent, font, size, color, justify)
	local s = parent:CreateFontString(nil, "OVERLAY")
	setFont(s, font, size)
	s:SetTextColor(rgb(color or C.ink))
	s:SetJustifyH(justify or "LEFT")
	s:SetShadowOffset(1, -1)
	s:SetShadowColor(0, 0, 0, 0.6)
	return s
end

local function media(name) return MEDIA .. name end

-- Rectangle arrondi en neuf morceaux (coins fixes, bords étirés) ; :Tint(r, g, b, a) le recolore
local function rounded(parent, file, layer, corner)
	local m = ns.MEDIA[file]
	local c = corner or 8
	local k = m.corner / m.w
	local set = {}
	local xs, us = { "LEFT", nil, "RIGHT" }, { 0, k, 1 - k, 1 }
	local ys, vs = { "TOP", nil, "BOTTOM" }, { 0, k, 1 - k, 1 }
	for i = 1, 3 do
		for j = 1, 3 do
			local t = parent:CreateTexture(nil, layer or "BACKGROUND")
			t:SetTexture(media(file))
			t:SetTexCoord(us[i], us[i + 1], vs[j], vs[j + 1])
			-- coins : c x c ; bords : étirés entre les coins
			if i ~= 2 then t:SetWidth(c) end
			if j ~= 2 then t:SetHeight(c) end
			local h = (i == 1 and "LEFT") or (i == 3 and "RIGHT") or nil
			local v = (j == 1 and "TOP") or (j == 3 and "BOTTOM") or nil
			if h and v then
				t:SetPoint(v .. h, parent, v .. h, 0, 0)
			elseif v then
				t:SetPoint(v .. "LEFT", parent, v .. "LEFT", c, 0); t:SetPoint(v .. "RIGHT", parent, v .. "RIGHT", -c, 0)
			elseif h then
				t:SetPoint("TOP" .. h, parent, "TOP" .. h, 0, -c); t:SetPoint("BOTTOM" .. h, parent, "BOTTOM" .. h, 0, c)
			else
				t:SetPoint("TOPLEFT", parent, "TOPLEFT", c, -c); t:SetPoint("BOTTOMRIGHT", parent, "BOTTOMRIGHT", -c, c)
			end
			set[#set + 1] = t
		end
	end
	function set:Tint(r, g, b, a) for _, t in ipairs(self) do t:SetVertexColor(r, g, b, a or 1) end end
	function set:SetShown(v) for _, t in ipairs(self) do t:SetShown(v) end end
	return set
end

-- un panneau : fond arrondi + bord fin
local function panel(f, fill, edge, corner)
	f.fill = rounded(f, "round-fill", "BACKGROUND", corner)
	f.fill:Tint(rgb(fill))
	f.edge = rounded(f, "round-edge", "BORDER", corner)
	f.edge:Tint(rgb(edge))
end

-- Plaque peinte de l'appli en trois tranches : les bouts gardent leur forme, le milieu s'étire
local function plate(parent, file, layer)
	local m = ns.MEDIA[file]
	local set = {}
	local l, r = m.l / m.w * m.u, (m.w - m.r) / m.w * m.u
	local parts = { { 0, l }, { l, r }, { r, m.u } }
	for i, p in ipairs(parts) do
		local t = parent:CreateTexture(nil, layer or "BACKGROUND")
		t:SetTexture(media(file))
		t:SetTexCoord(p[1], p[2], 0, m.v)
		set[i] = t
	end
	function set:Fit(h)
		local s = h / m.h
		self[1]:ClearAllPoints(); self[1]:SetPoint("TOPLEFT", parent, -2, 2); self[1]:SetPoint("BOTTOMLEFT", parent, -2, -2); self[1]:SetWidth(m.l * s)
		self[3]:ClearAllPoints(); self[3]:SetPoint("TOPRIGHT", parent, 2, 2); self[3]:SetPoint("BOTTOMRIGHT", parent, 2, -2); self[3]:SetWidth(m.r * s)
		self[2]:ClearAllPoints(); self[2]:SetPoint("TOPLEFT", self[1], "TOPRIGHT"); self[2]:SetPoint("BOTTOMRIGHT", self[3], "BOTTOMLEFT")
	end
	function set:SetShown(v) for _, t in ipairs(self) do t:SetShown(v) end end
	function set:Tint(g) for _, t in ipairs(self) do t:SetVertexColor(g, g, g) end end
	return set
end

-- Bouton de l'appli : pierre au repos, parchemin quand il est choisi ; btn.tint colore ses mots (classes)
local function plateButton(parent, text, w, h, onClick)
	local b = CreateFrame("Button", nil, parent)
	b:SetSize(w, h or 26)
	b.stone = plate(b, "plate-stone"); b.stone:Fit(h or 26)
	b.parch = plate(b, "plate-parchment"); b.parch:Fit(h or 26)
	b.text = label(b, FONT_BOLD, 13, C.ink, "CENTER")
	b.text:SetPoint("CENTER", 0, 1)
	b.text:SetText(text)
	b.active = false
	function b:Paint(hover)
		self.stone:SetShown(not self.active); self.parch:SetShown(self.active)
		local g = hover and 1 or 0.92
		self.stone:Tint(g); self.parch:Tint(g)
		if self.active then
			self.text:SetTextColor(rgb(C.parchmentInk)); self.text:SetShadowOffset(0, 0)
		else
			self.text:SetTextColor(rgb(self.tint or C.ink)); self.text:SetShadowOffset(1, -1)
		end
	end
	function b:SetActive(v) self.active = v and true or false; self:Paint(false) end
	function b:SetLabel(s) self.text:SetText(s) end
	b:SetScript("OnEnter", function(self) self:Paint(true) end)
	b:SetScript("OnLeave", function(self) self:Paint(false) end)
	b:SetScript("OnClick", onClick)
	b:Paint(false)
	return b
end

-- Onglet discret (priorité DPS / Survie / HC), comme le filtre « Tous » de l'appli
local function tabButton(parent, text, onClick)
	local b = CreateFrame("Button", nil, parent)
	b:SetSize(64, 26)
	panel(b, C.field, C.edge, 7)
	b.text = label(b, FONT_BOLD, 14, C.faded, "CENTER")
	b.text:SetPoint("CENTER", 0, 1)
	b.text:SetText(text)
	function b:SetActive(v)
		self.active = v and true or false
		self.fill:SetShown(self.active); self.edge:SetShown(self.active)
		self.text:SetTextColor(rgb(self.active and C.ink or C.faded))
	end
	function b:SetLabel(s)
		self.text:SetText(s)
		self:SetWidth(math.max(56, (self.text:GetStringWidth() or 40) + 24))
	end
	b:SetScript("OnEnter", function(self) if not self.active then self.text:SetTextColor(rgb(C.ink)) end end)
	b:SetScript("OnLeave", function(self) self:SetActive(self.active) end)
	b:SetScript("OnClick", onClick)
	b:SetActive(false)
	return b
end

local function getItemInfo(id)
	if C_Item and C_Item.GetItemInfo then return C_Item.GetItemInfo(id) end
	if GetItemInfo then return GetItemInfo(id) end
end

local function iconPath(id)
	local icon = (C_Item and C_Item.GetItemIconByID and C_Item.GetItemIconByID(id)) or (GetItemIcon and GetItemIcon(id))
	return icon or "Interface\\Icons\\INV_Misc_QuestionMark"
end

-- nom (dans la langue du client si l'objet est connu), qualité, lien
local function itemInfo(id)
	local it = ns.ITEMS[id] or {}
	local name, link, quality = getItemInfo(id)
	return name or (LANG == "fr" and it[2] or it[1]) or ("[" .. id .. "]"), quality or it[3] or 1, link
end

-- couleur de chaque type de source
local KIND_RGB = { D = "9bd1ff", DQ = "ffd100", Q = "ffd100", C = "ff9f40", V = "c0c0c0", R = "ff6060", W = "9bd1ff" }

local function sourceName(s) return LANG == "fr" and s[3] or s[2] end

local function pctText(p)
	if not p or p <= 0 then return "" end
	if p >= 10 then return string.format(" · %d %%", math.floor(p + 0.5)) end
	return string.format(" · %.1f %%", p)
end

local STAT_ORDER = { "str", "agi", "sta", "int", "spi", "ap", "rap", "sp", "heal", "holy", "fire", "frost", "shadow", "nature", "arcane",
	"hit", "spell_hit", "crit", "spell_crit", "haste", "exp", "mp5", "def", "dodge", "parry", "block", "bval", "abonus" }

local function showTip(self)
	local e = self.entry
	if not e then return end
	local id = e[3]
	local it = ns.ITEMS[id]
	GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
	if getItemInfo(id) then
		GameTooltip:SetHyperlink("item:" .. id)
	else
		-- l'objet n'est pas encore connu du client : on affiche ce qu'on a en base
		local name, quality = itemInfo(id)
		local c = QUALITY_RGB[quality] or QUALITY_RGB[1]
		GameTooltip:AddLine(name, c[1], c[2], c[3])
		if it then
			local sub = LANG == "fr" and it[8] or it[7]
			if sub ~= "" then GameTooltip:AddLine(sub, 1, 1, 1) end
			if it[9] > 0 then GameTooltip:AddLine(string.format(T.armor, it[9]), 1, 1, 1) end
			if it[10] > 0 then GameTooltip:AddLine(string.format(T.dps, it[10], it[11]), 1, 1, 1) end
			for _, k in ipairs(STAT_ORDER) do
				local v = it[5][k]
				if v then GameTooltip:AddLine(string.format("%+d %s", v, T.stat[k] or k), 0.12, 1, 0) end
			end
			if it[4] > 1 then GameTooltip:AddLine(string.format(T.reqLevel, it[4]), 1, 1, 1) end
		end
	end
	GameTooltip:AddLine(" ")
	GameTooltip:AddLine(T.where, GOLD[1], GOLD[2], GOLD[3])
	local src = it and it[6] or {}
	for k = 1, math.min(#src, 5) do
		local s = src[k]
		GameTooltip:AddLine("|cff" .. (KIND_RGB[s[1]] or "ffffff") .. (T[s[1]] or s[1]) .. "|r  " .. sourceName(s) .. pctText(s[4]), 1, 1, 1, true)
	end
	if #src > 5 then GameTooltip:AddLine(string.format(T.others, #src - 5), 0.6, 0.6, 0.6) end
	GameTooltip:AddLine(string.format(T.fromLevel, e[1]), 0.7, 0.7, 0.7)
	GameTooltip:AddLine(string.format(T.score, e[2]), 0.5, 0.8, 1)
	local up = self.upgrade
	if up then
		GameTooltip:AddLine(string.format(T.upgrade, up[1], (itemInfo(up[3]))), 0.4, 1, 0.4, true)
	end
	local alt = self.alt
	if alt then
		GameTooltip:AddLine(" ")
		GameTooltip:AddLine((Logic.IsQuest(alt[3]) and T.altQuest or T.altOther) .. itemInfo(alt[3]) .. "  (" .. alt[2] .. ")", 0.8, 0.8, 0.8, true)
	end
	GameTooltip:Show()
end

----------------------------------------------------------------------
-- Fenêtre : en-tête à draperie, rail à gauche, le personnage au centre, une ligne par emplacement
----------------------------------------------------------------------
local frame
local W, H = 960, 640
local HEAD, SIDE, FOOT = 96, 200, 36
local PAD = 16
local CW = W - SIDE - 2 * PAD          -- largeur du contenu
local MODEL_W = 150
local COL_W = (CW - MODEL_W - 20) / 2  -- une colonne de lignes
local ROW_H, PITCH = 38, 44
local GRID_Y = 48                       -- sous la barre (priorité, style, niveau)

-- { clé de case, groupe de données, rang, libellé, texture de case vide, colonne (L/R/W = armes), ligne }
local SLOTS = {
	{ "head", "head", 1, T.slot.head, "Head", "L", 1 }, { "neck", "neck", 1, T.slot.neck, "Neck", "L", 2 },
	{ "shoulder", "shoulder", 1, T.slot.shoulder, "Shoulder", "L", 3 }, { "back", "back", 1, T.slot.back, "Back", "L", 4 },
	{ "chest", "chest", 1, T.slot.chest, "Chest", "L", 5 }, { "wrist", "wrist", 1, T.slot.wrist, "Wrists", "L", 6 },
	{ "hands", "hands", 1, T.slot.hands, "Hands", "R", 1 }, { "waist", "waist", 1, T.slot.waist, "Waist", "R", 2 },
	{ "legs", "legs", 1, T.slot.legs, "Legs", "R", 3 }, { "feet", "feet", 1, T.slot.feet, "Feet", "R", 4 },
	{ "ring1", "ring", 1, T.slot.ring, "Finger", "R", 5 }, { "ring2", "ring", 2, T.slot.ring, "Finger", "R", 6 },
	{ "trinket1", "trinket", 1, T.slot.trinket, "Trinket", "R", 7 }, { "trinket2", "trinket", 2, T.slot.trinket, "Trinket", "R", 8 },
	{ "mainhand", "mainhand", 1, T.slot.mainhand, "MainHand", "W", 1 }, { "offhand", "offhand", 1, T.slot.offhand, "SecondaryHand", "W", 2 },
	{ "twohand", "twohand", 1, T.slot.twohand, "MainHand", "W", 3 }, { "ranged", "ranged", 1, T.slot.ranged, "Ranged", "W", 4 },
}
local WEAPONS_Y = GRID_Y + 8 * PITCH + 26

-- badge de source (Donjon, Quête...) : bord et texte dans la couleur du type
local function setBadge(b, kind)
	local hex = KIND_RGB[kind] or "c0c0c0"
	local r, g, bl = tonumber(hex:sub(1, 2), 16) / 255, tonumber(hex:sub(3, 4), 16) / 255, tonumber(hex:sub(5, 6), 16) / 255
	b.text:SetText(T[kind] or kind)
	b.text:SetTextColor(r, g, bl)
	b.edge:Tint(r * 0.45, g * 0.45, bl * 0.45)
	b:SetWidth((b.text:GetStringWidth() or 30) + 10)
end

local function makeBadge(parent)
	local b = CreateFrame("Frame", nil, parent)
	b:SetSize(40, 15)
	panel(b, { 0.1, 0.098, 0.094 }, C.edge, 4)
	b.text = label(b, FONT_BOLD, 11, C.ink, "CENTER")
	b.text:SetPoint("CENTER", 0, 1)
	return b
end

local function makeSlot(parent, def)
	local side = def[6]
	local b = CreateFrame("Button", nil, parent)
	b.def = def
	b:SetSize(COL_W, ROW_H)
	panel(b, C.row, C.rowEdge, 9)
	local left = side ~= "L"   -- icône à gauche (colonne droite, armes), à droite pour la colonne gauche
	local a, o = left and "LEFT" or "RIGHT", left and 1 or -1
	-- icône arrondie, liseré de la qualité
	b.ring = b:CreateTexture(nil, "BORDER")
	b.ring:SetTexture(media("round-edge"))
	b.ring:SetSize(36, 36)
	b.ring:SetPoint(a, b, a, 2 * o, 0)
	b.icon = b:CreateTexture(nil, "ARTWORK")
	b.icon:SetSize(32, 32)
	b.icon:SetPoint("CENTER", b.ring)
	if b.CreateMaskTexture and b.icon.AddMaskTexture then
		local mask = b:CreateMaskTexture()
		if mask then
			mask:SetTexture(media("icon-mask"), "CLAMPTOEDGE", "CLAMPTOEDGE")
			mask:SetAllPoints(b.icon)
			b.icon:AddMaskTexture(mask)
		end
	end
	b.badgeQ = label(b, FONT_BOLD, 11, C.ink, "CENTER")  -- Q / D / A... dans le coin de l'icône (filtre « Tout »)
	b.badgeQ:SetPoint("BOTTOMRIGHT", b.icon, "BOTTOMRIGHT", 1, -1)
	-- nom de l'emplacement : petit, dans le coin extérieur
	b.slotName = label(b, FONT_MONO, 9, C.meta, left and "RIGHT" or "LEFT")
	b.slotName:SetPoint(left and "TOPRIGHT" or "TOPLEFT", b, left and "TOPRIGHT" or "TOPLEFT", -7 * o, -5)
	-- nom de l'objet, puis la source (badge + lieu)
	b.text = label(b, FONT_BOLD, 14, C.ink, left and "LEFT" or "RIGHT")
	b.text:SetPoint(left and "TOPLEFT" or "TOPRIGHT", b.ring, left and "TOPRIGHT" or "TOPLEFT", 8 * o, 1)
	b.sub = label(b, FONT_TEXT, 12, C.faded, left and "LEFT" or "RIGHT")
	b.badge = makeBadge(b)
	b.badge:SetPoint(left and "BOTTOMLEFT" or "BOTTOMRIGHT", b.ring, left and "BOTTOMRIGHT" or "BOTTOMLEFT", 8 * o, 1)
	b.sub:SetPoint(left and "LEFT" or "RIGHT", b.badge, left and "RIGHT" or "LEFT", 4 * o, 0)
	if b.text.SetWordWrap then b.text:SetWordWrap(false); b.sub:SetWordWrap(false) end
	-- largeur de la case : le nom et la source restent dedans (les armes se partagent la ligne)
	function b:FitWidth(w)
		local tw = w - 36 - 16
		self:SetWidth(w)
		self.text:SetWidth(tw - 52)
		self.subMax = tw
		self.sub:SetWidth(math.max(10, math.min((self.sub:GetStringWidth() or 0) + 2, tw - (self.badge:GetWidth() or 40) - 4)))
	end
	b:FitWidth(COL_W)
	-- pastille « ↑ niv. X » sur le bord haut
	b.up = CreateFrame("Frame", nil, b)
	b.up:SetSize(60, 14)
	b.up:SetPoint(left and "TOPRIGHT" or "TOPLEFT", b, left and "TOPRIGHT" or "TOPLEFT", -60 * o, 7)
	b.up:SetFrameLevel(b:GetFrameLevel() + 2)
	panel(b.up, { 0.106, 0.165, 0.118 }, { 0.239, 0.353, 0.251 }, 6)
	b.up.text = label(b.up, FONT_MONO, 9.5, C.green, "CENTER")
	b.up.text:SetPoint("CENTER", 0, 0)
	b.hover = function(self, on)
		self.fill:Tint(rgb(on and C.rowHover or C.row))
		self.edge:Tint(rgb(on and C.gold or C.rowEdge))
	end
	b:SetScript("OnEnter", function(self) self:hover(true); showTip(self) end)
	b:SetScript("OnLeave", function(self) self:hover(false); GameTooltip:Hide() end)
	b:SetScript("OnClick", function(self)
		if not self.entry or not (IsModifiedClick and IsModifiedClick("CHATLINK")) then return end
		local id = self.entry[3]
		local _, _, link = itemInfo(id)
		if not link then
			local name = itemInfo(id)
			link = "|cffffffff|Hitem:" .. id .. "::::::::::::|h[" .. name .. "]|h|r"
		end
		local insert = ChatFrameUtil and ChatFrameUtil.InsertLink or ChatEdit_InsertLink
		if insert then insert(link) end
	end)
	return b
end

local function currentSpec()
	for _, sp in ipairs(ns.CLASS_INFO[db.class].specs) do
		if sp.key == db.spec then return sp end
	end
	return ns.CLASS_INFO[db.class].specs[1]
end

local function has(list, key)
	for _, e in ipairs(list) do if e.key == key then return true end end
end

-- Meilleur objet d'un emplacement selon le filtre de source, la meilleure option de l'autre source,
-- et la prochaine amélioration. exclude : objet déjà proposé en main droite (pas deux fois la même arme).
local function bestFor(group, rank, exclude)
	local s = db.source or "ALL"
	local list = pick(group, s, exclude)
	local e = list[rank]
	if not e then return nil end
	local alt
	if s == "ALL" then
		local other = pick(group, Logic.IsQuest(e[3]) and "O" or "Q", exclude)
		alt = other[rank]
	end
	local up = rank == 1 and Logic.NextUpgrade(currentList(group), db.level, playerFaction(), s, e, exclude) or nil
	return e, alt, up
end

-- Ligne sous le nom : d'où vient l'objet (sans le type, qui est dans le badge)
local function whereText(e)
	local it = ns.ITEMS[e[3]]
	local src = it and it[6]
	if not src or not src[1] then return "" end
	local s = src[1]
	local more = #src > 1 and (" +" .. (#src - 1)) or ""
	return sourceName(s) .. pctText(s[4]) .. more
end

local CHECK = "|T" .. MEDIA .. "check:12:12:0:0|t"

local function paintSlot(cell, e, alt, up, owned)
	local def = cell.def
	cell.entry, cell.alt, cell.upgrade = e, alt, up
	cell.slotName:SetText(upper(def[4]))
	if e then
		local id = e[3]
		local iname, quality = itemInfo(id)
		local qc = QUALITY_RGB[quality] or QUALITY_RGB[1]
		cell.icon:SetTexture(iconPath(id))
		cell.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
		cell.icon:SetVertexColor(1, 1, 1)
		cell.ring:SetVertexColor(qc[1], qc[2], qc[3])
		cell.text:SetTextColor(qc[1], qc[2], qc[3])
		cell.text:SetText(iname)
		local src = ns.ITEMS[id][6][1]
		setBadge(cell.badge, src[1])
		cell.badge:Show()
		cell.sub:SetText((owned[id] and (CHECK .. " |cffa4cba7" .. T.equipped:gsub("[()]", "") .. "|r · ") or "") .. whereText(e))
		cell:FitWidth(cell:GetWidth() or COL_W)
		local k = src[1]
		cell.badgeQ:SetText("|cff" .. (KIND_RGB[k] or "ffffff") .. (T.badge[k] or "") .. "|r")
		cell.badgeQ:SetShown(db.source == "ALL")
		if up then
			cell.up.text:SetText(string.format(T.upShort, up[1]))
			cell.up:SetWidth((cell.up.text:GetStringWidth() or 50) + 12)
		end
		cell.up:SetShown(up and true or false)
		cell:Show()
		if not iname and C_Item and C_Item.RequestLoadItemDataByID then C_Item.RequestLoadItemDataByID(id) end
	else
		cell.icon:SetTexture("Interface\\PaperDoll\\UI-PaperDoll-Slot-" .. def[5])
		cell.icon:SetTexCoord(0, 1, 0, 1)
		cell.icon:SetVertexColor(0.5, 0.5, 0.5)
		cell.ring:SetVertexColor(rgb(C.edge))
		cell.text:SetText("")
		cell.sub:SetText("")
		cell.badge:Hide()
		cell.badgeQ:SetText("")
		cell.up:Hide()
		if def[6] == "W" then cell:Hide() else cell:Show() end
	end
end

-- fromData : appelé quand le jeu reçoit les infos d'un objet ; la liste de styles ouverte reste ouverte
local function refresh(fromData)
	if not frame or not frame:IsShown() then return end
	local s = db
	if s.auto then applyAuto() end
	local info = ns.CLASS_INFO[s.class]
	local sp = currentSpec()
	s.spec = sp.key
	if not has(sp.styles, s.style) then s.style = sp.styles[1].key end
	if not has(sp.orients, s.orient) then s.orient = sp.orients[1].key end
	local settingsPage = s.page == "settings"
	frame.gear:SetShown(not settingsPage)
	frame.settings:SetShown(settingsPage)
	frame.navGear:SetActive(not settingsPage)
	frame.navSettings:SetActive(settingsPage)

	-- rail : les spés de la classe affichée
	for i, btn in ipairs(frame.railSpec) do
		local e = info.specs[i]
		if e then btn:SetSpec(e, e.key == s.spec); btn:Show() else btn:Hide() end
	end

	-- paramètres
	frame.autoBtn:SetActive(s.auto)
	frame.autoBtn:SetLabel(s.auto and T.autoOn or T.autoOff)
	for cls, btn in pairs(frame.classBtn) do btn:SetActive(cls == s.class) end
	for i, btn in ipairs(frame.specBtn) do
		local e = info.specs[i]
		if e then btn:SetLabel(loc(e)); btn:SetActive(e.key == s.spec); btn:Show() else btn:Hide() end
	end
	local multiStyle = #sp.styles > 1
	for i, btn in ipairs(frame.styleBtn) do
		local e = sp.styles[i]
		if e and multiStyle then btn:SetLabel(loc(e)); btn:SetActive(e.key == s.style); btn:Show() else btn:Hide() end
	end
	frame.styleHint:SetShown(not multiStyle)
	for key, btn in pairs(frame.srcBtn) do btn:SetActive(key == s.source) end
	-- une saisie en cours n'est pas écrasée
	for _, box in ipairs({ frame.levelBox, frame.barLevel }) do
		if not (box.HasFocus and box:HasFocus()) then box:SetText(tostring(s.level)) end
	end

	-- barre : priorité, style (liste), niveau
	local x = 0
	for i, btn in ipairs(frame.orientBtn) do
		local e = sp.orients[i]
		if e then
			btn:SetLabel(loc(e)); btn:SetActive(e.key == s.orient); btn:Show()
			btn:ClearAllPoints(); btn:SetPoint("TOPLEFT", frame.gear, "TOPLEFT", x, 0)
			x = x + (btn:GetWidth() or 64) + 4
		else btn:Hide() end
	end
	local styleName = ""
	for _, e in ipairs(sp.styles) do if e.key == s.style then styleName = loc(e) end end
	frame.styleDrop:SetLabel(styleName)
	frame.styleDrop:SetShown(multiStyle)
	if not fromData then frame.styleMenu:Hide() end

	-- les lignes
	local owned = equippedSet()
	local chosen, anyWeapon, top, shown = {}, false, 0, 0
	for _, def in ipairs(SLOTS) do
		local cell = frame.slots[def[1]]
		-- la main gauche ne reprend pas l'arme déjà proposée en main droite
		local e, alt, up = bestFor(def[2], def[3], def[2] == "offhand" and chosen.mainhand or nil)
		if e then
			chosen[def[2]] = e[3]
			shown = shown + 1
			if owned[e[3]] then top = top + 1 end
			if def[6] == "W" then anyWeapon = true end
		end
		paintSlot(cell, e, alt, up, owned)
	end
	-- les armes, de gauche à droite, sans trou, sur toute la largeur
	local weapons = {}
	for _, def in ipairs(SLOTS) do
		if def[6] == "W" and frame.slots[def[1]].entry then weapons[#weapons + 1] = frame.slots[def[1]] end
	end
	local ww = #weapons > 0 and (CW - (#weapons - 1) * 8) / #weapons or CW
	for i, cell in ipairs(weapons) do
		cell:ClearAllPoints()
		cell:FitWidth(ww)
		cell:SetPoint("TOPLEFT", frame.gear, "TOPLEFT", (i - 1) * (ww + 8), -WEAPONS_Y)
	end
	frame.weaponTitle:SetShown(anyWeapon)
	frame.count:SetText(shown > 0 and (top .. " / " .. shown) or "")
	frame.countNote:SetShown(shown > 0)

	-- pastille d'état : automatique ou non, classe, spé, niveau
	local cc = CLASS_RGB[s.class]
	local hex = string.format("%02x%02x%02x", cc[1] * 255, cc[2] * 255, cc[3] * 255)
	local txt = (s.auto and (T.auto .. " · ") or "") .. "|cff" .. hex .. loc(info) .. " " .. loc(sp) .. "|r"
	if multiStyle then txt = txt .. " · " .. styleName end
	frame.summary:SetText(txt .. " · " .. T.levelWord .. " " .. s.level)
	frame.summaryDot:SetVertexColor(rgb(s.auto and { 0.275, 0.827, 0.604 } or C.gold))
	frame.pill:SetWidth((frame.summary:GetStringWidth() or 200) + 34)
	local _, myClass = UnitClass("player")
	frame.modelNote:SetText(s.class == myClass and "" or T.preview)
end

-- un réglage fait à la main coupe l'automatique
local function manual(fn)
	return function(...)
		db.auto = false
		fn(...)
		refresh()
	end
end

local function navButton(parent, icon, text, onClick)
	local b = CreateFrame("Button", nil, parent)
	b:SetSize(SIDE - 20, 34)
	b.plate = plate(b, "plate-nav"); b.plate:Fit(34)
	b.icon = b:CreateTexture(nil, "ARTWORK")
	b.icon:SetTexture(media(icon))
	b.icon:SetSize(22, 22)
	b.icon:SetPoint("LEFT", 12, 0)
	b.text = label(b, FONT_TEXT, 17, C.nav)
	b.text:SetPoint("LEFT", b.icon, "RIGHT", 10, 0)
	b.text:SetText(text)
	function b:SetActive(v)
		self.active = v
		self.plate:SetShown(v)
		self.text:SetTextColor(rgb(v and { 0.953, 0.933, 0.863 } or C.nav))
	end
	b:SetScript("OnEnter", function(self) if not self.active then self.text:SetTextColor(rgb(C.ink)) end end)
	b:SetScript("OnLeave", function(self) self:SetActive(self.active) end)
	b:SetScript("OnClick", onClick)
	return b
end

local function build()
	frame = CreateFrame("Frame", "CyclopBiSFrame", UIParent)
	frame:SetSize(W, H)
	frame:SetFrameStrata("HIGH")
	frame:SetClampedToScreen(true)
	frame:SetMovable(true)
	frame:EnableMouse(true)
	frame:RegisterForDrag("LeftButton")
	frame:SetScript("OnDragStart", function(self) self:StartMoving() end)
	frame:SetScript("OnDragStop", function(self)
		self:StopMovingOrSizing()
		local p, _, rp, x, y = self:GetPoint()
		db.pos = { p, rp, x, y }
	end)
	local scale = db.scale
	if not scale then
		local h = UIParent.GetHeight and UIParent:GetHeight() or 768
		scale = math.min(1, math.max(0.6, (h - 40) / H))
	end
	frame:SetScale(scale)
	local pos = db.pos
	if pos then frame:SetPoint(pos[1], UIParent, pos[2], pos[3], pos[4]) else frame:SetPoint("CENTER") end
	tinsert(UISpecialFrames, "CyclopBiSFrame")

	-- fond et contour de la fenêtre
	local bg = solid(frame, "BACKGROUND", rgb(C.main)); bg:SetAllPoints()
	local function line(p1, p2, w, h, r, g, b)
		local t = solid(frame, "BORDER", r, g, b, 1)
		t:SetPoint(p1, frame, p1); t:SetPoint(p2, frame, p2)
		if w then t:SetWidth(w) end
		if h then t:SetHeight(h) end
	end
	line("TOPLEFT", "TOPRIGHT", nil, 1, 0, 0, 0); line("BOTTOMLEFT", "BOTTOMRIGHT", nil, 1, 0, 0, 0)
	line("TOPLEFT", "BOTTOMLEFT", 1, nil, 0, 0, 0); line("TOPRIGHT", "BOTTOMRIGHT", 1, nil, 0, 0, 0)

	-- en-tête
	local head = solid(frame, "BACKGROUND", rgb(C.head))
	head:SetPoint("TOPLEFT"); head:SetPoint("TOPRIGHT"); head:SetHeight(HEAD)
	local headLine = solid(frame, "BORDER", 0, 0, 0, 1)
	headLine:SetPoint("TOPLEFT", 0, -HEAD); headLine:SetPoint("TOPRIGHT", 0, -HEAD); headLine:SetHeight(1)
	local title = label(frame, FONT_TITLE, 30, C.ink)
	title:SetPoint("LEFT", frame, "TOPLEFT", SIDE, -HEAD / 2)
	title:SetText("5emeBIS")
	local ver = CreateFrame("Frame", nil, frame)
	ver:SetSize(58, 18)
	ver:SetPoint("LEFT", title, "RIGHT", 10, -1)
	panel(ver, C.field, C.edge, 5)
	local verText = label(ver, FONT_MONO, 11, C.meta, "CENTER")
	verText:SetPoint("CENTER")
	verText:SetText("v" .. ((C_AddOns and C_AddOns.GetAddOnMetadata or GetAddOnMetadata or function() end)(ADDON, "Version") or "1.1.0"))

	local close = CreateFrame("Button", nil, frame)
	close:SetSize(30, 28)
	close:SetPoint("TOPRIGHT", -14, -(HEAD - 28) / 2)
	panel(close, C.field, C.edge, 6)
	local cx = label(close, FONT_TEXT, 20, C.ink, "CENTER")
	cx:SetPoint("CENTER", 0, 1); cx:SetText("×")
	close:SetScript("OnClick", function() frame:Hide() end)
	close:SetScript("OnEnter", function() close.edge:Tint(rgb(C.gold)) end)
	close:SetScript("OnLeave", function() close.edge:Tint(rgb(C.edge)) end)

	-- pastille d'état (clic : repasse en automatique sur ton personnage)
	local pill = CreateFrame("Button", nil, frame)
	pill:SetSize(240, 26)
	pill:SetPoint("RIGHT", close, "LEFT", -12, 0)
	panel(pill, C.field, C.edge, 12)
	frame.summaryDot = pill:CreateTexture(nil, "ARTWORK")
	frame.summaryDot:SetTexture(media("dot")); frame.summaryDot:SetSize(10, 10)
	frame.summaryDot:SetPoint("LEFT", 11, 0)
	frame.summary = label(pill, FONT_BOLD, 13, C.ink)
	frame.summary:SetPoint("LEFT", frame.summaryDot, "RIGHT", 7, 1)
	pill:SetScript("OnClick", function() db.auto = true; db.style, db.orient = nil, nil; refresh() end)
	pill:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_BOTTOM"); GameTooltip:AddLine(T.autoHint, 1, 1, 1, true); GameTooltip:Show()
	end)
	pill:SetScript("OnLeave", function() GameTooltip:Hide() end)
	frame.pill = pill

	-- rail
	local rail = CreateFrame("Frame", nil, frame)
	rail:SetPoint("TOPLEFT", 0, -HEAD - 1)
	rail:SetSize(SIDE, H - HEAD - FOOT - 1)
	local railBg = solid(rail, "BACKGROUND", rgb(C.side)); railBg:SetAllPoints()
	local railLine = solid(rail, "BORDER", 0, 0, 0, 1)
	railLine:SetPoint("TOPRIGHT"); railLine:SetPoint("BOTTOMRIGHT"); railLine:SetWidth(1)
	frame.navGear = navButton(rail, "icon-items", T.gearTab, function() db.page = "gear"; refresh() end)
	frame.navGear:SetPoint("TOPLEFT", 10, -46)
	frame.navSettings = navButton(rail, "icon-settings", T.settings, function()
		db.page = (db.page == "settings") and "gear" or "settings"; refresh()
	end)
	frame.navSettings:SetPoint("TOPLEFT", frame.navGear, "BOTTOMLEFT", 0, -6)
	local specTitle = label(rail, FONT_MONO, 10, C.meta)
	specTitle:SetPoint("TOPLEFT", frame.navSettings, "BOTTOMLEFT", 10, -16)
	specTitle:SetText(upper(T.spec))
	frame.railSpec = {}
	for i = 1, 3 do
		local b = CreateFrame("Button", nil, rail)
		b:SetSize(SIDE - 20, 24)
		b:SetPoint("TOPLEFT", specTitle, "BOTTOMLEFT", -10, -4 - (i - 1) * 26)
		b.bar = solid(b, "ARTWORK", rgb(C.gold)); b.bar:SetSize(3, 15); b.bar:SetPoint("LEFT", 0, 0)
		b.text = label(b, FONT_TEXT, 15, C.faded); b.text:SetPoint("LEFT", 12, 1)
		b.role = label(b, FONT_MONO, 9.5, C.meta, "RIGHT"); b.role:SetPoint("RIGHT", -4, 0)
		function b:SetSpec(e, on)
			self.key = e.key
			self.text:SetText(loc(e)); self.text:SetTextColor(rgb(on and C.ink or C.faded))
			self.role:SetText(upper(T.role[e.role] or e.role))
			self.bar:SetShown(on)
		end
		b:SetScript("OnClick", manual(function()
			db.spec = b.key
			local _, cls = UnitClass("player")
			if db.class == cls then db.lastSpec = b.key end
			db.style, db.orient = nil, nil
		end))
		frame.railSpec[i] = b
	end
	local chip = CreateFrame("Frame", nil, rail)
	chip:SetSize(SIDE - 20, 44)
	chip:SetPoint("BOTTOMLEFT", 10, 10)
	panel(chip, { 0.075, 0.073, 0.069 }, C.edge, 8)
	local chipA = label(chip, FONT_BOLD, 13, C.ink); chipA:SetPoint("TOPLEFT", 10, -6); chipA:SetText(T.forever)
	local chipB = label(chip, FONT_TEXT, 11.5, C.meta); chipB:SetPoint("TOPLEFT", chipA, "BOTTOMLEFT", 0, -1)
	chipB:SetText(string.format(T.dataLine, ns.BUILD or ""))
	local still = rail:CreateTexture(nil, "ARTWORK")
	local sm = ns.MEDIA.still
	still:SetTexture(media("still")); still:SetTexCoord(0, sm.u, 0, sm.v)
	still:SetSize(132, 132 * sm.h / sm.w)
	still:SetPoint("BOTTOM", chip, "TOP", 0, 6)

	-- la draperie déborde de l'en-tête sur le rail, comme dans l'appli
	local drapeFrame = CreateFrame("Frame", nil, frame)
	drapeFrame:SetAllPoints()
	drapeFrame:SetFrameLevel(frame:GetFrameLevel() + 20)
	local drape = drapeFrame:CreateTexture(nil, "OVERLAY")
	local dm = ns.MEDIA.drape
	drape:SetTexture(media("drape")); drape:SetTexCoord(0, dm.u, 0, dm.v)
	drape:SetSize(dm.w * 0.92, dm.h * 0.92)
	drape:SetPoint("TOPLEFT", -6, 4)

	-- page « Équipement »
	local gear = CreateFrame("Frame", nil, frame)
	gear:SetPoint("TOPLEFT", SIDE + PAD, -(HEAD + 12))
	gear:SetSize(CW, H - HEAD - FOOT - 24)
	frame.gear = gear
	frame.orientBtn = {}
	for i = 1, 3 do
		frame.orientBtn[i] = tabButton(gear, "", function()
			local e = currentSpec().orients[i]
			if e then db.orient = e.key end
			refresh()
		end)
	end
	-- niveau (molette ou saisie) et style d'arme (liste)
	local lvlBox = CreateFrame("EditBox", nil, gear)
	lvlBox:SetSize(40, 26)
	lvlBox:SetPoint("TOPRIGHT", 0, 0)
	panel(lvlBox, C.field, C.edge, 6)
	setFont(lvlBox, FONT_MONO, 14)
	lvlBox:SetJustifyH("CENTER")
	lvlBox:SetTextColor(rgb(C.ink))
	lvlBox:SetAutoFocus(false); lvlBox:SetNumeric(true); lvlBox:SetMaxLetters(2)
	local function setLevel(n) db.auto = false; db.level = math.min(60, math.max(1, n)); refresh() end
	lvlBox:SetScript("OnEnterPressed", function(self) local n = tonumber(self:GetText()); self:ClearFocus(); if n then setLevel(n) else refresh() end end)
	lvlBox:SetScript("OnEscapePressed", function(self) self:ClearFocus(); refresh() end)
	lvlBox:EnableMouseWheel(true)
	lvlBox:SetScript("OnMouseWheel", function(_, d) setLevel(db.level + (d > 0 and 1 or -1)) end)
	frame.barLevel = lvlBox
	local lvlLabel = label(gear, FONT_TEXT, 13, C.faded, "RIGHT")
	lvlLabel:SetPoint("RIGHT", lvlBox, "LEFT", -6, 0)
	lvlLabel:SetText(T.level)

	local drop = plateButton(gear, "", 150, 26, function()
		frame.styleMenu:SetShown(not frame.styleMenu:IsShown())
	end)
	drop:SetPoint("RIGHT", lvlLabel, "LEFT", -14, 0)
	drop.text:ClearAllPoints(); drop.text:SetPoint("CENTER", -7, 1)
	local arrow = drop:CreateTexture(nil, "OVERLAY")
	arrow:SetTexture(media("arrow")); arrow:SetSize(12, 12)
	arrow:SetPoint("LEFT", drop.text, "RIGHT", 4, -1)
	arrow:SetVertexColor(rgb(C.ink))
	frame.styleDrop = drop
	local menu = CreateFrame("Frame", nil, gear)
	menu:SetFrameLevel(gear:GetFrameLevel() + 30)
	menu:SetPoint("TOPLEFT", drop, "BOTTOMLEFT", 0, -4)
	menu:SetSize(150, 5 * 26 + 8)
	panel(menu, C.head, C.edge, 8)
	menu:Hide()
	frame.styleMenu = menu
	menu.items = {}
	for i = 1, 5 do
		local it = CreateFrame("Button", nil, menu)
		it:SetSize(142, 24)
		it:SetPoint("TOPLEFT", 4, -4 - (i - 1) * 26)
		it.hl = rounded(it, "round-fill", "BACKGROUND", 6); it.hl:Tint(rgb(C.rowHover)); it.hl:SetShown(false)
		it.text = label(it, FONT_TEXT, 14, C.ink); it.text:SetPoint("LEFT", 8, 1)
		it:SetScript("OnEnter", function(self) self.hl:SetShown(true) end)
		it:SetScript("OnLeave", function(self) self.hl:SetShown(false) end)
		it:SetScript("OnClick", function()
			local e = currentSpec().styles[i]
			if e then db.style = e.key end
			refresh()
		end)
		menu.items[i] = it
	end
	menu:SetScript("OnShow", function(self)
		local styles = currentSpec().styles
		for i, it in ipairs(self.items) do
			local e = styles[i]
			if e then it.text:SetText(loc(e)); it.text:SetTextColor(rgb(e.key == db.style and C.gold or C.ink)); it:Show() else it:Hide() end
		end
		self:SetHeight(#styles * 26 + 8)
	end)

	-- personnage au centre
	local stage = CreateFrame("Frame", nil, gear)
	stage:SetPoint("TOPLEFT", COL_W + 10, -GRID_Y)
	stage:SetSize(MODEL_W, 8 * PITCH - 6)
	panel(stage, { 0.106, 0.098, 0.086 }, C.rowEdge, 10)
	local okm, model = pcall(CreateFrame, "PlayerModel", nil, stage)
	if okm and model then
		model:SetPoint("TOPLEFT", 4, -4)
		model:SetPoint("BOTTOMRIGHT", -4, 52)
		frame.model = model
		pcall(function() model:SetUnit("player") end)
	end
	frame.count = label(stage, FONT_TITLE, 24, C.gold, "CENTER")
	frame.count:SetPoint("BOTTOM", 0, 26)
	frame.countNote = label(stage, FONT_TEXT, 12, C.meta, "CENTER")
	frame.countNote:SetPoint("BOTTOM", 0, 10)
	frame.countNote:SetText(T.atBest)
	local over = CreateFrame("Frame", nil, stage)   -- au-dessus du modèle 3D, sinon la tête cache la note
	over:SetAllPoints()
	over:SetFrameLevel((model and okm and model:GetFrameLevel() or stage:GetFrameLevel()) + 2)
	frame.modelNote = label(over, FONT_TEXT, 11, C.meta, "CENTER")
	frame.modelNote:SetPoint("TOP", 0, -8)
	frame.weaponTitle = label(gear, FONT_MONO, 10, C.meta)
	frame.weaponTitle:SetPoint("TOPLEFT", 2, -(WEAPONS_Y - 16))
	frame.weaponTitle:SetText(upper(T.weapons))

	frame.slots = {}
	for _, def in ipairs(SLOTS) do
		local cell = makeSlot(gear, def)
		local side, row = def[6], def[7]
		if side == "L" then cell:SetPoint("TOPLEFT", 0, -(GRID_Y + (row - 1) * PITCH))
		elseif side == "R" then cell:SetPoint("TOPLEFT", COL_W + MODEL_W + 20, -(GRID_Y + (row - 1) * PITCH))
		else cell:SetPoint("TOPLEFT", (row - 1) * 184, -WEAPONS_Y) end
		frame.slots[def[1]] = cell
	end

	-- page « Paramètres »
	local st = CreateFrame("Frame", nil, frame)
	st:SetPoint("TOPLEFT", SIDE + PAD, -(HEAD + 16))
	st:SetSize(CW, H - HEAD - FOOT - 24)
	frame.settings = st
	local GUT = 86
	local function rowLabel(text, y)
		local s = label(st, FONT_BOLD, 14, C.faded)
		s:SetPoint("TOPLEFT", 0, y - 5)
		s:SetText(text)
	end
	rowLabel(T.mode, 0)
	frame.autoBtn = plateButton(st, "", 170, 26, function() db.auto = not db.auto; refresh() end)
	frame.autoBtn:SetPoint("TOPLEFT", GUT, 0)
	local autoHint = label(st, FONT_TEXT, 13, C.meta)
	autoHint:SetPoint("LEFT", frame.autoBtn, "RIGHT", 12, 0)
	autoHint:SetText(T.autoHint)

	rowLabel(T.class, -44)
	frame.classBtn = {}
	for i, cls in ipairs(CLASS_ORDER) do
		local b = plateButton(st, loc(ns.CLASS_INFO[cls]), 82, 26, manual(function()
			db.class = cls
			db.spec = ns.CLASS_INFO[cls].specs[1].key
			db.style, db.orient = nil, nil
		end))
		b.tint = CLASS_RGB[cls]
		b:Paint(false)
		local r, c = math.floor((i - 1) / 5), (i - 1) % 5
		b:SetPoint("TOPLEFT", GUT + c * 88, -44 - r * 32)
		frame.classBtn[cls] = b
	end

	rowLabel(T.spec, -120)
	frame.specBtn = {}
	for i = 1, 3 do
		local b = plateButton(st, "", 170, 26, manual(function()
			local e = ns.CLASS_INFO[db.class].specs[i]
			if e then
				db.spec = e.key
				local _, cls = UnitClass("player")
				if db.class == cls then db.lastSpec = e.key end
				db.style, db.orient = nil, nil
			end
		end))
		b:SetPoint("TOPLEFT", GUT + (i - 1) * 176, -120)
		frame.specBtn[i] = b
	end

	rowLabel(T.level, -164)
	local minus = plateButton(st, "-", 34, 26, manual(function() db.level = math.max(1, db.level - 1) end))
	minus:SetPoint("TOPLEFT", GUT, -164)
	local box = CreateFrame("EditBox", nil, st)
	box:SetSize(44, 26)
	box:SetPoint("LEFT", minus, "RIGHT", 6, 0)
	panel(box, C.field, C.edge, 6)
	setFont(box, FONT_MONO, 14)
	box:SetJustifyH("CENTER")
	box:SetTextColor(rgb(C.ink))
	box:SetAutoFocus(false); box:SetNumeric(true); box:SetMaxLetters(2)
	box:SetScript("OnEnterPressed", function(self)
		local n = tonumber(self:GetText())
		db.auto = false
		if n then db.level = math.min(60, math.max(1, n)) end
		self:ClearFocus()
		refresh()
	end)
	box:SetScript("OnEscapePressed", function(self) self:ClearFocus(); refresh() end)
	frame.levelBox = box
	local plus = plateButton(st, "+", 34, 26, manual(function() db.level = math.min(60, db.level + 1) end))
	plus:SetPoint("LEFT", box, "RIGHT", 6, 0)

	rowLabel(T.style, -208)
	frame.styleBtn = {}
	for i = 1, 5 do -- jusqu'à 5 styles (Chasseur : 4, Chaman Élémentaire : 5)
		local b = plateButton(st, "", 128, 26, function()
			local e = currentSpec().styles[i]
			if e then db.style = e.key end
			refresh()
		end)
		local r, c = math.floor((i - 1) / 4), (i - 1) % 4
		b:SetPoint("TOPLEFT", GUT + c * 134, -208 - r * 32)
		frame.styleBtn[i] = b
	end
	frame.styleHint = label(st, FONT_TEXT, 13, C.meta)
	frame.styleHint:SetPoint("TOPLEFT", GUT + 4, -213)
	frame.styleHint:SetText(T.oneStyle)

	rowLabel(T.source, -284)
	frame.srcBtn = {}
	local srcs = { { "ALL", T.srcAll }, { "Q", T.srcQuest }, { "O", T.srcOther } }
	for i, sdef in ipairs(srcs) do
		local b = plateButton(st, sdef[2], 140, 26, function() db.source = sdef[1]; refresh() end)
		b:SetPoint("TOPLEFT", GUT + (i - 1) * 146, -284)
		frame.srcBtn[sdef[1]] = b
	end

	-- barre d'état
	local foot = solid(frame, "BACKGROUND", 0.071, 0.071, 0.067, 1)
	foot:SetPoint("BOTTOMLEFT"); foot:SetPoint("BOTTOMRIGHT"); foot:SetHeight(FOOT)
	local footLine = solid(frame, "BORDER", 0, 0, 0, 1)
	footLine:SetPoint("BOTTOMLEFT", 0, FOOT); footLine:SetPoint("BOTTOMRIGHT", 0, FOOT); footLine:SetHeight(1)
	local fdot = frame:CreateTexture(nil, "ARTWORK")
	fdot:SetTexture(media("dot")); fdot:SetSize(9, 9); fdot:SetVertexColor(rgb(C.gold))
	fdot:SetPoint("BOTTOMLEFT", 16, (FOOT - 9) / 2)
	local hint = label(frame, FONT_TEXT, 13, C.faded)
	hint:SetPoint("LEFT", fdot, "RIGHT", 8, 1)
	hint:SetText(T.hint)
	local verPill = CreateFrame("Frame", nil, frame)
	verPill:SetSize(110, 22)
	verPill:SetPoint("BOTTOMRIGHT", -14, (FOOT - 22) / 2)
	panel(verPill, C.field, C.edge, 6)
	local verPillText = label(verPill, FONT_MONO, 11, C.ink, "CENTER")
	verPillText:SetPoint("CENTER")
	verPillText:SetText("5emeBIS " .. (verText:GetText() or ""):gsub("^v", ""))
	local test = CreateFrame("Frame", nil, frame)
	test:SetSize(110, 22)
	test:SetPoint("RIGHT", verPill, "LEFT", -8, 0)
	panel(test, { 0.165, 0.094, 0.024 }, { 0.353, 0.204, 0.063 }, 6)
	local testText = label(test, FONT_BOLD, 12, { 1, 0.604, 0.149 }, "CENTER")
	testText:SetPoint("CENTER", 0, 1)
	testText:SetText(T.test)
	test:SetWidth((testText:GetStringWidth() or 90) + 18)

	frame:SetScript("OnShow", function()
		if frame.model then pcall(function() frame.model:SetUnit("player") end) end
		refresh()
	end)
	frame:Hide()
end

local function open(keepManual)
	if not frame then build() end
	-- à chaque ouverture, on se recale sur le personnage (classe, niveau, spé), sauf demande explicite (/bis 40)
	if not keepManual then db.auto = true end
	if db.auto then applyAuto() end
	frame:Show()
	refresh()
end

----------------------------------------------------------------------
-- Initialisation
----------------------------------------------------------------------
local ev = CreateFrame("Frame")
ev:RegisterEvent("ADDON_LOADED")
ev:RegisterEvent("PLAYER_LOGIN")
ev:RegisterEvent("PLAYER_LEVEL_UP")
pcall(ev.RegisterEvent, ev, "CHARACTER_POINTS_CHANGED")
pcall(ev.RegisterEvent, ev, "PLAYER_TALENT_UPDATE")
pcall(ev.RegisterEvent, ev, "ACTIVE_PLAYER_SPECIALIZATION_CHANGED")
pcall(ev.RegisterEvent, ev, "TRAIT_CONFIG_UPDATED")
ev:RegisterEvent("GET_ITEM_INFO_RECEIVED")
local pending
local function later(fn)
	if pending then return end
	pending = true
	C_Timer.After(0.4, function() pending = false; fn() end)
end
ev:SetScript("OnEvent", function(self, event, arg1)
	if event == "ADDON_LOADED" and arg1 == ADDON then
		CyclopBiSDB = CyclopBiSDB or {}
		db = CyclopBiSDB
	elseif event == "PLAYER_LOGIN" then
		if db.auto == nil then db.auto = true end
		local _, cls = UnitClass("player")
		if db.class == nil or not ns.CLASS_INFO[db.class] then db.class = ns.CLASS_INFO[cls] and cls or "WARRIOR" end
		if not db.spec then db.spec = ns.CLASS_INFO[db.class].specs[1].key end
		db.level = db.level or UnitLevel("player") or 1
		db.source = db.source or "ALL"
		db.style = db.style or ns.CLASS_INFO[db.class].specs[1].styles[1].key
		db.orient = db.orient or "MAIN"
		if db.dataBuild ~= ns.BUILD then
			-- nouvelles données (styles renommés) : on repart du style et de la priorité recommandés
			db.style, db.orient, db.dataBuild = nil, nil, ns.BUILD
		end
		if db.auto then applyAuto() end
	elseif event == "GET_ITEM_INFO_RECEIVED" then
		if frame and frame:IsShown() then later(function() refresh(true) end) end
	elseif event == "PLAYER_LEVEL_UP" or event == "CHARACTER_POINTS_CHANGED"
		or event == "PLAYER_TALENT_UPDATE" or event == "ACTIVE_PLAYER_SPECIALIZATION_CHANGED"
		or event == "TRAIT_CONFIG_UPDATED" then
		if db and db.auto then applyAuto() end
		if frame and frame:IsShown() then later(refresh) end
	end
end)

SLASH_CYCLOPBIS1 = "/bis"
SLASH_CYCLOPBIS2 = "/5bis"
SLASH_CYCLOPBIS3 = "/cyclopbis"
SlashCmdList["CYCLOPBIS"] = function(msg)
	msg = (msg or ""):lower()
	local n = tonumber(msg:match("^(%d+)$"))
	local sc = tonumber(msg:match("^scale%s+([%d.]+)$"))
	if n then
		db.auto = false
		db.level = math.min(60, math.max(1, n))
		open(true)
	elseif sc then
		db.scale = math.min(1.5, math.max(0.5, sc))
		if frame then frame:SetScale(db.scale) end
	elseif msg == "reset" then
		db.pos = nil
		if frame then frame:ClearAllPoints(); frame:SetPoint("CENTER") end
	elseif msg == "moi" or msg == "auto" then
		db.auto = true
		db.style, db.orient = nil, nil
		open()
	else
		if not frame then build() end
		if frame:IsShown() then frame:Hide() else open() end
	end
end
