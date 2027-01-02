extends "res://tests/vesper_city_light.gd"
## --fixed-fps 30 --resolution 1600x900 --script res://tests/vesper_fixtures.gd -- review macro_after
## Metre and sub-metre framing, live street, normal rendering path.
func _review_moves()->Dictionary:
	return {
		"wheel":[Vector3(-.68,-.109,-.047),Vector3(.034,.0,.023)],
		"flange":[Vector3(-.37,-.31,.09),Vector3(-.08,.0,.0)],
		"meters":[Vector3(.71,-.123,.051),Vector3(.046,.009,.0)],
		"lamp":[Vector3(.65,.31,.01),Vector3(0.,-.034,.0)],
		"wiring":[Vector3(1.19,-.335,-.46),Vector3(-.13,-.22,.0)],
		"drain":[Vector3(.91,-.11,-.03),Vector3(.91,.0,.0)],
		"shutter":[Vector3(1.03,-.361,-.4),Vector3(.12,-.12,.0)],
		"kitchen":[Vector3(-.83,.05,.34),Vector3(-.51,.0,.0)],
		"junction":[Vector3(1.6,.12,.32),Vector3(1.28,-.317,1.5)]}

func _review_views()->Array:
	return [
		["kitchen",0,Vector3(25.875,1.9585,11.901),Vector3(25.535,1.6685,13.378),42.],
		["shoe",0,Vector3(19.25,.58,98.72),Vector3(18.05,.295,100.1),51.],
		["clamp",0,Vector3(13.75,1.54,91.96),Vector3(14.217,1.32,91.31),42.],
		["roller",0,Vector3(25.62,.76,93.24),Vector3(23.67,.60,91.15),46.],
		["stall",4,Vector3(11.901,1.9585,65.875),Vector3(13.378,1.6685,66.215),42.],
		["wheel",0,Vector3(19.19,1.61,99.56),Vector3(18.71,1.48,100.37),38.],
		["profile",0,Vector3(19.67,1.29,99.83),Vector3(18.69,1.47,100.46),41.],
		["meters",0,Vector3(17.45,2.64,99.56),Vector3(17.962,2.44,100.52),33.],
		["lamp",0,Vector3(16.73,2.93,99.39),Vector3(17.55,3.125,100.55),34.],
		["flange",0,Vector3(17.38,2.1,99.76),Vector3(16.86,1.87,100.57),38.],
		["wiring",0,Vector3(13.9,1.73,92.75),Vector3(14.65,1.62,91.14),53.],
		["return",0,Vector3(15.77,1.7,93.18),Vector3(14.61,1.59,91.12),52.],
		["drain",0,Vector3(17.39,.58,99.07),Vector3(18.53,.119,99.57),43.],
		["pressure",0,Vector3(19.94,1.64,98.49),Vector3(16.87,1.96,100.43),56.],
		["shutter",5,Vector3(27.03,.84,92.9),Vector3(27.87,.75,91.11),42.],
		["foot",5,Vector3(26.49,.59,93.1),Vector3(24.77,.13,92.45),46.],
		["grip",5,Vector3(25.72,1.67,92.38),Vector3(26.23,1.484,91.64),41.],
		["junction",5,Vector3(21.96,1.64,93.12),Vector3(27.94,2.37,91.46),56.],
		["service",5,Vector3(8.5,1.59,94.),Vector3(26.,3.,89.),55.]]
