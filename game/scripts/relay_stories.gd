extends RefCounted
## One entry per person, including walkers and seated passengers. Their work
## and their small personal stories share the same station visit.
# Name, occupation, first line, player question, answer, return line.
const PEOPLE:={
"rook":["Rook","Loadmaster","Ever landed a tonne of fruit without bruising a single pear?","Why pears?","Price of a pear here? Four hours of my time. I count every one.","The sling is clear. Want the controls again?"],
"nell":["Nell","Postmaster","One letter left in my bag. The address is sixty-three years out of date.","Does the post still pay?","By the gram. A postcard buys lunch. A love letter can put a kid through school.","I keep looking for that little red envelope."],
"ivo":["Ivo","Registry clerk","I can find a birth record in five seconds. A living person takes longer.","Who keeps the old addresses?","I do. They made the old streets into a cistern. People still send birthday cards.","I saved you a place in the queue."],
"sena":["Sena","Radio astronomer","See the two traces? That faint one is a weather buoy singing to itself.","Do you ever hear voices?","Once. Dad had left a channel open on his fishing boat. I heard him making soup.","The receiver is warm. The night shift left it on for us."],
"nima":["Nima","Medic","Walk heel to toe for me. Good. The spin has not got to you yet.","Do couriers get dizzy?","Usually at the window. Pick a bolt in the floor and let the sky go round it.","Still steady on your feet, Captain?"],
"orla":["Orla","Flight instructor","That model has a better landing record than my whole first class.","Where can I get some practice?","Take Pipit out from Dock 3. Fly through the three blue beacons and bring her down gently.","Did you fly today or just come to heckle the model?"],
"cass":["Cass","Race mechanic","The amber glider is mine. She needs a push just after the line.","What's the trick?","Face the table from the lift side. Watch for BOOST twice. One clean tap each lap.","I can hear that little bearing from across the hall."],
"ada":["Ada","Lantern keeper","I make one lantern each year. The paper gets thinner every time.","Who taught you?","My mother. She used to draw the coast of home on the paper before we folded it.","Mind the wax. I've just poured a fresh batch."],
"teahand":["Yun","Tea blender","Three regulars, three cups, and the porter has mixed up my labels.","Where do the leaves grow?","On a ship that never lands. Juno buys the last flush. Says it tastes like rain.","I put your apron on the hook by the counter."],
"teaporter":["Bo","Tea porter","If you want a cup, see Yun out front. I can only sell you a tonne.","Where do you take the empties?","To the lantern makers. The wooden cases turn into ribs. The paper turns into sky.","You caught me between loads."],
"jogger":["Rhea","Track coach","Two gates, one turn. Think those flight boots can keep up?","How do you run on a wheel?","Eyes on the next tree. If I look straight up, all I see is how far I have to go.","Ready to put another dent in the path?"],
"mech1":["Fenn","Drive fitter","Hot bell. Last person to touch it left a perfect print.","What's the oldest part on this ship?","My spanner. The ship lost its last original part on Tuesday.","Let it cool. Half my job is waiting."],
"mech2":["Jae","Hull surveyor","I keep finding blue light in the gaps between these crates.","Did someone lose something?","Vasquez was looking for her manifest. Check the pad five stacks.","That pad gives me a new mystery every shift."],
"hand0":["Moss","Ramp hand","Morning, Captain. The clock on my locker insists it's night.","Why two clocks?","One for here. One for the person I still call before bed.","Made it round another shift. Did you?"],
"hand1":["Leda","Marshaller","See those long shadows? Pad three just got new floods.","Who gave us the good pad?","Hale. Wouldn't let us move that booking for seven years.","Still got the best light on the deck."],
"hand2":["Toll","Freight runner","Four hundred arrivals and a new pair of soles every month.","Ever thought of flying instead?","And give up a job where I get to see every single ship?","I could do this loop with my eyes shut."],
"patron0":["Vale","Retired pilot","I keep a seat for the Tessaly crew. You'll do till they come back.","How long have you waited?","Long enough for Juno to stop bringing the extra glass.","That seat is still free."],
"patron1":["Ona","Long-haul pilot","My daughter just turned forty. I'm thirty-six.","What did you get her?","A photograph of us at the same age. Mine is the one in colour.","She sent a reply. Wants me to meet the grandchildren."],
"patron2":["Holt","Survey pilot","You look like someone trying to decide whether to say goodbye.","Do you always say it?","I leave a note under the sugar bowl. Means I have to come back and get it.","No one has moved the sugar bowl."],
"patron3":["Mae","Night baker","Juno saves the good coffee for the people who work through dawn.","When is dawn here?","When the timer on the first tray of bread goes off.","You should try the little rolls. They're still warm."],
"teaguest0":["Sol","Glassblower","Three hot kilns today. Something cool and green would be lovely.","What's in that case?","A window for a ship the size of a seed. Pipit lost a light cover.","I've put the last kiln to bed."],
"teaguest1":["Neve","Rail electrician","The sweet red blend got me through a double shift on Line 3.","What keeps you up at night?","One lamp flickers between Garden Gate and the Cross. I can see it from my flat.","I found the loose wire. First good sleep in months."],
"teaguest2":["Orr","Trail guide","Something dark and bitter before I head upstairs.","Where's the quietest spot?","West of Moonwell, past the last row of trees. Ada strings up her lanterns there.","I saved a seat in the shade for you."],
"teaguest3":["Lin","Shipwright","They built a whole tea shop round my favourite standing table.","You were here first?","I welded that seam. I can still find it with my eyes shut.","Still standing. The table and me."],
"grp0_0":["Eris","Commuter","My brother landed this morning. He's twenty-two. I'm forty.","Was that awkward?","For about ten seconds. Then he stole my lunch.","He says we still laugh the same."],
"grp0_1":["Paz","Returning courier","My little sister has grey hair now.","What did you talk about?","Lunch. It was easier than trying to remember what year it was.","Eris tells me you two spoke."],
"grp0_2":["Noor","Portrait artist","Hold still. I'm trying to catch the reflection of the trains.","Do you paint faces too?","That pair over there. One portrait before his jump and another after.","The paint finally dried."],
"grp1_0":["Rill","Importer","They raised dock fees again. Even on empty crates.","What are you shipping?","Empty crates. Terrible time to be me.","Got a buyer for my crates yet?"],
"grp1_1":["Dara","Rain technician","Silver curtains over the terrace this morning. Did you see?","You make it rain?","Only on Tuesdays. The rest of the week I mend umbrellas.","The forecast is entirely up to me."],
"grp2_0":["Eli","Colony liaison","Have you heard anything from Tessaly?","Why Tessaly?","My father planted the first orchard there. He sends a pear every winter.","I'd even settle for a picture of a pear."],
"grp2_1":["Vik","Dispatch clerk","Don't let Eli see an empty mailbag. He'll take it personally.","Do you check it for him?","Every shift. Twice, if it's cold.","Another ship due in ten minutes."],
"grp3_0":["Keir","Bookbinder","I sold my sister's letters to the archive.","Does she mind?","Only that I got more for the envelopes. She drew birds on them.","I'm binding the copies for her."],
"grp3_1":["Ari","Tram driver","Take the train sometime. The whole street fits in the window.","Which side has the view?","Face away from the platform. There's a gap between the towers just after the Cross.","Still riding, Captain?"],
"grp3_2":["Wen","Clock repairer","I fix the little brass clocks. The big one belongs to the Council.","What breaks most often?","The date wheel. Couriers keep winding it forward by hand.","You're just in time."],
"walker0":["Nia","Ice seller","Give me the shady side of the street, please.","How far to the freezer?","About two minutes longer than this ice has left.","The next load is already melting."],
"walker1":["Otis","Line inspector","I'm counting the amber lights on the rails.","Missing any?","One. Neve says she'll get it on the night shift.","I can count them in my sleep."],
"walker2":["Mina","Seamstress","That jacket could use a deep inside pocket.","What would you put in it?","A note to your future self. Nobody else knows the right size.","Still thinking about that pocket?"],
"walker3":["Dov","Cartographer","My map's already out of date. They moved the noodle cart.","Any shortcuts?","The station lift and the stairs sit at opposite ends of each platform.","Found the cart. It was behind me."],
"walker4":["Uma","Parcel runner","Four minutes to make the next train. Plenty of time.","What's the rush?","A birthday cake. The little candles keep setting off customs.","The cake survived. Just."],
"walker5":["Sal","Street cleaner","Stand back. The paving shines for about ten seconds.","What's the worst spill?","Moonbean syrup. You can follow the footprints for three stops.","Fresh polish. Watch your boots."],
"seat_a":["Elin","New resident","We moved up from the docks when the twins came.","How do they like the sky?","They think the people overhead are walking on their hands.","The twins finally fell asleep."],
"seat_b":["Gus","Nursery teacher","The little ones are trying to count all the windows overhead.","How many did they get?","Forty, then someone spotted a shuttle and we had to start over.","We're up to fifty-three."],
"seat_c":["Bess","Orchard keeper","Afternoon light turns every apple on this side gold.","Any ripe yet?","Only the one with a bite out of it. Ask the twins.","I'll save you the first good one."],
"tkid0":["Pip","Pond explorer","I saw a fish with two tails. My brother says it's two fish.","How can we tell?","Wait for them to turn different ways. I've been waiting ages.","Still swimming together!"],
"tkid1":["Kit","Pond explorer","It's two fish. Tell Pip it's two fish.","Where did you find them?","Under the bridge. They like to sit in its shadow.","Pip still owes me a biscuit."]
}

const DUTIES:={
	"rook":["Cargo sling","Take the cargo controls","Fly the hook with WASD. Pick up the marked case and bring it to the lit berth with F.",120],
	"sena":["Signal watch","Tune the lost signal","Match both traces. Frequency first, then slide the phase until the peaks sit together.",150],
	"teahand":["Tea service","Take a shift at the counter","Match each regular to a tin. Start the infusion and lift the strainer in the gold band.",90],
	"jogger":["Cherry dash","Race Rhea down Cherry Walk","Run past the far gate and back through this one. Stay on the path. Hold Shift to sprint.",110]
}
const LETTER:=["nell","ivo","teaporter","ada"]
const STAGES:=["D0   /   Ask Nell about the red envelope","D1   /   Find Ivo at the registry","M2   /   Find Bo behind Kessari Leaf","R3   /   Deliver the envelope to Ada"]
const SENT:=[
	["The stamp shows an old pier. Ivo keeps the pier rolls up at Dock Control.","Take the sealed letter to Ivo"],
	["Ada Venn. The old address became Kessari Leaf. Ask Bo where the packing paper goes.","Follow the paper trail to Bo"],
	["Ada? She makes lanterns west of Moonwell. Tell her I saved the red paper.","Deliver the letter to Ada"]
]
const DONE:={
	"rook":"That top pear's yours. Eli up in Trade Canyon could use one.",
	"sena":"The buoy is back on our charts. It picked up a second voice in the dark.",
	"teahand":"Three empty cups. I take that as a compliment.",
	"jogger":"I've been practising that turn you did. Another lap?"
}

static func line(id:String,t:String)->Dictionary:
	return {"voice":id,"who":PEOPLE[id][0]+"   /   "+PEOPLE[id][1],"k":t}

# Short exchanges play in the world. Nobody has to stop to hear them.
const NEIGHBOURS:={
	"patron3":["juno","One more coffee? The first tray goes in at five.","You'll be asleep by six. Here, take the pot."],
	"nima":["asan","When did you last get out of that chair?","Does leaning over the console count?"],
	"grp0_0":["grp0_1","Paz? You still cut the crusts off?","You've had eighteen years to forget that."],
	"grp1_0":["grp1_1","I've got three hundred crates I can't sell.","Think you could make them watertight?"],
	"grp2_0":["grp2_1","Vik, anything in the bag today?","Only dispatches. I'll check the next boat."],
	"grp3_0":["grp3_1","Can you hold the doors for me tomorrow?","I'll leave the window seat free."],
	"teaguest1":["teaguest2","If I fall asleep, wake me at Garden Gate.","Neve, we're still in the tea shop."],
	"seat_a":["seat_b","There's another light. Above the lake.","Fifty-four. Don't tell the twins we kept counting."]
}

static func exchange(c,id:String)->Array:
	var pair:Array=NEIGHBOURS[id]
	match id:
		"nima":
			if c.wins.has("sena"):return ["The buoy's back. Take ten minutes, Asan.","All right. Ten minutes. You're on watch."]
		"patron3":
			if c.s.flags.has("juno_friend"):return ["Is that the pilot who saved the tea?","That's the one. Keep a roll warm."]
		"teaguest1":
			if c.wins.has("teahand"):return ["You got the dark one?","I could hike to Foundry and back on this."]
		"grp2_0":
			if c.pear_given:return ["It even smells like the old orchard.","Save me the seeds. I'll ask Ines for a pot."]
		"seat_a":
			if c.shared:return ["Eight red lanterns, right over the garden.","Those are Ada's. Let the twins sleep."]
	return [pair[1],pair[2]]

static func _reaction(c,id:String)->String:
	var flags:Dictionary=c.s.flags
	var w=c.s.ri.wing
	var items:Dictionary=c.s.explore.items
	var recent:String=c.club.reaction(id)
	if not recent.is_empty():return recent
	if c.pear_given:
		if id=="hand0":return "All that freight and the thing everyone remembers is one little pear."
		if id=="rook":return "Eli sent a note back with the empty crate. He kept the seeds."
		if id=="grp2_0":return "I wrapped the seeds in a damp cloth, like Dad used to do."
		if id=="grp2_1":return "I hadn't seen Eli smile like that in months."
	if c.wins.has(id):return DONE[id]
	if id.begins_with("teaguest") and c.wins.has("teahand"):
		return {"teaguest0":"The green one. You got it exactly right.","teaguest1":"Sweet red, just like my first trip on the line.","teaguest2":"Bitter enough to wake the dead. My thanks.","teaguest3":"Yun finally has a pair of steady hands."}[id]
	if id in LETTER and c.mail>LETTER.find(id):
		if c.mail==4:
			if id=="ada":return "The whole garden knows her name now." if c.shared else "I read it again before dawn. Thank you for keeping it between us."
			if id=="nell":return "Ada sent me a picture of those red lanterns. I'm keeping it." if c.shared else "One letter delivered, no forwarding address. Just how it should be."
			if id=="ivo":return "I added her mother's sketch to the pier rolls." if c.shared else "I put the pier book away. No need to copy the letter."
			return "For once, the packing paper arrived with something worth keeping."
		return "Still carrying it? "+STAGES[c.mail].split("   /   ")[1]+"."
	match id:
		"orla":
			if c.s.ops.scans>=3:return "Three clean beacons, Captain. You're welcome to teach my next class."
			if w.paint!=0:return "I saw Pipit's new colours. That'll turn a few heads on approach."
			if flags.get("perry_wings",false):return "Perry wants to fly a courier now. I wonder who put that idea in his head."
		"nima":
			if w.analysed:return "The sample from Canopy was clean. A whole tray is sprouting upstairs."
		"mech2":
			if flags.has("manifest_given"):return "Vasquez has the manifest back. My crates finally stopped blinking."
		"cass":
			if items.has("Vela"):return "Look who won in my glider. That second boost was perfect."
		"seat_c","tkid0":
			if items.has("Moonwell"):return "I saw the first flower at Moonwell! Did you really bring that seed here?"
		"patron0","grp2_0":
			if flags.has("lore_tessaly"):return "Asan told you about the two missing ships, didn't he?"
		"patron3":
			if flags.has("juno_friend"):return "Juno told me about the crate. Coffee's on her, rolls are on me."
		"teaporter":
			if flags.has("juno_friend"):return "You carried that big red crate? I'd have brought you a trolley."
		"hand0":
			if c.wins.has("rook"):return "Rook says you landed that load without a bruise. He's keeping the top pear for you."
	return ""

static func conversation(c,id:String)->Array:
	var d:Array=PEOPLE[id]
	var seen:int=c.visits.get(id,0)
	var greet:=_reaction(c,id)
	if greet=="":
		greet=d[2] if seen==0 else d[5]
	c.visits[id]=seen+1
	var names:=[]
	var branches:=[]
	if c.club.BOOK.has(id):
		var invitation:Array=c.club.BOOK[id]
		var result:Dictionary=c.club.stats[id]
		names.append("Rematch   /   "+c.club.TITLES[invitation[0]] if result.wins+result.losses>0 else invitation[2])
		branches.append([line(id,invitation[3]),{"call":func():c.pending=id}])
	if id in DUTIES:
		names.append(("Replay   /   " if c.wins.has(id) else "")+DUTIES[id][1])
		branches.append([line(id,DUTIES[id][2]),{"call":func():c.pending=id}])
	if c.wins.has("rook") and not c.pear_given:
		if id=="rook":
			names.append("Where can I find Eli?")
			branches.append([line(id,"By the dispatch bags, up at the market. I'll mark it."),{"call":func():c.pin_person("grp2_0")}])
		elif id=="grp2_0":
			names.append("Give Eli the pear from Rook.")
			branches.append([line(id,"My father grows these. I haven't held one in two winters."),line("grp2_1","I'll get my knife. Mind the seeds."),{"call":func():c.give_pear()}])
	if c.mail<4 and LETTER[c.mail]==id:
		if id=="ada":
			greet="That handwriting. Mother went out on the tide survey when I was eight. May I open it?"
			names.append("Light the garden for her.")
			branches.append([line(id,"She drew our street on the back. Let's put it in the sky."),{"call":func():c.deliver(id,true)}])
			names.append("Take your time. I'll give you some privacy.")
			branches.append([line(id,"It's a drawing of our street. I'll fold it up and take it home."),{"call":func():c.deliver(id,false)}])
		else:
			if c.mail==1:greet="A pier address? Let me see the stamp. I know that tide mark."
			if c.mail==2:greet="A letter for the old pier? That was the Venn family's house."
			names.append(SENT[c.mail][1])
			branches.append([line(id,SENT[c.mail][0]),{"call":func():c.deliver(id,false)}])
	elif id in LETTER and c.mail in [1,2,3]:
		names.append("Mark the next person on my map.")
		branches.append([{"call":func():c.mark_next()}])
	names.append(d[3])
	var reply:=[line(id,d[4])]
	# Nearby partners sometimes answer for each other.
	match id:
		"grp0_0":reply.append(line("grp0_1","For the record, I paid for lunch."))
		"grp0_1":reply.append(line("grp0_0","And then he ate both portions."))
		"teaguest1":reply.append(line("teaguest2","She fixed it. Now I can see the next one flickering."))
		"seat_b":reply.append(line("seat_a","Make that fifty-four. One just came on."))
		"grp2_0":reply.append(line("grp2_1","I'll check the next bag for you, Eli."))
	branches.append(reply)
	if id in ["nima","orla","cass","walker3","teaguest2","mech2","grp3_1"]:
		var target:Dictionary={"nima":[1,"Vitals"],"orla":[0,"Pipit"],"cass":[2,"Vela Circuit"],"walker3":[2,"Kessari Cross"],"teaguest2":[3,"Wish Garden"],"mech2":[0,"Customs"],"grp3_1":[2,"Kessari Cross"]}
		var dest:Array=target[id]
		names.append("Show me the way to "+dest[1]+".")
		branches.append([line(id,"Here. I'll mark it on your map."),{"call":func():c.guide(dest)}])
	names.append("See you around.")
	branches.append([])
	return [line(id,greet),{"choice":names,"then":branches}]
