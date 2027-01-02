extends RefCounted
# Believable mistakes for opponents below Stockfish's own strength limiter.
# A mistake is a natural-looking move that misses something, never any legal move at random.
const Stockfish = preload("res://scripts/stockfish_service.gd")
const LIMIT := 1320
# rating: [chance of a mistake, largest loss in centipawns]
const LEVELS := [[300,0.55,900], [600,0.40,500], [850,0.30,350], [1100,0.20,250], [1320,0.14,200]]
const SMALLEST := 80

static func level(elo: int) -> Array:
    for i in range(1, LEVELS.size()):
        if elo <= LEVELS[i][0]:
            var t := clampf(float(elo - LEVELS[i-1][0]) / (LEVELS[i][0] - LEVELS[i-1][0]), 0.0, 1.0)
            return [lerpf(LEVELS[i-1][1], LEVELS[i][1], t), lerpf(LEVELS[i-1][2], LEVELS[i][2], t)]
    return [LEVELS[-1][1], float(LEVELS[-1][2])]

# How likely a person is to want to play the move before calculating it.
static func appeal(e: Dictionary, elo: int) -> float:
    var weight := 0.3
    if e.check or e.capture > 0: weight = 3.0
    elif e.development or e.move.get("castle", false): weight = 2.0
    elif e.central: weight = 1.5
    if e.piece == "k" and not e.move.get("castle", false) and not e.get("endgame", false): weight *= 0.1
    if e.piece == "n" and e.move.to.y in [0,7]: weight *= 0.3
    if e.offer and elo >= 850: weight *= 0.4
    return weight

static func _weighted(moves: Array, weights: Array, rng: RandomNumberGenerator) -> String:
    var total := 0.0
    for w in weights: total += w
    var pick := rng.randf() * total
    for i in range(moves.size()):
        pick -= weights[i]
        if pick <= 0: return moves[i]
    return moves[0]

# lines: [{move: uci, score: centipawns}]. recapture: square the opponent just captured on, or (-1,-1).
static func choose(elo: int, local: Array, lines: Array, best: String, recapture: Vector2i, rng: RandomNumberGenerator) -> Dictionary:
    var plain := {"move":best, "mistake":false}
    if elo >= LIMIT or lines.size() < 2: return plain
    var features := {}
    for e in local: features[Stockfish.move_uci(e.move)] = e
    var ordered := lines.filter(func(line): return features.has(line.move))
    if ordered.size() < 2: return plain
    ordered.sort_custom(func(a,b): return a.score > b.score)
    var top: Dictionary = ordered[0]
    var first: Dictionary = features[top.move]
    if top.score >= 99999 and elo >= 600: return {"move":top.move, "mistake":false}
    if first.move.to == recapture and first.capture > 0: return {"move":top.move, "mistake":false}

    var settings := level(elo)
    var losses: Array = []
    # A mate counts as a large but finite lead, so a longer one can still be overlooked.
    var mate := 1000
    for line in ordered:
        if absi(line.score) < 90000: mate = maxi(mate, line.score + 200)
    var value := func(score: int) -> int:
        if score > 90000: return mate
        return -2000 if score < -90000 else score
    for line in ordered: losses.append(maxi(0, value.call(top.score) - value.call(line.score)))
    var chance: float = settings[0]
    # Combinations are what weaker players miss; simple forks less often than quieter ideas.
    var ideas: Array = first.get("motifs", [])
    if ideas.any(func(i): return i in ["discovered","deflection","decoy","zwischenzug","skewer"]): chance *= 1.4
    elif ideas.any(func(i): return i in ["fork","pin","double"]): chance *= 1.15
    if losses[1] > 150: chance *= 1.3
    elif losses.filter(func(loss): return loss <= 30).size() >= 3: chance *= 0.8

    var wrong: Array = []
    var wrong_weights: Array = []
    for i in range(ordered.size()):
        if losses[i] >= SMALLEST and losses[i] <= settings[1]:
            wrong.append(ordered[i].move)
            wrong_weights.append(appeal(features[ordered[i].move], elo))
    if not wrong.is_empty() and rng.randf() < chance:
        return {"move":_weighted(wrong, wrong_weights, rng), "mistake":true}

    var good: Array = []
    var good_weights: Array = []
    var reach := 120 if elo < 600 else 60
    for i in range(ordered.size()):
        if losses[i] <= reach:
            good.append(ordered[i].move)
            good_weights.append(exp(-losses[i] / 40.0))
    return {"move":_weighted(good, good_weights, rng), "mistake":false}
