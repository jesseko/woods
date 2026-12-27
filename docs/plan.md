# The plan: a forest that people have come to at night

## 1. What the 23 pictures are made of

Numbers are the pictures in file-name order.

**Light.** Two thirds of almost every picture is nearly black. Light comes in a few pools, lies on **pale ground**
(snow, stone, bleached boards) and hangs in mist. The ground is bright; people and trunks are not. That one swap is most
of the look: a person is a dark cut-out in front of a lit floor, with a long soft shadow running away from the light.

**Colour.** One or two colours to a place, never a mixture everywhere: teal and amber (4, 5, 7), pink and ice (8, 10),
violet (3, 20), cyan and rose (18, 19), red on grey snow (12), one green pool (23), and no colour at all (11, 16, 17, 21).

**Lines and dots.** Everything is built from uprights (trunks, threads, beams) and from **dots**: blossom, sparks,
lily pads, bulbs, even the haze is stippled. Leaves are never painted as a surface.

**Things that come back.** Round stages and wells with people about them. Causeways and paths. Hanging lights shaped like
trees. Giant flowers, as metal, as glass, as light on the ground. Water that mirrors. Something huge and calm in the
middle: a tree, a cube, spheres, spires.

**Where you look from.** Mostly 30 to 40 degrees down, with dark trunks close to the lens and mist further off. A few
stand at eye level (5, 7, 15), and those are the reason for the camera behind the player.

## 2. What the people are doing

| Seen in | What happens | How it is made here |
|---|---|---|
| 6, 10, 23 | Streams: long lines both ways on one path | walkers keep to one side, step round each other in good time, and wait for their own group |
| 12, 14, 21 | A crowd presses round something and thins outward | rings of watchers, packed close, looser further out |
| 2, 14 | Arms or candles go up together | a ripple starts at the stage and runs outward through everyone |
| 9 | Couples turning, others looking on | pairs go round the floor and round each other; the rest face them |
| 4, 5, 7 | Buying, eating, talking, keeping a stall | keepers at work, people on benches, circles on rugs, groups that stop and chat |
| 11, 16, 13 | Sitting for a long time, in small circles, or feet to the water | seated groups that lean, talk, bow, breathe |
| 6, 17 | A slow procession | rings that walk round the spires and the tree |
| 23 | Threads of light from person to person | small lights are handed on in arcs. A hand goes up where one lands, and moods spread to neighbours |
| 1 | Swimming together toward a light | a second world under the lake |

Two things are added so that the player is part of it: people turn their heads and give way as you pass, and if you hold
up your light, others bring theirs and walk with you. Children play tag with a light in the market and on the plaza.

## 3. How the look is done, in plain words

- **One picture of light, seen from above.** Normally each lamp costs drawing time and you can afford a few dozen. Here every
  lamp is a soft spot painted into one map of the whole forest, sixty times a second. The ground, the people, the trees and
  the mist all look their light up in that map. So there are about five hundred lamps, they can flicker, move and follow the
  beat, and one more costs next to nothing.
- **Mist** is added by walking along each line of sight and adding up the light hanging in the air. Colour spreads by itself.
- **People** are six outfits. Their 21 movements are stored in a small texture and played by the graphics card, so the
  processor only steers those who walk (about 610). The other 4,400 cost it nothing.
- **Dots** are worked out on the graphics card too, and never get smaller than a pixel, so they stay calm in the distance.
- **Shadows** are a dark ribbon for each person and trunk, turned away from the nearest light.
- **Grain, a soft dark border and a faint stipple** go over everything last.

## 4. The places

| Key | Place | Pictures |
|---|---|---|
| 1 | Ember Spires, the middle of the map | 12 |
| 2 | The Crossing, where you start | 23 |
| 3 | Lantern Market | 4 5 7 |
| 4 | Lotus Stage | 14 21 |
| 5 | Blossom Walk | 8 10 |
| 6 | Bloom Plaza | 18 19 |
| 7 | Cube Pond | 3 20 |
| 8 | The Great Tree and the Star Well | 2 13 16 17 |
| 9 | Moon Meadow | 11 |
| 0 | Strand Ballroom | 9 |
| - | Under the Lake: dive into the Star Well | 1 |

## 5. Not there yet

- 6 (the walled pool with the causeway), 15 (the wheels of light in the sky) and 22 (the city of domes) have no place of their own.
- Faces and hands are bare. That suits dark shapes; it shows when someone stands in full light near the camera.
- The machine house in the market is far simpler than in the pictures.
- Phones: not tried. The mist and the dots are the costly parts.

## 6. What could come next

1. Decide which camera is the game's, because the size of things and the paths follow from it.
2. Pick two or three places to make rich, and leave the rest as they are for now.
3. Try one small thing to do. The nearest at hand is light: carrying it, gathering people with it, waking a dark place.
