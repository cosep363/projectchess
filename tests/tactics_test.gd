extends SceneTree
const Tactics = preload("res://scripts/tactics.gd")
const Eval = preload("res://scripts/evaluation.gd")

func _initialize() -> void:
    call_deferred("run")

func board(rows: Array) -> Array:
    var result := []
    for row in rows:
        var line := []
        for ch in row: line.append(ch)
        result.append(line)
    return result

func sq(name: String) -> Vector2i:
    return Vector2i(8 - int(name[1]), name.unicode_at(0) - 97)

func found(rows: Array, from: String, to: String, last := Vector2i(-1,-1)) -> Array:
    return Tactics.detect(board(rows), {"from":sq(from),"to":sq(to),"promotion":"","en_passant":false}, "w", last)

func run() -> void:
    create_timer(30).timeout.connect(func(): quit(1))
    # Knight to c7 hits king and rook.
    assert(found(["r...k...","........","........",".N......","........","........","........","....K..."], "b5","c7").has("fork"))
    # Bishop to b5 pins the c6 knight to the king.
    assert(found(["....k...","........","..n.....","........","........","........","........","....KB.."], "f1","b5").has("pin"))
    # Rook check on e1 file skewers king to queen behind.
    assert(found(["....q...","........","....k...","........","........","........","........","R....K.."], "a1","e1").has("skewer"))
    # Moving the knight uncovers the rook against the queen.
    assert(found(["...q...k","........","........","........","...N....","........","........","...R..K."], "d4","b3").has("discovered"))
    # Discovered check while the knight also attacks the rook: a double attack.
    var double := found(["....k...","........","........",".......r","....N...","........","........","....R.K."], "e4","f6")
    assert(double.has("discovered") and double.has("double"))
    # Capturing on d5 forces the e6 pawn away from guarding the f5 bishop... the defender is overloaded.
    assert(found(["....k...","........","....p...","...p.b..","........","..N.....","........","...QKR.."], "c3","d5").has("deflection"))
    # Rook offers itself on h8; the king is dragged to where Nxf7 forks it and the queen.
    assert(found(["...q..k.",".....p..","........","....N...","........","........","........","....K..R"], "h1","h8").has("decoy"))
    # Instead of recapturing on d5 at once, check first.
    assert(found(["....k...","........","........","...b....","........","........","....B...","...RK..."], "e2","b5", sq("d5")).has("zwischenzug"))
    assert(not found(["....k...","........","........","...b....","........","........","....B...","...RK..."], "d1","d5", sq("d5")).has("zwischenzug"))
    # A quiet move has no tactic; moving an attacked piece away is a defence.
    assert(found(["....k...","........","........","........","........","........","P.......","....K..."], "a2","a3").is_empty())
    assert(found(["....k...","........","........","...r....","........","........","........","...N...K"], "d1","e3").has("defence"))

    # Positional factors, each compared with an otherwise identical position.
    var worse := func(a: Array, b: Array, by: int = 1) -> bool:
        return Eval.evaluate(board(a), "w") >= Eval.evaluate(board(b), "w") + by
    # Supported knight outpost against the same knight that a pawn can chase.
    assert(worse.call(["....k...","pp......","........","...N....","....P...","........","PP......","....K..."],
        ["....k...","pp..p...","........","...N....","....P...","........","PP......","....K..."], 0) )
    assert(Eval.mobility(board(["....k...","........","........","........","........","........","........","..B.K..."]), sq("c1")) >
        Eval.mobility(board(["....k...","........","........","........","........","........",".P.P....","..B.K..."]), sq("c1")))
    assert(Eval.is_outpost(board(["....k...","pp......","........","...N....","....P...","........","PP......","....K..."]), sq("d5")))
    assert(not Eval.is_outpost(board(["....k...","pp..p...","........","...N....","....P...","........","PP......","....K..."]), sq("d5")))
    # Rooks that see each other; a rook behind its passed pawn.
    assert(worse.call(["....k...","........","........","...P....","........","........","........","...RK..."],
        ["....k...","........","........","...P....","........","........","........",".R..K..."], 15))
    assert(Eval.evaluate(board(["rnbqkbnr","pppppppp","........","........","........","........","PPPPPPPP","RNBQKBNR"]), "w") == 0)
    var Coach := preload("res://scripts/coach.gd")
    var Style := preload("res://scripts/play_style.gd")
    var quiet := {"move":{"id":1},"score":20,"check":false,"capture":0,"piece":"p","exposed":false,"offer":false}
    var tactical := quiet.duplicate()
    tactical.merge({"move":{"id":2},"score":8,"motifs":["fork"]}, true)
    assert(Style.pick("Mikhail Tal", 2700, [quiet, tactical], quiet.move).id == 2)
    assert(Style.pick("Anish Giri", 2700, [quiet, tactical], quiet.move).id == 1)
    var game = load("res://scenes/main.tscn").instantiate()
    root.add_child(game)
    await process_frame
    game.new_game()
    var ranked: Array = Coach.analyze(game, "w")
    assert(ranked.all(func(e): return e.motifs is Array))
    var shown: Dictionary = ranked[0].duplicate()
    shown.motifs = ["fork"]
    assert(Coach.detailed(shown, ranked, 0, "Nc3", "Nc3").contains("forks"))
    game.queue_free()
    await create_timer(0.3).timeout
    print("tactics_test PASS")
    quit()
