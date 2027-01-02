extends SceneTree
const Style = preload("res://scripts/play_style.gd")
const Stockfish = preload("res://scripts/stockfish_service.gd")

func _initialize() -> void:
    call_deferred("run")

func entry(from: Vector2i, to: Vector2i, local_score: int, check: bool) -> Dictionary:
    return {"move":{"from":from,"to":to,"promotion":""},"score":local_score,"check":check,"capture":0,
        "development":false,"central":false,"piece":"p","exposed":false,"offer":false}

func run() -> void:
    create_timer(60).timeout.connect(func(): quit(1))
    # e2e4 is quiet, d2d4 "checks". The local 2-ply score wrongly loves the check.
    var quiet := entry(Vector2i(6,4),Vector2i(4,4),0,false)
    var sharp := entry(Vector2i(6,3),Vector2i(4,3),500,true)
    var local := [sharp, quiet]
    var close := [{"move":"e2e4","score":30},{"move":"d2d4","score":22}]
    var bad := [{"move":"e2e4","score":30},{"move":"d2d4","score":-200}]
    assert(Style.from_engine("Alireza Firouzja",2700,local,close,"e2e4") == sharp.move)
    assert(Style.from_engine("Wesley So",2700,local,close,"e2e4") == quiet.move)
    assert(Style.from_engine("Alireza Firouzja",2700,local,bad,"e2e4") == quiet.move, "deep score must veto")
    assert(Style.from_engine("Alireza Firouzja",2700,local,[],"e2e4") == quiet.move, "no lines: engine move")
    assert(Style.from_engine("Alireza Firouzja",2700,local,close,"a2a3").is_empty(), "unknown move")
    # A forced mate is never traded for style.
    var mate := [{"move":"e2e4","score":99999},{"move":"d2d4","score":99990}]
    assert(Style.from_engine("Alireza Firouzja",2700,local,mate,"e2e4") == quiet.move)

    var snapshot := {"board":[], "turn":"w", "moves":["e2e4","e7e5"]}
    assert(Stockfish.history_command(snapshot) == "position startpos moves e2e4 e7e5")
    assert(Stockfish.history_command({"moves":[]}) == "position startpos")

    var game = load("res://scenes/main.tscn").instantiate()
    root.add_child(game)
    await process_frame
    assert(game._engine_snapshot().moves == [])
    game.history = [{"move":{"from":Vector2i(1,0),"to":Vector2i(0,0),"promotion":"q"}}]
    assert(game._engine_snapshot().moves == ["a7a8q"])

    if not Stockfish.executable().is_empty():
        game.history = []
        # Real positions reached by playing moves, including castling, en passant and promotion.
        for moves in [[], ["e2e4","g8f6","e4e5","d7d5","e5d6","e7d6","g1f3","f8e7","f1c4","e8g8","e1g1"],
                ["h2h4","g7g5","h4g5","g8f6","g5g6","f8g7","g6h7","f6g8","h7g8q"]]:
            game.new_game()
            for uci in moves:
                var found := false
                for m in game._legal_move_records(game.board, game.turn):
                    if Stockfish.move_uci(m) == uci or (uci.length() == 5 and Stockfish.move_uci(m) == uci):
                        game._commit_move(m)
                        found = true
                        break
                assert(found, "test move not legal: " + uci)
            var shot: Dictionary = game._engine_snapshot()
            assert(shot.moves == moves)
            assert(Stockfish.analyse(shot,1500).position == Stockfish.history_command(shot), "engine must replay history")
        # A history that does not match the board falls back to the plain position.
        var wrong: Dictionary = game._engine_snapshot()
        wrong.moves = ["e2e4"]
        assert(Stockfish.analyse(wrong,1500).position == "position fen " + Stockfish.fen(wrong))
        game.new_game()
        for elo in [600,1500,3000]:
            var result: Dictionary = Stockfish.analyse(game._engine_snapshot(), elo)
            assert(result.best != "" and result.lines.size() > 3, "need several candidates at " + str(elo))
            var listed := false
            for line in result.lines:
                if line.move == result.best: listed = true
            print("elo ",elo," best ",result.best," lines ",result.lines.size()," listed ",listed)
        # End to end: worker thread, signal, style choice, move on the board.
        for setup in [[0, 0], [0, 5], [1, 11]]:
            game._open_home()
            game.home_screen._select_mode(setup[0])
            game.home_profile.color = 0
            if setup[0] == 0: game.home_profile.bot = setup[1]
            else: game.home_profile.teacher = setup[1]
            game._start_home_game()
            for m in game._legal_move_records(game.board, "w"):
                if Stockfish.move_uci(m) == "d2d4":
                    game._commit_move(m)
                    break
            # Headless games reply with the local evaluator at once; take that back.
            while game.history.size() > 1:
                var last: Dictionary = game.history.pop_back()
                var state: Dictionary = last.before
                game.board = state.board
                game.turn = state.turn
                game.castling = state.rights
                game.en_passant = state.ep
                game.halfmove_clock = state.half
                game.fullmove_number = state.full
            game.cached_ranked = preload("res://scripts/coach.gd").analyze(game, game.turn)
            assert(game.history.size() == 1 and game.turn == "b")
            game.stockfish.request(game._engine_snapshot(), game._opponent_elo(), game.position_version)
            var waited := 0
            while game.history.size() == 1 and waited < 200:
                await create_timer(0.05).timeout
                waited += 1
            assert(game.history.size() >= 2, "engine move never reached the board")
            if setup[0] == 1:
                assert(Stockfish.move_uci(game.history[1].move) == "g8f6", "coach opening preference lost")
            print("elo end-to-end reply ", Stockfish.move_uci(game.history[1].move))
            game.cached_ranked = preload("res://scripts/coach.gd").analyze(game, game.turn)
            game._mark_plan()
            assert(game.plans.has(game.turn) == (setup[0] == 1), "profiled coaches form plans, bots do not")
            game.plans = {}
    game.queue_free()
    await create_timer(0.3).timeout
    print("move_choice_test PASS")
    quit()
