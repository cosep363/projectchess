extends RefCounted
const Stockfish = preload("res://scripts/stockfish_service.gd")
# Middlegame tendencies, used only to choose between moves the search rates as close.
# From research/PROFILES.md. Sacrifice, trade and structure are averaged with
# research/game_stats.md for players with game files; the rest is interpretation.
# attack, sacrifice, trade, structure, defence, endgame, risk; 1 (low) to 5 (high), 3 neutral.
# Names not listed (the generic bots) are strength levels only.
const PROFILES := {
 "Bobby Fischer":[4,4,4,4,4,5,3], "Mikhail Tal":[5,4,2,3,3,3,5], "José Raúl Capablanca":[2,1,5,5,4,5,1],
 "Magnus Carlsen":[3,4,5,4,5,5,2], "Hikaru Nakamura":[4,2,3,2,5,4,3], "GothamChess":[3,3,3,3,3,2,3], "WittyAlien":[5,5,1,1,2,2,5],
 "Fabiano Caruana":[3,3,2,2,4,4,3], "Arjun Erigaisi":[4,4,1,2,3,3,5], "R. Praggnanandhaa":[3,3,3,3,4,3,4],
 "Gukesh Dommaraju":[3,3,2,3,4,3,4], "Ding Liren":[2,3,4,3,5,4,2], "Alireza Firouzja":[5,4,1,2,3,4,5],
 "Viswanathan Anand":[4,3,3,3,4,3,3], "Anish Giri":[2,1,5,4,5,4,1], "Wesley So":[2,3,5,4,5,5,1],
 "Nodirbek Abdusattorov":[3,3,3,3,4,4,3], "Vincent Keymer":[2,2,4,5,3,4,2], "Judit Polgár":[5,5,1,2,2,3,5],
 "Ian Nepomniachtchi":[4,4,3,4,3,3,4], "Hou Yifan":[3,3,3,3,3,4,3],
 "Alexandra Botez":[4,4,3,2,3,3,4], "Andrea Botez":[4,3,3,2,2,2,3], "Anna Cramling":[3,2,3,3,3,2,3],
 "Eric Rosen":[4,4,3,2,4,3,3], "Aman Hambleton":[3,2,3,3,3,3,3], "Benjamin Bok":[3,3,3,3,3,3,3],
 "Robert Hess":[3,2,3,3,3,3,2], "David Howell":[2,2,4,4,4,4,2], "Alexei Shirov":[5,5,2,2,2,4,5], "Hrant Melkumyan":[2,2,4,4,4,4,2],
 "Rookfire":[5,4,2,2,2,2,4], "Quiet Knight":[2,1,3,5,4,3,2], "Endgame Sage":[2,1,5,4,3,5,2],
 "Coach Clover":[2,1,3,2,2,2,2], "Opening Atlas":[3,2,3,3,3,2,3], "Vector":[3,3,3,3,4,3,3]}

static func key(name: String) -> String:
    return "GothamChess" if name == "Levy Rozman (GothamChess)" else name

# Stronger opponents get a narrower window, so style costs them less.
static func pick(name: String, elo: int, ranked: Array, chosen: Dictionary, shift: Array = []) -> Dictionary:
    var w: Array = PROFILES.get(key(name), [3,3,3,3,3,3,3]).map(func(v): return v - 3)
    w.append(0)
    for i in range(shift.size()): w[i] += shift[i]
    if w.count(0) == w.size(): return chosen
    var base := 0.0
    var found := false
    for c in ranked:
        if c.move == chosen:
            base = c.score
            found = true
    if not found or absf(base) > 900: return chosen
    var window := 20.0 if elo >= 2400 else (35.0 if elo >= 1800 else 55.0)
    var best := chosen
    var top := -INF
    for c in ranked:
        if c.score < base - window: continue
        var bonus: float = w[0] * (6 * int(c.check) + 5 * int(c.get("near_king", false)))
        bonus += w[1] * 8 * int(c.offer) + w[2] * 7 * int(c.get("trade", false))
        bonus -= w[3] * 5 * int(c.get("island_change", 0))
        bonus -= w[4] * 6 * int(c.get("shield", false))
        bonus += w[5] * 6 * int(c.get("endgame", false) and c.piece == "k" and not c.exposed)
        # Attacking and risk-taking players look harder for tactics.
        var ideas: Array = c.get("motifs", [])
        bonus += maxi(0, w[0] + w[6]) * 3.0 * int(ideas.any(func(i): return i != "defence"))
        bonus += maxi(0, w[4]) * 3.0 * int(ideas.has("defence"))
        bonus += 8.0 * float(c.get("plan", 0.0))
        bonus += w[7] * 6 * int(c.get("threat", false))
        bonus += w[6] * 4 * int(c.exposed) + (3 if c.move == chosen else 0)
        if bonus + c.score * 0.25 > top:
            top = bonus + c.score * 0.25
            best = c.move
    return best

# Engine path: judge candidates by the deep search, not the local two-ply score.
# lines: [{move: uci, score: centipawns}]; local supplies each move's features.
# Returns the move to play, or {} if the engine's move is not a legal local one.
static func from_engine(name: String, elo: int, local: Array, lines: Array, best: String, shift: Array = []) -> Dictionary:
    var features := {}
    for entry in local: features[Stockfish.move_uci(entry.move)] = entry
    if not features.has(best): return {}
    var chosen: Dictionary = features[best].move
    var ranked: Array = []
    for line in lines:
        if not features.has(line.move): continue
        var entry: Dictionary = features[line.move].duplicate()
        entry.score = line.score
        ranked.append(entry)
    return pick(name, elo, ranked, chosen, shift)
