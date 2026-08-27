# BasicSetup

A reusable **SwiftUI + MVVM starter architecture** for iOS 17+, built around one generic,
Alamofire-backed networking layer. Verified: this exact project **builds and its test suite
passes** under Xcode 26.6 / Swift 6 (language mode 6.0) / Alamofire 5.12.0 on the iOS 17.0
simulator.

Its purpose is to be the foundation you fork/copy for a new real app — not a finished app itself.

---

## 1. Technology Stack

| | |
|---|---|
| Language | Swift 6.0 (Swift 6 language mode, strict concurrency) |
| UI | SwiftUI, `NavigationStack`, `@Observable` (Observation framework) |
| Min. deployment target | **iOS 17.0** |
| Networking | [Alamofire](https://github.com/Alamofire/Alamofire) 5.12.0, via Swift Package Manager |
| Concurrency | `async`/`await`, `Task`, `@MainActor`, `Sendable` — no `DispatchQueue` |
| Dependency management | Swift Package Manager only |
| Project generation | [XcodeGen](https://github.com/yonaskolb/XcodeGen) (`project.yml` → `.xcodeproj`) |

There is deliberately no other third-party dependency — no image-caching library, no DI
framework, no reactive framework. See §16 (Remote Images) for why `AsyncImage` is enough here.

---

## 2. Architecture

```
SwiftUI View → ViewModel (@MainActor, @Observable) → Service → APIManager → Alamofire → Backend
```

- **View** — presentation and user interaction only. Never touches `APIManager` or Alamofire.
- **ViewModel** — `@MainActor @Observable`. Owns UI state (`ViewState`), validates input, calls a
  `Service`, maps results into state.
- **Service** (`AuthService`, `UserService`) — feature-specific API calls. Depends on
  `APIClientProtocol` (not the concrete `APIManager`) for testability.
- **APIManager** — the single generic networking layer (`get`/`post`/`put`/`patch`/`delete`).
  Every feature routes through it. **Never** create a second `Session` or a
  `LoginAPIManager`/`UploadAPIManager`-style one-off networking type.

### Why some suggested files were merged or dropped

The brief's folder structure is a great default; this project deviates in a few small,
deliberate ways — each one to avoid an abstraction that would duplicate another:

- **No `HTTPMethod.swift`** — `APIEndpoint` uses Alamofire's own `HTTPMethod` directly. Redeclaring
  it would just be a second enum that has to stay in sync with Alamofire's.
- **No separate `NavigationManager.swift`** — `AppRouter` *is* the navigation manager. A second
  type wrapping it would be a pass-through with no behavior of its own.
- **No `BaseViewModel.swift`** — see `ViewModels/ViewState.swift`'s doc comment. `@Observable`
  tracks properties on the class it's attached to; a superclass/subclass split needs the macro
  applied at both levels, which is fragile. A shared `ViewState<Value>` enum, held as a plain
  property on each ViewModel, gets the same de-duplication without the inheritance.
- **No `ReachabilityManager.swift`** — folded into `Networking/NetworkMonitor.swift`, since
  `NWPathMonitor` is inherently a networking concern.
- **`AuthenticationState` lives in `Core/Session/`** — it's the one piece of state that both the
  Networking layer (401 → forced logout, via `SessionExpirationHandling`) and the View layer
  (Login vs. Home) need to agree on, so it sits in `Core` rather than under either.

---

## 3. Folder Structure

```
BasicSetup/
├── project.yml                     XcodeGen project definition (source of truth for the .xcodeproj)
├── BasicSetup/
│   ├── App/                        BasicSetupApp.swift, AppConfiguration.swift
│   ├── Core/
│   │   ├── Constants/               AppConstants, APIConstants, HTTPConstants
│   │   ├── Extensions/              View/String/Encodable/Data/URL +Extensions
│   │   ├── Utilities/               Logger, AppUtility
│   │   ├── Storage/                 UserDefaultsManager, KeychainManager
│   │   └── Session/                 AuthenticationState
│   ├── Networking/                  APIManager, APIClientProtocol, APIEndpoint, APIError,
│   │                                 APIResponse, MultipartFile, NetworkMonitor, NetworkSession,
│   │                                 RequestInterceptor
│   ├── Models/                      Common/, Auth/, User/
│   ├── Services/                    AuthService, UserService
│   ├── ViewModels/                  ViewState, LoginViewModel, HomeViewModel, ProfileViewModel
│   ├── Navigation/                  AppRoute, AppRouter
│   ├── Views/                       Root/, Authentication/, Home/, Profile/
│   ├── Components/                  CommonButton, CustomTextField, SecureTextField, LoadingView,
│   │                                 EmptyStateView, ErrorView, ToastView, UserCell
│   └── Assets.xcassets
└── BasicSetupTests/                 APIManagerTests, LoginViewModelTests, KeychainManagerTests,
                                       Mocks/ (MockURLProtocol, MockAuthService)
```

---

## 4. How to Create This Project in Xcode

The project ships as a **[XcodeGen](https://github.com/yonaskolb/XcodeGen) `project.yml`**, not a
hand-authored `.xcodeproj` — this keeps the project definition text-diffable and avoids `.pbxproj`
merge conflicts. Generating and opening it:

```bash
brew install xcodegen        # one-time
cd BasicSetup
xcodegen generate
open BasicSetup.xcodeproj
```

Xcode resolves the Alamofire Swift Package automatically on first open/build (Package.swift
dependency is already declared in `project.yml`; no manual "Add Package Dependency" step needed).
If you'd rather add Alamofire by hand instead of regenerating: **File → Add Package Dependencies…**
→ `https://github.com/Alamofire/Alamofire.git` → **Up to Next Major, from 5.9.1**.

Build target: **BasicSetup**, min iOS **17.0**. Run on any iOS 17+ simulator or device.

To change any project setting (deployment target, bundle ID, new source folders), edit
`project.yml` and re-run `xcodegen generate` — don't hand-edit the generated `.xcodeproj`.

---

## 5. Environment / Base URL Configuration

`App/AppConfiguration.swift`:

```swift
enum AppEnvironment {
    case development, staging, production
    var baseURLString: String { ... }   // placeholder URLs — replace with your real ones
}

enum AppConfiguration {
    static let current: AppEnvironment = .development   // ← change this to switch environments
}
```

This is a compile-time switch for simplicity. For a real app, promote this to per-scheme
`.xcconfig` files (`Debug-Development.xcconfig`, `Debug-Staging.xcconfig`, `Release-Production.xcconfig`)
that each set an `API_BASE_URL` build setting, read via `Bundle.main.infoDictionary`, so
Development/Staging/Production become distinct **Xcode schemes** you pick from the scheme menu
instead of a code change + rebuild.

No secrets are hardcoded here, and none should be — anything embedded in the app binary can be
extracted by anyone who has the app, so it was never truly secret to begin with. True secrets
(API keys that grant privileged access) belong server-side, behind your own backend.

---

## 6. Adding a New API — the whole point of this template

1. **Add the endpoint** to `Networking/APIEndpoint.swift`:
   ```swift
   case createPost
   // path: "/posts", method: .post
   ```
2. **Add request/response models** under `Models/` if needed (`Encodable` request, `Decodable` response).
3. **Add a method to the relevant `Service`** (or a new one, following `AuthService`/`UserService`):
   ```swift
   func createPost(title: String) async throws -> PostModel {
       try await apiClient.post(endpoint: .createPost, parameters: ["title": title],
                                 files: nil, requiresAuth: true, headers: nil, uploadProgress: nil)
   }
   ```
4. **Call the Service from a ViewModel**, mapping the result into `ViewState`.
5. **Bind the ViewModel to a View.**

No networking code is ever rewritten — everything above flows through the existing `APIManager`.

---

## 7. Calling the API

```swift
// GET
let user: UserModel = try await APIManager.shared.get(endpoint: .profile)

// POST — JSON only (files: nil)
let login: LoginResponse = try await APIManager.shared.post(
    endpoint: .login, parameters: ["email": email, "password": password],
    files: nil, requiresAuth: false
)

// POST — one image
let upload: UploadResponse = try await APIManager.shared.post(
    endpoint: .uploadProfile, files: [profileImageFile], requiresAuth: true
)

// POST — multiple images, a video, and a document, all at once
let upload: UploadResponse = try await APIManager.shared.post(
    endpoint: .uploadProfile, files: [image1, image2, video, document], requiresAuth: true
)

// PUT / PATCH — same shape as POST, JSON-only unless `files` is non-empty
let updated: UserModel = try await APIManager.shared.put(
    endpoint: .updateProfile, parameters: ["name": "Jane"]
)

// DELETE — with an empty/ack response
let _: EmptyResponse = try await APIManager.shared.delete(endpoint: .deleteAccount)
```

`files == nil` (or `[]`) → plain JSON body. A non-empty `files` array → automatic
`multipart/form-data`, with `parameters` sent as the multipart's regular form fields. **One**
`post`/`put`/`patch` implementation handles both — see `APIManager.requestJSON`/`requestMultipart`.

### Token authentication

```swift
try await APIManager.shared.get(endpoint: .profile, requiresAuth: true)   // attaches Bearer token
try await APIManager.shared.post(endpoint: .login, ..., requiresAuth: false) // no token attached
```

The same `APIManager` handles both — there's no separate authenticated/unauthenticated client.
Internally, `requiresAuth` is carried as a temporary `X-Requires-Auth` marker header that
`AuthenticationInterceptor.adapt(_:)` reads, strips, and (only when present) resolves into a real
`Authorization: Bearer <token>` header read fresh from the Keychain on every attempt — see
`Networking/RequestInterceptor.swift`.

### Upload progress

```swift
try await APIManager.shared.post(
    endpoint: .uploadProfile, files: [video], requiresAuth: true,
    uploadProgress: { fraction in /* 0.0...1.0, called on an arbitrary queue */ }
)
```
`ProfileViewModel.uploadMedia(_:)` shows the pattern for hopping each update back onto
`@MainActor` before touching `@Observable` state.

### Request cancellation

Every call is a plain `async` function — if its owning `Task` is cancelled, `APIManager` cancels
the underlying Alamofire `Request` too (see `performCancellable(_:)`, built on
`withTaskCancellationHandler`). A `.task { }` attached to a `View` that disappears cancels its
in-flight request automatically.

---

## 8. Error Handling

`APIManager` never lets a raw `AFError`/`URLError` escape — every failure becomes a case of
`Networking/APIError.swift`:

```swift
enum APIError: Error {
    case invalidURL, noInternetConnection, timeout, cancelled
    case unauthorized, forbidden, notFound
    case validationError(message: String, fieldErrors: [String: [String]]?)
    case serverError(statusCode: Int, message: String?)
    case decodingFailed, encodingFailed, unexpectedEmptyResponse
    case apiMessage(String), unknown(String)
}
```

Each case has a `.userMessage` — a UI-safe string a `ViewModel` puts straight into `ViewState.error`
or an alert. The backend error body parser (`APIManager.parseAPIError`) tries, in order:
`{"errors": {"field": ["msg"]}}` (422 validation), then `{"message": "..."}` /
`{"success": false, "message": "..."}`, falling back to a generic message per status code — it
doesn't assume one fixed error shape.

### Loading / empty / error state

```swift
enum ViewState<Value: Equatable> {
    case idle, loading, loaded(Value), empty, error(APIError)
}
```
Every ViewModel exposes one `state: ViewState<...>`; every list/detail View switches on it and
renders `LoadingView` / `EmptyStateView` / `ErrorView` / content accordingly — see `HomeView`.

---

## 9. Navigation

`Navigation/AppRouter.swift` is a `@MainActor @Observable` class injected into the environment
from `RootView` (`.environment(router)`), read anywhere via `@Environment(AppRouter.self)`:

```swift
router.push(.profile)                       // push
router.pop()                                // pop
router.popToRoot()                          // pop to root
router.presentSheet(.profile)               // sheet
router.presentFullScreen(.detail(id: "1"))  // full-screen cover
router.dismiss()                            // dismiss sheet/full-screen
router.showAlert(AlertMessage(title: "...", message: "..."))  // alert
```

Routes are one `Hashable, Identifiable` enum (`AppRoute`), each mapped to a destination View via
`destinationView()` — the same enum is what a future deep-link handler would parse a `URL` into
(`AppRouter.handleDeepLink(_:)` is already wired for this; only the URL → `AppRoute` parsing is
left to add). Uses `NavigationStack(path:)`, never the deprecated `NavigationView`.

---

## 10. Authentication Flow

```
App Launch → RootView → SplashView → AuthenticationState.restoreSession() → Keychain token?
    ├── YES → .authenticated → Home
    └── NO  → .unauthenticated → Login
```

`Core/Session/AuthenticationState.swift` is the **single** source of truth for this decision —
`RootView` is the only place that reads `.status` and switches between flows; no other View
independently decides it. `SplashView` is pure presentation; `RootView` triggers
`restoreSession()` in a `.task`.

This sample backend has no session-validation endpoint, so a stored access token is trusted until
a real request proves it stale (via the 401 → refresh flow below). If your backend has one
(`GET /session`, etc.), call it inside `restoreSession()` and treat failure as `.unauthenticated`.

### Login

`LoginView → LoginViewModel → AuthService → APIManager → POST /login → AuthenticationState.login(response:)`
saves the access/refresh tokens and user to the Keychain and flips `status` to `.authenticated`;
`RootView` reacts and swaps to `HomeView` — no imperative "navigate to home" call anywhere.

### Logout

```swift
authState.logout()   // AuthenticationState.logout()
```
Clears the Keychain session, resets `currentUser`, flips `status` to `.unauthenticated`.
`RootView.onChange(of: authState.status)` calls `router.popToRoot()` on any status change, so a
logout never leaves a stale pushed screen behind when Login reappears.

### Token refresh (401 handling)

```
Request → 401 → AuthenticationInterceptor.retry() → TokenRefreshCoordinator (single-flight)
    → POST /refresh-token → save new access/refresh tokens → .retry
        → adapt() re-runs → picks up new token → original request retried once
```
- **Single-flight**: `TokenRefreshCoordinator` is an `actor`; concurrent 401s all `await` the same
  in-flight refresh `Task` instead of firing N refresh calls.
- **No infinite loops**: `maxRetryCount = 1` — a request that 401s again *after* a refresh fails
  outright with `.unauthorized` rather than refreshing forever.
- **Definitive failure** (no refresh token, or the refresh call itself fails) clears the Keychain
  and calls `AuthenticationState.handleSessionExpired()` (via the `SessionExpirationHandling`
  protocol — Networking doesn't import the Session layer directly, see `RequestInterceptor.swift`),
  forcing the user back to Login.

  **Backend-specific hook**: `TokenRefreshCoordinator.performRefresh()` currently POSTs
  `{"refresh_token": ...}` to `APIEndpoint.refreshToken` and decodes the same shape `LoginResponse`
  uses. Swap the request body / response type there for your backend's actual refresh contract.

---

## 11. Storage

- **`KeychainManager`** — access token, refresh token, and the current user. Generic
  `save/read/readString/readData/delete/clearAll` plus typed convenience methods
  (`saveAccessToken`, `getRefreshToken`, `clearSession`, ...). **Tokens/passwords never go into
  `UserDefaults`.**
- **`UserDefaultsManager`** — non-sensitive prefs only (`hasCompletedOnboarding`,
  `selectedLanguage`, `isFirstLaunch`).

---

## 12. Pagination

`Models/Common/PaginationModel.swift`:
```swift
struct PaginationInfo { let currentPage, pageSize, totalPages, totalRecords: Int; var hasNextPage: Bool }
struct PaginatedResult<Item> { let items: [Item]; let pagination: PaginationInfo }
```
`HomeViewModel` demonstrates the full cycle: `loadFirstPage()` for initial load/pull-to-refresh,
`loadNextPageIfNeeded(currentItem:)` called from each row's `.task` (see `HomeView.userList`),
appending page N+1 once the user scrolls near the end. `isLoadingNextPage` guards against firing
a second page-load while one is already in flight. The exact page/limit query param names and
response envelope are placeholders (`APIConstants.QueryKey`, `PaginatedResult`'s `CodingKeys`) —
adjust them to match your backend.

---

## 13. Uploads / Media Picking

`MultipartFile` is the one type `APIManager` understands for any attachment:
```swift
struct MultipartFile { let data: Data; let name: String; let fileName: String; let mimeType: String }
```
`name` is the multipart field name — pass the same `name` on several files to upload them under
one array field (`images[]`, `files[]`, whatever your backend expects; nothing is hardcoded).
Helpers: `MultipartFile.image(_:)` (`UIImage` → JPEG), `.data(_:name:fileName:mimeType:)`,
`.url(_:name:)` (reads a file `URL`, e.g. from a document picker, and infers its MIME type).

`ProfileView` demonstrates both pickers required by §60/61 of the spec, each converting its result
into a `MultipartFile` and calling the same `ProfileViewModel.uploadMedia(_:)`:
- **`PhotosPicker`** (iOS 16+ system picker, no photo-library permission string needed) for images.
- **`.fileImporter`** (system document browser) for documents (PDF/DOCX/XLS/TXT/ZIP/...).

Camera capture or a custom video picker would follow the same pattern — produce a `MultipartFile`,
hand it to the same `uploadMedia`/`APIManager.post(files:)` path; no networking code changes.

---

## 14. Remote Images

`UserCell` uses the built-in `AsyncImage` (iOS 17+) — no third-party image library. If you need
disk/memory caching later, swap `AsyncImage` for a caching wrapper (e.g. Kingfisher, or a small
`URLCache`-backed one) behind the same call sites; nothing else in the app needs to change since
nothing else references `AsyncImage` directly.

---

## 15. Reusable UI

`Components/`: `CommonButton` (loading/disabled states), `CustomTextField`, `SecureTextField`
(show/hide toggle), `LoadingView`, `EmptyStateView`, `ErrorView` (with retry), `ToastView`
(`.toast($viewModel.toast)` view modifier, success/error/info, auto-dismisses), `UserCell`.
SwiftUI has no UIKit-style register/dequeue step — `List`/`ForEach` already reuse row views
efficiently, so a plain reusable `View` like `UserCell` is the direct equivalent.

Alerts: a ViewModel sets `var alert: AlertMessage?` (title/message/confirm/cancel/destructive
flag/action closure); the View renders it via the modern, non-deprecated
`.alert(_:isPresented:presenting:actions:message:)` API — see `ProfileViewModel.confirmLogout()`
+ `ProfileView`.

---

## 16. Network Monitoring

`NetworkMonitor` (`@MainActor @Observable`, wraps `NWPathMonitor`) exposes `isConnected` for an
offline banner. It's advisory only — `APIManager` does **not** consult it before firing a request;
real requests still run and fail on their own merit (`.noInternetConnection`), since a path
monitor can lag behind reality (captive portals, VPNs, etc.).

---

## 17. Logging

`Core/Utilities/Logger.swift` wraps `os.Logger`. `AppLogger.network(_:)` is compiled out entirely
in Release builds (`#if DEBUG`) and only enabled at all when `AppConfiguration.isLoggingEnabled`
is true (development only, even in DEBUG — see `AppEnvironment.isLoggingEnabled`).
`NetworkSession`'s `NetworkLogger` redacts the `Authorization` header before logging. **Never**
log passwords or raw tokens anywhere else either.

---

## 18. Testing

```bash
xcodegen generate   # if you haven't already
xcodebuild -project BasicSetup.xcodeproj -scheme BasicSetup \
  -destination 'platform=iOS Simulator,name=iPhone 17' test
```
(Or ⌘U in Xcode.) 18 tests, all passing against Xcode 26.6 / Alamofire 5.12.0 as of this writing.

- **`APIManagerTests`** — exercises the *real* `APIManager` against `MockURLProtocol` (no network,
  no live backend): successful GET/POST, decoding failure, HTTP 500 with a backend error message,
  401 → `.unauthorized`, and that `requiresAuth` correctly attaches/omits the Bearer token.
- **`LoginViewModelTests`** — login success/failure/loading state, via `MockAuthService`
  (`AuthServiceProtocol`) — no networking involved.
- **`KeychainManagerTests`** — save/read/overwrite/delete/`clearSession`, each test using its own
  Keychain `service` namespace so tests can't collide with each other or the real app's session.

Two valid seams to mock at, pick whichever a given test needs: `APIClientProtocol` (what
`Service`s depend on) for Service-level tests, or one layer up at `AuthServiceProtocol`/
`UserServiceProtocol` for ViewModel-level tests.

### Writing a new test
Add a method to an existing suite, or a new `XCTestCase` file under `BasicSetupTests/`. For
anything hitting `APIManager`, follow `APIManagerTests.makeManager(...)`: build a `Session` on a
`URLSessionConfiguration` with `MockURLProtocol` installed, set `MockURLProtocol.stubHandler`, and
inject that `Session` via `APIManager(baseURL:session:)`.

---

## 19. Adding a New Screen

1. Add a `case` to `AppRoute` and a branch in `AppRoute.destinationView()`.
2. Create the `View` under `Views/<Feature>/`.
3. Create a `@MainActor @Observable` `ViewModel` for it (owns a `ViewState`, calls a `Service`).
4. Add/extend a `Service` if it needs new API calls (see §6).
5. Navigate to it with `router.push(.yourRoute)` / `presentSheet` / `presentFullScreen`.

---

## 20. Security Checklist

- ✅ Tokens/refresh tokens/current user in **Keychain**, not `UserDefaults`.
- ✅ No tokens or passwords in any log line.
- ✅ `Authorization` header redacted in request logging.
- ✅ `logout()`/an unrecoverable 401 both fully clear the Keychain session and navigation state.
- ⚠️ `AppConfiguration`'s base URLs are placeholders — use HTTPS in staging/production; only
  relax App Transport Security for `localhost` during local development, and only in DEBUG.
- ⚠️ Nothing shipped inside an app binary is truly secret — don't embed privileged API keys client-side.

---

## 21. Swift 6 Concurrency Notes

A few spots needed a deliberate, commented workaround rather than a default — worth knowing about
if you extend this code:

- **Alamofire's `Parameters`** is `[String: any Sendable]` in current (5.1x) Alamofire, not the
  older `[String: Any]` — `Encodable.asParameters()` casts to `Parameters` directly for this
  reason (see the doc comment there).
- **`UserDefaults`/`JSONEncoder`/`JSONDecoder`** stored as `static let`s are marked
  `nonisolated(unsafe)` — thread-safe by Apple's documented contract even where the SDK doesn't
  (or didn't, on older toolchains) annotate them `Sendable`.
- **`AuthenticationInterceptor.retry(...)`**'s `completion` closure isn't `@Sendable` at the
  Alamofire protocol level, so it's wrapped in a small `@unchecked Sendable` box
  (`RetryCompletionBox`) before being captured by a `Task { }` — see the comment at its call site.
- **`APIManager.performCancellable<Value: Sendable>`** requires `Value: Sendable` and an
  `@Sendable` completion type explicitly, since the generic version without those constraints
  can't be proven safe to hand across Alamofire's background-queue completion callback.
- **`AppRoute.destinationView()`** is `@MainActor` — it constructs Views whose `@State` ViewModels
  are `@MainActor`-isolated, so the function has to be too.
