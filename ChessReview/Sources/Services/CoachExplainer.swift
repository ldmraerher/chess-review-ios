import Foundation

enum CoachExplainer {
    struct MoveExplanation {
        let summary: String
        let opponentPlan: String?
        let betterIdea: String?
    }

    struct PVSimulation {
        let moverCaptures: [PieceType]
        let netMaterialGain: Int
        let givesCheck: Bool
        let deliversMate: Bool
        let promotedTo: PieceType?
        let achievedForkTarget: String?

        var bestCapturedPrize: PieceType? {
            moverCaptures.max(by: { $0.materialValue < $1.materialValue })
        }
    }

    static func simulatePV(from startPos: ChessPosition, mover: PieceColor, pvUCI: [String], maxPlies: Int = 6) -> PVSimulation {
        var pos = startPos
        let startMat = pos.materialCount(for: mover) - pos.materialCount(for: mover.opposite)
        var capturedByMover: [PieceType] = []
        var sawCheck = false
        var sawMate = false
        var promoted: PieceType? = nil
        var forkDesc: String? = nil

        for (i, uci) in pvUCI.prefix(maxPlies).enumerated() {
            let side = pos.sideToMove
            guard let (next, mv) = pos.applying(uci: uci) else { break }
            if side == mover {
                if let cap = pos.squares[mv.to] {
                    capturedByMover.append(cap.type)
                } else if let p = pos.squares[mv.from], p.type == .pawn, mv.to == pos.epSquare {
                    capturedByMover.append(.pawn)
                }
                if let promo = mv.promotion {
                    promoted = promo
                }
                if next.isInCheck(mover.opposite) {
                    sawCheck = true
                    if next.legalMoves().isEmpty {
                        sawMate = true
                    }
                }
                if i == 0 {
                    let forks = forkTargets(at: mv.to, moverColor: mover, in: next)
                    if forks.count >= 2 {
                        forkDesc = "\(forks[0].type.rawValue)-\(forks[1].type.rawValue)"
                    }
                }
            }
            pos = next
        }

        let endMat = pos.materialCount(for: mover) - pos.materialCount(for: mover.opposite)
        return PVSimulation(
            moverCaptures: capturedByMover,
            netMaterialGain: endMat - startMat,
            givesCheck: sawCheck,
            deliversMate: sawMate,
            promotedTo: promoted,
            achievedForkTarget: forkDesc
        )
    }

    static func explain(
        step: ParsedMoveStep,
        posBefore: ChessPosition,
        posAfter: ChessPosition,
        bestMoveUCI: String,
        bestMoveSAN: String,
        bestLineUCI: [String],
        bestLineSAN: [String],
        bestLineEval: EngineEval?,
        afterLines: [EngineLineInfo],
        cls: MoveClassification,
        evalBefore: EngineEval,
        evalAfter: EngineEval,
        openingName: String?,
        isTR: Bool
    ) -> MoveExplanation {
        let move = step.move
        let san = step.san
        let color = step.color
        let opp = color.opposite
        let isError = (cls == .inaccuracy || cls == .missed || cls == .mistake || cls == .blunder)

        if cls == .book {
            let opText = openingName.map { " (\($0))" } ?? ""
            let s = isTR
                ? "\(san) bilinen açılış teorisine uygun bir hamle\(opText). Merkez kontrolü ve taş gelişimi için standart yolu koruyor."
                : "\(san) follows established opening theory\(opText), fighting for the center and developing smoothly."
            return MoveExplanation(summary: s, opponentPlan: nil, betterIdea: nil)
        }

        if isError {
            let whyBad = explainWhyBad(
                san: san,
                move: move,
                color: color,
                posBefore: posBefore,
                posAfter: posAfter,
                bestMoveSAN: bestMoveSAN,
                bestLineEval: bestLineEval,
                evalBefore: evalBefore,
                evalAfter: evalAfter,
                cls: cls,
                isTR: isTR
            )

            let oppPlan = explainOpponentReply(
                posAfter: posAfter,
                oppColor: opp,
                afterLines: afterLines,
                wasMissedWin: (cls == .missed),
                isTR: isTR
            )

            let counterfactual = explainCounterfactual(
                playedSAN: san,
                posBefore: posBefore,
                mover: color,
                bestMoveUCI: bestMoveUCI,
                bestMoveSAN: bestMoveSAN,
                bestLineUCI: bestLineUCI,
                bestLineSAN: bestLineSAN,
                bestLineEval: bestLineEval,
                isMissed: (cls == .missed),
                isTR: isTR
            )

            return MoveExplanation(summary: whyBad, opponentPlan: oppPlan, betterIdea: counterfactual)
        }

        let whyGood = explainWhyGood(
            san: san,
            move: move,
            color: color,
            opp: opp,
            posBefore: posBefore,
            posAfter: posAfter,
            bestLineSAN: bestLineSAN,
            cls: cls,
            evalAfter: evalAfter,
            isTR: isTR
        )

        var altIdea: String? = nil
        if cls == .good, bestMoveSAN != san {
            altIdea = explainCounterfactual(
                playedSAN: san,
                posBefore: posBefore,
                mover: color,
                bestMoveUCI: bestMoveUCI,
                bestMoveSAN: bestMoveSAN,
                bestLineUCI: bestLineUCI,
                bestLineSAN: bestLineSAN,
                bestLineEval: bestLineEval,
                isMissed: false,
                isTR: isTR
            )
        }

        return MoveExplanation(summary: whyGood, opponentPlan: nil, betterIdea: altIdea)
    }

    // MARK: - Why Bad / Missed

    private static func explainWhyBad(
        san: String,
        move: ChessMove,
        color: PieceColor,
        posBefore: ChessPosition,
        posAfter: ChessPosition,
        bestMoveSAN: String,
        bestLineEval: EngineEval?,
        evalBefore: EngineEval,
        evalAfter: EngineEval,
        cls: MoveClassification,
        isTR: Bool
    ) -> String {
        if cls == .missed {
            if let bEval = bestLineEval, bEval.isMate && ((color == .white && bEval.mateWhite > 0) || (color == .black && bEval.mateWhite < 0)) {
                let m = abs(bEval.mateWhite)
                return isTR
                    ? "Kritik mat fırsatı kaçtı! \(san) yerine tahtada \(m) hamlede zorunlu mat getiren \(bestMoveSAN) hamlesi vardı."
                    : "Missed checkmate! Instead of \(san), \(bestMoveSAN) forced mate in \(m)."
            }
            let bestLabel = bestLineEval?.formattedLabel ?? evalBefore.formattedLabel
            return isTR
                ? "Kaçırılan fırsat! \(san) oynayarak elindeki güçlü taktik/kazanç şansını kaçırdın (\(bestLabel) → \(evalAfter.formattedLabel))."
                : "Missed win! \(san) lets a strong tactical advantage slip away (\(bestLabel) -> \(evalAfter.formattedLabel))."
        }

        let movedPiece = posAfter.squares[move.to]
        let hangingNow = hangingPieces(for: color, in: posAfter)
        let hangingBeforeSet = Set(hangingPieces(for: color, in: posBefore).map { $0.square })
        let newlyHanging = hangingNow.filter { !hangingBeforeSet.contains($0.square) && $0.type != .pawn }
        let vulnerableValuable = newlyHanging.sorted { $0.type.materialValue > $1.type.materialValue }.first

        let oppWinningMate = evalAfter.isMate && ((color == .white && evalAfter.mateWhite < 0) || (color == .black && evalAfter.mateWhite > 0))
        if oppWinningMate {
            let mateDist = abs(evalAfter.mateWhite)
            return isTR
                ? "\(san) şah güvenliğini bozarak rakibe \(mateDist) hamlede zorunlu mat ağı açıyor."
                : "\(san) critically weakens king safety and allows a forced mate in \(mateDist)."
        }

        if let hung = vulnerableValuable {
            let sqName = ChessMove.squareName(hung.square)
            let pName = pieceName(hung.type, isTR: isTR)
            if hung.square == move.to {
                return isTR
                    ? "\(san) hamlesi \(pName) taşını rakip kontrolündeki \(sqName) karesine savunmasız bırakıyor."
                    : "\(san) places the \(pName) onto \(sqName) where it can be captured or overwhelmed."
            } else {
                return isTR
                    ? "\(san) sonrası \(sqName) karesindeki \(pName) korumasız veya yetersiz savunmalı kalıyor."
                    : "After \(san), the \(pName) on \(sqName) is left undefended or overloaded."
            }
        }

        if let mp = movedPiece, isHungryTarget(sq: move.to, moverColor: color, in: posAfter) {
            let sqName = ChessMove.squareName(move.to)
            let pName = pieceName(mp.type, isTR: isTR)
            return isTR
                ? "\(san) sonrası \(sqName) karesindeki \(pName) daha düşük değerli bir rakip taşının veya çift saldırının hedefi oluyor."
                : "\(san) exposes the \(pName) on \(sqName) to a cheaper attacker or tactical target."
        }

        if evalBefore.winProbability(for: color) >= 72.0 && evalAfter.winProbability(for: color) < 62.0 {
            return isTR
                ? "\(san) elde ettiğin net kazanç avantajını kaçırıyor; rakibe oyuna tutunma ve karşı şans yaratma imkânı tanıyor."
                : "\(san) lets a winning advantage slip away and gives your opponent counterplay back into the game."
        }

        let severity: String
        switch cls {
        case .blunder:
            severity = isTR ? "kritik bir taktik açık verip dengeyi tamamen rakibe çeviriyor" : "creates a decisive tactical weakness and swings the evaluation sharply"
        case .mistake:
            severity = isTR ? "rakip taşların koordinasyon kurmasına izin vererek konumsal/taktik üstünlüğü kaybettiriyor" : "allows opponent pieces to seize active counterplay and worsens the position"
        default:
            severity = isTR ? "tempoyu düşürüp rakibe daha rahat savunma/gelişim imkânı veriyor" : "loses initiative and gives the opponent an easier square/plan"
        }
        return isTR
            ? "\(san) \(severity) (\(evalBefore.formattedLabel) → \(evalAfter.formattedLabel))."
            : "\(san) \(severity) (\(evalBefore.formattedLabel) -> \(evalAfter.formattedLabel))."
    }

    // MARK: - Opponent Reply (How Opponent Punishes)

    private static func explainOpponentReply(
        posAfter: ChessPosition,
        oppColor: PieceColor,
        afterLines: [EngineLineInfo],
        wasMissedWin: Bool,
        isTR: Bool
    ) -> String? {
        guard let line = afterLines.first, let firstUCI = line.pvUCI.first,
              let (oppAfter, oppMove) = posAfter.applying(uci: firstUCI) else {
            return nil
        }

        let oppSAN = line.pvSAN.first ?? posAfter.san(for: oppMove)
        let pvPreview = line.pvSAN.prefix(4).joined(separator: " ")
        let sim = simulatePV(from: posAfter, mover: oppColor, pvUCI: line.pvUCI, maxPlies: 5)

        let givesCheck = oppAfter.isInCheck(oppColor.opposite)
        let captured = posAfter.squares[oppMove.to]
        let forked = forkTargets(at: oppMove.to, moverColor: oppColor, in: oppAfter)

        let actionPhrase: String
        if sim.deliversMate || (line.eval.isMate && ((oppColor == .white && line.eval.mateWhite > 0) || (oppColor == .black && line.eval.mateWhite < 0))) {
            let m = max(1, abs(line.eval.mateWhite))
            actionPhrase = isTR ? "\(m) hamlede mat saldırısı başlatabilir" : "launches a forced mate in \(m)"
        } else if let c = captured, c.type != .pawn {
            let capSq = ChessMove.squareName(oppMove.to)
            let pName = pieceName(c.type, isTR: isTR)
            actionPhrase = isTR ? "\(capSq) karesindeki \(pName) taşını alabilir" : "wins the \(pName) on \(capSq)"
        } else if forked.count >= 2 {
            let t1 = pieceName(forked[0].type, isTR: isTR)
            let t2 = pieceName(forked[1].type, isTR: isTR)
            actionPhrase = isTR ? "\(t1) ve \(t2) taşlarına aynı anda çatal/çifte saldırı kurabilir" : "creates a double attack on \(t1) and \(t2)"
        } else if let prize = sim.bestCapturedPrize, sim.netMaterialGain >= 2 {
            let pName = pieceName(prize, isTR: isTR)
            actionPhrase = isTR ? "devamında \(pName) veya net materyal (+ \(sim.netMaterialGain)) kazanabilir" : "wins the \(pName) or +\(sim.netMaterialGain) material cleanly"
        } else if givesCheck {
            actionPhrase = isTR ? "şah çekerek inisiyatifi ve saldırıyı eline alabilir" : "seizes the initiative with check and keeps pressing"
        } else if let cPawn = captured, cPawn.type == .pawn {
            let capSq = ChessMove.squareName(oppMove.to)
            actionPhrase = isTR ? "\(capSq) piyonunu ücretsiz kazanıp yapıyı bozabilir" : "wins the pawn on \(capSq) and damages the structure"
        } else if let th = highValueThreats(from: oppMove.to, moverColor: oppColor, in: oppAfter).first {
            let sqName = ChessMove.squareName(th.square)
            let pName = pieceName(th.type, isTR: isTR)
            actionPhrase = isTR ? "\(sqName) karesindeki \(pName) taşına baskı kurup oyuna tutunabilir" : "pressures the \(pName) on \(sqName) to build counterplay"
        } else if wasMissedWin {
            actionPhrase = isTR ? "bu sayede savunmayı toparlayıp oyunu dengeleyebilir" : "consolidates their defense and escapes"
        } else {
            actionPhrase = isTR ? "aktif kareleri ele geçirip konumsal üstünlük kurabilir" : "seizes active squares and strengthens coordination"
        }

        if isTR {
            return "Rakip nasıl değerlendirebilir? \(oppSAN) oynayarak \(actionPhrase) (\(pvPreview))."
        } else {
            return "How opponent can respond: \(oppSAN) \(actionPhrase) (\(pvPreview))."
        }
    }

    // MARK: - Counterfactual "If you played X instead, you could win Y"

    private static func explainCounterfactual(
        playedSAN: String,
        posBefore: ChessPosition,
        mover: PieceColor,
        bestMoveUCI: String,
        bestMoveSAN: String,
        bestLineUCI: [String],
        bestLineSAN: [String],
        bestLineEval: EngineEval?,
        isMissed: Bool,
        isTR: Bool
    ) -> String? {
        guard let (afterBest, bm) = posBefore.applying(uci: bestMoveUCI) else {
            return isTR ? "\(playedSAN) yerine \(bestMoveSAN) daha güçlüydü." : "Instead of \(playedSAN), \(bestMoveSAN) was stronger."
        }

        let sim = simulatePV(from: posBefore, mover: mover, pvUCI: bestLineUCI.isEmpty ? [bestMoveUCI] : bestLineUCI, maxPlies: 6)
        let firstMotif = corePositiveMotif(move: bm, posBefore: posBefore, posAfter: afterBest, mover: mover, isTR: isTR).lowercasingFirst()
        let pvText = bestLineSAN.prefix(5).joined(separator: " ")

        let isMateLine = sim.deliversMate || ((bestLineEval?.isMate == true) &&
            ((mover == .white && (bestLineEval?.mateWhite ?? 0) > 0) || (mover == .black && (bestLineEval?.mateWhite ?? 0) < 0)))

        let prizeClause: String
        if isMateLine {
            let m = max(1, abs(bestLineEval?.mateWhite ?? 3))
            prizeClause = isTR
                ? "rakip şaha karşı \(m) hamlede zorunlu mat yapabilirdin"
                : "you could force checkmate in \(m) moves"
        } else if let promo = sim.promotedTo {
            let pName = pieceName(promo, isTR: isTR)
            prizeClause = isTR
                ? "piyonunu \(pName) olarak terfi ettirip oyunu koparabilirdin"
                : "you could promote a pawn to a \(pName) and win decisively"
        } else if let prize = sim.bestCapturedPrize, sim.netMaterialGain >= 2 {
            let pName = pieceName(prize, isTR: isTR)
            prizeClause = isTR
                ? "\(firstMotif) — devamında net olarak rakibin \(pName) taşını kazanabilirdin (+\(sim.netMaterialGain) puan)"
                : "\(firstMotif) — winning the opponent's \(pName) cleanly (+\(sim.netMaterialGain) material)"
        } else if let cap = posBefore.squares[bm.to] {
            let pName = pieceName(cap.type, isTR: isTR)
            let sqName = ChessMove.squareName(bm.to)
            prizeClause = isTR
                ? "\(sqName) karesindeki \(pName) taşını alıp somut kazanç elde edebilirdin"
                : "you could capture the \(pName) on \(sqName) for a concrete advantage"
        } else {
            prizeClause = isTR
                ? "\(firstMotif) ve konumda \(isMissed ? "kazandıran" : "belirgin") üstünlük kurabilirdin"
                : "you could \(firstMotif) and seize a clear advantage"
        }

        if isTR {
            return "Eğer \(playedSAN) yerine \(bestMoveSAN) oynasaydın: \(prizeClause) (\(pvText))."
        } else {
            return "If you played \(bestMoveSAN) instead of \(playedSAN): \(prizeClause) (\(pvText))."
        }
    }

    // MARK: - Why Good

    private static func explainWhyGood(
        san: String,
        move: ChessMove,
        color: PieceColor,
        opp: PieceColor,
        posBefore: ChessPosition,
        posAfter: ChessPosition,
        bestLineSAN: [String],
        cls: MoveClassification,
        evalAfter: EngineEval,
        isTR: Bool
    ) -> String {
        let userWinningMate = evalAfter.isMate && ((color == .white && evalAfter.mateWhite > 0) || (color == .black && evalAfter.mateWhite < 0))
        if posAfter.isInCheck(opp) && posAfter.legalMoves().isEmpty {
            return isTR ? "\(san) şah mat ile oyunu bitiriyor!" : "\(san) delivers checkmate!"
        }
        if userWinningMate {
            let m = abs(evalAfter.mateWhite)
            return isTR ? "\(san) rakip şaha karşı \(m) hamlede zorunlu mat yolunu açıyor." : "\(san) forces checkmate in \(m) moves."
        }

        let reason = corePositiveMotif(move: move, posBefore: posBefore, posAfter: posAfter, mover: color, isTR: isTR)
        let pvHint = bestLineSAN.count >= 2 ? " (" + bestLineSAN.prefix(4).joined(separator: " ") + ")" : ""

        switch cls {
        case .brilliant:
            return isTR
                ? "\(san)!! Materyal feda ederek \(reason.lowercasingFirst()) — rakibin savunmasını parçalayan parlak hamle\(pvHint)."
                : "\(san)!! Sacrifices material to \(reason.lowercasingFirst()) — crushing tactical compensation\(pvHint)."
        case .great:
            return isTR
                ? "\(san)! Konumu ayakta tutan veya kazancı koruyan tek hamle: \(reason)\(pvHint)."
                : "\(san)! The only strong move here: \(reason)\(pvHint)."
        default:
            return "\(san): \(reason)\(pvHint)."
        }
    }

    private static func corePositiveMotif(
        move: ChessMove,
        posBefore: ChessPosition,
        posAfter: ChessPosition,
        mover: PieceColor,
        isTR: Bool
    ) -> String {
        let opp = mover.opposite
        let piece = posBefore.squares[move.from]
        let captured = posBefore.squares[move.to]
        let givesCheck = posAfter.isInCheck(opp)
        let forks = forkTargets(at: move.to, moverColor: mover, in: posAfter)
        let threats = highValueThreats(from: move.to, moverColor: mover, in: posAfter)

        if let p = piece, p.type == .king, abs((move.to % 8) - (move.from % 8)) == 2 {
            return isTR
                ? "Şahı güvenli kanada alıp kaleyi merkez mücadelesine sokuyor"
                : "Castles to safety and brings the rook into play"
        }

        if let promo = move.promotion {
            let pName = pieceName(promo, isTR: isTR)
            return isTR
                ? "Piyonu \(pName) olarak terfi ettirip belirleyici materyal üstünlüğü kuruyor"
                : "Promotes the pawn to a \(pName) for decisive material advantage"
        }

        if givesCheck && forks.count >= 1 {
            let t = pieceName(forks[0].type, isTR: isTR)
            return isTR
                ? "Şah çekerek aynı anda rakibin \(t) taşını tehdit eden çifte saldırı kuruyor"
                : "Gives check while simultaneously attacking the enemy \(t)"
        }

        if forks.count >= 2 {
            let t1 = pieceName(forks[0].type, isTR: isTR)
            let t2 = pieceName(forks[1].type, isTR: isTR)
            return isTR
                ? "Aynı anda \(t1) ve \(t2) taşlarına çatal atarak materyal veya tempo kazanıyor"
                : "Forks the enemy \(t1) and \(t2) at the same time"
        }

        if let c = captured {
            let capSq = ChessMove.squareName(move.to)
            let vName = pieceName(c.type, isTR: isTR)
            if givesCheck {
                return isTR
                    ? "\(capSq) karesindeki \(vName) taşını şah çekerek alıp girişimi sürdürüyor"
                    : "Captures the \(vName) on \(capSq) with check to maintain initiative"
            }
            return isTR
                ? "\(capSq) karesindeki \(vName) taşını alıp konumda somut üstünlük sağlıyor"
                : "Captures the \(vName) on \(capSq) to gain a concrete edge"
        }

        let wasHung = hangingPieces(for: mover, in: posBefore).contains { $0.square == move.from && $0.type != .pawn }
        let safeNow = !isHungryTarget(sq: move.to, moverColor: mover, in: posAfter)
        if wasHung && safeNow, let p = piece {
            let pName = pieceName(p.type, isTR: isTR)
            let toName = ChessMove.squareName(move.to)
            return isTR
                ? "Tehdit altındaki \(pName) taşını güvenli \(toName) karesine çekip taş kaybını önlüyor"
                : "Saves the threatened \(pName) by moving it safely to \(toName)"
        }

        if givesCheck {
            return isTR
                ? "Şah çekerek rakip şahın koordinasyonunu bozup tempo kazanıyor"
                : "Delivers check to disrupt the opponent's king and gain tempo"
        }

        if let th = threats.first {
            let sqName = ChessMove.squareName(th.square)
            let tName = pieceName(th.type, isTR: isTR)
            return isTR
                ? "\(sqName) karesindeki \(tName) taşına baskı kurarak rakibi savunmaya zorluyor"
                : "Pressures the \(tName) on \(sqName), forcing the opponent to defend"
        }

        let centralSquares: Set<Int> = [27, 28, 35, 36]
        if centralSquares.contains(move.to) {
            return isTR
                ? "Merkez karesini kontrol ederek taşlara daha geniş hareket alanı açıyor"
                : "Controls key central squares and opens lines for active pieces"
        }

        if let p = piece, (p.type == .knight || p.type == .bishop) {
            let startRank = (mover == .white) ? 0 : 7
            if (move.from / 8) == startRank {
                return isTR
                    ? "Hafif taşı geliştirip merkezdeki etkiyi artırıyor"
                    : "Develops a minor piece toward active central squares"
            }
        }

        if let p = piece, p.type == .rook {
            let toRank = move.to / 8
            if (mover == .white && toRank == 6) || (mover == .black && toRank == 1) {
                return isTR
                    ? "Kaleyi 7. yataya indirerek rakip piyonlara ve şaha doğrudan baskı kuruyor"
                    : "Invades the 7th rank with the rook to pressure pawns and king"
            }
            return isTR
                ? "Kaleyi açık/yarı-açık hatta getirerek dikey baskıyı artırıyor"
                : "Activates the rook onto a more open file"
        }

        return isTR
            ? "Taş uyumunu güçlendirip konumdaki dengeyi/üstünlüğü sağlamlaştırıyor"
            : "Improves piece coordination and consolidates the position"
    }

    // MARK: - Board Geometry & Attack Helpers

    private struct PieceSquareInfo {
        let square: Int
        let type: PieceType
    }

    private static func forkTargets(at fromSq: Int, moverColor: PieceColor, in pos: ChessPosition) -> [PieceSquareInfo] {
        guard let piece = pos.squares[fromSq], piece.color == moverColor else { return [] }
        let attacked = squaresControlledByPiece(at: fromSq, piece: piece, in: pos)
        var targets: [PieceSquareInfo] = []
        for sq in attacked {
            guard let target = pos.squares[sq], target.color != moverColor else { continue }
            if target.type == .king || target.type.materialValue >= 3 {
                targets.append(PieceSquareInfo(square: sq, type: target.type))
            }
        }
        return targets.sorted { lhs, rhs in
            if lhs.type == .king { return true }
            if rhs.type == .king { return false }
            return lhs.type.materialValue > rhs.type.materialValue
        }
    }

    private static func highValueThreats(from fromSq: Int, moverColor: PieceColor, in pos: ChessPosition) -> [PieceSquareInfo] {
        guard let piece = pos.squares[fromSq], piece.color == moverColor else { return [] }
        let attacked = squaresControlledByPiece(at: fromSq, piece: piece, in: pos)
        var out: [PieceSquareInfo] = []
        for sq in attacked {
            guard let target = pos.squares[sq], target.color != moverColor, target.type != .king else { continue }
            let isUndefended = !pos.isSquareAttacked(sq, by: target.color)
            if target.type.materialValue > piece.type.materialValue || (isUndefended && target.type.materialValue >= 1) {
                out.append(PieceSquareInfo(square: sq, type: target.type))
            }
        }
        return out.sorted { $0.type.materialValue > $1.type.materialValue }
    }

    private static func hangingPieces(for color: PieceColor, in pos: ChessPosition) -> [PieceSquareInfo] {
        var out: [PieceSquareInfo] = []
        let opp = color.opposite
        for sq in 0..<64 {
            guard let p = pos.squares[sq], p.color == color, p.type != .king else { continue }
            if isHungryTarget(sq: sq, moverColor: color, in: pos, attacker: opp) {
                out.append(PieceSquareInfo(square: sq, type: p.type))
            }
        }
        return out
    }

    private static func isHungryTarget(sq: Int, moverColor: PieceColor, in pos: ChessPosition, attacker: PieceColor? = nil) -> Bool {
        guard let p = pos.squares[sq], p.color == moverColor, p.type != .king else { return false }
        let opp = attacker ?? moverColor.opposite
        guard pos.isSquareAttacked(sq, by: opp) else { return false }
        let defended = pos.isSquareAttacked(sq, by: moverColor)
        if !defended { return true }
        return lowestAttackerValue(of: sq, by: opp, in: pos) < p.type.materialValue
    }

    private static func lowestAttackerValue(of sq: Int, by attacker: PieceColor, in pos: ChessPosition) -> Int {
        var minVal = 99
        let f = sq % 8
        let r = sq / 8

        let pawnDir = (attacker == .white) ? -1 : 1
        for df in [-1, 1] {
            let pf = f + df, pr = r + pawnDir
            if pf >= 0 && pf < 8 && pr >= 0 && pr < 8,
               let p = pos.squares[pr * 8 + pf], p.color == attacker, p.type == .pawn {
                minVal = min(minVal, 1)
            }
        }

        for (df, dr) in [(-2,-1),(-2,1),(-1,-2),(-1,2),(1,-2),(1,2),(2,-1),(2,1)] {
            let nf = f + df, nr = r + dr
            if nf >= 0 && nf < 8 && nr >= 0 && nr < 8,
               let p = pos.squares[nr * 8 + nf], p.color == attacker, p.type == .knight {
                minVal = min(minVal, 3)
            }
        }

        for (df, dr) in [(1,1),(1,-1),(-1,1),(-1,-1)] {
            var cf = f + df, cr = r + dr
            while cf >= 0 && cf < 8 && cr >= 0 && cr < 8 {
                if let p = pos.squares[cr * 8 + cf] {
                    if p.color == attacker && (p.type == .bishop || p.type == .queen) {
                        minVal = min(minVal, p.type.materialValue)
                    }
                    break
                }
                cf += df; cr += dr
            }
        }

        for (df, dr) in [(1,0),(-1,0),(0,1),(0,-1)] {
            var cf = f + df, cr = r + dr
            while cf >= 0 && cf < 8 && cr >= 0 && cr < 8 {
                if let p = pos.squares[cr * 8 + cf] {
                    if p.color == attacker && (p.type == .rook || p.type == .queen) {
                        minVal = min(minVal, p.type.materialValue)
                    }
                    break
                }
                cf += df; cr += dr
            }
        }

        return minVal
    }

    private static func squaresControlledByPiece(at sq: Int, piece: ChessPiece, in pos: ChessPosition) -> [Int] {
        var res: [Int] = []
        let f = sq % 8, r = sq / 8

        switch piece.type {
        case .pawn:
            let dir = (piece.color == .white) ? 1 : -1
            let nr = r + dir
            if nr >= 0 && nr < 8 {
                for df in [-1, 1] {
                    let nf = f + df
                    if nf >= 0 && nf < 8 { res.append(nr * 8 + nf) }
                }
            }
        case .knight:
            for (df, dr) in [(-2,-1),(-2,1),(-1,-2),(-1,2),(1,-2),(1,2),(2,-1),(2,1)] {
                let nf = f + df, nr = r + dr
                if nf >= 0 && nf < 8 && nr >= 0 && nr < 8 { res.append(nr * 8 + nf) }
            }
        case .king:
            for dr in -1...1 {
                for df in -1...1 where !(dr == 0 && df == 0) {
                    let nf = f + df, nr = r + dr
                    if nf >= 0 && nf < 8 && nr >= 0 && nr < 8 { res.append(nr * 8 + nf) }
                }
            }
        case .bishop:
            collectRay(f: f, r: r, dirs: [(1,1),(1,-1),(-1,1),(-1,-1)], in: pos, into: &res)
        case .rook:
            collectRay(f: f, r: r, dirs: [(1,0),(-1,0),(0,1),(0,-1)], in: pos, into: &res)
        case .queen:
            collectRay(f: f, r: r, dirs: [(1,0),(-1,0),(0,1),(0,-1),(1,1),(1,-1),(-1,1),(-1,-1)], in: pos, into: &res)
        }
        return res
    }

    private static func collectRay(f: Int, r: Int, dirs: [(Int, Int)], in pos: ChessPosition, into res: inout [Int]) {
        for (df, dr) in dirs {
            var cf = f + df, cr = r + dr
            while cf >= 0 && cf < 8 && cr >= 0 && cr < 8 {
                let sq = cr * 8 + cf
                res.append(sq)
                if pos.squares[sq] != nil { break }
                cf += df; cr += dr
            }
        }
    }

    private static func pieceName(_ type: PieceType, isTR: Bool) -> String {
        switch type {
        case .pawn: return isTR ? "Piyon" : "Pawn"
        case .knight: return isTR ? "At" : "Knight"
        case .bishop: return isTR ? "Fil" : "Bishop"
        case .rook: return isTR ? "Kale" : "Rook"
        case .queen: return isTR ? "Vezir" : "Queen"
        case .king: return isTR ? "Şah" : "King"
        }
    }
}

private extension String {
    func lowercasingFirst() -> String {
        guard let first = first else { return self }
        return first.lowercased() + dropFirst()
    }
}
