# Trace — Execution Plan

> Text-based social memory map. No photos. No ads. No subscriptions. Just your words.

## Current State

Flutter + Firebase + Google Maps app. Core foundation is complete and live.

**Tech stack:** Flutter · Firebase (Auth, Firestore, Messaging, Functions) · Google Maps · Riverpod · go_router · Google Places REST API

---

## Phase 0 — Rebrand & Cleanup ✅ COMPLETE

- [x] Renamed app from "Missed Connections" → **Trace**
- [x] Updated bundle IDs → `com.traces.app`
- [x] Removed claim/verification system entirely
- [x] Removed NYC bounding box — app is now global
- [x] Removed expiry, verification fields from data model
- [x] App name on device: **Trace**

---

## Phase 1 — Core Data Model (Pin) ✅ COMPLETE

- [x] `PinType` enum (7 types: food, funny, milestone, travel, missedConnection, hiddenGem, general)
- [x] `PinPrivacy` enum (public / friends / private) — per pin, not per account
- [x] Full `Pin` model with `memoryText`, `location`, `geohash`, `locationTag`, `taggedFriendIds`
- [x] `PinRepository` with geo queries via `geoflutterfire_plus`
- [x] Firestore rules updated for `pins` collection
- [x] Old `Post` model and `post_repository.dart` deleted

**Firestore structure:**
```
/pins/{pinId}
  authorId, pinType, privacy, memoryText
  geo: { geopoint, geohash }
  locationTag?, locationTagId?, taggedFriendIds[]
  createdAt, editedAt?

/users/{uid}
  displayName, username, pinCount, isPaid
  followingIds[], followerIds[], createdAt

/tagRequests/{requestId}
  pinId, fromUserId, toUserId
  status: "pending" | "accepted" | "hidden" | "removed"
  createdAt
```

---

## Phase 2 — Bottom Navigation & Shell ✅ COMPLETE

> Goal: Persistent bottom nav bar across all main screens.

- [x] `MainShell` widget with `NavigationBar` (5 tabs)
- [x] `StatefulShellRoute.indexedStack` in go_router — 4 real branches
- [x] Detail screens (`/pin/:id`, `/conversations`) push on top without nav bar

### Tab Structure

| Tab     | Index | Behavior                                      | Screen           |
| ------- | ----- | --------------------------------------------- | ---------------- |
| Map     | 0     | Main map view                                 | `MapScreen`      |
| Pin     | 1     | Opens `LocationSearchSheet` (no branch)       | Modal only       |
| Friends | 2     | Follow / social graph                         | `FriendsScreen`  |
| Alerts  | 3     | Notifications + messages                      | `AlertsScreen`   |
| Profile | 4     | User profile + sign out                       | `ProfileScreen`  |

The **Pin tab** is a special action button — tapping it opens the location search flow rather than navigating to a screen. This mirrors common app patterns (Instagram's + button, etc.).

---

## Phase 3 — Drop a Pin Flow ✅ COMPLETE

> Goal: Streamlined 3-step pin creation triggered by map interaction or search.

- [x] Long press anywhere on map → opens create sheet with location pre-filled
- [x] Search icon in Map AppBar → `LocationSearchSheet` → opens create sheet
- [x] Pin tab → `LocationSearchSheet` → opens create sheet
- [x] Create flow: **Type → Memory → Crowd** (3 steps, no embedded map)
- [x] Google Places Autocomplete via REST API (`PlacesService`)
- [x] Location name from search pre-fills `locationTag` on pin
- [x] "Crowd" step (formerly "Privacy"): Public / Friends / Private with default per pin type

### Default Crowd (Privacy) by Pin Type

| Pin Type               | Default  |
| ---------------------- | -------- |
| Food Memory            | Friends  |
| Funny Moment           | Friends  |
| Relationship Milestone | Private  |
| Travel Memory          | Friends  |
| Missed Connection      | Public   |
| Hidden Gem             | Public   |
| General Memory         | Private  |

---

## Phase 4 — Map Toggle (Everyone / Friends / Just Me) ✅ COMPLETE

> Goal: Add a segmented control to MapScreen to filter which pins are shown.

### 4.1 Toggle Widget

Add a segmented control at the top of `MapScreen` (below AppBar):

- **Everyone** — all public pins + friends' pins + your own
- **Friends** — only pins from mutual followers
- **Just Me** — only your own pins + pins you're tagged in

### 4.2 Firestore Query Logic

| Toggle   | Query                                                                                                         |
| -------- | ------------------------------------------------------------------------------------------------------------- |
| Everyone | `privacy == "public"` OR (`privacy == "friends"` AND `authorId in followingIds`) OR `authorId == currentUser` |
| Friends  | `authorId in followingIds` AND `privacy in ["public","friends"]`                                              |
| Just Me  | `authorId == currentUser` OR `taggedFriendIds contains currentUser`                                           |

> Firestore `in` queries cap at 30 items. For large follow lists, use Cloud Functions to fan-out feeds.

### 4.3 Provider Updates

- Add `currentMapViewProvider` (StateProvider)
- Update `nearbyPinsProvider` to accept `(center, mapView)` family parameter

---

## Phase 5 — Social Layer (Follow System) ✅ COMPLETE

> Goal: Let users follow each other so the Friends toggle and Friends tab work.

### 5.1 Friends Tab (currently placeholder)

- Search users by username
- Follow / unfollow from search results
- Mutual follow = "Friends"
- Show pending follow requests

### 5.2 Firestore Follow Model

```
/follows/{followerId_followingId}
  followerId, followingId, createdAt
```

Denormalize `followingIds` on user doc for fast map queries (sync via Cloud Function).

### 5.3 Profile Screen (currently placeholder)

- Display name + username
- Pin count (public pins visible to viewer)
- Follow / Following / Followers counts
- Their public pins on a mini map or list
- Edit profile (display name, username)
- Settings: restore purchase, delete account

---

## Phase 6 — Friend Tagging ✅ COMPLETE

> Goal: Tag friends in memories with notification + accept/hide/remove flow.

### 6.1 Tag Request Flow

1. Author tags friend during pin creation → `tagRequest` doc written
2. Tagged friend gets push notification: *"Alex tagged you in a memory at Brooklyn Bridge Park"*
3. Friend opens notification → sees pin → can **Accept**, **Hide**, or **Remove**
4. If accepted → pin appears in their **Just Me** view

### 6.2 Alerts Tab (currently placeholder)

Surface tag requests, follow notifications, and future activity here:

| Event               | Alert                                          |
| ------------------- | ---------------------------------------------- |
| Friend tags you     | "Alex tagged you in a memory at [location]"    |
| Someone follows you | "Alex started following you"                   |
| Future: reactions   | "Alex reacted to your memory"                  |

---

## Phase 7 — Free Tier Gate & One-Time Purchase ✅ COMPLETE

> Goal: Enforce 25-pin limit on free tier, unlock unlimited for $2.

### 7.1 Pin Count Gate

- Track `pinCount` on user Firestore doc
- Before creating a pin: if `pinCount >= 25 && !isPaid` → show paywall
- Increment `pinCount` server-side via Cloud Function (prevent client bypass)

### 7.2 In-App Purchase

- Package: `in_app_purchase: ^3.x.x`
- Product ID: `trace_unlimited` (set up in App Store Connect + Google Play Console)
- One-time non-consumable purchase
- On purchase: set `isPaid = true` via Cloud Function (verify receipt server-side)
- Restore purchases option in Profile/Settings

### 7.3 Paywall UI

> "You've placed 25 memories. Unlock unlimited for $2 — forever."

No dark patterns. Single button. Done.

---

## Phase 8 — Pin Map Markers by Type

> Goal: Each pin type gets a distinct icon on the map.

### 8.1 Marker Icons

Replace single sticky-note marker with type-specific icons:

| Pin Type               | Icon             |
| ---------------------- | ---------------- |
| Food Memory            | Fork & knife     |
| Funny Moment           | Laughing face    |
| Relationship Milestone | Heart            |
| Travel Memory          | Plane / compass  |
| Missed Connection      | Two silhouettes  |
| Hidden Gem             | Gem / sparkle    |
| General Memory         | Pencil / note    |

Use canvas rendering (existing `StickyNoteMarker` approach) or SVG assets.

### 8.2 Map Clustering

Add `google_maps_cluster_manager`:

- Group nearby pins at low zoom levels
- Show count badge on cluster
- Expand on tap or zoom in

---

## Phase 9 — Polish & Pre-Launch

> Goal: Ship a clean, fast, stable app.

- [ ] **Offline read mode** — cache nearby pins with `hive` or local Firestore persistence
- [ ] **Pin detail screen** — full memory text, location tag link, tagged friends, share button
- [ ] **Location page** — tap a location tag to see all public pins at that place
- [ ] **Edit / delete own pin** — with confirmation dialog
- [ ] **Report a pin** — flag inappropriate public content
- [ ] **Onboarding** — explain the three map views + pin types + tab nav
- [ ] **App Store screenshots** — map toggle, pin card, create flow, bottom nav
- [ ] **Privacy policy & terms** — required for App Store submission

---

## Build Order Summary

```
Phase 0  →  Rebrand & cleanup              ✅ DONE
Phase 1  →  Pin data model                 ✅ DONE
Phase 2  →  Bottom navigation shell        ✅ DONE
Phase 3  →  Drop a pin flow               ✅ DONE
Phase 4  →  Map toggle (Everyone/Friends/Just Me)   ✅ DONE
Phase 5  →  Social layer (follows + Friends tab + Profile)   ✅ DONE
Phase 6  →  Friend tagging + Alerts tab        ✅ DONE
Phase 7  →  Free tier gate + IAP               ✅ DONE
Phase 8  →  Pin type markers + clustering
Phase 9  →  Polish + App Store prep
```

---

## Packages

| Package                       | Status    | Purpose                    |
| ----------------------------- | --------- | -------------------------- |
| `http`                        | ✅ Added  | Google Places REST API     |
| `in_app_purchase`             | Pending   | One-time $2 unlock         |
| `google_maps_cluster_manager` | Pending   | Map pin clustering         |
| `hive` + `hive_flutter`       | Pending   | Offline pin cache          |

---

## Key Files

| File                                              | Status / Notes                            |
| ------------------------------------------------- | ----------------------------------------- |
| `core/presentation/main_shell.dart`               | ✅ Bottom nav shell (StatefulShellRoute)  |
| `core/router/app_router.dart`                     | ✅ 4 shell branches + detail routes       |
| `core/services/places_service.dart`               | ✅ Google Places Autocomplete + Details   |
| `core/constants/api_keys.dart`                    | ✅ Google Maps API key                    |
| `features/map/presentation/map_screen.dart`       | ✅ Map + search icon + zoom controls      |
| `features/map/presentation/create_post_sheet.dart`| ✅ Type → Memory → Crowd (3 steps)       |
| `features/map/presentation/location_search_sheet.dart` | ✅ Places search UI                  |
| `features/map/domain/pin.dart`                    | ✅ Full Pin model                         |
| `features/map/data/pin_repository.dart`           | ✅ Geo queries                            |
| `features/friends/presentation/friends_screen.dart` | Placeholder — Phase 5                  |
| `features/notifications/presentation/alerts_screen.dart` | Placeholder — Phase 6            |
| `features/profile/presentation/profile_screen.dart` | Placeholder — Phase 5                  |
| `features/messaging/` (all)                       | ✅ DMs kept as-is                         |
| `features/auth/` (all)                            | ✅ Auth solid, no changes needed          |
