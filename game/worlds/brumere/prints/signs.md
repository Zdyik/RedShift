# Brumere shop fascias

The built-in image_gen tool generated the four original PNG atlases below, each in a separate call. Each file is 1774 by 887 pixels with four painted boards stacked vertically. The artwork and signs contain English only. The shared prompt followed by the relevant four lines gives the full prompt for that image.

## Installation

Keep the rows in the order of `SHOPS` in `streets.gd`. The shop window stock and hanging fixture use the same tenant index. The face is an opaque quad fixed to a timber board with four brass pins. `signwriting.gdshader` reads the tenant index from the instance alpha channel. It uses the existing worn cabinet normal and roughness maps, shifted by lot, for the grain below the finish. Warm gilding has a separate specular response. The four panels on each sheet use the original pixels and a filter guard at the borders. The normalized sheet layout is one column and four equal rows.

## Shared prompt

Use case: historical-scene. A very high resolution WIDE LANDSCAPE 2:1 authentic photographic game texture atlas of hand-painted antique English signwriter's fascias circa 1889. The entire image is filled exactly with FOUR ultra-wide horizontal shop signs stacked vertically in ONE column. Each rectangular painted face is exactly one quarter of the image height and extends fully across the whole width. No empty space or gaps. Perfectly straight boundaries at 25%, 50% and 75% image height. No wall, environment, hanging hardware, mockup, perspective, drop shadow or external frames. Dead square on, straight edges. Flat, evenly diffuse scan lighting, totally sharp. Each row a DIFFERENT real painted wood fascia, relics of a gaslit and foggy British industrial city. Rich but very dark muted oil enamel background, with large legible hand-brushed, beautifully rendered high-contrast light letters in gold leaf or warm ivory (only as specified), meticulous skilled Victorian signwriting including offset pinlines, hand-painted shades, flourishes, end illustrations. Each board has its own lettering style, patina and end illustration. Signs must look tangible, years of real Victorian weather and physical craft, subtle age cracks, brush striations, fine uneven gold foil, local rubs, worn corners, varnish crazing, narrow streaks of rain, underlying timber grain, aged paint. Keep words easy to read, clean silhouettes, no excess dirt. No vector, digital lettering, 3D bevel renders or cartoon. EXACT TEXT below, SINGLE LINE of English capitals centered in each fascia and filling most of its height, leave at least 15 percent breathing space above and below the words. No additional characters, tiny text, signatures, numbers, no Chinese, no non-Latin characters. Four equal height rows from top to bottom.

## sign_a.png

1. "HART & VANE" large gilded traditional Roman letters with vermilion shadow on bottle green, hand painted stag head on one side and gilt weathervane on the other.

2. "THE IVORY KEY" warm cream thin Tuscan slab serif on oxblood, oval miniatures of miniature ornate brass clock winding keys and small laurel sprays.

3. "GAS & COKE" bold, heavy warm off-white Egyptian slab serif on deeply worn Prussian blue, one little coal-mining wagon and a gas flame painted in yellow ochre at the ends.

4. "LARK'S TEAS" elegant golden letters with graceful swashes on almost black warm olive, single detailed singing lark and silver teapot flanked by tea foliage.

## sign_b.png

1. "FENN & SONS" pale gold Caslon letters on an aged mulberry ground with one beautiful engraved illustration of a stack of books and one of a quill and ink.

2. "IRONMONGER" chunky cream letters shaded in sienna on soot black, painted crossed hammers at left and blacksmith's anvil at right.

3. "APOTHECARY" genuine gold leaf letters in tall decorative period lettering on deep green, miniature mortar and pestle, red foxglove and herb sprigs painted at the ends.

4. "BELL & DIAL" ivory scrolled capitals on midnight blue enamel, one detailed hanging bell on the left and intricate brass watch case on the right with scrolls.

## sign_c.png

1. "THE EMPORIUM" striking carved-looking gold leaf display capitals with a rich ochre drop shadow on dark red lacquer. A very intricate cream and blue china vase painted at either end and small elegant leaves.

2. "PENDULUM" ornate thin lined gold Victorian lettering, on near black green with an elaborate golden sun at left and a gilt crescent moon at right, tiny rays and stars.

3. "MOSS & VALE" graceful ivory letters with muted red shadow on deep umber, illustrations on the ends of delicate medicinal poppies and apothecary bottles with cork stoppers.

4. "TELEGRAPH" bold cream Egyptian slab lettering with simple dark red shadow on dark petrol blue, restrained small gold lightning flashes, and a hand painted Morse key on one end.

## sign_d.png

1. "THE LAMPLIGHT" flame-coloured old gold decorative serif letters on near black, one painted gleaming glass and brass paraffin lantern on the left and a candle on the right, subtle amber halo.

2. "EASTERN POST" big wood type Tuscan ivory capitals and fine red outline on dark maroon, a curled postal horn and a sealed ivory letter at the far ends.

3. "BEYOND DAWN" striking widely spaced classical yellow gold leaf capitals on deep midnight indigo. Small antique painted illustrations of a radiant sunrise above an open book at left, constellation of little stars at right.

4. "COPPER FINCH" pale ivory and gold hand lettering with refined green shadow on dark teal, gorgeously detailed hand-painted golden finch and tiny copper kettle with delicate branches and berries at the ends.
