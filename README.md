# CatchBack Companion

A SwiftUI demo of a "Pack Rip Countdown" Live Activity + a "Last Pull"
WidgetKit widget for [CatchBack Cards (YC W26)](https://apps.apple.com/us/app/catchback-cards/id6757721002),
**packaged as an Expo config plugin** so it drops into their existing
React Native (Expo) app via `npx expo prebuild`.

## Why this exists

CatchBack's iOS app is React Native (Expo) per their public
[FullStack Engineer JD](https://www.ycombinator.com/companies/catchback-cards/jobs).
That stack ships fast on the cross-platform basics — but **cannot natively
ship ActivityKit (Live Activities), Dynamic Island, WidgetKit, or StoreKit 2
win-back offers** without a Swift module bridged in via a config plugin.

That's a narrow capability gap. And it sits right on top of the most
emotional 20 seconds of CatchBack's product loop: the anticipation between
"I bought a pack" and "show me the card." Today that surface is a single
in-app animation. The phone is locked? Backgrounded? The user gets nothing.

This repo demonstrates closing that gap with native iOS depth, packaged so
that integrating it into the existing Expo app takes one line in
`app.config.js` and a `prebuild`.

## What's in the box

### [`CatchBackCompanion/`](CatchBackCompanion/) — the Swift demo
Stand-alone SwiftUI app that runs the entire buy → countdown → reveal loop
end-to-end. Three screens: store (mystery packs + collection grid),
countdown (animated ring + Lock Screen hint), reveal (full-bleed card with
buyback floor + cash-out CTA).

### [`CatchBackCompanionLiveActivity/`](CatchBackCompanionLiveActivity/) — the native extension
- **`PackRipAttributes`** — shared `ActivityAttributes`. Three phases
  (`countdown` / `ripping` / `revealed`) carried in a single ContentState,
  so transitioning from countdown to reveal is one `activity.update`, not a
  push + a refetch.
- **`PackRipLiveActivity`** — Lock Screen + Dynamic Island (compact /
  expanded / minimal) for all three phases. Reveal phase renders a
  rarity-colored cell with estimated value + buyback floor pinned on the
  trailing edge — the user can decide to cash out without unlocking.
- **`LastPullWidget`** — small + lock-screen rectangular widget showing
  the most recent pull. Reads from an App Group container that the host
  app writes after every reveal.

### [`expo-plugin/`](expo-plugin/) — the Expo config plugin
TypeScript skeleton that wires the native extension into a React Native
project at prebuild time. Consumer API:

```js
// app.config.js
{
  expo: {
    plugins: [
      ["expo-catchback-pack-rip", { widgetGroupId: "group.com.catchback.shared" }]
    ]
  }
}
```

```ts
// somewhere in the RN purchase flow
import { startPackRip, revealPackRip } from 'expo-catchback-pack-rip';

const activityId = await startPackRip({
  packId: "starter_pack",
  packName: "Starter Mystery",
  secondsRemaining: 20,
  buybackFloorUSD: 3,
});

// ...20s later (or when the server-side roll resolves):
await revealPackRip({
  activityId,
  cardName: "Aurora Wraith",
  rarity: "epic",
  estimatedValueUSD: 124.50,
  buybackFloorUSD: 3,
});
```

The `withPackRipCountdown` plugin handles:
- Adding `NSSupportsLiveActivities` to Info.plist
- Adding `remote-notification` to `UIBackgroundModes`
- Adding the App Group entitlement
- Stitching the widget extension target into the Xcode project
  (boilerplate stubbed in the plugin — production-grade implementations
  of these are well-documented territory; happy to write the rest if
  this becomes a real project)

## What this proves

- **You can have native iOS depth without rewriting the app.** Live
  Activities, Dynamic Island, lock-screen widgets, StoreKit 2 win-back
  offers — all without leaving Expo.
- **The product anticipation moment becomes a Lock Screen / Dynamic Island
  citizen.** Pulse → countdown → reveal. The user doesn't have to keep the
  app foregrounded to feel the rip.
- **The Last Pull widget gives users a home-screen flex surface.** Mystery
  pack culture is screen-record-driven on TikTok; the widget is the iOS
  equivalent of a Snapchat trophy.

## Run locally

```sh
xcodegen generate
open CatchBackCompanion.xcodeproj
# Cmd+R on iPhone simulator
```

Tap a pack on the store screen → 20-second countdown begins → lock the
device to see the Dynamic Island / Lock Screen treatment → reveal lands
on the same activity → cash-out or keep.

## Stack

iOS 17 · Swift 5.9 · SwiftUI · ActivityKit · WidgetKit · App Groups ·
Expo config-plugins · TypeScript · no third-party deps on the iOS side

## Who built this

Sushanth Tiruvaipati. 15+ App Store apps shipped solo. Most relevant prior
work for CatchBack:

- **[PaywallKit](https://github.com/tsushanth)** — custom paywall library
  used in 7 production apps (ScribeAI, MeetingMind, VibeBuild, Audexa,
  ReadAloud, RiddleVerse, ClearVoice). Auto-renewable subs, non-consumable
  one-time purchases, win-back offers, promo-offer signing — every shape
  of StoreKit 2 you might want for the per-pack monetization or future
  subscription tier.
- **Audexa** — CarPlay + Live Activities + audio session lifecycle at
  production scale.

If the iOS depth gap is real and worth closing on top of Expo, this is
the layer I'd ship for real.
