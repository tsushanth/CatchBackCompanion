//
//  RootView.swift
//  CatchBackCompanion
//
//  Three states:
//  - idle: store + collection (default)
//  - countdown/ripping: full-screen anticipation card mirroring the Live Activity
//  - revealed: full-screen card reveal w/ buyback + share CTAs
//

import SwiftUI

struct RootView: View {
    @Environment(RipEngine.self) private var engine

    var body: some View {
        ZStack {
            background
            switch engine.phase {
            case .idle:                store
            case .countdown, .ripping: countdownView
            case .revealed:            revealView
            }
        }
        .animation(.snappy(duration: 0.25), value: engine.phase)
    }

    private var background: some View {
        LinearGradient(colors: [Color(white: 0.05), Color(white: 0.1)],
                       startPoint: .top, endPoint: .bottom)
            .ignoresSafeArea()
    }

    // MARK: - Store (idle)

    private var store: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                demoIntroCard
                Text("Mystery packs")
                    .font(.title.bold())
                    .foregroundStyle(.white)
                ForEach(Pack.sample) { pack in
                    packCard(pack)
                }
                if !engine.collection.isEmpty {
                    collectionSection
                }
            }
            .padding(16)
        }
        .scrollIndicators(.hidden)
    }

    private var demoIntroCard: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 6) {
                Image(systemName: "info.circle.fill").foregroundStyle(.yellow)
                Text("Demo: Pack Rip Live Activity")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.white)
            }
            Text("Tap a pack to buy. A 20s Live Activity countdown starts — lock the phone to see it in the Dynamic Island. The reveal phase pushes the card art + estimated value + buyback floor back into the same activity.")
                .font(.caption)
                .foregroundStyle(.white.opacity(0.75))
        }
        .padding(14)
        .background(Color.yellow.opacity(0.12), in: RoundedRectangle(cornerRadius: 12))
    }

    private func packCard(_ pack: Pack) -> some View {
        Button {
            engine.buyPack(pack)
        } label: {
            HStack(spacing: 14) {
                ZStack {
                    LinearGradient(colors: [pack.gradientStart, pack.gradientEnd],
                                   startPoint: .topLeading, endPoint: .bottomTrailing)
                    Image(systemName: pack.imageSystemName)
                        .font(.system(size: 32))
                        .foregroundStyle(.white)
                }
                .frame(width: 72, height: 88)
                .clipShape(RoundedRectangle(cornerRadius: 12))

                VStack(alignment: .leading, spacing: 4) {
                    Text(pack.name)
                        .font(.headline)
                        .foregroundStyle(.white)
                    Text(pack.summary)
                        .font(.caption)
                        .foregroundStyle(.white.opacity(0.7))
                    Text(String(format: "$%.2f", pack.priceUSD))
                        .font(.title3.monospacedDigit().bold())
                        .foregroundStyle(.yellow)
                }
                Spacer(minLength: 0)
                Image(systemName: "chevron.right")
                    .foregroundStyle(.white.opacity(0.4))
            }
            .padding(12)
            .background(Color.white.opacity(0.07), in: RoundedRectangle(cornerRadius: 16))
        }
        .buttonStyle(.plain)
    }

    private var collectionSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Your collection (\(engine.collection.count))")
                .font(.title3.bold())
                .foregroundStyle(.white)
            LazyVGrid(columns: [GridItem(.flexible(), spacing: 10),
                                GridItem(.flexible(), spacing: 10)], spacing: 10) {
                ForEach(engine.collection) { card in
                    miniCardTile(card)
                }
            }
        }
        .padding(.top, 12)
    }

    private func miniCardTile(_ card: Card) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            ZStack {
                LinearGradient(colors: [card.rarity.color.opacity(0.7), card.rarity.color.opacity(0.3)],
                               startPoint: .topLeading, endPoint: .bottomTrailing)
                Image(systemName: card.imageSystemName)
                    .font(.system(size: 36))
                    .foregroundStyle(.white)
            }
            .frame(height: 100)
            .clipShape(RoundedRectangle(cornerRadius: 12))

            Text(card.name).font(.caption.weight(.semibold)).foregroundStyle(.white).lineLimit(1)
            HStack {
                Text(card.rarity.displayName)
                    .font(.caption2.weight(.bold))
                    .foregroundStyle(card.rarity.color)
                Spacer()
                Text(String(format: "$%.2f", card.estimatedValueUSD))
                    .font(.caption2.monospacedDigit())
                    .foregroundStyle(.white.opacity(0.7))
            }
        }
        .padding(10)
        .background(Color.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 14))
    }

    // MARK: - Countdown / ripping

    private var countdownView: some View {
        VStack(spacing: 24) {
            Text(engine.activePack?.name ?? "")
                .font(.title2.bold())
                .foregroundStyle(.white)
            ZStack {
                Circle()
                    .stroke(Color.yellow.opacity(0.18), lineWidth: 8)
                Circle()
                    .trim(from: 0, to: countdownProgress)
                    .stroke(Color.yellow, style: StrokeStyle(lineWidth: 8, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                    .animation(.linear(duration: 0.4), value: engine.secondsRemaining)
                Image(systemName: "shippingbox.fill")
                    .font(.system(size: 80))
                    .foregroundStyle(.yellow)
            }
            .frame(width: 220, height: 220)
            Text(engine.phase == .ripping ? "Opening…" : "Ripping in \(engine.secondsRemaining)s")
                .font(.title3.monospacedDigit().bold())
                .foregroundStyle(.yellow)
            Text("Lock the phone to keep the countdown in the Dynamic Island.")
                .font(.caption)
                .foregroundStyle(.white.opacity(0.6))
                .multilineTextAlignment(.center)
                .padding(.horizontal, 32)
            Spacer()
            Button("Skip the wait") { engine.skipCountdown() }
                .buttonStyle(.bordered)
                .tint(.yellow)
        }
        .padding(.top, 60)
    }

    private var countdownProgress: CGFloat {
        let total: CGFloat = 20
        return max(0, min(1, 1 - CGFloat(engine.secondsRemaining) / total))
    }

    // MARK: - Reveal

    private var revealView: some View {
        VStack(spacing: 16) {
            Text(engine.activePack?.name ?? "")
                .font(.caption)
                .foregroundStyle(.white.opacity(0.6))
            if let card = engine.lastReveal {
                revealedCard(card)
            }
            Spacer()
            revealActions
        }
        .padding(16)
        .padding(.top, 24)
    }

    @ViewBuilder
    private func revealedCard(_ card: Card) -> some View {
        VStack(spacing: 12) {
            ZStack {
                RoundedRectangle(cornerRadius: 20)
                    .fill(LinearGradient(colors: [card.rarity.color, card.rarity.color.opacity(0.55)],
                                         startPoint: .topLeading, endPoint: .bottomTrailing))
                    .shadow(color: card.rarity.color.opacity(0.6), radius: 30, y: 10)
                VStack(spacing: 14) {
                    Image(systemName: card.imageSystemName)
                        .font(.system(size: 90))
                        .foregroundStyle(.white)
                    Text(card.name).font(.title.bold()).foregroundStyle(.white)
                    Text(card.rarity.displayName.uppercased())
                        .font(.headline.weight(.heavy))
                        .tracking(3)
                        .foregroundStyle(.white)
                }
                .padding(28)
            }
            .frame(maxWidth: .infinity, minHeight: 380)
            HStack {
                Text("Estimated value")
                    .font(.caption)
                    .foregroundStyle(.white.opacity(0.6))
                Spacer()
                Text("$\(String(format: "%.2f", card.estimatedValueUSD))")
                    .font(.title2.monospacedDigit().bold())
                    .foregroundStyle(.white)
            }
            HStack {
                Text("Guaranteed buyback")
                    .font(.caption)
                    .foregroundStyle(.white.opacity(0.6))
                Spacer()
                Text("$\(String(format: "%.2f", engine.activePack?.buybackUSDFloor ?? 0))")
                    .font(.subheadline.monospacedDigit().bold())
                    .foregroundStyle(.yellow)
            }
        }
    }

    private var revealActions: some View {
        VStack(spacing: 10) {
            Button {
                engine.dismissReveal()
            } label: {
                Label("Cash out instantly", systemImage: "dollarsign.circle.fill")
                    .frame(maxWidth: .infinity, minHeight: 48)
                    .background(Color.yellow, in: RoundedRectangle(cornerRadius: 12))
                    .foregroundStyle(.black)
            }
            Button {
                engine.dismissReveal()
            } label: {
                Label("Keep it", systemImage: "tray.and.arrow.down")
                    .frame(maxWidth: .infinity, minHeight: 48)
                    .background(Color.white.opacity(0.1), in: RoundedRectangle(cornerRadius: 12))
                    .foregroundStyle(.white)
            }
        }
        .font(.headline)
        .buttonStyle(.plain)
    }
}
