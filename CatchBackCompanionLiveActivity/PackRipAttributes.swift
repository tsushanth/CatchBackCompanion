//
//  PackRipAttributes.swift
//  CatchBackCompanionLiveActivity
//
//  Shared between host app and widget extension. The crucial design choice
//  here: the ContentState carries the full reveal payload (card name,
//  rarity, estimated value) so the Live Activity can transition from
//  "countdown" → "revealed" via a single activity.update call — no second
//  push needed when the server resolves the pack.
//

import ActivityKit
import SwiftUI

public enum PackRipPhase: String, Codable, Hashable {
    case countdown   // pack purchased, countdown ticking down
    case ripping     // animating, briefly between countdown and reveal
    case revealed    // card resolved
}

public struct PackRipAttributes: ActivityAttributes {
    public struct ContentState: Codable, Hashable {
        public var phase: PackRipPhase
        public var packName: String
        public var secondsRemaining: Int
        // Reveal payload — populated only when phase == .revealed
        public var cardName: String?
        public var rarityRaw: String?
        public var estimatedValueUSD: Double?
        public var buybackFloorUSD: Double?

        public init(phase: PackRipPhase, packName: String, secondsRemaining: Int,
                    cardName: String? = nil, rarityRaw: String? = nil,
                    estimatedValueUSD: Double? = nil, buybackFloorUSD: Double? = nil) {
            self.phase = phase
            self.packName = packName
            self.secondsRemaining = secondsRemaining
            self.cardName = cardName
            self.rarityRaw = rarityRaw
            self.estimatedValueUSD = estimatedValueUSD
            self.buybackFloorUSD = buybackFloorUSD
        }
    }

    public var packId: String
    public init(packId: String) { self.packId = packId }
}
