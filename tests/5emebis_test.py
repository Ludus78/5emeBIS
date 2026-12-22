"""5EME BIS out of the game: its picks against wowaddons.gg/gear, and the window against a stand-in WoW API.

    uv run --with lupa python tests/5emebis_test.py

Needs the wowaddons repository beside this one (../wowaddons/site/src/leveling-gear.json),
or WOWADDONS_GEAR_JSON pointing at that file.
"""
import json
import os
import unittest

from lupa import lua51

HERE = os.path.dirname(os.path.abspath(__file__))
ADDON = os.path.join(HERE, "..")
GEAR_JSON = os.environ.get("WOWADDONS_GEAR_JSON") or os.path.join(HERE, "..", "..", "wowaddons", "site", "src", "leveling-gear.json")
CAPS = {"10-19": (1, 19), "20-29": (20, 29), "30-39": (30, 39), "40-49": (40, 49), "50-59": (50, 59), "60": (60, 60)}

# Just enough of the game for Core.lua: frames that accept every call and remember what is shown.
API = r"""
FONTS = {}
W = { locale = "frFR", class = "WARRIOR", level = 60, faction = "Alliance", equipped = {}, talents = nil }
local function stub()
  local o = { _shown = true, _text = "" }
  return setmetatable(o, { __index = function(t, k)
    if k == "GetWidth" or k == "GetHeight" then return function() return 100 end end
    if k == "GetFrameLevel" then return function() return 1 end end
    if k == "GetStringWidth" then return function(self) return 7 * #tostring(self._text or "") end end
    if k == "IsShown" then return function(self) return self._shown end end
    if k == "Show" then return function(self) self._shown = true end end
    if k == "Hide" then return function(self) self._shown = false end end
    if k == "SetShown" then return function(self, v) self._shown = v and true or false end end
    if k == "SetText" then return function(self, v) self._text = v end end
    if k == "GetText" then return function(self) return self._text end end
    if k == "SetScript" then return function(self, ev, fn) self["on" .. ev] = fn end end
    if k == "SetFont" then return function(self, f) self._font = f; FONTS[#FONTS + 1] = f; return true end end
    if k == "GetFont" then return function(self) return self._font end end
    if k == "GetPoint" then return function() return "CENTER", nil, "CENTER", 0, 0 end end
    if k == "CreateTexture" or k == "CreateFontString" or k == "CreateMaskTexture" then return function() return stub() end end
    if type(k) == "string" and k:match("^%u") then return function() end end  -- any other API method
    return nil  -- fields the addon sets itself (tint, entry...)
  end })
end
function CreateFrame() return stub() end
UIParent = stub()
GameTooltip = stub()
UISpecialFrames = {}
STANDARD_TEXT_FONT = "Fonts\\FRIZQT__.TTF"
SlashCmdList = {}
function tinsert(t, v) t[#t + 1] = v end
function GetLocale() return W.locale end
function UnitClass() return W.class, W.class, 1 end
function UnitLevel() return W.level end
function UnitFactionGroup() return W.faction end
function GetInventoryItemID(_, slot) return W.equipped[slot] end
function GetItemInfo() return nil end
function GetNumTalentTabs() return W.talents and #W.talents or 0 end
function GetTalentTabInfo(i) return "tab" .. i, "icon", W.talents[i] end
C_Timer = { After = function(_, fn) fn() end }
"""


def load(locale="frFR", cls="WARRIOR", level=60):
    """Loads the addon's files as the game does: each one gets (folder name, shared namespace)."""
    lua = lua51.LuaRuntime(unpack_returned_tuples=True)
    lua.execute(API)
    w = lua.globals().W
    w.locale, w["class"], w.level = locale, cls, level
    lua.execute("""
      local frames, make = {}, CreateFrame
      CreateFrame = function(...) local f = make(...); frames[#frames + 1] = f; return f end
      FRAMES = frames
    """)
    ns = lua.table()
    compile_ = lua.eval("function(src, name) return assert(loadstring(src, name)) end")
    for f in ("Data.lua", "Logic.lua", "Media.lua", "Locales.lua", "Core.lua"):
        with open(os.path.join(ADDON, f), encoding="utf-8") as fh:
            compile_(fh.read(), f)("5emeBIS", ns)
    return lua, ns


@unittest.skipUnless(os.path.exists(GEAR_JSON), "standalone repo: wowaddons leveling-gear.json not present")
class Parity(unittest.TestCase):
    """The default style and priority give /gear's #1, or an older item /gear itself scores higher."""

    @classmethod
    def setUpClass(cls):
        with open(GEAR_JSON, encoding="utf-8") as fh:
            cls.gear = json.load(fh)
        cls.lua, cls.ns = load()

    def test_number_one_matches_gear(self):
        Logic, info = self.ns.Logic, self.ns.CLASS_INFO
        exact = older = 0
        wrong = []
        for ckey, specs in self.gear["picks"].items():
            for skey, brackets in specs.items():
                spec = next(s for s in info[ckey.upper()].specs.values() if s.gear == skey)
                variant = spec.styles[1].key + "_MAIN"
                for b, slots in brackets.items():
                    lo, cap = CAPS[b]
                    for grp, picks in slots.items():
                        if not picks:
                            continue
                        exclude = None
                        if grp == "offhand":  # as in the game: the off hand never repeats the main hand's #1
                            mh = Logic.Ranked(Logic.List(ckey.upper(), spec.key, variant, "mainhand"), cap, "", "ALL")[1]
                            exclude = mh[3] if mh else None
                        ranked = Logic.Ranked(Logic.List(ckey.upper(), spec.key, variant, grp), cap, "", "ALL", exclude)
                        top = ranked[1]
                        if top is None:
                            wrong.append((ckey, skey, b, grp, picks[0][0], None))
                        elif top[3] == picks[0][0]:
                            exact += 1
                        elif top[2] >= picks[0][1] and top[1] < lo:
                            older += 1
                        else:
                            wrong.append((ckey, skey, b, grp, picks[0][0], top[3]))
        self.assertEqual(wrong, [])
        self.assertGreater(exact, 0.75 * (exact + older))

    def test_only_gear_items(self):
        ids = {int(k) for k in self.gear["items"]}
        for iid in self.ns.ITEMS.keys():
            self.assertIn(iid, ids)
        for bad in (18970, 21126, 18861, 22656):  # test ring, AQ40, Molten Core, Naxxramas (audit 2026-12-06)
            self.assertIsNone(self.ns.ITEMS[bad])

    def test_every_variant_has_gear_at_60(self):
        for ckey, c in self.ns.CLASS_INFO.items():
            for s in c.specs.values():
                for st in s.styles.values():
                    for o in s.orients.values():
                        v = self.ns.BIS[ckey][s.key][st.key + "_" + o.key]
                        self.assertIsNotNone(v, (ckey, s.key, st.key, o.key))
                        self.assertTrue(len(self.ns.Logic.Ranked(v.head, 60, "", "ALL")) > 0, (ckey, s.key, st.key, o.key))

    def test_faction_locked_items_stay_on_their_side(self):
        Logic = self.ns.Logic
        for ckey in ("PALADIN", "SHAMAN"):
            for s in self.ns.CLASS_INFO[ckey].specs.values():
                for grp, lst in self.ns.BIS[ckey][s.key][s.styles[1].key + "_MAIN"].items():
                    for level in (19, 39, 60):
                        for e in Logic.Ranked(lst, level, "A", "ALL").values():
                            self.assertNotEqual(Logic.FactionOf(e[3]), "H")
                        for e in Logic.Ranked(lst, level, "H", "ALL").values():
                            self.assertNotEqual(Logic.FactionOf(e[3]), "A")

    def test_quest_filter(self):
        Logic = self.ns.Logic
        lst = self.ns.BIS.WARRIOR.ARMS["2H_MAIN"].chest
        for e in Logic.Ranked(lst, 40, "", "Q").values():
            self.assertTrue(Logic.IsQuest(e[3]))

    def test_next_upgrade_is_later_and_better(self):
        Logic = self.ns.Logic
        lst = self.ns.BIS.MAGE.FROST["REC_MAIN"].chest
        top = Logic.Ranked(lst, 20, "", "ALL")[1]
        up = Logic.NextUpgrade(lst, 20, "", "ALL", top)
        self.assertIsNotNone(up)
        self.assertGreater(up[1], 20)
        self.assertGreater(up[2], top[2])


class Window(unittest.TestCase):
    def boot(self, locale="frFR", cls="WARRIOR", level=60, talents=None):
        """Login, then /bis: the window opens on the character."""
        lua, ns = load(locale=locale, cls=cls, level=level)
        g = lua.globals()
        if talents:
            g.W.talents = lua.table(*talents)
        ev = next(f for f in g.FRAMES.values() if f.onOnEvent)  # Core.lua's event frame
        ev.onOnEvent(ev, "ADDON_LOADED", "5emeBIS")
        ev.onOnEvent(ev, "PLAYER_LOGIN")
        g.SlashCmdList.CYCLOPBIS("")
        frame = next(f for f in g.FRAMES.values() if f.slots)
        return lua, ns, g, frame

    def test_fury_never_shows_the_same_weapon_twice(self):
        _, _, g, frame = self.boot(cls="WARRIOR", level=60)
        self.assertEqual(g.CyclopBiSDB.spec, "ARMS")  # no talents in the stand-in: first spec
        g.CyclopBiSDB.spec, g.CyclopBiSDB.lastSpec, g.CyclopBiSDB.style = "FURY", "FURY", "DW"
        g.SlashCmdList.CYCLOPBIS("")  # close
        g.SlashCmdList.CYCLOPBIS("")  # open again on Fury
        mh, oh = frame.slots.mainhand.entry, frame.slots.offhand.entry
        self.assertIsNotNone(mh)
        self.assertIsNotNone(oh)
        self.assertNotEqual(mh[3], oh[3])

    def test_spec_comes_from_the_fullest_talent_tab(self):
        # game tab order: Paladin Holy / Protection / Retribution, Mage Arcane / Fire / Frost, Hunter BM / MM / Survival
        for cls, talents, spec in (("PALADIN", (31, 5, 0), "HOLY"), ("MAGE", (0, 0, 31), "FROST"),
                                   ("HUNTER", (0, 31, 5), "MARKS"), ("SHAMAN", (0, 31, 0), "ENHANCEMENT")):
            _, _, g, _ = self.boot(cls=cls, level=60, talents=talents)
            self.assertEqual(g.CyclopBiSDB.spec, spec, cls)

    def test_every_style_has_a_button(self):
        _, ns, g, frame = self.boot(cls="SHAMAN", level=50, talents=(31, 0, 0))
        styles = [s.key for s in ns.CLASS_INFO.SHAMAN.specs[1].styles.values()]
        self.assertEqual(len(styles), 5)
        shown = [b for b in frame.styleBtn.values() if b._shown]
        self.assertEqual(len(shown), 5)

    def test_tabs_lists_and_mode(self):
        _, ns, g, frame = self.boot(cls="HUNTER", level=40, talents=(31, 0, 0))
        db = g.CyclopBiSDB
        # Settings tab swaps the page and back
        frame.tabSettings.onOnClick(frame.tabSettings)
        self.assertTrue(frame.settings._shown)
        self.assertFalse(frame.gear._shown)
        frame.tabSettings.onOnClick(frame.tabSettings)
        self.assertTrue(frame.gear._shown)
        # the style list opens with the spec's styles; picking Crossbow changes the style
        frame.styleDrop.onOnClick(frame.styleDrop)
        self.assertTrue(frame.styleMenu._shown)
        frame.styleMenu.onOnShow(frame.styleMenu)
        self.assertEqual([it.text._text for it in frame.styleMenu["items"].values() if it._shown][-1], "Arbalète")
        frame.styleMenu["items"][4].onOnClick(frame.styleMenu["items"][4])
        self.assertEqual(db.style, "ARBA")
        self.assertFalse(frame.styleMenu._shown)
        self.assertEqual(frame.styleDrop.val._text, "Arbalète")
        # the priority list
        frame.orientMenu.onOnShow(frame.orientMenu)
        frame.orientMenu["items"][2].onOnClick(frame.orientMenu["items"][2])
        self.assertEqual(db.orient, "SURV")
        # a spec tab is manual and goes back to the gear page; « Mode » goes back to automatic
        frame.tabSettings.onOnClick(frame.tabSettings)
        frame.specTab[2].onOnClick(frame.specTab[2])
        self.assertEqual(db.spec, "MARKS")
        self.assertFalse(db.auto)
        self.assertTrue(frame.gear._shown)
        self.assertEqual(frame.statMode._text, "Manuel")
        frame.modeBtn.onOnClick(frame.modeBtn)
        self.assertTrue(db.auto)
        self.assertEqual(db.spec, "BEAST")

    def test_sheet_follows_hover_then_comes_back_to_the_chosen_slot(self):
        _, ns, g, frame = self.boot(cls="WARRIOR", level=60)
        self.assertEqual(frame.sel, "head")
        head = frame.slots.head
        self.assertIn("Tête", frame.detail.sub._text)
        legs = frame.slots.legs
        legs.onOnEnter(legs)
        self.assertIn("Jambes", frame.detail.sub._text)
        self.assertEqual(frame.detail.big.entry[3], legs.entry[3])
        legs.onOnLeave(legs)
        self.assertIn("Tête", frame.detail.sub._text)
        legs.onOnClick(legs)
        self.assertEqual(frame.sel, "legs")
        self.assertIn("Jambes", frame.detail.sub._text)
        # the sheet: sources first, then progress; a 60 has nothing better later
        rows = [(r.key._text, r.val._text) for r in frame.detail.rows.values() if r.key._shown]
        keys = [k for k, _ in rows]
        self.assertIn("Faction", keys)
        self.assertIn(("Mieux au niveau", "rien de mieux ensuite"), rows)
        self.assertIn("Équipé", keys)

    def test_own_spec_tab_keeps_automatic_mode(self):
        _, ns, g, frame = self.boot(cls="HUNTER", level=40, talents=(31, 0, 0))
        frame.tabSettings.onOnClick(frame.tabSettings)
        frame.specTab[1].onOnClick(frame.specTab[1])  # the spec already shown
        self.assertTrue(g.CyclopBiSDB.auto)
        self.assertTrue(frame.gear._shown)

    def test_second_ring_does_not_claim_nothing_better(self):
        _, ns, g, frame = self.boot(cls="WARRIOR", level=60)
        ring2 = frame.slots.ring2
        self.assertIsNotNone(ring2.entry)
        ring2.onOnClick(ring2)
        keys = [r.key._text for r in frame.detail.rows.values() if r.key._shown]
        self.assertNotIn("Mieux au niveau", keys)

    def test_two_hand_style_hides_one_hand_weapon_cells(self):
        _, ns, g, frame = self.boot(cls="WARRIOR", level=60)
        g.CyclopBiSDB.style = "2H"
        g.SlashCmdList.CYCLOPBIS("")
        g.SlashCmdList.CYCLOPBIS("")
        self.assertTrue(frame.slots.twohand._shown)
        self.assertFalse(frame.slots.offhand._shown)
        self.assertIsNone(frame.slots.offhand.entry)

    def test_v103_hunter_spec_key_still_known(self):
        keys = [s.key for s in load()[1].CLASS_INFO.HUNTER.specs.values()]
        self.assertEqual(keys, ["BEAST", "MARKS", "SURVIVAL"])

    def test_english_client_gets_english(self):
        _, ns, _, frame = self.boot(locale="enUS", cls="MAGE", level=30)
        self.assertEqual(ns.LANG, "en")
        self.assertIn("Mage", frame.summary._text)
        self.assertIn("level 30", frame.summary._text)
        self.assertIn("Head", frame.detail.sub._text)
        self.assertEqual(frame.groupTitle.Armor._text, "ARMOR")

    def chat(self, g, lua):
        """Records what the addon prints in the chat frame."""
        lines = lua.table()
        g.DEFAULT_CHAT_FRAME = lua.eval("function(t) return { AddMessage = function(_, m) t[#t + 1] = m end } end")(lines)
        return lines

    def test_help_lists_every_command_in_french(self):
        lua, _, g, frame = self.boot(locale="frFR", cls="MAGE", level=30)
        for word in ("aide", "help", " Aide "):
            lines = self.chat(g, lua)
            g.SlashCmdList.CYCLOPBIS(word)
            text = list(lines.values())
            self.assertTrue(frame._shown, word)  # help leaves the window as it was
            for cmd in ("/bis moi", "/bis auto", "/bis reset", "/bis scale", "/bis 40"):
                self.assertEqual(len([l for l in text if l.startswith(cmd + " ")]), 1, (word, cmd))
            self.assertIn("/bis reset : remet la fenêtre au centre de l'écran", text)

    def test_help_in_english(self):
        lua, _, g, _ = self.boot(locale="enUS", cls="MAGE", level=30)
        lines = self.chat(g, lua)
        g.SlashCmdList.CYCLOPBIS("help")
        text = list(lines.values())
        self.assertIn("/bis reset: puts the window back in the middle of the screen", text)
        self.assertEqual(len([l for l in text if l.startswith("/bis scale")]), 1)

    def test_unknown_word_prints_help_not_toggle(self):
        lua, _, g, frame = self.boot(locale="frFR", cls="MAGE", level=30)
        lines = self.chat(g, lua)
        g.SlashCmdList.CYCLOPBIS("blabla")
        self.assertTrue(frame._shown)
        self.assertGreater(len(lines), 5)

    def hover(self, lua, g, widget):
        """Hovers a control and returns the tooltip's lines."""
        lines = lua.table()
        g.GameTooltip.AddLine = lua.eval("function(t) return function(_, m) t[#t + 1] = m end end")(lines)
        widget.onOnEnter(widget)
        widget.onOnLeave(widget)
        return list(lines.values())

    def test_jargon_controls_explain_themselves(self):
        for locale, words in (("frFR", ("spécialisation", "armes", "Hardcore", "Hardcore", "Survie", "test")),
                              ("enUS", ("specialization", "weapons", "Hardcore", "Hardcore", "Survival", "testing"))):
            lua, _, g, frame = self.boot(locale=locale, cls="WARRIOR", level=40)
            frame.orientMenu.onOnShow(frame.orientMenu)
            items = {it.text._text: it for it in frame.orientMenu["items"].values() if it._shown}
            hc = items["HC" if locale == "frFR" else "Hardcore"]
            surv = items["Survie" if locale == "frFR" else "Survival"]
            controls = (frame.specBtn[1], frame.styleDrop, frame.orientDrop, hc, surv, frame.testBtn)
            for widget, word in zip(controls, words):
                tip = self.hover(lua, g, widget)
                self.assertEqual(len(tip), 1, (locale, word))
                self.assertIn(word, tip[0], locale)
                self.assertEqual(tip[0].count(". "), 0, tip[0])  # one sentence
            self.assertTrue(self.hover(lua, g, frame.specTab[1]))
            self.assertTrue(self.hover(lua, g, frame.styleBtn[1]))
            # a choice with nothing to explain shows no bubble
            main = items["DPS"]
            self.assertEqual(self.hover(lua, g, main), [])

    def test_french_client_gets_french(self):
        _, ns, _, frame = self.boot(locale="frFR", cls="MAGE", level=30)
        self.assertEqual(ns.LANG, "fr")
        self.assertIn("niveau 30", frame.summary._text)
        self.assertIn("Tête", frame.detail.sub._text)
        self.assertEqual(frame.tabSettings.text._text, "PARAMÈTRES")
        self.assertTrue(frame.slots.chest.entry is not None)

    # --- first login, compartment, the 11 languages, fonts ---------------------------------------
    def login(self, locale, cls="MAGE"):
        lua, ns = load(locale=locale, cls=cls, level=30)
        g = lua.globals()
        lines = self.chat(g, lua)
        g.CyclopBiSDB = None
        # AddonCompartmentFrame must never be touched (taint-free TOC compartment).
        g.AddonCompartmentFrame = lua.eval('setmetatable({}, { __index = function(_, k) error("taint:" .. k) end })')
        g.LOCALIZED_CLASS_NAMES_MALE = lua.table(MAGE="Маг")
        ev = next(f for f in g.FRAMES.values() if f.onOnEvent)
        ev.onOnEvent(ev, "ADDON_LOADED", "5emeBIS")
        return lua, ns, g, ev, lines

    def test_first_login_says_how_to_open_once_and_uses_toc_compartment(self):
        lua, ns, g, ev, lines = self.login("enUS")
        ev.onOnEvent(ev, "PLAYER_LOGIN")
        self.assertEqual(len(lines), 1)
        self.assertIn("/bis", lines[1])
        with open(os.path.join(ADDON, "5emeBIS.toc"), encoding="utf-8") as f:
            toc = dict(l[3:].strip().split(": ", 1) for l in f if l.startswith("## ") and ": " in l)
        self.assertEqual(toc["Author"], "Ludus")
        click = g[toc["AddonCompartmentFunc"]]
        enter = g[toc["AddonCompartmentFuncOnEnter"]]
        leave = g[toc["AddonCompartmentFuncOnLeave"]]
        self.assertTrue(click and enter and leave)
        click("5emeBIS", "LeftButton")  # clicking the compartment line opens the window
        self.assertTrue(next(f for f in g.FRAMES.values() if f.slots)._shown)
        click("5emeBIS", "RightButton")  # right-click toggles BiS tooltips
        self.assertFalse(g.CyclopBiSDB.tooltips)
        enter("5emeBIS", g.UIParent)
        leave("5emeBIS", g.UIParent)
        before = len(lines)
        ev.onOnEvent(ev, "PLAYER_LOGIN")  # second login of the same account: silent
        self.assertEqual(len(lines), before)

    def test_every_client_language_is_translated(self):
        en = self.boot(locale="enUS")[1].T
        for locale in ("deDE", "esES", "esMX", "itIT", "ptBR", "ruRU", "koKR", "zhCN", "zhTW"):
            T = self.boot(locale=locale)[1].T
            for key, val in en.items():
                self.assertIn(key, T, (locale, key))
                if isinstance(val, str):
                    for spec in ("%d", "%s", "%.1f", "%.2f"):
                        self.assertEqual(T[key].count(spec), val.count(spec), (locale, key, spec))
            for key in ("welcome", "helpTitle", "settings", "obtain", "tipSpec"):
                self.assertNotEqual(T[key], en[key], (locale, key))
            self.assertEqual(len(T.help), len(en.help), locale)
            for k in en.slot:
                self.assertTrue(T.slot[k], (locale, k))
            self.assertIn("/bis 40", T.help[4])

    def test_cyrillic_cjk_clients_use_the_game_font(self):
        for locale, game in (("ruRU", True), ("koKR", True), ("zhCN", True), ("zhTW", True), ("deDE", False)):
            lua, ns, g, ev, lines = self.login(locale)
            g.FONTS = lua.table()
            ev.onOnEvent(ev, "PLAYER_LOGIN")
            g.SlashCmdList.CYCLOPBIS("")
            fonts = set(g.FONTS.values())
            own = {f for f in fonts if "AddOns" in f}
            self.assertEqual(not own, game, (locale, fonts))
            if locale == "ruRU":  # the class comes from the client, in its own alphabet
                frame = next(f for f in g.FRAMES.values() if f.slots)
                self.assertIn("Маг", frame.summary._text)

    def test_scale_accepts_a_decimal_comma_and_me_is_an_alias(self):
        lua, _, g, frame = self.boot(locale="enUS", cls="MAGE", level=30)
        g.SlashCmdList.CYCLOPBIS("scale 0,8")
        self.assertAlmostEqual(g.CyclopBiSDB.scale, 0.8)
        g.SlashCmdList.CYCLOPBIS("40")
        self.assertEqual(g.CyclopBiSDB.auto, False)
        g.SlashCmdList.CYCLOPBIS("me")
        self.assertEqual(g.CyclopBiSDB.auto, True)

    def test_last_spec_is_not_borrowed_from_another_character(self):
        lua, _, g, frame = self.boot(locale="enUS", cls="MAGE", level=5)
        db = g.CyclopBiSDB
        db.lastSpec, db.lastSpecChar = "FROST", "Someone-Else"
        g.SlashCmdList.CYCLOPBIS("")
        g.SlashCmdList.CYCLOPBIS("")
        g.SlashCmdList.CYCLOPBIS("me")
        self.assertNotEqual(db.spec, "FROST")

    def test_item_tooltip_bis_tags_and_level_up_refresh(self):
        lua, ns, g, frame = self.boot(locale="frFR", cls="WARRIOR", level=40)
        head_id = frame.slots.head.entry[3]
        tip_lines = lua.table()
        tip = lua.eval("function(t) return { AddLine = function(_, m) t[#t + 1] = m end } end")(tip_lines)
        self.assertTrue(ns.DecorateTooltip(tip, head_id))
        self.assertEqual(len(tip_lines), 1)
        self.assertIn("#1 BiS", tip_lines[1])
        # Toggling tooltips off silences decoration.
        g.SlashCmdList.CYCLOPBIS("tooltip")
        self.assertFalse(g.CyclopBiSDB.tooltips)
        self.assertFalse(ns.DecorateTooltip(tip, head_id))
        # PLAYER_LEVEL_UP updates level immediately from its argument.
        ev = next(f for f in g.FRAMES.values() if f.onOnEvent)
        ev.onOnEvent(ev, "PLAYER_LEVEL_UP", 41)
        self.assertEqual(g.CyclopBiSDB.level, 41)
        # Runner-up (#2) is displayed in the detail sheet.
        rows = [r.key._text for r in frame.detail.rows.values() if r.key._shown]
        self.assertIn("2e choix", rows)


if __name__ == "__main__":
    unittest.main()
