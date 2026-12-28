extends RefCounted
## Presentation only. Quantities, perks, prices and load rules belong to the hold.
const C = preload("res://scripts/cargo_list.gd")

static func pair(id: int, bag) -> int:
	if C.ARMOR.has(id):
		for candidate in C.ARMOR:
			if candidate != id and bag.stock.has(candidate) and C.ARMOR[candidate][0] == C.ARMOR[id][0]:
				return candidate
	elif C.ARMS.has(id):
		var equipped: int = bag.combat.weapon
		if equipped != id and equipped >= 0 and C.melee(equipped) == C.melee(id): return equipped
		for candidate in C.KEYS[C.slot(id)-1]+C.RACK:
			if candidate != id and bag.stock.has(candidate) and C.melee(candidate) == C.melee(id):
				return candidate
	return -1

static func category(id: int) -> String:
	if C.ARMS.has(id): return C.ARMS[id][0]+("  /  MELEE" if C.melee(id) else "  /  FIREARM")
	if C.ARMOR.has(id): return C.ARMOR[id][0].to_upper()+"  /  ARMOR"
	return ["","SUIT MODULE","PROVISION","COMPONENT","ARCHIVE","PERSONAL EFFECT"][C.group(id)]

static func description(id: int, bag) -> String:
	if id == C.REVOLVER:
		return "Six heavy rounds. Each shot kicks the barrel high and knocks the target back."
	var text: String = C.STOCK[id][4]
	if id == C.SCAN and bag.enabled.has(C.ARRAY): text = text.replace("9 m","14 m")
	return text

static func number(n: float) -> String:
	return str(roundi(n)) if is_equal_approx(n,roundf(n)) else String.num(n,3)

static func mass(grams: int) -> String:
	return "%.2f kg"%(grams*.001) if grams >= 1000 else "%d g"%grams

static func action(id: int, bag) -> String:
	if C.is_arm(id):
		if not bag.stock.has(id): return "Buy"
		return "Remove" if bag.enabled.has(id) else "Equip"
	match C.group(id):
		1: return "Disable" if bag.enabled.has(id) else "Enable"
		2:
			if id in [C.TEA,C.BOTTLE,C.TONIC,C.SOUP] or id in range(C.COFFEE,C.SOUP): return "Drink"
			return "Consume"
		4: return "Read"
	return "Stow" if bag.hand == id else "Hold"

static func uses(id: int) -> Array:
	var plans := []
	for product in C.FORMULAE:
		if C.FORMULAE[product].has(id): plans.append(C.title(product))
	return plans

# The second field is numerical for comparable attributes. A shotgun's
# damage is expressed per pellet, with the whole volley used for comparison.
static func stats(id: int, bag) -> Array:
	var carried := ["Carried",bag.stock.get(id,0),""]
	if C.ARMS.has(id):
		var s: Array = C.ARMS[id]
		if C.melee(id): return [["Damage",s[1],""],["Interval",s[3],"s"],["Reach",s[7],"m"]]
		var damage := ["Damage",s[1]*8,"","%d × 8"%s[1]] if id == C.SHOTGUN else ["Damage",s[1],""]
		return [damage,["Capacity",s[2],""],["Range",int(s[7]),"m"]]
	if C.ARMOR.has(id):
		var a: Array = C.ARMOR[id]
		return [["Defense",a[1],"%"],["Shield",a[2],""]]
	match C.group(id):
		1:
			var state := ["Module","Online" if bag.enabled.has(id) else "Standby",""]
			if id in [C.SCAN,C.ARRAY]:
				return [["Scan",14 if bag.enabled.has(C.ARRAY) else 9,"m"],["Pickup",2.75,"m"],state]
			if id == C.HARNESS: return [["Limit",bag.limit()/1000,"kg"],state]
			return [state,carried]
		2: return [["Health","+"+number(bag.healing(id)),""],["Sprint",C.duration(id),"s"],carried]
		3:
			var plans := uses(id)
			if plans: return [carried,["Used in"," · ".join(plans),""]]
	return [carried,["Stack mass",mass(C.weight(id)*int(bag.stock.get(id,0))),""]]
