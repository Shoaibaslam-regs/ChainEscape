# Chain Escape: what data the game sends (draft for the privacy policy and Play "Data safety")

Draft, 2026-12-29. Check it again before the Play launch (Billing and AdMob will add to it).

## 1. Analytics and crash reports (Firebase / Google Analytics 4)

- **What:** anonymous play events (list below), the phone model, Android version, country (from the network, not GPS), app version, and crash reports.
- **Never sent:** name, photo, e-mail, exact location, contacts, the advertising ID (the AD_ID permission is removed from the app), the Android ID (SSAID collection off).
- **Switch:** Settings → Privacy & credits → "Share usage data" (on by default). Turning it off stops Analytics and Crashlytics at once and deletes the analytics data held on the phone.
- **Crash reports:** Java and engine (C++) crashes, plus script errors that do not crash (each place once a session, at most 25), with the screen, build, theme and tier. No personal data.
- **Test phones:** every event carries the user property `build` = `tester` / `locked` / `release`, so test play can be filtered out of reports.
- **Code:** `scripts/analytics/analytics.gd` (the only way the game sends events), `android_plugins/firebase_bridge` (Android side), `addons/firebase_bridge` (adds it to Gradle exports).

### Events

| Event | When | Values |
|---|---|---|
| screen_view | a screen or overlay opens (also Settings, Vault, Rewards, Shop during a level) | screen_name |
| level_start | a level begins | level, mode (level/daily/vault), twists, extreme, tutorial |
| level_end | won, out of moves, bomb, fire | level, mode, success, seconds, wrong_moves, stars, first_clear, reason, arrows_left |
| level_restart | restart during play | level, mode |
| tutorial_complete | last teaching level, first clear | level |
| twist_seen | a new twist's pop-up | twists, level |
| hint_used | a hint is used | level, left |
| extra_move | +1 move after running out | level, mode, source (ad/coins) |
| ad_reward | a rewarded video finished | placement (hint/extra_move), level |
| daily_solve | first solve of a Daily | streak, wrong_moves |
| streak_freeze_used / streak_lost | a missed day saved / let go | streak, left |
| daily_treasure | 20-day treasure opened | freeze |
| crown_earned | the Sovereign crown is reached | best_streak |
| vault_chest_open | a Vault chest is opened | prize |
| unlock_achievement | an achievement | achievement_id |
| checkin_claim | daily check-in gift | day, coins, diamonds |
| earn_virtual_currency | coins, diamonds or hints earned | virtual_currency_name (coins/diamonds/hints), value, source (level, daily, checkin, shop, ad, vault_chest, daily_treasure, achievement, tier_prize) |
| spend_virtual_currency | coins/diamonds spent | virtual_currency_name, value, item_name |
| shop_tab / view_item | Shop tab, item preview | tab / item_id |
| purchase | a real-money buy | item_id, currency, value, test |
| equip / theme_select | something put on | item_id, kind, from / theme |
| leaderboard_join | joins the ranking | country (the one the player picked) |
| tier_result | the week's tier result | from, to, rank, diamonds |
| photo_upload / photo_report | own photo shared / a photo reported | reason |

User properties: build, theme, tier, daily_streak, level_reached.

## 2. Online leaderboard and photos (Firebase Auth + Firestore), already live

- Anonymous sign-in (no e-mail). Stored: the player's chosen name, avatar/frame ids, country, points, tier, and the photo if they share one.
- Photo reports store only the time and a reason.

## 3. Play Console "Data safety" answers (draft)

| Data type | Collected | Shared | Purpose | Optional |
|---|---|---|---|---|
| App interactions (events above) | Yes | No | Analytics | Yes (switch) |
| Crash logs, diagnostics | Yes | No | App functionality, analytics | Yes (switch) |
| Device or other IDs (Firebase installation ID) | Yes | No | Analytics | Yes (switch) |
| Name (player's chosen name, leaderboard) | Yes | No | App functionality | Yes (only if joining) |
| Photos (own profile photo) | Yes | No | App functionality | Yes |
| Approximate location (country chosen by player) | Yes | No | App functionality | Yes |

- Data is encrypted in transit: yes (HTTPS).
- Users can ask for deletion: needs the "delete my data" button (launch to-do).

## 4. Still to do

- Consent form (Europe / UK) before ads; analytics may then need to wait for consent there.
- `purchase_start` event once Play Billing is in.
- Publish the privacy policy at a public URL and link it in Settings and the Play listing.
