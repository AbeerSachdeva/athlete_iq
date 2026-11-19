# Athlete community — working title pending

A Flutter community app for athletes to talk about training, share the difficult days, and celebrate progress.

The default app now opens the community experience:

- Responsive conversation list, group chat, and community information panel.
- Five starter communities for everyday training, running, strength, recovery, and life outside sport.
- Search, joined-group filtering, joining/leaving groups, and creating new groups.
- Local message sending with timestamps and a training session card.
- Training feed with post creation and encouragement reactions.
- Phone navigation with a dedicated conversation view; expanded desktop layout.

Run with `flutter run`. Validate with `flutter analyze` and `flutter test`.

This is an interactive prototype with sample conversations. Messages, membership, groups, and posts are held in memory and reset on restart. Real accounts, cross-device messaging, notifications, media uploads, moderation, and persistent storage require backend integration. The app has no final product name.

The previous training prototype is retained in the source, including its existing tests and screens.

To run the original ATHLETEIQ training app separately:

```sh
flutter run -t lib/main_training.dart -d chrome --web-port=7359
```

---

# ATHLETEIQ

Flutter capstone prototype for smart training, recovery education, and sports venue inspections.

## Run

```sh
flutter pub get
flutter run
```

## Validate

```sh
flutter analyze
flutter test
```

## Included

- Responsive performance interface with charcoal surfaces, lime actions, blue/violet metric rings, a responsive split welcome screen, and an athlete game plan.
- Interactive energy check-in (self-reported), configurable session goals, and visit-only session completion history. No simulated biometric readings.
- Dashboard, protocols, and recovery sport pickers reflect the signed-in profile, including custom sports.
- Distinct basketball, football, running, tennis, and swimming warm-up and cool-down plans with timed steps and movement cues.
- Custom sports use an explicitly labeled general routine; comma-separated custom entries are split and deduplicated.
- Warm-up and cool-down entry points with timed sport-focused movement previews, pause/resume, step navigation, and mirrored illustration.
- Welcome, create-account, and sign-in pages with form validation.
- Session-only demo accounts with name, email, role, multiple sports, and custom Other sports.
- Profile panel and sign-out flow.
- Athlete-only signup and profiles; no role selector.
- Optional camera setup at signup and live camera mirror in sessions, with explicit permission, denied/missing-camera handling, lifecycle cleanup, and an off switch. No recording, uploads, or microphone.
- Recovery categories with clinician-review placeholders.
- Venue inspections with six checklist items and in-memory history.

## Prototype boundaries

All state resets on restart. No production authentication, backend, automatic pose tracking or form correction, exercise video, or durable storage is connected. Camera preview is implemented with the Flutter camera plugin for web, iOS, and Android; hardware permission acceptance requires a real device/browser check. The supplied logo is recreated as a scalable Flutter vector graphic, including the brain/runner mark, wordmark, and tagline. It is a recreation rather than the original raster image.

The sport-focused routines are educational drafts, not validated clinical or injury rehabilitation protocols. Personalization uses the selected sport, not medical history, fitness level, or injury assessment. Research papers, clinical exercise plans, and three verified Philippine physician approvals must be supplied and reviewed before clinical use. No approval or rating outcome is claimed.

## General exercise references

General warm-up and gradual cool-down principles were checked against [NHS warm-up guidance](https://www.nhs.uk/live-well/exercise/how-to-warm-up-before-exercising/) and [NHS cool-down guidance](https://www.nhs.uk/live-well/exercise/how-to-stretch-after-exercising/). These references do not validate the app’s specific sequences or timings.
