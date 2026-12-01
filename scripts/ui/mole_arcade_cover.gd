class_name MoleArcadeCover
extends "res://scripts/ui/mole_arcade_board.gd"

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)

func _draw() -> void:
	draw_style_box(ArcadeUI.style(Color("163b36"),16),Rect2(Vector2.ZERO,size))
	var s := minf(size.x/210,size.y/145)
	for i in range(3):
		var p := Vector2(size.x*(0.22+i*0.28),size.y*(0.66 if i == 1 else 0.78))
		ellipse(p+Vector2(0,4),Vector2(39,17)*s,Color("8d704b"))
		ellipse(p,Vector2(35,13)*s,Color("091f1e"))
		character(p,0.8*s,[0,1,3][i],1,1)
	for i in range(6):
		var p := Vector2(size.x*(0.1+i*0.16),size.y*0.91)
		draw_line(p,p+Vector2(3,-8)*s,Color("65815a"),2,true)
