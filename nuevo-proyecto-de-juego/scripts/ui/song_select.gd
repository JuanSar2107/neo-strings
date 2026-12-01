extends Control
## Selección de canción: carrusel de canciones, ficha con datos, selector
## de dificultad, récord personal y vista previa de audio.
##
## Controles: ▲▼ canción · ◄► dificultad · ENTER jugar · R grabar chart · ESC volver

const ITEM_HEIGHT := 30.0
const LIST_CENTER_Y := 126.0
const PREVIEW_DELAY := 0.35
const PREVIEW_LENGTH := 15.0
const PREVIEW_VOLUME := -6.0

@onready var background = $Background
@onready var list_root: Control = %List
@onready var title_label: Label = %SongTitle
@onready var artist_label: Label = %SongArtist
@onready var genre_label: Label = %Genre
@onready var bpm_label: Label = %Bpm
@onready var length_label: Label = %Length
@onready var notes_label: Label = %NotesCount
@onready var diff_label: Label = %Difficulty
@onready var level_bar: SegmentBar = %LevelBar
@onready var record_label: Label = %Record
@onready var record_rank: Label = %RecordRank
@onready var empty_label: Label = %EmptyLabel
@onready var count_label: Label = %CountLabel

var _index := 0
var _diff_index := 1
var _items: Array[Control] = []
var _preview: AudioStreamPlayer
var _preview_song: SongData
var _preview_timer := 0.0
var _preview_tween: Tween
var _list_tween: Tween
var _note_counts := {}


func _ready() -> void:
	GameManager.stop_menu_music(0.4)
	_preview = AudioStreamPlayer.new()
	_preview.bus = SettingsManager.MUSIC_BUS
	add_child(_preview)
	background.beat_source = _preview_beat
	SongManager.reload()
	_build_list()
	if SongManager.songs.is_empty():
		empty_label.visible = true
		return
	empty_label.visible = false
	_index = clampi(GameManager.song_select_index, 0, SongManager.songs.size() - 1)
	var song := SongManager.songs[_index]
	var diffs := song.sorted_difficulties()
	_diff_index = maxi(diffs.find(GameManager.current_difficulty), 0)
	_select(_index, true)


func _build_list() -> void:
	for s in SongManager.songs:
		var item := PanelContainer.new()
		item.custom_minimum_size = Vector2(268, ITEM_HEIGHT - 4)
		var vb := VBoxContainer.new()
		vb.add_theme_constant_override("separation", 0)
		item.add_child(vb)
		var t := Label.new()
		t.text = s.title.to_upper()
		t.clip_text = true
		vb.add_child(t)
		var a := Label.new()
		a.text = s.artist.to_upper()
		a.add_theme_color_override("font_color", Color(0.6, 0.5, 0.85))
		a.clip_text = true
		vb.add_child(a)
		item.mouse_filter = Control.MOUSE_FILTER_STOP
		item.gui_input.connect(_on_item_input.bind(_items.size()))
		list_root.add_child(item)
		_items.append(item)
	count_label.text = "%d CANCIONES" % SongManager.songs.size()


func _on_item_input(event: InputEvent, i: int) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if i == _index:
			_start(false)
		else:
			Sfx.play("move")
			_select(i)


func _select(i: int, instant := false) -> void:
	_index = posmod(i, SongManager.songs.size())
	GameManager.song_select_index = _index
	# Carrusel: la canción elegida queda centrada.
	for k in _items.size():
		var item := _items[k]
		var d := k - _index
		var target := Vector2(16.0 + absf(d) * 6.0 + (0.0 if d != 0 else -6.0), LIST_CENTER_Y + d * ITEM_HEIGHT - ITEM_HEIGHT / 2.0)
		item.modulate = Color(1, 1, 1, clampf(1.0 - absf(d) * 0.22, 0.15, 1.0))
		item.self_modulate = Color(1.4, 1.2, 0.6) if d == 0 else Color.WHITE
		if instant:
			item.position = target
		else:
			var tw := create_tween()
			tw.tween_property(item, "position", target, 0.12).set_ease(Tween.EASE_OUT)
	var song := SongManager.songs[_index]
	var diffs := song.sorted_difficulties()
	_diff_index = clampi(_diff_index, 0, diffs.size() - 1)
	title_label.text = song.title.to_upper()
	artist_label.text = song.artist.to_upper()
	genre_label.text = song.genre.to_upper() if song.genre != "" else "-"
	bpm_label.text = "%d" % roundi(song.bpm)
	length_label.text = SongData.format_time(song.duration)
	_update_difficulty()
	_preview_timer = PREVIEW_DELAY
	_fade_out_preview()


func _update_difficulty() -> void:
	var song := SongManager.songs[_index]
	var diffs := song.sorted_difficulties()
	var diff := diffs[_diff_index]
	var level := song.difficulty_level(diff)
	diff_label.text = "◄ %s ►" % SongData.difficulty_display(diff)
	level_bar.value = clampf(level / 10.0, 0.0, 1.0)
	notes_label.text = str(_count_notes(song, diff))
	var rec := SaveManager.get_record(song.id, diff)
	if rec.is_empty():
		record_label.text = "SIN RÉCORD"
		record_rank.text = ""
	else:
		record_label.text = "%07d  %.1f%%%s" % [int(rec["score"]), float(rec["accuracy"]), "  FC" if rec.get("full_combo", false) else ""]
		record_rank.text = str(rec.get("rank", ""))
		record_rank.add_theme_color_override("font_color", Judgement.rank_color(record_rank.text))


func _count_notes(song: SongData, diff: String) -> int:
	var key := song.id + "|" + diff
	if not _note_counts.has(key):
		var chart := SongManager.load_chart(song, diff)
		_note_counts[key] = chart.notes.size() if chart else 0
	return _note_counts[key]


func _process(delta: float) -> void:
	if _preview_timer > 0.0:
		_preview_timer -= delta
		if _preview_timer <= 0.0:
			_start_preview()
	elif _preview.playing and _preview_song:
		if _preview.get_playback_position() > _preview_song.preview_start + PREVIEW_LENGTH:
			_fade_out_preview()
			_preview_timer = 0.6


func _start_preview() -> void:
	if SongManager.songs.is_empty():
		return
	var song := SongManager.songs[_index]
	var stream := SongManager.load_audio(song)
	if stream == null:
		return
	_preview_song = song
	_preview.stream = stream
	_preview.volume_db = -30.0
	_preview.play(song.preview_start)
	if _preview_tween:
		_preview_tween.kill()
	_preview_tween = create_tween()
	_preview_tween.tween_property(_preview, "volume_db", PREVIEW_VOLUME, 0.6)


func _fade_out_preview() -> void:
	if not _preview.playing:
		return
	if _preview_tween:
		_preview_tween.kill()
	_preview_tween = create_tween()
	_preview_tween.tween_property(_preview, "volume_db", -40.0, 0.2)
	_preview_tween.tween_callback(_preview.stop)


func _preview_beat() -> float:
	if _preview.playing and _preview_song:
		return (_preview.get_playback_position() - _preview_song.offset) / (60.0 / _preview_song.bpm)
	return Time.get_ticks_msec() / 600.0


func _unhandled_input(event: InputEvent) -> void:
	if GameManager.is_transitioning():
		return
	if event.is_action_pressed("ui_cancel") or event.is_action_pressed("pause"):
		Sfx.play("back")
		_preview.stop()
		GameManager.change_scene(GameManager.SCENE_MAIN_MENU)
		return
	if SongManager.songs.is_empty():
		return
	if InputManager.nav_pressed(event, &"ui_up", true):
		Sfx.play("move")
		_select(_index - 1)
	elif InputManager.nav_pressed(event, &"ui_down", true):
		Sfx.play("move")
		_select(_index + 1)
	elif InputManager.nav_pressed(event, &"ui_left"):
		_change_diff(-1)
	elif InputManager.nav_pressed(event, &"ui_right"):
		_change_diff(1)
	elif event.is_action_pressed("ui_accept"):
		_start(false)
	elif InputManager.nav_pressed(event, InputManager.ACTION_RECORD):
		_start(true)  # R / SELECT por defecto; configurable en Controles
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			_select(_index - 1)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_select(_index + 1)


func _change_diff(dir: int) -> void:
	var diffs := SongManager.songs[_index].sorted_difficulties()
	var n := clampi(_diff_index + dir, 0, diffs.size() - 1)
	if n != _diff_index:
		_diff_index = n
		Sfx.play("move", 1.2)
		_update_difficulty()


func _start(record: bool) -> void:
	var song := SongManager.songs[_index]
	var diff := song.sorted_difficulties()[_diff_index]
	_fade_out_preview()
	Sfx.play("start")
	GameManager.start_song(song, diff, record)
