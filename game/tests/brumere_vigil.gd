extends "res://tests/brumere_minster.gd"
## Reuse last survey's exact cameras. Additional close views are unpaired.
func collection()->String:
	return "vigil"

func towers(city_name:String)->void:
	await photo(city_name+"_roof",Vector3(33,52,95),Vector3(0,55,147),56.)

func details()->void:
	await towers("belford")
	await photo("entry",Vector3(-2.,1.67,120.),Vector3(0,6.3,139.86),54.)
	await photo("forecourt",Vector3(-9.24,1.7,124.3),Vector3(-3.2,3.45,129.46),60.)
	await photo("pier",Vector3(3.06,1.69,125.97),Vector3(5.7,2.34,129.),54.)
	await photo("inward",Vector3(.51,1.73,126.5),Vector3(0.,4.03,140.2),51.)
	await photo("sweep",Vector3(.46,1.65,132.41),Vector3(4.01,1.64,130.84),53.)
	await photo("latch",Vector3(1.44,1.49,132.48),Vector3(2.67,1.38,132.62),43.)
	await photo("pillar",Vector3(8.7,2.49,133.11),Vector3(3.35,5.34,139.2),55.)
	await photo("watch",Vector3(3.48,3.51,136.),Vector3(5.2,4.84,139.12),54.)
	await photo("vigil",Vector3(-7.1,5.08,136.),Vector3(-5.1,5.38,139.1),49.)
	await photo("portal",Vector3(-10.4,2.89,132.48),Vector3(-2.63,6.14,140.12),55.)
	await photo("lintel",Vector3(-1.97,3.5,137.16),Vector3(1.12,4.02,140.8),48.)
	await photo("gables",Vector3(44.,29.5,107.7),Vector3(54,32.1,48),38.)
	await photo("pots",Vector3(-45,39,135),Vector3(-68,35,187),35.)
	await photo("crests",Vector3(38,38,162),Vector3(63,28,98),35.)
	await photo("range",Vector3(35,58,175),Vector3(105,27,96),43.)
	await photo("cross",Vector3(7,2.2,110.61),Vector3(-1,9,143),50.)
	await photo("north",Vector3(12,1.71,124.03),Vector3(6.28,2.52,129.),47.)
	await photo("chimneys",Vector3(-58.8,42.85,165.1),Vector3(-54.1,40.2,172.9),43.)
	await photo("moulding",Vector3(-4.67,3.64,133.6),Vector3(-5.24,5.33,139.66),48.)
	await photo("shrine",Vector3(8.56,3.8,134.42),Vector3(4.31,5.72,139.92),52.)
	await photo("step",Vector3(-.53,1.8,131.82),Vector3(1.,7.33,141.),62.)
	await photo("alley",Vector3(-2.58,1.52,126.92),Vector3(-5.91,1.88,129.83),50.)
	await photo("leads",Vector3(-64.6,40.1,154.3),Vector3(-57,39.5,178.5),43.)
	await photo("comb",Vector3(-69,37.2,159.2),Vector3(-64.2,35.3,175.2),37.)
