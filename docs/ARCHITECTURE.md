# Architecture

Notice 101 is one Flutter screen with in-place expansion. The domain and data
boundaries exist to make optimistic updates, persistence failures, and retries
independently testable. There is no remote service, authentication, or API key.

## Composition and dependency direction

`lib/main.dart` is the composition root. It initializes Flutter,
`easy_localization`, and `SharedPreferences`, creates one `DebugOptions` instance,
and constructs `DioNoticeRepository.create(...)` with a
`SharedPreferencesReadStateStore`. It supplies those dependencies through
`ProviderScope` overrides. The repository's default network boundary is
`ConnectivityNetworkStatus`.

`NoticeApp` uses `MaterialApp.router` and `go_router` with one route, `/`. Opening
a notice changes presentation state; it does not navigate. Locale assets are
loaded by `easy_localization`, and the theme controller selects the centralized
light or dark theme.

| Location | Responsibility | Allowed dependency direction |
| --- | --- | --- |
| `lib/features/notices/domain/` | Freezed `Notice`, `NoticeRepository` contract, typed failures, deterministic debug options | Dart and annotation packages; no data or presentation imports |
| `lib/features/notices/data/` | Dio repository, local API adapter, storage, connectivity boundary | Domain and platform/network packages |
| `lib/features/notices/presentation/` | Generated Riverpod controller, immutable board state, screen, reusable widgets | Domain, app dependency providers, theme; no feature data imports |
| `lib/app/` | Dependency providers, application shell, theme preference controller | Framework and domain contracts |
| `lib/core/theme/` | Shared colors, spacing, typography, component styles | Flutter |
| `lib/main.dart` | Concrete dependency construction and provider overrides | App, domain, and data |

The generated repository provider intentionally throws until the composition
root or a test overrides it. Presentation therefore cannot silently construct its
own concrete API or storage instance. `riverpod_generator` creates the annotated
providers and controller integration. Freezed and `json_serializable` generate
immutable notice copying, value equality, and JSON mapping. Generated files are
checked in and must match regeneration in the quality gates.

## Data and localization

`assets/data/notices.json` contains twelve fictional notices with unique IDs,
category, publication time, initial read flag, and English/Bangla title and body.
The first five retain the starter brief's meaning; seven extend the dataset.
Duplicated Bangla glyphs in the PDF extraction were corrected in the fixture.
There are seven unread notices initially.

`Notice.title(languageCode)` and `Notice.body(languageCode)` select content from
the fixture. UI strings, action labels, tooltips, and recovery text come from
translation assets. Category identifiers remain stable data values, with their
display names translated in presentation. Notice content is deliberately separate
from UI localization keys.

## Local API contract

`DioNoticeRepository` uses a genuine Dio client configured with
`MockNoticeApiAdapter`. The adapter handles every supported request locally. Its
reserved `https://notice101.invalid` base URL is an identifier and is never
contacted.

| Request | Successful response | Behavior |
| --- | --- | --- |
| `GET /notices` | `{ "server_time": "<UTC timestamp>", "notices": [...] }` | Current records, including committed read flags |
| `GET /notices?filter=unread` | Same response shape | Only records whose committed `is_read` flag is false |
| `POST /notices/{id}/read` | `{ "id": "<id>", "is_read": true }` | Idempotently mark one known record read |
| `POST /notices/read-all` | `{ "updated": <count> }` | Mark every unread record read in one snapshot |

GET waits **five seconds** by default. This follows the explicit loading-state
acceptance criterion, which takes precedence over the brief's later half-second
suggestion. Saves wait **600 milliseconds** each. A queued save waits for earlier
saves as well. Tests can inject shorter delays without changing production
defaults.

Fixture and stored-flag initialization happens lazily during the first request.
An initialization failure becomes a typed repository failure, allowing the
screen's load-error and Retry flow to handle it. Initialization is shared by
concurrent requests and can be attempted again after failure.

The adapter validates duplicate/empty IDs, supported categories, nonempty
bilingual content, and `HH:mm:ss` publication times. `DioNoticeRepository` returns
immutable notice lists and maps transport/data problems into `NoticeFailure`.
Presentation chooses friendly localized wording; raw exceptions never become UI
copy.

## Optimistic read transactions

Opening an unread card immediately expands it, changes its local read flag, and
decrements the global unread count. The controller does not await the save before
showing those changes.

```mermaid
flowchart TD
    A["Open unread notice"] --> B["Expand and update count"]
    B --> C["Queue local save"]
    C --> D{"Save and persist succeed?"}
    D -->|Yes| E["Commit API memory"]
    D -->|No| F["Restore affected read flags"]
    F --> G["Offer Retry"]
```

The durable-state boundary follows this order:

1. The controller applies its optimistic presentation update.
2. The API adapter serializes the write with other accepted writes.
3. It waits for the save delay, checks availability and the one-shot failure
   switch, and computes a proposed complete flag snapshot.
4. The store successfully acknowledges writing that snapshot.
5. Only then does the adapter replace its in-memory records.
6. The controller clears the pending state. On failure, it restores only the
   affected flags and records the original operation for Retry.

The controller tracks pending notice IDs, so repeated taps cannot start duplicate
saves for an active notice. Separate notices can update optimistically together;
their authoritative writes are serialized by the adapter. A failed single save
restores only its own notice, preserving another notice's successful update.

`Mark all read` applies to the complete loaded dataset, including notices hidden
by category filters. It is disabled while another write or refresh is active.
The controller captures precisely the unread IDs changed by the bulk operation,
so a failed bulk save restores those IDs while preserving notices that were
already read. The adapter persists the bulk result in one snapshot.

An all-read operation is a no-op, and opening an already-read card does not issue
a write. Consequently, these UI actions do not consume the next-save failure
switch.

### Refresh and Retry ordering

Repeated refresh/load gestures share one in-flight fetch. A refresh waits for
accepted writes to finish and blocks new mutations until it completes, preventing
an older GET from replacing optimistic state. At the data boundary, GET also
waits for the write queue accepted before its read boundary.

A snackbar Retry captures its original notice ID, or the bulk operation, rather
than the currently selected card. It waits for an active refresh or other writes
before retrying. A subsequent error does not poison the API's write queue; later
requests can still succeed.

### Unread filter membership

The unread count is calculated from all loaded notices, independently of category
and list filtering. If a notice is opened inside the Unread filter, its newly read
card stays visible while expanded. This preserves the body the student just
opened even though the global count has already decreased. Closing it or changing
the filter ends that temporary inclusion. The empty dataset and the fully read
Unread view have separate localized empty states.

## Local persistence and its limits

`SharedPreferencesReadStateStore` stores one JSON map under
`notice_101.read_flags.v1`. The map contains `{ noticeId: isRead }`; storing a
single complete value avoids a partially updated set of separate preference
keys during a bulk action. On a new repository/API instance, saved flags override
the fixture defaults. Unknown stored IDs do not introduce new notices.

The legacy `SharedPreferences` API caches writes before platform acknowledgment.
The store therefore reloads platform values before trusting a read, and attempts
to reload the cache after a rejected write. The adapter retains its previous
memory snapshot whenever a write fails. Invalid stored JSON or nonboolean flags
produce a typed storage failure instead of silently converting corrupt data.

This is appropriate for noncritical demo read flags. It is **not a crash-proof
database**: the plugin does not guarantee that data has reached durable disk as
soon as a write returns, and some platform APIs do not report write success. The
implemented guarantee is ordered, awaited
application-level writes, with repository-recreation/restart checks after
successful acknowledgments. There is one repository instance per app root; the
queue is not a cross-process or multi-client synchronization mechanism. See the
[shared_preferences package documentation](https://pub.dev/packages/shared_preferences)
for its persistence and cache limitations.

`MemoryReadStateStore` and fault-injecting stores make successful commits and
pre-commit failures controllable in tests. A production service would need a
server-owned source of truth and an explicit synchronization policy; those are
outside this mock-only assessment.

## Connectivity and deterministic demo controls

`ConnectivityNetworkStatus` asks `connectivity_plus` whether the platform reports
an available network link. It does not ping a server and does not establish
internet reachability. An available Wi-Fi link can still lack usable internet;
browser connectivity reporting also depends on the browser and platform. The
resolved `connectivity_plus` 7.3.2 web implementation reads `navigator.onLine`
directly. This is
deliberate for a local mock, and follows the package's distinction between network
type and internet access. See the
[connectivity_plus documentation](https://pub.dev/packages/connectivity_plus).

The boundary is injectable, so disconnected/reconnected behavior is repeatable in
tests. Actual device airplane-mode verification must be reported separately from
an injected offline test or a browser emulation.

| `DebugOptions` control | Scope |
| --- | --- |
| `failNextLoad` | Consumed at the start of the next GET, which fails once |
| `failNextSave` | Consumed at the start of the next supported POST, which fails once |
| `emptyResponse` | GET returns an empty list while enabled; it does not erase underlying records or flags |
| `simulateOffline` | Requests report unavailable connectivity while enabled |

There are no random failures. A failed save changes neither the adapter's memory
nor the committed flag snapshot. Switching a demo control back allows the same
normal recovery path used by a transient failure.

## Verification boundaries

The test layers exercise observable behavior at different boundaries:

- **Data and repository tests:** the real five-second default under a controlled
  clock, both GET shapes, persistence across repository/API recreation, one-shot
  failures, single/bulk storage failures, serialized concurrent writes, a refresh
  during writes, idempotency, offline recovery, empty data, invalid data, and the
  SharedPreferences serialization boundary.
- **Controller tests:** immediate count/read changes before save completion,
  precise rollback, duplicate-tap guards, pinned expanded cards, refresh ordering,
  and captured Retry operations using controlled repository futures.
- **Widget and visual checks:** loading/empty/error/recovery presentation, locale
  and theme behavior, readable expanded content, accessibility, and phone-sized
  layouts.
- **Repository gates:** formatting, static analysis, generated-code freshness,
  architecture/localization/data checks, behavior tests, coverage policy, and a
  release build.

Passing tests establish the behavior of the environment where they ran. Browser
screenshots do not establish a physical Android/iOS device run, and a configured
CI workflow is not evidence of a successful remote CI run. The delivery's
verification report records actual commands and artifacts separately from this
design description.
