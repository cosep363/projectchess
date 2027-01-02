extends RefCounted

const VALUES := {"p":100, "n":320, "b":330, "r":500, "q":900, "k":0}
# Independent teaching profiles based on publicly available material.
const TEACHERS := [
    {"name":"Hikaru Nakamura", "role":"Practical tactics",
     "intro":"Inspired by Nakamura's emphasis on pattern recognition and checking intuition with calculation.",
     "source":"https://www.chess.com/blog/AadityaAG11/learn-the-tactics-from-gm-hikaru-nakamura"},
    {"name":"Magnus Carlsen", "role":"Positional play",
     "intro":"Inspired by Carlsen's discussion of patterns, central counterplay and playing out positions.",
     "source":"https://www.theguardian.com/sport/2016/may/11/magnus-carlsen-chess-world-championhip-match-sergey-karjakin"},
    {"name":"GothamChess", "role":"Step-by-step lessons",
     "intro":"Inspired by Levy Rozman's accessible explanations. Examine checks and captures before choosing.",
     "source":"https://www.wired.com/video/watch/5-levels-wi-5-levels-chess"},
    {"name":"WittyAlien", "role":"Gambits and tricks",
     "intro":"Inspired by WittyAlien's interest in gambits and mating patterns. Test every sacrifice against the reply.",
     "source":"https://www.chess.com/blog/Tamara/who-is-witty-alien"},
    {"name":"Rookfire", "role":"Attacking specialist", "intro":"Look for forcing moves and safe attacks on the king.", "source":""},
    {"name":"Quiet Knight", "role":"Positional specialist", "intro":"Build pressure through useful squares and pawn structure.", "source":""},
    {"name":"Endgame Sage", "role":"Endgame specialist", "intro":"Activate the king and compare pawn endings carefully.", "source":""},
    {"name":"Coach Clover", "role":"Beginner instructor", "intro":"Learn checks, captures and threats one step at a time.", "source":""},
    {"name":"Opening Atlas", "role":"Opening explorer", "intro":"Explore development, central control and opening plans.", "source":""},
    {"name":"Vector", "role":"Calculation coach", "intro":"Compare candidate moves and test the opponent's strongest reply.", "source":""},
    {"name":"Bobby Fischer", "role":"Precision and preparation", "intro":"Modelled on Fischer's games: fight for the centre, develop with purpose and calculate accurately.", "source":""},
    {"name":"Mikhail Tal", "role":"Attack and initiative", "intro":"Modelled on Tal's games: seize the initiative, but check what a sacrifice risks.", "source":""},
    {"name":"José Raúl Capablanca", "role":"Position and endgames", "intro":"Modelled on Capablanca's games: place pieces naturally, simplify and convert.", "source":""}
]

const Evaluation = preload("res://scripts/evaluation.gd")
const Tactics = preload("res://scripts/tactics.gd")

# Scores are in centipawns from the side-to-move's perspective.
static func evaluate(b: Array, color: String) -> int:
    return Evaluation.evaluate(b, color)

# Two-ply minimax. All candidates and replies use the game's legal move generator.
static func pawn_files(b: Array, color: String) -> Array:
    var files := []
    var pawn := "P" if color == "w" else "p"
    for c in range(8):
        var count := 0
        for r in range(8):
            if b[r][c] == pawn: count += 1
        files.append(count)
    return files

static func pawn_islands(files: Array) -> int:
    var islands := 0
    for c in range(8):
        if files[c] > 0 and (c == 0 or files[c-1] == 0):
            islands += 1
    return islands

# Stops at the first legal move; mate testing does not need the whole list.
static func _can_escape(game, state: Dictionary, color: String) -> bool:
    var mine := color == "w"
    var own: Array = []
    for r in range(8):
        for c in range(8):
            var p: String = state.board[r][c]
            if p == "." or (p == p.to_upper()) != mine: continue
            # A king step is the likeliest way out, so try it first.
            if p.to_lower() == "k": own.push_front(Vector2i(r,c))
            else: own.append(Vector2i(r,c))
    for from in own:
        for m in game._pseudo_moves(state.board, color, from, state.ep, state.rights):
            var next: Dictionary = game._apply_to_state(state.board, m, color, state.ep, state.rights, state.half, state.full)
            if not game._in_check(next.board, color): return true
    return false

static func analyze(game, color: String) -> Array:
    var root := {"board":game.board, "ep":game.en_passant, "rights":game.castling,
        "half":game.halfmove_clock, "full":game.fullmove_number}
    var enemy := "b" if color == "w" else "w"
    var result := []
    var initial_islands := pawn_islands(pawn_files(root.board, color))
    var pieces := 0
    var own_king := Vector2i.ZERO
    var enemy_king := Vector2i.ZERO
    for r in range(8):
        for c in range(8):
            var square: String = root.board[r][c]
            if square.to_lower() == "k":
                if square == ("K" if color == "w" else "k"): own_king = Vector2i(r,c)
                else: enemy_king = Vector2i(r,c)
            elif square != "." and square.to_lower() != "p":
                pieces += 1
    var endgame := pieces <= 4
    var home_row := 6 if color == "w" else 1
    # Pieces (not pawns or kings) of one side that are attacked and undefended.
    var hanging := func(board: Array, side: String) -> int:
        var other := "b" if side == "w" else "w"
        var count := 0
        for r in range(8):
            for c in range(8):
                var p: String = board[r][c]
                if p == "." or p.to_lower() in ["p","k"] or (p == p.to_upper()) != (side == "w"): continue
                var square := Vector2i(r,c)
                if game._square_attacked(board, square, other) and not game._square_attacked(board, square, side):
                    count += 1
        return count
    var already: int = hanging.call(root.board, enemy)
    var loose_now: int = Tactics._loose_count(root.board, color)
    var back_row := 7 if color == "w" else 0
    for m in game._legal_move_records_for_state(root, color):
        var after: Dictionary = game._apply_to_state(root.board, m, color, root.ep, root.rights, root.half, root.full)
        var replies: Array = game._legal_move_records_for_state(after, enemy)
        var score := 100000 if game._in_check(after.board, enemy) else 0
        var reply_text := ""
        var reply_capture := false
        var reply_check := false
        var can_take := false
        if not replies.is_empty():
            score = 100000
            for reply in replies:
                var leaf: Dictionary = game._apply_to_state(after.board, reply, enemy, after.ep, after.rights, after.half, after.full)
                # Finish any exchange on the square just moved to, and notice being mated.
                var leaf_score := evaluate(leaf.board, color)
                if game._in_check(leaf.board, color) and not _can_escape(game, leaf, color):
                    leaf_score = -100000
                elif leaf_score < score:
                    # An exchange can only raise the score, so skip it when this reply cannot be the worst.
                    leaf_score += Evaluation.exchange(leaf.board, reply.to, color)
                if leaf_score < score:
                    score = leaf_score
                    var replying_piece: String = after.board[reply.from.x][reply.from.y]
                    var takes: bool = after.board[reply.to.x][reply.to.y] != "." or reply.en_passant
                    reply_capture = takes
                    reply_check = game._in_check(leaf.board, color)
                    reply_text = replying_piece.to_upper() + ("x" if takes else "→") + game._square_name(reply.to)
                if reply.to == m.to:
                    can_take = true
        var piece: String = root.board[m.from.x][m.from.y]
        var captured: String = root.board[m.to.x][m.to.y]
        var victim: int = 100 if m.en_passant else int(VALUES.get(captured.to_lower(), 0))
        var attacker: int = int(VALUES[piece.to_lower()])
        var check: bool = game._in_check(after.board, enemy)
        var exposed: bool = game._square_attacked(after.board, m.to, enemy)
        result.append({"move":m, "score":score, "check":check, "capture":victim,
            "piece":piece.to_lower(), "exposed":exposed, "reply":reply_text,
            "island_change":pawn_islands(pawn_files(after.board, color)) - initial_islands,
            "destination":game._square_name(m.to), "origin":game._square_name(m.from),
            "reply_capture":reply_capture, "reply_check":reply_check,
            "static_change":evaluate(after.board, color) - evaluate(root.board, color),
            "central":m.to.y in [2,3,4,5] and m.to.x in [2,3,4,5],
            "development":piece.to_lower() in ["n","b"] and m.from.x in [0,7],
            "near_king":not piece.to_lower() in ["p","k"] and maxi(absi(m.to.x - enemy_king.x), absi(m.to.y - enemy_king.y)) <= 2,
            "trade":captured != "." and captured.to_lower() != "p" and absi(victim - attacker) <= 20,
            "shield":not endgame and piece.to_lower() == "p" and m.from.x == home_row and own_king.x == back_row and absi(m.from.y - own_king.y) <= 1,
            "endgame":endgame,
            "motifs":Tactics.detect(root.board, m, color, Vector2i(-1,-1), loose_now),
            "loose":hanging.call(after.board, color),
            "threat":hanging.call(after.board, enemy) > already,
            "offer":exposed and can_take and attacker >= 320 and attacker > victim and m.promotion == ""})
    result.sort_custom(func(a, b): return a.score > b.score)
    return result

static func grade(entry: Dictionary, ranked: Array) -> String:
    if ranked.is_empty(): return "Good"
    var loss: int = maxi(0, int(ranked[0].score) - int(entry.score))
    if loss <= 12 and entry.offer and entry.check and entry.score >= 0:
        return "Brilliant"
    if loss == 0:
        return "Great" if ranked.size() > 1 and ranked[0].score - ranked[1].score >= 80 else "Best"
    if loss <= 35: return "Excellent"
    if loss <= 75: return "Good"
    return "Bad"

static func explain(entry: Dictionary, ranked: Array, teacher: int, played: String, best: String) -> String:
    var loss: int = maxi(0, int(ranked[0].score) - int(entry.score))
    var reason := "The search compares this move with the other legal choices."
    if entry.check:
        reason = "It gives check, forcing the opponent to address the king's safety."
    elif entry.capture > 0:
        reason = "It captures material. Check the opponent's recapture before committing."
    elif entry.move.castle:
        reason = "Castling brings the king toward safety and activates a rook."
    elif entry.piece in ["n","b"]:
        reason = "A minor piece moves to a new square. Activity and development matter."
    elif entry.piece == "p":
        reason = "The pawn move changes the space and structure in the position."
    if entry.offer:
        reason += " The moving piece is attacked on its destination, so examine the possible sacrifice."
    var focus := ""
    match teacher:
        0:
            if entry.check:
                focus = "Forcing move: calculate the legal responses to check."
            elif entry.capture > 0:
                focus = "Before taking, calculate the recapture and any forcing reply."
            elif entry.central:
                focus = "This move reaches the center. Verify the opponent's forcing replies."
            else:
                focus = "Use your first impression to pick candidates, then test the strongest reply."
            if entry.reply != "":
                focus += " The search found " + entry.reply + " as a reply to examine."
        1:
            if entry.island_change > 0:
                focus = "Your pawns form more separate groups after this move. Consider the new weaknesses."
            elif entry.island_change < 0:
                focus = "Your pawn groups become more connected. Consider the resulting endgame."
            elif entry.development:
                focus = "Development improves the activity of a minor piece. Compare the squares it can now use."
            elif entry.central:
                focus = "The piece reaches the central area. Consider how it influences play on both wings."
            else:
                focus = "Pawn islands stay unchanged. Look for activity and a useful long-term plan."
        2:
            if entry.check:
                focus = "Step 1: identify the check. Step 2: examine every legal response."
            elif entry.capture > 0:
                focus = "Step 1: identify the capture. Step 2: check whether the opponent can take back."
            else:
                focus = "Step 1: list checks and captures. Step 2: repeat for your opponent after this move."
            if entry.reply != "":
                focus += " One searched reply is " + entry.reply + "."
        3:
            if entry.offer:
                focus = "A piece can be taken on " + entry.destination + ". Calculate the compensation before offering it."
            elif entry.check:
                focus = "Look for a mating pattern, then check every escape and defensive capture."
            else:
                focus = "A gambit needs a concrete payoff. Look for forcing tactics before giving up material."
            if entry.reply != "":
                focus += " Test the reply " + entry.reply + "."
    if teacher >= 10:
        focus = ["Be exact: does every developing move help control the centre?", "Where is the king, and can you attack with tempo? Count what you risk.", "Improve your worst piece, and ask whether a trade leaves a better ending."][teacher - 10]
    elif teacher >= 4:
        match teacher:
            4: focus = "Find forcing checks and captures before launching an attack."
            5: focus = "Compare weak squares and pawn groups after the reply."
            6: focus = "In simplified positions, compare king activity and passed pawns."
            7: focus = "First name the piece, then check what your opponent can take."
            8: focus = "Compare development and central control with the opponent's plan."
            9: focus = "Compare the top candidates against the strongest searched response."
        if entry.reply != "": focus += " Examine " + entry.reply + "."
    var comparison := "This is tied for the top score." if loss == 0 else "The search prefers " + best + " by about " + ("%.2f" % (loss / 100.0)) + " pawns."
    return focus + "\n" + reason + "\n" + comparison


static func detailed(entry: Dictionary, ranked: Array, teacher: int, played: String, best: String, own_move: bool = true) -> String:
    var names := {"p":"pawn", "n":"knight", "b":"bishop", "r":"rook", "q":"queen", "k":"king"}
    var piece: String = names[entry.piece]
    var possessive := "Your" if own_move else "The opposing"
    var lines := PackedStringArray()
    if entry.move.castle:
        lines.append("Castling relocates your king and rook together.")
    elif entry.move.promotion != "":
        lines.append(possessive + " pawn promoted on " + entry.destination + ".")
    else:
        lines.append(possessive + " " + piece + " moved from " + entry.origin + " to " + entry.destination + ".")
    var effects := PackedStringArray()
    if entry.check: effects.append("It checks the enemy king.")
    if entry.capture > 0: effects.append("It captures material worth " + ("%.1f" % (entry.capture / 100.0)) + " pawns.")
    if entry.development: effects.append("It develops a minor piece from its starting rank.")
    if entry.central: effects.append("It reaches the central four files and ranks.")
    if entry.offer:
        effects.append("The moved piece can be captured legally. The search weighs that risk against the resulting position.")
    if entry.island_change > 0: effects.append(possessive + " pawns split into more separate groups.")
    if entry.island_change < 0: effects.append(possessive + " pawn groups become more connected.")
    var positional: int = int(entry.static_change) - int(entry.capture)
    if entry.move.promotion == "" and positional >= 15:
        effects.append("The evaluator also rewarded the positional change.")
    elif entry.move.promotion == "" and positional <= -15:
        effects.append("The evaluator penalized the positional change.")
    var ideas := {"fork":"It forks two targets at once.", "pin":"It pins a piece to something more valuable.",
        "skewer":"It skewers a valuable piece against one behind it.", "discovered":"It uncovers an attack from another piece.",
        "double":"It creates a double attack.", "deflection":"It deflects a defender from its other duty.",
        "decoy":"It decoys a major piece onto a vulnerable square.", "defence":"It rescues material that was under threat."}
    for idea in entry.get("motifs", []):
        if ideas.has(idea): effects.append(ideas[idea])
    if not effects.is_empty(): lines.append(" ".join(effects))
    if entry.reply == "":
        lines.append("The opponent has no legal reply.")
    else:
        var reply_note: String = "A strongest searched reply is " + entry.reply + "."
        if entry.reply_check: reply_note += " It gives check."
        elif entry.reply_capture: reply_note += " It captures material."
        lines.append(reply_note)
    var loss: int = maxi(0, int(ranked[0].score) - int(entry.score))
    if loss == 0:
        lines.append("The search ranked " + played + " at the top. " + ("It was the only top-scoring choice." if ranked.size() < 2 or ranked[1].score < ranked[0].score else "Other moves tied for first."))
    else:
        lines.append(best + " scored about " + ("%.2f" % (loss / 100.0)) + " pawns better in the search.")
    if teacher == 3 and entry.offer:
        lines.append("For a sacrifice, verify that the forcing continuation pays for the material.")
    elif teacher == 1 and entry.island_change != 0:
        lines.append("Compare the resulting pawn endings before choosing a plan.")
    elif teacher in [0, 2] and entry.reply_check:
        lines.append("Check your king's safety before committing to this move.")
    if teacher >= 4:
        var prompts := [
            "Look for a forcing continuation before opening lines.",
            "Compare the resulting pawn structure and useful squares.",
            "In an ending, compare king activity and passed pawns.",
            "Start with the opponent's checks and captures.",
            "Compare development and central control.",
            "Calculate the strongest reply to each candidate."
        ]
        lines.append(prompts[clampi(teacher-4,0,5)] if teacher < 10 else ["Calculate precisely before committing.", "Look for the initiative, then verify the reply.", "Prefer the simple move that keeps your structure sound."][teacher - 10])
    return "\n\n".join(lines)

static func review_summary(history: Array, teacher: int, player_color: String) -> String:
    var worst := -1
    var worst_loss := 0
    var strong := -1
    for i in range(history.size()):
        if ("w" if i % 2 == 0 else "b") != player_color: continue
        var item: Dictionary = history[i]
        var loss: int = maxi(0, int(item.ranked[0].score) - int(item.analysis.score))
        if loss > worst_loss:
            worst_loss = loss
            worst = i
        if strong < 0 and item.grade in ["Brilliant", "Great", "Best"]:
            strong = i
    var lessons := PackedStringArray()
    if worst >= 0 and worst_loss >= 100:
        lessons.append("Review " + str(history[worst].san) + ", where the short search found the largest loss among your moves.")
    if strong >= 0:
        lessons.append("Your move " + str(history[strong].san) + " ranked at or near the top.")
    if lessons.is_empty():
        lessons.append("Compare the forcing replies in the positions that felt difficult.")
    var advice := [
        "Calculate checks and captures before committing.",
        "Compare piece activity and pawn structure at the turning point.",
        "For each critical position, list checks, captures and threats.",
        "Before a sacrifice, calculate the opponent's strongest defense."
    ]
    advice.append_array([
        "Look for forcing continuations before attacking.",
        "Compare the long-term value of your squares.",
        "Check king activity and pawn races in endings.",
        "List the opponent's checks and captures first.",
        "Compare development and central control.",
        "Test each candidate against the strongest reply."
    ])
    lessons.append(advice[clampi(teacher,0,advice.size()-1)])
    return " ".join(lessons)
