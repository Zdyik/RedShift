extends RefCounted
## The western side channel is shallower than the main gorge, separated
## from it by a gravel bar. Metres across/down the shelf, scale, rock scan.
const CENTRE := Vector2(-11529.,76.)
const ACROSS := Vector2(.96,-.28)
const DOWN := Vector2(.28,.96)
const HALF := Vector2(10.,24.)
const STEP := .125
const ROCKS := [
	Vector4(-2.57,-14.41,1.24,4),Vector4(.79,-13.66,.88,2),Vector4(2.48,-12.82,1.45,1),
	Vector4(-3.65,-10.45,1.42,0),Vector4(-1.67,-9.94,.73,5),Vector4(3.93,-9.55,1.06,3),
	Vector4(-2.18,-7.21,.97,1),Vector4(-.67,-6.16,.77,4),Vector4(.09,-5.52,.68,2),
	Vector4(3.47,-5.12,1.56,2),Vector4(-4.05,-3.77,1.54,5),Vector4(2.43,-3.11,.84,0),
	Vector4(-3.08,-2.94,.72,2),Vector4(.51,-.43,1.29,3),Vector4(1.57,-.06,.84,1),
	Vector4(-3.88,1.57,1.32,1),Vector4(3.9,2.38,1.58,4),Vector4(-.92,3.74,.99,0),
	Vector4(-2.61,4.62,1.19,2),Vector4(3.78,5.86,1.12,5),Vector4(.73,7.54,.88,4),
	Vector4(2.,8.42,1.23,2),Vector4(-3.05,9.57,1.46,0),Vector4(-1.53,10.42,.79,3),
	Vector4(3.71,13.26,1.49,3),Vector4(-.11,13.91,1.26,2),Vector4(-2.7,16.5,.89,5),
	Vector4(5.23,-7.94,.79,1),Vector4(5.46,-6.38,.56,4),Vector4(6.02,-.33,.73,2),
	Vector4(5.31,1.84,.62,0),Vector4(4.63,4.22,.82,1),Vector4(5.85,4.85,.54,5)]

static func local(p: Vector2) -> Vector2:
	var q := p-CENTRE
	return Vector2(q.dot(ACROSS),q.dot(DOWN))

static func site(q: Vector2) -> Vector2:
	return CENTRE+ACROSS*q.x+DOWN*q.y

static func weight(q: Vector2) -> float:
	return (1.-smoothstep(4.3,9.6,absf(q.x)))*(1.-smoothstep(15.,23.5,absf(q.y)))

static func floor_at(p: Vector2, original: float) -> float:
	var q := local(p)
	var shelf := (1.-smoothstep(7.,17.,absf(q.x)))*(1.-smoothstep(18.,31.,absf(q.y)))
	if shelf<=0.: return original
	var bar := q.x-.93*sin(q.y*.29)
	var stone := .129*sin(.554*q.y+.32*q.x)+.097*cos(.58*q.x-.41*q.y)
	var bed := -.61-.011*q.y+stone+(.59+.13*sin(1.88*q.x+.6*q.y))*smoothstep(2.8,6.11,bar)
	return lerpf(original,maxf(original,bed),shelf)

# Match the terrain triangle diagonal, including when a rock spans a cell.
static func floor_sample(atlas: RefCounted,p: Vector2) -> float:
	var a := (p*.25).floor()*4.
	var f := (p-a)*.25
	var step := 4.
	if f.x+f.y>1.:
		a += Vector2.ONE*4.
		f = Vector2.ONE-f
		step = -4.
	var h: float = atlas.sample(a).x
	return h+f.x*(atlas.sample(a+Vector2(step,0.)).x-h)+f.y*(atlas.sample(a+Vector2(0.,step)).x-h)

static func pose(rock: Vector4, grade: float) -> Transform3D:
	var p := site(Vector2(rock.x,rock.y))
	var basis := Basis(Vector3.UP,rock.y*2.72+rock.x).scaled(Vector3.ONE*rock.z)
	return Transform3D(basis,Vector3(p.x,grade-.24-.058*rock.z,p.y))

static func sample(field: Image,q: Vector2) -> Color:
	var texel := (q+HALF)/STEP-Vector2.ONE*.5
	var c := Vector2i(texel.floor()).clamp(Vector2i.ZERO,field.get_size()-Vector2i(2,2))
	var f := (texel-Vector2(c)).clamp(Vector2.ZERO,Vector2.ONE)
	return field.get_pixel(c.x,c.y).lerp(field.get_pixel(c.x+1,c.y),f.x).lerp(
		field.get_pixel(c.x,c.y+1).lerp(field.get_pixel(c.x+1,c.y+1),f.x),f.y)
