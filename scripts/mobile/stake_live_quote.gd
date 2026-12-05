extends Node

## Giữ phần xem trước Stake INK (Boost Score, hệ số kỳ hạn, ngày hoàn, trạng thái
## nút xác nhận) khớp tức thì với nội dung hai ô nhập.
## LineEdit không phát "text_changed" khi text được gán bằng code (chip mẫu,
## bàn phím hệ thống), nên ngoài signal ta còn so text mỗi khung hình.

var amount_input: LineEdit
var days_input: LineEdit
var on_change: Callable
var _last_amount := ""
var _last_days := ""


func setup(amount: LineEdit, days: LineEdit, callback: Callable) -> void:
	amount_input = amount
	days_input = days
	on_change = callback
	amount.text_changed.connect(func(_text: String) -> void: _refresh())
	days.text_changed.connect(func(_text: String) -> void: _refresh())
	amount.text_submitted.connect(func(_text: String) -> void: _refresh())
	days.text_submitted.connect(func(_text: String) -> void: _refresh())
	amount.focus_exited.connect(_refresh)
	days.focus_exited.connect(_refresh)
	_refresh()


func _process(_delta: float) -> void:
	if not is_instance_valid(amount_input) or not is_instance_valid(days_input):
		queue_free()
		return
	if amount_input.text != _last_amount or days_input.text != _last_days:
		_refresh()


func _refresh() -> void:
	if not is_instance_valid(amount_input) or not is_instance_valid(days_input):
		return
	_last_amount = amount_input.text
	_last_days = days_input.text
	if on_change.is_valid():
		on_change.call(_last_amount)
