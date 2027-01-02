extends SceneTree
const Skill = preload("res://scripts/human_error.gd")
const NONE := Vector2i(-1,-1)

func _initialize() -> void:
    call_deferred("run")

func entry(to: Vector2i, extra: Dictionary = {}) -> Dictionary:
    var e := {"move":{"from":Vector2i(6,to.y),"to":to,"promotion":"","castle":false},"score":0,"check":false,"capture":0,
        "development":false,"central":false,"piece":"p","exposed":false,"offer":false,"endgame":false}
    e.merge(extra, true)
    return e

func uci(e: Dictionary) -> String:
    return preload("res://scripts/stockfish_service.gd").move_uci(e.move)

func tally(elo: int, local: Array, lines: Array, recapture: Vector2i = NONE) -> Dictionary:
    var rng := RandomNumberGenerator.new()
    rng.seed = 7
    var result := {"mistakes":0}
    for i in range(2000):
        var out: Dictionary = Skill.choose(elo, local, lines, lines[0].move, recapture, rng)
        result[out.move] = int(result.get(out.move, 0)) + 1
        result.mistakes += int(out.mistake)
    return result

func run() -> void:
    create_timer(30).timeout.connect(func(): quit(1))
    var best := entry(Vector2i(4,4), {"central":true})
    var grab := entry(Vector2i(3,3), {"capture":100,"piece":"n"})
    var wander := entry(Vector2i(6,5), {"piece":"k"})
    var awful := entry(Vector2i(2,0), {"piece":"q","capture":100})
    var local := [best, grab, wander, awful]
    var lines := [{"move":uci(best),"score":40}, {"move":uci(grab),"score":-160},
        {"move":uci(wander),"score":-160}, {"move":uci(awful),"score":-1500}]

    var weak := tally(300, local, lines)
    var club := tally(1100, local, lines)
    assert(weak.mistakes > club.mistakes and club.mistakes > 100, "weaker players err more often")
    assert(weak.mistakes < 1700, "even beginners often find the good move")
    # Mistakes look like something a person would try.
    assert(weak[uci(grab)] > 8 * int(weak.get(uci(wander), 0)))
    # Losses beyond the level's range never happen.
    assert(not club.has(uci(awful)) and not weak.has(uci(awful)))
    # Stockfish's own strength limit handles stronger opponents.
    var strong := tally(1500, local, lines)
    assert(strong.mistakes == 0 and strong[uci(best)] == 2000)
    # Obvious moves are not missed.
    var taken := tally(300, local, lines, best.move.to)
    var recapture := entry(Vector2i(4,4), {"capture":320})
    assert(tally(300, [recapture, grab], lines.slice(0,2), recapture.move.to)[uci(recapture)] == 2000)
    assert(taken.mistakes > 0, "a non-capture is not a recapture")
    var mating := [{"move":uci(best),"score":99999}, {"move":uci(grab),"score":50}]
    assert(tally(600, local, mating)[uci(best)] == 2000, "mate in one")
    var local_mate := [{"move":uci(best),"score":100000}, {"move":uci(grab),"score":50}]
    assert(tally(600, local, local_mate)[uci(best)] == 2000, "backup evaluator's mate score")
    # Longer mates are easy to miss.
    var deep := [{"move":uci(best),"score":99993}, {"move":uci(grab),"score":400}]
    assert(tally(300, local, deep).mistakes > 0)
    # With one good move, errors are likelier than when several are equal.
    var sharp := [{"move":uci(best),"score":40}, {"move":uci(grab),"score":-160}]
    var quiet := [{"move":uci(best),"score":40}, {"move":uci(wander),"score":35}, {"move":uci(awful),"score":30}, {"move":uci(grab),"score":-160}]
    assert(tally(850, local, sharp).mistakes > tally(850, local, quiet).mistakes)
    # A hidden combination is missed more often than a plain good move.
    var hidden := best.duplicate()
    hidden["motifs"] = ["deflection"]
    assert(tally(1100, [hidden, grab, wander, awful], lines).mistakes > tally(1100, local, lines).mistakes + 60)
    # Nothing to choose from.
    var rng := RandomNumberGenerator.new()
    assert(Skill.choose(300, local, [], uci(best), NONE, rng).move == uci(best))
    print("human_error_test PASS")
    quit()
