-- The people of a taken place (docs/dev/events-plan.md, PR 3; Gleaming
-- Crystal's own lines, set on Crystal's own people).
--
-- While a squad holds the place, each of these people says one frightened
-- line in place of their own script, so what they run is closed for the
-- heist: the Radio Tower's Lucky Number, the Radio Card quiz, Buena's
-- show and her prize counter, Oak's show; the Game Corner's coin counter
-- and prize desk; the Power Plant's manager.  Once the executive falls,
-- `thanks` speak for the rest of the three days and everyone else is back
-- to their own script.  Each row is { map, x, y, text }: the person is the
-- object standing at that cell on that map.
local People = {}

People.BY_PLACE = {
  radio_tower = {
    people = {
      { map = "RADIO_TOWER_1F", x = 5, y = 6, text = "Team Rocket again!\nThey went\vupstairs. Please\nbe careful!" },
      { map = "RADIO_TOWER_1F", x = 8, y = 6, text = "No Lucky Number\ntoday. Not with\vthose thugs in\nhere!" },
      { map = "RADIO_TOWER_1F", x = 12, y = 6,
        text = "The quiz is off. I\ncan't think with\vTeam Rocket\naround!" },
      { map = "RADIO_TOWER_1F", x = 16, y = 4, text = "I only came for an\nautograph... I\vwant to go home!" },
      { map = "RADIO_TOWER_1F", x = 15, y = 4, text = "That Rocket by the\nstairs won't let\vanyone up." },
      { map = "RADIO_TOWER_2F", x = 14, y = 5,
        text = "They cut my show\nmid-password! No\vpoints until\nthey're gone." },
      { map = "RADIO_TOWER_2F", x = 12, y = 7, text = "The prize counter\nis closed. Sorry!" },
      { map = "RADIO_TOWER_2F", x = 6, y = 6, text = "Not again... I\njust got my desk\vback." },
      { map = "RADIO_TOWER_2F", x = 17, y = 2, text = "Shh! Don't let\nthem hear us." },
      { map = "RADIO_TOWER_2F", x = 1, y = 1, text = "I held these\nstairs once. This\vone's too tough\nfor me." },
      { map = "RADIO_TOWER_3F", x = 7, y = 4, text = "They walked\nstraight up, like\vthey knew the\nway." },
      { map = "RADIO_TOWER_3F", x = 3, y = 4, text = "Yo, champ in the\nmaking! Those\vRockets need a\nlesson!" },
      { map = "RADIO_TOWER_3F", x = 11, y = 3, text = "I'd fight them\nmyself, but my\vPOKeMON are at the\nCenter..." },
      { map = "RADIO_TOWER_4F", x = 6, y = 4, text = "I'm staying under\nthis desk until\vit's over." },
      { map = "RADIO_TOWER_4F", x = 14, y = 6, text = "They're in the\nstudio upstairs!\vOak's show is off\nthe air!" },
      { map = "RADIO_TOWER_5F", x = 3, y = 6, text = "My tower, again!\nPlease, drive them\vout of the studio!" },
      { map = "RADIO_TOWER_5F", x = 13, y = 5, text = "They're making me\nplay THEIR music.\vHelp!" },
    },
    thanks = {
      { map = "RADIO_TOWER_1F", x = 5, y = 6, text = "You saved the\ntower again! Thank\vyou!" },
      { map = "RADIO_TOWER_5F", x = 3, y = 6, text = "You have my\nthanks, once more.\vThe tower is yours\nany time." },
    } },
  power_plant = {
    people = {
      { map = "POWER_PLANT", x = 4, y = 14, text = "Team Rocket broke\nin again! Be\vcareful in there!" },
      { map = "POWER_PLANT", x = 2, y = 9, text = "They're after the\ngenerators!" },
      { map = "POWER_PLANT", x = 6, y = 11, text = "I'm hiding until\nthey're gone." },
      { map = "POWER_PLANT", x = 9, y = 3, text = "I radioed for\nhelp, but nobody\vanswered..." },
      { map = "POWER_PLANT", x = 7, y = 2, text = "Don't touch\nanything! They\vrigged the wires!" },
      { map = "POWER_PLANT", x = 14, y = 10, text = "My plant! Get\nthose crooks away\vfrom my machines!" },
      { map = "POWER_PLANT", x = 5, y = 5, text = "The lights keep\nflickering. It's\vthem, I know it!" },
    },
    thanks = {
      { map = "POWER_PLANT", x = 14, y = 10, text = "You chased them\nout! The plant\vowes you one!" },
    } },
  game_corner = {
    people = {
      { map = "CELADON_GAME_CORNER", x = 5, y = 2, text = "No coins today.\nThe Rockets took\vthe cash box!" },
      { map = "CELADON_GAME_CORNER", x = 3, y = 2, text = "Welcome to... oh,\nno. Not them\vagain!" },
      { map = "CELADON_GAME_CORNER", x = 14, y = 10, text = "They threw me off\nmy lucky machine!" },
      { map = "CELADON_GAME_CORNER", x = 17, y = 7, text = "I'm not moving\nuntil they leave." },
      { map = "CELADON_GAME_CORNER", x = 11, y = 7, text = "The machines stop\nwhenever they\vwalk by. Rigged!" },
      { map = "CELADON_GAME_CORNER", x = 8, y = 10, text = "I hid my coins in\nmy socks. Shh!" },
      { map = "CELADON_GAME_CORNER", x = 11, y = 3, text = "They went for the\nback row. Their\vold haunt!" },
      { map = "CELADON_GAME_CORNER", x = 2, y = 8, text = "In my day, the\nRockets ran this\vplace. Again?!" },
    },
    thanks = {
      { map = "CELADON_GAME_CORNER", x = 5, y = 2, text = "Thanks! The coin\ncounter is open\vagain!" },
    } },
}

function People.of(placeId) return People.BY_PLACE[placeId] end

return People
