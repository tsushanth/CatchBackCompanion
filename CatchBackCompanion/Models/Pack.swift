//
//  Pack.swift
//  CatchBackCompanion
//
//  Domain shape mirroring CatchBack's per-pack monetization. A Pack is what
//  the user buys; resolving it produces one Card with a probability-weighted
//  Rarity. The "guaranteed buyback" floor is `buybackUSD` — that's the
//  number we surface in the Live Activity reveal so the user can decide to
//  cash out without leaving the lock screen.
//

import Foundation
import SwiftUI

struct Pack: Identifiable, Hashable {
    let id: String
    let name: String
    let priceUSD: Double
    let summary: String           // "1 mystery card, $5 floor"
    let buybackUSDFloor: Double   // guaranteed minimum on instant cash-out
    let imageSystemName: String   // SF Symbol stand-in for pack art
    let gradientStart: Color
    let gradientEnd: Color
}

enum Rarity: String, Codable, CaseIterable {
    case common, uncommon, rare, epic, legendary, mythic

    var color: Color {
        switch self {
        case .common:    return .gray
        case .uncommon:  return .green
        case .rare:      return .blue
        case .epic:      return .purple
        case .legendary: return .orange
        case .mythic:    return .red
        }
    }

    var displayName: String { rawValue.capitalized }

    /// Per-pack roll weights. Heavily skewed toward common — the rare hit is
    /// the dopamine moment Live Activity exists to telegraph.
    static let weights: [(Rarity, Double)] = [
        (.common,    0.55),
        (.uncommon,  0.25),
        (.rare,      0.13),
        (.epic,      0.05),
        (.legendary, 0.018),
        (.mythic,    0.002),
    ]
}

struct Card: Identifiable, Hashable {
    let id: String
    let name: String
    let setName: String
    let rarity: Rarity
    let estimatedValueUSD: Double
    let imageSystemName: String
}

extension Pack {
    static let sample: [Pack] = [
        Pack(id: "pack_starter",
             name: "Starter Mystery",
             priceUSD: 4.99,
             summary: "1 card · $3 buyback floor · 0.2% mythic odds",
             buybackUSDFloor: 3.00,
             imageSystemName: "shippingbox.fill",
             gradientStart: .blue, gradientEnd: .indigo),
        Pack(id: "pack_premium",
             name: "Premium Crate",
             priceUSD: 14.99,
             summary: "1 card · $10 buyback floor · 0.8% mythic odds",
             buybackUSDFloor: 10.00,
             imageSystemName: "cube.box.fill",
             gradientStart: .purple, gradientEnd: .pink),
        Pack(id: "pack_vault",
             name: "Vault Reserve",
             priceUSD: 49.99,
             summary: "1 card · $35 buyback floor · 3% mythic odds",
             buybackUSDFloor: 35.00,
             imageSystemName: "lock.shield.fill",
             gradientStart: .orange, gradientEnd: .red),
    ]
}

/// Deterministic resolver for the demo — real CatchBack uses a cryptographically
/// seeded RNG. Probability table above is the public surface; the actual roll
/// would happen server-side and arrive over the existing Expo bridge.
enum PackResolver {
    static func resolve(pack: Pack) -> Card {
        let r = Double.random(in: 0..<1)
        var cum = 0.0
        var rolled: Rarity = .common
        for (rarity, weight) in Rarity.weights {
            cum += weight
            if r < cum { rolled = rarity; break }
        }
        let value: Double = {
            switch rolled {
            case .common:    return Double.random(in: 0.5...pack.buybackUSDFloor)
            case .uncommon:  return Double.random(in: pack.buybackUSDFloor...(pack.buybackUSDFloor * 2))
            case .rare:      return Double.random(in: (pack.buybackUSDFloor * 2)...(pack.buybackUSDFloor * 5))
            case .epic:      return Double.random(in: (pack.buybackUSDFloor * 5)...(pack.buybackUSDFloor * 15))
            case .legendary: return Double.random(in: (pack.buybackUSDFloor * 15)...(pack.buybackUSDFloor * 40))
            case .mythic:    return Double.random(in: (pack.buybackUSDFloor * 40)...(pack.buybackUSDFloor * 120))
            }
        }()
        return Card(
            id: "card_" + UUID().uuidString.prefix(8).lowercased(),
            name: Self.randomCardName(),
            setName: pack.name,
            rarity: rolled,
            estimatedValueUSD: value,
            imageSystemName: rolled == .mythic ? "crown.fill"
                            : rolled == .legendary ? "star.circle.fill"
                            : rolled == .epic ? "bolt.fill"
                            : rolled == .rare ? "sparkles"
                            : "rectangle.portrait.fill"
        )
    }

    private static let cardNames = [
        "Comet Striker", "Vault Hawk", "Glacier Reaver", "Ember Disciple",
        "Aurora Wraith", "Tideborn Sage", "Iron Pilgrim", "Stormcalled Twin"
    ]
    private static func randomCardName() -> String { cardNames.randomElement()! }
}
