extends RefCounted
## Layer IDs shared by the offline horizon integrator and terrain streamer.
## XZ half extent in local metres, plane height, influence radius.
const SIZE := 160
const COLS := 8
const ROWS := 4
const SLICES := 28
const FIRST := {"stone":0,"chips":6,"snag":9,"log":12,"roots":13,"trunk":15}

static func shape(id: int) -> Vector4:
	if id<6 or id>=16:
		var plane := .185 if id<6 else (.11 if id<22 else .29)
		return Vector4(1.59,1.59,plane,.64)
	if id<9: return Vector4(.57,.57,.007,.135)
	if id<11: return Vector4(1.12,1.12,.01,.29)
	if id==11: return Vector4(1.02,.36,.012,.21)
	if id==12: return Vector4(1.91,.49,.012,.28)
	if id<15: return Vector4(1.17,.87,.008,.21)
	return Vector4(.99,.99,.19,.61)

static func layer(kind: String, style: int, depth: float) -> int:
	if kind=="stone":
		if depth<.148: return 16+style
		if depth>.237: return 22+style
	return FIRST[kind]+style
