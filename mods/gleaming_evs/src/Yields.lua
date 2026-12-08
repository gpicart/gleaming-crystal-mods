-- What each species gives when it is defeated: the modern games' effort
-- value yields (Generation 3 onward, as the current games still have them),
-- 1 to 3 EVs in all, keyed by the species' id as gen1recomp names Crystal's
-- 251.  A fact of the games, like a base stat; typed here, never read from
-- the ROM.
--
-- Keys are Evs.ORDER's: hp, attack, defense, speed, specialAttack,
-- specialDefense.  A stat a species does not give is left out.
local Yields = {}

Yields.BY_SPECIES = {
  BULBASAUR  = { specialAttack = 1 },  -- 001
  IVYSAUR    = { specialAttack = 1, specialDefense = 1 },  -- 002
  VENUSAUR   = { specialAttack = 2, specialDefense = 1 },  -- 003
  CHARMANDER = { speed = 1 },  -- 004
  CHARMELEON = { speed = 1, specialAttack = 1 },  -- 005
  CHARIZARD  = { specialAttack = 3 },  -- 006
  SQUIRTLE   = { defense = 1 },  -- 007
  WARTORTLE  = { defense = 1, specialDefense = 1 },  -- 008
  BLASTOISE  = { specialDefense = 3 },  -- 009
  CATERPIE   = { hp = 1 },  -- 010
  METAPOD    = { defense = 2 },  -- 011
  BUTTERFREE = { specialAttack = 2, specialDefense = 1 },  -- 012
  WEEDLE     = { speed = 1 },  -- 013
  KAKUNA     = { defense = 2 },  -- 014
  BEEDRILL   = { attack = 2, specialDefense = 1 },  -- 015
  PIDGEY     = { speed = 1 },  -- 016
  PIDGEOTTO  = { speed = 2 },  -- 017
  PIDGEOT    = { speed = 3 },  -- 018
  RATTATA    = { speed = 1 },  -- 019
  RATICATE   = { speed = 2 },  -- 020
  SPEAROW    = { speed = 1 },  -- 021
  FEAROW     = { speed = 2 },  -- 022
  EKANS      = { attack = 1 },  -- 023
  ARBOK      = { attack = 2 },  -- 024
  PIKACHU    = { speed = 2 },  -- 025
  RAICHU     = { speed = 3 },  -- 026
  SANDSHREW  = { defense = 1 },  -- 027
  SANDSLASH  = { defense = 2 },  -- 028
  NIDORAN_F  = { hp = 1 },  -- 029
  NIDORINA   = { hp = 2 },  -- 030
  NIDOQUEEN  = { hp = 3 },  -- 031
  NIDORAN_M  = { attack = 1 },  -- 032
  NIDORINO   = { attack = 2 },  -- 033
  NIDOKING   = { attack = 3 },  -- 034
  CLEFAIRY   = { hp = 2 },  -- 035
  CLEFABLE   = { hp = 3 },  -- 036
  VULPIX     = { speed = 1 },  -- 037
  NINETALES  = { speed = 1, specialDefense = 1 },  -- 038
  JIGGLYPUFF = { hp = 2 },  -- 039
  WIGGLYTUFF = { hp = 3 },  -- 040
  ZUBAT      = { speed = 1 },  -- 041
  GOLBAT     = { speed = 2 },  -- 042
  ODDISH     = { specialAttack = 1 },  -- 043
  GLOOM      = { specialAttack = 2 },  -- 044
  VILEPLUME  = { specialAttack = 3 },  -- 045
  PARAS      = { attack = 1 },  -- 046
  PARASECT   = { attack = 2, defense = 1 },  -- 047
  VENONAT    = { specialDefense = 1 },  -- 048
  VENOMOTH   = { speed = 1, specialAttack = 1 },  -- 049
  DIGLETT    = { speed = 1 },  -- 050
  DUGTRIO    = { speed = 2 },  -- 051
  MEOWTH     = { speed = 1 },  -- 052
  PERSIAN    = { speed = 2 },  -- 053
  PSYDUCK    = { specialAttack = 1 },  -- 054
  GOLDUCK    = { specialAttack = 2 },  -- 055
  MANKEY     = { attack = 1 },  -- 056
  PRIMEAPE   = { attack = 2 },  -- 057
  GROWLITHE  = { attack = 1 },  -- 058
  ARCANINE   = { attack = 2 },  -- 059
  POLIWAG    = { speed = 1 },  -- 060
  POLIWHIRL  = { speed = 2 },  -- 061
  POLIWRATH  = { defense = 3 },  -- 062
  ABRA       = { specialAttack = 1 },  -- 063
  KADABRA    = { specialAttack = 2 },  -- 064
  ALAKAZAM   = { specialAttack = 3 },  -- 065
  MACHOP     = { attack = 1 },  -- 066
  MACHOKE    = { attack = 2 },  -- 067
  MACHAMP    = { attack = 3 },  -- 068
  BELLSPROUT = { attack = 1 },  -- 069
  WEEPINBELL = { attack = 2 },  -- 070
  VICTREEBEL = { attack = 3 },  -- 071
  TENTACOOL  = { specialDefense = 1 },  -- 072
  TENTACRUEL = { specialDefense = 2 },  -- 073
  GEODUDE    = { defense = 1 },  -- 074
  GRAVELER   = { defense = 2 },  -- 075
  GOLEM      = { defense = 3 },  -- 076
  PONYTA     = { speed = 1 },  -- 077
  RAPIDASH   = { speed = 2 },  -- 078
  SLOWPOKE   = { hp = 1 },  -- 079
  SLOWBRO    = { defense = 2 },  -- 080
  MAGNEMITE  = { specialAttack = 1 },  -- 081
  MAGNETON   = { specialAttack = 2 },  -- 082
  FARFETCH_D = { attack = 1 },  -- 083
  DODUO      = { attack = 1 },  -- 084
  DODRIO     = { attack = 2 },  -- 085
  SEEL       = { specialDefense = 1 },  -- 086
  DEWGONG    = { specialDefense = 2 },  -- 087
  GRIMER     = { hp = 1 },  -- 088
  MUK        = { hp = 1, attack = 1 },  -- 089
  SHELLDER   = { defense = 1 },  -- 090
  CLOYSTER   = { defense = 2 },  -- 091
  GASTLY     = { specialAttack = 1 },  -- 092
  HAUNTER    = { specialAttack = 2 },  -- 093
  GENGAR     = { specialAttack = 3 },  -- 094
  ONIX       = { defense = 1 },  -- 095
  DROWZEE    = { specialDefense = 1 },  -- 096
  HYPNO      = { specialDefense = 2 },  -- 097
  KRABBY     = { attack = 1 },  -- 098
  KINGLER    = { attack = 2 },  -- 099
  VOLTORB    = { speed = 1 },  -- 100
  ELECTRODE  = { speed = 2 },  -- 101
  EXEGGCUTE  = { defense = 1 },  -- 102
  EXEGGUTOR  = { specialAttack = 2 },  -- 103
  CUBONE     = { defense = 1 },  -- 104
  MAROWAK    = { defense = 2 },  -- 105
  HITMONLEE  = { attack = 2 },  -- 106
  HITMONCHAN = { specialDefense = 2 },  -- 107
  LICKITUNG  = { hp = 2 },  -- 108
  KOFFING    = { defense = 1 },  -- 109
  WEEZING    = { defense = 2 },  -- 110
  RHYHORN    = { defense = 1 },  -- 111
  RHYDON     = { attack = 2 },  -- 112
  CHANSEY    = { hp = 2 },  -- 113
  TANGELA    = { defense = 1 },  -- 114
  KANGASKHAN = { hp = 2 },  -- 115
  HORSEA     = { specialAttack = 1 },  -- 116
  SEADRA     = { defense = 1, specialAttack = 1 },  -- 117
  GOLDEEN    = { attack = 1 },  -- 118
  SEAKING    = { attack = 2 },  -- 119
  STARYU     = { speed = 1 },  -- 120
  STARMIE    = { speed = 2 },  -- 121
  MR__MIME   = { specialDefense = 2 },  -- 122
  SCYTHER    = { attack = 1 },  -- 123
  JYNX       = { specialAttack = 2 },  -- 124
  ELECTABUZZ = { speed = 2 },  -- 125
  MAGMAR     = { specialAttack = 2 },  -- 126
  PINSIR     = { attack = 2 },  -- 127
  TAUROS     = { attack = 1, speed = 1 },  -- 128
  MAGIKARP   = { speed = 1 },  -- 129
  GYARADOS   = { attack = 2 },  -- 130
  LAPRAS     = { hp = 2 },  -- 131
  DITTO      = { hp = 1 },  -- 132
  EEVEE      = { specialDefense = 1 },  -- 133
  VAPOREON   = { hp = 2 },  -- 134
  JOLTEON    = { speed = 2 },  -- 135
  FLAREON    = { attack = 2 },  -- 136
  PORYGON    = { specialAttack = 1 },  -- 137
  OMANYTE    = { defense = 1 },  -- 138
  OMASTAR    = { defense = 2 },  -- 139
  KABUTO     = { defense = 1 },  -- 140
  KABUTOPS   = { attack = 2 },  -- 141
  AERODACTYL = { speed = 2 },  -- 142
  SNORLAX    = { hp = 2 },  -- 143
  ARTICUNO   = { specialDefense = 3 },  -- 144
  ZAPDOS     = { specialAttack = 3 },  -- 145
  MOLTRES    = { specialAttack = 3 },  -- 146
  DRATINI    = { attack = 1 },  -- 147
  DRAGONAIR  = { attack = 2 },  -- 148
  DRAGONITE  = { attack = 3 },  -- 149
  MEWTWO     = { specialAttack = 3 },  -- 150
  MEW        = { hp = 3 },  -- 151
  CHIKORITA  = { specialDefense = 1 },  -- 152
  BAYLEEF    = { defense = 1, specialDefense = 1 },  -- 153
  MEGANIUM   = { defense = 1, specialDefense = 2 },  -- 154
  CYNDAQUIL  = { speed = 1 },  -- 155
  QUILAVA    = { speed = 1, specialAttack = 1 },  -- 156
  TYPHLOSION = { specialAttack = 3 },  -- 157
  TOTODILE   = { attack = 1 },  -- 158
  CROCONAW   = { attack = 1, defense = 1 },  -- 159
  FERALIGATR = { attack = 2, defense = 1 },  -- 160
  SENTRET    = { attack = 1 },  -- 161
  FURRET     = { speed = 2 },  -- 162
  HOOTHOOT   = { hp = 1 },  -- 163
  NOCTOWL    = { hp = 2 },  -- 164
  LEDYBA     = { specialDefense = 1 },  -- 165
  LEDIAN     = { specialDefense = 2 },  -- 166
  SPINARAK   = { attack = 1 },  -- 167
  ARIADOS    = { attack = 2 },  -- 168
  CROBAT     = { speed = 3 },  -- 169
  CHINCHOU   = { hp = 1 },  -- 170
  LANTURN    = { hp = 2 },  -- 171
  PICHU      = { speed = 1 },  -- 172
  CLEFFA     = { specialDefense = 1 },  -- 173
  IGGLYBUFF  = { hp = 1 },  -- 174
  TOGEPI     = { specialDefense = 1 },  -- 175
  TOGETIC    = { specialDefense = 2 },  -- 176
  NATU       = { specialAttack = 1 },  -- 177
  XATU       = { speed = 1, specialAttack = 1 },  -- 178
  MAREEP     = { specialAttack = 1 },  -- 179
  FLAAFFY    = { specialAttack = 2 },  -- 180
  AMPHAROS   = { specialAttack = 3 },  -- 181
  BELLOSSOM  = { specialDefense = 3 },  -- 182
  MARILL     = { hp = 2 },  -- 183
  AZUMARILL  = { hp = 3 },  -- 184
  SUDOWOODO  = { defense = 2 },  -- 185
  POLITOED   = { specialDefense = 3 },  -- 186
  HOPPIP     = { specialDefense = 1 },  -- 187
  SKIPLOOM   = { speed = 2 },  -- 188
  JUMPLUFF   = { speed = 3 },  -- 189
  AIPOM      = { speed = 1 },  -- 190
  SUNKERN    = { specialAttack = 1 },  -- 191
  SUNFLORA   = { specialAttack = 2 },  -- 192
  YANMA      = { speed = 1 },  -- 193
  WOOPER     = { hp = 1 },  -- 194
  QUAGSIRE   = { hp = 2 },  -- 195
  ESPEON     = { specialAttack = 2 },  -- 196
  UMBREON    = { specialDefense = 2 },  -- 197
  MURKROW    = { speed = 1 },  -- 198
  SLOWKING   = { specialDefense = 2 },  -- 199
  MISDREAVUS = { specialDefense = 1 },  -- 200
  UNOWN      = { attack = 1, specialAttack = 1 },  -- 201
  WOBBUFFET  = { hp = 2 },  -- 202
  GIRAFARIG  = { specialAttack = 2 },  -- 203
  PINECO     = { defense = 1 },  -- 204
  FORRETRESS = { defense = 2 },  -- 205
  DUNSPARCE  = { hp = 1 },  -- 206
  GLIGAR     = { defense = 1 },  -- 207
  STEELIX    = { defense = 2 },  -- 208
  SNUBBULL   = { attack = 1 },  -- 209
  GRANBULL   = { attack = 2 },  -- 210
  QWILFISH   = { attack = 1 },  -- 211
  SCIZOR     = { attack = 2 },  -- 212
  SHUCKLE    = { defense = 1, specialDefense = 1 },  -- 213
  HERACROSS  = { attack = 2 },  -- 214
  SNEASEL    = { speed = 1 },  -- 215
  TEDDIURSA  = { attack = 1 },  -- 216
  URSARING   = { attack = 2 },  -- 217
  SLUGMA     = { specialAttack = 1 },  -- 218
  MAGCARGO   = { defense = 2 },  -- 219
  SWINUB     = { attack = 1 },  -- 220
  PILOSWINE  = { hp = 1, attack = 1 },  -- 221
  CORSOLA    = { defense = 1, specialDefense = 1 },  -- 222
  REMORAID   = { specialAttack = 1 },  -- 223
  OCTILLERY  = { attack = 1, specialAttack = 1 },  -- 224
  DELIBIRD   = { speed = 1 },  -- 225
  MANTINE    = { specialDefense = 2 },  -- 226
  SKARMORY   = { defense = 2 },  -- 227
  HOUNDOUR   = { specialAttack = 1 },  -- 228
  HOUNDOOM   = { specialAttack = 2 },  -- 229
  KINGDRA    = { attack = 1, specialAttack = 1, specialDefense = 1 },  -- 230
  PHANPY     = { hp = 1 },  -- 231
  DONPHAN    = { attack = 1, defense = 1 },  -- 232
  PORYGON2   = { specialAttack = 2 },  -- 233
  STANTLER   = { attack = 1 },  -- 234
  SMEARGLE   = { speed = 1 },  -- 235
  TYROGUE    = { attack = 1 },  -- 236
  HITMONTOP  = { specialDefense = 2 },  -- 237
  SMOOCHUM   = { specialAttack = 1 },  -- 238
  ELEKID     = { speed = 1 },  -- 239
  MAGBY      = { speed = 1 },  -- 240
  MILTANK    = { defense = 2 },  -- 241
  BLISSEY    = { hp = 3 },  -- 242
  RAIKOU     = { speed = 2, specialAttack = 1 },  -- 243
  ENTEI      = { hp = 1, attack = 2 },  -- 244
  SUICUNE    = { defense = 1, specialDefense = 2 },  -- 245
  LARVITAR   = { attack = 1 },  -- 246
  PUPITAR    = { attack = 2 },  -- 247
  TYRANITAR  = { attack = 3 },  -- 248
  LUGIA      = { specialDefense = 3 },  -- 249
  HO_OH      = { specialDefense = 3 },  -- 250
  CELEBI     = { hp = 3 },  -- 251
}

local NONE = {}

-- The yield of a species id ("TYPHLOSION"), or an empty table for one the
-- list does not know (a species another mod adds gives nothing).
function Yields.of(species)
  return Yields.BY_SPECIES[species] or NONE
end

return Yields
