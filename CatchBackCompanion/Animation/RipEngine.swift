//
//  RipEngine.swift
//  CatchBackCompanion
//
//  State machine that drives the buy → countdown → reveal loop. Same shape
//  the real CatchBack backend would push into via APNs `liveactivity` token,
//  so the iOS side stays identical whether the trigger is local (this demo)
//  or remote (production).
//
//  Three phase transitions:
//    1. buyPack(...) → enters .countdown with 20s remaining, starts Live Activity
//    2. countdown ticks → activity.update every second
//    3. countdown hits 0 → .ripping briefly, then resolves Card and enters
//       .revealed; activity.update one final time with the full reveal payload
//
//  Real CatchBack would persist resolved Cards to a backend; the demo
//  keeps a local in-memory collection so the home-screen widget has
//  something to show.
//

import Foundation
import ActivityKit
import Observation

@MainActor
@Observable
final class RipEngine {
    static let shared = RipEngine()

    enum Phase: String { case idle, countdown, ripping, revealed }

    private(set) var phase: Phase = .idle
    private(set) var activePack: Pack?
    private(set) var secondsRemaining: Int = 0
    private(set) var lastReveal: Card?
    private(set) var collection: [Card] = []

    private var activeActivity: Activity<PackRipAttributes>?
    private var ticker: Task<Void, Never>?
    private let defaultCountdown = 20

    private init() {}

    func buyPack(_ pack: Pack) {
        cancelTickerAndActivity()
        activePack = pack
        secondsRemaining = defaultCountdown
        phase = .countdown
        startLiveActivity(for: pack)
        startTicker(pack: pack)
    }

    /// Allow the user to skip the countdown for the demo. Maps cleanly to the
    /// "pay $X to open instantly" upsell CatchBack could add.
    func skipCountdown() {
        guard phase == .countdown, let pack = activePack else { return }
        secondsRemaining = 0
        ticker?.cancel()
        revealNow(pack: pack)
    }

    func dismissReveal() {
        endLiveActivity()
        phase = .idle
        activePack = nil
    }

    // MARK: - Internals

    private func startTicker(pack: Pack) {
        ticker?.cancel()
        ticker = Task { [weak self] in
            while let self,
                  await MainActor.run(body: { self.secondsRemaining > 0 }),
                  !Task.isCancelled {
                try? await Task.sleep(nanoseconds: 1_000_000_000)
                await MainActor.run {
                    self.secondsRemaining -= 1
                    self.pushUpdate(phase: .countdown, pack: pack)
                }
            }
            if Task.isCancelled { return }
            await MainActor.run {
                self?.revealNow(pack: pack)
            }
        }
    }

    private func revealNow(pack: Pack) {
        phase = .ripping
        pushUpdate(phase: .ripping, pack: pack)
        Task { @MainActor [weak self] in
            try? await Task.sleep(nanoseconds: 1_200_000_000)
            guard let self else { return }
            let card = PackResolver.resolve(pack: pack)
            self.lastReveal = card
            self.collection.insert(card, at: 0)
            self.phase = .revealed
            self.pushUpdate(phase: .revealed, pack: pack, card: card)
        }
    }

    private func startLiveActivity(for pack: Pack) {
        endLiveActivity()
        let attrs = PackRipAttributes(packId: pack.id)
        let state = PackRipAttributes.ContentState(
            phase: .countdown, packName: pack.name,
            secondsRemaining: secondsRemaining,
            buybackFloorUSD: pack.buybackUSDFloor
        )
        do {
            let content = ActivityContent(state: state, staleDate: nil)
            activeActivity = try Activity.request(
                attributes: attrs, content: content, pushType: nil)
        } catch {
            print("[Rip] failed to start activity: \(error)")
        }
    }

    private func pushUpdate(phase: PackRipPhase, pack: Pack, card: Card? = nil) {
        guard let activity = activeActivity else { return }
        let state = PackRipAttributes.ContentState(
            phase: phase,
            packName: pack.name,
            secondsRemaining: secondsRemaining,
            cardName: card?.name,
            rarityRaw: card?.rarity.rawValue,
            estimatedValueUSD: card?.estimatedValueUSD,
            buybackFloorUSD: pack.buybackUSDFloor
        )
        Task {
            await activity.update(ActivityContent(state: state, staleDate: nil))
        }
    }

    private func endLiveActivity() {
        guard let activity = activeActivity else { return }
        Task {
            await activity.end(activity.content, dismissalPolicy: .immediate)
        }
        activeActivity = nil
    }

    private func cancelTickerAndActivity() {
        ticker?.cancel()
        ticker = nil
        endLiveActivity()
    }
}
