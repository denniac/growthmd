# GrowthMD — Post-MVP Subscription Execution Roadmap

- **Status:** Deferred — post-MVP
- **Author:** Denilson Anachury
- **Last updated:** 2026-12-07
- **References:** `docs/BRD.md` (§3, §7), `docs/PRD.md` (§3.2, §10, §14 OQ-2/OQ-5/OQ-6), `MEMORY.md`

## 1. Current state

### Product definition (`W29`)

The commercial model is consolidated in `docs/BRD.md` §3 and `docs/PRD.md` §10 into two tiers:

- **Standard (`$39.900 COP/month`, 10% annual discount):** offline WHO calculations (`0–5` years), 5 essential indicators (`weightForAge`, `lengthHeightForAge`, `headCircumferenceForAge`, `weightForLength`/`weightForHeight`, `bmiForAge`), `P3–P97` curves, local history, single-round read-only PDF/QR sharing, local professional profile attribution, manual WHO standards sync, and electronic invoicing.
- **Premium / Complete (`$89.900 COP/month`, 15% annual discount + 10% renewal discount):** everything in Standard plus advanced anthropometry (`armCircumferenceForAge`, `tricepsSkinfoldForAge`, `subscapularSkinfoldForAge`), absolute growth velocity, preferred-metric configuration and automated analysis, complete per-child longitudinal history + full-history sharing, automatic encrypted cloud backups and cross-device restore, and automatic WHO standards sync.

### Codebase status

- **0% implemented by design** (explicitly excluded from `docs/MVP_COMPLETION_CHECKLIST.md`).
- The MVP ships all 9 WHO indicators unlocked with local-only persistence (`shared_preferences` behind `LocalStore`) and no authentication, network, or billing SDKs in `pubspec.yaml`.

## 2. Work required before execution

### A. Open product and commercial decisions (`OQ-2`, `OQ-5`, `OQ-6`)

1. **Tier split and naming (`OQ-2`):** Validate the Standard vs. Premium/Complete feature split and finalize the upper-tier commercial name (`Premium` vs. `Complete`).
2. **Initial access, expiration, and offline grace window:** Define whether onboarding uses a free trial or a free tier, what happens upon expiration (e.g., read-only access to previously saved history), and the **offline entitlement grace period** so consultations without internet (`C-001`) are never blocked mid-visit.
3. **Pricing, discounts, and invoicing:** Validate final pricing after Google Play / App Store fees and taxes, map the 10% renewal discount to store promotional-offer rules, and define how Colombian **electronic invoicing (DIAN)** is issued (app stores issue store receipts, not DIAN electronic invoices).

### B. External infrastructure (stores, accounts, and billing)

1. **Store setup:** Generate the private Android upload keystore (`android/key.properties`), register the app in Google Play Console and App Store Connect, and configure subscription products, base plans, and trial/promotional offers.
2. **Professional accounts (`BR-008`, `RN-009`, `RN-010`):** Add an authentication provider (e.g., Firebase Auth or Supabase Auth), password/account recovery, and **mandatory in-app account deletion** (required by Apple and Google Play once user accounts exist).
3. **Billing and receipt verification (`C-005`):** Integrate `in_app_purchase` or RevenueCat with server-side receipt validation and store webhooks so entitlements remain authoritative across devices.

### C. Flutter architecture and plan gating (`PR-007`)

1. **Domain and data layer:** Introduce `SubscriptionPlan` / `Entitlements` domain models, a billing service and repository behind interfaces, and locally cached entitlement state in `LocalStore` with a timestamped offline grace window.
2. **Feature gating (`PR-007`):** Gate advanced measurements (`armCircumferenceForAge`, `tricepsSkinfoldForAge`, `subscapularSkinfoldForAge`) in `GrowthMeasurements` / `GrowthCalculator` by active entitlement while keeping historical records readable.
3. **Monetization UI:**
   - Plan comparison / paywall sheet showing localized store prices and purchase CTA.
   - Mandatory **Restore purchases** action (App Store requirement) and link to store subscription management.
   - Account/plan entry in `UserProfileDrawer` with explicit handling for offline, pending-purchase, and failure states.
4. **Tests:** Add billing/entitlement fakes in `test/support/`, unit tests for subscription/entitlement view models, and widget tests for paywall and plan gating.

### D. Unbuilt `Premium (Complete)` differentiating features

1. **Growth velocity UI:** Wire the existing, unit-tested `GrowthVelocityCalculator` (`lib/domain/calculators/growth_velocity_calculator.dart`) into measurement/results views (absolute units only; no velocity percentiles per `PRD.md` §9.6).
2. **Automated analysis and preferred metrics:** Implement per-professional metric preferences and automated longitudinal insights.
3. **Longitudinal history sharing:** Extend PDF/QR or export workflows beyond single-round reports to share a child's full history.
4. **Encrypted cloud backup and cross-device restore (`OQ-5`, `C-006`, `NFR-005`):** Design and build encrypted cloud storage and multi-device sync/restore for patients and measurements.
5. **WHO standards remote sync (`RN-011`):** Build product-controlled standards updates (manual trigger on Standard, automatic on Premium) without breaking offline operation of installed tables.

### E. Legal and store compliance

1. **Privacy policy updates:** Update `PRIVACY.md`, `web_viewer/privacy/index.html`, and `PrivacyPolicySheet` before enabling online accounts, billing telemetry, or cloud backups (as required by §9 of the privacy policy).
2. **Terms of Use / EULA:** Publish Terms of Use / EULA required by Apple for auto-renewable subscriptions.
3. **Store declarations:** Update Google Play Data Safety, Apple Privacy Nutrition Labels, and `ios/Runner/PrivacyInfo.xcprivacy` to reflect account, billing, and cloud data collection.
4. **Colombian data protection (Ley 1581 de 2012 / Decreto 1377 de 2013):** Enforce encryption in transit and at rest, authorization flows, and data-processing agreements for minors' health data stored off-device.

## 3. Recommended phased rollout

1. **Phase 1 — Monetization foundation:** Resolve `OQ-2`, implement professional accounts + store billing + paywall + offline-safe entitlements, and gate existing advanced indicators plus wired growth velocity.
2. **Phase 2 — Cloud continuity & longitudinal value:** Add encrypted cloud backups/restore, full-history sharing, automated analysis/preferred metrics, and remote WHO standards sync.
