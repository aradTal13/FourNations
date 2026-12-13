class_name LeaderboardTable
extends PanelContainer
## The Waves Top 5 as a table: rank, name, wave, element, date. Follows Leaderboard and
## redraws when it changes. The row with highlight_id is marked as the new entry.

const COLUMN_WIDTHS: Array[float] = [56.0, 130.0, 80.0, 90.0, 120.0]  # name fits 7 characters
const HEADERS: Array[String] = ["", "Name", "Wave", "Element", "Date"]
const FONT_SIZE: int = 20
const MARKER := "> "
const DIM := Color(1, 1, 1, 0.55)

## Entry id to highlight (&"" = none).
var highlight_id: String = ""

var _grid: GridContainer
var _status: Label


static func create(p_highlight_id: String = "") -> LeaderboardTable:
	var t := LeaderboardTable.new()
	t.highlight_id = p_highlight_id
	return t


func _ready() -> void:
	add_theme_stylebox_override("panel", MenuStyle.box(MenuStyle.PANEL, MenuStyle.BASE.lightened(0.2), 14.0))
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 8)
	add_child(column)
	var title := MenuStyle.label(OnlineData.TITLE, 24, MenuStyle.ACCENT)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(title)
	_grid = GridContainer.new()
	_grid.columns = HEADERS.size()
	_grid.add_theme_constant_override("h_separation", 10)
	_grid.add_theme_constant_override("v_separation", 4)
	column.add_child(_grid)
	_status = MenuStyle.label("", 15, DIM)
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(_status)
	Leaderboard.changed.connect(_redraw)
	_redraw()


func _redraw() -> void:
	for child in _grid.get_children():
		child.queue_free()
	for i in HEADERS.size():
		_cell(HEADERS[i], i, DIM, 15)
	for rank in OnlineData.TOP_COUNT:
		if rank < Leaderboard.board.size():
			_row(rank, Leaderboard.board[rank])
		else:
			_cell("%d." % (rank + 1), 0, DIM)
			for i in range(1, HEADERS.size()):
				_cell(OnlineData.EMPTY_ROW, i, DIM)
	_status.text = _status_text()
	_status.visible = _status.text != ""


func _row(rank: int, entry: Dictionary) -> void:
	var is_new: bool = highlight_id != "" and entry.get("id", "") == highlight_id
	var color := MenuStyle.ACCENT.lightened(0.25) if is_new else Color.WHITE
	_cell((MARKER if is_new else "") + "%d." % (rank + 1), 0, color)
	_cell(String(entry.name) + ("*" if entry.get("pending", false) else ""), 1, color)
	_cell(str(entry.wave), 2, color)
	var element := StringName(entry.get("element", ""))
	var info: Dictionary = MoveData.ELEMENTS.get(element, {})
	var element_color: Color = (info.get("color", Color.WHITE) as Color).lightened(0.25)
	_cell(info.get("name", String(element).capitalize()), 3, element_color)
	_cell(Leaderboard.date_of(entry), 4, color)


func _cell(text: String, column: int, color: Color, size: int = FONT_SIZE) -> void:
	var l := MenuStyle.label(text, size, color)
	l.custom_minimum_size.x = COLUMN_WIDTHS[column]
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT if column == 0 else HORIZONTAL_ALIGNMENT_LEFT
	_grid.add_child(l)


func _status_text() -> String:
	if Leaderboard.loading:
		return OnlineData.LOADING
	var lines: Array[String] = []
	if not Leaderboard.online:
		lines.append(OnlineData.OFFLINE)
	if not Leaderboard.pending.is_empty():
		lines.append(OnlineData.PENDING)
	return "\n".join(lines)
