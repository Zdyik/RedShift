# REDSHIFT | Chapter 1 | Living Station

A triple-small-a game by **Emperor of Jiangnan Team (EJT)**.

Pilot a courier ship to Bay 03, explore seven connected decks and meet the residents of a station where every jump costs decades.

Inspect the [direct light and wind tests](直射光微阴影对照.html) or read the [micro-shadow measurements](MICRO_SHADOWS.md). Frame sequences are local QA files.

Compare [local light shafts and wind across four destinations](风场与局部体积光实机对照.html). The [capture notes](LOCAL_AIR.md) cover plant recovery, cloth and lamp anchors, volumetric shadows and water checks.

## Run Chapter 1

Use **Godot 4.8** with the Forward+ renderer. The repository includes the game assets and native lighting libraries for Windows and Linux x86-64. Windows x86-64 is the reference platform.

1. Clone the repository into a writable directory.
2. Import [game/project.godot](game/project.godot) in the editor. Wait for the first import to finish.
3. Press **F5** and choose **Begin Journey**.

To start from a terminal with Godot on your PATH, run

```sh
git clone https://github.com/Zdyik/RedShift.git
cd RedShift
godot --headless --path game --import
godot --path game
```

### Chapter 1 startup

The title screen starts loading the ship, station and Bay 03 equipment in the background. **Begin Journey** shows the current stage while the city is built. The progress bar reaches 100% after the opening view has rendered. The opening sequence and flight controls start after the cover clears.

Godot manages the graphics pipeline cache. REDSHIFT keeps a warmup record for each graphics preset and reusable static station meshes in `user://ch01_cache`. Missing or damaged mesh entries rebuild automatically. Materials, collisions, crew and mission state are created for each visit.

## Explore the three planets

Choose **Free flight** on the title screen or press **P** during Chapter 1 when you have control. The pause menu and the concourse planet projection also offer **Flight plan**. In the chart, use the mouse, arrows or **1–3** for a world and **4** or **R** for the relay. **Enter** sets a course. **Esc** cancels the edit. On the ground, **P** then **X** clears a planned departure.

1. On a planet, follow the distance marker back to the boarding point. Look for the **07 Skyport** lightbox in Vesper, the wooden courier sign under the red lantern by Jinglan’s south gate, or the **Kestrel Air Express** luggage trolley on Belford Square. Approach on foot within 8 m and press **F**. If you already plotted a course, the ship launches. Otherwise choose a destination and press **Enter** to launch or **Esc** to go back to walking. The same controls work at the station pilot seat. When the story requires departure, the seat continues the mission unless you plot a side trip with **P** first.
2. In flight, steer with the mouse or arrow keys. **W / S** raise and lower thrust, **A / D** roll, **V** switches cameras. Align the nose with the amber marker to within 4.5 degrees. Reach 320 m/s along the route and hold **Space** for 2.2 seconds while aligned. Release to bleed off charge.
3. After breakout, tap **F** once to request docking. Kestrel turns toward the gate, brakes and waits for clearance if needed. An overshoot is recoverable. Press **F** again during assisted approach to resume manual flight. To fly the approach yourself, get within 2.2 km at 180 m/s or less, align within 10 degrees and press **F**. Final descent is automatic.
4. From any surface, plot the relay and fly the return leg. If you left the hangar on a Chapter 1 excursion, Kestrel docks again at Bay 3. The session keeps your player, inventory and objectives in memory until the game closes. A trip begun in free flight during a mission returns to that flight. The story jump still uses the original controls when no optional course is set.

The following standalone entry points remain available for testing.

| Planet | Windows launcher | Godot scene |
| --- | --- | --- |
| [Vesper](VESPER.md) | [Run_Vesper.bat](Run_Vesper.bat) | [vesper.tscn](game/scenes/vesper.tscn) |
| [Jinglan](JINGLAN.md) | [Run_Jinglan.bat](Run_Jinglan.bat) | [jinglan.tscn](game/worlds/jing/jinglan.tscn) |
| [Brumere](BRUMERE.md) | [Run_Brumere.bat](Run_Brumere.bat) | [brumere.tscn](game/worlds/brumere/brumere.tscn) |

The [natural environment guide](WORLD_NATURE.md) covers all four maps, including the [local capture comparison](全地图自然对照.html) and how to reproduce the views.
See the [vegetation field guide](WORLD_BOTANY.md) for habitat rules, material sources and [55 local plant views](四地植被对照.html).
Press **J** on Jinglan to mark the [sheltered grove beyond the bridge](JINGLAN_FOREST.md). Inspect the [forest, stem and photo comparisons](镜岚林地质感对照.html) with **Z**. The [previous grove survey](JINGLAN_MONSOON.md) documents the earlier planting.

While wading waist-deep in Jinglan or Brumere, switch to first person with **V** and hold **C** to look underwater. Release **C** to raise the camera. This leaves the character on the original wading floor. Vesper's seawall remains closed to pedestrians.

The [interactive water review](全地图水效对照.html) opens with eight synchronized comparisons of breaking waves, wading, backwash and boat wakes. Pause to step through the original frames or double-click to magnify a detail. Watch the [side-by-side video](qa/liquids14/REDSHIFT-comparison.mp4) or [full-frame reel](qa/liquids14/REDSHIFT-motion.mp4). The [shot list](WATER_REVIEW_14.md) includes developer references, test results, GPU timings and remaining issues.

The [thirteenth review](全地图水效对照.html?v=13), [16-second reel](qa/liquids13/REDSHIFT-volume.mp4) and [collision notes](WATER_REVIEW_13.md) cover splash thickness, contact and falling spray.

The [twelfth review](全地图水效对照.html?v=12), [22-second reel](qa/liquids12/REDSHIFT-materials.mp4) and [material notes](WATER_REVIEW_12.md) cover lake reflections, shallows, submerged gravel, river foam, harbor swells and rainfall.

The [eleventh review](全地图水效对照.html?v=11) and [18-second reel](qa/liquids11/REDSHIFT-breakup.mp4) cover droplet impacts, Worthington jets, breaking waves and foam. The [tenth review](全地图水效对照.html?v=10) and its [52-second reel](qa/liquids10/REDSHIFT-response.mp4) cover lake entry, crossing ripples, underwater light, a waterfall and tea. The [water notes](WATER.md) cover rendering costs, sources and previous reviews, including [wave impacts](全地图水效对照.html?v=9), [wet materials and underwater gravel](全地图水效对照.html?v=8), [60 fps comparisons](全地图水效对照.html?v=7), [underwater comparisons](全地图水效对照.html?v=6), the [first-person dive](qa/liquids6/REDSHIFT-underwater.mp4), [rapids](qa/liquids5/REDSHIFT-rapids.mp4), [waterlines](qa/liquids4/REDSHIFT-waterline.mp4), [splashes](qa/liquids3/REDSHIFT-splash.mp4) and [open river footage](qa/liquids3/REDSHIFT-gorge.mp4). Footage uses local QA captures.

You can also plan from anywhere on the surface with **P** or **M** → **P**. The local marker points back to the boarding point even if you clear your course. Dismount or leave interiors before boarding.

[Jinglan's experimental lighting version](JINGLAN_PHOTO.md) has a [separate launcher](Run_Jinglan_Photo.bat) and [scene](game/worlds/jing/jinglan_photo.tscn). The screenshots and comparison pages under `qa/` are local review files and are excluded from Git.

## In-world lettering

The [material and type review](WORLD_TYPE.md) covers the ship, the station and all three planets. The [interactive comparison](tools/world_type.html) uses locally captured frames from `qa/evidence`. Typeface sources and their licenses are listed [alongside the font files](game/assets/fonts/world/SOURCES.md).

## Playing with sound

On Windows, double-click **Run_Game.bat** in this folder or drop the Godot 4.8 executable onto it. The launcher imports the game on first use. F5 in the editor also uses the normal audio device. **Run_Benchmark.bat** deliberately selects the silent Dummy driver.

Open **Settings → Audio** to adjust the master volume, music, ambience, effects and dialogue. The game remembers the mix. Each district has its own combination of music, weather and footsteps. The score changes as you fly, dock, explore, play at the arcade or trigger an alarm.

Press **F** near a resident to speak. English voices follow the subtitles and choices. Advancing a line cuts off that line, and pausing stops the voice and its subtitle timer together. Nearby conversations are spatial. Direct dialogue lowers the background mix until the speaker finishes.

The shipped Ogg files live in `game/audio/mix` and `game/audio/dialogue`. Playback works offline. The [sound test](game/tests/ch01_sound.gd) checks the four audio buses, dialogue timing and scene changes.

## Chapter 1 fleet

Open **Fleet** on the title screen. Choose with **1–7**, the arrow keys, the wheel or a ship portrait. Drag to orbit and press **Enter** to assign the ship. Ships 1–4 also support **T** to preview their second flight profile. **Esc** discards the preview. The last confirmed assignment is stored in `user://settings.cfg`.

After docking at Bay 03, leave the seat. On the ship or the hangar floor, open **Esc → Fleet / Bay 03** to change vessels without restarting the chapter. The option is unavailable in flight, during service operations, or while player control is locked. The pilot, carried items, damage, shared two-deck cabin, landing gear and mission progress stay in place. Radio traffic uses the crew's Kestrel call sign.

| Ship | Cruise / combat speed (m/s) | Cruise / combat roll (°/s) | Profile |
| --- | ---: | ---: | --- |
| Kestrel 07 | 650 / 500 | 70 / 105 | Balanced courier with twin vector drives |
| Shrike 12 | 820 / 610 | 96 / 146 | Interceptor with swept shoulders and canted thermal blades |
| Mastiff 34 | 485 / 385 | 48 / 72 | Six freight cassettes and two telescoping grapples with opposing jaws |
| Lumen 09 | 585 / 440 | 62 / 91 | Fast yaw, articulated sensor arms and a folding rotary array |
| Zhaoshui 16 | 548 | 56 | Jinglan pleasure boat with a timber hull, lanterns, carved railings and tiled pavilions |
| Nightbell 05 | 728 | 51 | Brumere steam locomotive with coupled wheels, fixed chimney, cab and passenger coach |
| Nacre 21 | 684 | 86 | Vesper planetarium with a scalloped pearl canopy and a domed observatory |

Ships 5–7 have one fixed shape and one set of flight rates. They keep their full silhouettes through cruise and docking. Only the express has running wheels and coupling rods. The shared boarding ramp and landing gear still operate on all seven ships.

On ships 1–4 the cockpit hologram mirrors the motion of the fitted ship. The front mechanisms use the same **T** switch as the rear drives. Reverse mid-stroke by pressing it again. Port clearance automatically stows the forward assemblies before transit. The mechanical profiles affect flight response. Grabbing cargo, scanning with the probes and firing weapons are outside this chapter's current controls.

## Living Station

- In the pilot seat, press **1** to enlarge the relay hologram or **2** to inspect your ship. Repeat the key to reset. **V** switches cameras. The forward glass tracks the bay entrance. **F** requests docking and toggles manual flight until the guidance rings lock on. Once the channel is locked, hold **Space** for 0.8 seconds to cut to the final gear descent. Touchdown and clamping still run. The central display shows speed, bank and thrust.
- On ships 1–4 press **T** in free flight to switch between cruise and combat. Watch the nacelles in rear view or on the right-hand projection. The combat profile raises two empty equipment mounts and trades top speed for a faster roll and tighter turns. Press **T** again during a shift to reverse it. Docking and charging for a jump retract the mounts automatically.
- The center horizon follows pitch and bank. The blue scale tracks speed and the amber scale tracks thrust. The left display shows range and heading, then switches to cruise charge on departure. The right display tracks the vector drives and hull integrity. If damaged, cut thrust and hold **R** until the scan turns blue again.
- Fly past the new traffic lanes to Bay 03. Keep right on approach. The pressure lock leads to the hangar with moving cranes, freight equipment and service arms.
- Follow the customs lights past the planet projection to Ring Transfer. Approach the central car, press **F** and choose a stop. The express boards and exits automatically. Look around with the mouse while the car follows the rail. Walking resumes on the landing.
- Take the lift to the market, visit Kessari Leaf, then ride Line 3 to Garden Gate or Foundry. Follow the lit service walks to the outer shops and high-rises.
- Visit the garden terrace, cross the stream and walk to the telescope. Look for changes in lighting as you move between districts.
- Reload Chapter 1 after changing quality to update crowd and traffic density. Residents use the prototype character rig with animated faces, work poses and accessories.

## Grand Avenue and the large blocks

Open **N** on M2 or R3–R6 and select a landmark under Places. Follow the line through the original promenade and Skyline Row to Grand Avenue. Press **F** at the entrance, walk through to the lift, then take the arch on the left into the numbered courts. On the ground floor, the first room straight ahead has a different exhibit on every deck.

| Deck | Landmark | Floors | Exterior and exhibit |
| --- | --- | ---: | --- |
| M2 | Meridian Exchange | 34 | Bronze piers and a scale model of the city |
| R3 | Sakura Hall | 25 | Timber branching frame and a miniature flowering cherry |
| R4 | Pelagic Institute | 32 | Wave fins and a coral exhibit |
| R5 | Solstice Foundry | 29 | Kiln brick, metal sun wheels and a radiant sculpture |
| R6 | Polar Observatory | 35 | Cross bracing, roof dome and orbital model |

All 9,639 original building addresses remain. The 482 new buildings bring the total to 10,121. The original multistorey service core still measures 15.2 × 11.4 m. Typical outer towers occupy 1,088 to 1,600 m², with larger 2,600 to 5,328 m² blocks and five 6,400 m² landmarks beyond the crossing. These are exterior footprints. The space between the front door and rear wall is playable. Suites use eight furniture layouts, with stock linked to the building, floor and room. Compact shops and shallow blocks get deeper shop floors or a rear seating and storage bay.

The outer blocks use six street-front families. Look for graphite modules with copper trim, pearl modules with round ports and glazed outside stairs, ribbed spires with stepped crowns, dark glass exchanges, blocks with capsule windows and green modules with hooded ports. The roof structures contain mechanical equipment. Playable storeys end at the roof deck. The operable window, sill, entry and ladder have their normal human scale.

## Residential habitats

Walk into a home on R3–R6. On the central lift, choose **R3 · Cedar Rise** for the spring garden. Cherry Walk runs through the original park near the stream. For the new planting, use **N** to find **Orchard Walk** on the outer promenade. Follow the paved middle lane or cross at a gap in the lawns.

| Deck | Main street | Residential details |
| --- | --- | --- |
| R3 Cedar Rise | Orchard Walk | Cherry avenues, oak floors, timber screens, books and lanterns |
| R4 Tideglass | Lagoon Court | Palm crowns, sea-glazed walls, tide reliefs and hanging globes |
| R5 Ember Mesa | Kiln Square | Ochre tree canopies, fired clay, woven screens, arches and ceramics |
| R6 Aurora Vale | Frostlight | Layered snow-laden spruces, acoustic panels, metal fins and orbital lamps |

Each residential deck combines ten room functions with two furnishing variants. The five floor plans share access to the desk, lift, stairs and opening window. Ordinary **F** interactions and backpack controls still apply. New wall reliefs, lamps and hanging plants are decorative.

## Collection update

The inventory holds 129 different types across 9 gear modules, 25 provisions, 32 components, 16 readable archives, 26 trade objects and 21 weapons and pieces of armour. A new Chapter 1 session starts with 34 types, including a pilot watch, a letter, a bottle of night roast, a relay and glass fibre. Look for different goods in workshops, clinics, homes and street stalls. The rooms restock only when you restart the chapter.

Closed, unlocked shop windows can catch a round. A pistol has a 35% chance to break fresh glass outright. Otherwise the hit leaves a chipped depression, a wider cone on the opposite face and a persistent web of cracks. Some chips peel off and bounce on the local deck. The remaining pieces tilt away from the laminate and shift the image behind them as you move. A second round within 27 cm of the first impact breaks the pane. More distant impacts can leave a second web, and a third solid hit releases the remaining sheet. The frame, handle and pressure hull stay intact.

- Press **C** near a loose item with empty hands. Use **X** to inspect the next item, **E** to collect or **Q** to take it in hand. **Esc** or the right mouse button returns to play.
- In the pack, **Space** opens a larger 3D inspection view. Drag to rotate, scroll to zoom, then use **A** and **D** to move between models. The dimensions come from the actual mesh.
- **9** opens the supply market. Browse all 57 provisions and components anywhere. Visit a trade counter and press **F** to purchase one unit. Check the resale price before buying. Use **T** in your personal inventory to sell.
- **7** lists 15 workshop recipes. To try the new scanner extension, obtain a focal lens and combine it with the relay and glass fibre already in your pack. Enable the Parallax array in Gear and toggle the Arc surveyor with **Z**.

| New module | Effect while fitted |
| --- | --- |
| Parallax array | Extends survey range to 14 m. Pickup reach stays at 2.75 m. |
| Load frame | Raises total capacity to 34 kg. Unload excess cargo before disabling or removing the last frame. |
| Triage pump | Increases healing from food and drinks by 50%. |
| Gyro brace | Reduces firearm spread by 20%. |
| Return grid | Speeds up shield recharge by 50%. Requires a shield source. |
| Broker key | Adds 15% to resale prices, rounded to whole credits. Excludes Arsenal items. |

## Personal arsenal

On foot in Chapter 1, press **K** or open **I** and choose **8 · Arsenal**. Twelve firearms, five melee weapons and four pieces of protective gear are in the backpack from the start. Weapons ride on their own sling and no longer count toward the 24 kg limit. Armour still does. Select an item and press **F** to equip or remove it. Drag the preview to rotate it and use the wheel to zoom. The torso slot holds either the Weave Vest or the Atlas Plate. Combine the latter with the helmet and bracers for 43% damage reduction and 52 shield points.

| Key | First weapon | Second weapon |
| --- | --- | --- |
| 1 | **VX-9 Pistol**. Semi-automatic, ember rounds. | **Vesper Revolver**. Six heavy rounds, speed loader. |
| 2 | **Kite Rifle**. Automatic, ion slugs. | **Gale LMG**. Three barrels that spin up before they fire. Right mouse spins them early. |
| 3 | **Rook SMG**. Very fast, breaks into squares of light. | **Tempest Projector**. Lightning that jumps to as many as three more targets nearby. |
| 4 | **Bore Shotgun**. Eight pellets, pushes targets back, loads shell by shell. Fire to interrupt the reload. | **Meteor Launcher**. Lobs charges that burst on contact. Aim to see the arc. The blast can hurt you. |
| 5 | **Sable DMR**. Bolt action with a scope. | **Perihelion Rail**. Hold to charge. Passes through everyone in line. Release early to cancel. |
| 6 | **Iris Carbine**. Three-round burst. All three on one target add a prismatic hit. | **Helion Beam**. Damage climbs while it stays on target. Overheats after about four seconds. |
| 7 | **Kiri Tachi**. Four-cut chain. Hits fill the spirit gauge and **R** spends it on a spirit combo. | **Eclipse Charge Blade**. Sword and shield. Hits load up to five phials. **R** locks the shield onto the blade as an axe that detonates them. |
| 8 | **Talon Dagger**. Quick cuts, critical from behind. **R** dashes in. | **Anvil Hammer**. Tap to swing, hold through three charge rings, release for the slam. |
| 9 | **Wisp Glaive**. Wide sweeps. **R** throws a crescent. | |

| Control | Action |
| --- | --- |
| 1 to 9 | Draw the weapon last used on that key. Press again for the other one. |
| Middle mouse, held | Weapon wheel. Move the mouse to choose and let go. |
| Mouse wheel, H or 0 | Cycle carried weapons or holster |
| Left mouse | Attack. Hold for automatic fire, a melee chain or a charge. |
| Right mouse | Aim down sights, use the Sable scope or guard with a melee weapon. Raise the tachi or the dagger just before a hit lands to parry it. |
| V | Swap a firearm between first person (the default) and the shoulder view. The choice is kept. Melee weapons always use the shoulder view. |
| R | Reload a firearm, or use the technique of a melee weapon |
| Y | Look over the firearm in hand |
| B | Convert one flux cell into up to three spare magazines |
| T | Use a provision for first aid |

Drawing a weapon brings up its own instrument in the lower right. Vesper indexes a six-chamber cylinder, Bore fills its tube one shell at a time, and Gale spins three barrels. Helion shows cooling fins and a heat warning. Melee instruments show the current technique, including Eclipse's five phials and Anvil's three charge rings. Hold **Tab** to see objectives and their world marker while armed. Holster with **H** to restore the local radar.

Every firearm shows its rounds on the weapon itself. The count changes as the magazine seats. Each weapon has its own muzzle light, tracer, impact, mark on the wall and finisher. Numbers, a hit marker and a flash across the target confirm a hit. Gold means critical, ice blue means the shield took it and red means down.

The ship's armory table replenishes ammunition once the captain's terminal has released the seal. The medical scanner restores health. You can also recover slowly after six seconds without damage. When buying back equipment at a trade counter, use the Arsenal tab to select a missing item.

The lower left display tracks personal health, shield charge and fitted protection. Individual residents show health at close range or when targeted. Civilian injuries can bring a local security response. Downed residents can get back up after 18 seconds, once their standing space is clear. The player's emergency recovery kicks in at zero health. During dialogue, travel and scripted sequences weapons are suspended. The backpack and combat state belong to the current Chapter 1 session.

## City traffic

Open **N** on foot, select **City flight**, then press **Enter**. From the first item, three taps of **W** wrap to that entry. A LYNX is parked on every deck. The marker follows that deck's personal vehicle, including a room where you left it. Find traffic on the western service streets of D0 and D1 and the outer boulevards of M2 and R3 through R6. Low air cabs stop briefly at the kerb. A passing pilot may peel away from an express lane, visit a room, then fly back into traffic.

| Controls | Action |
| --- | --- |
| F on foot | Board a parked vehicle. Hold F for about half a second next to a stopped, occupied street car or low air cab to displace its driver and take control. |
| WASD, mouse, Q / E | Accelerate, reverse and steer. A / D strafe in flight and steer on wheels. |
| Space / Ctrl, Shift, Z, right mouse | Rise / descend in flight, boost, use precision thrust or brake. |
| F near an upper window | Approach from outside and slow below 8 m/s. Follow the reticle. Use DOCK to connect or REQUEST for visitor access. Press F again during alignment to cancel. |
| F by the sill inside | Cross back into the same vehicle. Wait for the ramp to retract and use S to back away. |
| F close to street level | Brake beside a clear standing area to dismount. |
| Hold R | Stop and hold for 2.6 seconds to repair a city vehicle. Hard impacts reduce hull integrity and thrust. Emergency thrust remains available at zero. |

Look for the **H** marking in a rectangular bay to catch a low air cab. Only the operable upper windows support a ramp. A berth takes one aircraft at a time. Parked vehicles and their condition persist across deck changes in the current play session. Vehicles in active traffic are simulated around the player.

Inter-deck flight still uses the Transfer Atrium. Its aircraft and the hangar fleet are serviced at their pads. In free flight your ship can take damage from the station or a passing shuttle. Cut throttle and hold **R** for repairs, or return to the landing pad.

## Station architecture

Open **N** on foot, tap **W** twice from the first place, then **Enter**. Visit the mixed fronts on Orchard Walk (R3) or the market streets under the illuminated canopy on M2. Use the exterior ladder for a view of the skyline. The side lights and fixed glass stay solid. The marked sliding window above each split canopy still opens with **F**. The glazed outside stairs are architectural detail. The existing vertical ladder and grab rail are the playable climbing route.

## Personal terminal

Press **J** on foot in Chapter 1 to open the terminal. When the seat prompt is visible, **J** sits or stands and **Shift+J** opens the terminal. **Tab** or the two headings switch pages. **J**, **Esc**, a right click or the upper-right cross returns to play.

- **Route** shows the current objective. Press **E** or click **Track route** to light the path along the Kestrel's aisle, stairs and ramp. On the station a short indicator points toward the next waypoint. A destination picked in the **N** directory takes priority. Use the same control to stop tracking.
- **Cargo** starts on the nearby item in focus. Use **A / D**, the arrow keys or the on-screen arrows to browse nearby objects and pack contents. Drag the model to rotate it and scroll over it to zoom. **E** takes a reachable item. While the terminal stays open you can put it back on a clear surface with **E**. **I** opens the full backpack.

## Personal cargo

On foot, open the backpack with **I**. The bridge has a transit case and repair gear beside the illuminated central walkway. On D0, visit Freight Row and look for the amber shutters on the freight stacks. Try the shelf behind the desk in an apartment, a café table or a market counter. Use **Z** to survey the room.

| On foot | Action |
| --- | --- |
| **E** | Take the marked item. With something in hand, stow it first. A marked service drawer opens if the pack contains a torque driver. |
| **Q** | Take directly into the hand, or stow the item being carried. |
| **X** | Cycle among nearby objects in view. |
| **G** | Place the hand item on a clear, supported surface ahead. Look down for a shorter reach. A failed placement leaves your stock unchanged. |
| **Z** | Toggle the surveyor if owned. Its 9 m range is longer than the 2.75 m pickup reach. |
| **F** | Use the normal door, device, vendor service, quest cargo or conversation. |

Opening the pack raises your left glove and brings the selected item into focus over your palm. The view behind it is your current surroundings. The world stays paused until the glove lowers. You can press **Esc** partway through the lift to cancel.

Click an item on the arc, scroll over the arc or use **A / D** to move one item at a time. **W / S** jumps four items. **Page Up / Page Down** moves between groups of twelve. **Tab** and **Shift + Tab** cycle the sections. Number shortcuts still use **1** for All, **2–6** for Gear through Objects, **7** for Workshop, **8** for Arsenal and **9** for Market. **R** switches between pack order and alphabetical order where available.

Click the projection or press **Space** for a closer look. Drag to rotate and scroll over the model to zoom. **C** compares compatible weapons or armour. The comparison favours the weapon you have drawn, then a weapon on the same shortcut. Armour comparisons use the same body slot. **Esc** or right-click backs out one level. Opening the backpack from the personal terminal keeps the selected item if it is already in your pack.

- **F** fits equipment, consumes a provision, reads a record or holds an object. **Q** takes an item in hand. **G** places one unit directly from a stack. **T** sells one unit when the Sell action appears at a nearby trade counter.
- **7** opens Workshop. Select a blueprint and press **F**. A lamp requires a cell and lens. A surveyor also needs a logic wafer. A drive uses a cell and two coils.
- The drive increases sprint speed by 12%. Provisions give another 8% for a limited time. Further servings extend the timer up to five minutes.
- The pack carries 24 kg by default, including held items and fitted armour. Weapons are not counted. Each pickup comes from a specific world location. Loose stock, placed items and equipment persist when returning to a floor or leaving the station in the same chapter session. Restarting the chapter resets them. Mission objects, infrastructure, fixed machinery, large furnishings and decorative elements still use their existing rules.

## Seven connected decks

The Ring Express and the **N** directory use the same seven addresses. The current location is shown at the upper right on foot. D0 is the concourse, D1 is Dock Control and M2 is Trade Canyon. Each residential deck has roughly 4.4 km of streets along the arc. R3 has 1,973 buildings and the upper three have 1,972 each. Each residential deck has 940 towers with ten or more floors.

| Deck | Streets and landmarks | Local activity |
| --- | --- | --- |
| R3 Cedar Rise | Cherry walks, Moonwell, garden bridges and the telescope | Meet Rhea for a race or grow a moon seed. |
| R4 Tideglass | Pale ceramic shades, palms, tidal channels and Coral Pier | Find Nori at Pearl Locks. Press **F** when the moving bar is in the central band three times. |
| R5 Ember Mesa | Copper sunshades, terraced rock, wind wheels and Dune Steps | Meet Tala at Sunwheel. Sprint west with **Shift** through all four gates in 22 seconds. |
| R6 Aurora Vale | Folded eaves, snow pines, ice and an aurora canopy | Meet Eira at Ice Chimes. Watch the four flashes and repeat them with **A W S D**. |

The first success at each new activity awards 45 cr per chapter session. Select **Games** with **G** in the directory, then visit the host or use the terminal. **F** changes the motion of the two other sculptures on each upper deck.

### Finding the outer streets

Open **N** on foot. From the first entry in Places, tap **W** twice, then **Enter**. The marker leads to the new street on your current deck. Take the west passage on D0 and D1. On M2 and the four garden decks, follow the overhead signs through the blocks to the outer promenade.

| Deck | New destination | What changed |
| --- | --- | --- |
| D0 | Freight Row | A 382 × 108 m cargo court with 48 buildings beyond the loading passage |
| D1 | Beacon Yard | A second 382 × 108 m court with 48 buildings and orbital displays |
| M2 | Meridian Market | Trade Canyon grows from 428 to 1,138 m across the ring, with 2,136 buildings |
| R3 | Orchard Walk | Flowering trees and warm timber |
| R4 | Lagoon Court | Glazed ceramic trim and palms |
| R5 | Kiln Square | Terracotta, bronze and sunshades |
| R6 | Frostlight | Faceted roofs, snow pines and blue light |

The residential strips grow from 458 to 1,168 m across the ring. Six architectural families share these streets. They are the six makes of residential module described above, with foil-wrapped cisterns, stepped spires or radiators on their roofs. Tall blocks have rounded edges and a lit service ring every seven storeys. The appearance is fixed by address. The distant skyline uses the placement and heights of the playable buildings. Room layouts and props are shared and load near you.

Try the four workshops on the inner side of the new promenade, near the central crossing. Stand by the desk, press **F** and follow the controls below. **Space** leaves the activity. The first completion of each activity per deck awards 28 cr in the current chapter session.

| Shop | Home | Controls |
| --- | --- | --- |
| Coral nursery | Reef room | Choose each tank with **A / D** and feed it with **F**. |
| Ceramic works | Pottery loft | Press **F** in the orange band three times. |
| Photon lab | Light atelier | Move the beam with **A / D** and lock each target with **F**. |
| Drone depot | Drone garage | Route the drone through three lights in order with **WASD**. |

### Travelling through the atrium

On the current deck, open **N**, press **W** from the first entry to select **Transfer Atrium** and press **Enter**. On a residential deck, follow the street markers through the offset gaps east of the express. In the atrium walk along the promenade to either the moving stairs or the lit flight dock.

- **Escalators**. Follow the **UP** or **DOWN** sign, take the lane marked **ENTER**, and let the steps carry you. Turn on the open landing and take the second moving flight back toward the promenade. The two directions run continuously. A safety tether returns a falling pedestrian to a landing.
- **Air taxi**. At the lights next to the shuttle press **F**. After it clears the dock, hold **W/S** for altitude, **A/D** to strafe and **Q/E** for depth. **Shift** boosts vertical speed. The marked flight lane connects all seven decks. Press **F** when the desired deck is highlighted for assisted docking and disembarkation.

Look through the observation glass during the flight. Each deck has an exterior gallery at its own elevation. From the flight lane you can see the docks, control towers, commercial rail line and four residential landscapes. The camera follows the climb or descent. The exterior views use the districts' building and landscape meshes with a separate arrangement for the glass frontage. Enter homes and shops from the street after docking.

## Towers and skywalks

Open the station directory with **N** on foot. On M2, track **Prism Court** and enter the tower across from the train platforms. On R3, track **Cedar Tower** behind the Ring Express. Walk through the ground-floor room to the rear hall.

- Press **F** at a door. A residential intercom checks the visitor pass and opens the door after a short delay. Leave the threshold clear to close it. Some tenants open the door on their own rounds.
- Take the stairs at the end of the hall. The return aisle beside each flight leads to the next one. Alternatively press **F** at the lift, choose with **W / S**, then **F** to ride or **Space** to cancel. The car boards and exits automatically. Look through the rear glass during travel.
- Selected buildings have a **SKYWALK** in the lift list. Cross from the side of the hall on floor 10 of Cedar Tower or floor 12 of Prism Court. Every floor has a room with a separate door and a working counter or desk.
- Press **F** at a sliding window from inside. Step out to drop, or approach the open sill on an upper floor and press **F** to catch the rail. Use **A / D** to move sideways at a floor, **W / S** to climb the vertical ladder, **Shift** to climb faster, **Space** to jump off and **F** at an unlocked window to enter. From the street, grab the brass ladder to the left of the entrance. Climb over the lip to reach the roof and approach the same edge to climb down.
- Visit different floors to use the home equipment or collect a delivery. A shop order costs 8 cr. Bring it to the indicated business for 28 cr. A seed order can also go to a residential botanic lab. The Pixel Club offers a short reaction test.

Room states and orders last for the current chapter session. The decks use shared room layouts. Detailed interiors, furniture, actors and physics load near the player. Static end walls and the station hull bound the playable streets.

## Movement and clearance

The follow camera recenters in tight passages. Both the walking and flight cameras retract on contact and ease back when the view clears. A persistent squeeze can return the captain to recent supported ground if the return path is clear. The same ground history provides a fallback below the playable deck. Boarding or changing locations resets the walking history.

Pipit checks for a clear way out on both sides of the hatch. When every exit is blocked, it aborts the landing and returns flight control so you can choose another pad.

The controller tests support fixed render rates of 30, 60 and 144 FPS. Use 60 for the chapter camera stress route.

## Meet the residents

While docked, press **N** on foot and switch to **People** with **Tab**. The directory tracks the original 26 key people and the three upper-deck guides. Choose a deck with **1–7**, choose a person with **W/S** and press **Enter**. The marker follows moving characters and directs you to the lift, stairs or train on longer journeys. Press **Delete** inside the directory to clear it.

All 57 individually placed residents have a talk prompt. The distant crowd is decorative. Face the person and press **F**. Use **F** to advance dialogue and click a reply or press its number. If two people are chatting nearby, you can listen while walking or interrupt them. Try visiting old contacts after helping someone on another deck.

| Deck | Person | Activity | First win |
| --- | --- | --- | --- |
| D0 Concourse | Rook, loadmaster | Move the hook with **WASD**. Press **F** to pick up each marked case and release it in the striped berth. Ask Rook about Eli after the shift. | 120 cr |
| D1 Dock Control | Sena, radio astronomer at Echo | Match the frequency with **A/D** and phase with **W/S**. Press **F** to lock each of three traces. | 150 cr |
| M2 Trade Canyon | Yun, tea blender at Kessari Leaf | Pick a tin using **1–3**. Press **F** to steep and again in the gold band. Come back to hear what the regulars thought. | 90 cr |
| R3 Cedar Rise | Rhea, track coach on Cherry Walk | Start behind green, hold **Shift** to sprint, pass the amber gate and beat Rhea back to green on foot. | 110 cr |

Press **Esc** to leave a console activity or **Q** during the race. Talk to the host to try again. The four activities can be replayed. Credits, conversation history and story choices last for this chapter session.

**The red letter** starts with Nell on D0. The route updates as Ivo and Bo help you find the addressee. If you lose the route, ask a contact along the way to mark it again. Ada offers two endings. Both pay 180 credits once and change what her neighbours remember.

## Off duty

Press **N** on foot, then **G** for **Games**. D0 through R3 each have two hosts. R4 through R6 each have a district guide. Select a host with **W/S** and press **Enter**, or click a pin. Walk to the named character and press **F**. The top dialogue choice starts the game. Hosts remain available for their other conversations.

| Deck | Host | What to try |
| --- | --- | --- |
| D0 | Vale, Last Light | **Last Orbit**. Spend seven cards to win planetary contracts. Vale values the richer planets. |
| D0 | Fenn, hangar | **Firefly Watch**. Use the training visor to tag the amber drones in four formations. Blue couriers cost time. |
| D1 | Orla, upper gallery | **Soft Landing**. Fly through a beacon and set down using the shared fuel supply. Tap **W**, steer with **A/D** and press **S** to brake sideways. |
| D1 | Nima, medical patrol | **Last Orbit**. Nima puts more of her hand into the middle prizes. |
| M2 | Cass, Vela Circuit | **Flux Hockey**. Move the mint paddle with the mouse or **WASD**. Serve or charge a shot with **F**. First to three wins. |
| M2 | Neve, outside Kessari Leaf | **Night Line**. Restore 20 stops on a shuffled lighting grid. Click to turn a tile, or use **WASD**, **F** and **Space**. |
| R3 | Pip, pond path | **Moonwell Angling**. Lead the fish, cast, then hold and release **F** to control tension. Six species can be caught and released. |
| R3 | Bess, orchard bench | **Last Orbit**. Bess takes bigger risks when behind. |

In Last Orbit each player can spend each number only once. Play with **1–7** or click a card. The higher number wins the pot. A tie carries the pot forward. The host wins a tied final pot or tied match.

**H** pauses play and opens the rules. Press **H** again to resume. **Esc** exits a game. After a result, **R** plays again and **F** leaves. Losing and cancelling cost no credits. Each opponent pays once, for a total of 645 credits. Win all six game types for the **Six Lights** backpack pin. One card opponent is enough for the card light. Check the Games tab for records. Progress, catches and the pin last until the chapter restarts.

## Free exploration

Press **N** on foot while docked to open the station directory. Pick a deck with **1–7** or **A/D**. Click a numbered point or a destination, or select with **W/S** and confirm with **Enter**. On the street the marker points to the express for a different deck. In the atrium it points toward the escalators. The map is schematic. A white arrow marks your position and view. **Delete** clears a route and restores the previous objective. **N** or **Esc** closes the directory. **M** remains the star map.

- **D1 Dock Control** has four stairways up to the sky walk. Follow the blue trim to Echo and use **F** at the receiver to tune reports. Follow amber to Wing to change wind tunnel speed. The four labs remain accessible at floor level.
- **M2 Trade Canyon** has a night hall at Vela Circuit. Stand at the table facing away from the express. Press **F** to race, then tap it at each of the two BOOST signals. Win 80 credits on the first victory.
- **Line 3** connects Garden Gate, Kessari Cross and Foundry. Each platform has stairs at one end and a local lift at the other. Press **F** at the light ring by car two. Stay nearby to board when the doors open or walk away to cancel. Look around with the mouse. The train stops and lets you off at the next station. Board again to travel further. Return trains use the opposite platform. Blue squares on the map mark the local lifts.
- **R3 Cedar Rise** has four stairways to a garden loop above Moonwell. Walk to Wish Garden for a lantern release or Kite House for the glider display. Visit the Seed Vault at Garden Gate and the furnace at Foundry in either order. Collect a moon seed and sun glass with **F**, then plant them at the lift-facing side of Moonwell for 250 credits. **F** toggles the blooms after flowering.

All of these activities are optional. Their state and one-time rewards last for this chapter session. The station map pauses the game and does not teleport the player.

## Station rooms

Use **F** at a Relay directory and select **Station rooms** to mark a door. The deck chart on the D1 table also opens this list. The six rooms connect directly to the transfer hall and gallery. Follow the coloured trim and walk through the automatic doors.

| Stop | Door | What to try |
| --- | --- | --- |
| D0 Concourse | Canopy | Irrigate the seed bank, wait for the pods to light up, then press **F** again to take a sample. |
| D0 Concourse | Dry Dock | Cycle five finishes for Pipit. The workshop model and the real shuttle change together. |
| D1 Dock Control | Aqua Club | Feed the shoal and watch it gather, then disperse. |
| D1 Dock Control | Vitals | Run a self-test or sequence a sample from Canopy for 140 credits. |
| D1 Dock Control | Dynamo | Cycle the left value on each of the three terminals to match the number on the right. Synchronise all three for 160 credits. |
| D1 Dock Control | Parallax | Project Nereid, Cinder and Vesper and review their survey data. |

The rooms are optional. Livery and room progress last for the current chapter session. Each reward is paid once per session.

## Bay 03 flight service

Walk off the Kestrel ramp. Press **F** beside the orange Pipit shuttle to board it. To request it from another stop, use the **PIPIT** call stand beside an empty landing ring. Stand outside the ring until it touches down. Pipit can take its pilot to six stops inside the hangar.

The **FLIGHT OPS** console opposite the ramp links to the parked couriers on pads 01, 02 and 05. Each also has a local console. These are remote flights. The airframe takes off while the captain stays on the deck. The crane hooks retract for flight and resume work after touchdown.

| Key | In flight |
| --- | --- |
| WASD | Move forward, backward or sideways |
| Mouse | Steer and pitch the camera |
| Q / E | Turn left or right |
| Space / Ctrl | Climb or descend |
| Shift / right mouse | Boost or brake |
| Hold Z | Fine control, up to 10 m/s in Pipit and 8 m/s in a courier |
| Hold left mouse | Look around in chase view without steering. Release to re-centre. |
| V | Switch between chase and bow cameras |
| C | Cycle the shuttle landing target, starting with the nearest stop |
| F | Land at the displayed stop, or return a courier to its assigned pad |
| R | Return to the launch point |

Press **F** again during the initial braking phase to cancel the approach and keep flying. Once the approach locks, the flight computer takes the aircraft to the pad.

Fly within 19 m of each cyan relay in sequence for a one-time 180 credit award on landing. Calibration can span multiple flights. The radar shows the hangar with customs at the top. Flight assistance reserves a safe altitude above the parked ships and keeps the hull clear of the walls. Manual controls are available once the aircraft clears the landing lane.

Press **F** at the side of a ground tug to switch its floodlight on or off. Use the base of the planet projection in the concourse to pause, resume or enlarge the display, locate Pipit or open the relay directory.

## Outbound flight

After leaving Bay 03, hold **Space** for two seconds to engage auto-cruise. Walk around the pilot seat, through the bridge door and along the blue floor lights. Enter **02 / Archives** on the right. Press **F** at the projection table.

Select a planet with the mouse or **Tab**, zoom in with the wheel or **+**, then press **F** to mark it. Drag with the left button to orbit or the right button to pan. **R** restores the system overview. **L** opens the captain's flight log. Closing the log starts the emergency sequence. Exiting the map before reading the log leaves the terminal available.

**Star Map** on the title screen opens the survey independently. Once the tutorial is complete, **M** reopens the map during free movement. Markers are for reference only. Press **P** on the free survey for the separate list of playable destinations. The story survey keeps its original navigation targets. The story cuts out during the descent to Nereid.

For a quick review, start Godot with `--path game -- launch=0` and choose **Begin Journey** to start at the outbound launch. Omit the launch argument for the full station visit.

## Breakable props on the station

At an accessible shop on the M2 deck, aim at the glass in a sliding window. The pane can shatter while its frame stays solid. Check the noodle shop for a clear shot. Exterior pressure windows are protected. Damage remains when you leave the block and return during the same chapter.

Pick up a fragile item with **Q**, or use **I**, select a drink or ceramic item and press **Q** to hold it. With a fragile item in hand and no weapon drawn, **left click** throws it. **G** sets the item down gently and **E** stows it. You can also fire at exposed breakable stock and placed items.

## Light and surface update

Chapter 1 restores the blue and magenta station rings, warm garden sun and clear sightlines of the earlier build. The camera blends the local contrast, saturation, ambient occlusion and glow settings with global depth fog disabled. The lift keeps its own lamp response. Bright markings, glass and sign reflections use separate passes. The market ceramic and its reflections share a wetness pattern. The garden has stone paths and a planted creek edge. The Last Light uses a timber floor, carpet runner and individual place settings.

The cockpit keeps its five live displays while occupied. The instrument assembly sleeps beyond 48 m and wakes inside 42 m. Nearby cabin lights retain shadows and their contribution fades with distance. High keeps the planar pad reflection, hybrid tracing and native TAA. The resident and player clothing uses the existing joint rig. Faces and distant crowds remain stylized.

The following commands write fresh views with the prefix `review` and check the global fog state throughout each shot.

```text
godot --path game --windowed --resolution 1600x900 --fixed-fps 30 --script res://tests/ch01_light.gd -- test=relay ch=1 q=2 clarity=1 tag=review
godot --path game --windowed --resolution 1600x900 --fixed-fps 30 --script res://tests/ch01_light.gd -- test=relay ch=1 q=2 clarity=1 tag=review docked=1
```

## Materials and lived-in spaces

Every hard surface is now put together from parts at real size. Panels have joints of a few millimetres, rolled edges and fasteners sized for the job, and the material's own grain on top. Surfaces are clean: paint is one even colour, and nothing is stained, smeared or worn by noise. The only marks are faint tyre tracks in the hangar's drive lanes and chipped corners on freight cases. The code is in [relief.gdshaderinc](game/shaders/relief.gdshaderinc) and the tiles are described in [assets/relief](game/assets/relief/SOURCES.md).

The Kestrel uses a fixed pair of cruise engines and two movable twin-engine pods. During approach the pods slide forward, pivot downward and lock. The nozzles keep pointing down as the landing gear extends and the pods lift away from the deck. Press **V** in free flight for the rear view. The cockpit projection follows the same pivots.

The Kestrel's mess, berths, captain's cabin, medical bay, armoury, navigation room, engine room and hold are furnished for the people who use them, and Hangar Bay 3 has the ground equipment a parked ship needs. A room is drawn only while its door is open. The models come from the scripts in [art](art/README.md).

Lamps are fittings with a housing and a diffuser. In the ship's rooms an area light the size of the ceiling panels casts the soft light. The [redshift_surface](native/README.md) extension traces short shadows for lamps that have no shadow map. It runs on High only and the game works without it.

The city is modelled the same way. Shops, homes, Line 3 and everything on the deck come from the scripts in [art/town](art/README.md), as pressure modules, ports, service mains and ceramic pavers. Each model stores the light of its own lamps and signs, so a building costs three or four draws on every preset.

Before and after pictures from the player's own camera, with costs, are in [review](review/README.md). To take them again:

```text
godot --path game --windowed --resolution 1920x1080 --script res://tests/ch01_stills.gd -- ch=1 docked=1 q=2 tag=mine
```

The pictures go to Godot's user folder unless you add out= with a folder ending in a slash.

## Performance checks

After the first import, Windows users can drag a Godot 4.8 executable onto Run_Benchmark.bat. It runs thirteen camera routes on High and writes ch01_bench.csv beside this file. It replaces an earlier CSV. Save any previous run before starting. Include hardware, resolution, average FPS and 1% lows when reporting performance.

## Project layout

- [game/scripts](game/scripts) contains gameplay, chapter logic, dialogue and the audio mixer. The entry scene is [main.tscn](game/scenes/main.tscn).
- [game/assets](game/assets) contains models, fonts, textures and UI resources. See the credits for [plants](game/assets/botanical/SOURCES.md), [furniture](game/assets/furniture/SOURCES.md), [surfaces](game/assets/surfaces/SOURCES.md), [equipment](game/assets/aboard/SOURCES.md) and [the city](game/assets/town/SOURCES.md).
- [game/addons](game/addons), [game/shaders](game/shaders) and [game/bin](game/bin) contain the rendering code, shaders and the two native extensions. Keep the libraries alongside the extension descriptor.
- [art](art) builds the props and printed matter, and [native](native) is the source of the surface extension.
- [tools/arsenal](tools/arsenal) contains the sources of the weapons, the gloves, their stencils, icons and sounds. The finished files are game/assets/arsenal and game/audio/arsenal.res, so nothing there has to be run to play. bank.gd gathers the loose sounds and pictures into arsenal.res and sheets.res. To replace one weapon sound, put an .ogg with its name (such as rifle_0.ogg) in game/audio/arsenal.
- [game/tests](game/tests) contains the playable routes and automated checks. Keep resource `.import` and `.uid` files in Git. Godot recreates the local `game/.godot` cache.

This project covers Chapter 1 in English. Keep changes to ship motion, cockpit lighting, native antialiasing and High preset reflections under review. Include hardware details and comparable in-game captures when reporting visual issues.

## Optional checks

Run these commands from the repository root with Godot 4.8 on PATH. The first command imports assets. Room and flight captures with the decks flag go to qa/evidence/decks beside game. Omit the flag on the flight test for the original qa/evidence/ops location.

```text
godot --headless --path game --import
godot --headless --path game --script res://tests/ch01_cache.gd
godot --path game --script res://tests/ch01_startup.gd -- test=flight ch=0 q=2 idle=1.5
godot --path game --script res://tests/ch01_startup.gd -- test=flight ch=0 q=2 idle=1.5 expect_cache=warm
godot --headless --path game --max-fps 60 --script res://tests/ch01_sound.gd -- test=sound ch=0 manual_dialog=1
godot --headless --path game --fixed-fps 60 --script res://tests/player_tp.gd
godot --headless --path game --fixed-fps 60 --script res://tests/player_safety.gd
godot --headless --path game --fixed-fps 60 --script res://tests/ch01_clearance.gd -- test=clearance ch=1 q=2 docked=1 manual_dialog=1
godot --headless --path game --fixed-fps 60 --script res://tests/ch01_clearance.gd -- test=clearance ch=1 q=2 docked=1 manual_dialog=1 paths=1
godot --headless --path game --fixed-fps 60 --script res://tests/ch01_clearance.gd -- test=clearance ch=1 q=2 docked=1 manual_dialog=1 stress=1
godot --path game --windowed --resolution 1440x810 --fixed-fps 60 --script res://tests/ch01_clearance.gd -- test=clearance ch=1 q=2 docked=1 manual_dialog=1
godot --headless --path game --script res://tests/ch01_arcade_rules.gd
godot --headless --path game --fixed-fps 60 --script res://tests/ch01_combat.gd -- test=combat ch=1 q=2 docked=1 manual_dialog=1
godot --headless --path game --fixed-fps 60 --script res://tests/ch01_arsenal.gd -- test=combat ch=1 q=2 docked=1 manual_dialog=1
godot --path game --windowed --resolution 1600x900 --audio-driver Dummy --script res://tests/ch01_optics.gd -- test=combat ch=1 q=2 docked=1 manual_dialog=1
godot --path game --windowed --resolution 1600x900 --audio-driver Dummy --script res://tests/ch01_flight_deck.gd -- test=deck ch=1 q=2
godot --path game --windowed --resolution 1600x900 --audio-driver Dummy --script res://tests/ch01_terminal.gd -- test=terminal ch=1 q=2 docked=1
godot --path game --windowed --resolution 1600x900 --audio-driver Dummy --script res://tests/ch01_palm.gd -- test=palm ch=1 q=2 docked=1 walk=1
godot --path game --windowed --resolution 1280x800 --audio-driver Dummy --fixed-fps 30 --script res://tests/ch01_palm.gd -- test=palm ch=1 q=0 docked=1 catalogue=1 capture_set=glove_compact
godot --headless --path game --fixed-fps 30 --script res://tests/ch01_arcade.gd -- test=arcade ch=1 docked=1 q=2 manual_dialog=1
godot --path game --windowed --resolution 1600x900 --fixed-fps 20 --script res://tests/ch01_arcade.gd -- test=arcade ch=1 docked=1 q=2 manual_dialog=1
godot --headless --path game --fixed-fps 30 --script res://tests/ch01_crew.gd -- test=crew ch=1 docked=1 q=2 manual_dialog=1 survey=1
godot --headless --path game --fixed-fps 30 --script res://tests/ch01_crew.gd -- test=crew ch=1 docked=1 q=2 manual_dialog=1 private=1
godot --headless --path game --fixed-fps 30 --script res://tests/ch01_crew.gd -- test=crew ch=1 docked=1 q=2 manual_dialog=1
godot --path game --windowed --resolution 1600x900 --fixed-fps 20 --script res://tests/ch01_crew.gd -- test=crew ch=1 docked=1 q=2 manual_dialog=1
godot --headless --path game --fixed-fps 30 --script res://tests/ch01_explore.gd -- test=explore ch=1 docked=1 q=2
godot --headless --path game --fixed-fps 20 --script res://tests/ch01_explore.gd -- test=explore ch=1 docked=1 q=2 locals=1
godot --path game --windowed --resolution 1600x900 --fixed-fps 20 --script res://tests/ch01_explore.gd -- test=explore ch=1 docked=1 q=2
godot --headless --path game --fixed-fps 60 --script res://tests/ch01_contact.gd -- test=contact ch=1 docked=1 q=2
godot --path game --windowed --resolution 1600x900 --fixed-fps 30 --script res://tests/ch01_rooms.gd -- test=rooms ch=1 docked=1 q=2 decks=1
godot --path game --windowed --resolution 1600x900 --fixed-fps 30 --script res://tests/ch01_ops.gd -- test=ops ch=1 docked=1 q=2 decks=1
godot --path game --windowed --resolution 1600x900 --fixed-fps 30 --script res://tests/ch01_lift.gd -- test=lift ch=1 docked=1 q=2
godot --path game --windowed --resolution 1600x900 --fixed-fps 30 --script res://tests/ch01_atlas.gd -- test=atlas ch=0 q=2
godot --path game --windowed --resolution 1600x900 --fixed-fps 30 --script res://tests/ch01_outbound.gd -- test=outbound ch=0 q=2 launch=0
godot --headless --path game --fixed-fps 60 --script res://tests/ch01_station.gd -- test=station ch=1 q=2 docked=1
godot --path game --windowed --fixed-fps 60 --script res://tests/ch01_station.gd -- test=station ch=1 q=2 docked=1 part=lanes
godot --path game --windowed --resolution 1600x900 --fixed-fps 30 --script res://tests/ch01_relay.gd -- test=relay ch=1 q=2 launch=99 take=station
godot --path game --windowed --resolution 1600x900 --audio-driver Dummy --script res://tests/ch01_flight.gd -- test=flight ch=1 q=2
```
