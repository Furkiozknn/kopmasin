extends "res://gorunum/kayit.gd"
## Malzemeli kalıcı ağ: zemin.gdshader ile çizilir. malzeme() sonrasındaki şekiller o dokuyu alır.

enum { DUZ, BETON, MOLOZ, AHSAP }
const OLCEK := 1.0 / 330.0        # dokunun bir karosu bu kadar birim
var u := PackedVector2Array()
var _m := DUZ
var _cevir := false


func malzeme(m: int, cevir := false) -> void:
	_uv()
	_m = m
	_cevir = cevir


func _uv() -> void:
	var i := u.size()
	var n := v.size()
	u.resize(n)
	var bas := Vector2(_m * 16.0 + 3.0, 0.0)
	while i < n:
		var p := v[i] * OLCEK
		u[i] = (Vector2(p.y, p.x) if _cevir else p) + bas
		i += 1


## Köşe renkleri ayrı dörtgen (sol üst, sağ üst, sağ alt, sol alt).
func dort(q: Array, c: Array) -> void:
	v.append_array(PackedVector2Array([q[0], q[1], q[2], q[0], q[2], q[3]]))
	r.append_array(PackedColorArray([c[0], c[1], c[2], c[0], c[2], c[3]]))


func gecis(k: Rect2, ust: Color, alt: Color, yatay := false) -> void:
	var q := [k.position, Vector2(k.end.x, k.position.y), k.end, Vector2(k.position.x, k.end.y)]
	dort(q, [ust, alt, alt, ust] if yatay else [ust, ust, alt, alt])


## Yumuşak kenarlı dikdörtgen (gölge): içi dolu, kenarı yay kadar solar.
func golge(k: Rect2, yay: float, renk: Color) -> void:
	var h := minf(yay * 0.5, minf(k.size.x, k.size.y) * 0.45)
	var ic := k.grow(-h)
	var d := Color(renk, 0.0)
	draw_rect(ic, renk)
	var a := ic.position
	var b := ic.end
	var g := h + yay * 0.5
	dort([Vector2(a.x, a.y - g), Vector2(b.x, a.y - g), Vector2(b.x, a.y), a], [d, d, renk, renk])
	dort([Vector2(a.x, b.y), b, Vector2(b.x, b.y + g), Vector2(a.x, b.y + g)], [renk, renk, d, d])
	dort([Vector2(a.x - g, a.y), a, Vector2(a.x, b.y), Vector2(a.x - g, b.y)], [d, renk, renk, d])
	dort([Vector2(b.x, a.y), Vector2(b.x + g, a.y), Vector2(b.x + g, b.y), b], [renk, d, d, renk])
	var ko := [a, Vector2(b.x, a.y), b, Vector2(a.x, b.y)]
	for i in 4:
		for j in 4:
			var t0 := PI + i * PI / 2.0 + j * PI / 8.0
			v.append_array(PackedVector2Array([ko[i], (ko[i] as Vector2) + Vector2.from_angle(t0) * g, (ko[i] as Vector2) + Vector2.from_angle(t0 + PI / 8.0) * g]))
			r.append_array(PackedColorArray([renk, d, d]))


## Yumuşak leke.
func leke(p: Vector2, yc: float, renk: Color) -> void:
	var d := Color(renk, 0.0)
	var o := Vector2.RIGHT * yc
	for i in range(1, 19):
		var w := Vector2.from_angle(TAU * i / 18.0) * yc
		v.append_array(PackedVector2Array([p, p + o, p + w]))
		r.append_array(PackedColorArray([renk, d, d]))
		o = w


func ag() -> ArrayMesh:
	_uv()
	var m := ArrayMesh.new()
	if v.is_empty():
		return m
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_COLOR] = r
	a[Mesh.ARRAY_TEX_UV] = u
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return m
