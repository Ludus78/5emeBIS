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
local LOCALE = GetLocale and GetLocale() or "enUS"
local LANG = LOCALE == "frFR" and "fr" or "en"  -- langue des données (noms de donjons, sous-types) : français ou anglais
local T = ({
	fr = {
		settings = "Paramètres", priority = "Priorité",
		mode = "Mode", autoOn = "Automatique : oui", autoOff = "Automatique : non",
		autoHint = "Classe, niveau et spé (d'après tes talents) détectés tout seuls",
		class = "Classe", spec = "Spé", level = "Niveau", style = "Style", oneStyle = "un seul style pour cette spé",
		source = "Source", srcAll = "Tout", srcQuest = "Quêtes", srcOther = "Hors quêtes",
		preview = "Aperçu : ton personnage", levelWord = "niveau",
		others = "… et %d autre(s)",
		score = "Score pour cette spé : %s",
		test = "PHASE DE TEST",
		D = "Donjon", DQ = "Quête de donjon", Q = "Quête", C = "Artisanat", V = "Vendeur", R = "Rare", W = "Monde",
		slot = { head = "Tête", neck = "Cou", shoulder = "Épaules", back = "Dos", chest = "Torse", wrist = "Poignets",
			hands = "Mains", waist = "Taille", legs = "Jambes", feet = "Pieds", ring = "Doigt", trinket = "Bijou",
			mainhand = "Main droite", offhand = "Main gauche", twohand = "Deux mains", ranged = "Distance" },
		stat = { str = "Force", agi = "Agilité", sta = "Endurance", int = "Intelligence", spi = "Esprit", ap = "Puissance d'attaque",
			rap = "Puissance d'attaque à distance", sp = "Puissance des sorts", heal = "Soins", hit = "Toucher", crit = "Critique",
			spell_hit = "Toucher (sorts)", spell_crit = "Critique (sorts)", haste = "Hâte", exp = "Expertise", mp5 = "Mana/5 s",
			def = "Défense", dodge = "Esquive", parry = "Parade", block = "Blocage", bval = "Valeur de blocage", abonus = "Armure bonus",
			holy = "Dégâts Sacré", fire = "Dégâts Feu", frost = "Dégâts Givre", shadow = "Dégâts Ombre", nature = "Dégâts Nature", arcane = "Dégâts Arcanes" },
		armor = "Armure %d", dps = "%.1f dégâts par seconde (vitesse %.2f)", reqLevel = "Niveau %d requis",
		forever = "WoW : Forever", dataLine = "données /gear · client %s",
		grpArmor = "Armure", grpJewel = "Bijoux", grpWeapon = "Armes", reqShort = "niveau %d",
		obtain = "Obtention", progress = "Progression", faction = "Faction", both = "Les deux",
		fromLvl = "Dès le niveau", better = "Mieux au niveau", atBestYet = "rien de mieux ensuite",
		altRow = "Autre option", questWord = "quête", notQuest = "hors quête", equippedRow = "Équipé", yes = "Oui", no = "Non",
		nothing = "Rien de mieux pour l'instant", autoMode = "Automatique", manualMode = "Manuel",
		atBestRow = "Pièces au top", toGet = "À récupérer", modeRow = "Mode",
		hintLink = "Maj + clic : lien", hintHover = "Survole une case pour sa fiche", hintHelp = "/bis aide : commandes",
		-- bulles des mots du jeu (une phrase chacune)
		tipSpec = "Ta spécialisation de talents : elle décide quelles caractéristiques comptent le plus.",
		tipStyle = "Comment tu tiens tes armes (deux mains, bouclier, bâton…) : cela change les armes proposées.",
		tipPriority = "Ce que le classement favorise : le rôle de ta spé, la survie, ou le mode Hardcore (HC).",
		tipSurv = "Survie : garde un peu plus de la moitié de l'attaque et ajoute endurance, armure et esquive.",
		tipHC = "HC, pour Hardcore (une seule vie) : survivre passe avant tout, l'attaque compte à peine.",
		tipTest = "L'addon est encore en test : ses choix peuvent changer d'une version à l'autre.",
		welcome = "5emeBIS : le meilleur équipement par niveau et par spé. Tape /bis ou clique sur son entrée du menu des addons de la minicarte.",
		helpTitle = "5emeBIS, les commandes :",
		help = {
			"/bis : ouvre ou ferme la fenêtre",
			"/bis moi : revient sur ton personnage (classe, niveau, spé)",
			"/bis auto : relance la détection automatique et ouvre la fenêtre",
			"/bis 40 : ouvre la fenêtre au niveau 40 (de 1 à 60)",
			"/bis scale 0.8 : change la taille de la fenêtre (de 0.5 à 1.5)",
			"/bis reset : remet la fenêtre au centre de l'écran",
			"/bis tooltip : active ou coupe les repères BiS dans les infobulles",
			"/bis aide : affiche cette liste",
		},
		runnerRow = "2e choix", tooltips = "Infobulles BiS", tooltipsOn = "Infobulles BiS : oui", tooltipsOff = "Infobulles BiS : non",
		tipRankNow = "5emeBIS · #%d BiS (%s · niv. %d · Score %s)",
		tipRankFuture = "5emeBIS · #1 BiS dès le niv. %d (%s · Score %s)",
		deltaUp = " (+%d pts)",
		compTip = "Clic gauche : ouvrir · Clic droit : infobulles BiS",
	},
	en = {
		settings = "Settings", priority = "Priority",
		mode = "Mode", autoOn = "Automatic: on", autoOff = "Automatic: off",
		autoHint = "Class, level and spec (from your talents) detected for you",
		class = "Class", spec = "Spec", level = "Level", style = "Style", oneStyle = "one style for this spec",
		source = "Source", srcAll = "All", srcQuest = "Quests", srcOther = "Not quests",
		preview = "Preview: your character", levelWord = "level",
		others = "… and %d more",
		score = "Score for this spec: %s",
		test = "TEST PHASE",
		D = "Dungeon", DQ = "Dungeon quest", Q = "Quest", C = "Crafting", V = "Vendor", R = "Rare", W = "World",
		slot = { head = "Head", neck = "Neck", shoulder = "Shoulders", back = "Back", chest = "Chest", wrist = "Wrists",
			hands = "Hands", waist = "Waist", legs = "Legs", feet = "Feet", ring = "Finger", trinket = "Trinket",
			mainhand = "Main hand", offhand = "Off hand", twohand = "Two-hand", ranged = "Ranged" },
		stat = { str = "Strength", agi = "Agility", sta = "Stamina", int = "Intellect", spi = "Spirit", ap = "Attack Power",
			rap = "Ranged Attack Power", sp = "Spell Power", heal = "Healing", hit = "Hit", crit = "Critical Strike",
			spell_hit = "Spell Hit", spell_crit = "Spell Critical Strike", haste = "Haste", exp = "Expertise", mp5 = "Mana per 5 sec.",
			def = "Defense", dodge = "Dodge", parry = "Parry", block = "Block", bval = "Block Value", abonus = "Bonus Armor",
			holy = "Holy Damage", fire = "Fire Damage", frost = "Frost Damage", shadow = "Shadow Damage", nature = "Nature Damage", arcane = "Arcane Damage" },
		armor = "%d Armor", dps = "%.1f damage per second (speed %.2f)", reqLevel = "Requires level %d",
		forever = "WoW: Forever", dataLine = "/gear data · client %s",
		grpArmor = "Armor", grpJewel = "Jewelry", grpWeapon = "Weapons", reqShort = "level %d",
		obtain = "Where to get it", progress = "Progress", faction = "Faction", both = "Both",
		fromLvl = "From level", better = "Better at level", atBestYet = "nothing better later",
		altRow = "Other option", questWord = "quest", notQuest = "not a quest", equippedRow = "Equipped", yes = "Yes", no = "No",
		nothing = "Nothing better yet", autoMode = "Automatic", manualMode = "Manual",
		atBestRow = "Pieces at their best", toGet = "Still to get", modeRow = "Mode",
		hintLink = "Shift-click: link", hintHover = "Hover a slot for its sheet", hintHelp = "/bis help: commands",
		tipSpec = "Your talent specialization: it decides which stats count most.",
		tipStyle = "How you hold your weapons (two-hand, shield, staff…): it changes the weapons suggested.",
		tipPriority = "What the ranking favors: your spec's role, survival, or Hardcore mode (HC).",
		tipSurv = "Survival: keeps a little over half the offense and adds stamina, armor and dodge.",
		tipHC = "HC stands for Hardcore (one life): staying alive comes first, offense barely counts.",
		tipTest = "The addon is still in testing: its picks may change from one version to the next.",
		welcome = "5emeBIS: best gear by level and spec. Type /bis or click its entry in the minimap's addon menu.",
		helpTitle = "5emeBIS commands:",
		help = {
			"/bis: opens or closes the window",
			"/bis me: back to your character (class, level, spec)",
			"/bis auto: turns automatic detection back on and opens the window",
			"/bis 40: opens the window at level 40 (1 to 60)",
			"/bis scale 0.8: changes the window's size (0.5 to 1.5)",
			"/bis reset: puts the window back in the middle of the screen",
			"/bis tooltip: toggles BiS tags on item tooltips",
			"/bis help: shows this list",
		},
		runnerRow = "Runner-up", tooltips = "BiS tooltips", tooltipsOn = "BiS tooltips: on", tooltipsOff = "BiS tooltips: off",
		tipRankNow = "5emeBIS · #%d BiS (%s · lvl %d · Score %s)",
		tipRankFuture = "5emeBIS · #1 BiS at lvl %d (%s · Score %s)",
		deltaUp = " (+%d pts)",
		compTip = "Left-click: open · Right-click: BiS tooltips",
	},
})[LANG]
-- les 9 autres langues (Locales.lua) : l'anglais en dessous, la langue du client par-dessus, clé par clé
if LOCALE ~= "frFR" and ns.LOCALES and ns.LOCALES[LOCALE] then
	for k, v in pairs(ns.LOCALES[LOCALE]) do
		if type(v) == "table" and type(T[k]) == "table" and not v[1] then
			for k2, v2 in pairs(v) do T[k][k2] = v2 end
		else
			T[k] = v
		end
	end
end
ns.LANG, ns.T = LANG, T
local function loc(t) return t and (t[LANG] or t.en or t.fr) or "" end
-- nom de classe : celui du client quand il parle une langue que les données n'ont pas
local function className(cls)
	local n = LOCALE ~= "frFR" and LOCALE ~= "enUS" and LOCALIZED_CLASS_NAMES_MALE and LOCALIZED_CLASS_NAMES_MALE[cls]
	return n or loc(ns.CLASS_INFO[cls])
end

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

local function charKey()
	return (UnitName and UnitName("player") or "?") .. "-" .. (GetRealmName and GetRealmName() or "?")
end

local knownLevel, knownLevelChar
local function applyAuto(newLevel)
	local _, cls = UnitClass("player")
	if not (cls and ns.CLASS_INFO[cls]) then return end
	db.class = cls
	local ck = charKey()
	if knownLevelChar ~= ck then knownLevel, knownLevelChar = nil, ck end
	if type(newLevel) == "number" and newLevel > (knownLevel or 0) then knownLevel = newLevel end
	local rawLvl = math.max(UnitLevel("player") or 0, knownLevel or 0)
	db.level = math.min(60, math.max(1, rawLvl > 0 and rawLvl or db.level or 1))
	local idx = detectSpecIndex()
	local specs = ns.CLASS_INFO[cls].specs
	if idx and specs[idx] then
		db.spec = specs[idx].key
		db.lastSpec, db.lastSpecChar = db.spec, charKey()
	else
		-- pas de talents (bas niveau) : on garde la dernière spé connue, sinon la première
		local keep = db.lastSpecChar == charKey() and db.lastSpec or nil  -- celle d'un autre personnage ne compte pas
		local found
		for _, sp in ipairs(specs) do if sp.key == keep then found = true end end
		db.spec = found and keep or specs[1].key
	end
end

----------------------------------------------------------------------
-- Habillage « Brume » : fond sombre et brumeux, filets dorés fins, Marcellus et Crimson Text
----------------------------------------------------------------------
local MEDIA = "Interface\\AddOns\\" .. ADDON .. "\\media\\"
local FONT_TITLE = MEDIA .. "Marcellus-Regular.ttf"
local FONT_TEXT = MEDIA .. "CrimsonText-Regular.ttf"
local FONT_BOLD = MEDIA .. "CrimsonText-Bold.ttf"
-- Marcellus et Crimson Text n'ont que l'alphabet latin : en russe, coréen et chinois, la police du jeu
-- (noms d'objets, textes, tout) pour ne pas afficher des cases vides.
if LOCALE == "ruRU" or LOCALE == "koKR" or LOCALE == "zhCN" or LOCALE == "zhTW" then
	FONT_TITLE, FONT_TEXT, FONT_BOLD = STANDARD_TEXT_FONT, STANDARD_TEXT_FONT, STANDARD_TEXT_FONT
end

local C = {
	bg = { 0.071, 0.071, 0.063 }, cell = { 0.102, 0.098, 0.086 }, edge = { 0.235, 0.220, 0.184 },
	ink = { 0.902, 0.863, 0.769 }, text = { 0.831, 0.800, 0.722 }, faded = { 0.639, 0.604, 0.525 }, meta = { 0.541, 0.510, 0.439 },
	gold = { 0.784, 0.690, 0.478 }, green = { 0.608, 0.886, 0.608 }, test = { 0.851, 0.627, 0.314 },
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
	s:SetShadowColor(0, 0, 0, 0.7)
	if s.SetWordWrap then s:SetWordWrap(false) end
	return s
end

local function media(name) return MEDIA .. name end

-- image de media/, recadrée sur sa partie utile (les fichiers sont complétés en puissance de 2) ; flip : miroir horizontal
local function tex(parent, name, layer, flip)
	local m = ns.MEDIA[name]
	local t = parent:CreateTexture(nil, layer or "ARTWORK")
	t:SetTexture(media(name))
	if flip then t:SetTexCoord(m.u, 0, 0, m.v) else t:SetTexCoord(0, m.u, 0, m.v) end
	return t
end

-- contour d'un pixel ; :Tint(r, g, b, a)
local function outline(f, layer, r, g, b, a)
	local set = {}
	local sides = { { "TOPLEFT", "TOPRIGHT", false }, { "BOTTOMLEFT", "BOTTOMRIGHT", false },
		{ "TOPLEFT", "BOTTOMLEFT", true }, { "TOPRIGHT", "BOTTOMRIGHT", true } }
	for i, sd in ipairs(sides) do
		local t = solid(f, layer or "BORDER", r, g, b, a)
		t:SetPoint(sd[1]); t:SetPoint(sd[2])
		if sd[3] then t:SetWidth(1) else t:SetHeight(1) end
		set[i] = t
	end
	function set:Tint(r2, g2, b2, a2) for _, t in ipairs(self) do t:SetColorTexture(r2, g2, b2, a2 or 1) end end
	function set:SetShown(v) for _, t in ipairs(self) do t:SetShown(v) end end
	return set
end

-- filet doré qui s'efface vers la droite
local function hairline(parent, a, layer)
	local t = tex(parent, "fade-h", layer or "ARTWORK")
	t:SetVertexColor(C.gold[1], C.gold[2], C.gold[3], a or 0.6)
	t:SetHeight(1)
	return t
end

-- titre de section (« OBTENTION ——— ») ; :Place(y) le pose à cette hauteur dans son parent
local function section(parent, text)
	local s = label(parent, FONT_TITLE, 12, C.gold)
	s:SetText(upper(text))
	s.line = hairline(parent, 0.35)
	function s:Place(y)
		self:ClearAllPoints(); self:SetPoint("TOPLEFT", parent, "TOPLEFT", 0, y)
		local w = (self:GetStringWidth() or 80) + 8
		self.line:ClearAllPoints()
		self.line:SetPoint("TOPLEFT", parent, "TOPLEFT", w, y - 8)
		self.line:SetPoint("TOPRIGHT", parent, "TOPRIGHT", 0, y - 8)
	end
	function s:SetShownAll(v) self:SetShown(v); self.line:SetShown(v) end
	return s
end

-- bulle d'aide d'un contrôle : w.tip (une phrase), montrée au survol
local function showHint(self)
	if not self.tip then return end
	GameTooltip:SetOwner(self, "ANCHOR_TOP")
	GameTooltip:AddLine(self.tip, 1, 1, 1, true)
	GameTooltip:Show()
end
local function hideHint(self) if self.tip then GameTooltip:Hide() end end

-- onglet en capitales ; un losange doré marque l'onglet actif
local function textTab(parent, onClick)
	local b = CreateFrame("Button", nil, parent)
	b:SetHeight(20)
	b.mark = tex(b, "diamond")
	b.mark:SetSize(7, 7); b.mark:SetPoint("LEFT", 0, 1); b.mark:SetVertexColor(rgb(C.gold))
	b.text = label(b, FONT_TITLE, 13, C.meta)
	b.text:SetPoint("LEFT", 12, 0)
	function b:SetLabel(s) self.text:SetText(upper(s)); self:SetWidth((self.text:GetStringWidth() or 60) + 12) end
	function b:SetActive(v)
		self.active = v and true or false
		self.mark:SetShown(self.active)
		self.text:SetTextColor(rgb(self.active and C.ink or C.meta))
	end
	b:SetScript("OnEnter", function(self) self.text:SetTextColor(rgb(C.ink)); showHint(self) end)
	b:SetScript("OnLeave", function(self) self:SetActive(self.active); hideHint(self) end)
	b:SetScript("OnClick", onClick)
	b:SetActive(false)
	return b
end

-- bouton des paramètres : filet fin, doré quand il est choisi ; b.tint colore ses mots (classes)
local function chip(parent, text, w, onClick)
	local b = CreateFrame("Button", nil, parent)
	b:SetSize(w, 26)
	b.fill = solid(b, "BACKGROUND", C.gold[1], C.gold[2], C.gold[3], 0.12)
	b.fill:SetAllPoints()
	b.line = outline(b, "BORDER", rgb(C.edge))
	b.text = label(b, FONT_TEXT, 14, C.faded, "CENTER")
	b.text:SetPoint("CENTER", 0, 1)
	b.text:SetText(text)
	function b:Paint(hover)
		self.fill:SetShown(self.active and true or false)
		local e = self.active and C.gold or (hover and C.faded or C.edge)
		self.line:Tint(e[1], e[2], e[3], 1)
		self.text:SetTextColor(rgb(self.tint or ((self.active or hover) and C.ink or C.faded)))
	end
	function b:SetActive(v) self.active = v and true or false; self:Paint(false) end
	function b:SetLabel(s) self.text:SetText(s) end
	b:SetScript("OnEnter", function(self) self:Paint(true); showHint(self) end)
	b:SetScript("OnLeave", function(self) self:Paint(false); hideHint(self) end)
	b:SetScript("OnClick", onClick)
	b:Paint(false)
	return b
end

-- liste déroulante « Priorité DPS ▾ » ; menu.source() rend (choix {key, en, fr}, clé actuelle) ; onPick(i)
-- b.tip : bulle de la liste ; menu.tips : bulle de chaque choix, par clé (facultatif)
local function dropdown(parent, caption, onPick)
	local b = CreateFrame("Button", nil, parent)
	b:SetSize(120, 20)
	b.cap = label(b, FONT_TEXT, 13.5, C.faded)
	b.cap:SetPoint("LEFT", 2, 1)
	b.cap:SetText(caption)
	b.val = label(b, FONT_BOLD, 13.5, C.ink)
	b.val:SetPoint("LEFT", b.cap, "RIGHT", 4, 0)
	b.arrow = tex(b, "arrow")
	b.arrow:SetSize(11, 11); b.arrow:SetPoint("LEFT", b.val, "RIGHT", 3, -1); b.arrow:SetVertexColor(rgb(C.faded))
	local u = solid(b, "BORDER", rgb(C.edge))
	u:SetPoint("BOTTOMLEFT"); u:SetPoint("BOTTOMRIGHT"); u:SetHeight(1)
	function b:SetLabel(s)
		self.val:SetText(s)
		self:SetWidth((self.cap:GetStringWidth() or 50) + (self.val:GetStringWidth() or 50) + 24)
	end
	b:SetScript("OnEnter", function(self) self.arrow:SetVertexColor(rgb(C.gold)); showHint(self) end)
	b:SetScript("OnLeave", function(self) self.arrow:SetVertexColor(rgb(C.faded)); hideHint(self) end)

	local menu = CreateFrame("Frame", nil, parent)
	menu:SetFrameLevel(parent:GetFrameLevel() + 30)
	menu:SetPoint("TOPLEFT", b, "BOTTOMLEFT", 0, -4)
	menu:SetSize(180, 8)
	menu:EnableMouse(true)
	solid(menu, "BACKGROUND", 0.086, 0.082, 0.075, 0.98):SetAllPoints()
	outline(menu, "BORDER", C.gold[1], C.gold[2], C.gold[3], 0.45)
	menu:Hide()
	menu.items = {}
	for i = 1, 5 do
		local it = CreateFrame("Button", nil, menu)
		it:SetSize(172, 24)
		it:SetPoint("TOPLEFT", 4, -4 - (i - 1) * 24)
		it.hl = solid(it, "BACKGROUND", 1, 1, 1, 0.05)
		it.hl:SetAllPoints(); it.hl:Hide()
		it.text = label(it, FONT_TEXT, 14, C.text)
		it.text:SetPoint("LEFT", 8, 1)
		it:SetScript("OnEnter", function(self) self.hl:Show(); showHint(self) end)
		it:SetScript("OnLeave", function(self) self.hl:Hide(); hideHint(self) end)
		it:SetScript("OnClick", function() menu:Hide(); onPick(i) end)
		menu.items[i] = it
	end
	menu:SetScript("OnShow", function(self)
		local list, current = self.source()
		for i, it in ipairs(self.items) do
			local e = list[i]
			if e then
				it.text:SetText(loc(e)); it.text:SetTextColor(rgb(e.key == current and C.gold or C.text)); it:Show()
				it.tip = self.tips and self.tips[e.key] or nil
			else it:Hide() end
		end
		self:SetHeight(#list * 24 + 8)
	end)
	b:SetScript("OnClick", function() menu:SetShown(not menu:IsShown()) end)
	b.menu = menu
	return b, menu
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

-- bulle de l'objet (au survol de la grande icône de la fiche)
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
	GameTooltip:AddLine(string.format(T.score, e[2]), 0.5, 0.8, 1)
	GameTooltip:Show()
end

local function chatLink(id)
	if not (IsModifiedClick and IsModifiedClick("CHATLINK")) then return false end
	local _, _, link = itemInfo(id)
	if not link then
		local name = itemInfo(id)
		link = "|cffffffff|Hitem:" .. id .. "::::::::::::|h[" .. name .. "]|h|r"
	end
	local insert = ChatFrameUtil and ChatFrameUtil.InsertLink or ChatEdit_InsertLink
	if insert then insert(link) end
	return true
end

----------------------------------------------------------------------
-- Fenêtre : grille d'icônes à gauche, fiche de la case choisie au centre, personnage à droite
----------------------------------------------------------------------
local frame
local W, H = 960, 640
local M = 28                   -- marge intérieure
local TOP = 104                -- haut du contenu (sous l'en-tête et les onglets)
local CELL, GAP = 52, 7
local DETAIL_X, DETAIL_W = 356, 330
local SIDE_X, SIDE_W = 722, 210
local FOOT_Y = 48              -- hauteur du pied, depuis le bas

-- { clé de case, groupe de données, rang, libellé, texture de case vide }
local SLOTS = {
	{ "head", "head", 1, T.slot.head, "Head" }, { "neck", "neck", 1, T.slot.neck, "Neck" },
	{ "shoulder", "shoulder", 1, T.slot.shoulder, "Shoulder" }, { "back", "back", 1, T.slot.back, "Back" },
	{ "chest", "chest", 1, T.slot.chest, "Chest" }, { "wrist", "wrist", 1, T.slot.wrist, "Wrists" },
	{ "hands", "hands", 1, T.slot.hands, "Hands" }, { "waist", "waist", 1, T.slot.waist, "Waist" },
	{ "legs", "legs", 1, T.slot.legs, "Legs" }, { "feet", "feet", 1, T.slot.feet, "Feet" },
	{ "ring1", "ring", 1, T.slot.ring, "Finger" }, { "ring2", "ring", 2, T.slot.ring, "Finger" },
	{ "trinket1", "trinket", 1, T.slot.trinket, "Trinket" }, { "trinket2", "trinket", 2, T.slot.trinket, "Trinket" },
	{ "mainhand", "mainhand", 1, T.slot.mainhand, "MainHand" }, { "offhand", "offhand", 1, T.slot.offhand, "SecondaryHand" },
	{ "twohand", "twohand", 1, T.slot.twohand, "MainHand" }, { "ranged", "ranged", 1, T.slot.ranged, "Ranged" },
}
-- les trois groupes de la grille ; les armes sans objet ne prennent pas de place
local GROUPS = {
	{ T.grpArmor, { "head", "neck", "shoulder", "back", "chest", "wrist", "hands", "waist", "legs", "feet" } },
	{ T.grpJewel, { "ring1", "ring2", "trinket1", "trinket2" } },
	{ T.grpWeapon, { "mainhand", "offhand", "twohand", "ranged" }, true },
}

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
	local runner = rank == 1 and list[2] or nil
	return e, alt, up, runner
end

local paintDetail -- défini plus bas, utilisé par les cases

local function makeCell(parent, def)
	local b = CreateFrame("Button", nil, parent)
	b.def = def
	b:SetSize(CELL, CELL)
	b.glow = tex(b, "glow", "BACKGROUND")
	b.glow:SetPoint("TOPLEFT", -7, 7); b.glow:SetPoint("BOTTOMRIGHT", 7, -7)
	b.baseLevel = b:GetFrameLevel()
	b.glow:SetVertexColor(C.gold[1], C.gold[2], C.gold[3], 0.55)
	solid(b, "BORDER", rgb(C.cell)):SetAllPoints()
	b.icon = b:CreateTexture(nil, "ARTWORK")
	b.icon:SetPoint("TOPLEFT", 1, -1); b.icon:SetPoint("BOTTOMRIGHT", -1, 1)
	-- reflet de la qualité au bas de l'icône
	b.shade = tex(b, "fade-v", "OVERLAY")
	b.shade:SetPoint("BOTTOMLEFT", 1, 1); b.shade:SetPoint("BOTTOMRIGHT", -1, 1); b.shade:SetHeight(20)
	b.line = outline(b, "OVERLAY", rgb(C.edge))
	b.up = tex(b, "up", "OVERLAY")
	b.up:SetSize(15, 15); b.up:SetPoint("TOPRIGHT", 4, 4)
	b.check = tex(b, "check", "OVERLAY")
	b.check:SetSize(13, 13); b.check:SetPoint("BOTTOMLEFT", 2, 2); b.check:SetVertexColor(rgb(C.green))
	function b:Paint()
		local sel, hover = frame.sel == self.def[1], frame.hover == self
		self.glow:SetShown(sel)
		self:SetFrameLevel(self.baseLevel + (sel and 3 or 0))
		local e = sel and C.ink or (hover and C.gold or C.edge)
		self.line:Tint(e[1], e[2], e[3], 1)
	end
	b:SetScript("OnEnter", function(self)
		frame.leaveToken = (frame.leaveToken or 0) + 1
		local old = frame.hover
		frame.hover = self
		if old and old ~= self then old:Paint() end
		self:Paint(); paintDetail()
	end)
	b:SetScript("OnLeave", function(self)
		frame.leaveToken = (frame.leaveToken or 0) + 1
		local token = frame.leaveToken
		local function back()
			if frame.leaveToken ~= token or frame.hover ~= self then return end
			frame.hover = nil; self:Paint(); paintDetail()
		end
		if C_Timer and C_Timer.After then C_Timer.After(0.25, back) else back() end
	end)
	b:SetScript("OnClick", function(self)
		if self.entry and chatLink(self.entry[3]) then return end
		frame.sel = self.def[1]
		frame.styleMenu:Hide(); frame.orientMenu:Hide()
		for _, c in pairs(frame.slots) do c:Paint() end
		paintDetail()
	end)
	return b
end

local function paintCell(cell, e, alt, up, owned, runner)
	local def = cell.def
	cell.entry, cell.alt, cell.upgrade, cell.runner, cell.owned = e, alt, up, runner, e and owned[e[3]] or false
	if e then
		local id = e[3]
		local iname, quality = itemInfo(id)
		local qc = QUALITY_RGB[quality] or QUALITY_RGB[1]
		cell.icon:SetTexture(iconPath(id))
		cell.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
		cell.icon:SetVertexColor(1, 1, 1)
		if cell.icon.SetDesaturated then cell.icon:SetDesaturated(false) end
		cell.shade:SetVertexColor(qc[1], qc[2], qc[3], 0.6)
		cell.shade:Show()
		cell.up:SetShown(up and true or false)
		cell.check:SetShown(cell.owned)
		if not iname and C_Item and C_Item.RequestLoadItemDataByID then C_Item.RequestLoadItemDataByID(id) end
	else
		cell.icon:SetTexture("Interface\\PaperDoll\\UI-PaperDoll-Slot-" .. def[5])
		cell.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
		cell.icon:SetVertexColor(0.45, 0.45, 0.45)
		if cell.icon.SetDesaturated then cell.icon:SetDesaturated(true) end
		cell.shade:Hide()
		cell.up:Hide()
		cell.check:Hide()
	end
	cell:Paint()
end

-- Fiche de la case survolée, sinon de la case choisie
function paintDetail()
	local d = frame.detail
	local cell = frame.hover or frame.slots[frame.sel or ""]
	d.cell = cell
	if not cell then d:Hide(); return end
	d:Show()
	local def, e = cell.def, cell.entry
	d.big.entry, d.big.alt, d.big.upgrade = e, cell.alt, cell.upgrade
	local rows, n = d.rows, 0
	local function row(key, value, kc, vc)
		n = n + 1
		local r = rows[n]
		r.key:SetText(key); r.key:SetTextColor(rgb(kc or C.meta))
		r.val:SetText(value); r.val:SetTextColor(rgb(vc or C.text))
		return r
	end
	if e then
		local id = e[3]
		local it = ns.ITEMS[id]
		local name, quality = itemInfo(id)
		local qc = QUALITY_RGB[quality] or QUALITY_RGB[1]
		d.big.icon:SetTexture(iconPath(id)); d.big.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93); d.big.icon:SetVertexColor(1, 1, 1)
		d.name:SetText(name); d.name:SetTextColor(qc[1], qc[2], qc[3])
		local sub = { def[4] }
		local subtype = it and (LANG == "fr" and it[8] or it[7]) or ""
		if subtype ~= "" then sub[#sub + 1] = subtype end
		if it and it[4] > 1 then sub[#sub + 1] = string.format(T.reqShort, it[4]) end
		d.sub:SetText(table.concat(sub, " · "))
		-- obtention : les sources, puis la faction
		local src = it and it[6] or {}
		for k = 1, math.min(#src, 3) do
			local s = src[k]
			local hex = KIND_RGB[s[1]] or "c0c0c0"
			local kc = { tonumber(hex:sub(1, 2), 16) / 255, tonumber(hex:sub(3, 4), 16) / 255, tonumber(hex:sub(5, 6), 16) / 255 }
			row(T[s[1]] or s[1], sourceName(s) .. pctText(s[4]), kc)
		end
		if #src > 3 then row("", string.format(T.others, #src - 3)) end
		local side = Logic.FactionOf(id)
		row(T.faction, side == "A" and "Alliance" or side == "H" and "Horde" or T.both)
		d.split = n
		-- progression
		row(T.fromLvl, tostring(e[1]))
		local up = cell.upgrade
		if up then row(T.better, up[1] .. " · " .. (itemInfo(up[3])), nil, C.green)
		elseif def[3] == 1 then row(T.better, T.atBestYet, nil, C.faded) end  -- rang 2 : pas calculé
		if cell.alt then
			row(T.altRow, (itemInfo(cell.alt[3])) .. " · " .. (Logic.IsQuest(cell.alt[3]) and T.questWord or T.notQuest))
		end
		if cell.runner and (not cell.alt or cell.runner[3] ~= cell.alt[3]) then
			row(T.runnerRow, (itemInfo(cell.runner[3])) .. " (" .. cell.runner[2] .. ")")
		end
		local eqText = cell.owned and T.yes or T.no
		if not cell.owned and GetInventoryItemID then
			local slotMap = {
				head = 1, neck = 2, shoulder = 3, back = 15, chest = 5, wrist = 9, hands = 10,
				waist = 6, legs = 7, feet = 8, ring1 = 11, ring2 = 12, trinket1 = 13, trinket2 = 14,
				mainhand = 16, offhand = 17, twohand = 16, ranged = 18,
			}
			local eqId = slotMap[def[1]] and GetInventoryItemID("player", slotMap[def[1]])
			local eqScore = eqId and Logic.ItemScore(currentList(def[2]), eqId)
			if eqScore and e[2] > eqScore then
				eqText = eqText .. string.format(T.deltaUp, math.floor(e[2] - eqScore + 0.5))
			end
		end
		row(T.equippedRow, eqText, nil, cell.owned and C.green or C.text)
	else
		d.big.icon:SetTexture("Interface\\PaperDoll\\UI-PaperDoll-Slot-" .. def[5])
		d.big.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92); d.big.icon:SetVertexColor(0.5, 0.5, 0.5)
		d.name:SetText(def[4]); d.name:SetTextColor(rgb(C.ink))
		d.sub:SetText(T.nothing)
		d.split = 0
	end
	-- mise en page : en-tête, OBTENTION, PROGRESSION
	local headH = math.max(84, 8 + (d.name:GetStringHeight() or 26) + 4 + 18)
	local y = -headH - 6
	d.sec1:SetShownAll(e ~= nil); d.sec2:SetShownAll(e ~= nil)
	local bottom = -d.maxH
	for i, r in ipairs(rows) do
		local on = i <= n and y > bottom + 26
		r.key:SetShown(on); r.val:SetShown(on); r.line:SetShown(on)
		if on then
			if i == 1 then d.sec1:Place(y); y = y - 24 end
			if i == d.split + 1 then y = y - 10; d.sec2:Place(y); y = y - 24 end
			r.key:ClearAllPoints(); r.key:SetPoint("TOPLEFT", d, "TOPLEFT", 0, y)
			r.val:ClearAllPoints(); r.val:SetPoint("TOPRIGHT", d, "TOPRIGHT", 0, y)
			-- une valeur longue (lieu, vendeur) passe à la ligne au lieu d'être coupée
			r.val:SetWidth(DETAIL_W - (r.key:GetStringWidth() or 60) - 16)
			local h = math.max(26, (r.val:GetStringHeight() or 17) + 9)
			if y - h < bottom then r.key:Hide(); r.val:Hide(); r.line:Hide(); h = 0; y = bottom end
			r.line:ClearAllPoints()
			r.line:SetPoint("TOPLEFT", d, "TOPLEFT", 0, y - h + 5); r.line:SetPoint("TOPRIGHT", d, "TOPRIGHT", 0, y - h + 5)
			y = y - h
		end
	end
end

-- fromData : appelé quand le jeu reçoit les infos d'un objet ; une liste ouverte reste ouverte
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

	-- en-tête : classe · spé · niveau
	local cc = CLASS_RGB[s.class]
	local hex = string.format("%02x%02x%02x", cc[1] * 255, cc[2] * 255, cc[3] * 255)
	frame.summary:SetText("|cff" .. hex .. className(s.class) .. "|r · " .. loc(sp) .. " · " .. T.levelWord .. " " .. s.level)

	-- onglets : les spés de la classe, puis Paramètres
	local x = 0
	for i, tab in ipairs(frame.specTab) do
		local e = info.specs[i]
		if e then
			tab:SetLabel(loc(e)); tab:SetActive(not settingsPage and e.key == s.spec); tab:Show()
			tab:ClearAllPoints(); tab:SetPoint("TOPLEFT", frame, "TOPLEFT", M + x, -70)
			x = x + (tab:GetWidth() or 80) + 18
		else tab:Hide() end
	end
	frame.tabSettings:ClearAllPoints(); frame.tabSettings:SetPoint("TOPLEFT", frame, "TOPLEFT", M + x, -70)
	frame.tabSettings:SetActive(settingsPage)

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
	if frame.tipBtn then
		local on = s.tooltips ~= false
		frame.tipBtn:SetActive(on)
		frame.tipBtn:SetLabel(on and T.tooltipsOn or T.tooltipsOff)
	end
	-- une saisie en cours n'est pas écrasée
	for _, box in ipairs({ frame.levelBox, frame.barLevel }) do
		if not (box.HasFocus and box:HasFocus()) then box:SetText(tostring(s.level)) end
	end

	-- barre : priorité, style, niveau
	for _, e in ipairs(sp.orients) do if e.key == s.orient then frame.orientDrop:SetLabel(loc(e)) end end
	local styleName = ""
	for _, e in ipairs(sp.styles) do if e.key == s.style then styleName = loc(e) end end
	frame.styleDrop:SetLabel(styleName)
	frame.styleDrop:SetShown(multiStyle)
	frame.styleDrop:ClearAllPoints(); frame.styleDrop:SetPoint("LEFT", frame.orientDrop, "RIGHT", 14, 0)
	frame.levelCap:ClearAllPoints()
	frame.levelCap:SetPoint("LEFT", multiStyle and frame.styleDrop or frame.orientDrop, "RIGHT", 14, 1)
	if not fromData then frame.styleMenu:Hide(); frame.orientMenu:Hide() end

	-- la grille
	local owned = equippedSet()
	local chosen, top, shown = {}, 0, 0
	for _, def in ipairs(SLOTS) do
		local cell = frame.slots[def[1]]
		-- la main gauche ne reprend pas l'arme déjà proposée en main droite
		local e, alt, up, runner = bestFor(def[2], def[3], def[2] == "offhand" and chosen.mainhand or nil)
		if e then
			chosen[def[2]] = e[3]
			shown = shown + 1
			if owned[e[3]] then top = top + 1 end
		end
		paintCell(cell, e, alt, up, owned, runner)
	end
	local y = -30
	for _, g in ipairs(GROUPS) do
		local cells = {}
		for _, key in ipairs(g[2]) do
			local cell = frame.slots[key]
			if g[3] and not cell.entry then cell:Hide() else cell:Show(); cells[#cells + 1] = cell end
		end
		local title = frame.groupTitle[g[1]]
		title:SetShown(#cells > 0)
		if #cells > 0 then
			title:ClearAllPoints(); title:SetPoint("TOPLEFT", frame.gear, "TOPLEFT", 0, y)
			y = y - 20
			for i, cell in ipairs(cells) do
				local r, c = math.floor((i - 1) / 5), (i - 1) % 5
				cell:ClearAllPoints()
				cell:SetPoint("TOPLEFT", frame.gear, "TOPLEFT", c * (CELL + GAP), y - r * (CELL + GAP))
			end
			y = y - math.ceil(#cells / 5) * (CELL + GAP) - 7
		end
	end
	-- case choisie : garde la même si elle a encore un objet, sinon la première remplie
	local selCell = frame.slots[frame.sel or ""]
	if not (selCell and selCell:IsShown() and selCell.entry) then
		frame.sel = nil
		for _, def in ipairs(SLOTS) do
			if frame.slots[def[1]].entry then frame.sel = def[1]; break end
		end
	end
	for _, c in pairs(frame.slots) do c:Paint() end
	paintDetail()

	-- personnage et bilan
	frame.count:SetText(tostring(top))
	frame.countOf:SetText("/ " .. shown)
	frame.statTop:SetText(tostring(top))
	frame.statLeft:SetText(tostring(shown - top))
	frame.statMode:SetText(s.auto and T.autoMode or T.manualMode)
	frame.statMode:SetTextColor(rgb(s.auto and C.green or C.text))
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

local function build()
	frame = CreateFrame("Frame", "CyclopBiSFrame", UIParent)
	frame:SetSize(W, H)
	frame:SetFrameStrata("HIGH")
	frame:SetClampedToScreen(true)
	frame:SetMovable(true)
	frame:EnableMouse(true)
	frame:RegisterForDrag("LeftButton")
	frame:SetScript("OnDragStart", function(self) self:StartMoving() end)
	-- un clic ailleurs ferme les listes ouvertes
	frame:SetScript("OnMouseDown", function() frame.styleMenu:Hide(); frame.orientMenu:Hide() end)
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

	-- fond : sombre, deux nappes de brume, un liseré doré à l'intérieur
	solid(frame, "BACKGROUND", C.bg[1], C.bg[2], C.bg[3], 0.97):SetAllPoints()
	local mist1 = tex(frame, "mist", "BACKGROUND")
	mist1:SetSize(780, 520); mist1:SetPoint("CENTER", frame, "TOPLEFT", 750, -352)
	mist1:SetVertexColor(0.30, 0.30, 0.27, 0.55)
	local mist2 = tex(frame, "mist", "BACKGROUND")
	mist2:SetSize(900, 420); mist2:SetPoint("CENTER", frame, "BOTTOMLEFT", 190, 0)
	mist2:SetVertexColor(0.24, 0.24, 0.21, 0.6)
	local shade = tex(frame, "fade-v", "BACKGROUND")
	shade:SetPoint("BOTTOMLEFT"); shade:SetPoint("BOTTOMRIGHT"); shade:SetHeight(260)
	shade:SetVertexColor(0, 0, 0, 0.35)
	outline(frame, "BORDER", 0, 0, 0, 1)
	local inner = CreateFrame("Frame", nil, frame)
	inner:SetPoint("TOPLEFT", 8, -8); inner:SetPoint("BOTTOMRIGHT", -8, 8)
	outline(inner, "BORDER", C.gold[1], C.gold[2], C.gold[3], 0.2)

	-- en-tête : blason, titre, classe · spé · niveau, fermer
	local crest = tex(frame, "diamond-edge")
	crest:SetSize(28, 28); crest:SetPoint("TOPLEFT", M - 1, -26); crest:SetVertexColor(rgb(C.gold))
	local crestIn = tex(frame, "diamond")
	crestIn:SetSize(11, 11); crestIn:SetPoint("CENTER", crest); crestIn:SetVertexColor(rgb(C.gold))
	local title = label(frame, FONT_TITLE, 23, C.ink)
	title:SetPoint("LEFT", crest, "RIGHT", 10, 1)
	title:SetText("5emeBIS")
	local ver = label(frame, FONT_TITLE, 11, C.meta)
	ver:SetPoint("BOTTOMLEFT", title, "BOTTOMRIGHT", 6, 3)
	ver:SetText("v" .. ((C_AddOns and C_AddOns.GetAddOnMetadata or GetAddOnMetadata or function() end)(ADDON, "Version") or ""))
	frame.summary = label(frame, FONT_TEXT, 14, C.faded)
	frame.summary:SetPoint("BOTTOMLEFT", ver, "BOTTOMRIGHT", 14, -1)
	local close = CreateFrame("Button", nil, frame)
	close:SetSize(24, 24)
	close:SetPoint("TOPRIGHT", -M + 4, -28)
	close.x = tex(close, "cross"); close.x:SetAllPoints(); close.x:SetVertexColor(rgb(C.faded))
	close:SetScript("OnClick", function() frame:Hide() end)
	close:SetScript("OnEnter", function() close.x:SetVertexColor(rgb(C.ink)) end)
	close:SetScript("OnLeave", function() close.x:SetVertexColor(rgb(C.faded)) end)
	local headLine = hairline(frame, 0.6)
	headLine:SetPoint("TOPLEFT", M, -62); headLine:SetPoint("TOPRIGHT", -M, -62)

	-- onglets : une par spé (choisir une spé coupe l'automatique), puis Paramètres
	frame.specTab = {}
	for i = 1, 3 do
		frame.specTab[i] = textTab(frame, function()
			local e = ns.CLASS_INFO[db.class].specs[i]
			db.page = "gear"
			-- une autre spé que celle affichée : réglage à la main, l'automatique s'arrête
			if e and e.key ~= db.spec then
				db.auto = false
				db.spec, db.style, db.orient = e.key, nil, nil
				local _, cls = UnitClass("player")
				if db.class == cls then db.lastSpec = e.key end
			end
			refresh()
		end)
		frame.specTab[i].tip = T.tipSpec
	end
	frame.tabSettings = textTab(frame, function()
		db.page = (db.page == "settings") and "gear" or "settings"; refresh()
	end)
	frame.tabSettings:SetLabel(T.settings)

	-- page « Équipement »
	local gear = CreateFrame("Frame", nil, frame)
	gear:SetPoint("TOPLEFT", M, -TOP)
	gear:SetSize(DETAIL_X + DETAIL_W - M, H - TOP - FOOT_Y - 16)
	frame.gear = gear
	frame.orientDrop, frame.orientMenu = dropdown(gear, T.priority, function(i)
		local e = currentSpec().orients[i]
		if e then db.orient = e.key end
		refresh()
	end)
	frame.orientDrop:SetPoint("TOPLEFT", 0, 0)
	frame.orientMenu.source = function() return currentSpec().orients, db.orient end
	frame.orientDrop.tip = T.tipPriority
	frame.orientMenu.tips = { SURV = T.tipSurv, HC = T.tipHC }
	frame.styleDrop, frame.styleMenu = dropdown(gear, T.style, function(i)
		local e = currentSpec().styles[i]
		if e then db.style = e.key end
		refresh()
	end)
	frame.styleMenu.source = function() return currentSpec().styles, db.style end
	frame.styleDrop.tip = T.tipStyle
	frame.styleDrop:HookScript("OnClick", function() frame.orientMenu:Hide() end)
	frame.orientDrop:HookScript("OnClick", function() frame.styleMenu:Hide() end)
	-- niveau : saisie ou molette
	frame.levelCap = label(gear, FONT_TEXT, 13.5, C.faded)
	frame.levelCap:SetText(T.level)
	local lvlBox = CreateFrame("EditBox", nil, gear)
	lvlBox:SetSize(30, 20)
	lvlBox:SetPoint("LEFT", frame.levelCap, "RIGHT", 4, -1)
	setFont(lvlBox, FONT_BOLD, 14)
	lvlBox:SetJustifyH("CENTER")
	lvlBox:SetTextColor(rgb(C.ink))
	lvlBox:SetAutoFocus(false); lvlBox:SetNumeric(true); lvlBox:SetMaxLetters(2)
	local lvlLine = solid(lvlBox, "BORDER", rgb(C.edge))
	lvlLine:SetPoint("BOTTOMLEFT"); lvlLine:SetPoint("BOTTOMRIGHT"); lvlLine:SetHeight(1)
	local function setLevel(n) db.auto = false; db.level = math.min(60, math.max(1, n)); refresh() end
	lvlBox:SetScript("OnEnterPressed", function(self) local n = tonumber(self:GetText()); self:ClearFocus(); if n then setLevel(n) else refresh() end end)
	lvlBox:SetScript("OnEscapePressed", function(self) self:ClearFocus(); refresh() end)
	lvlBox:EnableMouseWheel(true)
	lvlBox:SetScript("OnMouseWheel", function(_, d) setLevel(db.level + (d > 0 and 1 or -1)) end)
	frame.barLevel = lvlBox

	frame.groupTitle = {}
	for _, g in ipairs(GROUPS) do
		local t = label(gear, FONT_TITLE, 11.5, C.meta)
		t:SetText(upper(g[1]))
		frame.groupTitle[g[1]] = t
	end
	frame.slots = {}
	for _, def in ipairs(SLOTS) do frame.slots[def[1]] = makeCell(gear, def) end

	-- fiche de la case choisie
	local d = CreateFrame("Frame", nil, gear)
	d:SetPoint("TOPLEFT", DETAIL_X - M, -30)
	d.maxH = H - TOP - FOOT_Y - 50
	d:SetSize(DETAIL_W, d.maxH)
	frame.detail = d
	local big = CreateFrame("Button", nil, d)
	big:SetSize(76, 76)
	big:SetPoint("TOPRIGHT", 0, -4)
	solid(big, "BACKGROUND", 0.043, 0.043, 0.039, 1):SetAllPoints()
	big.icon = big:CreateTexture(nil, "ARTWORK")
	big.icon:SetPoint("TOPLEFT", 2, -2); big.icon:SetPoint("BOTTOMRIGHT", -2, 2)
	outline(big, "OVERLAY", C.gold[1], C.gold[2], C.gold[3], 0.55)
	local ring = CreateFrame("Frame", nil, big)
	ring:SetPoint("TOPLEFT", -4, 4); ring:SetPoint("BOTTOMRIGHT", 4, -4)
	outline(ring, "BORDER", rgb(C.edge))
	big:SetScript("OnEnter", showTip)
	big:SetScript("OnLeave", function() GameTooltip:Hide() end)
	big:SetScript("OnClick", function(self) if self.entry then chatLink(self.entry[3]) end end)
	d.big = big
	d.name = label(d, FONT_BOLD, 22, C.ink)
	d.name:SetPoint("TOPLEFT", 0, -6)
	d.name:SetWidth(DETAIL_W - 92)
	if d.name.SetWordWrap then d.name:SetWordWrap(true) end
	if d.name.SetMaxLines then d.name:SetMaxLines(2) end
	d.sub = label(d, FONT_TEXT, 13.5, C.meta)
	d.sub:SetPoint("TOPLEFT", d.name, "BOTTOMLEFT", 0, -3)
	d.sub:SetWidth(DETAIL_W - 92)
	d.sec1 = section(d, T.obtain)
	d.sec2 = section(d, T.progress)
	d.rows = {}
	for i = 1, 12 do
		local r = {}
		r.key = label(d, FONT_TEXT, 14.5, C.meta)
		r.val = label(d, FONT_TEXT, 14.5, C.text, "RIGHT")
		if r.val.SetWordWrap then r.val:SetWordWrap(true) end
		if r.val.SetMaxLines then r.val:SetMaxLines(2) end
		r.line = solid(d, "BORDER", 1, 1, 1, 0.05)
		r.line:SetHeight(1)
		d.rows[i] = r
	end

	-- page « Paramètres »
	local st = CreateFrame("Frame", nil, frame)
	st:SetPoint("TOPLEFT", M, -TOP)
	st:SetSize(DETAIL_X + DETAIL_W - M, H - TOP - FOOT_Y - 16)
	frame.settings = st
	local GUT = 110
	local function rowLabel(text, y)
		local s = label(st, FONT_TITLE, 12, C.gold)
		s:SetPoint("TOPLEFT", 0, y - 6)
		s:SetText(upper(text))
	end
	rowLabel(T.mode, 0)
	frame.autoBtn = chip(st, "", 190, function() db.auto = not db.auto; refresh() end)
	frame.autoBtn:SetPoint("TOPLEFT", GUT, 0)
	local autoHint = label(st, FONT_TEXT, 13, C.meta)
	autoHint:SetPoint("TOPLEFT", frame.autoBtn, "BOTTOMLEFT", 0, -6)
	autoHint:SetText(T.autoHint)

	rowLabel(T.class, -60)
	frame.classBtn = {}
	for i, cls in ipairs(CLASS_ORDER) do
		local b = chip(st, className(cls), 100, manual(function()
			db.class = cls
			db.spec = ns.CLASS_INFO[cls].specs[1].key
			db.style, db.orient = nil, nil
		end))
		b.tint = CLASS_RGB[cls]
		b:Paint(false)
		local r, c = math.floor((i - 1) / 5), (i - 1) % 5
		b:SetPoint("TOPLEFT", GUT + c * 106, -60 - r * 32)
		frame.classBtn[cls] = b
	end

	rowLabel(T.spec, -136)
	frame.specBtn = {}
	for i = 1, 3 do
		local b = chip(st, "", 160, manual(function()
			local e = ns.CLASS_INFO[db.class].specs[i]
			if e then
				db.spec = e.key
				local _, cls = UnitClass("player")
				if db.class == cls then db.lastSpec = e.key end
				db.style, db.orient = nil, nil
			end
		end))
		b:SetPoint("TOPLEFT", GUT + (i - 1) * 166, -136)
		b.tip = T.tipSpec
		frame.specBtn[i] = b
	end

	rowLabel(T.level, -180)
	local minus = chip(st, "-", 30, manual(function() db.level = math.max(1, db.level - 1) end))
	minus:SetPoint("TOPLEFT", GUT, -180)
	local box = CreateFrame("EditBox", nil, st)
	box:SetSize(44, 26)
	box:SetPoint("LEFT", minus, "RIGHT", 6, 0)
	outline(box, "BORDER", rgb(C.edge))
	setFont(box, FONT_BOLD, 15)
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
	local plus = chip(st, "+", 30, manual(function() db.level = math.min(60, db.level + 1) end))
	plus:SetPoint("LEFT", box, "RIGHT", 6, 0)

	rowLabel(T.style, -224)
	frame.styleBtn = {}
	for i = 1, 5 do -- jusqu'à 5 styles (Chasseur : 4, Chaman Élémentaire : 5)
		local b = chip(st, "", 128, function()
			local e = currentSpec().styles[i]
			if e then db.style = e.key end
			refresh()
		end)
		local r, c = math.floor((i - 1) / 4), (i - 1) % 4
		b:SetPoint("TOPLEFT", GUT + c * 134, -224 - r * 32)
		b.tip = T.tipStyle
		frame.styleBtn[i] = b
	end
	frame.styleHint = label(st, FONT_TEXT, 13.5, C.meta)
	frame.styleHint:SetPoint("TOPLEFT", GUT + 2, -229)
	frame.styleHint:SetText(T.oneStyle)

	rowLabel(T.source, -300)
	frame.srcBtn = {}
	local srcs = { { "ALL", T.srcAll }, { "Q", T.srcQuest }, { "O", T.srcOther } }
	for i, sdef in ipairs(srcs) do
		local b = chip(st, sdef[2], 140, function() db.source = sdef[1]; refresh() end)
		b:SetPoint("TOPLEFT", GUT + (i - 1) * 146, -300)
		frame.srcBtn[sdef[1]] = b
	end

	rowLabel(T.tooltips, -344)
	frame.tipBtn = chip(st, "", 200, function()
		db.tooltips = (db.tooltips == false)
		refresh()
	end)
	frame.tipBtn:SetPoint("TOPLEFT", GUT, -344)

	-- à droite : le personnage, puis le bilan
	local side = CreateFrame("Frame", nil, frame)
	side:SetPoint("TOPLEFT", SIDE_X, -TOP)
	side:SetSize(SIDE_W, H - TOP - FOOT_Y - 16)
	local okm, model = pcall(CreateFrame, "PlayerModel", nil, side)
	if okm and model then
		model:SetPoint("TOPLEFT", 0, 0)
		model:SetPoint("BOTTOMRIGHT", 0, 120)
		frame.model = model
		pcall(function() model:SetUnit("player") end)
	end
	local over = CreateFrame("Frame", nil, side)   -- au-dessus du modèle 3D, sinon il cache la note
	over:SetAllPoints()
	over:SetFrameLevel((okm and model and model:GetFrameLevel() or side:GetFrameLevel()) + 2)
	frame.modelNote = label(over, FONT_TEXT, 12.5, C.meta, "CENTER")
	frame.modelNote:SetPoint("TOP", 0, -2)
	frame.count = label(side, FONT_TITLE, 40, C.ink)
	frame.count:SetPoint("BOTTOMLEFT", 0, 76)
	frame.countOf = label(side, FONT_TITLE, 18, C.meta)
	frame.countOf:SetPoint("BOTTOMLEFT", frame.count, "BOTTOMRIGHT", 6, 5)
	local function statRow(text, y)
		local k = label(side, FONT_TEXT, 14, C.meta)
		k:SetPoint("BOTTOMLEFT", 0, y + 4)
		k:SetText(text)
		local v = label(side, FONT_TEXT, 14, C.text, "RIGHT")
		v:SetPoint("BOTTOMRIGHT", 0, y + 4)
		local l = solid(side, "BORDER", 1, 1, 1, 0.05)
		l:SetPoint("BOTTOMLEFT", 0, y); l:SetPoint("BOTTOMRIGHT", 0, y); l:SetHeight(1)
		return v
	end
	frame.statTop = statRow(T.atBestRow, 48)
	frame.statLeft = statRow(T.toGet, 24)
	frame.statMode = statRow(T.modeRow, 0)
	-- clic sur « Mode » : repasse en automatique sur ton personnage
	local modeBtn = CreateFrame("Button", nil, side)
	modeBtn:SetPoint("BOTTOMLEFT", 0, 0); modeBtn:SetPoint("BOTTOMRIGHT", 0, 0); modeBtn:SetHeight(22)
	modeBtn:SetScript("OnClick", function() db.auto = true; db.style, db.orient = nil, nil; refresh() end)
	modeBtn:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_TOP"); GameTooltip:AddLine(T.autoHint, 1, 1, 1, true); GameTooltip:Show()
	end)
	modeBtn:SetScript("OnLeave", function() GameTooltip:Hide() end)
	frame.modeBtn = modeBtn

	-- pied : aides, données, phase de test
	local footLine = hairline(frame, 0.4)
	footLine:SetPoint("BOTTOMLEFT", M, FOOT_Y); footLine:SetPoint("BOTTOMRIGHT", -M, FOOT_Y)
	local hint = label(frame, FONT_TEXT, 13, C.meta)
	hint:SetPoint("BOTTOMLEFT", M, 24)
	hint:SetText(T.hintLink .. "  ·  " .. T.hintHover .. "  ·  " .. T.hintHelp)
	local data = label(frame, FONT_TEXT, 12.5, C.meta)
	data:SetPoint("LEFT", hint, "RIGHT", 22, 0)
	data:SetText(T.forever .. " · " .. string.format(T.dataLine, ns.BUILD or ""))
	local test = label(frame, FONT_TITLE, 11.5, C.test, "RIGHT")
	test:SetPoint("BOTTOMRIGHT", -M, 26)
	test:SetText(upper(T.test))
	-- un texte ne se survole pas : un bouton posé sur « PHASE DE TEST » porte sa bulle
	local testBtn = CreateFrame("Button", nil, frame)
	testBtn:SetPoint("TOPLEFT", test, "TOPLEFT", -4, 4); testBtn:SetPoint("BOTTOMRIGHT", test, "BOTTOMRIGHT", 4, -4)
	testBtn.tip = T.tipTest
	testBtn:SetScript("OnEnter", showHint)
	testBtn:SetScript("OnLeave", hideHint)
	frame.testBtn = testBtn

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
-- Infobulles BiS en jeu + menu des addons sans taint (TOC)
----------------------------------------------------------------------
local function openVal(v)
	if v == nil or (issecretvalue and issecretvalue(v)) then return nil end
	return v
end

function ns.DecorateTooltip(tooltip, itemID)
	if not (db and db.tooltips ~= false and tooltip and tooltip.AddLine) then return false end
	itemID = openVal(itemID)
	if type(itemID) ~= "number" or not ns.ITEMS[itemID] then return false end
	if db.auto then applyAuto() end
	local info = ns.CLASS_INFO[db.class]
	if not info then return false end
	local sp = currentSpec()
	local style = has(sp.styles, db.style) and db.style or sp.styles[1].key
	local orient = has(sp.orients, db.orient) and db.orient or sp.orients[1].key
	local hit = Logic.ItemRank(db.class, sp.key, Logic.VariantKey(style, orient), db.level, playerFaction(), itemID)
	if not hit then return false end
	if hit.future then
		tooltip:AddLine(string.format(T.tipRankFuture, hit.reqLevel, loc(sp), tostring(hit.score)), 0.55, 0.82, 1)
	elseif hit.rank == 1 then
		tooltip:AddLine(string.format(T.tipRankNow, 1, loc(sp), db.level, tostring(hit.score)), 0.35, 0.95, 0.45)
	else
		tooltip:AddLine(string.format(T.tipRankNow, hit.rank, loc(sp), db.level, tostring(hit.score)), 1, 0.82, 0.25)
	end
	return true
end

local tooltipHooked = false
local function hookItemTooltips()
	if tooltipHooked then return end
	tooltipHooked = true
	if TooltipDataProcessor and TooltipDataProcessor.AddTooltipPostCall and Enum and Enum.TooltipDataType and Enum.TooltipDataType.Item then
		pcall(TooltipDataProcessor.AddTooltipPostCall, Enum.TooltipDataType.Item, function(tooltip, data)
			local id = data and openVal(data.id)
			if type(id) == "number" then pcall(ns.DecorateTooltip, tooltip, id) end
		end)
	elseif GameTooltip and GameTooltip.HookScript then
		pcall(GameTooltip.HookScript, GameTooltip, "OnTooltipSetItem", function(tip)
			if not tip.GetItem then return end
			local _, link = tip:GetItem()
			link = openVal(link)
			local id = type(link) == "string" and tonumber(link:match("item:(%d+)"))
			if id then pcall(ns.DecorateTooltip, tip, id) end
		end)
	end
end

-- Menu des addons de la minicarte déclaré dans 5emeBIS.toc (sans toucher AddonCompartmentFrame -> zéro taint).
function CyclopBiS_OnAddonCompartmentClick(_, inputData)
	if not db then return end
	local btn = type(inputData) == "table" and inputData.buttonName or inputData
	if btn == "RightButton" then
		SlashCmdList["CYCLOPBIS"]("tooltip")
	else
		SlashCmdList["CYCLOPBIS"]("")
	end
end

function CyclopBiS_OnAddonCompartmentEnter(_, line)
	if not GameTooltip then return end
	GameTooltip:SetOwner(line, "ANCHOR_LEFT")
	if GameTooltip_SetTitle then GameTooltip_SetTitle(GameTooltip, "5emeBIS") else GameTooltip:AddLine("5emeBIS", 1, 0.82, 0) end
	GameTooltip:AddLine(T.compTip, 1, 1, 1)
	GameTooltip:Show()
end

function CyclopBiS_OnAddonCompartmentLeave()
	if GameTooltip then GameTooltip:Hide() end
end

----------------------------------------------------------------------
-- Initialisation
----------------------------------------------------------------------
local function say(text)
	if DEFAULT_CHAT_FRAME and DEFAULT_CHAT_FRAME.AddMessage then DEFAULT_CHAT_FRAME:AddMessage(text) else print(text) end
end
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
		-- une seule fois : le premier jour, on dit ce que c'est et comment l'ouvrir
		if not db.welcomed then
			db.welcomed = true
			say("|cffc8b07a" .. T.welcome .. "|r")
		end
		if db.tooltips == nil then db.tooltips = true end
		hookItemTooltips()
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
		if db and db.auto then applyAuto(event == "PLAYER_LEVEL_UP" and arg1 or nil) end
		if frame and frame:IsShown() then later(refresh) end
	end
end)

SLASH_CYCLOPBIS1 = "/bis"
SLASH_CYCLOPBIS2 = "/5bis"
SLASH_CYCLOPBIS3 = "/cyclopbis"

-- une ligne par commande, dans la langue du client
local function printHelp()
	say("|cffc8b07a" .. T.helpTitle .. "|r")
	for _, line in ipairs(T.help) do say(line) end
end

SlashCmdList["CYCLOPBIS"] = function(msg)
	msg = ((msg or ""):lower()):match("^%s*(.-)%s*$")
	local n = tonumber(msg:match("^(%d+)$"))
	local sc = tonumber(((msg:match("^scale%s+([%d.,]+)$") or ""):gsub(",", ".")))  -- « 0,8 » comme « 0.8 »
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
	elseif msg == "tooltip" or msg == "tooltips" or msg == "infobulle" then
		db.tooltips = (db.tooltips == false)
		say("|cffc8b07a" .. (db.tooltips and T.tooltipsOn or T.tooltipsOff) .. "|r")
		refresh()
	elseif msg == "moi" or msg == "me" or msg == "auto" then
		db.auto = true
		db.style, db.orient = nil, nil
		open()
	elseif msg ~= "" then
		-- « aide », « help », « ? », ou un mot inconnu : la liste des commandes plutôt que rien
		printHelp()
	else
		if not frame then build() end
		if frame:IsShown() then frame:Hide() else open() end
	end
end
