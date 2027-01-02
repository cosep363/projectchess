extends SceneTree
const Plans = preload("res://scripts/plans.gd")
const Style = preload("res://scripts/play_style.gd")

func _initialize() -> void:
    call_deferred("run")

func board(rows: Array) -> Array:
    var result := []
    for row in rows:
        var line := []
        for ch in row: line.append(ch)
        result.append(line)
    return result

func mv(from: String, to: String) -> Dictionary:
    return {"from":Vector2i(8 - int(from[1]), from.unicode_at(0) - 97), "to":Vector2i(8 - int(to[1]), to.unicode_at(0) - 97), "promotion":""}

func name_of(b: Array, who: String, ply: int = 30, current: Dictionary = {}) -> Dictionary:
    return Plans.choose(b, "w", Style.PROFILES[who], current, ply)

func run() -> void:
    create_timer(30).timeout.connect(func(): quit(1))
    var middle := board(["r.bq.rk.","pppn.ppp","...bpn..","...p....","...P....","..NBPN..","PPP..PPP","R.BQ.RK."])
    var opening := board(["rnbqkbnr","pppp.ppp","....p...","........","....P...","........","PPPP.PPP","RNBQKBNR"])
    var ahead := board(["r.....k.","pp...ppp","...r....","........","........","..N.....","PPP..PPP","R..R..K."])
    var passer := board(["....r.k.","p....ppp","........","...P....","........","........","P....PPP","....R.K."])
    var danger := board(["r...r.k.","ppp..ppp","........","......n.",".......q","........","PPP..PPP","R.BQ.RK."])
    assert(name_of(opening, "Mikhail Tal", 2).name == "centre")
    assert(name_of(middle, "Mikhail Tal").name == "attack")
    assert(name_of(middle, "José Raúl Capablanca").name == "improve")
    assert(name_of(ahead, "José Raúl Capablanca").name == "simplify", "ahead in material: trade down")
    assert(name_of(passer, "Magnus Carlsen").name == "passer")
    assert(name_of(danger, "Anish Giri").name == "defend")

    # A plan is kept while it still makes sense, and dropped when a new game starts.
    var plan := name_of(middle, "Mikhail Tal", 20)
    var later := name_of(middle, "Mikhail Tal", 22, plan)
    assert(later.name == "attack" and later.since == 20)
    assert(name_of(opening, "Mikhail Tal", 0, later).since == 0)
    assert(name_of(danger, "Mikhail Tal", 24, later).name == "defend", "an urgent need breaks the plan")

    assert(Plans.support("attack", middle, mv("f3","g5"), "w") > 0)
    assert(Plans.support("attack", middle, mv("a2","a3"), "w") == 0)
    assert(Plans.support("simplify", ahead, mv("d1","d6"), "w") > 0, "trading rooks")
    assert(Plans.support("passer", passer, mv("d5","d6"), "w") > Plans.support("passer", passer, mv("a2","a3"), "w"))
    assert(Plans.support("centre", opening, mv("d2","d4"), "w") > Plans.support("centre", opening, mv("a2","a4"), "w"))
    assert(Plans.support("defend", danger, mv("c1","f4"), "w") >= 0 and Plans.support("defend", danger, mv("f1","e1"), "w") >= 0)
    assert(Plans.support("improve", middle, mv("c1","d2"), "w") > 0, "develops a blocked bishop")
    assert(Plans.support("queenside", middle, mv("b2","b4"), "w") > 0)

    # A plan move is preferred to a slightly better-scoring move, never to a much better one.
    var quiet := {"move":{"id":1},"score":20,"check":false,"capture":0,"piece":"p","exposed":false,"offer":false}
    var planned := quiet.duplicate()
    planned.merge({"move":{"id":2},"score":8,"plan":2.0}, true)
    assert(Style.pick("Mikhail Tal", 2700, [quiet, planned], quiet.move).id == 2)
    planned.score = -100
    assert(Style.pick("Mikhail Tal", 2700, [quiet, planned], quiet.move).id == 1)
    planned.score = 8
    assert(Style.pick("Strategist", 2700, [quiet, planned], quiet.move).id == 1, "bots keep the engine's move")
    print("plans_test PASS")
    quit()
