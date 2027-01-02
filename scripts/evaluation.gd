extends RefCounted
# Backup evaluation, used for grading, the evaluation bar and when Stockfish is missing.
# Scores are centipawns from the given side's point of view.
const VALUES := {"p":100, "n":320, "b":330, "r":500, "q":900, "k":0}
const PHASE := {"n":1, "b":1, "r":2, "q":4}
const PASSED := [0,5,10,20,35,60,100,0]

const KNIGHT := [Vector2i(1,2),Vector2i(2,1),Vector2i(2,-1),Vector2i(1,-2),Vector2i(-1,-2),Vector2i(-2,-1),Vector2i(-2,1),Vector2i(-1,2)]
const DIAGONAL := [Vector2i(1,1),Vector2i(1,-1),Vector2i(-1,1),Vector2i(-1,-1)]
const STRAIGHT := [Vector2i(1,0),Vector2i(-1,0),Vector2i(0,1),Vector2i(0,-1)]
# kind: [usual number of moves, centipawns per move above or below it]
const MOBILITY := {"n":[4,3], "b":[6,3], "r":[7,2], "q":[13,1]}

# Squares a piece can go to; "zone" collects whether it bears on the given king.
static func mobility(b: Array, from: Vector2i, king := Vector2i(-9,-9), zone := []) -> int:
    var piece: String = b[from.x][from.y]
    var white := piece == piece.to_upper()
    var kind := piece.to_lower()
    var count := 0
    var steps: Array = KNIGHT if kind == "n" else (DIAGONAL if kind == "b" else (STRAIGHT if kind == "r" else DIAGONAL + STRAIGHT))
    for step in steps:
        var at: Vector2i = from + step
        while at.x >= 0 and at.x < 8 and at.y >= 0 and at.y < 8:
            var there: String = b[at.x][at.y]
            if there == "." or (there == there.to_upper()) != white:
                count += 1
                if absi(at.x - king.x) <= 1 and absi(at.y - king.y) <= 1: zone.append(from)
            if kind == "n" or there != ".": break
            at += step
    return count

# Defended by a pawn, in the enemy half, and no enemy pawn can ever chase the piece away.
static func is_outpost(b: Array, s: Vector2i) -> bool:
    var piece: String = b[s.x][s.y]
    var white := piece == piece.to_upper()
    var rank := 7 - s.x if white else s.x
    if rank < 3 or rank > 5: return false
    var behind := s.x + (1 if white else -1)
    var own := "P" if white else "p"
    var enemy := "p" if white else "P"
    var supported := false
    for column in [s.y - 1, s.y + 1]:
        if column < 0 or column > 7: continue
        if b[behind][column] == own: supported = true
        var r := s.x - (1 if white else -1)
        while r >= 0 and r < 8:
            if b[r][column] == enemy: return false
            r -= 1 if white else -1
    return supported

static func evaluate(b: Array, color: String) -> int:
    # Pawns per file (padded on both sides) with their ranks counted from their own side.
    var pawns := [[[],[],[],[],[],[],[],[],[],[]], [[],[],[],[],[],[],[],[],[],[]]]
    var phase := 0
    var minors := 0
    var mating := 0
    for r in range(8):
        for c in range(8):
            var p: String = b[r][c]
            if p == ".": continue
            var kind := p.to_lower()
            phase += PHASE.get(kind, 0)
            if kind in ["n","b"]: minors += 1
            elif kind != "k": mating += 1
            if kind == "p":
                var side := 0 if p == "P" else 1
                pawns[side][c+1].append(7-r if side == 0 else r)
    if mating == 0 and minors <= 1: return 0
    var middle := minf(phase / 24.0, 1.0)
    var total := 0
    var bishops := [0,0]
    var kings := [Vector2i(-9,-9), Vector2i(-9,-9)]
    var pieces := [[], []]
    for r in range(8):
        for c in range(8):
            var p: String = b[r][c]
            if p == "K": kings[0] = Vector2i(r,c)
            elif p == "k": kings[1] = Vector2i(r,c)
    for r in range(8):
        for c in range(8):
            var p: String = b[r][c]
            if p == ".": continue
            var side := 0 if p == p.to_upper() else 1
            var kind := p.to_lower()
            var rank := 7-r if side == 0 else r
            var center := 7 - (absi(2*c-7) + absi(2*r-7)) / 2
            var own: Array = pawns[side]
            var other: Array = pawns[1-side]
            var value: int = VALUES[kind]
            if MOBILITY.has(kind):
                var zone: Array = []
                value += (mobility(b, Vector2i(r,c), kings[1-side], zone) - MOBILITY[kind][0]) * MOBILITY[kind][1]
                if not zone.is_empty(): pieces[side].append(Vector2i(r,c))
            if kind in ["n","b"] and is_outpost(b, Vector2i(r,c)): value += 25 if kind == "n" else 15
            match kind:
                "p":
                    var central := c >= 2 and c <= 5
                    # Wing pawns gain from advancing mainly in the ending.
                    value += int((rank-1) * (6.0 if central else 6.0 - middle * 4.0)) + (center * 3 if central else 0)
                    if own[c].is_empty() and own[c+2].is_empty(): value -= 15
                    if own[c+1].any(func(other_rank): return other_rank < rank): value -= 15
                    var passed := true
                    for file in [c, c+1, c+2]:
                        for their_rank in other[file]:
                            if 7 - their_rank > rank: passed = false
                    if passed:
                        value += int(PASSED[rank] * (1.5 - middle * 0.5))
                        # A rook behind a passed pawn drives it on.
                        var back := r + (1 if side == 0 else -1)
                        while back >= 0 and back < 8:
                            if b[back][c] != ".":
                                if b[back][c] == ("R" if side == 0 else "r"): value += 45
                                break
                            back += 1 if side == 0 else -1
                    # Space: the squares a central pawn has left behind it.
                    if central and rank >= 3: value += int((rank - 2) * 3 * middle)
                "n": value += (center-3) * 10
                "b":
                    value += (center-3) * 5 - (10 if rank == 0 else 0)
                    bishops[side] += 1
                "r":
                    if rank == 6: value += 20
                    if own[c+1].is_empty(): value += 20 if other[c+1].is_empty() else 10
                "q": value += (center-3) * 2
                "k":
                    var safety := 0
                    if rank > 1: safety -= 60
                    elif c <= 2 or c >= 6:
                        safety += 20
                        for file in [c, c+1, c+2]:
                            if file < 1 or file > 8: continue
                            if not own[file].any(func(pawn_rank): return pawn_rank <= 2): safety -= 30
                    value += int(safety * middle + (center-3) * 12 * (1.0 - middle))
            total += value if side == 0 else -value
    for side in [0,1]:
        var sign := 1 if side == 0 else -1
        # Two or more pieces around the enemy king make an attack.
        if pieces[side].size() >= 2: total += sign * int(pieces[side].size() * 10 * middle)
        # A majority on one wing matters most in the ending.
        for wing in [[1,2,3], [6,7,8]]:
            var ours := 0
            var theirs := 0
            for file in wing:
                ours += pawns[side][file].size()
                theirs += pawns[1-side][file].size()
            if ours > theirs: total += sign * int(12 * (1.0 - middle))
        # Rooks that defend each other.
        var rook := "R" if side == 0 else "r"
        var home := 7 if side == 0 else 0
        var seen := -1
        for c in range(8):
            if b[home][c] == rook:
                if seen >= 0:
                    var clear := true
                    for between in range(seen + 1, c):
                        if b[home][between] != ".": clear = false
                    if clear: total += sign * 15
                seen = c
            elif b[home][c] != "." and seen >= 0: seen = -1
    if bishops[0] >= 2: total += 35
    if bishops[1] >= 2: total -= 35
    return total if color == "w" else -total

static func _cheapest_attacker(b: Array, target: Vector2i, side: String) -> Vector2i:
    var best := Vector2i(-1,-1)
    var lowest := 100000
    for r in range(8):
        for c in range(8):
            var p: String = b[r][c]
            if p == "." or (p == p.to_upper()) != (side == "w"): continue
            var kind := p.to_lower()
            var value: int = 20000 if kind == "k" else VALUES[kind]
            if value >= lowest: continue
            var dr := target.x - r
            var dc := target.y - c
            var hits := false
            match kind:
                "p": hits = dr == (-1 if side == "w" else 1) and absi(dc) == 1
                "n": hits = absi(dr * dc) == 2
                "k": hits = maxi(absi(dr), absi(dc)) == 1
                _:
                    var diagonal := absi(dr) == absi(dc) and dr != 0
                    var straight := (dr == 0) != (dc == 0)
                    if (diagonal and kind != "r") or (straight and kind != "b"):
                        var step := Vector2i(signi(dr), signi(dc))
                        var at := Vector2i(r,c) + step
                        while at != target and b[at.x][at.y] == ".": at += step
                        hits = at == target
            if hits:
                best = Vector2i(r,c)
                lowest = value
    return best

# Material "side" can win by capturing on the square, if both sides then recapture sensibly.
static func exchange(b: Array, square: Vector2i, side: String) -> int:
    var victim: String = b[square.x][square.y]
    if victim == "." or (victim == victim.to_upper()) == (side == "w"): return 0
    var from := _cheapest_attacker(b, square, side)
    if from.x < 0: return 0
    var after: Array = b.duplicate()
    after[from.x] = after[from.x].duplicate()
    after[square.x] = after[square.x].duplicate()
    after[square.x][square.y] = after[from.x][from.y]
    after[from.x][from.y] = "."
    var kind := victim.to_lower()
    var gain: int = 20000 if kind == "k" else VALUES[kind]
    return maxi(0, gain - exchange(after, square, "b" if side == "w" else "w"))
