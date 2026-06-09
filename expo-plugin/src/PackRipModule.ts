// PackRipModule.ts
//
// JS surface for the native iOS module the config plugin injects. This is
// the API the React Native (Expo) app calls. Each method is a thin wrapper
// over an NSObject + RCT_EXPORT_METHOD on the iOS side — that bridge code
// lives in ios/PackRipModule.swift and is registered via the config
// plugin's withXcodeProject step (see withPackRipCountdown.ts).
//

import { NativeModulesProxy } from 'expo-modules-core';

const PackRipModule = NativeModulesProxy.PackRipModule ?? {};

export type StartPackRipInput = {
  packId: string;
  packName: string;
  secondsRemaining?: number;
  buybackFloorUSD?: number;
};

export type RevealPackRipInput = {
  activityId: string;
  cardName: string;
  rarity: 'common' | 'uncommon' | 'rare' | 'epic' | 'legendary' | 'mythic';
  estimatedValueUSD: number;
  buybackFloorUSD: number;
};

/**
 * Starts a Live Activity with the countdown phase. Returns the activityId
 * the host app should hold onto so it can call `revealPackRip` later.
 */
export async function startPackRip(input: StartPackRipInput): Promise<string> {
  return PackRipModule.startPackRip(input);
}

/**
 * Pushes a reveal into an existing Live Activity. Replaces the countdown
 * card with the card-name + rarity + estimated-value + buyback-floor cell.
 */
export async function revealPackRip(input: RevealPackRipInput): Promise<void> {
  return PackRipModule.revealPackRip(input);
}

/**
 * Ends a Live Activity early (e.g. user dismissed reveal from the app).
 */
export async function endPackRip(activityId: string): Promise<void> {
  return PackRipModule.endPackRip(activityId);
}

/**
 * Writes the most recent pull into the App Group container so the Last
 * Pull WidgetKit widget can render it. Call after the user "keeps" a card.
 */
export async function setLastPull(input: {
  cardName: string;
  rarity: string;
  estimatedValueUSD: number;
}): Promise<void> {
  return PackRipModule.setLastPull(input);
}
