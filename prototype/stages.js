// Each stage is one to five maps, top to bottom. Tile letters and the @ line are explained in core.js.
const STAGES = [
  { name: "Wake up", hint: "Find the glowing door. Walk with the arrows, a swipe, or tap where to go.", map: `
@ garden
#######
#S..#.#
##.##.#
#...#.#
#.#...#
#.#.#E#
#######` },
  { name: "So close", hint: "The exit is right beside you. This world has a wall there. Does the other one?", map: `
@ frost garden
#######
#######
#.##.##
#.###.#
#.....#
####..#
#######

#######
#..#..#
#.S#E.#
#..#..#
#..####
#..#..#
#######` },
  { name: "Back and forth", hint: "Shift more than once. Each world only shows half of the way.", map: `
@ frost garden
#######
##....#
#.#...#
#..#..#
#...#.#
#...#.#
#######

#######
#..#..#
#..#..#
##.#.E#
#S#.#.#
#....##
#######` },
  { name: "Thin ice", hint: "On ice you slide until something stops you. Shifting onto it is safe.", map: `
@ frost garden
#######
#**.#.#
#E..#*#
#..#**#
###**##
#****.#
#######

#######
#.....#
#.....#
##.##.#
#S#..##
#.....#
#######` },
  { name: "Counting steps", hint: "Spikes go down, down, up as you move. White tips mean they rise next.", map: `
@ garden cave
#######
##S#..#
#.#...#
#...#.#
##.#.##
#.#.E.#
#######

#######
#.xxxx#
#.x#xx#
#xx##.#
#.xxxx#
#xxx..#
#######` },
  { name: "Three worlds", hint: "From the middle world you can shift two ways. You cannot skip a world.", map: `
@ frost garden cave
########
#*..*#.#
#.**#**#
#.##.*.#
#.*.#.##
#.#.#*.#
#.*#*#.#
########

########
#...#..#
#....###
#...##.#
##.#.#.#
######.#
##S#...#
########

########
#x.x.x.#
#.x.x#x#
#xxxxxx#
#....#x#
##x#x#x#
#x..#.E#
########` },
  { name: "Bad mushrooms", hint: "Poison gives you six moves. Find a herb, or the exit, in time.", map: `
@ frost garden marsh
#########
#***.*..#
#.*.#*###
#**.**###
###.*.###
#.*#.#**#
#**.##*.#
#S.#****#
#########

#########
#.++#.#+#
#..#.+#.#
#.##.#+##
######..#
##+##+#.#
#.#.#++.#
#++#+..##
#########

#########
#.E#..#~#
#~.#~#~.#
###..~~~#
#~.~#####
##~~~.#~#
##~~~#.~#
#.~#~~..#
#########` },
  { name: "Lost key", hint: "One key opens every door, in every world.", map: `
@ garden marsh cave
#########
#..#.+###
#.++##+.#
#+..#+.##
#+####.##
##..#####
#SD+#.+##
#.k#+#..#
#########

#########
#~.#E#~##
#..#.#~##
#~####.~#
#~~~...~#
#####~.##
#...~~#.#
#~.~#~~.#
#########

#########
#x.xxx#x#
#.#x#x..#
#x.#xxxx#
#.x##..x#
###xx.#.#
#x.#x..x#
#.x.#..##
#########` },
  { name: "Four deep", hint: "Tap a map to look at it before you shift.", map: `
@ frost garden marsh cave
##########
##E##.#**#
#**##....#
####***#*#
##.###*#.#
#.#.#**..#
##.*#..**#
#**#*.#**#
##**##.#.#
##########

##########
#.#.+##.+#
#.#.#..###
###.#.#+##
#..#+###+#
#..#####.#
##.+#...+#
####.###+#
#.+#.#..+#
##########

##########
#.#~.##.##
##..#~~#~#
#.#.~.~~~#
#k.##..~~#
#~~#~.~~.#
###.~#.~##
#.~#..~#~#
#.#.~~##.#
##########

##########
#.x.##.#.#
##.x#..xx#
#####x.x.#
#xS##xx#.#
#xD.x#x#x#
###xxxx..#
##xxxxxx.#
#xxx#x.###
##########` },
  { name: "All five", hint: "Every world, every danger. Take your time.", map: `
@ sky frost garden marsh cave
###########
###.##..#.#
#..#.##..##
#..##....##
##.#.##...#
###..#..#.#
###..#..###
##.##.###.#
##.#.#.####
#E.##..#.##
###########

###########
#.*##***###
#*##**#*###
#.#.#**..##
###***.##.#
##.##***#*#
###**##**.#
#**#*.#*###
#****.###.#
####**.#**#
###########

###########
##.##.+#.##
#.#.#.#.#+#
#++..#.+..#
#...#....##
#+.#+##.#+#
###D#..#+##
#.#+##.#..#
#..###.####
#...#####.#
###########

###########
##~##.##..#
#~~~#~~~.~#
#~#~#~.#.~#
#~.~#~..~##
#~.~~###.##
#~##~#~.~~#
#~#.~##~~~#
###.~...#~#
##~~~~..~.#
###########

###########
#.###x...##
#x#xS#.#x##
#..#x.xxx##
#.#xxx#..##
###xx..x#.#
#.xx#...###
#x.xx###x.#
#xx.x#xk#x#
#.##.xxxxx#
###########` },
];
if (typeof module !== 'undefined') module.exports = STAGES;
