# Missed Connections — Technical Plan

## Core Features

- Map-based UI (Google Maps) focused on NYC
- Users pin "sticky notes" to specific locations
- Notes are text-only (no photo/video uploads, ever)
- Each note includes: description, short story/memory, and **one verification question**
- Browsing is open to logged-in users
- "Claiming" a connection requires answering the verification question correctly
- Warm, cozy, wholesome aesthetic

---

## 1. Mobile Framework

| Option | Pros | Cons |
|---|---|---|
| **React Native** | Huge ecosystem, one codebase for iOS + Android, strong Google Maps libraries | Performance slightly below native for heavy map interactions |
| **Flutter** | Beautiful UI out of the box (great for the "cozy" aesthetic), strong map support, single codebase | Smaller talent pool than React Native, Dart is less common |
| **Swift (iOS) + Kotlin (Android)** | Best performance, best native map integration | Two codebases to maintain, 2x the work |

**Recommendation:** **Flutter** — the app is heavily aesthetic-driven (warm, cozy, handcrafted feel) and Flutter gives the most control over custom UI/animations with its widget system. The sticky-note visuals, map overlays, and warm color palette will be easier to nail. React Native is also a solid choice if the team already knows JavaScript/TypeScript.

---

## 2. Backend & API

| Option | Why |
|---|---|
| **Node.js (Express or Fastify)** | Lightweight, huge ecosystem, pairs well with React Native |
| **Python (FastAPI or Django)** | Great if you want built-in admin panel (Django), strong moderation tooling |
| **Firebase (Backend-as-a-Service)** | Fastest to MVP — auth, database, hosting all included |

**Recommendation:** **Firebase** for MVP, migrate to a custom backend later if you scale.

- **Firebase Auth** — handles login (email, Google, Apple Sign-In) out of the box
- **Cloud Firestore** — NoSQL database perfect for location-based documents (each "sticky note" is a document with lat/lng, text, verification Q&A)
- **Firebase Security Rules** — enforce text-only (reject any binary/media uploads at the database level)
- **Cloud Functions** — serverless functions for verification logic, moderation, etc.

If you want more control from day one, **Supabase** (open-source Firebase alternative) with PostgreSQL + PostGIS for geospatial queries is excellent.

---

## 3. Database Design (Core Entities)

```
users
├── id
├── display_name (anonymous or chosen alias)
├── email
├── created_at
└── city (default: "nyc")

posts (the "sticky notes")
├── id
├── author_id → users.id
├── location (lat, lng)
├── location_name (e.g., "Washington Square Park bench")
├── description (what they were wearing, looked like)
├── story (the memory / interaction)
├── verification_question (text)
├── verification_answer_hash (hashed, never exposed)
├── status (active, claimed, expired, flagged)
├── created_at
└── expires_at (optional — notes could fade after 30/60/90 days)

claims (connection attempts)
├── id
├── post_id → posts.id
├── claimer_id → users.id
├── answer_submitted
├── is_correct (boolean)
├── created_at
└── attempt_count (rate-limit abuse)

conversations (unlocked after successful claim)
├── id
├── post_id → posts.id
├── participant_ids [author_id, claimer_id]
└── created_at

messages
├── id
├── conversation_id → conversations.id
├── sender_id → users.id
├── text (text only)
└── created_at
```

---

## 4. External Integrations

| Integration | Purpose |
|---|---|
| **Google Maps SDK** (Maps SDK for Android/iOS) | Core map UI, pin placement, custom marker styling (sticky-note icons) |
| **Google Places API** | Reverse geocoding — turn lat/lng into readable location names |
| **Firebase Auth** or **Auth0** | User authentication (email, social login, Apple Sign-In required for iOS) |
| **Firebase Cloud Firestore** or **Supabase/PostgreSQL+PostGIS** | Database with geospatial query support |
| **OpenAI Moderation API** or **Perspective API** (Google) | Content moderation — flag inappropriate, hateful, or explicit text before publishing |
| **SendGrid** or **Firebase Cloud Messaging** | Notifications — "Someone is trying to claim your missed connection!" |
| **RevenueCat** (optional) | If you ever add a premium tier |
| **Sentry** | Error tracking and crash reporting |
| **PostHog** or **Mixpanel** | Analytics — which areas of NYC get the most pins, engagement metrics |

---

## 5. Key Technical Challenges & Solutions

### Challenge 1: Verification system must be cheat-proof

- Hash the answer (normalize: lowercase, trim whitespace) before storing
- Allow fuzzy matching (e.g., Levenshtein distance) so "blue jacket" matches "a blue jacket"
- Rate-limit claim attempts (max 3 per post per user) to prevent brute-forcing
- Never expose the answer or question hint to the API response for the poster themselves

### Challenge 2: Content moderation (keeping it wholesome)

- Run every post through a moderation API before publishing
- Add a community "flag" button on every post
- Auto-hide posts with N flags, queue for manual review
- Banned word list as a first-pass filter
- No photos/videos: enforce at the API level (reject any non-text payload), not just the UI

### Challenge 3: Map performance with many pins

- Use **marker clustering** (Google Maps supports this natively) — group nearby pins at lower zoom levels
- Load pins within the visible map bounds only (geo-bounded queries)
- Paginate results — don't load all NYC pins at once

### Challenge 4: Privacy & safety

- Users should be semi-anonymous (display names, no real names required)
- Location pins should have slight fuzzing (don't allow pinpoint exact addresses)
- Conversations should have a "block & report" function
- Add clear community guidelines in onboarding

---

## 6. The "Cozy Coffee Shop" Aesthetic

- **Color palette:** Warm browns, creams, muted oranges, soft yellows (think parchment, coffee stains, warm lighting)
- **Typography:** Handwritten or rounded serif fonts (Google Fonts: Caveat, Nunito, Lora)
- **Sticky notes:** Custom map markers styled as post-it notes with slight rotation/shadow — Flutter's `CustomPainter` or React Native's SVG libraries handle this well
- **Animations:** Subtle — notes "peel" onto the map, gentle floating idle animation
- **Sound design (optional):** Soft ambient cafe sounds when browsing the map

Flutter excels here because you have pixel-level control over every widget.

---

## 7. Suggested MVP Scope

For a first version, keep it tight:

1. Email + Apple Sign-In authentication
2. Google Maps centered on NYC with pin browsing
3. Create a sticky note (pin location, write description + story, set verification Q&A)
4. Browse and read sticky notes on the map
5. Attempt to claim a connection (answer the question)
6. If correct → unlock a simple messaging thread
7. Basic moderation (word filter + flag button)
8. Push notification when someone claims your post

**What to defer to v2:** expiring/fading notes, neighborhoods/zones, "trending" areas, curated stories feed, expansion beyond NYC.

---

## 8. Recommended Tech Stack Summary

```
Frontend:      Flutter (Dart) or React Native (TypeScript)
Maps:          Google Maps SDK + Places API
Backend:       Firebase (Auth + Firestore + Cloud Functions)
               OR Supabase (PostgreSQL + PostGIS + Edge Functions)
Moderation:    Perspective API or OpenAI Moderation API
Notifications: Firebase Cloud Messaging
Analytics:     PostHog or Mixpanel
Error tracking: Sentry
CI/CD:         Codemagic (Flutter) or EAS (React Native/Expo)
```
