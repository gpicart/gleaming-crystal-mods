-- The sixteen badges (docs/dev/card-plan.md, gleaming_card PR 2): who
-- gives each one, where, the gym's type, and how it is drawn.  Pure data.
--
-- Johto's are Crystal's own drawings (the engine's badge sheet, the first
-- frame of TrainerCard_JohtoBadgesOAM's entry `oam`), each given its own
-- colours here: { light, dark } between white and a near-black outline.
-- Crystal draws all eight in one pink and grey palette.
--
-- Kanto's are drawn for this mod, sixteen pixels square, as rows in Gleaming
-- UI's glyph format: '.' clear, a letter in inks[letter] (o outline, a the
-- base, b the light, c the shade, w and d the shine).  Crystal has no art
-- for them.
--
-- `key` is the save's name for the badge (player.badges and
-- player.kantoBadges, the engine's FieldMoves.JOHTO_BADGES and
-- KANTO_BADGES); `class` is the leader's trainer class, for the face's
-- colours (and in Kanto the battle picture the head is cut from: `head` is
-- the top-left corner of the 24x24 cut in the 56x56 picture).
local Badges = {}

-- In the order the card shows them (the gyms' order in the game: Storm
-- before Mineral, though the save's bits have Mineral first).
Badges.JOHTO = {
  { key = "ZEPHYR", name = "Zephyr", leader = "Falkner", town = "Violet City", type = "FLYING",
    class = "FALKNER", face = 1, oam = 1, colours = { { 208, 208, 224 }, { 112, 112, 144 } } },
  { key = "HIVE", name = "Hive", leader = "Bugsy", town = "Azalea Town", type = "BUG",
    class = "BUGSY", face = 2, oam = 2, colours = { { 240, 96, 80 }, { 96, 40, 48 } } },
  { key = "PLAIN", name = "Plain", leader = "Whitney", town = "Goldenrod City", type = "NORMAL",
    class = "WHITNEY", face = 3, oam = 3, colours = { { 248, 208, 72 }, { 176, 112, 24 } } },
  { key = "FOG", name = "Fog", leader = "Morty", town = "Ecruteak City", type = "GHOST",
    class = "MORTY", face = 4, oam = 4, colours = { { 192, 160, 240 }, { 96, 64, 160 } } },
  { key = "STORM", name = "Storm", leader = "Chuck", town = "Cianwood City", type = "FIGHTING",
    class = "CHUCK", face = 5, oam = 6, colours = { { 224, 160, 104 }, { 128, 72, 32 } } },
  { key = "MINERAL", name = "Mineral", leader = "Jasmine", town = "Olivine City", type = "STEEL",
    class = "JASMINE", face = 6, oam = 5, colours = { { 184, 200, 216 }, { 88, 104, 128 } } },
  { key = "GLACIER", name = "Glacier", leader = "Pryce", town = "Mahogany Town", type = "ICE",
    class = "PRYCE", face = 7, oam = 7, colours = { { 160, 224, 248 }, { 40, 128, 200 } } },
  { key = "RISING", name = "Rising", leader = "Clair", town = "Blackthorn City", type = "DRAGON",
    class = "CLAIR", face = 8, oam = 8, colours = { { 120, 144, 240 }, { 40, 40, 112 } } },
}
-- The outline under every Johto badge's colours.
Badges.OUTLINE = { 32, 32, 48 }

Badges.KANTO = {
  { key = "BOULDER", name = "Boulder", leader = "Brock", town = "Pewter City", type = "ROCK", class = "BROCK",
    head = { 14, 1 },
    inks = {
      o = { 48, 40, 40 }, a = { 148, 136, 124 }, b = { 196, 186, 172 }, c = { 100, 90, 82 },
      d = { 64, 56, 52 },
    },
    rows = {
      "................",
      "......oooo......",
      "....oobbbboo....",
      "...obbbbaaaaoo..",
      "..obbbaaaaddaao.",
      "..obbaaaaadaaaco",
      ".obbaaaaaadaaaco",
      ".obaaaddaaaaaaco",
      ".obaaaaddaaaacco",
      "oobaaaaaadaacco.",
      "obaaaaaaaadaacco",
      "oaaacaaaaaaaccco",
      "oaaaacaaaaacccco",
      ".occaacaaaccccco",
      "..ooccccccccooo.",
      "....oooooooo....",
    } },
  { key = "CASCADE", name = "Cascade", leader = "Misty", town = "Cerulean City", type = "WATER", class = "MISTY",
    head = { 20, 0 },
    inks = {
      o = { 16, 48, 120 }, a = { 56, 136, 232 }, b = { 136, 200, 255 }, c = { 32, 88, 184 },
      w = { 232, 248, 255 },
    },
    rows = {
      ".......oo.......",
      "......obao......",
      "......obao......",
      ".....obbaao.....",
      ".....obbaao.....",
      "....obbaaaao....",
      "...obwbaaaaao...",
      "..obwbaaaaaaao..",
      "..obwaaaaaaaao..",
      ".obwbaaaaaaaaco.",
      ".obbaaaaaaaaaco.",
      ".oaaaaawwaaaaco.",
      ".oaawwwaawwwaco.",
      "..oaaaaaaaaaco..",
      "...occaaaaccoo..",
      "....oooooooo....",
    } },
  { key = "THUNDER", name = "Thunder", leader = "Lt. Surge", town = "Vermilion City",
    type = "ELECTRIC", class = "LT_SURGE",
    head = { 17, 2 },
    inks = {
      o = { 112, 64, 8 }, a = { 248, 176, 40 }, b = { 255, 224, 112 }, c = { 216, 128, 24 },
      d = { 255, 248, 184 },
    },
    rows = {
      ".......oo.......",
      ".......oo.......",
      "..ooo.obao.ooo..",
      "..oaaobaaaobao..",
      "..oaaaaaaaaaco..",
      "...oaaaddaaao...",
      "..obaaddddaaao..",
      "oobaaddddddaaaoo",
      "ooaaaddddddaacoo",
      "..oaaaddddaaco..",
      "...oaaaddaaao...",
      "..obaaaaaaaaao..",
      "..oacoaaacoaao..",
      "..ooo.oaco.ooo..",
      ".......oo.......",
      ".......oo.......",
    } },
  { key = "RAINBOW", name = "Rainbow", leader = "Erika", town = "Celadon City", type = "GRASS", class = "ERIKA",
    head = { 15, 5 },
    inks = {
      o = { 48, 40, 64 }, p = { 240, 80, 80 }, q = { 248, 184, 48 }, r = { 88, 200, 96 },
      s = { 72, 144, 240 }, t = { 176, 104, 232 }, y = { 255, 240, 160 },
    },
    rows = {
      "......oooo......",
      ".....oppppo.....",
      ".....oppppo.....",
      "..oooppppppooo..",
      ".otttppppppqqqo.",
      ".otttppppppqqqo.",
      "otttttyyyyqqqqqo",
      "otttttyyyyqqqqqo",
      ".ottssyyyyqqqqo.",
      "..osssyyyyqqqo..",
      "..ossssrrrrrro..",
      "..ossssrrrrrro..",
      "..ossssrrrrrro..",
      "...osssoorrro...",
      "....ooo..ooo....",
      "................",
    } },
  { key = "SOUL", name = "Soul", leader = "Janine", town = "Fuchsia City", type = "POISON", class = "JANINE",
    head = { 19, 6 },
    inks = {
      o = { 104, 24, 64 }, a = { 240, 104, 160 }, b = { 255, 176, 212 }, c = { 192, 56, 120 },
      w = { 255, 248, 252 },
    },
    rows = {
      "................",
      "..oooo....oooo..",
      ".obbbao..obbaao.",
      "obwwbaaooabaaaco",
      "obwbaaaaaaaaaaco",
      "obbaaaaaaaaaaaco",
      "oaaaaaaaaaaaaaco",
      "oaaaaaaaaaaaaaco",
      ".oaaaaaaaaaaaco.",
      ".oaaaaaaaaaaaco.",
      "..oaaaaaaaaaco..",
      "...oaaaaaaaco...",
      "....oaaaaacco...",
      ".....oaaacco....",
      "......occco.....",
      ".......ooo......",
    } },
  { key = "MARSH", name = "Marsh", leader = "Sabrina", town = "Saffron City", type = "PSYCHIC", class = "SABRINA",
    head = { 20, 0 },
    inks = {
      o = { 104, 72, 8 }, a = { 248, 200, 64 }, b = { 255, 232, 144 }, c = { 192, 136, 24 },
    },
    rows = {
      ".......oo.......",
      "....ooobaooo....",
      "...obaaaaaaao...",
      "..obaccccccaao..",
      ".obaccbbbbccaao.",
      ".oaccbaaaabccao.",
      ".oacbaaccaabcao.",
      "obacbaccccabcaao",
      "oaacbaccccabcaco",
      ".oacbaaccaabcao.",
      ".oaccbaaaabccao.",
      ".oaaccbbbbccaco.",
      "..oaaccccccaco..",
      "...oaaaaaaaco...",
      "....oooacooo....",
      ".......oo.......",
    } },
  { key = "VOLCANO", name = "Volcano", leader = "Blaine", town = "Seafoam Islands", type = "FIRE", class = "BLAINE",
    head = { 16, 2 },
    inks = {
      o = { 96, 16, 8 }, a = { 224, 56, 32 }, b = { 248, 136, 40 }, c = { 160, 32, 16 },
      d = { 255, 216, 72 }, w = { 255, 250, 210 },
    },
    rows = {
      ".......o........",
      "......oco....o..",
      "......oaco..oco.",
      "..o..oaaco..oao.",
      ".oco.oabaco.oao.",
      ".oaoobbbaacoobao",
      ".oaobbdbbaacobao",
      "oabbbdddbbaacbao",
      "oabbddddbbbaaao.",
      "oabddwwddbbaaco.",
      "oabdddwwddbbaco.",
      "oaabdddddddbaco.",
      ".oaabbbdddbbaco.",
      "..ocaaabbbaacco.",
      "...occcaaaccoo..",
      "....oooooooo....",
    } },
  { key = "EARTH", name = "Earth", leader = "Blue", town = "Viridian City", type = nil, class = "BLUE",
    head = { 22, 0 },
    inks = {
      o = { 24, 64, 32 }, a = { 64, 168, 80 }, b = { 136, 216, 128 }, c = { 32, 112, 56 },
    },
    rows = {
      "................",
      "...........ooooo",
      ".........oobbbbo",
      ".......oobbbbaao",
      "......obbbbabaao",
      ".....obbbabaaaco",
      "....obbbabaaacco",
      "...obbbcbaaaaco.",
      "...obbcbaaaacco.",
      "..obbcaaaaaccoo.",
      "..obcaaaaaacco..",
      "..ocbaaaaccoo...",
      "..ocaaacccoo....",
      ".ocoooooooo.....",
      ".oco............",
      ".oo.............",
    } },
}

return Badges
