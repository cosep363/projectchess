extends Control

var piece_textures: Dictionary = {}
const Appearance = preload("res://scripts/board_appearance.gd")
const MaterialInfo = preload("res://scripts/material_info.gd")
const Premove = preload("res://scripts/premove.gd")
const Analysis = preload("res://scripts/analysis_service.gd")
const EvalBar = preload("res://scripts/evaluation_bar.gd")
const AppearanceSettings = preload("res://scripts/appearance_settings.gd")
const Archive = preload("res://scripts/game_archive.gd")
const Handshake = preload("res://scripts/handshake.gd")
var analysis
var analysis_result: Dictionary = {}
var analysis_version := -1
var pending_analysis_move: Dictionary = {}
var want_bot_version := -1
var want_hint_version := -1
var queued_premove: Dictionary = {}
var premove_queue: Array = [] # moves after queued_premove, in order
var premove_selected := Vector2i(-1,-1)
var premove_targets: Array[Vector2i] = []
var premove_gesture := false
var eval_bar
var top_captures: HBoxContainer
var bottom_captures: HBoxContainer
var tile_textures: Array[Texture2D] = []
var applied_theme := -1
var applied_style := -1
var visual_signature := ""
var appearance_dirty := false
var handshake


const LIGHT := Color("#ead3ae")
const DARK := Color("#b48764")
const SELECTED := Color("#f6e05e")
const TARGET := Color("#a6bb69")
const FILES := "abcdefgh"
const PROMOTIONS := ["q", "r", "b", "n"]

var board: Array = []
var turn := "w"
var selected := Vector2i(-1, -1)
var legal_targets: Array[Vector2i] = []
var history: Array = []
var position_counts: Dictionary = {}
var status_label: Label
var board_grid: GridContainer
var history_table
var mode_button: OptionButton
const Rating = preload("res://scripts/move_rating.gd")
const Animator = preload("res://scripts/board_animator.gd")
var animator := Animator.new()
var drop_center := Vector2.INF
var drop_rotation := 0.0
var touch_index := -1
var last_badge_key := ""
var badge_button: Button
const Coach = preload("res://scripts/coach.gd")
var game_mode := "ai"
var teacher_index := 0
const ChessClock = preload("res://scripts/chess_clock.gd")
var clock := ChessClock.new()
var top_clock: Label
const CoachPortrait = preload("res://scripts/coach_portrait.gd")
var top_portrait: Control
const Country = preload("res://scripts/country.gd")
const PlayerCard = preload("res://scripts/player_card.gd")
const RatingPulse = preload("res://scripts/rating_pulse.gd")
var player_card: Control
var bubble_portrait: Control
var speaking_label: Label
var shown_comment := ""
var reveal: Tween
var leave_dialog: ConfirmationDialog
var full_comment := ""
var pages := PackedStringArray()
var page := 0
var page_row: HBoxContainer
var annotations: Control
var arrow_from := Vector2i(-1,-1)
var annotate_toggle: Button
var bottom_clock: Label
var feedback_title: Label
var feedback_body: RichTextLabel
var teacher_intro: Label
var review_index := -1
var position_version := 0
var cached_ranked: Array = []
var review_label: Label
var hint_button: Button
var last_hint := ""
var pointer_square := Vector2i(-1,-1)
var pointer_start := Vector2.ZERO
var drag_active := false
const DragVisual = preload("res://scripts/drag_visual.gd")
const Catalog = preload("res://scripts/experience_catalog.gd")
const HomeScreen = preload("res://scripts/home_screen.gd")
const Stockfish = preload("res://scripts/stockfish_service.gd")
var stockfish
var engine_failed_version := -1
var engine_fallback := false
const HomeProfile = preload("res://scripts/home_profile.gd")
var home_profile := HomeProfile.new()
var home_screen
var home_active := false
var home_session := false
var tournament_from_home := false
var tournament_resume: Dictionary = {}
var tournament_seed := -1
var play_style := "coach"
var bot_index := 2
var local_white := "Player"
var local_black := "Player 2"
var pass_play := false
var bot_rng := RandomNumberGenerator.new()
var drag_sprite
var board_holder: Control
var keyboard_square := Vector2i(6,4)
var keyboard_marker: Panel
var keyboard_visible := false
var opponent_label: Label
var player_label: Label
var restart_button: Button
var undo_button: Button
var return_button: Button
var resign_button: Button
var draw_button: Button
var review_button: Button
var review_filter: OptionButton
var read_button: Button
var voice_toggle: CheckButton
var reaction_caption: Label
var sidebar_heading: Label
var bot_caption := "Bot commentary appears during play."
var postgame_review := false
var review_grade := 0
const REVIEW_GRADES := ["All grades", "Blunder", "Mistake", "Inaccuracy", "Book", "Good", "Best", "Excellent","Great", "Brilliant"]
const AudioService = preload("res://scripts/audio_service.gd")
const Commentary = preload("res://scripts/commentary.gd")
const ResultInfo = preload("res://scripts/game_result.gd")
const ResultView = preload("res://scripts/result_view.gd")
const AudioSettings = preload("res://scripts/audio_settings.gd")
const MusicBar = preload("res://scripts/music_bar.gd")
var audio
var commentator := Commentary.new()
var commentary_title := ""
var commentary_text := ""
var commentary_ply := -100
var end_reason := ""
var end_winner := ""
var result_data: Dictionary = {}
var result_shown := false
var result_window
var result_backdrop: ColorRect
var result_button: Button
var review_result_button: Button
var eval_graph
var graph_label: Label
var review_start := false
var audio_row: HBoxContainer
var teacher_picker: OptionButton

var music_bar
var layout_root: BoxContainer
var layout_left: VBoxContainer
var layout_panel: Control
var sidebar_shell: VBoxContainer
var sidebar_tabs: TabContainer
var coach_scroll: ScrollContainer
var review_contents: VBoxContainer
var action_scroll: ScrollContainer
var action_contents: VBoxContainer
var action_controls: HFlowContainer
var action_decisions: HBoxContainer
var game_ui: MarginContainer
var tournament_view
var previous_mode := "ai"
var tournament_color := "w"
var human_color := "w" # side played against a bot or Coach
var tournament_opponent := ""
var tournament_match_active := false
var tournament_result_saved := false
const TournamentView = preload("res://scripts/tournament_view.gd")


var pending_promotion: Array = []
var game_over := false
var en_passant := Vector2i(-1, -1)
var halfmove_clock := 0
var fullmove_number := 1
var castling := {"K": true, "Q": true, "k": true, "q": true}

func _ready() -> void:
    if DisplayServer.get_name() == "headless" and get_window().size.x <= 64:
        get_window().size = Vector2i(1080,800)
    randomize()
    audio = AudioService.new()
    add_child(audio)
    audio.changed.connect(_on_preferences_changed)
    stockfish = Stockfish.new()
    add_child(stockfish)
    stockfish.move_ready.connect(_on_stockfish_move)
    analysis = Analysis.new()
    add_child(analysis)
    analysis.evaluated.connect(_on_analysis_done)
    _load_appearance()
    visual_signature = _visual_signature()
    _apply_theme()
    _build_ui()
    new_game()
    home_profile.load_profile()
    bot_rng.randomize()
    if DisplayServer.get_name() != "headless":
        home_session = true
        _open_home()

func _load_appearance() -> void:
    if applied_style != audio.piece_style:
        piece_textures.clear()
        for color in ["w","b"]:
            for kind in ["p","n","b","r","q","k"]:
                var piece: String = kind.to_upper() if color == "w" else kind
                piece_textures[piece] = load(Appearance.piece_path(audio.piece_style, piece))
        applied_style = audio.piece_style
    if applied_theme != audio.board_theme:
        tile_textures = [load(Appearance.tile_path(audio.board_theme, true)), load(Appearance.tile_path(audio.board_theme, false))]
        applied_theme = audio.board_theme

func _visual_signature() -> String:
    return str([audio.board_theme, audio.piece_style, audio.premoves_enabled, audio.show_evaluation,
        audio.hide_competitive_eval, audio.show_captures, audio.show_material, audio.legal_indicators, audio.live_badges, audio.reduced_motion])

func _on_preferences_changed() -> void:
    _sync_audio_ui()
    if not is_node_ready() or board_grid == null: return
    var signature := _visual_signature()
    if signature == visual_signature: return
    visual_signature = signature
    if not audio.premoves_enabled: _clear_premove()
    _load_appearance()
    if not animator.active and not board.is_empty():
        _fit_board()
        _refresh()
    elif animator.active:
        appearance_dirty = true

func _show_appearance() -> void:
    var window := AppearanceSettings.new()
    window.service = audio
    add_child(window)
    window.popup_centered(Vector2i(600,690))

func _analysis_snapshot() -> Dictionary:
    return {"board":board.duplicate(true), "turn":turn, "ep":en_passant,
        "rights":castling.duplicate(), "half":halfmove_clock, "full":fullmove_number}

func _engine_snapshot() -> Dictionary:
    var snapshot := _analysis_snapshot()
    snapshot["moves"] = history.map(func(item): return Stockfish.move_uci(item.move))
    return snapshot

func _request_analysis() -> void:
    if DisplayServer.get_name() == "headless" or analysis == null or board.is_empty(): return
    if analysis_version == position_version: return
    analysis.request(_analysis_snapshot(), position_version)

func _on_analysis_done(version: int, result: Dictionary) -> void:
    if version != position_version: return
    if result.is_empty():
        # Recover from a failed worker start without losing a queued move.
        result = {"ranked":Coach.analyze(self, turn), "score":Coach.evaluate(board, "w"), "mate":0, "sacrifices":[]}
    analysis_result = result
    analysis_version = version
    cached_ranked = result.ranked
    _update_evaluation()
    if not pending_analysis_move.is_empty():
        var move: Dictionary = pending_analysis_move
        pending_analysis_move = {}
        _commit_move(move)
    elif want_bot_version == version:
        want_bot_version = -1
        _computer_move()
    elif want_hint_version == version:
        want_hint_version = -1
        _show_hint()

func _clear_premove() -> void:
    queued_premove = {}
    premove_queue.clear()
    premove_selected = Vector2i(-1,-1)
    premove_targets.clear()
    premove_gesture = false

func _player_color() -> String:
    return tournament_color if game_mode == "tournament" else (human_color if game_mode == "ai" else "w")

func _premoves() -> Array:
    return [] if queued_premove.is_empty() else [queued_premove] + premove_queue

# The board as it would look after the queued moves, for choosing the next one only.
func _virtual_board() -> Array:
    var result: Array = board.duplicate(true)
    for m in _premoves():
        var piece: String = result[m.from.x][m.from.y]
        result[m.from.x][m.from.y] = "."
        if m.promotion != "": piece = m.promotion.to_upper() if _player_color() == "w" else m.promotion
        result[m.to.x][m.to.y] = piece
    return result

func _premove_targets(from: Vector2i) -> Array[Vector2i]:
    var real := board
    board = _virtual_board()
    var result := Premove.targets(self, _player_color(), from)
    board = real
    return result

func _can_premove() -> bool:
    return audio.premoves_enabled and game_mode in ["ai","tournament"] and _computer_controls_turn() and not game_over and review_index < 0 and not postgame_review

func _set_premove(from: Vector2i, to: Vector2i, promotion: String = "") -> void:
    if not _can_premove(): return
    var move := {"from":from,"to":to,"promotion":promotion}
    var repeat: bool = not queued_premove.is_empty() and _premoves()[-1] == move
    if not repeat and not to in _premove_targets(from): return
    if repeat:
        if premove_queue.is_empty(): queued_premove = {}
        else: premove_queue.pop_back()
        premove_selected = Vector2i(-1,-1)
        premove_targets.clear()
    else:
        if queued_premove.is_empty(): queued_premove = move
        else: premove_queue.append(move)
        premove_selected = Vector2i(-1,-1)
        premove_targets.clear()
    _refresh()

func _queue_premove(from: Vector2i, to: Vector2i) -> void:
    var piece: String = _virtual_board()[from.x][from.y]
    if piece.to_lower() == "p" and to.x in [0,7]:
        var menu := PopupPanel.new()
        var row := HBoxContainer.new()
        menu.add_child(row)
        for kind in PROMOTIONS:
            var button := Button.new()
            button.text = {"q":"Queen","r":"Rook","b":"Bishop","n":"Knight"}[kind]
            button.pressed.connect(func():
                menu.hide()
                _set_premove(from,to,kind)
            )
            row.add_child(button)
        add_child(menu)
        menu.popup_centered(Vector2i(300,60))
        menu.popup_hide.connect(menu.queue_free)
    else:
        _set_premove(from,to)

func _premove_click(pos: Vector2i) -> void:
    if premove_selected.x >= 0 and pos in premove_targets:
        _queue_premove(premove_selected,pos)
        return
    if pos == premove_selected:
        premove_selected = Vector2i(-1,-1)
        premove_targets.clear()
    elif _piece_color(_virtual_board()[pos.x][pos.y]) == _player_color():
        premove_selected = pos
        premove_targets = _premove_targets(pos)
    else:
        premove_selected = Vector2i(-1,-1)
        premove_targets.clear()
    _refresh()

func _try_premove() -> bool:
    if queued_premove.is_empty() or turn != _player_color() or game_over: return false
    var move := Premove.resolve(self, queued_premove, _player_color())
    var rest := premove_queue.duplicate()
    _clear_premove()
    if move.is_empty():
        _refresh()
        return false
    _commit_move(move)
    if not game_over and not rest.is_empty():
        queued_premove = rest.pop_front()
        premove_queue = rest
        _refresh()
    return true

func _apply_theme() -> void:
    var ui := Theme.new()
    ui.default_font_size = 15
    for state in ["normal", "hover", "pressed", "disabled"]:
        var style := StyleBoxFlat.new()
        style.bg_color = {"normal":Color("#3e342d"), "hover":Color("#53453c"),
            "pressed":Color("#605045"), "disabled":Color("#322a25")}[state]
        style.set_corner_radius_all(10)
        style.content_margin_left = 12
        style.content_margin_right = 12
        style.content_margin_top = 8
        style.content_margin_bottom = 8
        ui.set_stylebox(state, "Button", style)
        ui.set_stylebox(state, "OptionButton", style)
    for control in ["Button", "OptionButton"]:
        ui.set_color("font_color", control, Color("#edf2f2"))
        ui.set_color("font_hover_color", control, Color("#ffffff"))
        ui.set_color("font_pressed_color", control, Color("#ffffff"))
    for kind in ["PanelContainer", "PopupPanel", "TooltipPanel", "LineEdit"]:
        var surface := StyleBoxFlat.new()
        surface.bg_color = Color("#2e251f")
        surface.border_color = Color("#5a493e")
        surface.set_border_width_all(1)
        surface.set_corner_radius_all(12)
        surface.set_content_margin_all(10)
        ui.set_stylebox("normal" if kind == "LineEdit" else "panel", kind, surface)
    var ring := StyleBoxFlat.new()
    ring.draw_center = false
    ring.border_color = Color("#e6c077")
    ring.set_border_width_all(2)
    ring.set_corner_radius_all(10)
    ui.set_stylebox("focus", "Button", ring)
    theme = ui

func _label(text: String, font_size: int, color: String) -> Label:
    var label := Label.new()
    label.text = text
    label.add_theme_font_size_override("font_size", font_size)
    label.add_theme_color_override("font_color", Color(color))
    return label

func _piece_icon(piece: String) -> TextureRect:
    var icon := TextureRect.new()
    icon.texture = piece_textures[piece]
    icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    icon.custom_minimum_size = Vector2(28, 28)
    icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
    return icon

func _build_ui() -> void:
    var background := ColorRect.new()
    background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    var wood := ShaderMaterial.new()
    wood.shader = preload("res://assets/walnut.gdshader")
    background.material = wood
    background.mouse_filter = Control.MOUSE_FILTER_IGNORE
    add_child(background)
    var margin := MarginContainer.new()
    game_ui = margin
    margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    for edge in ["margin_left","margin_right","margin_top","margin_bottom"]:
        margin.add_theme_constant_override(edge, 22)
    add_child(margin)
    var shell := VBoxContainer.new()
    shell.add_theme_constant_override("separation", 8)
    margin.add_child(shell)
    var root := BoxContainer.new()
    layout_root = root
    root.size_flags_vertical = Control.SIZE_EXPAND_FILL
    root.add_theme_constant_override("separation", 18)
    shell.add_child(root)
    var bar := MusicBar.new()
    music_bar = bar
    bar.layout_changed.connect(_adapt_layout)
    bar.service = audio
    bar.settings_requested.connect(_show_audio_settings)
    bar.appearance_requested.connect(_show_appearance)
    shell.add_child(bar)
    var left := VBoxContainer.new()
    left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    left.add_theme_constant_override("separation", 7)
    root.add_child(left)
    layout_left = left
    var top := HBoxContainer.new()
    left.add_child(top)
    top.add_child(_piece_icon("n"))
    opponent_label = _label("Computer", 16, "#f0e6d5")
    opponent_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    top_portrait = CoachPortrait.new(0, 48)
    top.add_child(top_portrait)
    var top_info := VBoxContainer.new()
    top_info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    top.add_child(top_info)
    top_info.add_child(opponent_label)
    top_captures = HBoxContainer.new()
    top_info.add_child(top_captures)
    status_label = _label("White to move", 14, "#d0bea4")
    top.add_child(status_label)
    top_clock = _clock_label()
    top.add_child(top_clock)
    _make_inspectable(opponent_label)
    _make_inspectable(top_portrait)
    board_holder = Control.new()
    board_holder.focus_mode = Control.FOCUS_ALL
    board_holder.tooltip_text = "Chessboard. Use arrow keys to move the cursor and Enter to select or move."
    board_holder.focus_entered.connect(func():
        keyboard_visible = true
        _update_keyboard_marker()
    )
    board_holder.focus_exited.connect(func():
        keyboard_visible = false
        _update_keyboard_marker()
    )
    board_holder.size_flags_vertical = Control.SIZE_EXPAND_FILL
    board_holder.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    board_holder.clip_contents = true
    left.add_child(board_holder)
    board_grid = GridContainer.new()
    board_grid.columns = 8
    board_grid.add_theme_constant_override("h_separation", 0)
    board_grid.add_theme_constant_override("v_separation", 0)
    board_holder.add_child(board_grid)
    eval_bar = EvalBar.new()
    eval_bar.mouse_filter = Control.MOUSE_FILTER_STOP
    eval_bar.custom_minimum_size = Vector2(32,0)
    eval_bar.focus_mode = Control.FOCUS_ALL
    board_holder.add_child(eval_bar)
    keyboard_marker = Panel.new()
    var cursor_style := StyleBoxFlat.new()
    cursor_style.bg_color = Color.TRANSPARENT
    cursor_style.border_color = Color("#59d8e3")
    cursor_style.set_border_width_all(3)
    keyboard_marker.add_theme_stylebox_override("panel", cursor_style)
    keyboard_marker.mouse_filter = Control.MOUSE_FILTER_IGNORE
    keyboard_marker.z_index = 20
    keyboard_marker.visible = false
    board_holder.add_child(keyboard_marker)
    annotations = preload("res://scripts/annotations.gd").new()
    annotations.rect_of = func(square: Vector2i):
        var shown := _display_to_board(square)
        return board_grid.get_child(shown.x * 8 + shown.y).get_global_rect()
    board_holder.add_child(annotations)
    annotations.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    board_holder.resized.connect(_fit_board)
    var bottom := HBoxContainer.new()
    left.add_child(bottom)
    bottom.add_child(_piece_icon("N"))
    player_label = _label("You · White", 16, "#f0e6d5")
    var bottom_info := VBoxContainer.new()
    bottom_info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    bottom.add_child(bottom_info)
    bottom_info.add_child(player_label)
    bottom_captures = HBoxContainer.new()
    bottom_info.add_child(bottom_captures)
    bottom_clock = _clock_label()
    bottom.add_child(bottom_clock)
    annotate_toggle = Button.new()
    annotate_toggle.text = "✎"
    annotate_toggle.toggle_mode = true
    annotate_toggle.tooltip_text = "Draw arrows by dragging (for touch). Mouse: right-drag."
    bottom.add_child(annotate_toggle)
    _make_inspectable(player_label, true)
    var panel := PanelContainer.new()
    panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
    panel.custom_minimum_size.x = 360
    var panel_style := StyleBoxFlat.new()
    panel_style.bg_color = Color("#2b221dee")
    panel_style.set_corner_radius_all(8)
    panel_style.content_margin_left = 14
    panel_style.content_margin_right = 14
    panel_style.content_margin_top = 12
    panel_style.content_margin_bottom = 12
    panel.add_theme_stylebox_override("panel", panel_style)
    root.add_child(panel)
    layout_panel = panel
    get_viewport().size_changed.connect(_adapt_layout)
    _adapt_layout.call_deferred()
    var side := VBoxContainer.new()
    side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    side.size_flags_vertical = Control.SIZE_EXPAND_FILL
    side.add_theme_constant_override("separation", 9)
    panel.add_child(side)
    sidebar_shell = side
    var tabs := TabContainer.new()
    sidebar_tabs = tabs
    tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
    side.add_child(tabs)
    var play_scroll := ScrollContainer.new()
    coach_scroll = play_scroll
    play_scroll.name = "Coach"
    play_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
    tabs.add_child(play_scroll)
    var play_contents := VBoxContainer.new()
    play_contents.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    play_contents.add_theme_constant_override("separation",7)
    play_scroll.add_child(play_contents)
    side = play_contents
    sidebar_heading = _label("Play Bots", 23, "#f2e8d8")
    sidebar_heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    side.add_child(sidebar_heading)
    sidebar_heading.hide()
    mode_button = OptionButton.new()
    mode_button.add_item("Local 2 Player", 0)
    mode_button.add_item("Vs Computer", 1)
    mode_button.add_item("FIFU Tournament", 2)
    mode_button.select(1)
    mode_button.item_selected.connect(_on_mode_selected)
    side.add_child(mode_button)
    teacher_picker = OptionButton.new()
    var teacher_select := teacher_picker
    for teacher in Coach.TEACHERS:
        var index := teacher_select.item_count
        teacher_select.add_item(teacher.name + " · " + str(Catalog.TEACHER_META[index].strength))
    teacher_select.item_selected.connect(_on_teacher_selected)
    side.add_child(teacher_select)
    teacher_intro = _label(Coach.TEACHERS[0].intro, 13, "#c9b59c")
    teacher_intro.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    side.add_child(teacher_intro)
    teacher_intro.hide()
    var bubble := PanelContainer.new()
    var bubble_style := StyleBoxFlat.new()
    bubble_style.bg_color = Color("#3e322a")
    bubble_style.border_color = Color("#56473d")
    bubble_style.set_border_width_all(1)
    bubble_style.set_corner_radius_all(10)
    for edge in ["content_margin_left","content_margin_right","content_margin_top","content_margin_bottom"]:
        bubble_style.set(edge, 10)
    bubble.add_theme_stylebox_override("panel", bubble_style)
    side.add_child(bubble)
    var bubble_box := VBoxContainer.new()
    bubble.add_child(bubble_box)
    if DisplayServer.has_feature(DisplayServer.FEATURE_TEXT_TO_SPEECH) and DisplayServer.get_name() != "headless":
        DisplayServer.tts_set_utterance_callback(DisplayServer.TTS_UTTERANCE_BOUNDARY, _on_speech_word)
    var tail := Control.new()
    tail.custom_minimum_size = Vector2(52, 10)
    tail.draw.connect(func(): tail.draw_colored_polygon(PackedVector2Array([Vector2(16, 0), Vector2(36, 0), Vector2(26, 10)]), bubble_style.bg_color))
    side.add_child(tail)
    var speaker := HBoxContainer.new()
    side.add_child(speaker)
    bubble_portrait = CoachPortrait.new(0, 52)
    speaker.add_child(bubble_portrait)
    speaking_label = _label("", 13, "#d8bd83")
    speaker.add_child(speaking_label)
    feedback_title = _label("Move review", 18, "#d8bd83")
    bubble_box.add_child(feedback_title)
    feedback_body = RichTextLabel.new()
    feedback_body.custom_minimum_size.y = 125
    feedback_body.add_theme_color_override("default_color", Color("#e1e8e9"))
    feedback_body.add_theme_font_size_override("normal_font_size", 15)
    bubble_box.add_child(feedback_body)
    feedback_body.fit_content = true
    feedback_body.scroll_active = false
    page_row = HBoxContainer.new()
    bubble_box.add_child(page_row)
    for data in [["‹ Previous", -1], ["", 0], ["Next ›", 1]]:
        var item: Control = Label.new() if data[1] == 0 else Button.new()
        if data[1] == 0:
            item.size_flags_horizontal = Control.SIZE_EXPAND_FILL
            item.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
        else:
            item.text = data[0]
            item.pressed.connect(_turn_page.bind(data[1]))
        page_row.add_child(item)
    var source_button := Button.new()
    source_button.text = "Coaching profile & source"
    source_button.pressed.connect(_show_teacher_source)
    audio_row = HBoxContainer.new()
    side.add_child(audio_row)
    source_button.text = "Profile & source"
    source_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    audio_row.add_child(source_button)
    voice_toggle = CheckButton.new()
    voice_toggle.text = "Voice"
    voice_toggle.button_pressed = audio.voice_enabled and not audio.voices.is_empty()
    voice_toggle.disabled = audio.voices.is_empty()
    voice_toggle.tooltip_text = "Automatic coach speech" if not audio.voices.is_empty() else "No English system voice is available"
    voice_toggle.toggled.connect(func(v): audio.set_voice_enabled(v))
    audio_row.add_child(voice_toggle)
    reaction_caption = _label("Bot commentary appears during play.", 13, "#c9b59c")
    reaction_caption.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    reaction_caption.max_lines_visible = 2
    reaction_caption.clip_text = true
    side.add_child(reaction_caption)
    review_contents = VBoxContainer.new()
    review_contents.name = "History"
    review_contents.size_flags_vertical = Control.SIZE_EXPAND_FILL
    review_contents.add_theme_constant_override("separation",6)
    tabs.add_child(review_contents)
    side = review_contents
    graph_label = _label("Search estimate · White perspective", 12, "#c9b59c")
    graph_label.visible = false
    side.add_child(graph_label)
    eval_graph = preload("res://scripts/eval_graph.gd").new()
    eval_graph.custom_minimum_size.y = 40
    eval_graph.visible = false
    eval_graph.ply_selected.connect(_on_history_clicked)
    side.add_child(eval_graph)
    side.add_child(_label("Move history", 17, "#e3d2b8"))
    history_table = preload("res://scripts/history_table.gd").new()
    history_table.size_flags_vertical = Control.SIZE_EXPAND_FILL
    history_table.custom_minimum_size.y = 75
    side.add_child(history_table)
    history_table.ply_selected.connect(_on_history_clicked)
    review_filter = OptionButton.new()
    for grade in REVIEW_GRADES:
        review_filter.add_item(grade)
    review_filter.visible = false
    review_filter.item_selected.connect(_filter_review)
    side.add_child(review_filter)
    side.move_child(review_filter, history_table.get_index())
    var review_controls := HBoxContainer.new()
    side.add_child(review_controls)
    for item in [["|‹", -2], ["‹", -1], ["›", 1], ["›|", 2], ["Live", 0]]:
        var button := Button.new()
        button.text = item[0]
        button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        button.pressed.connect(_review_step.bind(item[1]))
        review_controls.add_child(button)
    review_result_button = Button.new()
    review_result_button.text = "Results"
    review_result_button.visible = false
    review_result_button.pressed.connect(_show_result)
    review_controls.add_child(review_result_button)
    review_label = _label("Live position", 13, "#c9b59c")
    side.add_child(review_label)
    action_scroll = ScrollContainer.new()
    action_scroll.name = "Actions"
    action_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
    tabs.add_child(action_scroll)
    action_contents = VBoxContainer.new()
    action_contents.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    action_scroll.add_child(action_contents)
    side = action_contents
    var controls := HFlowContainer.new()
    action_controls = controls
    side.add_child(controls)
    var menu_button := Button.new()
    menu_button.text = "⋯"
    menu_button.pressed.connect(_show_main_menu)
    controls.add_child(menu_button)
    restart_button = Button.new()
    restart_button.text = "New Game"
    restart_button.pressed.connect(new_game)
    controls.add_child(restart_button)
    undo_button = Button.new()
    undo_button.text = "Undo"
    undo_button.pressed.connect(undo_move)
    controls.add_child(undo_button)
    hint_button = Button.new()
    hint_button.text = "Hint"
    hint_button.pressed.connect(_show_hint)
    controls.add_child(hint_button)
    review_button = Button.new()
    review_button.text = "Review"
    review_button.visible = false
    review_button.pressed.connect(_toggle_postgame_review)
    controls.add_child(review_button)
    read_button = Button.new()
    read_button.text = "Read"
    read_button.visible = false
    read_button.disabled = audio.voices.is_empty() or not audio.voice_enabled
    read_button.pressed.connect(_read_review)
    controls.add_child(read_button)
    result_button = Button.new()
    result_button.text = "Results"
    result_button.visible = false
    result_button.pressed.connect(_show_result)
    controls.add_child(result_button)
    return_button = Button.new()
    return_button.text = "Tournament standings"
    return_button.visible = false
    return_button.pressed.connect(_return_to_tournament)
    side.add_child(return_button)
    var decisions := HBoxContainer.new()
    action_decisions = decisions
    side.add_child(decisions)
    resign_button = Button.new()
    resign_button.text = "Resign"
    resign_button.visible = false
    resign_button.pressed.connect(_confirm_resign)
    decisions.add_child(resign_button)
    draw_button = Button.new()
    draw_button.text = "Offer draw"
    draw_button.visible = false
    draw_button.pressed.connect(_offer_draw)
    decisions.add_child(draw_button)
    var surfaces = preload("res://scripts/ui_surfaces.gd")
    for pair in [[menu_button,"#538fc7"],[restart_button,"#dc9656"],[undo_button,"#538fc7"],
        [hint_button,"#9476ce"],[review_button,"#538fc7"],[read_button,"#9476ce"],
        [result_button,"#55a87c"],[resign_button,"#cf6464"],[draw_button,"#55a87c"],
        [source_button,"#9476ce"]]:
        surfaces.action(pair[0],Color(pair[1]),audio.reduced_motion)
    _fit_board()

func _adapt_layout() -> void:
    if layout_root == null or layout_panel == null: return
    var viewport_size := get_viewport_rect().size
    var compact := viewport_size.x < 770
    layout_root.vertical = compact
    layout_panel.custom_minimum_size.x = 0 if compact else 360
    layout_panel.custom_minimum_size.y = 110 if compact else 0
    layout_left.size_flags_vertical = Control.SIZE_SHRINK_BEGIN if compact else Control.SIZE_EXPAND_FILL
    if sidebar_tabs != null and action_contents != null:
        sidebar_tabs.visible = compact
        var coach_parent: Control = sidebar_tabs if compact else sidebar_shell
        var review_parent: Control = sidebar_tabs if compact else sidebar_shell
        var action_parent: Control = action_contents if compact else sidebar_shell
        if coach_scroll.get_parent() != coach_parent: coach_scroll.reparent(coach_parent,false)
        if review_contents.get_parent() != review_parent: review_contents.reparent(review_parent,false)
        if action_controls.get_parent() != action_parent: action_controls.reparent(action_parent,false)
        if action_decisions.get_parent() != action_parent: action_decisions.reparent(action_parent,false)
        if return_button.get_parent() != action_parent: return_button.reparent(action_parent,false)
        action_contents.visible = compact
        action_scroll.visible = compact
        coach_scroll.custom_minimum_size.y = 0 if compact else clampf(viewport_size.y*0.48,240,400)
        coach_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL if compact else Control.SIZE_SHRINK_BEGIN
        if not compact:
            coach_scroll.show()
            review_contents.show()
            sidebar_shell.move_child(coach_scroll,0)
            sidebar_shell.move_child(review_contents,1)
            sidebar_shell.move_child(action_controls,2)
            sidebar_shell.move_child(action_decisions,3)
        else:
            sidebar_tabs.move_child(coach_scroll,0)
            sidebar_tabs.move_child(review_contents,1)
    var board_ratio := 0.38 if music_bar != null and music_bar.expanded else 0.43
    board_holder.custom_minimum_size.y = maxf(100,minf(viewport_size.x-56,viewport_size.y*board_ratio)) if compact else 0
    var margin := 8 if compact else 22
    for edge in ["margin_left","margin_right","margin_top","margin_bottom"]:
        game_ui.add_theme_constant_override(edge,margin)
    _fit_board.call_deferred()

func _fit_board() -> void:
    if board_holder == null or board_grid == null: return
    var reserve := 40.0 if _eval_visible() else 0.0
    var side := floorf(minf(board_holder.size.x - reserve, board_holder.size.y) / 8.0) * 8.0
    if side < 8: return
    board_grid.size = Vector2(side, side)
    board_grid.position = (board_holder.size - Vector2(side + reserve, side)) / 2.0 + Vector2(reserve,0)
    if eval_bar != null:
        eval_bar.visible = reserve > 0
        eval_bar.position = board_grid.position - Vector2(reserve,0)
        eval_bar.size = Vector2(32,side)
    _update_keyboard_marker()

func _update_keyboard_marker() -> void:
    if keyboard_marker == null or board_grid == null or board_holder == null: return
    keyboard_marker.visible = keyboard_visible and board_holder.has_focus()
    var display := _display_to_board(keyboard_square)
    var cell := board_grid.size / 8
    keyboard_marker.position = board_grid.position + Vector2(display.y,display.x) * cell
    keyboard_marker.size = cell

func _board_key(event: InputEventKey) -> bool:
    if board_holder == null or not board_holder.has_focus() or not event.pressed or event.echo: return false
    var delta := Vector2i.ZERO
    match event.keycode:
        KEY_LEFT: delta = Vector2i(0,-1)
        KEY_RIGHT: delta = Vector2i(0,1)
        KEY_UP: delta = Vector2i(-1,0)
        KEY_DOWN: delta = Vector2i(1,0)
        KEY_ENTER, KEY_KP_ENTER, KEY_SPACE:
            if animator.active or not pending_analysis_move.is_empty(): return true
            if _can_premove(): _premove_click(keyboard_square)
            elif not game_over and review_index < 0 and not _computer_controls_turn():
                _on_square_pressed(keyboard_square)
            return true
        _: return false
    keyboard_visible = true
    var display := _display_to_board(keyboard_square) + delta
    display.x = clampi(display.x,0,7)
    display.y = clampi(display.y,0,7)
    keyboard_square = _display_to_board(display)
    _update_keyboard_marker()
    return true

func _eval_visible() -> bool:
    return audio != null and audio.show_evaluation and not (game_mode == "tournament" and audio.hide_competitive_eval)

func _shown_board() -> Array:
    if review_start and not history.is_empty(): return history[0].before.board
    if review_index >= 0 and review_index < history.size()-1: return history[review_index+1].before.board
    return board

func _update_evaluation() -> void:
    if eval_bar == null: return
    var score := 0
    var mate := 0
    var available := false
    var next_ply := 0 if review_start else (review_index + 1 if review_index >= 0 else history.size())
    if next_ply < history.size():
        var item: Dictionary = history[next_ply]
        var sign_: int = 1 if item.before.turn == "w" else -1
        score = int(item.ranked[0].score) * sign_
        if absi(score) >= 90000: mate = sign_
        available = true
    elif game_over and end_reason == "Checkmate":
        mate = 10000 if end_winner == "w" else -10000
        score = 100000 if end_winner == "w" else -100000
        available = true
    elif game_over and end_winner == "":
        available = true
    elif analysis_version == position_version and not analysis_result.is_empty():
        score = int(analysis_result.score)
        mate = int(analysis_result.mate)
        available = true
    eval_bar.update_score(score, mate, _player_color() == "b", available, audio.reduced_motion)

func _update_captures(shown: Array) -> void:
    if top_captures == null: return
    var ply := -1 if review_start else (review_index if review_index >= 0 else history.size()-1)
    var captured := MaterialInfo.captures(history, ply)
    var top_color := "w" if _player_color() == "b" else "b"
    _fill_captures(top_captures, captured, shown, top_color)
    _fill_captures(bottom_captures, captured, shown, "b" if top_color == "w" else "w")

func _fill_captures(row: HBoxContainer, captured: Dictionary, shown: Array, color: String) -> void:
    for child in row.get_children():
        row.remove_child(child)
        child.queue_free()
    row.custom_minimum_size.y = 20 if audio.show_captures or audio.show_material else 0
    row.visible = audio.show_captures or (audio.show_material and MaterialInfo.advantage(shown,color) > 0)
    if audio.show_captures:
        for kind in ["q","r","b","n","p"]:
            var count := 0
            for piece in captured[color]:
                if str(piece).to_lower() == kind: count += 1
            if count == 0: continue
            var victim: String = kind if color == "w" else kind.to_upper()
            var icon := TextureRect.new()
            icon.texture = piece_textures[victim]
            icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
            icon.custom_minimum_size = Vector2(20,20)
            icon.tooltip_text = "Captured " + kind + " × " + str(count)
            row.add_child(icon)
            if count > 1: row.add_child(_label("×" + str(count), 11, "#d9c9ad"))
    var advantage := MaterialInfo.advantage(shown,color)
    if audio.show_material and advantage > 0:
        row.add_child(_label("+" + str(advantage), 13, "#e6ce9f"))

func _show_teacher_source() -> void:
    var profile: Dictionary = Coach.TEACHERS[teacher_index]
    var dialog := AcceptDialog.new()
    dialog.title = profile.name + " · Inspired coaching"
    dialog.dialog_text = profile.intro + "\n\nThis independent profile uses a shared chess evaluator. It is not affiliated with or endorsed by the named person."
    if profile.source != "": dialog.add_button("Open source", true, "source")
    dialog.custom_action.connect(func(action: StringName):
        if action == &"source": OS.shell_open(profile.source)
    )
    dialog.confirmed.connect(dialog.queue_free)
    dialog.canceled.connect(dialog.queue_free)
    add_child(dialog)
    dialog.popup_centered(Vector2i(450, 180))

func _on_teacher_selected(index: int) -> void:
    audio.stop_speech()
    teacher_index = index
    home_profile.teacher = index
    if home_session: home_profile.save_profile()
    teacher_intro.text = Coach.TEACHERS[index].intro
    _refresh()

func _review_step(direction: int) -> void:
    if animator.active: return
    if direction == 0 and postgame_review:
        _toggle_postgame_review()
        return
    if history.is_empty(): return
    if postgame_review and absi(direction) == 2:
        review_grade = 0
        review_filter.select(0)
        review_start = direction < 0
        review_index = -1 if review_start else history.size() - 1
        _refresh()
        return
    if postgame_review:
        if review_start and direction < 0: return
        review_start = false
        var choices: Array[int] = []
        for i in range(history.size()):
            if review_grade == 0 or history[i].grade == REVIEW_GRADES[review_grade]:
                choices.append(i)
        if not choices.is_empty():
            var at := choices.find(review_index)
            review_index = choices[clampi(at + direction, 0, choices.size() - 1)]
            _refresh()
        return
    if direction == 0:
        review_index = -1
    elif direction < 0:
        review_index = history.size() - 1 if review_index == -1 else maxi(0, review_index - 1)
    else:
        if review_index == -1 or review_index >= history.size() - 1:
            review_index = -1
        else:
            review_index += 1
    selected = Vector2i(-1,-1)
    legal_targets.clear()
    last_hint = ""
    _refresh()

func _toggle_postgame_review() -> void:
    if history.is_empty(): return
    if not game_over and not postgame_review:
        if game_mode == "tournament": return
        var dialog := ConfirmationDialog.new()
        dialog.title = "End game and review?"
        dialog.dialog_text = "This ends the current practice game and opens its move review."
        dialog.confirmed.connect(_end_practice_review)
        dialog.confirmed.connect(dialog.queue_free)
        dialog.canceled.connect(dialog.queue_free)
        add_child(dialog)
        dialog.popup_centered()
        return
    postgame_review = not postgame_review
    review_start = false
    review_grade = 0
    review_filter.select(0)
    review_index = 0 if postgame_review else -1
    selected = Vector2i(-1,-1)
    legal_targets.clear()
    _refresh()

func _end_practice_review() -> void:
    _clear_premove()
    pending_analysis_move = {}
    want_bot_version = -1
    want_hint_version = -1
    analysis_version = -1
    analysis_result = {}
    position_version += 1
    _cancel_drag()
    game_over = true
    end_reason = "Practice ended"
    end_winner = ""
    status_label.text = "Practice ended · Game review"
    audio.stop_speech()
    _present_result()
    _toggle_postgame_review()

func _filter_review(index: int) -> void:
    review_grade = index
    if index > 0:
        for i in range(history.size()):
            if history[i].grade == REVIEW_GRADES[index]:
                review_index = i
                break
    _refresh()

func _on_history_clicked(meta: Variant) -> void:
    if animator.active: return
    var i := int(meta)
    if i < 0 or i >= history.size(): return
    _clear_premove()
    postgame_review = game_over
    review_start = false
    review_index = i
    selected = Vector2i(-1,-1)
    legal_targets.clear()
    _refresh()

func _sync_audio_ui() -> void:
    if voice_toggle == null: return
    voice_toggle.set_pressed_no_signal(audio.voice_enabled and not audio.voices.is_empty())
    read_button.disabled = audio.voices.is_empty() or not audio.voice_enabled

func _show_audio_settings() -> void:
    var window := AudioSettings.new()
    window.service = audio
    window.tree_exited.connect(func():
        if is_inside_tree() and not animator.active and game_ui.visible: _refresh()
    )
    add_child(window)
    window.popup_centered(Vector2i(520, 680))

func _read_review() -> void:
    if review_index < 0 or review_index >= history.size(): return
    audio.speak(feedback_title.text + ". " + (full_comment if feedback_body.text == shown_comment else feedback_body.text), teacher_index, true)

func _bot_name() -> String:
    if game_mode == "tournament": return tournament_opponent
    if play_style == "bot": return Catalog.BOTS[bot_index].name
    return Coach.TEACHERS[teacher_index].name

func _comment_on_position(version: int, entry: Dictionary, ranked: Array, state: Dictionary, mover: String, before_board: Array) -> void:
    await get_tree().process_frame
    if version != position_version or game_over or not game_ui.visible: return
    var facts: Dictionary = Commentary.facts(self, entry, ranked, state, mover, before_board)
    _deliver_commentary(facts)
    _refresh_feedback()

func _deliver_commentary(facts: Dictionary, ended: bool = false) -> void:
    if play_style == "bot" or game_mode == "local": return
    var player_moved: bool = game_mode == "local" or facts.mover != (tournament_color if game_mode == "tournament" else ("b" if _player_color() == "w" else "w"))
    var note: Dictionary = commentator.decide(facts, history.size(), teacher_index, audio.frequency,
        player_moved, ended, audio.hints_enabled, history[-1].best_san if not history.is_empty() else "")
    if note.is_empty():
        if history.size() - commentary_ply > 5:
            commentary_title = ""
            commentary_text = ""
            audio.stop_speech()
        return
    commentary_title = note.title
    commentary_text = note.text
    commentary_ply = history.size()
    audio.speak(commentary_text, teacher_index)

func _refresh_feedback() -> void:
    if review_start:
        feedback_title.text = "Starting position"
        feedback_body.text = "The game begins here."
        return
    if not postgame_review and review_index < 0:
        if game_mode == "local" or play_style == "bot":
            feedback_title.text = "Move review"
            feedback_body.text = "Play a move to see its rating." if history.is_empty() else "Open Game Review to explore the moves."
        elif not history.is_empty():
            var last := history.size() - 1
            if (last % 2 == 0) != (human_color == "w"): last = maxi(0, last - 1)
            var mine: Dictionary = history[last]
            feedback_title.text = str(mine.grade) + " · " + str(mine.san)
            feedback_body.text = Coach.detailed(mine.analysis, mine.ranked, teacher_index, mine.san, mine.best_san, true)
        else:
            feedback_title.text = commentary_title if commentary_title != "" else "Coach commentary"
            feedback_body.text = commentary_text if commentary_text != "" else "Play on. Your coach will highlight important moments."
        return
    var idx := review_index if review_index >= 0 else history.size() - 1
    if idx < 0:
        feedback_title.text = "Move review"
        feedback_body.text = "Play a move to see your coach's explanation."
        return
    var item: Dictionary = history[idx]
    feedback_title.text = str(item.grade) + " · " + str(item.san)
    if postgame_review:
        var own_color := _player_color()
        var own_move := ("w" if idx % 2 == 0 else "b") == own_color
        var loss := maxi(0, int(item.ranked[0].score) - int(item.analysis.score)) / 100.0
        var why := "%s: matches the engine's evaluation of the best move.\n" % item.grade if loss < 0.05 else "%s: about %.1f pawns behind the engine's choice, %s.\n" % [item.grade, loss, item.best_san]
        feedback_body.text = why + Coach.detailed(item.analysis, item.ranked, teacher_index, item.san, item.best_san, own_move)
    else:
        var entry: Dictionary = item.analysis
        feedback_body.text = "This move gives check." if entry.check else ("This move captures material." if entry.capture > 0 else "Open Game Review after the game for a fuller explanation.")
    feedback_body.scroll_to_line(0)

func _show_hint() -> void:
    if game_over or review_index >= 0 or _computer_controls_turn(): return
    if cached_ranked.is_empty() and DisplayServer.get_name() != "headless":
        want_hint_version = position_version
        _request_analysis()
        feedback_title.text = "Analyzing position"
        return
    if cached_ranked.is_empty():
        cached_ranked = Coach.analyze(self, turn)
    if cached_ranked.is_empty(): return
    last_hint = _san_for_move(cached_ranked[0].move)
    feedback_title.text = "Hint · " + last_hint
    feedback_body.text = "Consider " + last_hint + ". " + Coach.explain(cached_ranked[0], cached_ranked, teacher_index, last_hint, last_hint)

func new_game() -> void:
    human_color = "w"
    if home_session and game_mode == "ai" and (home_profile.ai_color == 1 or (home_profile.ai_color == 2 and bot_rng.randi_range(0,1) == 1)):
        human_color = "b"
    engine_fallback = false
    engine_failed_version = -1
    _clear_premove()
    pending_analysis_move = {}
    want_bot_version = -1
    want_hint_version = -1
    analysis_version = -1
    analysis_result = {}
    audio.stop_speech()
    commentator.reset()
    commentary_title = ""
    commentary_text = ""
    commentary_ply = -100
    end_reason = ""
    end_winner = ""
    result_data = {}
    result_shown = false
    _close_result()
    _cancel_drag()
    position_version += 1
    review_index = -1
    postgame_review = false
    review_start = false
    review_grade = 0
    bot_caption = "Bot commentary appears during play."
    reaction_caption.text = bot_caption
    reaction_caption.tooltip_text = ""
    if review_filter != null: review_filter.select(0)
    cached_ranked.clear()
    last_hint = ""
    board = [
        ["r","n","b","q","k","b","n","r"],
        ["p","p","p","p","p","p","p","p"],
        [".",".",".",".",".",".",".","."],
        [".",".",".",".",".",".",".","."],
        [".",".",".",".",".",".",".","."],
        [".",".",".",".",".",".",".","."],
        ["P","P","P","P","P","P","P","P"],
        ["R","N","B","Q","K","B","N","R"]
    ]
    turn = "w"
    selected = Vector2i(-1, -1)
    legal_targets.clear()
    history.clear()
    position_counts.clear()
    pending_promotion.clear()
    game_over = false
    en_passant = Vector2i(-1, -1)
    halfmove_clock = 0
    fullmove_number = 1
    castling = {"K": true, "Q": true, "k": true, "q": true}
    position_counts[_position_key()] = 1
    annotations.clear()
    clock.setup("30+0" if game_mode == "tournament" else (home_profile.time_control if home_session else ""))
    _refresh()
    _request_analysis()
    if game_mode == "ai" and _computer_controls_turn():
        _queue_computer()

func _on_mode_selected(index: int) -> void:
    if index == 2:
        audio.stop_speech()
        _cancel_drag()
        previous_mode = game_mode
        game_ui.hide()
        if not is_instance_valid(tournament_view):
            tournament_view = TournamentView.new()
            add_child(tournament_view)
            tournament_view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
            tournament_view.exit_requested.connect(_exit_tournament)
            tournament_view.match_requested.connect(_start_tournament_match)
        tournament_view.show()
        return
    play_style = "coach" if index == 1 else "local"
    game_mode = "local" if index == 0 else "ai"
    new_game()

func _exit_tournament() -> void:
    if tournament_from_home:
        if is_instance_valid(tournament_view): tournament_view.hide()
        tournament_from_home = false
        _open_home()
        return
    if is_instance_valid(tournament_view):
        tournament_view.hide()
        tournament_view.queue_free()
        tournament_view = null
    position_version += 1
    tournament_match_active = false
    tournament_result_saved = false
    game_mode = previous_mode
    game_ui.show()
    mode_button.select(0 if game_mode == "local" else 1)
    new_game()

func _start_tournament_match(color: String, opponent: String) -> void:
    if is_instance_valid(tournament_view):
        if tournament_seed != tournament_view.event.seed_value:
            tournament_match_active = false
            tournament_resume = {}
        tournament_seed = tournament_view.event.seed_value
    game_mode = "tournament"
    play_style = "tournament"
    tournament_color = color
    tournament_opponent = opponent
    tournament_view.hide()
    game_ui.show()
    if not tournament_match_active:
        tournament_match_active = true
        tournament_result_saved = false
        var saved := Archive.read_game(_tournament_board_path())
        if not saved.is_empty() and is_instance_valid(tournament_view) and tournament_view.event.round_pending:
            _restore_tournament_board(saved)
        else:
            new_game()
    else:
        if not tournament_resume.is_empty(): _restore_tournament_board(tournament_resume)
        _refresh()
    if _computer_controls_turn() and not game_over:
        _queue_computer()

func _present_result(skip_handshake: bool = false) -> void:
    if result_shown or not game_over: return
    result_shown = true
    var color := _player_color()
    var player := home_profile.player if home_session else ("You" if game_mode != "local" else "White player")
    var opponent := tournament_opponent if game_mode == "tournament" else _bot_name()
    if game_mode == "local":
        player = local_white
        opponent = local_black
    result_data = ResultInfo.describe(end_reason, end_winner, color, player, opponent, history.size(), history)
    if not history.is_empty():
        result_data.summary = Coach.review_summary(history, teacher_index, color)
    if end_reason == "Practice ended": result_data.heading = "Practice ended"
    var actions := []
    if not history.is_empty(): actions.append(["Game Review", "review"])
    actions.append(["View Final Position", "final"])
    if game_mode == "tournament":
        actions.append(["Tournament standings", "standings"])
    else:
        actions.append(["Play Again", "again"])
        if game_mode == "ai": actions.append(["Change Opponent", "opponent"])
    actions.append(["Main Menu", "menu"])
    result_data.actions = actions
    result_button.show()
    _clear_premove()
    if not skip_handshake and audio.handshake_enabled and not audio.reduced_motion and DisplayServer.get_name() != "headless":
        handshake = Handshake.new()
        handshake.effects_service = audio
        handshake.z_index = 110
        add_child(handshake)
        handshake.finished.connect(_finish_handshake)
    else:
        _finish_handshake()

func _finish_handshake() -> void:
    handshake = null
    if result_data.is_empty() or not game_over: return
    _show_result()
    if audio.frequency != 3 and game_mode != "local" and play_style != "bot":
        audio.speak(str(result_data.heading) + ". " + str(result_data.summary), teacher_index)

func _show_result() -> void:
    if result_data.is_empty() or is_instance_valid(handshake): return
    _close_result()
    if DisplayServer.get_name() == "headless": return
    # A result can arrive while an audio or confirmation window is open.
    var closed_window := false
    for child in get_children():
        if child is Window and child.visible:
            child.hide()
            child.queue_free()
            closed_window = true
    if closed_window:
        var version := position_version
        await get_tree().process_frame
        if version != position_version or result_data.is_empty(): return
    result_backdrop = ColorRect.new()
    result_backdrop.color = Color(0.06, 0.04, 0.03, 0.58)
    result_backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    result_backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
    result_backdrop.z_index = 90
    add_child(result_backdrop)
    if not audio.reduced_motion:
        result_backdrop.modulate.a = 0
        result_backdrop.create_tween().tween_property(result_backdrop, "modulate:a", 1.0, 0.18)
    result_window = ResultView.new()
    if play_style == "coach": result_data.coach = teacher_index
    result_window.data = result_data
    result_window.reduced_motion = audio.reduced_motion
    result_window.action_requested.connect(_result_action)
    add_child(result_window)
    var viewport_size := get_viewport_rect().size
    var modal_size := Vector2i(mini(490, maxi(400, int(viewport_size.x) - 24)), mini(360, maxi(320, int(viewport_size.y) - 24)))
    result_window.popup_centered(modal_size)
    if game_mode != "tournament" and not history.is_empty() and not postgame_review:
        _toggle_postgame_review.call_deferred()

func _close_result() -> void:
    if is_instance_valid(handshake):
        handshake.cancel()
    handshake = null
    if is_instance_valid(result_backdrop):
        result_backdrop.queue_free()
    result_backdrop = null
    if is_instance_valid(result_window):
        result_window.hide()
        result_window.queue_free()
    result_window = null

func _result_action(action: String) -> void:
    _close_result()
    audio.stop_speech()
    if action == "final" and game_mode != "tournament" and not history.is_empty(): action = "review"
    if is_instance_valid(result_button) and result_button.visible:
        result_button.grab_focus.call_deferred()
    match action:
        "review":
            if not postgame_review: _toggle_postgame_review()
        "final":
            if postgame_review: _toggle_postgame_review()
        "again":
            new_game()
        "standings":
            _return_to_tournament()
        "opponent":
            _show_opponents()
        "menu":
            _show_main_menu()

func _show_opponents() -> void:
    var menu := PopupMenu.new()
    for i in range(Coach.TEACHERS.size()):
        menu.add_item(Coach.TEACHERS[i].name, i)
    menu.id_pressed.connect(func(i):
        teacher_index = i
        teacher_picker.select(i)
        teacher_intro.text = Coach.TEACHERS[i].intro
        game_mode = "ai"
        mode_button.select(1)
        new_game()
    )
    menu.popup_hide.connect(menu.queue_free)
    add_child(menu)
    menu.popup(Rect2i(Vector2i(DisplayServer.mouse_get_position()), Vector2i(250, 130)))

func _show_main_menu() -> void:
    var menu := PopupMenu.new()
    menu.add_item("Main Menu", 5)
    menu.add_separator()
    if not home_session:
        menu.add_item("Play vs computer", 1)
        menu.add_item("Local 2 player", 0)
        menu.add_item("FIFU Tournament", 2)
    menu.add_separator()
    menu.add_item("Resign", 6)
    menu.add_item("Offer draw", 7)
    menu.set_item_disabled(menu.get_item_index(6), game_over)
    menu.set_item_disabled(menu.get_item_index(7), game_over or game_mode == "local" or _computer_controls_turn())
    menu.id_pressed.connect(func(i):
        if i == 5:
            _request_home()
        elif i == 6:
            _confirm_resign()
        elif i == 7:
            _offer_draw()
        else:
            if game_mode == "tournament": _exit_tournament()
            mode_button.select(i)
            _on_mode_selected(i)
    )
    menu.popup_hide.connect(menu.queue_free)
    add_child(menu)
    menu.popup(Rect2i(Vector2i(DisplayServer.mouse_get_position()), Vector2i(220, 170)))

func _save_current_game() -> void:
    var session := {"style":play_style,"bot":bot_index,"tier_version":2,"white":local_white,"black":local_black,"pass":pass_play}
    var err := Archive.save_game(_snapshot(), history, game_mode, teacher_index, game_over, end_reason, end_winner,Archive.PATH,session)
    feedback_title.text = "Game saved" if err == OK else "Save failed"
    feedback_body.text = "Use Menu → Load saved game to return to this position." if err == OK else "The game could not be saved."

func _confirm_load_game() -> void:
    if history.is_empty() or game_over:
        _load_saved_game()
        return
    var dialog := ConfirmationDialog.new()
    dialog.title = "Load saved game?"
    dialog.dialog_text = "Loading replaces the current game."
    dialog.confirmed.connect(_load_saved_game)
    dialog.confirmed.connect(dialog.queue_free)
    dialog.canceled.connect(dialog.queue_free)
    add_child(dialog)
    dialog.popup_centered()

func _load_saved_game() -> void:
    var saved := Archive.read_game()
    if saved.is_empty():
        feedback_title.text = "Load failed"
        feedback_body.text = "The saved game is missing, invalid, or incompatible."
        return
    game_mode = saved.mode
    var session: Dictionary = saved.get("session",{})
    play_style = str(session.get("style","coach" if game_mode == "ai" else "local"))
    var saved_bot := int(session.get("bot",3))
    var old_bot_map := [1,2,3,4,5,7,8,9]
    bot_index = clampi(saved_bot,0,Catalog.BOTS.size()-1) if session.has("tier_version") else old_bot_map[clampi(saved_bot,0,7)]
    local_white = str(session.get("white",home_profile.player))
    local_black = str(session.get("black",home_profile.opponent))
    pass_play = bool(session.get("pass",false))
    teacher_index = clampi(int(saved.get("teacher",0)), 0, Coach.TEACHERS.size()-1)
    teacher_picker.select(teacher_index)
    teacher_intro.text = Coach.TEACHERS[teacher_index].intro
    mode_button.select(0 if game_mode == "local" else 1)
    new_game()
    position_version += 1
    var snap: Dictionary = saved.snapshot
    clock.setup("")
    clock.restore(snap.get("clock", {}))
    board = snap.board
    turn = snap.turn
    castling = snap.castling
    en_passant = snap.ep
    halfmove_clock = snap.half
    fullmove_number = snap.full
    position_counts = snap.counts
    history = saved.history
    game_over = bool(saved.get("over",false))
    end_reason = str(saved.get("reason",""))
    end_winner = str(saved.get("winner",""))
    cached_ranked = []
    analysis_version = -1
    analysis_result = {}
    _refresh()
    if game_over:
        if end_reason == "": end_reason = "Game ended"
        _present_result(true)
    else:
        _request_analysis()
        if _computer_controls_turn(): _queue_computer()


func _return_to_tournament() -> void:
    if game_mode == "tournament" and tournament_match_active and not game_over:
        tournament_resume = {"snapshot":_snapshot(),"history":history.duplicate(true)}
        _save_tournament_board()
    audio.stop_speech()
    _close_result()
    if not is_instance_valid(tournament_view): return
    _cancel_drag()
    position_version += 1
    game_ui.hide()
    tournament_view.show()
    tournament_view._refresh()

func _computer_controls_turn() -> bool:
    return (game_mode == "ai" and turn != human_color) or (game_mode == "tournament" and turn != tournament_color)

func _queue_computer() -> void:
    var version := position_version
    await get_tree().create_timer(0.35).timeout
    if version == position_version and game_ui.visible:
        _computer_move()

func _confirm_resign() -> void:
    if game_over: return
    var dialog := ConfirmationDialog.new()
    dialog.title = "Resign game?"
    dialog.dialog_text = "The opponent will win this game."
    dialog.confirmed.connect(func():
        if game_mode == "tournament": _resign_tournament()
        else: _end_manual_game("Resignation", ("b" if human_color == "w" else "w") if game_mode == "ai" else ("b" if turn == "w" else "w")))
    dialog.confirmed.connect(dialog.queue_free)
    dialog.canceled.connect(dialog.queue_free)
    add_child(dialog)
    dialog.popup_centered()

func _resign_tournament() -> void:
    if game_over: return
    var resigning := tournament_color if game_mode == "tournament" else (human_color if game_mode == "ai" else turn)
    var winner := "b" if resigning == "w" else "w"
    var result := "1–0" if winner == "w" else "0–1"
    if game_mode == "tournament":
        _end_tournament_early(result, "You resigned")
    else:
        _end_manual_game("Resignation", winner)

func _offer_draw() -> void:
    if game_over or game_mode not in ["ai", "tournament"] or _computer_controls_turn(): return
    var evaluation: int = Coach.evaluate(board, _player_color())
    if absi(evaluation) <= 80:
        if game_mode == "tournament": _end_tournament_early("½–½", "Draw agreed")
        else: _end_manual_game("Draw agreed", "")
    else:
        feedback_title.text = "Draw declined"
        feedback_body.text = "The bot's position estimate is outside its draw acceptance range."

func _end_manual_game(reason: String, winner: String) -> void:
    _cancel_drag()
    _clear_premove()
    pending_analysis_move = {}
    want_bot_version = -1
    want_hint_version = -1
    game_over = true
    position_version += 1
    end_reason = reason
    end_winner = winner
    audio.stop_speech()
    audio.play_effect("finish")
    status_label.text = reason
    _refresh()
    _present_result()

func _end_tournament_early(result: String, reason: String) -> void:
    _cancel_drag()
    _clear_premove()
    pending_analysis_move = {}
    want_bot_version = -1
    want_hint_version = -1
    game_over = true
    position_version += 1
    _refresh()
    if is_instance_valid(tournament_view) and tournament_view.report_match(result, history):
        tournament_result_saved = true
        tournament_match_active = false
        _clear_tournament_board()
        status_label.text = reason + " · " + result
        end_reason = "Resignation" if reason == "You resigned" else "Draw agreed"
        end_winner = "w" if result == "1–0" else ("b" if result == "0–1" else "")
        audio.stop_speech()
        audio.play_effect("finish")
        _present_result()

func _save_tournament_result() -> void:
    if game_mode != "tournament" or not game_over or tournament_result_saved: return
    var result := "½–½"
    if end_winner != "":
        result = "1–0" if end_winner == "w" else "0–1"
    elif _all_legal_moves(turn).is_empty() and _in_check(board, turn):
        result = "0–1" if turn == "w" else "1–0"
    if is_instance_valid(tournament_view) and tournament_view.report_match(result, history):
        tournament_result_saved = true
        tournament_match_active = false
        _clear_tournament_board()
        status_label.text = "Tournament result · " + result

func _refresh() -> void:
    _fit_board()
    for child in board_grid.get_children():
        board_grid.remove_child(child)
        child.queue_free()
    var targets: Array = premove_targets if premove_selected.x >= 0 else legal_targets
    var shown_board: Array = board
    if review_start and not history.is_empty():
        shown_board = history[0].before.board
    elif review_index >= 0 and review_index < history.size() - 1:
        shown_board = history[review_index + 1].before.board
    for r in range(8):
        for c in range(8):
            var sq := Button.new()
            sq.custom_minimum_size = Vector2.ZERO
            sq.size_flags_horizontal = Control.SIZE_EXPAND_FILL
            sq.size_flags_vertical = Control.SIZE_EXPAND_FILL
            sq.focus_mode = Control.FOCUS_NONE
            var pos := _display_to_board(Vector2i(r,c))
            var is_light := (r+c)%2 == 0
            var palette: Array = Appearance.THEMES[audio.board_theme]
            var bg := Color(palette[1] if is_light else palette[2])
            var highlighted := false
            var ply := review_index if review_index >= 0 else history.size() - 1
            if ply >= 0 and ply < history.size():
                var last_move: Dictionary = history[ply].move
                if pos == last_move.from or pos == last_move.to:
                    bg = bg.lerp(Color("#f4d65c"), 0.62)
                    highlighted = true
            if pos == selected or pos == premove_selected:
                bg = Color("#f6e05e") if pos == selected else Color("#a38de3")
                highlighted = true
            if _premoves().any(func(m): return pos in [m.from, m.to]):
                bg = bg.lerp(Color("#9467d6"), 0.70)
                highlighted = true
            if shown_board[pos.x][pos.y].to_lower() == "k":
                var king_color := _piece_color(shown_board[pos.x][pos.y])
                if _in_check(shown_board, king_color):
                    bg = bg.lerp(Color("#dc4c4c"), 0.78)
                    highlighted = true
            var style := StyleBoxFlat.new()
            style.bg_color = bg
            style.set_content_margin_all(0)
            for state in ["normal", "hover", "pressed", "disabled", "hover_pressed"]:
                sq.add_theme_stylebox_override(state, style)
            if not highlighted:
                var tile := TextureRect.new()
                tile.texture = tile_textures[0 if is_light else 1]
                tile.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
                tile.mouse_filter = Control.MOUSE_FILTER_IGNORE
                sq.add_child(tile)
                tile.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
            var piece: String = shown_board[pos.x][pos.y]
            if piece != ".":
                var sprite := TextureRect.new()
                sprite.name = "PieceSprite"
                sprite.texture = piece_textures[piece]
                sprite.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
                sprite.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
                sprite.mouse_filter = Control.MOUSE_FILTER_IGNORE
                sq.add_child(sprite)
                sprite.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
                sprite.offset_left = 2
                sprite.offset_top = 2
                sprite.offset_right = -2
                sprite.offset_bottom = -2
                if pos == selected or pos == premove_selected:
                    for side_name in ["left", "top", "right", "bottom"]:
                        sprite.set("offset_" + side_name, -3 if side_name in ["left", "top"] else 3)
            if audio.legal_indicators and pos in targets:
                var marker := Panel.new()
                var marker_style := StyleBoxFlat.new()
                marker_style.set_corner_radius_all(20)
                if shown_board[pos.x][pos.y] != "." or _is_ep_target(pos):
                    marker_style.bg_color = Color.TRANSPARENT
                    marker_style.border_color = Color(0.19, 0.25, 0.11, 0.75)
                    marker_style.set_border_width_all(4)
                else:
                    marker_style.bg_color = Color(0.45,0.26,0.78,0.65) if premove_selected.x >= 0 else Color(0.12, 0.18, 0.08, 0.48)
                marker.add_theme_stylebox_override("panel", marker_style)
                marker.mouse_filter = Control.MOUSE_FILTER_IGNORE
                sq.add_child(marker)
                marker.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
                var capture: bool = shown_board[pos.x][pos.y] != "." or _is_ep_target(pos)
                marker.anchor_left = 0.06 if capture else 0.41
                marker.anchor_top = 0.06 if capture else 0.41
                marker.anchor_right = 0.94 if capture else 0.59
                marker.anchor_bottom = 0.94 if capture else 0.59
                marker.offset_left = 0
                marker.offset_top = 0
                marker.offset_right = 0
                marker.offset_bottom = 0
            var ink := Color("#3b342c") if bg.get_luminance() > 0.45 else Color("#f4e8d4")
            if c == 0:
                var rank_label := _label(str(8-pos.x), 12, ink.to_html(false))
                rank_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
                rank_label.position = Vector2(3, 0)
                sq.add_child(rank_label)
            if r == 7:
                var file_label := _label(FILES[pos.y], 12, ink.to_html(false))
                file_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
                sq.add_child(file_label)
                file_label.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
                file_label.offset_left = -12
                file_label.offset_top = -17
                file_label.offset_right = -2
                file_label.offset_bottom = 0
            sq.mouse_filter = Control.MOUSE_FILTER_IGNORE
            board_grid.add_child(sq)

    _update_captures(shown_board)
    _update_evaluation()
    var badge_ply := review_index if review_index >= 0 else history.size() - 1
    if not review_start and badge_ply >= 0 and badge_ply < history.size() and (postgame_review or review_index >= 0 or audio.live_badges):
        _add_rating_badge(history[badge_ply], badge_ply)
    else:
        badge_button = null
        last_badge_key = ""
    var side_name := "White" if turn == "w" else "Black"
    var moves := _all_legal_moves(turn)
    if game_over:
        pass
    elif moves.is_empty():
        game_over = true
        end_reason = "Checkmate" if _in_check(board, turn) else "Stalemate"
        end_winner = ("b" if turn == "w" else "w") if end_reason == "Checkmate" else ""
        status_label.text = "Checkmate — " + ("Black" if turn == "w" else "White") + " wins." if _in_check(board, turn) else "Draw — stalemate."
    elif _insufficient_material():
        game_over = true
        end_reason = "Insufficient material"
        end_winner = ""
        status_label.text = "Draw — insufficient material."
    elif halfmove_clock >= 100:
        game_over = true
        end_reason = "Fifty-move rule"
        end_winner = ""
        status_label.text = "Draw — 50-move rule."
    elif int(position_counts.get(_position_key(), 0)) >= 3:
        game_over = true
        end_reason = "Threefold repetition"
        end_winner = ""
        status_label.text = "Draw — threefold repetition."
    else:
        status_label.text = side_name + " to move" + (" — CHECK" if _in_check(board, turn) else "")
    _refresh_history()
    review_label.text = "Starting position" if review_start else ("Live position" if review_index < 0 else "Reviewing ply " + str(review_index + 1))
    graph_label.visible = postgame_review
    eval_graph.visible = postgame_review
    if postgame_review: eval_graph.set_history(history, review_index)
    var tournament := game_mode == "tournament"
    opponent_label.text = tournament_opponent + " · FIFU bot" if tournament else (_rated_opponent_name() if game_mode == "ai" else (local_white if pass_play and turn == "b" else local_black))
    player_label.text = home_profile.player + " · " + ("White" if tournament_color == "w" else "Black") if tournament else (home_profile.player + " · White" if game_mode == "ai" else (local_black if pass_play and turn == "b" else local_white))
    result_button.visible = game_over and not result_data.is_empty() and not postgame_review
    review_result_button.visible = postgame_review and not result_data.is_empty()
    mode_button.disabled = tournament
    restart_button.visible = not tournament
    undo_button.visible = not tournament
    return_button.visible = tournament
    resign_button.visible = false
    draw_button.visible = false
    draw_button.disabled = _computer_controls_turn()
    hint_button.disabled = game_over or review_index >= 0 or _computer_controls_turn()
    sidebar_heading.text = "Game Review" if postgame_review else ("Local 1v1" if game_mode == "local" else ("Bot practice" if play_style == "bot" else "Coach"))
    if postgame_review:
        var counts := {}
        for item in history:
            counts[item.grade] = int(counts.get(item.grade, 0)) + 1
        var parts := PackedStringArray()
        for grade in Rating.LABELS:
            if counts.has(grade): parts.append(grade + " " + str(counts[grade]))
        reaction_caption.text = " · ".join(parts)
        reaction_caption.tooltip_text = reaction_caption.text
        for i in range(1, REVIEW_GRADES.size()):
            review_filter.set_item_disabled(i, not counts.has(REVIEW_GRADES[i]))
    else:
        reaction_caption.text = bot_caption
        reaction_caption.tooltip_text = bot_caption
    mode_button.visible = not postgame_review and not home_session
    teacher_picker.visible = not postgame_review and game_mode != "local" and play_style != "bot"
    teacher_intro.visible = not postgame_review and game_mode != "local"
    if play_style == "bot" and game_mode == "ai":
        teacher_intro.text = Catalog.BOTS[bot_index].intro
    elif game_mode == "ai":
        teacher_intro.text = Coach.TEACHERS[teacher_index].intro
    audio_row.visible = not postgame_review and game_mode != "local" and play_style != "bot"
    feedback_body.custom_minimum_size.y = 110 if postgame_review else 70
    history_table.custom_minimum_size.y = 120 if postgame_review else 75
    review_button.visible = not history.is_empty() and (game_over or game_mode != "tournament")
    review_button.text = "Final" if postgame_review else "Review"
    review_filter.visible = postgame_review
    read_button.visible = postgame_review
    hint_button.visible = not postgame_review
    _refresh_feedback()

func _is_ep_target(pos: Vector2i) -> bool:
    return pos == en_passant and selected.x >= 0 and board[selected.x][selected.y].to_lower() == "p"

func _add_rating_badge(item: Dictionary, ply: int) -> void:
    var grade: String = item.grade
    if not Rating.ICONS.has(grade): return
    var display := _display_to_board(item.move.to)
    var cell: Control = board_grid.get_child(display.x * 8 + display.y)
    var button := Button.new()
    badge_button = button
    button.set_meta("ply", ply)
    button.text = Rating.ICONS[grade]
    button.focus_mode = Control.FOCUS_ALL
    button.tooltip_text = Rating.description(grade, item.analysis)


    if button.text == "B":
        button.text = ""
        button.icon = Rating.book_icon()
        button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
        button.vertical_icon_alignment = VERTICAL_ALIGNMENT_CENTER
        button.add_theme_constant_override("h_separation", 0)
    button.add_theme_font_size_override("font_size", 15)
    button.add_theme_constant_override("outline_size", 2)
    button.add_theme_color_override("font_outline_color", Color.WHITE)
    button.add_theme_color_override("font_color", Color.WHITE)
    var style := StyleBoxFlat.new()
    style.bg_color = Color(Rating.COLORS[grade])
    style.border_color = Color(0.13,0.12,0.12,0.8)
    style.set_border_width_all(1)
    style.shadow_color = Color(0,0,0,0.32)
    style.shadow_size = 3
    style.shadow_offset = Vector2(1,2)
    style.set_corner_radius_all(16)
    style.set_content_margin_all(0)
    for state in ["normal", "hover", "pressed", "hover_pressed", "focus"]:
        button.add_theme_stylebox_override(state, style)
    cell.add_child(button)
    button.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
    var badge_size := clampf(board_grid.size.x/8.0*0.38,22,32)
    button.offset_left = -badge_size-1
    button.offset_top = 1
    button.offset_right = -1
    button.offset_bottom = badge_size+1
    button.pressed.connect(func(): _show_badge_detail(item))
    var key := str(position_version) + ":" + str(ply)
    if key != last_badge_key and not audio.reduced_motion and DisplayServer.get_name() != "headless":
        button.pivot_offset = Vector2(badge_size,badge_size)/2
        button.scale = Vector2.ONE*0.78
        button.modulate.a = 0
        var pop := button.create_tween().set_parallel(true).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
        pop.tween_property(button,"modulate:a",1.0,0.16)
        pop.tween_property(button,"scale",Vector2.ONE,0.16)
    last_badge_key = key

# Called once, when a move has just landed on the board.
func _pulse_badge() -> void:
    var ply := history.size() - 1
    if audio.reduced_motion or ply < 0 or not is_instance_valid(badge_button): return
    if int(badge_button.get_meta("ply", -1)) != ply: return
    var pulse := RatingPulse.new()
    pulse.game = self
    pulse.ply = ply
    pulse.color = Color(Rating.COLORS[history[ply].grade])
    add_child(pulse)

func _show_badge_detail(item: Dictionary) -> void:
    var popup := PopupPanel.new()
    var label := Label.new()
    label.text = Rating.description(item.grade, item.analysis)
    label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    label.custom_minimum_size = Vector2(260, 0)
    popup.add_child(label)
    add_child(popup)
    popup.popup_centered(Vector2i(300, 90))
    popup.popup_hide.connect(popup.queue_free)

func _refresh_history() -> void:
    if history_table == null: return
    var selected_ply := -1 if review_start else (review_index if review_index >= 0 else history.size()-1)
    var filter: String = REVIEW_GRADES[review_grade] if postgame_review and review_grade > 0 else ""
    history_table.sync(history, selected_ply, review_index < 0 and not review_start and not postgame_review, filter)


func _display_to_board(square: Vector2i) -> Vector2i:
    if (game_mode != "local" and _player_color() == "b") or (game_mode == "local" and pass_play and turn == "b"):
        return Vector2i(7-square.x, 7-square.y)
    return square

# Board input is handled here so a release outside the original square is received.
func _square_at_viewport(point: Vector2) -> Vector2i:
    if board_grid == null or board_grid.size.x <= 0 or board_grid.size.y <= 0:
        return Vector2i(-1,-1)
    var local: Vector2 = board_grid.get_global_transform_with_canvas().affine_inverse() * point
    if not Rect2(Vector2.ZERO, board_grid.size).has_point(local):
        return Vector2i(-1,-1)
    return _display_to_board(Vector2i(int(local.y * 8 / board_grid.size.y), int(local.x * 8 / board_grid.size.x)))

func _annotation_input(event: InputEvent) -> bool:
    if not event is InputEventMouseButton or game_ui == null or not game_ui.visible or home_active: return false
    var draws: bool = event.button_index == MOUSE_BUTTON_RIGHT or (event.button_index == MOUSE_BUTTON_LEFT and annotate_toggle.button_pressed)
    var pos := _square_at_viewport(event.position)
    if not draws:
        if event.button_index == MOUSE_BUTTON_LEFT and event.pressed and pos.x >= 0: annotations.clear()
        return false
    if event.pressed:
        if pos.x < 0: return false
        _cancel_drag()
        if not queued_premove.is_empty() or premove_selected.x >= 0:
            _clear_premove()
            if not animator.active: _refresh()
            arrow_from = Vector2i(-1,-1)
        else:
            arrow_from = pos
    elif arrow_from.x >= 0:
        if pos.x >= 0:
            var tint := Color("#e8503acc") if event.shift_pressed else (Color("#3a8fe8cc") if event.alt_pressed else Color("#f2a516cc"))
            annotations.toggle(arrow_from, pos, tint)
        arrow_from = Vector2i(-1,-1)
    elif pos.x < 0:
        return false
    get_viewport().set_input_as_handled()
    return true

# Follows the voice where the system reports word boundaries; otherwise the timed reveal stands.
func _on_speech_word(at: int, _utterance: int) -> void:
    if not postgame_review or pages.is_empty(): return
    var spoken: String = feedback_title.text + ". " + full_comment
    var length := preload("res://scripts/chess_speech.gd").normalize(spoken).length()
    var before := feedback_title.text.length() + 2
    for i in range(page): before += pages[i].length() + 1
    var here := int(float(at) / maxi(1, length) * spoken.length()) - before
    while here > pages[page].length() and page < pages.size() - 1:
        here -= pages[page].length() + 1
        page += 1
        _show_page(false)
    if reveal != null: reveal.kill()
    feedback_body.visible_characters = clampi(here + 8, 0, feedback_body.text.length())

func _animate_coach() -> void:
    var coached := play_style == "coach" or postgame_review
    bubble_portrait.get_parent().visible = coached
    var tail_node: Control = bubble_portrait.get_parent().get_parent().get_child(bubble_portrait.get_parent().get_index() - 1)
    tail_node.visible = coached
    if not coached: return
    bubble_portrait.index = teacher_index
    var talking: bool = audio.speech_active()
    speaking_label.text = Coach.TEACHERS[teacher_index].name + ("  ●●●" if talking else "")
    speaking_label.modulate.a = 0.75 + 0.25 * sin(Time.get_ticks_msec() / 150.0) if talking and not audio.reduced_motion else 1.0
    if feedback_body.text == shown_comment: return
    var fresh := feedback_body.text != full_comment
    if fresh:
        full_comment = feedback_body.text
        pages = _paginate(full_comment)
        page = 0
    _show_page(fresh)

func _paginate(text: String, limit: int = 140) -> PackedStringArray:
    var result := PackedStringArray()
    var current := ""
    for word in text.replace("\n", " ").split(" ", false):
        if current != "" and current.length() + word.length() + 1 > limit:
            result.append(current)
            current = ""
        current += word if current == "" else " " + word
    result.append(current)
    return result

func _turn_page(step: int) -> void:
    page = clampi(page + step, 0, pages.size() - 1)
    _show_page(true)

func _show_page(animate: bool) -> void:
    feedback_body.text = pages[page]
    shown_comment = feedback_body.text
    page_row.get_child(0).disabled = page == 0
    page_row.get_child(1).text = "%d / %d" % [page + 1, pages.size()]
    page_row.get_child(2).disabled = page == pages.size() - 1
    if not animate: return
    if audio.reduced_motion:
        feedback_body.visible_ratio = 1.0
        return
    feedback_body.visible_ratio = 0.0
    feedback_body.modulate.a = 0.0
    create_tween().tween_property(feedback_body, "modulate:a", 1.0, 0.25)
    reveal = create_tween()
    reveal.tween_property(feedback_body, "visible_ratio", 1.0, feedback_body.text.length() / 28.0)
    if postgame_review and audio.voice_enabled: _read_review()

func _make_inspectable(control: Control, own: bool = false) -> void:
    control.mouse_filter = Control.MOUSE_FILTER_STOP
    control.focus_mode = Control.FOCUS_ALL
    control.tooltip_text = "View Player Card"
    control.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
    control.gui_input.connect(func(e):
        if e.is_action_pressed("ui_accept") or (e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT):
            control.accept_event()
            _show_player_card(own))

func _show_player_card(own: bool = false) -> void:
    if game_mode == "local" or is_instance_valid(player_card): return
    if own and game_mode != "tournament": return
    _cancel_drag()
    var info := {}
    if own:
        info = tournament_view.own_card_info()
    elif game_mode == "tournament":
        for p in tournament_view.event.players:
            if str(p.name) == tournament_opponent: info = PlayerCard.info_for_player(p)
    else:
        var coached := play_style == "coach"
        info = PlayerCard.info_for(coached, teacher_index if coached else bot_index)
    if info.is_empty(): return
    player_card = PlayerCard.new()
    add_child(player_card)
    player_card.open(info)

func _input(event: InputEvent) -> void:
    if is_instance_valid(player_card): return
    if _annotation_input(event): return
    if event is InputEventKey and game_ui != null and game_ui.visible and _board_key(event):
        get_viewport().set_input_as_handled()
        return
    if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
        if not queued_premove.is_empty() or premove_selected.x >= 0:
            _clear_premove()
            if not animator.active: _refresh()
            get_viewport().set_input_as_handled()
            return
    if event is InputEventScreenTouch:
        if event.pressed and touch_index == -1: touch_index = event.index
        if event.index != touch_index: return
        var mouse := InputEventMouseButton.new()
        mouse.button_index = MOUSE_BUTTON_LEFT
        mouse.pressed = event.pressed
        mouse.position = event.position
        _input(mouse)
        if not event.pressed: touch_index = -1
        return
    if event is InputEventScreenDrag:
        if event.index != touch_index: return
        var motion := InputEventMouseMotion.new()
        motion.position = event.position
        _input(motion)
        return
    if event is InputEventMouse and event.device == -1: return
    if board_grid == null or not is_node_ready() or not game_ui.visible: return
    if _can_premove() and not animator.active:
        _premove_input(event)
        return
    if not pending_analysis_move.is_empty(): return
    if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
        var square := _square_at_viewport(event.position)
        if event.pressed:
            if is_instance_valid(badge_button) and badge_button.get_global_rect().has_point(event.position): return
            if animator.active: return
            if square.x < 0 or game_over or review_index >= 0 or not pending_promotion.is_empty(): return
            if _computer_controls_turn(): return
            board_holder.grab_focus()
            keyboard_visible = false
            keyboard_square = square
            _update_keyboard_marker()
            pointer_square = square
            pointer_start = get_global_transform_with_canvas().affine_inverse() * event.position
            get_viewport().set_input_as_handled()
        elif pointer_square.x >= 0:
            var origin := pointer_square
            var was_drag := drag_active
            var release_center: Vector2 = event.position
            drop_rotation = drag_sprite.rotation if is_instance_valid(drag_sprite) else 0.0
            _cancel_drag()
            if was_drag:
                if square.x >= 0 and square in legal_targets:
                    drop_center = release_center
                    _on_square_pressed(square)
                    if pending_promotion.is_empty(): drop_center = Vector2.INF
                else:
                    var piece: String = board[origin.x][origin.y]
                    selected = Vector2i(-1,-1)
                    legal_targets.clear()
                    _refresh()
                    if audio.drag_animations and not audio.reduced_motion and DisplayServer.get_name() != "headless":
                        animator.return_piece(self, piece, origin, release_center)
            elif square == origin:
                _on_square_pressed(square)
            get_viewport().set_input_as_handled()
    elif event is InputEventMouseMotion and pointer_square.x >= 0:
        var mouse_local: Vector2 = get_global_transform_with_canvas().affine_inverse() * event.position
        if not drag_active and mouse_local.distance_to(pointer_start) > 6:
            var piece: String = board[pointer_square.x][pointer_square.y]
            if piece == "." or _piece_color(piece) != turn:
                pointer_square = Vector2i(-1,-1)
                return
            drag_active = true
            selected = pointer_square
            legal_targets = _legal_moves(board, turn, selected)
            _refresh()
            var display := _display_to_board(selected)
            var cell: Control = board_grid.get_child(display.x * 8 + display.y)
            var original := cell.get_node_or_null("PieceSprite") as TextureRect
            if original != null: original.modulate.a = 0.18
            _create_drag_visual(piece,mouse_local)
        if drag_active and is_instance_valid(drag_sprite):
            drag_sprite.track(mouse_local)
            get_viewport().set_input_as_handled()

func _premove_input(event: InputEvent) -> void:
    if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
        var pos := _square_at_viewport(event.position)
        if event.pressed:
            if is_instance_valid(badge_button) and badge_button.get_global_rect().has_point(event.position): return
            if pos.x < 0: return
            board_holder.grab_focus()
            keyboard_visible = false
            keyboard_square = pos
            _update_keyboard_marker()
            pointer_square = pos
            pointer_start = get_global_transform_with_canvas().affine_inverse() * event.position
            premove_gesture = true
            get_viewport().set_input_as_handled()
        elif premove_gesture:
            var origin := pointer_square
            var dragged := drag_active
            drop_rotation = drag_sprite.rotation if is_instance_valid(drag_sprite) else 0.0
            _cancel_drag()
            if dragged:
                if pos.x >= 0 and pos in premove_targets:
                    _queue_premove(origin,pos)
                else:
                    premove_selected = Vector2i(-1,-1)
                    premove_targets.clear()
                    _refresh()
            elif pos == origin:
                _premove_click(pos)
            get_viewport().set_input_as_handled()
    elif event is InputEventMouseMotion and premove_gesture and pointer_square.x >= 0:
        var point: Vector2 = get_global_transform_with_canvas().affine_inverse() * event.position
        if not drag_active and point.distance_to(pointer_start) > 6:
            var piece: String = board[pointer_square.x][pointer_square.y]
            if _piece_color(piece) != _player_color():
                premove_gesture = false
                pointer_square = Vector2i(-1,-1)
                return
            drag_active = true
            premove_selected = pointer_square
            premove_targets = Premove.targets(self,_player_color(),pointer_square)
            _refresh()
            var cell: Control = board_grid.get_child(_display_to_board(pointer_square).x * 8 + _display_to_board(pointer_square).y)
            var original := cell.get_node_or_null("PieceSprite") as TextureRect
            if original != null: original.modulate.a = 0.18
            _create_drag_visual(piece,point)
        if drag_active and is_instance_valid(drag_sprite):
            drag_sprite.track(point)
            get_viewport().set_input_as_handled()

func _create_drag_visual(piece: String, point: Vector2) -> void:
    var visual = DragVisual.new()
    visual.setup(piece_textures[piece],board_grid.size/8,point,audio.drag_animations and not audio.reduced_motion)
    drag_sprite = visual
    add_child(visual)

func _cancel_drag() -> void:
    premove_gesture = false
    animator.cancel()
    drop_center = Vector2.INF
    pointer_square = Vector2i(-1,-1)
    drag_active = false
    if is_instance_valid(drag_sprite):
        drag_sprite.queue_free()
    drag_sprite = null

func _notification(what: int) -> void:
    if what == NOTIFICATION_WM_WINDOW_FOCUS_OUT and pointer_square.x >= 0:
        _cancel_drag()
        selected = Vector2i(-1,-1)
        legal_targets.clear()
        if is_node_ready(): _refresh()

func _on_square_pressed(pos: Vector2i) -> void:
    if animator.active or game_over or review_index >= 0 or not pending_promotion.is_empty():
        return
    if _computer_controls_turn():
        return
    var piece: String = board[pos.x][pos.y]
    if selected.x == -1:
        if piece != "." and _piece_color(piece) == turn:
            selected = pos
            audio.play_effect("select")
            legal_targets = _legal_moves(board, turn, pos)
            _refresh()
        return
    if pos == selected:
        selected = Vector2i(-1,-1)
        legal_targets.clear()
        _refresh()
        return
    if pos in legal_targets:
        var options := _moves_to_square(selected, pos)
        if options.size() > 1:
            _show_promotion_choice(options)
        elif not options.is_empty():
            _commit_move(options[0])
        return
    if piece != "." and _piece_color(piece) == turn:
        selected = pos
        audio.play_effect("select")
        legal_targets = _legal_moves(board, turn, pos)
    else:
        selected = Vector2i(-1,-1)
        legal_targets.clear()
    _refresh()

func _moves_to_square(from: Vector2i, to: Vector2i) -> Array:
    var found := []
    for m in _legal_move_records(board, turn):
        if m.from == from and m.to == to:
            found.append(m)
    return found

func _show_promotion_choice(options: Array) -> void:
    pending_promotion = options
    var dialog := PopupPanel.new()
    var box := VBoxContainer.new()
    dialog.add_child(box)
    box.add_child(_label("Promote pawn", 18, "#e8eddf"))
    for option in options:
        var button := Button.new()
        button.text = {"q":"Queen","r":"Rook","b":"Bishop","n":"Knight"}[option.promotion]
        button.pressed.connect(_choose_promotion.bind(option, dialog))
        box.add_child(button)
    dialog.popup_hide.connect(func():
        pending_promotion.clear()
        dialog.queue_free()
    )
    add_child(dialog)
    dialog.popup_centered(Vector2i(180, 190))

func _choose_promotion(option: Dictionary, dialog: PopupPanel) -> void:
    dialog.hide()
    pending_promotion.clear()
    _commit_move(option)

func _piece_color(piece: String) -> String:
    if piece == ".":
        return ""
    return "w" if piece == piece.to_upper() else "b"

func _inside(pos: Vector2i) -> bool:
    return pos.x >= 0 and pos.x < 8 and pos.y >= 0 and pos.y < 8

func _pseudo_moves(b: Array, color: String, from: Vector2i, ep: Vector2i, rights: Dictionary) -> Array:
    var result := []
    var piece: String = b[from.x][from.y]
    if piece == "." or _piece_color(piece) != color:
        return result
    var kind := piece.to_lower()
    var forward := -1 if color == "w" else 1
    if kind == "p":
        var one := Vector2i(from.x + forward, from.y)
        if _inside(one) and b[one.x][one.y] == ".":
            result.append(_move_record(from, one))
            var start_row := 6 if color == "w" else 1
            var two := Vector2i(from.x + 2 * forward, from.y)
            if from.x == start_row and b[two.x][two.y] == ".":
                result.append(_move_record(from, two))
        for dc in [-1, 1]:
            var to := Vector2i(from.x + forward, from.y + dc)
            if not _inside(to):
                continue
            if b[to.x][to.y] != "." and _piece_color(b[to.x][to.y]) != color:
                result.append(_move_record(from, to))
            elif to == ep:
                result.append(_move_record(from, to, "", true))
    else:
        var dirs := _directions(kind)
        for d in dirs:
            var to := from + d
            while _inside(to):
                if b[to.x][to.y] == ".":
                    result.append(_move_record(from, to))
                else:
                    if _piece_color(b[to.x][to.y]) != color and b[to.x][to.y].to_lower() != "k":
                        result.append(_move_record(from, to))
                    break
                if kind in ["n", "k"]:
                    break
                to += d

        if kind == "k" and not _in_check(b, color):
            var home_row := 7 if color == "w" else 0
            var king_right := "K" if color == "w" else "k"
            var queen_right := "Q" if color == "w" else "q"
            var enemy := "b" if color == "w" else "w"
            if from == Vector2i(home_row,4):
                if rights.get(king_right,false) and b[home_row][7] == ("R" if color=="w" else "r") and b[home_row][5]=="." and b[home_row][6]==".":
                    if not _square_attacked(b, Vector2i(home_row,5), enemy) and not _square_attacked(b, Vector2i(home_row,6), enemy):
                        result.append(_move_record(from, Vector2i(home_row,6), "", false, true))
                if rights.get(queen_right,false) and b[home_row][0] == ("R" if color=="w" else "r") and b[home_row][1]=="." and b[home_row][2]=="." and b[home_row][3]==".":
                    if not _square_attacked(b, Vector2i(home_row,3), enemy) and not _square_attacked(b, Vector2i(home_row,2), enemy):
                        result.append(_move_record(from, Vector2i(home_row,2), "", false, true))
    if kind == "p":
        var expanded := []
        for m in result:
            if m.to.x == 0 or m.to.x == 7:
                for promo in PROMOTIONS:
                    var copy: Dictionary = m.duplicate()
                    copy.promotion = promo
                    expanded.append(copy)
            else:
                expanded.append(m)
        return expanded
    return result

func _directions(kind: String) -> Array[Vector2i]:
    match kind:
        "n":
            return [Vector2i(-2,-1),Vector2i(-2,1),Vector2i(-1,-2),Vector2i(-1,2),Vector2i(1,-2),Vector2i(1,2),Vector2i(2,-1),Vector2i(2,1)]
        "k":
            return [Vector2i(-1,-1),Vector2i(-1,0),Vector2i(-1,1),Vector2i(0,-1),Vector2i(0,1),Vector2i(1,-1),Vector2i(1,0),Vector2i(1,1)]
        "b":
            return [Vector2i(-1,-1),Vector2i(-1,1),Vector2i(1,-1),Vector2i(1,1)]
        "r":
            return [Vector2i(-1,0),Vector2i(1,0),Vector2i(0,-1),Vector2i(0,1)]
        _:
            return [Vector2i(-1,-1),Vector2i(-1,0),Vector2i(-1,1),Vector2i(0,-1),Vector2i(0,1),Vector2i(1,-1),Vector2i(1,0),Vector2i(1,1)]

func _move_record(from: Vector2i, to: Vector2i, promotion := "", is_ep := false, castle := false) -> Dictionary:
    return {"from":from, "to":to, "promotion":promotion, "en_passant":is_ep, "castle":castle}

func _legal_moves(b: Array, color: String, from: Vector2i) -> Array[Vector2i]:
    var destinations: Array[Vector2i] = []
    for m in _legal_move_records(b, color):
        if m.from == from and not destinations.has(m.to):
            destinations.append(m.to)
    return destinations

func _legal_move_records(b: Array, color: String) -> Array:
    var result := []
    for r in range(8):
        for c in range(8):
            var from := Vector2i(r,c)
            if b[r][c] == "." or _piece_color(b[r][c]) != color:
                continue
            for m in _pseudo_moves(b, color, from, en_passant, castling):
                var state := _apply_to_state(b, m, color, en_passant, castling, halfmove_clock, fullmove_number)
                if not _in_check(state.board, color):
                    result.append(m)
    return result

func _all_legal_moves(color: String) -> Array:
    return _legal_move_records(board, color)

func _apply_to_state(b: Array, m: Dictionary, color: String, ep: Vector2i, rights: Dictionary, half: int, full: int) -> Dictionary:
    var next_board: Array = b.duplicate(true)
    var next_rights: Dictionary = rights.duplicate(true)
    var from: Vector2i = m.from
    var to: Vector2i = m.to
    var piece: String = next_board[from.x][from.y]
    var captured: String = next_board[to.x][to.y]
    next_board[from.x][from.y] = "."
    if m.en_passant:
        next_board[to.x - (-1 if color=="w" else 1)][to.y] = "."
    next_board[to.x][to.y] = piece
    if m.promotion != "":
        next_board[to.x][to.y] = m.promotion.to_upper() if color=="w" else m.promotion
    if m.castle:
        if to.y == 6:
            next_board[to.x][5] = next_board[to.x][7]
            next_board[to.x][7] = "."
        else:
            next_board[to.x][3] = next_board[to.x][0]
            next_board[to.x][0] = "."
    if piece == "K":
        next_rights.K = false
        next_rights.Q = false
    elif piece == "k":
        next_rights.k = false
        next_rights.q = false
    if piece.to_lower() == "r":
        _clear_rook_right(next_rights, from)
    if captured.to_lower() == "r":
        _clear_rook_right(next_rights, to)
    var next_ep := Vector2i(-1,-1)
    if piece.to_lower() == "p" and abs(to.x-from.x) == 2:
        next_ep = Vector2i((to.x+from.x)/2, to.y)
    var next_half := 0 if piece.to_lower()=="p" or captured!="." or m.en_passant else half+1
    var next_full := full + (1 if color=="b" else 0)
    return {"board":next_board, "rights":next_rights, "ep":next_ep, "half":next_half, "full":next_full}

func _clear_rook_right(rights: Dictionary, square: Vector2i) -> void:
    if square == Vector2i(7,7): rights.K = false
    elif square == Vector2i(7,0): rights.Q = false
    elif square == Vector2i(0,7): rights.k = false
    elif square == Vector2i(0,0): rights.q = false

func _commit_move(m: Dictionary) -> void:
    if animator.active: return
    if premove_gesture:
        _cancel_drag()
    if premove_selected.x >= 0:
        premove_selected = Vector2i(-1,-1)
        premove_targets.clear()
    if cached_ranked.is_empty() and DisplayServer.get_name() != "headless":
        pending_analysis_move = m.duplicate(true)
        selected = Vector2i(-1,-1)
        legal_targets.clear()
        _refresh()
        _request_analysis()
        return
    var ranked: Array = cached_ranked if not cached_ranked.is_empty() else Coach.analyze(self, turn)
    var entry: Dictionary = {}
    for candidate in ranked:
        if candidate.move == m:
            entry = candidate
            break
    if entry.is_empty(): return
    var viewing_history := review_index >= 0 or review_start
    var before := _snapshot()
    var san := _san_for_move(m)
    var best_san := _san_for_move(ranked[0].move)
    var previous_san := []
    for item in history: previous_san.append(item.san)
    var grade: String = Rating.classify(entry, ranked, Rating.book_move(previous_san, san))
    if grade in ["Best", "Great"]:
        var sound: bool = Rating.verified_sacrifice(self, entry, turn) if DisplayServer.get_name() == "headless" else m in analysis_result.get("sacrifices", [])
        if sound: grade = "Brilliant"
    var mover := turn
    var state := _apply_to_state(board, m, turn, en_passant, castling, halfmove_clock, fullmove_number)
    board = state.board
    castling = state.rights
    en_passant = state.ep
    halfmove_clock = state.half
    fullmove_number = state.full
    history.append({"before":before, "san":san, "move":m.duplicate(true),
        "grade":grade, "analysis":entry, "ranked":ranked, "best_san":best_san})
    turn = "b" if turn == "w" else "w"
    clock.add_increment(mover)
    position_version += 1
    cached_ranked = []
    analysis_version = -1
    analysis_result = {}
    if not viewing_history: review_index = -1
    last_hint = ""
    selected = Vector2i(-1,-1)
    legal_targets.clear()
    pending_promotion.clear()
    var key := _position_key()
    position_counts[key] = int(position_counts.get(key,0)) + 1
    var start_center := drop_center
    drop_center = Vector2.INF
    _refresh()
    var finish := func(): _after_committed_move(entry, ranked, state, mover, before.board, m)
    if not viewing_history and (audio.drag_animations if start_center.is_finite() else audio.move_animations) and not audio.reduced_motion and DisplayServer.get_name() != "headless":
        animator.play(self, before.board, m, start_center, 0.14 if start_center.is_finite() else 0.19, finish)
    else:
        finish.call()

func _after_committed_move(entry: Dictionary, ranked: Array, state: Dictionary, mover: String, before_board: Array, m: Dictionary) -> void:
    if game_mode == "tournament" and not game_over: _save_tournament_board()
    if game_over and not queued_premove.is_empty():
        _clear_premove()
        _refresh()
    if appearance_dirty:
        appearance_dirty = false
        _refresh()
    _update_evaluation()
    if not game_over: _request_analysis()
    if game_over or entry.check or int(ranked[0].score) - int(entry.score) >= 200:
        audio.stop_speech()
    var effect: String = AudioService.effect_for(m, entry.check, game_over, entry.capture > 0)
    audio.play_effect(effect)
    if not game_over:
        _comment_on_position(position_version, entry, ranked, state, mover, before_board)
    _refresh_feedback()
    _pulse_badge()
    if not game_over and _try_premove(): return
    if game_mode == "tournament" and game_over:
        _save_tournament_result()
    elif _computer_controls_turn() and not game_over:
        _queue_computer()
    if game_over:
        _present_result()

func _san_for_move(m: Dictionary) -> String:
    var piece: String = board[m.from.x][m.from.y]
    var captured: String = board[m.to.x][m.to.y]
    if m.en_passant: captured = "p"
    var text := ""
    if m.castle:
        text = "O-O" if m.to.y == 6 else "O-O-O"
    else:
        var kind := piece.to_upper()
        var capture := captured != "."
        text = "" if kind == "P" else kind
        if kind == "P" and capture:
            text += FILES[m.from.y]
        elif kind != "P":
            var others := []
            for candidate in _all_legal_moves(turn):
                if candidate.to == m.to and candidate.from != m.from and board[candidate.from.x][candidate.from.y] == piece:
                    others.append(candidate.from)
            if not others.is_empty():
                var same_file := false
                var same_rank := false
                for origin in others:
                    if origin.y == m.from.y: same_file = true
                    if origin.x == m.from.x: same_rank = true
                if not same_file:
                    text += FILES[m.from.y]
                elif not same_rank:
                    text += str(8 - m.from.x)
                else:
                    text += _square_name(m.from)
        text += "x" if capture else ""
        text += _square_name(m.to)
        if m.promotion != "":
            text += "=" + m.promotion.to_upper()
    var state := _apply_to_state(board, m, turn, en_passant, castling, halfmove_clock, fullmove_number)
    var enemy := "b" if turn == "w" else "w"
    if _in_check(state.board, enemy):
        text += "#" if _legal_move_records_for_state(state, enemy).is_empty() else "+"
    return text

func _legal_move_records_for_state(state: Dictionary, color: String) -> Array:
    var result := []
    for r in range(8):
        for c in range(8):
            var from := Vector2i(r,c)
            if state.board[r][c] == "." or _piece_color(state.board[r][c]) != color:
                continue
            for m in _pseudo_moves(state.board, color, from, state.ep, state.rights):
                var next := _apply_to_state(state.board, m, color, state.ep, state.rights, state.half, state.full)
                if not _in_check(next.board, color):
                    result.append(m)
    return result

func _square_attacked(b: Array, target: Vector2i, by_color: String) -> bool:
    for r in range(8):
        for c in range(8):
            var p: String = b[r][c]
            if p == "." or _piece_color(p) != by_color:
                continue
            var kind := p.to_lower()
            var dr := target.x-r
            var dc := target.y-c
            if kind == "p":
                var forward := -1 if by_color=="w" else 1
                if dr == forward and abs(dc)==1: return true
            elif kind == "n":
                if abs(dr)*abs(dc)==2: return true
            elif kind == "k":
                if max(abs(dr),abs(dc))==1: return true
            else:
                var diagonal: bool = absi(dr)==absi(dc) and dr!=0
                var straight: bool = (dr==0) != (dc==0)
                if (kind=="b" and not diagonal) or (kind=="r" and not straight) or (kind=="q" and not (diagonal or straight)):
                    continue
                var step := Vector2i(sign(dr),sign(dc))
                var cur := Vector2i(r+step.x,c+step.y)
                var blocked := false
                while cur != target:
                    if b[cur.x][cur.y] != ".":
                        blocked = true
                        break
                    cur += step
                if not blocked:
                    return true
    return false

func _find_king(b: Array, color: String) -> Vector2i:
    var target := "K" if color=="w" else "k"
    for r in range(8):
        for c in range(8):
            if b[r][c] == target:
                return Vector2i(r,c)
    return Vector2i(-1,-1)

func _in_check(b: Array, color: String) -> bool:
    var king := _find_king(b,color)
    if king.x < 0: return false
    return _square_attacked(b, king, "b" if color=="w" else "w")

func _snapshot() -> Dictionary:
    return {"board":board.duplicate(true), "turn":turn, "castling":castling.duplicate(true), "ep":en_passant, "half":halfmove_clock, "full":fullmove_number, "counts":position_counts.duplicate(true), "clock":clock.state()}

func undo_move() -> void:
    _clear_premove()
    pending_analysis_move = {}
    want_bot_version = -1
    want_hint_version = -1
    analysis_version = -1
    analysis_result = {}
    if game_mode == "tournament": return
    _close_result()
    result_data = {}
    result_shown = false
    end_reason = ""
    end_winner = ""
    postgame_review = false
    review_start = false
    audio.stop_speech()
    _cancel_drag()
    position_version += 1
    cached_ranked = []
    review_index = -1
    last_hint = ""
    if history.is_empty():
        return
    var remove_count := 1
    if game_mode == "ai" and turn == human_color and history.size() < 2:
        return
    if game_mode == "ai" and turn == human_color:
        remove_count = 2
    for i in range(remove_count):
        if history.is_empty(): break
        var item: Dictionary = history.pop_back()
        var s: Dictionary = item.before
        board = s.board
        turn = s.turn
        castling = s.castling
        en_passant = s.ep
        halfmove_clock = s.half
        fullmove_number = s.full
        position_counts = s.counts
    game_over = false
    selected = Vector2i(-1,-1)
    legal_targets.clear()
    _refresh()
    _request_analysis()

func _square_name(pos: Vector2i) -> String:
    return FILES[pos.y] + str(8-pos.x)

func _position_key() -> String:
    var rows := ""
    for r in range(8):
        for c in range(8):
            rows += board[r][c]
    var rights := ""
    for k in ["K","Q","k","q"]:
        if castling.get(k,false): rights += k
    var ep_text := "-"
    if en_passant.x >= 0:
        ep_text = _square_name(en_passant)
    return rows + "|" + turn + "|" + rights + "|" + ep_text

func _insufficient_material() -> bool:
    var pieces := []
    for r in range(8):
        for c in range(8):
            var p: String = board[r][c]
            if p != "." and p.to_lower() != "k":
                pieces.append({"kind":p.to_lower(), "color":_piece_color(p), "square":Vector2i(r,c)})
    if pieces.is_empty():
        return true
    if pieces.size() == 1 and pieces[0].kind in ["b","n"]:
        return true
    if pieces.all(func(p): return p.kind == "b"):
        var colors := {}
        for p in pieces:
            colors[(p.square.x+p.square.y)%2] = true
        return colors.size() == 1
    return false

func _clock_label() -> Label:
    var label := _label("", 26, "#f0e6d5")
    var digits := SystemFont.new()
    digits.font_names = PackedStringArray(["Consolas", "monospace"])
    label.add_theme_font_override("font", digits)
    return label

func _process(_delta: float) -> void:
    if top_clock == null: return
    if music_bar != null: music_bar.visible = audio.music_enabled
    teacher_intro.visible = false
    sidebar_heading.visible = false
    _animate_coach()
    top_portrait.modulate.a = 1.0 if game_mode == "ai" and play_style == "coach" else 0.0
    top_portrait.index = teacher_index
    var thinking := not pending_analysis_move.is_empty() and not _computer_controls_turn()
    read_button.visible = false
    var running := not history.is_empty() and not is_instance_valid(leave_dialog) and not game_over and not home_active and game_ui.visible and not thinking
    var before: int = clock.left.get(turn, 0)
    if clock.tick(turn, running): _time_out()
    elif running and before >= 10000 and clock.left.get(turn, 10000) < 10000:
        audio.play_effect("select")
    var low := "b" if game_mode == "local" and pass_play and turn == "b" else "w"
    if game_mode != "local": low = _player_color()
    _paint_clock(bottom_clock, low)
    _paint_clock(top_clock, "b" if low == "w" else "w")

func _paint_clock(label: Label, color: String) -> void:
    label.visible = clock.enabled()
    if not label.visible: return
    var active := color == turn and not game_over
    label.text = ("▶ " if active else "   ") + clock.text(color)
    var tint := "#f0e6d5"
    if clock.left[color] < 10000: tint = "#ff6b5e"
    elif clock.left[color] < 30000: tint = "#ffbf47"
    label.add_theme_color_override("font_color", Color(tint))
    label.modulate.a = 1.0 if active else 0.6

func _time_out() -> void:
    var winner := "b" if turn == "w" else "w"
    var own: Array[String] = []
    var other := 0
    for row in board:
        for piece in row:
            if piece == "." or piece.to_lower() == "k": continue
            if _piece_color(piece) == winner: own.append(piece.to_lower())
            else: other += 1
    var reason := ("White" if turn == "w" else "Black") + " ran out of time"
    # A lone king, or a lone minor against a bare king, cannot force a win on time.
    if own.is_empty() or (own.size() == 1 and own[0] in ["b", "n"] and other == 0):
        winner = ""
        reason += " · insufficient mating material"
    _end_manual_game(reason, winner)
    if game_mode == "tournament": _save_tournament_result()

func _opponent_name() -> String:
    if game_mode == "tournament": return tournament_opponent
    return Coach.TEACHERS[teacher_index].name if play_style == "coach" else Catalog.BOTS[bot_index].name

func _adaptation() -> Array:
    var Adapt := preload("res://scripts/adaptation.gd")
    return Adapt.adjust(_opponent_name(), Adapt.habits(history, _player_color()), _opponent_elo())

# Each side's current aim, carried from move to move.
var plans := {}

# Marks how far each candidate advances the opponent's plan. Bots and beginners have none.
func _mark_plan() -> void:
    var Style := preload("res://scripts/play_style.gd")
    var who: String = Style.key(_opponent_name())
    if not Style.PROFILES.has(who) or _opponent_elo() < 1000: return
    var Plan := preload("res://scripts/plans.gd")
    plans[turn] = Plan.choose(board, turn, Style.PROFILES[who], plans.get(turn, {}), history.size())
    for entry in cached_ranked:
        entry["plan"] = Plan.support(plans[turn].name, board, entry.move, turn)

func _styled(move: Dictionary) -> Dictionary:
    _mark_plan()
    return preload("res://scripts/play_style.gd").pick(_opponent_name(), _opponent_elo(), cached_ranked, move, _adaptation())

func _book_move() -> Dictionary:
    var who := _opponent_name()
    var elo := _opponent_elo()
    var played := []
    for item in history:
        played.append(Stockfish.move_uci(item.move))
    var choices: Array = preload("res://scripts/opening_book.gd").options(who, played, 4 if elo < 1000 else (8 if elo < 1600 else 16))
    if choices.is_empty(): return {}
    var wanted: String = choices[bot_rng.randi_range(0, choices.size() - 1)]
    for candidate in cached_ranked:
        # Drop theory that the local check rates as clearly unsuitable (the Alien sacrifice is deliberate).
        if Stockfish.move_uci(candidate.move) == wanted and (wanted == "g5f7" or int(cached_ranked[0].score) - int(candidate.score) < 250):
            return candidate.move
    return {}

func _computer_move() -> void:
    if game_over or not _computer_controls_turn(): return
    if cached_ranked.is_empty() and DisplayServer.get_name() != "headless":
        want_bot_version = position_version
        _request_analysis()
        return
    if cached_ranked.is_empty():
        cached_ranked = Coach.analyze(self, turn)
    if cached_ranked.is_empty():
        _refresh()
        return
    var book := _book_move()
    if not book.is_empty():
        _commit_move(book)
        return
    if DisplayServer.get_name() != "headless" and Stockfish.executable() == "":
        engine_fallback = true
    if DisplayServer.get_name() != "headless" and engine_failed_version != position_version and Stockfish.executable() != "":
        var elo := _opponent_elo()
        stockfish.request(_engine_snapshot(),elo,position_version)
        return
    # Without Stockfish, weaker opponents still err the believable way.
    var elo_now := _opponent_elo()
    if elo_now < preload("res://scripts/human_error.gd").LIMIT:
        var lines := cached_ranked.map(func(e): return {"move":Stockfish.move_uci(e.move), "score":e.score})
        if _play_choice(str(lines[0].move), lines): return
    if game_mode == "tournament":
        var level := 8
        if is_instance_valid(tournament_view):
            for participant in tournament_view.event.players:
                if participant.name == tournament_opponent:
                    level = Catalog.bot_for_elo(int(participant.strength))
                    break
        var tournament_choice := Catalog.choose_bot(cached_ranked,level,bot_rng)
        if not tournament_choice.is_empty(): _commit_move(_styled(tournament_choice.move))
        return
    if play_style == "bot" and game_mode == "ai":
        var bot_choice := Catalog.choose_bot(cached_ranked,bot_index,bot_rng)
        if not bot_choice.is_empty(): _commit_move(_styled(bot_choice.move))
        return
    var choice: Dictionary = cached_ranked[0]
    var name_: String = _bot_name()
    var best_score := -1000000.0
    for candidate in cached_ranked:
        var score: float = candidate.score
        var meta: Dictionary = Catalog.TEACHER_META[teacher_index]
        match meta.bias:
            "tactics": score += 14 if candidate.check else 0
            "position": score += 12 if candidate.development or candidate.central else 0
            "forcing": score += 10 if candidate.capture > 0 or candidate.check else 0
            "gambit": score += 18 if candidate.offer and candidate.check else 0
            "opening": score += 15 if candidate.development else 0
            "endgame": score += 12 if candidate.piece == "k" and not candidate.exposed else 0
            "calculation": score += 8 if candidate.score == cached_ranked[0].score else 0
        score += bot_rng.randf_range(-float(meta.noise),float(meta.noise))
        if score > best_score:
            best_score = score
            choice = candidate
    # Occasional deliberate inaccuracies give the bot a fallible practice setting.
    if absf(float(cached_ranked[0].score)) < 900 and bot_rng.randf() < float(Catalog.TEACHER_META[teacher_index].noise)/500.0:
        var mistakes: Array = []
        for candidate in cached_ranked:
            var loss: int = int(cached_ranked[0].score) - int(candidate.score)
            if loss >= 100 and loss <= 250:
                mistakes.append(candidate)
        if not mistakes.is_empty():
            choice = mistakes[bot_rng.randi_range(0, mistakes.size() - 1)]
    _commit_move(choice.move)



func _open_home() -> void:
    home_session = true
    home_active = true
    position_version += 1
    want_bot_version = -1
    want_hint_version = -1
    pending_analysis_move = {}
    _cancel_drag()
    _clear_premove()
    _close_result()
    audio.stop_speech()
    game_ui.hide()
    if not is_instance_valid(home_screen):
        home_screen = HomeScreen.new()
        home_screen.profile = home_profile
        home_screen.reduced = audio.reduced_motion
        home_screen.play_requested.connect(_start_home_game)
        home_screen.load_requested.connect(_load_from_home)
        home_screen.settings_requested.connect(_show_audio_settings)
        home_screen.preview_requested.connect(_preview_teacher)
        home_screen.selection_changed.connect(audio.stop_speech)
        home_screen.z_index = 70
        add_child(home_screen)
    home_screen.show()
    home_screen.reset_start()

func _preview_teacher(index: int) -> void:
    audio.stop_speech()
    var ok: bool = audio.speak("Welcome. Let's examine the position and compare our candidate moves.",index,true)
    home_screen.show_notice("Playing voice preview." if ok else "Voice unavailable. Enable voice in Settings and install an English system voice.")

func _start_home_game() -> void:
    if not home_active: return
    home_profile.save_profile()
    audio.stop_speech()
    home_active = false
    home_screen.hide()
    teacher_index = home_profile.teacher
    bot_index = home_profile.bot
    teacher_picker.select(teacher_index)
    teacher_intro.text = Coach.TEACHERS[teacher_index].intro
    if home_profile.mode == 3:
        tournament_from_home = true
        _on_mode_selected(2)
        if is_instance_valid(tournament_view): tournament_view.player_name = home_profile.player
        return
    game_mode = "local" if home_profile.mode == 2 else "ai"
    play_style = ["bot","coach","local"][home_profile.mode]
    local_white = home_profile.player
    local_black = home_profile.opponent
    var black_first: bool = home_profile.color == 1 or (home_profile.color == 2 and bot_rng.randi_range(0,1) == 1)
    if game_mode == "local" and black_first:
        local_white = home_profile.opponent
        local_black = home_profile.player
    pass_play = game_mode == "local" and home_profile.pass_play
    mode_button.select(0 if game_mode == "local" else 1)
    game_ui.show()
    new_game()

func _request_home() -> void:
    if game_mode == "tournament" and tournament_match_active:
        _return_to_tournament()
        _exit_tournament()
        return
    if not game_over and not history.is_empty():
        var dialog := ConfirmationDialog.new()
        dialog.title = "Leave game?"
        leave_dialog = dialog
        dialog.dialog_text = "Are you sure you want to leave?"
        dialog.ok_button_text = "Yes, Leave"
        dialog.confirmed.connect(_open_home)
        dialog.confirmed.connect(dialog.queue_free)
        dialog.canceled.connect(dialog.queue_free)
        add_child(dialog)
        dialog.popup_centered()
    else:
        _open_home()



func _tournament_board_path() -> String:
    if not is_instance_valid(tournament_view): return "user://fifu_board_unavailable.dat"
    return "user://fifu_board_" + str(tournament_view.event.seed_value) + ".dat"

func _save_tournament_board() -> void:
    if DisplayServer.get_name() == "headless" or not is_instance_valid(tournament_view): return
    Archive.save_game(_snapshot(),history,"local",teacher_index,false,"","",_tournament_board_path())

func _clear_tournament_board() -> void:
    tournament_resume = {}
    var path := _tournament_board_path()
    if FileAccess.file_exists(path): DirAccess.remove_absolute(ProjectSettings.globalize_path(path))

func _restore_tournament_board(saved: Dictionary) -> void:
    var snap: Dictionary = saved.snapshot
    clock.setup("30+0")
    clock.restore(snap.get("clock", {}))
    position_version += 1
    _cancel_drag()
    board = snap.board
    turn = snap.turn
    castling = snap.castling
    en_passant = snap.ep
    halfmove_clock = snap.half
    fullmove_number = snap.full
    position_counts = snap.counts
    history = saved.history.duplicate(true)
    game_over = false
    result_shown = false
    cached_ranked = []
    analysis_version = -1
    analysis_result = {}
    review_index = -1
    review_start = false
    postgame_review = false
    tournament_resume = {}
    _refresh()
    _request_analysis()

func _load_from_home() -> void:
    if Archive.read_game().is_empty():
        home_screen.show_notice("The saved game is missing or invalid.")
        return
    home_active = false
    home_screen.hide()
    game_ui.show()
    _load_saved_game()

func _opponent_elo() -> int:
    if game_mode == "tournament" and is_instance_valid(tournament_view):
        for participant in tournament_view.event.players:
            if participant.name == tournament_opponent: return int(participant.strength)
    if play_style == "bot": return int(Catalog.BOTS[bot_index].elo)
    return int(Catalog.TEACHER_META[teacher_index].strength)

func _rated_opponent_name() -> String:
    return _bot_name() + " · " + str(_opponent_elo()) + (" · Bot" if play_style == "bot" else " · Coach") + (" · Local fallback" if engine_fallback or Stockfish.executable().is_empty() else "")

# Applies skill, style and adaptation to scored candidates; false if the move is unknown.
func _play_choice(best: String, lines: Array) -> bool:
    var recapture := Vector2i(-1,-1)
    if not history.is_empty() and history[-1].before.board[history[-1].move.to.x][history[-1].move.to.y] != ".":
        recapture = history[-1].move.to
    var skill: Dictionary = preload("res://scripts/human_error.gd").choose(_opponent_elo(), cached_ranked, lines, best, recapture, bot_rng)
    var chosen: Dictionary = {}
    _mark_plan()
    if skill.mistake:
        # A mistake is played as is; style must not quietly repair it.
        for candidate in cached_ranked:
            if Stockfish.move_uci(candidate.move) == skill.move: chosen = candidate.move
    else:
        chosen = preload("res://scripts/play_style.gd").from_engine(_opponent_name(), _opponent_elo(), cached_ranked, lines, skill.move, _adaptation())
    if not chosen.is_empty():
        _commit_move(chosen)
        return true
    return false

func _on_stockfish_move(version: int, uci: String, lines: Array = []) -> void:
    if version != position_version or not game_ui.visible or game_over or not _computer_controls_turn(): return
    # Opening preferences are legal, fixed replies to common first moves.
    if game_mode == "ai" and play_style == "coach" and history.size() == 1 and uci != "":
        var first := Stockfish.move_uci(history[0].move)
        var preferred: String = Catalog.OPENINGS[teacher_index].get(first,"")
        for alternative in cached_ranked:
            if Stockfish.move_uci(alternative.move) == preferred:
                _commit_move(alternative.move)
                return
    if _play_choice(uci, lines): return
    engine_failed_version = version
    engine_fallback = true
    feedback_title.text = "Engine fallback"
    feedback_body.text = "Stockfish could not return a legal move. Using the local evaluator."
    _computer_move()

func _exit_tree() -> void:
    animator.cancel()
