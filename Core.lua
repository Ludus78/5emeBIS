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

local factionCode
local function playerFaction()
	if factionCode == nil then
		local f = UnitFactionGroup and UnitFactionGroup("player")
		factionCode = (f == "Horde" and "H") or (f == "Alliance" and "A") or ""
	end
	return factionCode
end

local function variantKey() return db.style .. "_" .. db.orient end

-- Meilleurs objets d'un emplacement pour (classe, spé, style/orientation, niveau, source), triés par score.
local function pick(group, source)
	local v = ns.BIS[db.class] and ns.BIS[db.class][db.spec] and ns.BIS[db.class][db.spec][variantKey()]
	local list = v and v[group]
	if not list then return nil end
	local fac, level = playerFaction(), db.level
	local function usable(e)
		return e[2] <= level and not (e[1] == "Q" and e[7] ~= "" and e[7] ~= fac and fac ~= "")
	end
	-- source "O" : butin dont on connaît l'origine ; à défaut (rien de connu à ce niveau) des objets d'origine inconnue ("U")
	local function collect(kind, topKinds)
		local best, seen, top = {}, {}, 0
		for _, e in ipairs(list) do
			if topKinds[e[1]] and usable(e) and e[3] > top then top = e[3] end
		end
		local floor = top * 0.4 -- on ignore ce qui est très en dessous du meilleur objet portable à ce niveau
		for _, e in ipairs(list) do
			if e[1] == kind and usable(e) and e[3] >= floor and not seen[e[4]] then
				seen[e[4]] = true
				best[#best + 1] = e
			end
		end
		table.sort(best, function(a, b) return a[3] > b[3] end)
		return best
	end
	if source == "Q" then return collect("Q", { Q = true, O = true }) end
	local known = collect("O", { Q = true, O = true })
	if #known > 0 then return known end
	return collect("U", { U = true })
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
-- Petits éléments d'interface (plats, sombres)
----------------------------------------------------------------------
local FONT = STANDARD_TEXT_FONT

local function solid(parent, layer, r, g, b, a)
	local t = parent:CreateTexture(nil, layer or "BACKGROUND")
	t:SetColorTexture(r, g, b, a or 1)
	return t
end

local function border(f, r, g, b, a)
	local function line(p1, p2, w, h)
		local t = solid(f, "BORDER", r, g, b, a)
		t:SetPoint(p1, f, p1, 0, 0)
		t:SetPoint(p2, f, p2, 0, 0)
		if w then t:SetWidth(w) end
		if h then t:SetHeight(h) end
	end
	line("TOPLEFT", "TOPRIGHT", nil, 1)
	line("BOTTOMLEFT", "BOTTOMRIGHT", nil, 1)
	line("TOPLEFT", "BOTTOMLEFT", 1, nil)
	line("TOPRIGHT", "BOTTOMRIGHT", 1, nil)
end

local function label(parent, size, r, g, b, justify)
	local s = parent:CreateFontString(nil, "OVERLAY")
	s:SetFont(FONT, size, "")
	s:SetTextColor(r or 1, g or 1, b or 1)
	s:SetJustifyH(justify or "LEFT")
	return s
end

-- Bouton plat ; btn:SetActive(true) le met en or ; btn.tint colore le texte (classes)
local function flatButton(parent, text, w, h, onClick)
	local b = CreateFrame("Button", nil, parent)
	b:SetSize(w, h or 22)
	b.bg = solid(b, "BACKGROUND", 0.13, 0.13, 0.16, 1)
	b.bg:SetAllPoints()
	border(b, 0.28, 0.28, 0.33, 1)
	b.text = label(b, 12, 0.85, 0.85, 0.85, "CENTER")
	b.text:SetPoint("CENTER", 0, 0)
	b.text:SetText(text)
	b.active = false
	function b:Paint(hover)
		if self.active then
			self.bg:SetColorTexture(0.42, 0.31, 0.04, 1)
			self.text:SetTextColor(1, 0.9, 0.5)
		else
			self.bg:SetColorTexture(hover and 0.2 or 0.13, hover and 0.2 or 0.13, hover and 0.25 or 0.16, 1)
			local c = self.tint or { 0.85, 0.85, 0.85 }
			self.text:SetTextColor(c[1], c[2], c[3])
		end
	end
	function b:SetActive(v) self.active = v and true or false; self:Paint(false) end
	function b:SetLabel(s) self.text:SetText(s) end
	b:SetScript("OnEnter", function(self) self:Paint(true) end)
	b:SetScript("OnLeave", function(self) self:Paint(false) end)
	b:SetScript("OnClick", onClick)
	return b
end

local function getItemInfo(id)
	if C_Item and C_Item.GetItemInfo then return C_Item.GetItemInfo(id) end
	if GetItemInfo then return GetItemInfo(id) end
end

local function iconPath(id)
	local it = ns.ITEMS[id]
	if it and type(it[2]) == "number" then return it[2] end -- identifiant de fichier du client : marche pour tous les objets
	if it and it[2] and it[2] ~= "" then return "Interface\\Icons\\" .. it[2] end
	local icon = (C_Item and C_Item.GetItemIconByID and C_Item.GetItemIconByID(id)) or (GetItemIcon and GetItemIcon(id))
	return icon or "Interface\\Icons\\INV_Misc_QuestionMark"
end

local function itemInfo(id)
	local it = ns.ITEMS[id] or {}
	local name, link, quality = getItemInfo(id)
	return name or it[1] or ("[" .. id .. "]"), quality or it[3] or 1, link
end

-- Sources de butin d'un objet : { {boss, lieu, pourcentage}, ... } (la meilleure en premier)
local function sourcesOf(id)
	local it = ns.ITEMS[id]
	local raw = it and it[5]
	if not raw or raw == "" then return nil end
	local out = {}
	for part in raw:gmatch("[^;]+") do
		local boss, place, pct = part:match("^([^|]*)|([^|]*)|(.*)$")
		if boss then out[#out + 1] = { boss, place, tonumber(pct) } end
	end
	return #out > 0 and out or nil
end

local function pctText(p)
	if not p or p <= 0 then return "" end
	if p >= 10 then return string.format(" · %d %%", math.floor(p + 0.5)) end
	return string.format(" · %.1f %%", p)
end

local function showTip(self)
	local e = self.entry
	if not e then return end
	local id = e[4]
	GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
	local cached = getItemInfo(id)
	if cached then
		GameTooltip:SetHyperlink("item:" .. id)
	else
		-- l'objet n'est pas encore connu du client : on affiche ce qu'on a en base
		local name, quality = itemInfo(id)
		local c = QUALITY_RGB[quality] or QUALITY_RGB[1]
		GameTooltip:AddLine(name, c[1], c[2], c[3])
		local it = ns.ITEMS[id]
		if it and it[4] then
			local lvl, kind, stats = it[4]:match("^([^|]*)|([^|]*)|(.*)$")
			if lvl and lvl ~= "" then GameTooltip:AddLine(lvl, 1, 1, 1) end
			if kind and kind ~= "" then GameTooltip:AddLine(kind, 0.8, 0.8, 0.8) end
			if stats and stats ~= "" then GameTooltip:AddLine(stats, 0.12, 1, 0, true) end
		end
	end
	GameTooltip:AddLine(" ")
	if e[1] == "Q" then
		GameTooltip:AddLine("Où l'obtenir : récompense de quête", GOLD[1], GOLD[2], GOLD[3])
		GameTooltip:AddLine(e[5] .. "  (à partir du niveau " .. e[2] .. ")", 1, 1, 1, true)
	else
		local src = sourcesOf(id)
		if src then
			GameTooltip:AddLine("Où l'obtenir : butin", 0.6, 0.82, 1)
			for k = 1, math.min(#src, 5) do
				local s = src[k]
				GameTooltip:AddLine(s[1] .. (s[2] ~= "" and ("  (" .. s[2] .. ")") or "") .. pctText(s[3]), 1, 1, 1, true)
			end
			if #src > 5 then GameTooltip:AddLine("… et " .. (#src - 5) .. " autre(s)", 0.6, 0.6, 0.6) end
		else
			GameTooltip:AddLine("Où l'obtenir : source inconnue (artisanat, vendeur ou butin non répertorié)", 0.7, 0.7, 0.7, true)
		end
	end
	GameTooltip:AddLine("Score pour cette spé : " .. e[3], 0.5, 0.8, 1)
	local alt = self.alt
	if alt then
		local aname = itemInfo(alt[4])
		GameTooltip:AddLine(" ")
		GameTooltip:AddLine((alt[1] == "Q" and "Autre option (quête) : " or "Autre option (butin) : ") .. aname .. "  (" .. alt[3] .. ")", 0.8, 0.8, 0.8, true)
	end
	GameTooltip:Show()
end

----------------------------------------------------------------------
-- Fenêtre : le personnage au centre, une case par emplacement
----------------------------------------------------------------------
local frame
local W = 760
local ICON, PITCH = 40, 50
local TEXTW = 190
local HEAD_H, PRIO_H, SET_H = 34, 36, 148
local LX, RX = 196, 500                 -- x de l'icône : colonne gauche / droite (dans « body »)
local MODEL_X, MODEL_W = 248, 240
local BODY_H = 8 * PITCH + 80

-- { clé de case, groupe de données, rang, libellé, texture de case vide, colonne (L/R/W = armes), ligne }
local SLOTS = {
	{ "head", "head", 1, "Tête", "Head", "L", 1 }, { "neck", "neck", 1, "Cou", "Neck", "L", 2 },
	{ "shoulder", "shoulder", 1, "Épaules", "Shoulder", "L", 3 }, { "back", "back", 1, "Dos", "Back", "L", 4 },
	{ "chest", "chest", 1, "Torse", "Chest", "L", 5 }, { "wrist", "wrist", 1, "Poignets", "Wrists", "L", 6 },
	{ "hands", "hands", 1, "Mains", "Hands", "R", 1 }, { "waist", "waist", 1, "Taille", "Waist", "R", 2 },
	{ "legs", "legs", 1, "Jambes", "Legs", "R", 3 }, { "feet", "feet", 1, "Pieds", "Feet", "R", 4 },
	{ "ring1", "ring", 1, "Doigt", "Finger", "R", 5 }, { "ring2", "ring", 2, "Doigt", "Finger", "R", 6 },
	{ "trinket1", "trinket", 1, "Bijou", "Trinket", "R", 7 }, { "trinket2", "trinket", 2, "Bijou", "Trinket", "R", 8 },
	{ "mainhand", "mainhand", 1, "Une main", "MainHand", "W", 1 }, { "offhand", "offhand", 1, "Main gauche", "SecondaryHand", "W", 2 },
	{ "twohand", "twohand", 1, "Deux mains", "MainHand", "W", 3 }, { "ranged", "ranged", 1, "Distance", "Ranged", "W", 4 },
}

local function makeSlot(parent, def)
	local side = def[6]
	local b = CreateFrame("Button", nil, parent)
	b:SetSize(side == "W" and 180 or (ICON + TEXTW + 6), ICON)
	b.icon = b:CreateTexture(nil, "ARTWORK")
	b.icon:SetSize(ICON, ICON)
	b.iconBorder = solid(b, "BORDER", 0.25, 0.25, 0.3, 1)
	b.iconBorder:SetPoint("TOPLEFT", b.icon, -1, 1)
	b.iconBorder:SetPoint("BOTTOMRIGHT", b.icon, 1, -1)
	b.badge = label(b, 10, 1, 1, 1, "CENTER")
	b.badge:SetPoint("BOTTOMRIGHT", b.icon, "BOTTOMRIGHT", -2, 2)
	b.slotName = label(b, 10, 0.45, 0.45, 0.5)
	b.text = label(b, 12, 1, 1, 1)
	b.sub = label(b, 10, 0.62, 0.62, 0.66)
	local tw = (side == "W") and 134 or TEXTW
	b.text:SetWidth(tw); b.sub:SetWidth(tw); b.slotName:SetWidth(tw)
	if b.text.SetWordWrap then b.text:SetWordWrap(false); b.sub:SetWordWrap(false) end
	if side == "L" then
		b.icon:SetPoint("RIGHT", 0, 0)
		b.text:SetPoint("TOPRIGHT", b.icon, "TOPLEFT", -7, 2); b.text:SetJustifyH("RIGHT")
		b.sub:SetPoint("TOPRIGHT", b.text, "BOTTOMRIGHT", 0, -2); b.sub:SetJustifyH("RIGHT")
		b.slotName:SetPoint("BOTTOMRIGHT", b.icon, "BOTTOMLEFT", -7, 0); b.slotName:SetJustifyH("RIGHT")
	else
		b.icon:SetPoint("LEFT", 0, 0)
		b.text:SetPoint("TOPLEFT", b.icon, "TOPRIGHT", 7, 2); b.text:SetJustifyH("LEFT")
		b.sub:SetPoint("TOPLEFT", b.text, "BOTTOMLEFT", 0, -2); b.sub:SetJustifyH("LEFT")
		b.slotName:SetPoint("BOTTOMLEFT", b.icon, "BOTTOMRIGHT", 7, 0)
	end
	b.hl = solid(b, "HIGHLIGHT", 1, 1, 1, 0.08)
	b.hl:SetAllPoints(b.icon)
	b:SetScript("OnEnter", showTip)
	b:SetScript("OnLeave", function() GameTooltip:Hide() end)
	b:SetScript("OnClick", function(self)
		if not self.entry or not (IsModifiedClick and IsModifiedClick("CHATLINK")) then return end
		local id = self.entry[4]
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

-- Meilleur objet d'un emplacement selon le filtre de source, et la meilleure option de l'autre source
local function bestFor(group, rank)
	local s = db.source
	local q = (s ~= "O") and pick(group, "Q") or nil
	local o = (s ~= "Q") and pick(group, "O") or nil
	if s == "Q" then return q and q[rank], nil end
	if s == "O" then return o and o[rank], nil end
	local merged, seen = {}, {}
	for _, l in ipairs({ q or {}, o or {} }) do
		for _, e in ipairs(l) do
			if not seen[e[4]] then seen[e[4]] = true; merged[#merged + 1] = e end
		end
	end
	table.sort(merged, function(a, b) return a[3] > b[3] end)
	local e = merged[rank]
	if not e then return nil, nil end
	local other = (e[1] == "Q") and o or q
	return e, other and other[rank]
end

-- Ligne sous le nom : d'où vient l'objet
local function whereText(e)
	if e[1] == "Q" then
		return "|cffffd100Quête|r " .. e[5]
	end
	local src = sourcesOf(e[4])
	if src then
		local s = src[1]
		local more = #src > 1 and (" +" .. (#src - 1)) or ""
		return "|cff9bd1ff" .. s[1] .. "|r" .. (s[2] ~= "" and (" · " .. s[2]) or "") .. pctText(s[3]) .. more
	end
	return "Source inconnue"
end

local function layout()
	-- le contenu descend si le panneau des paramètres est ouvert
	local top = HEAD_H + PRIO_H + (db.settingsOpen and (SET_H + 8) or 0)
	frame.settings:SetShown(db.settingsOpen and true or false)
	frame.body:ClearAllPoints()
	frame.body:SetPoint("TOPLEFT", frame, "TOPLEFT", 12, -top)
	frame:SetHeight(top + BODY_H + 26)
end

local function refresh()
	if not frame or not frame:IsShown() then return end
	local s = db
	if s.auto then applyAuto() end
	local info = ns.CLASS_INFO[s.class]
	local sp = currentSpec()
	s.spec = sp.key
	if not has(sp.styles, s.style) then s.style = sp.styles[1].key end
	if not has(sp.orients, s.orient) then s.orient = sp.orients[1].key end
	layout()

	-- paramètres
	frame.autoBtn:SetActive(s.auto)
	frame.autoBtn:SetLabel(s.auto and "Automatique : oui" or "Automatique : non")
	for cls, btn in pairs(frame.classBtn) do btn:SetActive(cls == s.class) end
	for i, btn in ipairs(frame.specBtn) do
		local e = info.specs[i]
		if e then btn:SetLabel(e.fr); btn:SetActive(e.key == s.spec); btn:Show() else btn:Hide() end
	end
	local multiStyle = #sp.styles > 1
	for i, btn in ipairs(frame.styleBtn) do
		local e = sp.styles[i]
		if e and multiStyle then btn:SetLabel(e.fr); btn:SetActive(e.key == s.style); btn:Show() else btn:Hide() end
	end
	frame.styleHint:SetShown(not multiStyle)
	for key, btn in pairs(frame.srcBtn) do btn:SetActive(key == s.source) end
	frame.levelBox:SetText(tostring(s.level))
	-- priorité (toujours visible)
	for i, btn in ipairs(frame.orientBtn) do
		local e = sp.orients[i]
		if e then btn:SetLabel(e.fr); btn:SetActive(e.key == s.orient); btn:Show() else btn:Hide() end
	end
	frame.gearBtn:SetActive(s.settingsOpen)

	local owned = equippedSet()
	local anyWeapon = false
	for _, def in ipairs(SLOTS) do
		local cell = frame.slots[def[1]]
		local e, alt = bestFor(def[2], def[3])
		cell.entry, cell.alt = e, alt
		cell.slotName:SetText(def[4])
		if e then
			local iname, quality = itemInfo(e[4])
			local qc = QUALITY_RGB[quality] or QUALITY_RGB[1]
			cell.icon:SetTexture(iconPath(e[4]))
			cell.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
			cell.icon:SetVertexColor(1, 1, 1)
			cell.iconBorder:SetColorTexture(qc[1], qc[2], qc[3], 1)
			cell.text:SetTextColor(qc[1], qc[2], qc[3])
			cell.text:SetText(iname .. (owned[e[4]] and " |cff00ff00(équipé)|r" or ""))
			cell.sub:SetText(whereText(e))
			cell.badge:SetText(e[1] == "Q" and "|cffffd100Q|r" or "|cff9bd1ffB|r")
			cell.badge:SetShown(s.source == "ALL")
			cell:Show()
			if C_Item and C_Item.RequestLoadItemDataByID then C_Item.RequestLoadItemDataByID(e[4]) end
			if def[6] == "W" then anyWeapon = true end
		else
			cell.icon:SetTexture("Interface\\PaperDoll\\UI-PaperDoll-Slot-" .. def[5])
			cell.icon:SetTexCoord(0, 1, 0, 1)
			cell.icon:SetVertexColor(0.5, 0.5, 0.5)
			cell.iconBorder:SetColorTexture(0.2, 0.2, 0.24, 1)
			cell.text:SetText("")
			cell.sub:SetText("")
			cell.badge:SetText("")
			if def[6] == "W" then cell:Hide() else cell:Show() end
		end
	end
	-- les cases d'armes sont rangées de gauche à droite, sans trou
	local col = 0
	for _, def in ipairs(SLOTS) do
		if def[6] == "W" then
			local cell = frame.slots[def[1]]
			if cell.entry then
				cell:ClearAllPoints()
				cell:SetPoint("TOPLEFT", frame.body, "TOPLEFT", col * 184, -(8 * PITCH + 20))
				col = col + 1
			end
		end
	end
	frame.weaponTitle:SetShown(anyWeapon)

	local c = CLASS_RGB[s.class]
	frame.summary:SetTextColor(c[1], c[2], c[3])
	local txt = info.fr .. " · " .. sp.fr
	for _, e in ipairs(sp.styles) do if e.key == s.style and multiStyle then txt = txt .. " · " .. e.fr end end
	frame.summary:SetText(txt .. " · niveau " .. s.level)
	local _, myClass = UnitClass("player")
	frame.modelNote:SetText(s.class == myClass and "" or "Aperçu : ton personnage")
end

-- un réglage fait à la main coupe l'automatique
local function manual(fn)
	return function(...)
		db.auto = false
		fn(...)
		refresh()
	end
end

local function build()
	frame = CreateFrame("Frame", "CyclopBiSFrame", UIParent)
	frame:SetSize(W, 600)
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
	frame.bg = solid(frame, "BACKGROUND", 0.07, 0.07, 0.09, 0.97)
	frame.bg:SetAllPoints()
	border(frame, 0.45, 0.35, 0.1, 1)
	local scale = db.scale
	if not scale then
		local h = UIParent.GetHeight and UIParent:GetHeight() or 768
		local full = HEAD_H + PRIO_H + SET_H + 8 + BODY_H + 26
		scale = math.min(1, math.max(0.6, (h - 40) / full))
	end
	frame:SetScale(scale)
	local pos = db.pos
	if pos then frame:SetPoint(pos[1], UIParent, pos[2], pos[3], pos[4]) else frame:SetPoint("CENTER") end
	tinsert(UISpecialFrames, "CyclopBiSFrame")

	-- en-tête
	local head = solid(frame, "BACKGROUND", 0.12, 0.1, 0.05, 1)
	head:SetPoint("TOPLEFT"); head:SetPoint("TOPRIGHT"); head:SetHeight(HEAD_H)
	local title = label(frame, 16, GOLD[1], GOLD[2], GOLD[3])
	title:SetPoint("LEFT", head, "LEFT", 14, 0)
	title:SetText("5EME BIS")
	frame.summary = label(frame, 13, 1, 1, 1, "LEFT")
	frame.summary:SetPoint("LEFT", head, "LEFT", 110, 0)
	local close = flatButton(frame, "X", 24, 22, function() frame:Hide() end)
	close:SetPoint("TOPRIGHT", -8, -6)
	frame.gearBtn = flatButton(frame, "Paramètres", 96, 22, function()
		db.settingsOpen = not db.settingsOpen
		refresh()
	end)
	frame.gearBtn:SetPoint("RIGHT", close, "LEFT", -8, 0)

	-- priorité : toujours visible, c'est le réglage qu'on change le plus (DPS / Survie / HC)
	local prioLabel = label(frame, 11, 0.55, 0.55, 0.6)
	prioLabel:SetPoint("TOPLEFT", 14, -(HEAD_H + 10))
	prioLabel:SetText("Priorité")
	frame.orientBtn = {}
	for i = 1, 3 do
		local b = flatButton(frame, "", 120, 22, function()
			local e = currentSpec().orients[i]
			if e then db.orient = e.key end
			refresh()
		end)
		b:SetPoint("TOPLEFT", 74 + (i - 1) * 124, -(HEAD_H + 6))
		frame.orientBtn[i] = b
	end
	local hint = label(frame, 10, 0.45, 0.45, 0.5, "RIGHT")
	hint:SetPoint("TOPRIGHT", -14, -(HEAD_H + 11))
	hint:SetText("Passe la souris : où l'obtenir · Maj+clic : lien")

	-- panneau des paramètres (fermé par défaut)
	local st = CreateFrame("Frame", nil, frame)
	st:SetPoint("TOPLEFT", 0, -(HEAD_H + PRIO_H))
	st:SetSize(W, SET_H)
	local stbg = solid(st, "BACKGROUND", 0.1, 0.1, 0.13, 1)
	stbg:SetAllPoints()
	frame.settings = st
	local function rowLabel(text, y)
		local s = label(st, 11, 0.55, 0.55, 0.6)
		s:SetPoint("TOPLEFT", 14, y - 5)
		s:SetText(text)
	end
	local GUT = 84

	rowLabel("Mode", -8)
	frame.autoBtn = flatButton(st, "", 160, 22, function()
		db.auto = not db.auto
		refresh()
	end)
	frame.autoBtn:SetPoint("TOPLEFT", GUT, -8)
	local autoHint = label(st, 10, 0.5, 0.5, 0.55)
	autoHint:SetPoint("LEFT", frame.autoBtn, "RIGHT", 10, 0)
	autoHint:SetText("Classe, niveau et spé (d'après tes talents) détectés tout seuls")

	rowLabel("Classe", -36)
	frame.classBtn = {}
	local x = GUT
	for _, cls in ipairs(CLASS_ORDER) do
		local b = flatButton(st, ns.CLASS_INFO[cls].fr, 72, 22, manual(function()
			db.class = cls
			db.spec = ns.CLASS_INFO[cls].specs[1].key
			db.style, db.orient = nil, nil
		end))
		b.tint = CLASS_RGB[cls]
		b:Paint(false)
		b:SetPoint("TOPLEFT", x, -36)
		frame.classBtn[cls] = b
		x = x + 75
	end

	rowLabel("Spé", -64)
	frame.specBtn = {}
	for i = 1, 3 do
		local b = flatButton(st, "", 160, 22, manual(function()
			local e = ns.CLASS_INFO[db.class].specs[i]
			if e then
				db.spec = e.key
				local _, cls = UnitClass("player")
				if db.class == cls then db.lastSpec = e.key end
				db.style, db.orient = nil, nil
			end
		end))
		b:SetPoint("TOPLEFT", GUT + (i - 1) * 164, -64)
		frame.specBtn[i] = b
	end
	local lvl = label(st, 11, 0.55, 0.55, 0.6)
	lvl:SetPoint("TOPLEFT", 596, -69)
	lvl:SetText("Niveau")
	local minus = flatButton(st, "-", 22, 22, manual(function() db.level = math.max(1, db.level - 1) end))
	minus:SetPoint("TOPLEFT", 640, -64)
	local box = CreateFrame("EditBox", nil, st)
	box:SetSize(32, 22)
	box:SetPoint("LEFT", minus, "RIGHT", 3, 0)
	box:SetFont(FONT, 13, "")
	box:SetJustifyH("CENTER")
	box:SetTextColor(1, 0.9, 0.5)
	box:SetAutoFocus(false)
	box:SetNumeric(true)
	box:SetMaxLetters(2)
	local boxBg = solid(box, "BACKGROUND", 0.04, 0.04, 0.05, 1)
	boxBg:SetAllPoints()
	border(box, 0.28, 0.28, 0.33, 1)
	box:SetScript("OnEnterPressed", function(self)
		local n = tonumber(self:GetText())
		db.auto = false
		if n then db.level = math.min(60, math.max(1, n)) end
		self:ClearFocus()
		refresh()
	end)
	box:SetScript("OnEscapePressed", function(self) self:ClearFocus(); refresh() end)
	frame.levelBox = box
	local plus = flatButton(st, "+", 22, 22, manual(function() db.level = math.min(60, db.level + 1) end))
	plus:SetPoint("LEFT", box, "RIGHT", 3, 0)

	rowLabel("Style", -92)
	frame.styleBtn = {}
	for i = 1, 3 do
		local b = flatButton(st, "", 160, 22, function()
			local e = currentSpec().styles[i]
			if e then db.style = e.key end
			refresh()
		end)
		b:SetPoint("TOPLEFT", GUT + (i - 1) * 164, -92)
		frame.styleBtn[i] = b
	end
	frame.styleHint = label(st, 11, 0.45, 0.45, 0.5)
	frame.styleHint:SetPoint("TOPLEFT", GUT + 4, -97)
	frame.styleHint:SetText("un seul style pour cette spé")

	rowLabel("Source", -120)
	frame.srcBtn = {}
	local srcs = { { "ALL", "Tout  (Q quête · B butin)" }, { "Q", "Quêtes" }, { "O", "Butin" } }
	for i, sdef in ipairs(srcs) do
		local b = flatButton(st, sdef[2], 160, 22, function() db.source = sdef[1]; refresh() end)
		b:SetPoint("TOPLEFT", GUT + (i - 1) * 164, -120)
		frame.srcBtn[sdef[1]] = b
	end

	-- zone du personnage
	frame.body = CreateFrame("Frame", nil, frame)
	frame.body:SetPoint("TOPLEFT", 12, -(HEAD_H + PRIO_H))
	frame.body:SetSize(W - 24, BODY_H)
	local stage = solid(frame.body, "BACKGROUND", 0.1, 0.1, 0.13, 1)
	stage:SetPoint("TOPLEFT", MODEL_X, 0)
	stage:SetSize(MODEL_W, 8 * PITCH - 10)
	local sb = CreateFrame("Frame", nil, frame.body)
	sb:SetPoint("TOPLEFT", MODEL_X, 0)
	sb:SetSize(MODEL_W, 8 * PITCH - 10)
	border(sb, 0.25, 0.2, 0.07, 1)
	local okm, model = pcall(CreateFrame, "PlayerModel", nil, frame.body)
	if okm and model then
		model:SetPoint("TOPLEFT", MODEL_X + 2, -2)
		model:SetSize(MODEL_W - 4, 8 * PITCH - 14)
		frame.model = model
		pcall(function() model:SetUnit("player") end)
	end
	frame.modelNote = label(frame.body, 10, 0.5, 0.5, 0.55, "CENTER")
	frame.modelNote:SetPoint("BOTTOM", sb, "BOTTOM", 0, 6)
	frame.weaponTitle = label(frame.body, 11, 0.55, 0.55, 0.6)
	frame.weaponTitle:SetPoint("TOPLEFT", 0, -(8 * PITCH + 2))
	frame.weaponTitle:SetText("Armes")

	frame.slots = {}
	for _, def in ipairs(SLOTS) do
		local cell = makeSlot(frame.body, def)
		local side, row = def[6], def[7]
		if side == "L" then cell:SetPoint("TOPLEFT", LX - (cell:GetWidth() - ICON), -(row - 1) * PITCH)
		elseif side == "R" then cell:SetPoint("TOPLEFT", RX, -(row - 1) * PITCH)
		else cell:SetPoint("TOPLEFT", (row - 1) * 184, -(8 * PITCH + 20)) end
		frame.slots[def[1]] = cell
	end

	local test = label(frame, 11, 1, 0.6, 0.15, "RIGHT")
	test:SetPoint("BOTTOMRIGHT", -14, 8)
	test:SetText("PHASE DE TEST")
	local testBg = solid(frame, "BACKGROUND", 0.35, 0.16, 0.0, 0.6)
	testBg:SetPoint("TOPLEFT", test, -6, 4)
	testBg:SetPoint("BOTTOMRIGHT", test, 6, -4)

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
		if db.auto then applyAuto() end
	elseif event == "GET_ITEM_INFO_RECEIVED" then
		if frame and frame:IsShown() then later(refresh) end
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
