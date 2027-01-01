# Bildelemente für Nebelsilber

Die sechs PNG-Dateien wurden für Mourntoll mit der integrierten
Bildgenerierung von OpenAI erstellt. Als visuelle Referenz diente das
[Konzeptbild aus Issue 131](../../docs/galerien/Nebelsilber/Vorlage.png).
Für die übrigen Bewohner diente das neu erstellte Odo-Porträt als Vorlage.
Das Konzeptbild gehört nur zur Vergleichsgalerie.

[Porträts](../portrait.gd), [Nebel und Silber](../tracery.gd),
[Symbole](../quick_slot.gd) sowie [Glas und Füllstand](../globe.gdshader)
werden im Spiel einzeln gezeichnet. Die [Fassungen](../../tools/quick_bar.py)
entstehen in Blender. Alle Texte, Linien der Aktionen und Platznummern
zeichnet Godot zur Laufzeit.

## Eingaben für die Bildgenerierung

### [odo.png](odo.png)

```text
Use case: stylized-concept. Create a single isolated high resolution game dialogue portrait
asset on real transparent background. Reference: match exactly the elderly lantern keeper
portrait at bottom LEFT of the supplied artwork, unchanged look and composition. Only the
bust with hat and hand holding lantern. Square framing, centered, filling the image with a
little transparent margin. Same three-quarter profile looking RIGHT, wise frowning weathered
face, grey swept hair and long beard, broad dark brown felt pilgrim's hat angling up to the
right, dark blue-black heavy textured wool cloak and small brass disc brooch, knuckles just
under his chin on the right, holding a glowing amber medieval lantern at lower RIGHT. Exact
subdued lighting, cool silver edge on the left and subtle warm light on right of his brow and
beard. Painterly hyper-detailed realistic dark fantasy. Softly fade cloak and lantern base
into transparent smoky wisps at bottom. No scene, no circles, UI, text or
borders.
```

### [silver.png](silver.png)

```text
Use case: stylized-concept. A transparent decorative spritesheet with just two separate
silver ornaments exactly matching the supplied reference's UI in style, proportion, material
and lighting. Wide landscape 3:2 transparent image. Top third: ONLY the wide thin horizontal
silver ornament from above Odo's text. Tiny three dimensional antique cracked hanging silver
bell at center in an incomplete silver hairline circle. Wispy long thin silvery thorn
branches extend horizontally, symmetrical, curling up slightly before trailing down on either
side, tiny ice blue buds, a few leaves. Total width six times height. Bottom two thirds:
centered by itself, the elaborate thin silver thorn branch circular frame from around the
left red orb in the bottom left of the reference. Empty transparent circular opening for the
orb. Twig protruding left with tiny blue buds, curled decorative tendril trailing bottom
right. Exactly the same delicate thin open wisps of silver catching cold white highlights,
very dark gunmetal shadows. High resolution realistic fantasy RPG artwork for use on nearly
black. No red orb, no globe, no lettering, no
background.
```

### [icons.png](icons.png)

```text
Use case: stylized-concept. Clean landscape transparent 5 by 2 icon atlas for Mourntoll.
Match the ten inventory pictograms at the bottom of the supplied concept drawing precisely.
EXACTLY two rows of five. Each icon centered in a separate invisible square tile, equally
spaced with 12 percent transparent margin. Wide 2.5:1 canvas. Row 1 left to right: diagonal
steel longsword pointing up right, shorter diagonal steel dagger with brown grip up right and
point down left, double edged metal battleaxe with wooden shaft angled up right, luminous
teal spiral portal vortex, round clear glass potion vial with cork filled with dark red
liquid. Row 2 left to right: same corked spherical potion vial with blue liquid, flying
orange blazing fireball with tail to upper right, crystalline icy pale blue snowflake, oval
horizontal ring of flames, tilted engraved bronze bell with clapper. Realistic highly
detailed dark fantasy, luminous and colorful as in reference. Transparent background. NO
frames, NO numerals or text, NO slot outlines, NO circles around items, NO other
objects.
```

### [mist.png](mist.png)

```text
Use case: stylized-concept. A wide 2.8:1 dark fantasy game UI background texture, like ONLY
the blue black smoky background underneath the dialogue and inventory in the bottom half of
the attached reference. Fill the image with the subtle midnight-blue and charcoal black
painterly mist texture. Deep black-blue around #0e161c. Fine thin swirling wisps of luminous
blue smoke and hints of cold silver around the very left and right sides trailing into
dimness, dark mostly empty center, subtle fine brushwork and varied misty patches across the
dark field. Precisely reproduce the nocturnal color tones. A clean empty rectangular texture
only, edge to edge, no border, no illustration, no characters, no objects, no village, no
landscape, no light source, no symbols, no UI elements, no text or
letters.
```

### [orbs.png](orbs.png)

```text
Use case: stylized-concept. Two isolated fantasy game HUD sprites on transparent background.
Match the red and blue glass spheres in the bottom corners of reference exactly: side by
side, a perfectly round transparent dark ruby red crystal ball on left and a perfectly round
deep sapphire blue crystal ball on right. 2:1 landscape, each orb centered in its own square
half filling 90% of height with transparent margins. Full, moody, dark and mysterious softly
luminous glass, vivid roiling veins of wispy red and blue light brighter in the lower part
inside each sphere. Subtle dark edges. A bright white specular glint at upper right of the
red orb and upper left of blue orb. Thin dark silver rim. No vines or protruding decorations,
no pedestals, no cast shadows, nothing else. No text or UI, no
numbers.
```

### [residents.png](residents.png)

```text
Use case: stylized-concept. A transparent 2-by-2 square spritesheet of four isolated chest-up
portraits for the same dark fantasy game as the attached lantern keeper. Four entirely
DIFFERENT people of a medieval German village wearing period clothing and in exactly the same
detailed realistic painterly style as that reference. All are turned in three-quarter profile
facing towards the RIGHT, same size, each occupies its own equal square quadrant with
generous fully transparent spacing, smoky blue-black fading edges into true alpha at the
bottom of each bust as in the reference. Cool silver rimlight from left and warm subtle amber
glow on their cheeks from the right, very dark shadows. Top left JARA serious middle-aged
woman miller with white flour-dusted linen headscarf, a dark moss green wool dress, holding
sheaf of wheat. Top right IVO solemn middle-aged gaunt male gravedigger with dark graying
pointed beard, soft dark muted burgundy cap, dark purple-brown hooded cloak and small brass
disc fastening. Bottom left RABAN burly red-bearded blacksmith in his forties leather apron,
dark short hair, smith hammer. Bottom right ENNA dark-haired female herbalist, mature,
weathered face, red bodice over dark green gown, holding a small glass potion. No lantern, no
broad brimmed hats, no words, no lettering or borders. Entirely transparent background with
clear space between each
bust.
```
