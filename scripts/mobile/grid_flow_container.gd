class_name GridFlowContainer
extends Container

## Lưới card tự co giãn cho chế độ desktop full-width: số cột tính từ bề rộng
## thực, mỗi ô rộng tối thiểu cell_min_width; con có custom_minimum_size.x == 0
## được coi là hàng đầy đủ chiều rộng (header, ghi chú) và chiếm trọn một hàng.
## Trên khung 390 (điện thoại/Sandbox) tự về một cột nên không đổi layout cũ.

var cell_min_width := 300.0


func _notification(what: int) -> void:
	if what == NOTIFICATION_SORT_CHILDREN:
		_relayout()


func _has_valid_layout() -> bool:
	# Giữ chiều cao đã tính giữa các lần resize để ScrollContainer không
	# nhảy cỡ trong khung hình khi lưới đổi số cột.
	return true


func _relayout() -> void:
	var sep_h := get_theme_constant("h_separation", "Container")
	var sep_v := get_theme_constant("v_separation", "Container")
	var avail := maxf(size.x - 2.0, 1.0)
	var cols := maxi(1, int(floor((avail + sep_h) / (cell_min_width + sep_h))))
	# Không bao giờ ít cột hơn số vừa ô: nếu ô bị bó nhỏ hơn chiều rộng tối
	# thiểu của card thì nội dung sẽ tràn khỏi cửa sổ thay vì co lại.
	var content_min := 0.0
	for child in get_children():
		if child is Control and child.visible and (child as Control).custom_minimum_size.x > 0.0:
			content_min = maxf(content_min, (child as Control).custom_minimum_size.x)
	if content_min > 0.0:
		cols = mini(cols, maxi(1, int(floor((avail + sep_h) / (content_min + sep_h)))))
	var col_w := floorf((avail - float(cols - 1) * sep_h) / float(cols))
	var x := 0.0
	var y := 0.0
	var row_h := 0.0
	for child in get_children():
		if not (child is Control) or not child.visible:
			continue
		var c := child as Control
		var full_width := c.custom_minimum_size.x <= 0.0 and cols > 1
		if full_width:
			if row_h > 0.0:
				y += row_h + sep_v
				row_h = 0.0
			x = 0.0
			var w := floorf(avail)
			fit_child_in_rect(c, Rect2(Vector2(x, y), Vector2(w, c.get_combined_minimum_size().y)))
			row_h = maxf(row_h, c.get_combined_minimum_size().y)
			x = w + sep_h
			continue
		var cell_w := col_w if cols > 1 else maxf(avail, c.custom_minimum_size.x)
		if x > 0.0 and x + cell_w > avail + 1.0:
			y += row_h + sep_v
			row_h = 0.0
			x = 0.0
		var h := c.get_combined_minimum_size().y
		if cols == 1:
			# Một cột: card co giãn theo chiều rộng như VBox cũ, không giữ min 390.
			c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		fit_child_in_rect(c, Rect2(Vector2(x, y), Vector2(cell_w, maxf(h, 1.0))))
		row_h = maxf(row_h, h)
		x += cell_w + sep_h
	if row_h > 0.0:
		y += row_h
	var total := Vector2(avail, maxf(y, 0.0))
	if total != custom_minimum_size:
		custom_minimum_size = total
