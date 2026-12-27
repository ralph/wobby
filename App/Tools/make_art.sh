#!/bin/zsh
# Turns the raw paintings in Art/ into the game's asset catalog, app icons included.
# Needs ImageMagick 7 and Python 3. Replaces App/Resources/Art.xcassets completely.
set -e
HERE=${0:A:h}; A=$HERE/Art; CAT=$HERE/../Resources/Art.xcassets; T=$(mktemp -d)
SPR=$CAT/Sprites.spriteatlas
rm -rf $CAT; mkdir -p $SPR
echo '{"info":{"author":"xcode","version":1}}' | tee $CAT/Contents.json > $SPR/Contents.json
put(){ # file name dir ext
  mkdir -p $3/$2.imageset; cp $1 $3/$2.imageset/$2.$4
  echo "{\"images\":[{\"filename\":\"$2.$4\",\"idiom\":\"universal\"}],\"info\":{\"author\":\"xcode\",\"version\":1}}" > $3/$2.imageset/Contents.json; }
CLEAN=(-channel A -level 60%,98% +channel)
sprite(){ # src name maxsize
  magick $1 $CLEAN -trim +repage -resize "$3x$3>" -strip -bordercolor none -border 2 PNG32:$T/$2.png; put $T/$2.png $2 $SPR png; }
sheet(){ # src cols rows size names...
  local src=$1 c=$2 r=$3 sz=$4; shift 4
  local w=$(magick identify -format %w $src) h=$(magick identify -format %h $src); local i=0
  for n in $@; do local x=$((i%c)) y=$((i/c))
    [[ $n != _ ]] && { magick $src -crop $((w/c))x$((h/r))+$((x*w/c))+$((y*h/r)) +repage $T/cell.png; sprite $T/cell.png $n $sz; }
    i=$((i+1)); done; }
seal(){ # normal ouch happy name
  local n=$4
  for p in "$1:" "$2:_ouch" "$3:_happy"; do magick ${p%%:*} -resize 1536x1024! $CLEAN PNG32:$T/s${p#*:}.png; done
  local box=$(magick $T/s.png $T/s_ouch.png $T/s_happy.png -background none -flatten -format '%@' info:)
  echo "$n box $box"
  for m in "" _ouch _happy; do magick $T/s$m.png -crop $box +repage -resize 860x -strip PNG32:$T/$n$m.png; put $T/$n$m.png $n$m $SPR png; done
  # Head only, for the lives counter
  magick \( -size 200x200 xc:none -fill '#8fdcea' -draw 'circle 100,100 100,6' \) \( $T/s.png -crop $box +repage -gravity NorthEast -crop 40%x72%+0+0 +repage -resize 190x \) -gravity center -geometry -4+14 -composite \( -size 200x200 xc:black -fill white -draw 'circle 100,100 100,6' \) -alpha off -compose CopyOpacity -composite -compose Over -fill none -stroke '#172b54' -strokewidth 9 -draw 'circle 100,100 100,8' -strip PNG32:$T/${n}_face.png; put $T/${n}_face.png ${n}_face $SPR png; }
bridge(){ # name colour light: adds the part of the glasses that rests on the nose
  local f=$SPR/$1.imageset/$1.png; local w=$(magick identify -format %w $f); local e=$(((w-12)*4))
  local bow="M $((e-100)),190 C $((e-10)),75 $((e+100)),70 $((e+140)),185"
  magick -size $((w*4+400))x800 xc:none -fill none -draw "stroke-linecap round stroke #050e28 stroke-width 100 path '$bow'" -draw "stroke-linecap round stroke $2 stroke-width 54 path '$bow'" -draw "stroke-linecap round stroke $3 stroke-width 12 path 'M $((e+20)),104 C $((e+55)),95 $((e+85)),105 $((e+105)),135'" -resize 25% $f -composite -trim +repage -strip PNG32:$T/$1.png; put $T/$1.png $1 $SPR png; }
seal $A/wobby.webp $A/wobby_ouch.webp $A/wobby_happy.webp wobby
seal $A/marieke.webp $A/marieke_ouch.webp $A/marieke_happy.webp marieke
sprite $A/robbie.webp robbie 560; sprite $A/tilda.webp tilda 700; sprite $A/karlo.webp karlo 480
sprite $A/walfried.webp walfried 1100; sprite $A/shark.webp shark 800
sprite $A/whaler.webp whaler 1300; sprite $A/motorboat.webp motorboat 800
sprite $A/anglerfish.webp anglerfish 800; sprite $A/jellyfish.webp jellyfish 420; sprite $A/plankton.webp plankton 300
sprite $A/headlamp.webp acc_headlamp 360; sprite $A/carnivalMask.webp acc_carnivalMask 420; sprite $A/moon.webp moon 420; sprite $A/lanternParty.webp lanternParty 1500
sprite $A/floe.webp floe 1000; sprite $A/party.webp party 1500; sprite $A/net.webp net 900
sprite $A/dog.webp dog 420; sprite $A/dogHappy.webp dogHappy 420
sprite $A/gondola.webp gondola 1000; sprite $A/vaporetto.webp vaporetto 1100; sprite $A/tourBoat.webp tourBoat 1100
sprite $A/ferry.webp ferry 1600; sprite $A/speedboat.webp speedboat 700; sprite $A/islandVenice.webp islandVenice 1500
sprite $A/pole.webp pole 900; sprite $A/column.webp column 960
sprite $A/cruiseShip.webp cruiseShip 1536; sprite $A/excursionBoat.webp excursionBoat 800; sprite $A/fishingBoat.webp fishingBoat 720
sprite $A/pier.webp pier 900; sprite $A/puffin.webp puffin 420; sprite $A/waterfall.webp waterfall 1000; sprite $A/glacier.webp glacier 1400; sprite $A/cliff.webp cliff 900
sprite $A/villageNorway.webp villageNorway 1500; sprite $A/norwegianSweater.webp acc_norwegianSweater 520; sprite $A/norwegianSweater_icon.webp icon_norwegianSweater 360
sprite $A/hammerhead.webp hammerhead 800; sprite $A/whaleShark.webp whaleShark 1400; sprite $A/cleanShark.webp cleanShark 1000
sprite $A/dugong.webp dugong 860; sprite $A/reefBoat.webp reefBoat 1300; sprite $A/reefParty.webp reefParty 1500
for n in divingMask sharkFin mermaidTail; do sprite $A/$n.webp acc_$n 520; done
for n in sharkFin mermaidTail; do sprite $A/${n}_icon.webp icon_$n 360; done
sheet $A/reef_friends.webp 3 2 460 clownfish anemone hatchling clamClosed clamOpen pearl
sheet $A/reef_things.webp 2 1 400 shipAnchor buoy
sheet $A/reef_corals.webp 4 2 420 reefCoral{0..7}
for n in reefCoral{0..7}; do magick $SPR/$n.imageset/$n.png -channel RGB -grayscale Rec709Luma -sigmoidal-contrast 5,38% +level 55%,99% +channel -strip PNG32:$T/${n}_pale.png; put $T/${n}_pale.png ${n}_pale $SPR png; done
sheet $A/reef_deco.webp 4 2 400 _ starfishStone barrelSponge urchins seaCucumber gardenEels messageBottle boulder
sheet $A/norway_items.webp 3 2 360 woolRed woolWhite woolBlue iceChunk salmon salmonLeap
sheet $A/norway_deco.webp 4 2 460 dragonShip anchor troll rowboat coldCoral starfishRock bladderwrack mussels
sheet $A/venice_deco.webp 4 2 460 amphora ruin lion lostMask arch seagrass sponges anemonePot
sheet $A/venice_items.webp 3 2 360 ball gelato coffeeCup acc_gondolierHat _ _
sheet $A/plants.webp 4 2 460 kelp seaweed coralPink coralTube coralBrain rock stones coralFan
sheet $A/clouds.webp 2 2 520 cloud0 cloud1 cloud2 cloud3
sheet $A/items.webp 3 2 260 fishGolden fishStriped shell camera heart star
sheet $A/items2.webp 3 2 360 gift giftOpen _ lifeRing medal flag
sheet $A/accessories.webp 4 3 360 acc_crown acc_sunglasses acc_pearlNecklace acc_shellNecklace icon_rainbowBracelet icon_tutu acc_bow acc_flowerWreath icon_scarf acc_heartGlasses acc_sailorHat icon_sparkleBracelet
bridge acc_sunglasses '#f58fb4' '#ffd0e0'; bridge acc_heartGlasses '#f55d73' '#ffb3bd'
sheet $A/worn.webp 4 1 360 _ _ acc_rainbowBracelet acc_sparkleBracelet
magick $A/worn.webp -crop 335x1024+0+0 +repage $T/w1.png; sprite $T/w1.png acc_tutu 420
magick $A/worn.webp -crop 425x1024+335+0 +repage $T/w2.png; sprite $T/w2.png acc_scarf 420
sheet $A/hazards.webp 3 2 320 plasticBag sixPackRing bottle crispPacket hook propeller
magick $A/seabed.webp -channel A -level 40%,95% +channel -trim +repage -strip PNG32:$T/seabed.png; put $T/seabed.png seabed $CAT png
for n in bg_far bg_lagoon bg_fjord bg_reef; do magick $A/$n.webp -strip -quality 90 $T/$n.jpg; put $T/$n.jpg $n $CAT jpg; done
[[ -f $A/title.webp ]] && { magick $A/title.webp -strip -quality 90 $T/title.jpg; put $T/title.jpg title $CAT jpg; }
for n in skylineA skylineB fjordA fjordB reefCoastA reefCoastB; do magick $A/$n.webp $CLEAN -fill '#d3e6ee' -colorize 24 -strip PNG32:$T/$n.png; put $T/$n.png $n $CAT png; done
for n in wayToTheParty lanternNight venice norway reef; do magick $A/card_$n.webp -resize 960x640^ -gravity center -extent 960x640 -strip -quality 88 $T/card_$n.jpg; put $T/card_$n.jpg card_$n $CAT jpg; done
mkdir -p $CAT/LaunchBackground.colorset
echo '{"colors":[{"idiom":"universal","color":{"color-space":"srgb","components":{"red":"0.030","green":"0.420","blue":"0.600","alpha":"1.000"}}}],"info":{"author":"xcode","version":1}}' > $CAT/LaunchBackground.colorset/Contents.json
if [[ -f $A/icon.webp ]]; then
  mkdir -p $CAT/AppIcon.appiconset; magick $A/icon.webp -resize 1024x1024! -alpha off -strip $CAT/AppIcon.appiconset/icon.png
  echo '{"images":[{"filename":"icon.png","idiom":"universal","platform":"ios","size":"1024x1024"}],"info":{"author":"xcode","version":1}}' > $CAT/AppIcon.appiconset/Contents.json
fi
python3 $HERE/make_tv_icon.py $CAT $A
rm -rf $T; du -sh $CAT
