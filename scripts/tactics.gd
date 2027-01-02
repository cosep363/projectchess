extends RefCounted
# Names the tactical ideas in a move: fork, pin, skewer, discovered, double,
# deflection, decoy, zwischenzug, defence. Static patterns, not a full calculation.
const Evaluation = preload("res://scripts/evaluation.gd")
const WORTH := {"p":1, "n":3, "b":3, "r":5, "q":9, "k":100}
const LINES := {"b":[Vector2i(1,1),Vector2i(1,-1),Vector2i(-1,1),Vector2i(-1,-1)],
    "r":[Vector2i(1,0),Vector2i(-1,0),Vector2i(0,1),Vector2i(0,-1)]}

static func _inside(s: Vector2i) -> bool:
    return s.x >= 0 and s.x < 8 and s.y >= 0 and s.y < 8

static func _mine(piece: String, color: String) -> bool:
    return piece != "." and (piece == piece.to_upper()) == (color == "w")

static func _rays(kind: String) -> Array:
    if kind == "q": return LINES.b + LINES.r
    return LINES.get(kind, [])

# Squares the piece on "from" attacks.
static func attacks(board: Array, from: Vector2i) -> Array:
    var piece: String = board[from.x][from.y]
    var kind := piece.to_lower()
    var result: Array = []
    if kind == "p":
        var step := -1 if piece == "P" else 1
        for side in [-1,1]:
            if _inside(from + Vector2i(step, side)): result.append(from + Vector2i(step, side))
    elif kind == "n" or kind == "k":
        for dr in range(-2,3):
            for dc in range(-2,3):
                var fits := absi(dr * dc) == 2 if kind == "n" else maxi(absi(dr), absi(dc)) == 1
                if fits and _inside(from + Vector2i(dr,dc)): result.append(from + Vector2i(dr,dc))
    else:
        for ray in _rays(kind):
            var at: Vector2i = from + ray
            while _inside(at):
                result.append(at)
                if board[at.x][at.y] != ".": break
                at += ray
    return result

# Every piece of "color" attacking the square, found by looking outward from it.
static func attackers(board: Array, target: Vector2i, color: String) -> Array:
    var result: Array = []
    var white := color == "w"
    var pawn_row := target.x + (1 if white else -1)
    if pawn_row >= 0 and pawn_row < 8:
        for c in [target.y - 1, target.y + 1]:
            if c >= 0 and c < 8 and board[pawn_row][c] == ("P" if white else "p"): result.append(Vector2i(pawn_row, c))
    for step in Evaluation.KNIGHT:
        var at: Vector2i = target + step
        if _inside(at) and board[at.x][at.y] == ("N" if white else "n"): result.append(at)
    for step in LINES.b + LINES.r:
        var diagonal: bool = step.x != 0 and step.y != 0
        var at: Vector2i = target + step
        var first := true
        while _inside(at):
            var p: String = board[at.x][at.y]
            if p != ".":
                if (p == p.to_upper()) == white:
                    var kind := p.to_lower()
                    if kind == "q" or kind == ("b" if diagonal else "r") or (kind == "k" and first): result.append(at)
                break
            at += step
            first = false
    return result

# Enemy pieces worth attacking from "from": the king, something bigger, or something loose.
static func _targets(board: Array, from: Vector2i, color: String) -> Array:
    var enemy := "b" if color == "w" else "w"
    var value: int = WORTH[str(board[from.x][from.y]).to_lower()]
    var result: Array = []
    for s in attacks(board, from):
        var p: String = board[s.x][s.y]
        if not _mine(p, enemy): continue
        var kind := p.to_lower()
        if kind == "k" or (kind != "p" and (WORTH[kind] > value or attackers(board, s, enemy).is_empty())):
            result.append(s)
    return result

static func apply(board: Array, move: Dictionary) -> Array:
    var after := board.duplicate(true)
    var piece: String = after[move.from.x][move.from.y]
    if move.get("en_passant", false): after[move.from.x][move.to.y] = "."
    if piece.to_lower() == "k" and absi(move.to.y - move.from.y) == 2:
        var corner: int = 7 if move.to.y > move.from.y else 0
        after[move.from.x][(move.from.y + move.to.y) / 2] = after[move.from.x][corner]
        after[move.from.x][corner] = "."
    var promotion: String = move.get("promotion", "")
    if promotion != "": piece = promotion.to_upper() if piece == piece.to_upper() else promotion
    after[move.to.x][move.to.y] = piece
    after[move.from.x][move.from.y] = "."
    return after

static func _aligned(a: Vector2i, b: Vector2i) -> bool:
    return a.x == b.x or a.y == b.y or absi(a.x - b.x) == absi(a.y - b.y)

static func _loose_count(board: Array, color: String) -> int:
    var enemy := "b" if color == "w" else "w"
    var count := 0
    for r in range(8):
        for c in range(8):
            var p: String = board[r][c]
            if _mine(p, color) and not p.to_lower() in ["p","k"] and Evaluation.exchange(board, Vector2i(r,c), enemy) > 0:
                count += 1
    return count

# "last" is the square the opponent just captured on, or (-1,-1).
# loose_before: _loose_count of the position, if the caller already has it.
static func detect(board: Array, move: Dictionary, color: String, last: Vector2i = Vector2i(-1,-1), loose_before: int = -1) -> Array:
    var enemy := "b" if color == "w" else "w"
    var after := apply(board, move)
    var to: Vector2i = move.to
    var piece: String = after[to.x][to.y]
    var kind := piece.to_lower()
    var taken: String = board[to.x][to.y]
    var result: Array = []
    var direct := _targets(after, to, color)
    var en_prise := Evaluation.exchange(after, to, enemy)
    var safe := en_prise == 0
    if direct.size() >= 2 and safe: result.append("fork")

    # Pins and skewers along the moved slider's lines.
    for ray in _rays(kind):
        var line: Array = []
        var at: Vector2i = to + ray
        while _inside(at) and line.size() < 2:
            if after[at.x][at.y] != ".":
                if not _mine(after[at.x][at.y], enemy): break
                line.append(str(after[at.x][at.y]).to_lower())
            at += ray
        if line.size() < 2 or not safe: continue
        if line[0] != "k" and line[1] != "p" and WORTH[line[1]] > WORTH[line[0]]:
            if not result.has("pin"): result.append("pin")
        elif line[1] != "p" and WORTH[line[0]] > WORTH[line[1]] and (line[0] == "k" or WORTH[line[0]] > WORTH[kind]):
            if not result.has("skewer"): result.append("skewer")

    # Lines opened for our other pieces.
    var discovered: Array = []
    for r in range(8):
        for c in range(8):
            var s := Vector2i(r,c)
            if s == to or not _mine(after[r][c], color) or not str(after[r][c]).to_lower() in ["b","r","q"]: continue
            if board[r][c] != after[r][c]: continue
            # Only a piece lined up with a vacated square can have gained a line.
            if not _aligned(s, move.from) and not (move.get("en_passant", false) and _aligned(s, Vector2i(move.from.x, move.to.y))): continue
            var before := _targets(board, s, color)
            for t in _targets(after, s, color):
                if not t in before: discovered.append(t)
    if not discovered.is_empty():
        result.append("discovered")
        if not direct.is_empty() and discovered.any(func(t): return not t in direct or str(after[t.x][t.y]).to_lower() == "k"):
            result.append("double")

    var recapturers := attackers(after, to, enemy)
    # The only piece that can take back is also the only guard of something else we attack.
    if taken != "." and recapturers.size() >= 1:
        var guard: Vector2i = recapturers[0]
        for s in recapturers:
            if WORTH[str(after[s.x][s.y]).to_lower()] < WORTH[str(after[guard.x][guard.y]).to_lower()]: guard = s
        for r in range(8):
            for c in range(8):
                var other := Vector2i(r,c)
                var p: String = after[r][c]
                if other == to or other == guard or not _mine(p, enemy) or p.to_lower() in ["p","k"]: continue
                if attackers(after, other, color).is_empty(): continue
                if attackers(after, other, enemy) == [guard] and not result.has("deflection"): result.append("deflection")

    # An offer that drags the king or queen onto a square where we then fork or skewer it.
    if en_prise > 0 and recapturers.size() == 1:
        var lured: Vector2i = recapturers[0]
        if str(after[lured.x][lured.y]).to_lower() in ["k","q"]:
            var taking := apply(after, {"from":lured, "to":to, "promotion":""})
            for r in range(8):
                for c in range(8):
                    if not _mine(taking[r][c], color) or result.has("decoy"): continue
                    var from := Vector2i(r,c)
                    for s in attacks(taking, from):
                        if _mine(taking[s.x][s.y], color): continue
                        var next := apply(taking, {"from":from, "to":s, "promotion":""})
                        var hit := _targets(next, s, color)
                        if hit.size() >= 2 and to in hit and Evaluation.exchange(next, s, enemy) == 0:
                            result.append("decoy")
                            break

    # A forcing move played before taking back.
    if last.x >= 0 and to != last and _mine(board[last.x][last.y], enemy) and not attackers(after, last, color).is_empty():
        var lost: int = WORTH[str(board[last.x][last.y]).to_lower()]
        var check := direct.any(func(t): return str(after[t.x][t.y]).to_lower() == "k")
        if check or direct.any(func(t): return WORTH[str(after[t.x][t.y]).to_lower()] >= lost):
            result.append("zwischenzug")

    if result.is_empty():
        var before := loose_before if loose_before >= 0 else _loose_count(board, color)
        if before > 0 and before > _loose_count(after, color): result.append("defence")
    return result
