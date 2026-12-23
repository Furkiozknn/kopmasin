extends RefCounted
## Cisim dokusundaki yerler (doku/parca.png, dokuyla birlikte üretildi). Dokuda 3 piksel = 1 birim.

const DOKU := preload("res://doku/parca.png")
const YONLER := preload("res://doku/parca_n.png")
const YER := {
	"g_kare": Rect2(4, 4, 180, 180),
	"g_daire": Rect2(188, 4, 180, 180),
	"lamba": Rect2(372, 4, 174, 174),
	"direk": Rect2(550, 4, 156, 156),
	"kasa": Rect2(4, 188, 150, 150),
	"kacak": Rect2(158, 188, 150, 150),
	"kova": Rect2(312, 188, 150, 150),
	"makas": Rect2(466, 188, 150, 150),
	"isima": Rect2(620, 188, 144, 144),
	"duman": Rect2(4, 342, 144, 144),
	"g_araba": Rect2(152, 342, 192, 138),
	"gobek": Rect2(348, 342, 126, 126),
	"araba0": Rect2(478, 342, 168, 108),
	"araba1": Rect2(4, 490, 168, 108),
	"isin": Rect2(176, 490, 102, 102),
	"kit": Rect2(282, 490, 120, 102),
	"koni": Rect2(406, 490, 102, 102),
	"civata": Rect2(512, 490, 96, 96),
	"kol0": Rect2(612, 490, 72, 48),
	"kol1": Rect2(688, 490, 72, 48),
	"teker": Rect2(4, 602, 54, 42),
	"bicak": Rect2(62, 602, 72, 24),
}
