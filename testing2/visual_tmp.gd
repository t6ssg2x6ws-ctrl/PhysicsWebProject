extends Node

const OUT_DIR := "C:/Users/Yoon Phyu Phyu Aung/Desktop/testing2/preview"

func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(OUT_DIR)
	get_window().size = Vector2i(1280, 720)
	var nc = load("res://scenes/ui/hogwarts_namecard.tscn").instantiate()
	add_child(nc)
	for i in range(24):
		await get_tree().process_frame

	var report := ""
	report += "issued=%s expiry=%s\n" % [nc.lbl_issued.text, nc.lbl_expiry.text]
	var card_rect: Rect2 = nc.card_panel.get_global_rect()
	var issued_rect: Rect2 = nc.lbl_issued.get_global_rect()
	var expiry_rect: Rect2 = nc.lbl_expiry.get_global_rect()
	report += "card_rect=%s\nissued_rect=%s\nexpiry_rect=%s\n" % [card_rect, issued_rect, expiry_rect]
	report += "issued_inside=%s expiry_inside=%s\n" % [
		card_rect.encloses(issued_rect),
		card_rect.encloses(expiry_rect)
	]

	nc._select_house("Gryffindor")
	for _j in 8:
		await get_tree().process_frame

	var img := get_viewport().get_texture().get_image()
	var err := img.save_png("%s/namecard.png" % OUT_DIR)
	report += "screenshot_err=%d size=%s\n" % [err, img.get_size()]

	var f := FileAccess.open("%s/report.txt" % OUT_DIR, FileAccess.WRITE)
	if f:
		f.store_string(report)
		f.close()
	get_tree().quit()
