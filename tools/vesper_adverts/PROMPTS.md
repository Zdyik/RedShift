# Nacre advertising artwork

These are the final prompts used with the built-in ImageGen tool. Each id denotes a single generated PNG. For each id, concatenate the group brief, a newline and the id-specific directions. The original sheets are kept locally under `qa/vesper/photo/stock/`. Run `./tools/vesper_adverts/pack.ps1` from the project root to reproduce the five runtime textures in `game/assets/vesper/adverts/` from these sheets. The game reads the packed versions directly. Regenerating artwork can change its size or alignment. Check the cut positions in the packer and all letterforms before replacing art.

The sheet order below matches the game. Rows run from top to bottom and columns run from left to right. The four photographs in a fin sheet correspond to the four advertisers in the matching shop sheet. The two media have separate artwork.

## wall.png

### Brief

A finished game texture atlas for an original photorealistic science fiction game REDSHIFT, set in Nacre, a rainy megacity on the planet Vesper. Generate a 1536 by 1024 landscape sheet divided into EXACTLY THREE equal size portrait ads side-by-side. Each distinct crop will cover an entire 1:2 high-rise media facade. Sharp vertical cuts exactly at one third and two thirds. Each third full bleed from top to bottom; no padding, gap, keyline, trim, border or overlap. Keep each brand and focal subject well inside its own strip, far from the left and right boundaries. Output only the FLAT advertisement artwork itself, absolutely no mockup, no architecture outside the art, no frames, display hardware, perspective, foreground street, bevel, glow effect or watermarks. Creative direction: live-action cinematic advertising shot on 65 mm film, meticulous practical props, recognizably real skin texture and materials, strong depth and shadow detail. Premium daring editorial photography, NOT a painting, NOT vector, NO anime, NO illustration, NO CGI concept art. Rich film grain, aged film color response, lightly weathered, bold contrasts and restrained whites that can be lit in-engine. Unrelated asymmetric compositions, different headline placement, distinctive real-world typography for each advertiser. Each separate poster has exactly ONE title given below, spelled correctly as huge highly legible lettering. No subtitles or other words, NO Asian text or CJK glyphs, ASCII Latin uppercase only, no neon lines or sci-fi UI elements.

#### glass

```text
LEFT THIRD: 'MORROW' in elegant condensed ivory lettering across the lower chest. Extreme close-up profile of an adult fashion model with very dark brown skin and light freckles wearing spectacular translucent pearlescent cochlear electronics and chrome earrings, hair cropped, against luminous vermilion silk, sculptural side lighting. Luxurious beauty campaign.
MIDDLE THIRD: 'TIDAL' in heavy off-white oblique letters at the very top. A real cobalt-blue rugged soda can covered with droplets, strong diagonal, thrown through a crashing tide of glacial water and ice against deep petrol blue. No other lettering.
RIGHT THIRD: 'FAR SIDE' stacked in elegant cream capitals toward lower middle. Travel campaign, a small yellow passenger shuttle banks in front of the immense honey-colored ringed moon of Vesper above hazy blue-gray atmospheric clouds. A real telephoto aerospace photograph. No spaceship-trail graphics.
```

#### kiln

```text
LEFT 'GRIT' gigantic mustard stencil at top. Low angle extreme close-up of a scratched teal safety helmet with oxidized respirator and dramatic molten orange foundry reflections in its dark visor, real human eyes just visible, charcoal background.
MIDDLE 'NIGHT SHIFT' compact heavy italic red lettering in the lower third. Ramen campaign. Suspended noodles off black chopsticks, vapor, soft egg, glazed red broth and shredded scallions, warm cream backdrop, 100mm macro food photograph with natural splashes.
RIGHT 'DOCK 09' at bottom, bold distressed white condensed type. Candid waist-up portrait of an older grizzled Black male dockhand with worn industrial ochre pressure suit, dented metal hand prosthetic on his shoulder, beaming smile, blue port floodlights in rain, honest recruitment poster.
```

#### zenith

```text
LEFT 'VANTA' large copper serif capitals at bottom, luxury orbital watch advert, tight macro of a black ceramic mechanical watch with an iridescent gold-teal inset analog astrolabe face covered in curved sapphire crystal. Black velvet shadows. No numbers or printed letters on the dial.
MIDDLE 'SECOND SKIN' stacked tall ivory caps running through the middle. High-key editorial extreme beauty portrait straight into camera, mature adult albino woman with short ice-white hair in a pearl-grey pressure collar and a tiny metallic medical port at her temple; pale powder-blue sky background, stark bright clinical photography, subtle peach warmth.
RIGHT 'RELAY' huge bold letters near the top. Logistics campaign, vermilion orbital courier in industrial red flight suit seen from behind looking at a small lunar freighter about to dock, black starless night, sodium lights and out of focus white spray, strong red backlight. No branding on suit.
```

#### after

```text
LEFT 'SILT' monumental cream serif type across the top over a maroon shadow. Wildly appetizing closeup of a delicate amber spirit pouring into a cut-glass crystal goblet with a translucent submerged red alien flower; golden caustics black cherry shadows.
MIDDLE 'ECHO' bold italic condensed type in the lower middle. Loud rock poster, turquoise and petrol-green photograph of an adult female musician with a choppy black haircut in a silver chrome jacket lost in music clutching an old wired microphone under a spotlight in humid stage fog, double-exposed slow shutter movement.
RIGHT 'LOW LIGHT' stacked hot pink giant condensed type at middle. Dramatic telephoto shot of a real vintage streamlined silver maglev race car leaning into a sharp banked curve, magenta tunnel lights streaking sideways, violet shadows, wheels spraying rain. No logos.
```

#### rain

```text
LEFT 'BLOOM' in lemon-yellow 1970s rounded serif letters high on a rich dark-green background. A heavily dewed huge translucent coral-pink alien orchid forms a brilliant spiral with sun-speckled emerald leaves behind. Botanical macro lens, shaft of sunlight through the petals.
MIDDLE 'CLEAR AIR' stacked thick dark green sans on pale warm silver, in lower middle. Athletic young adult man seen from the side in pale translucent lightweight oxygen mask with delicate ribbed mint green breathing tubes and water droplets on his wet hair, looking up, sunlit mist rises. Public air quality campaign.
RIGHT 'TERRACE' in thin modern white lettering across the center. High end housing advertisement. Vast stacked tropical garden terraces built into the cliff of a colossal arcology along a pristine sea. Tiny silhouettes on a suspension bridge, retreating into pearlescent sunset mist; architectural aerial photography with accents of old gold.
```

#### brass

```text
LEFT 'KEEP TIME' stacked brass serif capitals along bottom. A worn black thumbscrew and the huge exposed brass and silver cogs of a calendar repair mechanism, hyper detailed macro with an elderly horologist's hand holding tweezers. Warm soot-black shadows, flecks catching light.
MIDDLE 'HOME' across top in large white hand-painted Latin letters. Heartfelt travel campaign. Windblown silver haired elderly woman joyful in tears in recognition meeting a much younger adult returning courier in a faded blue pressure jacket at a station, embracing. Photographic closeup on her face looking over his shoulder, coral sunset lights and blue motion blur behind.
RIGHT 'AMBER' vintage bold red serif type at top. Champagne gold fizzy lager, high-detail splash from an unlabelled green bottle with crown cap flying off in backlight against cream. 1970s tungsten studio beverage campaign, faded scratched paper.
```

#### orbit

```text
LEFT 'DEEP FREEZE' stacked huge narrow black letters at the top. Brilliant high key white background, extreme close-up of an adult person's closed eye with frost crystals on the eyelashes, skin and brows, seen through ice blue cryostasis glass covered in frost, serene, scientific, soft icy iridescence.
MIDDLE 'KEEL' thick ivory slab letters at the bottom. Low-angle monumental freight spacecraft lifting a worn red sealed cargo container over a storm-dark sea, lit by piercing amber tracking beams, spraying water, chunky battered industrial shapes. Deep indigo highlights.
RIGHT 'TWIN' bold canary yellow italic in the middle. An adult athlete's worn black and lemon-yellow technical running shoe with orange mesh and elaborate shock springs touching wet track, lit by sodium stadium lights at night. Mud and droplets flying, shallow focus. No logos.
```

#### local

```text
LEFT 'LONG KEEP' in two lines of huge creamy block serif at the top. Moody antique family storage ad. A single vintage red suitcase covered with layers of worn purely pictorial travel stamps, floating gently along with a few black and white family snapshots in a zero gravity archive filled with old parcel boxes, blue haze and a pool of overhead light. No writing on props.
MIDDLE 'LUCID' expansive white elegant italic across lower third. Cinematic overhead underwater photo of an adult woman in a flowing couture burnt orange raincoat suspended in turquoise water, black hair and silk trailing in the bubbles, surreal oxygen spa fashion campaign.
RIGHT 'IN ORBIT' heavy black caps on pale yellow lower third. Festival campaign with a candid warm analog telephoto portrait of an exuberant adult dark-skinned male street drummer with an industrial chrome gold bionic forearm throwing water off the drum, against a sunlit wall drenched in yellow pigment.
```

## blades.png

### Brief

A SQUARE texture atlas of commercial photography for an original live-action sci-fi game. Exactly THREE EQUAL ultra-tall, slender advertising posters side by side, sharp boundaries at 1/3 and 2/3 of the width. Each individual ad is an extreme vertical 1:3 strip extending top to bottom, no gap, divider, border, frame or perspective. No visible street, just print-ready art from edge to edge. Strictly photographic subjects, analog film grain, gorgeous stained colors, light signs of worn ink on backlit transparencies, exquisite textures. Bold and varied lighting, deep shadows; realistic, no illustration, no vectors or drawings. Strong compositions readable from the other side of a rainy city. For each separate picture include ONLY the corresponding short Latin brand name ONCE in large tasteful type centered horizontally within its third, type big and legible but with side margins. No small lettering, absolutely NO Chinese text, kana or other glyphs, no icons, no subtitle. Three different local businesses in a rain-soaked future world with time-dilated space travel.

#### blade0

```text
Left 'AXIS' yellow sans near bottom. Portrait of a damaged but beautifully crafted artificial industrial humanoid head in profile, exposed brass and copper tendons, deep bottle-green black.
Middle 'SOL' cherry-red cursive block lettering on top. Full-length clear orange-soda bottle with a slice of fresh blood orange, splashing water and condensation suspended against brilliant yellow sunlight.
Right 'VEIL' ivory serif, in middle, an arresting closeup portrait of a bald adult model wearing an intricate high collar of thin fiber optics, lit with violet, red and blue studio lights, eyes closed.
```

#### blade1

```text
Left 'RUSH' white giant italic in the upper third over a photo of a courier in an orange helmet perched over handlebars of a battered red racing hoverbike, rushing through the rain head-on.
Middle 'DEW' deep teal classic serif at bottom on bright pearl. Beautiful picture of a translucent cyan strange tropical seahorse with bioluminescent skin suspended upright in a column of clear water.
Right 'HAUL' amber stencil at bottom. Massive orbital launch tower seen from below, floodlit in nocturnal deep blue fog with a rusty rocket blowing plumes of white gas.
```

#### blade2

```text
Left 'RISE' dark brown retro type at top, a gorgeous tall stack of steaming panfried dumplings in bamboo baskets, steam against warm apricot texture.
Middle 'LOST' condensed distressed white letters at the center, scratched and worn concert poster, an old rock star with grey hair, reflective round goggles and a huge ragged fur collar in red concert smoke under a white spotlight.
Right 'ERA' gold classic serif at bottom. Suspended hourglass shaped glass perfume bottle, metallic gold cap, thick golden liquid and intense caustics on dark violet velvet.
```

#### blade3

```text
Left 'OPAL' fine icy white serif at bottom, macro fashion photo of an adult with a shimmering pearlescent lens and pale painted eyelashes, turquoise and gold.
Middle 'ION' huge pale yellow heavy sans serif at top. A battered industrial battery with high voltage copper connectors at top, a yellow handle and braided cables shot on worn dark red background in a spray of rain droplets.
Right 'JET' slanted black bold type in lower third. Retro air travel poster based entirely on realistic aircraft photography. White shuttle banked into a turn over the golden white clouds with a towering blue planet behind.
```

## shops.png

### Brief

Generate one SQUARE game texture atlas, 1024x1024. It MUST have EXACTLY FOUR independent panoramic shop fascia ads, edge-to-edge, stacked vertically in four EQUAL horizontal bands. Each banner is 1024 wide by exactly 256 pixels tall, 4:1 aspect ratio. Sharp horizontal transitions at 25%, 50%, 75%. No outlines, no dividers, no gutters, no borders. Full bleed flat print artwork ONLY. Not a photograph of a storefront or lightbox; no frame or surrounding scenery, no mockup. This is the faded print to put inside a backlit sign. Cinematic near-future live-action photographs of real products or people occupying half of each band. Combine with bold typeset brand name in the other half, readable massive lettering centered vertically with good breathing room away from all edges. No taglines, no prices, no tiny copy. The ONLY text on each is the exact uppercase Latin name in quotes. No other writing anywhere, especially NO Chinese or other Asian glyphs. Distinctive varied font and lighting for each shop, sophisticated imperfect analog photo campaign photographed in the rain-soaked offworld port of Nacre. Deep rich shadows, practical effects, local color, patina, film grain, worn inks, subtle flecks of age. NO illustrations, no vector graphics, no cartoons, no 3D renders, no flat design, no glowing neon outlines. Directions in order from top down:

#### shop0

```text
1. 'LAST FLIGHT' tightly set gold condensed modernist sans on the left, to right an actual battered passenger star shuttle departing in cobalt dusk above runway fog, engines burning.
2. 'RED TIDE' elegant ivory serif on burgundy right, on left bright scarlet liquid infusing from a tilted pharmaceutical ampoule into clear saline, suspended scarlet clouds and bubbles.
3. 'NINE LIVES' orange 1970s thick rounded letters at left, right a black cat with metal collar peering from striking turquoise bokeh, amber eyes, glossy wet fur.
4. 'IGNITION' italic chrome racing letters at right, left a worn car turbine with orange sparks and blue arc welding on black.
```

#### shop1

```text
1. 'VOLT' huge oblique yellow type against worn midnight blue, close-up of a mechanic in old leather gloves soldering a circuit with bright sparks to the left.
2. 'PHAROS' deep burgundy classic serif on creamy ivory on left, a macro product shot of tinted red designer pilot goggles with fine brass hinges on right.
3. 'SPLIT' huge silver condensed lettering at right; left, carefully lit double exposure photograph of an adult woman and her synthetic twin overlapping, magenta and teal with shadow.
4. 'TRAUMA' stencilled off-white condensed title on a distressed emergency orange background to left, actual blue paramedic glove holding a silver medical scanner to right.
```

#### shop2

```text
1. 'BROTH' gigantic condensed ivory type in deep burgundy shadow to left. Right filled by steaming bowl of noodles in brilliant red stock with roast pork, egg, chopped herbs, glistening. Rustic cooking photo.
2. 'HOT POT' in warm yellow chunky retro slab serif on right against blackened background. Left bubbling spicy hotpot with thin marbled beef lifted with iron tongs, flaming embers.
3. 'ONSEN' thin tall letterspaced golden capitals to left against dusky deep jade, hot springs spa, worn wood buckets and clean neatly rolled towels on wet black stones on right, drifting steam.
4. 'NEW FORM' bold pale blue modernist type on dark gray right, left realistic photo of a white and chromium robotic prosthetic hand with flexible metal joints touching a single delicate leaf.
```

#### shop3

```text
1. 'TURBO' red slanted wide block type at left on a worn cream background, right photo of the rear half of a vintage track motorbike at speed kicking up dust.
2. 'PEARL' dark serif title on muted rose on right, beauty photo of an adult dark skinned woman with shimmering silver eye shadow, pearl ear studs and luminous skin on left.
3. 'STAR INN' white retro serif on deep indigo velvet on left, right picture a cozy little capsule hotel sleeping berth with rumpled pillows and amber reading light, a porthole with a moon.
4. 'RAIN FALL' oversized condensed italic ice-blue type on right, left photo of a dancing adult club DJ with shaved head in wet purple and blue rim light, specks of sweat, long exposure.
```

### Brief

Strictly 1:1 aspect ratio, SQUARE format artwork. Four-band photo collage of products in a vertical stack, four different photographic spreads fill a SQUARE record album cover. No exterior, no panels, just this square, 4 equal rows that touch, no border, lettering in each row with unobstructed margins on all sides. Each title has to share the scene with a high quality cinematic realistic product shot. No price, no icons, no Chinese or other writing, only the brand names in single quotes. Real vintage analog photograph for a rainy spaceport with a lived in futuristic industrial aesthetic, poster print with subtle scuffs, color grading, beautiful dramatic lighting, grit, wear. Natural anatomy, practical props, no vector graphics. SQUARE output, with 4 bands from top to bottom:

#### retake4

```text
1. 'SIREN' tall acid yellow italic type on dark peacock blue, right side a dramatic photo of a pair of silver studio headphones splashed with droplets.
2. 'DOMINO' minimalist elegant ivory serif on the right, tactile vintage black and cream dominoes tumbling at high speed over dark scarlet felt under a spot lamp, underground games parlor.
3. 'GLOW' huge pale pink rounded letters at left on dark plum, to right a beautiful macro shallow-focus photograph of a tattoo artist's gloved hands delicately working on an adult's intricately inked forearm.
4. 'OASIS' cool deep green classical lettering on the right over pale mint, left a macro botanical bio laboratory photo of tiny exotic seedlings in a glass incubation tube and water drops.
```

#### retake5

```text
1. 'DAYBREAK' brown slab serif on the left, retro pastel cream. Close photo at right of delicious black coffee poured into a worn ceramic cup with pastries and steam.
2. 'BLACK BOX' ochre industrial stencilled wordmark to right. Low-key photo of a stack of ageing black flight luggage trunks with tarnished brass locks and orange cargo straps in rain on left.
3. 'ZERO' gigantic tall ice blue letters at left, on right a silver cryogenic flask in plumes of dry ice with crystalline frost, dramatic cold navy shadows.
4. 'UNDERTOW' large coral pink condensed ivory-shadowed type on right. On left real macro of iced punch with lime and blue curacao sloshing over an antique copper tumbler, deep teal background.
```

#### retake6

```text
1. 'PATCH' aged large bold yellow italic letters to left and to right a stained mechanic's glove changing a black rubber tire on a vintage red orbital delivery van, worn photo print.
2. 'EXCHANGE' elegant high-contrast gold serif against dark emerald, realistic macro of dark metallic credit chips with intricate gold contacts falling in the left of frame.
3. 'ISLAND' warm red seventies chunky serif on left, right a faded Kodachrome tourist photograph of a gold ringed moon low over a turquoise sea with basalt rock spires on a sandy beach.
4. 'HIVE' wide white heavy block letters on right over a deep violet tenebrous background, close-up photo of glowing copper network fibers streaming out of a chrome connector on the left.
```

### Brief

undefined

#### shop7

```text
1. 'LIQUOR' cream vintage slab serif on right against rich red-brown. At left an amber glass decanter pouring over a single spherical ice cube in a rocks glass, glints of golden light and condensation.
2. 'METEOR' black industrial oblique italic letters on faded safety orange at left, right a closeup of the glossy blue visor of a courier's carbon fiber flight helmet streaked with rain.
3. 'TEA HOUSE' ivory elegant hand painted serif letters on left on dark pine green background. Right shows an appetizing bubble milk tea in a glass with black tapioca pearls, ice and swirling layers of matcha.
4. 'IMMORTAL' sleek condensed dark blue lettering on right on worn pale blue studio backdrop, on left close product photo of translucent cyan and white pharmaceutical capsules tumbling in water with tiny bubbles.
```

## fins.png

### Brief

A SQUARE game texture atlas of FOUR ultra-tall independent photo ads, precisely equal-width, side by side from left to right, straight cuts at 25%, 50% and 75% of the width. Each distinct slender 1:4 photograph fills its vertical quarter, full bleed edge to edge, no gutters, no frames or lines, no surrounding architecture, no perspective on the print. Every subject is UPRIGHT and centered vertically and horizontally in its own narrow strip. Like a series of sophisticated, iconic large-format cinematic product photographs in the orbital port city of Nacre. A lived-in future, shot on real film with tangible imperfections, seductive colors, rich contrasts, absolutely believable practical props and real materials. Glowing backlight on old film, tasteful graded shadows and extremely tactile surfaces, no neon graphic elements. Photography ONLY, absolutely no text or typography, no writing, logos or graphics anywhere, no Asian glyphs, no captions. Four completely separate subjects, not parts of the same photo. In order from the left:

#### fin0

```text
1. Rocket tearing upwards into high dark blue clouds, plume illuminated gold. 2. Crimson translucent medical infusion bag and coiled clear tubing on rich red, dramatic studio lighting. 3. Entire black cat sitting upright on an old wooden shelf against warm apricot studio backdrop, piercing eyes. 4. A bright arc of electricity jumping between the massive brass pins of a vertical industrial charging cable on black, blue sparks.
```

#### fin1

```text
1. Closeup of massive worn circuit board with amber LEDs, fine gold paths, dark green substrate. 2. A pale luminous lighthouse at night rising from breaking waves, beam of warm light through a storm. 3. Close beauty photo of half an adult woman's face reflecting off a tall broken shard of mirror on dark magenta. 4. A gloved hand holding an emergency autoinjector with silver needle upright in amber backlight.
```

#### fin2

```text
1. Long golden ramen noodles lifted out of a bowl, suspended by a pair of black chopsticks at the top, steam and dark brick background. 2. Stack of fresh red chillies, exploding spices and cut limes in the air on dark charcoal. 3. Full length portrait of an old capybara relaxing in a steaming spa with little oranges floating in water and one balanced on its head. 4. A full realistic white prosthetic arm pointed up, curled metal fingers in mid-gesture, visible tendons, petrol blue background.
```

#### fin3

```text
1. A coiled spring and race car suspension strut, unusual striking bright red on pale textured cream. 2. Cascading strand of luminous real pearls against pale pink silk ribbons with folds. 3. Worn brass hotel door key with blue tag hanging on hook, dark wood, tungsten-lit bokeh. 4. Huge mirrored disco ball in a shower of water drops and vivid violet shafts of moving lights, scratched analog film.
```

#### fin4

```text
1. Tall silver and black vintage musician's microphone in soft turquoise haze, chrome reflections. 2. Pair of red translucent dice tumbling midair, on dark red felt, spotlight. 3. Adult tattooed forearm pointing up with intricately inked electric blue and pink roses, tight dark shot. 4. Exotic green fern growing in glass test tube with visible roots in water on cream.
```

#### fin5

```text
1. Vertical tower of worn cream coffee cups stacked, burnt orange background, grainy diner photo. 2. Worn black travel suitcases piled high with brass locks and orange straps, steam. 3. Floating block of ice holding a delicate bubble of blue liquid, white light beams. 4. Tall cocktail with a twist of lime peel and layers of glowing blue, pink and orange, black background.
```

#### fin6

```text
1. Vertical stack of large worn racing tires marked by flecks of yellow paint, lit against rusty orange. 2. An old brass coin falling into a tilted stack of coins on teal velvet. 3. Slender palm tree silhouetted on a tiny tropical atoll against pink sky and immense moon. 4. Hundreds of real bundled yellow glass fiber cables plugged into a tall data center patch panel with tiny purple LEDs.
```

#### fin7

```text
1. A tall antique crystal bottle with amber whiskey, dramatic warm gleam of golden light, dark red. 2. A flaming meteor falling down a starry sky towards a city silhouette at the base, bright white streak. 3. Tall clear cup of green tea with a fat straw and black tapioca pearls, cool mint-green backdrop. 4. A single intense orange jelly medicine capsule suspended in pale blue liquid, fizzy air bubbles.
```

## paper.png

### Brief

A landscape sheet, ratio 4:3. Real game texture atlas, EXACTLY SIX independent landscape posters arranged in a clean grid of TWO columns and THREE rows of equal size, 2:1 wide each. No gaps or dividers, no cropping across cells. A straight cut at the halfway point horizontally and one and two thirds vertically. Each cell is a complete separate full bleed landscape poster. No walls, no borders or mockup, just the prints edge to edge. Independent businesses around a rainy, grimy far future port with decades-long interstellar courier flights made these cheap paper advertisements, authentic halftone photographic printing, old folding creases, flyposting scars, faded spot color inks and imperfect printing. Not pristine. Authentic, inventive typography on actual photographs, live action analog film grain; six different layouts and colors. No illustration or vector art. There is ONE distinct bold legible Latin uppercase title on each print as specified and absolutely no other text. No small text. NO Asian glyphs or Chinese letters. Keep text away from edges. In reading order:

#### paper0

```text
Upper left: 'SEND IT HOME' large red letters, image of gloved spacer hand posting a letter in a steel slot with golden light. Upper right: 'REPAIR 24' blue lettering, actual tiny watch cogs and screwdriver on ivory paper.
Middle left: 'STAY AWAKE' industrial black type on a safety yellow picture of a sleepy male freight operator in a hard hat, coffee cup in hand. Middle right: 'AFTER HOURS' cropped, raw monochrome photograph of an adult woman's ecstatic face in a crowded noisy jazz club, scarlet type.
Lower left: 'SEA FARM' pink silk screen ink on dark green, real bristly shrimp jumping out of a net, sparkling sea water. Lower right: 'FOUND' huge white block letters over a gritty photocopied photo of a scruffy tabby cat sleeping on a battered satellite console, dark blue shadows.
```

#### paper1

```text
Upper left: 'GRAFT' condensed yellow type, macro of a silver bionic hand carefully placing an exotic plant in a hydroponics tray, dark green. Upper right: 'ROOMS' white slab serif type, red faded monochrome hotel sign print with photo of lonely empty bed with rumpled sheets.
Middle left: 'DROP SHIFT' violet washed-out low angle photo of two adult skydivers falling from a bulk carrier, cream typography. Middle right: 'LATE FEE' black sans lettering on crumpled orange background with a giant heap of film spools and an old cassette.
Lower left: 'YOUR TURN' distressed white letters next to photo of tired female dockyard worker in blue overalls holding a large wrench, black and white trade union flyer. Lower right: 'NEXT TIDE' dark blue typography, photo of a white ferry speeding through the jade sea towards a port of endless tenements and steel towers.
```
