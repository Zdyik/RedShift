extends RefCounted
## Grams and credits are integers. A stack is one item type.
enum { SCAN, LAMP, DRIVE, TEA, BOTTLE, MEAL, FRUIT, TONIC, TIN, GEL, CELL, COIL, LENS, CIRCUIT, GYRO, QUARTZ, REEF, SEED, BOOK, MAP, LOG, TAPE, CAMERA, POT, PLATE, BOX, JAR, TOOL, PILLOW, TABLET }
enum { PISTOL=30, RIFLE, SMG, SHOTGUN, MARKSMAN, BURST, KATANA, KNIFE, VEST, CUIRASS, HELMET, BRACERS }
enum { ARRAY=42, HARNESS, TRIAGE, STABILIZER, MESH, BROKER }
enum { COFFEE=48, CITRUS, WHEY, SYRUP, WATER, BREW }
enum { SOUP=54, FISH, MISO, PEACH, PUDDING, SALTS }
enum { COCOA=60, CRISP, BERRY, PASTE, RYE, NUTS }
enum { ROTOR=66, VENT, SINK, BEARING, VALVE, ENCODER }
enum { RELAY=72, DIODE, MEMORY, CPU, DRIVER, CODEC }
enum { FUSE=78, INJECTOR, CAP, FILTER, LINK, SERVO }
enum { FIBRE=84, WIRE, BRAID, SEAL, SOLDER, CORD }
enum { LETTER=90, PASS, RECEIPT, GUIDE, MENU, SKETCH }
enum { BEACON=96, MEMO, RECORD, PLATELOG, ORBIT, CIPHER }
enum { WATCH=102, COMPASS, GAUGE, RADIO, METER, DECK }
enum { BINOCULARS=108, SCOPE, FILM, FLASK, WALLET, BADGE }
enum { LOCKET=114, TOKEN, SEXTANT, CHESS, VASE, LANTERN }
enum { REVOLVER=120, LMG, LAUNCHER, RAIL, ARC, BEAM, ECLIPSE, HAMMER, GLAIVE }
const GROUPS:=["All","Gear","Provisions","Components","Archives","Objects","Arsenal"]
const CODES:=["","EQ","PR","CP","AR","OB","AX"]
const ARMOR:={VEST:["Torso",15,18],CUIRASS:["Torso",26,32],HELMET:["Head",10,12],BRACERS:["Arms",7,8]}
# Trigger, damage per hit, magazine, interval, reload, dispersion, recoil, range, muzzle X.
const ARMS:={
	PISTOL:["SEMI",32,14,.215,1.28,.008,.97,66.,.191],
	RIFLE:["AUTO",23,30,.098,1.86,.012,.78,96.,.562],
	SMG:["AUTO",15,38,.064,1.55,.021,.47,53.,.309],
	SHOTGUN:["PUMP",14,7,.78,2.27,.077,3.1,32.,.634],
	MARKSMAN:["SCOPE",87,5,1.02,2.35,.003,3.6,190.,.779],
	BURST:["BURST",27,24,.35,1.72,.009,.72,84.,.473],
	KATANA:["TACHI",54,0,.54,0.,.47,0.,2.62,1.186],
	KNIFE:["DAGGER",33,0,.295,0.,.72,0.,1.73,.262],
	REVOLVER:["HEAVY",68,6,.42,2.30,.006,3.2,110.,.304],
	LMG:["ROTARY",17,90,.055,3.40,.020,.42,90.,.660],
	LAUNCHER:["LOB",90,6,.62,2.90,.004,3.0,70.,.524],
	RAIL:["CHARGE",145,4,1.15,2.60,.0015,4.6,260.,.930],
	ARC:["CHAIN",34,12,.34,2.10,.010,1.1,34.,.480],
	BEAM:["BEAM",8,100,.05,2.40,.001,.12,58.,.566],
	ECLIPSE:["MORPH",46,0,.46,0.,.40,0.,2.45,1.000],
	HAMMER:["MAUL",74,0,.80,0.,.36,0.,2.70,.840],
	GLAIVE:["POLE",42,0,.46,0.,.12,0.,3.25,1.140]}
# Number keys. Press one again for the other weapon on the same key.
const KEYS:=[[PISTOL,REVOLVER],[RIFLE,LMG],[SMG,ARC],[SHOTGUN,LAUNCHER],[MARKSMAN,RAIL],[BURST,BEAM],[KATANA,ECLIPSE],[KNIFE,HAMMER],[GLAIVE]]
const RACK:=[PISTOL,RIFLE,SMG,SHOTGUN,MARKSMAN,BURST,REVOLVER,LMG,ARC,LAUNCHER,RAIL,BEAM,KATANA,KNIFE,ECLIPSE,HAMMER,GLAIVE]
const STOCK:=[
	["Arc surveyor",1,870,245,"A short-range induction scanner. Marks loose objects in sight up to 9 m away."],
	["Helio lamp",1,420,115,"A shoulder light with a soft white beam. Follows the direction of your gaze."],
	["Vector drive",1,1350,320,"A compact servo pack for your suit. Increases sprint speed by 12% while fitted."],
	["Kessari tea",2,290,12,"Smoke, citrus and a hint of salt. A favourite on the long shift at the docks."],
	["Cinder cordial",2,530,24,"Cold-brewed fruit and spice, bottled in small batches on Ember Mesa."],
	["Orbit noodles",2,440,16,"A steaming bowl of buckwheat noodles with miso and kelp from the tidal farms."],
	["Lantern pear",2,160,9,"A delicate orchard fruit. Ripens under the lamps on Cedar Rise."],
	["Blue tonic",2,260,22,"Electrolytes and bitter herbs. Served chilled in the pilot lounges."],
	["Field ration",2,380,14,"Two days of protein packed into a sealed expedition tin."],
	["Pulse gel",2,90,39,"Concentrated glucose for long runs along the ring."],
	["Flux cell",3,340,43,"A shielded power cell. Combine with induction coils to assemble a suit drive."],
	["Induction coil",3,580,62,"Oxygen-free copper wound around a ceramic core. A pair powers a suit drive."],
	["Focal lens",3,230,58,"A blue anti-glare element. Fit it to a power cell to build a shoulder light."],
	["Logic wafer",3,110,36,"A modular board from a courier drone. Combine with a lens and a cell for a scanner."],
	["Gyro core",3,710,96,"A miniature stabiliser with three independent gimbals. Valuable to repair shops."],
	["Ice quartz",3,410,80,"A cluster of blue prisms recovered from a comet tail beyond the relay."],
	["Reef sample",3,330,55,"A sealed living sample. Its fronds follow the rhythm of the tidal pumps."],
	["Seed ampoule",3,120,23,"A sealed packet of seeds from the orchard gene bank. Trade at a shop counter."],
	["The far garden",4,310,17,"An old paperback. Its last page is folded into the shape of a star."],
	["Transit folio",4,380,32,"Annotated plans of the ring, complete with a mechanic’s shortcuts."],
	["Flight recorder",4,650,81,"A recovered voice transcript from a survey ship on the outer lanes."],
	["Shift cartridge",4,160,49,"A tiny magnetic cartridge with a handwritten note from the night watch."],
	["Rangefinder",5,820,139,"A precision field camera from the first expedition. The lens is still spotless."],
	["Pocket fern",5,970,38,"A small shade-loving fern. Set it on a shelf or bring a little green aboard."],
	["Porcelain dish",5,260,10,"Hand-thrown ceramic with a narrow brass rim. Made on the kiln deck."],
	["Transit case",5,4600,90,"A sealed freight case with a reinforced shell. Fit for a long crossing."],
	["Glazed vessel",5,1220,65,"Wheel-thrown pottery with a pale glaze. Each ridge was cut by hand."],
	["Torque driver",5,960,68,"A ratcheting driver from a maintenance kit. Useful stock for the repair stalls."],
	["Berth cushion",5,740,26,"A vacuum-packed sleeping cushion, soft enough for an overnight watch."],
	["Slate terminal",5,510,88,"A pocket terminal still displaying the last route traced by its owner."],
	["VX-9 Pistol",6,510,180,"Compact semi-automatic sidearm. Tap to fire individual shots. The counter rides on the slide."],
	["Kite Rifle",6,1520,420,"Ion-coated slugs from a twelve-stage coil. Climbs up and to the right, then settles. Short bursts stay tight."],
	["Rook SMG",6,930,360,"Rapid automatic fire for close quarters. The rounds break up into squares of light on impact."],
	["Bore Shotgun",6,1750,460,"Eight molten pellets per shell. Knocks light targets back. Loads one shell at a time and can fire mid-reload."],
	["Sable DMR",6,1940,540,"Precision rifle with a magnified optic. The shot leaves a veil of dark smoke along its path."],
	["Iris Carbine",6,1240,400,"Three-round burst, one colour per round. Land all three on one target for a bonus prismatic hit."],
	["Kiri Tachi",6,1180,350,"A long curved blade. Hits fill the spirit gauge. R spends it on a three-cut spirit combo. Guard at the last moment to parry."],
	["Talon Dagger",6,180,95,"Four quick cuts. R dashes in with the point first. Any strike from behind is a critical hit."],
	["Weave Vest",6,580,225,"Light torso protection. Replaces the heavier cuirass. Shield charge recovers out of combat."],
	["Atlas Plate",6,1580,410,"Heavy ceramic torso shell. Replaces the light vest and adds a higher capacity shield."],
	["Arc Helmet",6,440,240,"Ballistic face shield and insulated crown. Stacks with either torso shell."],
	["Flex Bracers",6,290,170,"Paired forearm shells. The additional plating reduces damage even after the shield breaks."],
	["Parallax array",1,410,370,"Extends the Arc surveyor from 9 to 14 metres. Fit both modules to see distant items."],
	["Load frame",1,820,420,"A powered shoulder frame. Adds 10 kg to your carrying capacity while fitted."],
	["Triage pump",1,290,260,"A metered injector that increases the healing effect of provisions by 50%."],
	["Gyro brace",1,440,320,"A counter-rotating mass in the wrist mount. Tightens firearm spread by 20%."],
	["Return grid",1,380,325,"Routes waste heat through the suit lining. Shield charge returns 50% faster."],
	["Broker key",1,85,360,"A brass exchange token. Earn 15% more credits on non-arsenal sales."],
	["Night roast",2,310,18,"Cold coffee from the midnight platform. The beans spend a month in a cedar barrel."],
	["Sunrise fizz",2,330,13,"Sparkling mandarin juice in a pressure flask. Open slowly in low gravity."],
	["Almond milk",2,390,16,"A breakfast staple from the terraces. Fermented with a pinch of lemon zest."],
	["Cedar nectar",2,240,29,"Concentrated tree sap tapped during the artificial winter on Cedar Rise."],
	["Glacier water",2,520,11,"Clear meltwater filtered through the basalt beds under the freight deck."],
	["Iron chai",2,350,20,"Black tea with a sharp finish of clove. The kettle at the night market never cools."],
	["Mushroom broth",2,390,21,"A self-heating tin of dark broth from the shaded beds of the garden district."],
	["Smoked trout",2,200,27,"Fillets preserved in mustard oil. A silver stamp gives the number of the tidal tank."],
	["Barley miso",2,180,19,"Aged beneath the warm exhaust ducts of the station bakery."],
	["White peaches",2,310,26,"A short harvest from the high orchard, packed in their own juice."],
	["Rice custard",2,220,16,"A small custard baked with vanilla. The can doubles as a measuring cup."],
	["Recovery salts",2,140,42,"A fast-acting electrolyte mix issued to exterior maintenance crews."],
	["Bitter cocoa",2,90,17,"A foil brick of pressed cocoa, scored for sharing between two pilots."],
	["Kelp crisps",2,72,12,"Thin sheets of roasted kelp. The packet still carries a trace of sesame smoke."],
	["Dried berries",2,130,15,"A handful of sour red berries dried under the transit deck lamps."],
	["Rescue paste",2,120,46,"High-density food for emergency kits. The tear strip works with gloves on."],
	["Rye wafers",2,155,10,"A vacuum pack of toasted rye from a family bakery near the lift."],
	["Spiced cashews",2,165,16,"A peppery snack favoured by the dockside shift. Keep the seal dry."],
	["Axial rotor",3,390,64,"A nine-bladed impeller with a balanced hub. Used in wrist stabilisers."],
	["Duct fan",3,310,53,"A compact air mover salvaged from the clinic ventilation system."],
	["Heat sink",3,430,71,"Stacked fins conduct heat away from an overloaded suit circuit."],
	["Mag bearing",3,260,57,"Suspends a shaft in a magnetic field. The races show almost no wear."],
	["Bypass valve",3,360,49,"A spring-loaded relief valve from the coolant return line."],
	["Shaft encoder",3,190,70,"A notched timing wheel. Counts revolutions in a zero-gravity drive."],
	["Signal relay",3,90,38,"A low-noise switch for extending the reach of a scanner."],
	["Diode matrix",3,60,33,"A one-way grid that protects suit electronics from voltage spikes."],
	["Cache bank",3,75,65,"Six ceramic memory blocks recovered from a customs terminal."],
	["Nav processor",3,105,84,"A radiation-hardened chip built for the outer traffic lanes."],
	["Motor board",3,130,55,"A repairable controller for the load frame servos."],
	["Optical codec",3,85,46,"A bank of miniature receivers. Converts pulses of light into data."],
	["Thermal fuse",3,95,26,"A replaceable thermal cutout for a portable power supply."],
	["Dose valve",3,155,52,"Meters a single dose through a replaceable sterile nozzle."],
	["Capacitor",3,230,46,"A high-current capacitor with insulated terminals and a bleed resistor."],
	["Microfilter",3,180,36,"A sterile membrane fine enough to catch dust from the refinery."],
	["Dock coupler",3,325,61,"A quick-release socket with a brass locking collar."],
	["Linear servo",3,310,63,"An electric ram from a freight loader. A pair can lift a heavy pack."],
	["Glass fibre",3,180,35,"A short spool of optical cable from the observatory uplink."],
	["Silver wire",3,270,44,"Fine conductors wound on a ceramic bobbin. Used in shield repairs."],
	["Carbon braid",3,130,43,"A bundle of carbon fibres woven for flexible load-bearing joints."],
	["Seal tape",3,120,21,"Silver tape rated for a short exposure to vacuum."],
	["Tin solder",3,240,28,"Low-temperature solder on a workshop reel. Flows under a small heat lamp."],
	["Rescue line",3,310,39,"Braided tether with a reflective tracer from the rescue lockers."],
	["Unsent letter",4,45,28,"Folded twice. The return address belongs to a demolished section of the ring."],
	["Last boarding",4,32,34,"A boarding pass with a seat number pencilled over the original."],
	["Repair docket",4,26,25,"A torn invoice stamped by a mechanic at the freight gate."],
	["Rooftop atlas",4,270,39,"A survey of the upper gardens. One landing is marked in ink."],
	["House recipes",4,225,32,"A kitchen notebook held together with a copper clip."],
	["Skyline study",4,320,48,"A book of perspective sketches signed by a junior architect."],
	["Beacon loop",4,130,70,"A sealed data cartridge from an unmanned relay."],
	["Customs memo",4,165,57,"A copy of an incident report from the transit office."],
	["Clinic record",4,110,62,"A red cartridge marked for the chief medic."],
	["Founder plate",4,210,84,"A metal negative of the station dedication plaque."],
	["Orbit chart",4,155,50,"A transparent plotting plate with two tracks etched along the edge."],
	["Relay cipher",4,180,75,"A punched brass card from an obsolete sorting machine."],
	["Pilot watch",5,165,154,"A mechanical chronograph with a second hand set to the old station day."],
	["Ring compass",5,210,128,"A brass instrument that measures rotation against the station spine."],
	["Depth gauge",5,265,83,"An enamel dial from the tidal tanks. The red needle marks a record dive."],
	["Wave receiver",5,405,108,"A pocket shortwave receiver with a telescopic antenna and worn tuning wheel."],
	["Light meter",5,265,92,"A ceramic exposure meter. Its last reading was taken in the greenhouse."],
	["Tape deck",5,490,125,"A miniature recorder with two visible reels. The tape is blank."],
	["Field glasses",5,520,160,"A pair of folding optics with a rubber grip and brass focus wheel."],
	["Pocket scope",5,335,120,"An engraved telescope carried by a navigator on the first ore run."],
	["Film capsule",5,140,65,"A spool of unexposed silver film. Keep away from direct sunlight."],
	["Hip flask",5,210,71,"A slim brushed metal flask. Someone has polished away the monogram."],
	["Credit fold",5,135,54,"An empty leather wallet with the outline of an old transit card."],
	["Service badge",5,75,87,"A numbered staff badge. The original enamel has survived a hundred shifts."],
	["Sun locket",5,95,148,"A hinged pendant with a miniature image of the original solar array."],
	["Transit medal",5,85,96,"A commemorative token from the opening of the first public lift."],
	["Star finder",5,210,185,"Three calibrated rings for locating a star through the station glass."],
	["Ivory rook",5,165,81,"A heavy ceramic chess piece with a chipped battlement and a felt base."],
	["Kiln vase",5,530,106,"A narrow stoneware vessel banded in oxidised copper."],
	["Storm lantern",5,420,135,"A caged lamp from the emergency shelters. A little charge remains in the core."],
	["Vesper Revolver",6,1240,430,"Six heavy rounds and a barrel that throws the hand up. Each hit rocks the target back. Take your time between shots."],
	["Gale LMG",6,6200,690,"Three barrels turned by a motor. Hold right mouse to spin them up first. Accuracy improves as they reach full speed."],
	["Meteor Launcher",6,4300,760,"Lobs plasma charges that burst on contact. Mind the blast radius. Aim to see where the charge will land."],
	["Perihelion Rail",6,5100,880,"Hold fire to charge the rails, then the slug goes through everything in its line. Release early to cancel."],
	["Tempest Projector",6,2700,640,"A bottled storm. The discharge jumps from the first target to as many as three more nearby."],
	["Helion Beam",6,2900,620,"A continuous cutting beam. Damage rises while it stays on target. Let the gills vent before it overheats."],
	["Eclipse Charge Blade",6,5400,820,"Sword and shield. Hits charge the phials. R locks the shield over the blade as an axe that spends them."],
	["Anvil Hammer",6,9800,700,"Tap for swings, hold to charge three rings of gravity, release to slam. The shock reaches everyone nearby."],
	["Wisp Glaive",6,2600,560,"Long sweeping cuts that keep a crowd at bay. R throws the crescent of light ahead of the blade."]
]
const PAGES:=[
	["The far garden   /   118","After the last ship left, we kept the orchard on station time. Every morning at six the branches turned to face a sun that had been gone for years."],
	["Margin notes   /   Deck access","At the ring crossing, follow the dashed line through the towers. The brass rail beside a front door leads all the way to the roof. Move sideways at a landing to reach an open window."],
	["Survey 07   /   Last transmission","We passed the beacon at dawn. The return signal sounded twice. There is only one transponder on this ship. I logged both readings and left the receiver on."],
	["Night watch   /   03.16","Found the little courier waiting by the west freight gate again. Its destination was stamped HOME. I sent it to the orchard. It came back with a pear."],
	["Unsent letter","I went back to our window. The whole corridor has gone, but a new family has put a table in exactly the same patch of sun. I let them keep the key."],
	["Last boarding","The gate machine printed a second pass for seat 04. It was still warm when the shuttle came back. The cabin had only three seats."],
	["Repair docket","Customer paid for two seal kits and asked me to leave one in the airlock. No names. The next morning the old pressure leak was gone."],
	["Rooftop atlas","Take the lift to the last occupied floor. Walk up the remaining flight. At dawn the moving shadow of the antenna points directly at the first tree we planted."],
	["House recipes","When the pears are almost ripe, turn off the orchard fans for six minutes. Pick the fruit that falls on its own. That is the only secret in our cordial."],
	["Skyline study","I drew the skyline from every home I lived in. Stack the pages against a lamp and you can see the station growing around a single old lift."],
	["Beacon loop","Signal acquired. Range eight kilometres. Range four kilometres. Range two kilometres. Signal lost. Maintenance note — the transmitter was inside our own hull."],
	["Customs memo","Someone kept sending an empty crate up and down the lift. Inside the lid we found a pencil and a game of chess. White to move."],
	["Clinic record","Three patients reported hearing rain during the night shift. We checked the pipes twice before finding the old weather recording in the nursery."],
	["Founder plate","The first name on the plate is a tugboat. Without that little ship we would still be trying to catch the spine of the station as it drifted towards the moon."],
	["Orbit chart","The blue line is the route we filed. The second is the path the ship actually took. The lines part at the airlock, long before we started the engines."],
	["Relay cipher","Hold the card against the arrivals board at midnight. Read only the letters in the little windows. Tonight they spell the name of a ship due home in spring."]
]
const FORMULAE:={
	SCAN:{CELL:1,LENS:1,CIRCUIT:1}, LAMP:{CELL:1,LENS:1}, DRIVE:{CELL:1,COIL:2},
	ARRAY:{LENS:1,RELAY:1,FIBRE:1}, HARNESS:{SERVO:2,BRAID:1,DRIVER:1},
	TRIAGE:{INJECTOR:1,FILTER:1,VALVE:1}, STABILIZER:{ROTOR:1,BEARING:1,ENCODER:1},
	MESH:{SINK:1,DIODE:1,WIRE:1}, BROKER:{CPU:1,MEMORY:1,CODEC:1},
	CELL:{CAP:1,FUSE:1}, CIRCUIT:{SOLDER:1,RELAY:1}, COIL:{WIRE:1,LINK:1},
	GYRO:{VENT:1,ENCODER:1}, GEL:{SALTS:1,SEAL:1}, TOOL:{CORD:1,LINK:1}}
const START:={SCAN:1,LAMP:1,TEA:2,TONIC:1,CELL:2,COIL:1,BOOK:1,TOOL:1,
	PISTOL:1,RIFLE:1,SMG:1,SHOTGUN:1,MARKSMAN:1,BURST:1,KATANA:1,KNIFE:1,REVOLVER:1,LMG:1,LAUNCHER:1,RAIL:1,ARC:1,BEAM:1,ECLIPSE:1,HAMMER:1,GLAIVE:1,VEST:1,CUIRASS:1,HELMET:1,BRACERS:1,COFFEE:1,RELAY:1,FIBRE:1,LETTER:1,WATCH:1}
const LIMIT:=24000

static func title(id:int)->String:return STOCK[id][0]
static func group(id:int)->int:return STOCK[id][1]
static func melee(id:int)->bool:return ARMS.has(id) and ARMS[id][2]==0
## The number key that draws a weapon.
static func slot(id:int)->int:
	for i in KEYS.size():
		if KEYS[i].has(id):return i+1
	return 0
static func weight(id:int)->int:return STOCK[id][2]
static func price(id:int)->int:return STOCK[id][3]
static func code(id:int)->String:return CODES[group(id)]+"-%03d"%(id+1)
static func is_arm(id:int)->bool:return (id>=PISTOL and id<=BRACERS) or id>=REVOLVER
static func archive(id:int)->Array:return PAGES[id-BOOK if id<=TAPE else id-LETTER+4]
static func duration(id:int)->int:
	if id<COFFEE:return [55,60,90,40,75,80,120][id-TEA]
	return [100,55,65,115,45,80,90,75,60,70,65,105,110,35,60,125,45,85][id-COFFEE]

static func healing(id:int)->int:
	if id<COFFEE:return 42 if id in [TONIC,GEL] else 20
	return [12,16,23,25,14,21,32,31,26,28,24,44,18,12,20,50,19,24][id-COFFEE]

# A room kit is shared by many buildings. Keep its original order and
# transforms intact so every shelf keeps its pickup keys after streaming.
const AISLES:=[
	[COFFEE,18],[ROTOR,24],[LETTER,12],[WATCH,18],[ARRAY,6],
	[SALTS,1],[INJECTOR,1],[TRIAGE,1],[PASTE,1],[FILTER,1]]
static func room_items(kit,building:int,floor_id:int,deck:int)->Array:
	var rows:Array=kit.loose.duplicate()
	var theme:int=([3,0,0,3,1,2,0,3,1,1] if kit.home else [0,3,1,0,5,1,2,2,3,0,3,1,1])[kit.kind]
	var seed_id:=building*31+floor_id*17+deck*7
	for j in 12:
		var aisle:int=theme if j<7 else ([0,2,3,1,4][j-7])
		if aisle==5:aisle+=j%5
		var pool:Array=AISLES[aisle]
		var item:int=pool[0]+posmod(seed_id+j*5,pool[1])
		for i in [j*3+1,j*3+2]:
			rows[i]=[item,rows[i][1],rows[i][2]]
	# Small goods along the front lip. Leave moving service benches clear.
	if kit.kind<(6 if kit.home else 9):
		var product:int=[SOUP,FUSE,BEACON,WATCH,SALTS,PASTE][theme]
		var offset:=posmod(seed_id,3) if theme<4 else 0
		rows.append([product+offset,kit.desk+Vector3(-.38,0,.515),-.24])
		rows.append([COFFEE+posmod(seed_id,6),kit.desk+Vector3(.28,0,.515),.21])
	return rows

# Locations registered by the ship and station builders before boarding.
static func display(host:Node3D,rows:Array):
	if rows.is_empty():return
	if not host.has_meta("cargo_stock"):
		host.add_to_group("cargo_stock")
		host.set_meta("cargo_stock",[])
	host.get_meta("cargo_stock").append_array(rows)

static func stand(parent:Node3D,at:Transform3D,rows:Array,counter:=Vector3.INF):
	var host:=Node3D.new()
	host.name="Display"
	host.transform=at
	parent.add_child(host)
	if counter!=Vector3.INF:host.set_meta("checkout",counter)
	display(host,rows)

# A service drawer mounted on the accessible side of a freight container.
# The chassis remains solid after the latch retracts.
static func locker(parent:Node3D,origin:Vector3,turn:Basis,variant:int):
	var mount:=Node3D.new()
	mount.name="Recovery"
	mount.transform=Transform3D(turn,origin)
	parent.add_child(mount)
	var body:=preload("res://scripts/relay_forge.gd").new()
	var steel:=Color("566370")
	var stripe:=Color("d57431")
	body.paint(Color("19242b"))
	body.box(Vector3(0,.31,.01),Vector3(1.32,.67,.05))
	for x in [-.627,.627]:
		body.paint(steel,.33,.55)
		body.box(Vector3(x,.309,.206),Vector3(.07,.64,.4))
		body.paint(stripe)
		for j in 5:body.box(Vector3(x,.08+j*.108,.413),Vector3(.061,.05,.02))
	for y in [0.,.62]:
		body.paint(steel,.38,.49)
		body.box(Vector3(0,y,.21),Vector3(1.33,.055,.424))
	body.paint(Color("8df4fe"),.25,.23,1.31)
	body.box(Vector3(0,.583,.36),Vector3(1.15,.026,.07))
	body.place(mount,"Housing",Mats.sm("relay_prop"),48.)
	var lid:=preload("res://scripts/relay_forge.gd").new()
	lid.paint(Color("394652"),.48,.56)
	lid.box(Vector3(0,.308,.391),Vector3(1.179,.56,.042))
	for j in 9:
		lid.paint(Color("15232e"))
		lid.box(Vector3(0,.07+j*.059,.412),Vector3(1.153,.014,.016))
	lid.paint(stripe,.32,.56)
	lid.box(Vector3(0,.31,.427),Vector3(.71,.185,.043))
	lid.paint(Color("ffe5bd"),.29,.31,.77)
	for x in [-.25,.25]:lid.box(Vector3(x,.315,.454),Vector3(.041,.118,.022))
	var shutter:=lid.place(mount,"Shutter",Mats.sm("relay_prop"),48.)
	Kit.col_box(mount,Vector3(1.32,.68,.42),Vector3(0,.305,.18))
	var items:Array=[[COIL,CELL,LENS],[CIRCUIT,CELL,GYRO],[GEL,TONIC,LOG],[CAMERA,LENS,QUARTZ],[DRIVE,TOOL,CELL],[LAMP,SCAN,LOG]][posmod(variant,6)]
	mount.set_meta("drawer",[shutter,items])
	mount.add_to_group("recovery")

