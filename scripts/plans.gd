extends RefCounted
# A longer-term aim chosen from the position and the player's style, kept across moves.
const KEEP := 2.0

static func _at(r: int, c: int) -> Vector2i:
    return Vector2i(r, c)

static func _look(board: Array, color: String) -> Dictionary:
    var white := color == "w"
    var seen := {"king":Vector2i(7,4), "their_king":Vector2i(0,4), "material":0, "pieces":0, "passers":[],
        "near_their_king":0, "near_king":0, "queenside":0}
    for r in range(8):
        for c in range(8):
            var p: String = board[r][c]
            if p == "k" or p == "K":
                if (p == "K") == white: seen.king = _at(r,c)
                else: seen.their_king = _at(r,c)
    var value := {"p":1, "n":3, "b":3, "r":5, "q":9, "k":0}
    for r in range(8):
        for c in range(8):
            var p: String = board[r][c]
            if p == ".": continue
            var mine := (p == p.to_upper()) == white
            var kind := p.to_lower()
            seen.material += value[kind] if mine else -value[kind]
            if kind in ["k","p"]:
                if kind == "p" and c <= 2: seen.queenside += 1 if mine else -1
                if kind == "p" and mine and _passed(board, _at(r,c), color): seen.passers.append(_at(r,c))
                continue
            seen.pieces += 1
            var target: Vector2i = seen.their_king if mine else seen.king
            # Enemy pieces are counted from further out: a threat is worth noticing early.
            if _distance(_at(r,c), target) <= (3 if mine else 4): seen["near_their_king" if mine else "near_king"] += 1
    return seen

static func _distance(a: Vector2i, b: Vector2i) -> int:
    return maxi(absi(a.x - b.x), absi(a.y - b.y))

static func _passed(board: Array, square: Vector2i, color: String) -> bool:
    var step := -1 if color == "w" else 1
    var enemy := "p" if color == "w" else "P"
    var r := square.x + step
    while r >= 0 and r < 8:
        for c in range(maxi(0, square.y - 1), mini(8, square.y + 2)):
            if board[r][c] == enemy: return false
        r += step
    return true

# profile: [attack, sacrifice, trade, structure, defence, endgame, risk], 1 to 5.
static func scores(board: Array, color: String, profile: Array, ply: int) -> Dictionary:
    var s := _look(board, color)
    var result := {"improve": 1.5 + (profile[3] - 3) * 0.8}
    if ply < 16: result["centre"] = 6.0
    var ending: bool = s.pieces <= 4
    if not ending:
        var opposite: bool = (s.king.y <= 2 and s.their_king.y >= 5) or (s.king.y >= 5 and s.their_king.y <= 2)
        result["attack"] = (profile[0] - 3) * 1.5 + s.near_their_king * 0.4 + (1.5 if opposite else 0.0)
        if s.near_king >= 2: result["defend"] = 2.0 + s.near_king + (profile[4] - 3) * 0.5
        if s.their_king.y >= 5 and s.queenside >= 0: result["queenside"] = (profile[3] - 3) * 0.5 + s.queenside
    result["simplify"] = (profile[5] - 3) * 0.5 + (profile[2] - 3) * 0.5 + (4.0 if s.material >= 2 else -1.0)
    if not s.passers.is_empty(): result["passer"] = 2.0 + (profile[5] - 3) * 0.6 + (2.0 if ending else 0.0)
    return result

static func choose(board: Array, color: String, profile: Array, current: Dictionary, ply: int) -> Dictionary:
    var options := scores(board, color, profile, ply)
    var best := "improve"
    for name in options:
        if options[name] > options.get(best, -INF): best = name
    var held: String = current.get("name", "")
    var urgent := best == "defend" and held != best
    if held != "" and not urgent and ply >= int(current.get("ply", 0)) and options.has(held) and options[held] >= options[best] - KEEP:
        return {"name":held, "since":current.since, "ply":ply}
    return {"name":best, "since":ply, "ply":ply}

# How much a move advances the plan: 0 (not at all) to 2.
static func support(plan: String, board: Array, move: Dictionary, color: String) -> float:
    var from: Vector2i = move.from
    var to: Vector2i = move.to
    var kind: String = str(board[from.x][from.y]).to_lower()
    var taken: String = str(board[to.x][to.y]).to_lower()
    var s := _look(board, color)
    var forward := (from.x - to.x) if color == "w" else (to.x - from.x)
    var home := 7 if color == "w" else 0
    var central := to.x in [2,3,4,5] and to.y in [2,3,4,5]
    match plan:
        "attack":
            var value := 0.0
            if kind in ["n","b","r","q"] and _distance(to, s.their_king) < _distance(from, s.their_king) and _distance(to, s.their_king) <= 3: value += 1.5
            if kind == "p" and forward > 0 and absi(to.y - s.their_king.y) <= 1 and absi(to.y - s.king.y) > 1: value += 1.0
            if kind == "r" and absi(to.y - s.their_king.y) <= 1 and from.y != to.y: value += 1.0
            return minf(value, 2.0)
        "defend":
            var value := 0.0
            if kind != "k" and _distance(to, s.king) <= 2 and _distance(from, s.king) > _distance(to, s.king): value += 1.5
            if taken != "." and _distance(to, s.king) <= 3: value += 2.0
            return minf(value, 2.0)
        "simplify":
            if taken != "." and taken != "p": return 2.0
            if kind == "k" and s.pieces <= 4 and central: return 1.0
            return 0.0
        "passer":
            if s.passers.has(from) and kind == "p": return 2.0
            for passer in s.passers:
                if kind == "r" and to.y == passer.y and (to.x - passer.x) * (1 if color == "w" else -1) > 0: return 1.5
                if kind == "k" and _distance(to, passer) < _distance(from, passer): return 1.0
            return 0.0
        "queenside":
            if kind == "p" and to.y <= 2 and forward > 0: return 1.5
            if kind in ["r","q"] and to.y <= 2 and from.y > 2: return 1.5
            return 0.0
        "centre":
            if kind == "p" and to.y in [3,4] and to.x in [3,4]: return 2.0
            if kind == "p" and to.y == 2 and central: return 1.0
            if kind in ["n","b"] and from.x == home: return 1.0
            return 0.0
        "improve":
            if kind in ["n","b"] and from.x == home: return 1.5
            if kind == "n" and central and forward > 0: return 1.0
            if kind == "r" and from.y != to.y and _open(board, to.y, color): return 1.5
            return 0.0
    return 0.0

static func _open(board: Array, column: int, color: String) -> bool:
    var own := "P" if color == "w" else "p"
    for r in range(8):
        if board[r][column] == own: return false
    return true
