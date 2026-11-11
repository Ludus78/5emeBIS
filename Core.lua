local ADDON, ns = ...
-- Le dossier s'appelle 5emeBIS ; la base de sauvegarde garde son ancien nom pour ne pas perdre les réglages.

local db
local CLASS_ORDER = { "WARRIOR", "PALADIN", "HUNTER", "ROGUE", "PRIEST", "SHAMAN", "MAGE", "WARLOCK", "DRUID" }
local CLASS_COLOR = {
	WARRIOR = "C79C6E", PALADIN = "F58CBA", HUNTER = "ABD473", ROGUE = "FFF569", PRIEST = "FFFFFF",
	SHAMAN = "0070DE", MAGE = "69CCF0", WARLOCK = "9482C9", DRUID = "FF7D0A",
}

-- Lignes affichées : emplacement de données, libellé, rang (1er ou 2e meilleur)
local ROWS = {
	{ "head", "Tête", 1 }, { "neck", "Cou", 1 }, { "shoulder", "Épaules", 1 }, { "back", "Dos", 1 },
	{ "chest", "Torse", 1 }, { "wrist", "Poignets", 1 }, { "hands", "Mains", 1 }, { "waist", "Taille", 1 },
	{ "legs", "Jambes", 1 }, { "feet", "Pieds", 1 },
	{ "ring", "Doigt", 1 }, { "ring", "Doigt", 2 },
	{ "trinket", "Bijou", 1 }, { "trinket", "Bijou", 2 },
	{ "mainhand", "Une main", 1 }, { "offhand", "Main gauche / bouclier", 1 },
	{ "twohand", "Deux mains", 1 }, { "ranged", "Distance", 1 },
}
-- emplacements d'inventaire à comparer pour la coche « équipé »
local INV_SLOTS = { 1, 2, 3, 15, 5, 9, 10, 6, 7, 8, 11, 12, 13, 14, 16, 17, 18 }

local factionCode
local function playerFaction()
	if factionCode == nil then
		local f = UnitFactionGroup and UnitFactionGroup("player")
		factionCode = (f == "Horde" and "H") or (f == "Alliance" and "A") or ""
	end
	return factionCode
end

-- Meilleurs objets d'un emplacement pour (classe, spé, niveau, source). Retourne une liste triée par score.
local function variantKey()
	return db.style .. "_" .. db.orient
end

local function pick(class, spec, group, level, source, n)
	local v = ns.BIS[class] and ns.BIS[class][spec] and ns.BIS[class][spec][variantKey()]
	local list = v and v[group]
	if not list then return nil end
	local fac = playerFaction()
	local best, seen = {}, {}
	local top = 0
	for _, e in ipairs(list) do
		if e[2] <= level and not (e[1] == "Q" and e[7] ~= "" and e[7] ~= fac and fac ~= "") then
			if e[3] > top then top = e[3] end
		end
	end
	-- on ignore ce qui est très en dessous du meilleur objet portable à ce niveau (toutes sources confondues)
	local floor = top * 0.4
	for _, e in ipairs(list) do
		if e[1] == source and e[2] <= level and e[3] >= floor
			and not (e[1] == "Q" and e[7] ~= "" and e[7] ~= fac and fac ~= "") then
			local id = e[4]
			if not seen[id] then
				seen[id] = true
				best[#best + 1] = e
			end
		end
	end
	table.sort(best, function(a, b) return a[3] > b[3] end)
	return best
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
-- Interface
----------------------------------------------------------------------
local frame
local W, ROWH = 640, 24
local COLX = { 92, 366 }

local function setBtn(btn, active)
	if active then btn:LockHighlight() else btn:UnlockHighlight() end
end

local function itemText(id)
	local name, link, quality
	if GetItemInfo then name, link, quality = GetItemInfo(id) end
	name = name or ns.NAMES[id] or ("[" .. id .. "]")
	local color = "ffffffff"
	if quality and ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[quality] then
		color = ITEM_QUALITY_COLORS[quality].hex:gsub("|c", "")
	elseif not quality then
		color = "ff1eff00"
	end
	return "|c" .. color .. name .. "|r"
end

local function makeCell(parent, x)
	local b = CreateFrame("Button", nil, parent)
	b:SetSize(262, ROWH)
	b:SetPoint("TOPLEFT", x, 0)
	b.icon = b:CreateTexture(nil, "ARTWORK")
	b.icon:SetSize(20, 20)
	b.icon:SetPoint("LEFT", 0, 0)
	b.text = b:CreateFontString(nil, "OVERLAY")
	b.text:SetFont(STANDARD_TEXT_FONT, 12, "OUTLINE")
	b.text:SetPoint("LEFT", b.icon, "RIGHT", 4, 5)
	b.text:SetJustifyH("LEFT")
	b.text:SetWidth(236)
	b.sub = b:CreateFontString(nil, "OVERLAY")
	b.sub:SetFont(STANDARD_TEXT_FONT, 10, "OUTLINE")
	b.sub:SetPoint("TOPLEFT", b.text, "BOTTOMLEFT", 0, 1)
	b.sub:SetJustifyH("LEFT")
	b.sub:SetWidth(236)
	b:SetScript("OnEnter", function(self)
		if not self.entry then return end
		GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
		GameTooltip:SetHyperlink("item:" .. self.entry[4])
		if self.entry[1] == "Q" then
			GameTooltip:AddLine(" ")
			GameTooltip:AddLine("Récompense de quête : " .. self.entry[5], 1, 0.82, 0)
			GameTooltip:AddLine("Quête à partir du niveau " .. self.entry[2], 0.8, 0.8, 0.8)
		else
			GameTooltip:AddLine(" ")
			GameTooltip:AddLine("Butin, artisanat ou vendeur (source exacte non fournie)", 0.8, 0.8, 0.8)
		end
		GameTooltip:AddLine("Score pour cette spé : " .. self.entry[3], 0.5, 0.8, 1)
		GameTooltip:Show()
	end)
	b:SetScript("OnLeave", function() GameTooltip:Hide() end)
	b:SetScript("OnClick", function(self)
		if not self.entry or not IsModifiedClick or not IsModifiedClick("CHATLINK") then return end
		local id = self.entry[4]
		local _, link = GetItemInfo(id)
		link = link or ("|cffffffff|Hitem:" .. id .. "::::::::::::|h[" .. (ns.NAMES[id] or id) .. "]|h|r")
		ChatEdit_InsertLink(link)
	end)
	return b
end

local function refresh()
	if not frame or not frame:IsShown() then return end
	local s = db
	local info = ns.CLASS_INFO[s.class]
	-- boutons
	for cls, btn in pairs(frame.classBtn) do setBtn(btn, cls == s.class) end
	local spInfo
	for i, btn in ipairs(frame.specBtn) do
		local sp = info.specs[i]
		if sp then
			btn:SetText(sp.fr)
			btn:Show()
			setBtn(btn, sp.key == s.spec)
			if sp.key == s.spec then spInfo = sp end
		else
			btn:Hide()
		end
	end
	spInfo = spInfo or info.specs[1]
	-- style / orientation valides pour cette spé
	local function has(list, key) for _, e in ipairs(list) do if e.key == key then return true end end end
	if not has(spInfo.styles, s.style) then s.style = spInfo.styles[1].key end
	if not has(spInfo.orients, s.orient) then s.orient = spInfo.orients[1].key end
	for i, btn in ipairs(frame.styleBtn) do
		local e = spInfo.styles[i]
		if e and #spInfo.styles > 1 then btn:SetText(e.fr); btn:Show(); setBtn(btn, e.key == s.style) else btn:Hide() end
	end
	for i, btn in ipairs(frame.orientBtn) do
		local e = spInfo.orients[i]
		if e and #spInfo.orients > 1 then btn:SetText(e.fr); btn:Show(); setBtn(btn, e.key == s.orient) else btn:Hide() end
	end
	for key, btn in pairs(frame.srcBtn) do setBtn(btn, key == s.source) end
	frame.levelBox:SetText(tostring(s.level))

	local owned = equippedSet()
	local shown = 0
	local lastGroup, groupCount = nil, {}
	for _, r in ipairs(frame.rows) do r:Hide() end
	local wantQ = (s.source == "ALL" or s.source == "Q")
	local wantO = (s.source == "ALL" or s.source == "O")
	frame.colQ:SetShown(wantQ)
	frame.colO:SetShown(wantO)
	for _, def in ipairs(ROWS) do
		local group, label, rank = def[1], def[2], def[3]
		local q = wantQ and pick(s.class, s.spec, group, s.level, "Q") or nil
		local o = wantO and pick(s.class, s.spec, group, s.level, "O") or nil
		local eq, eo = q and q[rank], o and o[rank]
		if eq or eo then
			shown = shown + 1
			local row = frame.rows[shown]
			row:SetPoint("TOPLEFT", frame.body, "TOPLEFT", 0, -(shown - 1) * (ROWH + 4))
			row.label:SetText(rank == 1 and label or "")
			row.label:SetText(label)
			for c, e in ipairs({ eq or false, eo or false }) do
				local cell = row.cells[c]
				if e then
					cell.entry = e
					local texture = GetItemIcon and GetItemIcon(e[4])
					cell.icon:SetTexture(texture or "Interface\\Icons\\INV_Misc_QuestionMark")
					cell.text:SetText(itemText(e[4]) .. (owned[e[4]] and " |cff00ff00(équipé)|r" or ""))
					if e[1] == "Q" then
						cell.sub:SetText("|cffffd100" .. e[5] .. "|r  niv. " .. e[2])
					else
						cell.sub:SetText("niv. " .. e[2] .. "  ·  score " .. e[3])
					end
					cell:Show()
				else
					cell.entry = nil
					cell:Hide()
				end
			end
			row:Show()
		end
	end
	frame.body:SetHeight(math.max(1, shown * (ROWH + 4)))
	frame:SetHeight(210 + shown * (ROWH + 4))
	if shown == 0 then
		frame.empty:SetText("Aucun objet trouvé pour ce niveau avec ce filtre.")
		frame.empty:Show()
	else
		frame.empty:Hide()
	end
	local label = spInfo.fr
	for _, e in ipairs(spInfo.styles) do if e.key == s.style and #spInfo.styles > 1 then label = label .. " · " .. e.fr end end
	for _, e in ipairs(spInfo.orients) do if e.key == s.orient and #spInfo.orients > 1 then label = label .. " · " .. e.fr end end
	frame.title:SetText("|cff" .. CLASS_COLOR[s.class] .. info.fr .. "|r " .. label .. " — niveau " .. s.level)
end

local function makeBtn(parent, text, w, onClick)
	local b = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
	b:SetSize(w, 22)
	b:SetText(text)
	b:SetScript("OnClick", onClick)
	return b
end

local function build()
	frame = CreateFrame("Frame", "CyclopBiSFrame", UIParent)
	frame:SetSize(W, 400)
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
	frame.bg = frame:CreateTexture(nil, "BACKGROUND")
	frame.bg:SetAllPoints()
	frame.bg:SetColorTexture(0, 0, 0, 0.85)
	local pos = db.pos
	if pos then frame:SetPoint(pos[1], UIParent, pos[2], pos[3], pos[4]) else frame:SetPoint("CENTER") end
	tinsert(UISpecialFrames, "CyclopBiSFrame")

	frame.title = frame:CreateFontString(nil, "OVERLAY")
	frame.title:SetFont(STANDARD_TEXT_FONT, 15, "OUTLINE")
	frame.title:SetPoint("TOPLEFT", 12, -10)
	local close = CreateFrame("Button", nil, frame, "UIPanelCloseButton")
	close:SetPoint("TOPRIGHT", 2, 2)

	-- classes
	frame.classBtn = {}
	local x = 12
	for _, cls in ipairs(CLASS_ORDER) do
		local b = makeBtn(frame, ns.CLASS_INFO[cls].fr, 66, function()
			db.class = cls
			db.spec = ns.CLASS_INFO[cls].specs[1].key
			db.style, db.orient = nil, nil
			refresh()
		end)
		b:SetPoint("TOPLEFT", x, -34)
		b:GetFontString():SetFont(STANDARD_TEXT_FONT, 10)
		frame.classBtn[cls] = b
		x = x + 69
	end
	-- spés
	frame.specBtn = {}
	for i = 1, 3 do
		local b = makeBtn(frame, "", 150, function(self)
			local sp = ns.CLASS_INFO[db.class].specs[i]
			if sp then db.spec = sp.key; db.style, db.orient = nil, nil end
			refresh()
		end)
		b:SetPoint("TOPLEFT", 12 + (i - 1) * 154, -62)
		frame.specBtn[i] = b
	end
	-- niveau
	local lvlLabel = frame:CreateFontString(nil, "OVERLAY")
	lvlLabel:SetFont(STANDARD_TEXT_FONT, 12, "OUTLINE")
	lvlLabel:SetPoint("TOPLEFT", 480, -66)
	lvlLabel:SetText("Niveau")
	local minus = makeBtn(frame, "-", 22, function() db.level = math.max(1, db.level - 1); refresh() end)
	minus:SetPoint("TOPLEFT", 525, -62)
	local box = CreateFrame("EditBox", nil, frame, "InputBoxTemplate")
	box:SetSize(30, 22)
	box:SetPoint("LEFT", minus, "RIGHT", 8, 0)
	box:SetAutoFocus(false)
	box:SetNumeric(true)
	box:SetMaxLetters(2)
	box:SetScript("OnEnterPressed", function(self)
		local n = tonumber(self:GetText())
		if n then db.level = math.min(60, math.max(1, n)) end
		self:ClearFocus()
		refresh()
	end)
	box:SetScript("OnEscapePressed", function(self) self:ClearFocus(); refresh() end)
	frame.levelBox = box
	local plus = makeBtn(frame, "+", 22, function() db.level = math.min(60, db.level + 1); refresh() end)
	plus:SetPoint("LEFT", box, "RIGHT", 6, 0)
	-- style (2 mains / double main / bouclier / école) et orientation (DPS / survie HC)
	frame.styleBtn = {}
	for i = 1, 3 do
		local b = makeBtn(frame, "", 150, function()
			local sp
			for _, e in ipairs(ns.CLASS_INFO[db.class].specs) do if e.key == db.spec then sp = e end end
			if sp and sp.styles[i] then db.style = sp.styles[i].key end
			refresh()
		end)
		b:SetPoint("TOPLEFT", 12 + (i - 1) * 154, -90)
		frame.styleBtn[i] = b
	end
	frame.orientBtn = {}
	for i = 1, 2 do
		local b = makeBtn(frame, "", 110, function()
			local sp
			for _, e in ipairs(ns.CLASS_INFO[db.class].specs) do if e.key == db.spec then sp = e end end
			if sp and sp.orients[i] then db.orient = sp.orients[i].key end
			refresh()
		end)
		b:SetPoint("TOPLEFT", 12 + (i - 1) * 114, -118)
		frame.orientBtn[i] = b
	end
	-- source
	frame.srcBtn = {}
	local srcs = { { "ALL", "Tout" }, { "Q", "Quêtes" }, { "O", "Butin / autre" } }
	for i, sdef in ipairs(srcs) do
		local b = makeBtn(frame, sdef[2], 96, function() db.source = sdef[1]; refresh() end)
		b:SetPoint("TOPLEFT", 252 + (i - 1) * 100, -118)
		frame.srcBtn[sdef[1]] = b
	end
	local hint = frame:CreateFontString(nil, "OVERLAY")
	hint:SetFont(STANDARD_TEXT_FONT, 10, "OUTLINE")
	hint:SetPoint("TOPLEFT", 480, -94)
	hint:SetJustifyH("LEFT")
	hint:SetText("Maj+clic : lien dans le chat")

	-- en-têtes de colonnes
	frame.colQ = frame:CreateFontString(nil, "OVERLAY")
	frame.colQ:SetFont(STANDARD_TEXT_FONT, 12, "OUTLINE")
	frame.colQ:SetPoint("TOPLEFT", 12 + COLX[1], -150)
	frame.colQ:SetText("|cffffd100Récompenses de quête|r")
	frame.colO = frame:CreateFontString(nil, "OVERLAY")
	frame.colO:SetFont(STANDARD_TEXT_FONT, 12, "OUTLINE")
	frame.colO:SetPoint("TOPLEFT", 12 + COLX[2], -150)
	frame.colO:SetText("|cff9bd1ffButin, artisanat, vendeur|r")

	frame.body = CreateFrame("Frame", nil, frame)
	frame.body:SetPoint("TOPLEFT", 12, -170)
	frame.body:SetSize(W - 24, 10)
	frame.rows = {}
	for i = 1, #ROWS do
		local row = CreateFrame("Frame", nil, frame.body)
		row:SetSize(W - 24, ROWH)
		row.label = row:CreateFontString(nil, "OVERLAY")
		row.label:SetFont(STANDARD_TEXT_FONT, 12, "OUTLINE")
		row.label:SetPoint("LEFT", 0, 0)
		row.label:SetWidth(88)
		row.label:SetJustifyH("LEFT")
		row.cells = { makeCell(row, COLX[1]), makeCell(row, COLX[2]) }
		row.cells[1]:SetParent(row)
		row.cells[2]:SetParent(row)
		frame.rows[i] = row
	end
	frame.empty = frame:CreateFontString(nil, "OVERLAY")
	frame.empty:SetFont(STANDARD_TEXT_FONT, 12, "OUTLINE")
	frame.empty:SetPoint("TOPLEFT", 14, -180)

	local foot = frame:CreateFontString(nil, "OVERLAY")
	foot:SetFont(STANDARD_TEXT_FONT, 9, "OUTLINE")
	foot:SetPoint("BOTTOMLEFT", 12, 6)
	foot:SetTextColor(0.6, 0.6, 0.6)
	foot:SetText("Données : wowforever.gg (client 1.60.1). Scores = pondérations de stats par spé, estimées. Le butin de donjon n'a pas de source détaillée.")

	frame:SetScript("OnShow", refresh)
	frame:Hide()
end

local function toggle()
	if not frame then build() end
	if frame:IsShown() then frame:Hide() else frame:Show() end
end

----------------------------------------------------------------------
-- Initialisation
----------------------------------------------------------------------
local ev = CreateFrame("Frame")
ev:RegisterEvent("ADDON_LOADED")
ev:RegisterEvent("PLAYER_LOGIN")
ev:RegisterEvent("GET_ITEM_INFO_RECEIVED")
local pending
ev:SetScript("OnEvent", function(self, event, arg1)
	if event == "ADDON_LOADED" and arg1 == ADDON then
		CyclopBiSDB = CyclopBiSDB or {}
		db = CyclopBiSDB
	elseif event == "PLAYER_LOGIN" then
		local _, cls = UnitClass("player")
		if db.class == nil or not ns.CLASS_INFO[db.class] then db.class = ns.CLASS_INFO[cls] and cls or "WARRIOR" end
		if not db.spec then db.spec = ns.CLASS_INFO[db.class].specs[1].key end
		db.level = db.level or UnitLevel("player") or 1
		db.source = db.source or "ALL"
		db.style = db.style or ns.CLASS_INFO[db.class].specs[1].styles[1].key
		db.orient = db.orient or "MAIN"
	elseif event == "GET_ITEM_INFO_RECEIVED" then
		if frame and frame:IsShown() and not pending then
			pending = true
			C_Timer.After(0.3, function() pending = false; refresh() end)
		end
	end
end)

SLASH_CYCLOPBIS1 = "/bis"
SLASH_CYCLOPBIS2 = "/5bis"
SLASH_CYCLOPBIS3 = "/cyclopbis"
SlashCmdList["CYCLOPBIS"] = function(msg)
	msg = (msg or ""):lower()
	local n = tonumber(msg:match("^(%d+)$"))
	if n then
		db.level = math.min(60, math.max(1, n))
		if not frame then build() end
		frame:Show()
		refresh()
	elseif msg == "reset" then
		db.pos = nil
		if frame then frame:ClearAllPoints(); frame:SetPoint("CENTER") end
	elseif msg == "moi" then
		local _, cls = UnitClass("player")
		db.class = ns.CLASS_INFO[cls] and cls or db.class
		db.level = UnitLevel("player") or db.level
		if not frame then build() end
		frame:Show()
		refresh()
	else
		toggle()
	end
end
