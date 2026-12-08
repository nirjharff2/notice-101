# Notice 101

### A calmer place for every school update.

A polished, bilingual Flutter notice board built from the supplied assessment.
Students can scan updates, open a notice in place, and see their unread count
change immediately. If saving fails, the change rolls back with a friendly Retry
action. Successfully saved read flags survive an app restart on the same device.

**English + বাংলা · Light + dark · One screen · Twelve fictional notices**

**Public repository:** [nirjharff2/notice-101](https://github.com/nirjharff2/notice-101)

![Notice 101 in English, Bangla, and dark mode](docs/screenshots/overview.png)

## What it does

- Expands notices inside the list, with visible unread labels and stronger
  typography so color is never the only unread cue.
- Offers All, Unread, and category filters with a global unread count.
- Marks one notice or all notices read optimistically, protects active operations
  against duplicate taps, and restores affected flags after a failed save.
- Supports pull to refresh, five-second loading skeletons, load-error recovery,
  an empty board, and a separate “You're all caught up” state.
- Persists read flags, language selection, and theme preferences locally.
- Uses a restrained cyan palette, rounded cards, carefully spaced typography,
  subtle motion, bundled Manrope and Noto Sans Bengali fonts, and responsive
  layouts.

The app uses a local JSON fixture and a Dio mock adapter. **No real API, server,
account, or API key is required.** All notice content is fictional.

## Run locally

### 1. Install the pinned toolchain

Use **Flutter 3.50.2 stable**, which includes **Dart 3.14.2**. The exact Flutter
pin is stored in [`.flutter-version`](.flutter-version). Install that release from
the [Flutter SDK archive](https://docs.flutter.dev/install/archive), put Flutter on
your `PATH`, and check the installation:

```sh
flutter --version
flutter doctor
```

### 2. Install dependencies and generate source

Clone the public repository, then install and run the app:

```sh
git clone https://github.com/nirjharff2/notice-101.git
cd notice-101
flutter pub get
dart run build_runner build
flutter run -d chrome
```

Generated Riverpod, Freezed, and JSON serialization files are committed. Regenerate
them whenever their annotated source changes; do not edit generated files by hand.
`pubspec.lock` records the resolved dependencies.

### Other platforms

Run `flutter devices` and replace the device ID below with one it reports.

| Target | Local prerequisite | Launch command |
| --- | --- | --- |
| Chrome | Chrome and Flutter web support | `flutter run -d chrome` |
| Android | Android SDK and a running emulator or connected device | `flutter run -d ANDROID_DEVICE_ID` |
| iOS | macOS, Xcode, and an available simulator or configured device | `flutter run -d IOS_DEVICE_ID` |

Android and iOS platform projects are included. Native compilation, signing, and
physical-device verification have not been completed in this delivery environment.
The captured visual evidence uses Flutter web at a phone viewport.

For a release web build with renderer resources bundled locally:

```sh
flutter build web --release --no-web-resources-cdn
```

## Try every state

Loads intentionally take **five seconds**. Saves take **600 milliseconds** each;
queued saves also wait for earlier writes. Failures are deterministic, never
random.

**Demo controls** are available in debug builds. Open them from the toolbar to
try the following flows:

| Scenario | Steps | Expected result |
| --- | --- | --- |
| Initial loading | Launch the app | Skeletons remain visible for the full five-second load |
| Refresh | Pull down on the board | Existing cards remain visible with progress during the five-second refresh |
| Expanded notice | Open an unread card | Body expands immediately; the unread count decreases before saving finishes |
| Save rollback | Enable **Fail the next save**, choose **Done**, then open an unread card | The flag and count roll back; the snackbar offers **Retry** |
| Bulk rollback | Enable **Fail the next save**, choose **Done**, then use **Mark all read** | All affected flags roll back together; Retry targets the bulk action |
| Load error | Enable **Fail the next load**, then **Apply and refresh** | A friendly error appears; Retry succeeds because the failure was consumed once |
| Empty dataset | Enable **Empty notice board**, then **Apply and refresh** | The dedicated empty-board view appears |
| Caught up | Disable empty mode, refresh, mark all read, then choose Unread | “You're all caught up” appears |
| Offline recovery | Enable **Simulate being offline**, then refresh; switch it off and retry | Requests fail while offline and recover through the normal retry flow |
| Localization and theme | Use the language and theme controls | The same screen works in English/Bangla and light/dark mode |

Demo controls are disabled by default in release builds. To include them in an
explicit demonstration build:

```sh
flutter run -d chrome --release --dart-define=ENABLE_DEMO_TOOLS=true
```

The platform connectivity adapter also observes disconnected network status. It
does not prove that a Wi-Fi connection has usable internet access; details are in
the [architecture documentation](docs/ARCHITECTURE.md#connectivity-and-deterministic-demo-controls).

## Stack and structure

| Component | Version or role |
| --- | --- |
| Flutter / Dart | 3.50.2 / 3.14.2 validated toolchain |
| Material UI | `material_ui` 1.13.0 for Flutter 3.50's Material package split |
| State and dependency injection | `flutter_riverpod` 3.5.0, `riverpod_annotation` 4.0.8, generated providers/controllers |
| Routing | `go_router` 18.2.0; one `/` route |
| Repository transport | `dio` 5.11.1 with a local `HttpClientAdapter` |
| Immutable model | Freezed, `freezed_annotation`, and generated JSON mapping |
| Localization | `easy_localization` 3.0.8; English and Bangla JSON assets |
| Read-state storage | `shared_preferences` 2.5.6; one versioned flag snapshot |
| Network status | `connectivity_plus` 7.3.2 behind an injectable interface |

The full dependency and generator versions are in
[`pubspec.yaml`](pubspec.yaml) and [`pubspec.lock`](pubspec.lock).
`NoticeApp` registers `GlobalMaterialLocalizations` and uses
the modern Material widgets for the Flutter 3.50 Material split.
All application widgets use the modern package; no deprecated compatibility
wrapper is required.

| Path | What belongs here |
| --- | --- |
| `lib/main.dart` | Composition root: construct concrete dependencies and override domain providers |
| `lib/app/` | Router/app shell, dependency providers, persisted theme controller |
| `lib/core/theme/` | Shared color, spacing, typography, and component tokens |
| `lib/features/notices/domain/` | `Notice`, repository contract, typed failures, debug options |
| `lib/features/notices/data/` | Dio repository, fake API, storage, connectivity adapter |
| `lib/features/notices/presentation/` | Board state/controller, screen, cards, filters, and state views |
| `assets/` | Twelve bilingual notices, UI translations, bundled fonts and their licenses |
| `test/` | Repository, controller, and widget tests |
| `tool/` and `.github/` | Local quality gates, automated review, coverage policy, CI, dependency updates |
| `android/`, `ios/`, `web/` | Flutter platform runners and platform configuration |
| `*.g.dart`, `*.freezed.dart` | Committed generated source, checked for freshness by the gate |
| `docs/` | Acceptance matrix, design/architecture decisions, review, AI log, and evidence |

Screens never import the feature data layer. They depend on domain contracts and
providers bound at the composition root. The
[architecture document](docs/ARCHITECTURE.md) explains each boundary and the exact
save/rollback sequence.

## Key decisions

| Decision | Reason and resulting behavior |
| --- | --- |
| Five-second GET delay | The explicit loading-state acceptance criterion takes precedence over the brief's later half-second suggestion. Saves remain short at 600 ms. |
| Twelve notices | The brief supplies five samples but requests twelve. Their meaning is retained, Bangla extraction artifacts are corrected, and seven fictional notices complete the fixture. |
| Keep the opened card under Unread | Opening marks it read immediately, but its expanded body remains visible until it closes or the filter changes. Students can finish reading it. |
| Global Mark all read | The action applies to all loaded notices, including those hidden by category filters. |
| Precise rollback | A failed single save restores only that notice. A failed bulk save restores exactly the IDs changed by that action. |
| Serialized persistence | The adapter awaits a complete flag-snapshot write before changing API memory. Failed writes cannot replace a successful, unrelated in-memory update. |
| Ordered refresh and Retry | Refresh waits for accepted writes and disables new mutations until it finishes. Retry retains its original target and waits for conflicting work. |
| Local preference storage | Read flags survive successful saves and app recreation. SharedPreferences is suitable for these noncritical flags, but it is not a crash-proof database. |

The unread badge always counts the complete dataset, independently of visible
filters. Read state is local to the current device/browser origin; there is no
account synchronization.

## Quality gates and code review

Run the same entry point used by CI:

```sh
bash tool/quality_gate.sh
```

The gate verifies the pinned SDK, installs the locked dependencies, checks feature
boundaries/localization/fixture rules, regenerates source and rejects drift,
checks formatting, runs `flutter analyze --fatal-infos`, executes the tests,
requires at least **80% line coverage of handwritten data and notice-controller
code**, and compiles a release web build. A Bash environment with the correct
Flutter executable on `PATH` is required.

Intentional changes to generated source and the lockfile must be committed before
the freshness gate can pass. For a focused stage:

```sh
bash tool/quality_gate.sh review
bash tool/quality_gate.sh verify
bash tool/quality_gate.sh build
```

**Verification status:** the complete local gate passed: zero review findings,
clean formatting and analysis, fresh generated code, **46/46 tests**, **95.56%
core line coverage** (237/248; minimum 80%), and a production web build with
demo tools disabled. The suite includes 19 data tests, 15 controller tests,
and 12 widget tests. See [the recorded gate result](docs/verification/local-gates.json).

The public repository contains the six meaningful development commits replayed
in their original order. File snapshots and original commit messages were
preserved; published commit IDs and metadata differ, and each replayed commit
includes an `Original-local-commit` trailer. All six tree hashes and all 35 binary
blob hashes matched the originals. See the
[complete history mapping](docs/VERIFICATION.md#publication-and-commit-history).

The [GitHub Actions workflow](.github/workflows/quality.yml) exposes the aggregate
**Quality gate** check. The [first remote run](https://github.com/nirjharff2/notice-101/actions/runs/48086591681)
passed on published commit `fd5f70dd589c662a4efe600703b88b184e59f3b2`: all four jobs
succeeded, including **46 tests**, clean analysis, **95.56%** core coverage, and
the release web build. The saved protection rule for `main` requires a pull
request, the **Quality gate** check from GitHub Actions, an up-to-date branch,
and resolved review conversations. Administrators cannot bypass the rule;
force pushes and deletion are disabled. Required human approvals are set to
**zero**; passing automated checks is not human approval. The
[quality-gate guide](docs/QUALITY_GATES.md#observed-protection-for-main) records
the verified settings and their limits.

[Independent review findings and resolutions](docs/REVIEW.md) document the code
review. The deterministic automated review is a policy check; it does not replace
a human approval or a security audit.

## Visual evidence

**Capture status:** all ten screenshots and the **30.000-second** recording are
complete. The real-browser run passed all eleven checks, including offline and
reconnect recovery, optimistic rollback and Retry, and persistence after reload.
It observed no JavaScript runtime errors or external application requests. See
[verification and reproduction instructions](docs/VERIFICATION.md).

All captures use the same **390 × 844 phone viewport in Flutter web**. This is
browser mobile emulation, not a physical phone or native emulator recording.

| State | Evidence |
| --- | --- |
| Loading skeletons | [01-loading.png](docs/screenshots/01-loading.png) |
| Notice list | [02-notices.png](docs/screenshots/02-notices.png) |
| Notice expanded in place | [03-expanded.png](docs/screenshots/03-expanded.png) |
| Failed save, rollback, and Retry | [04-save-rollback.png](docs/screenshots/04-save-rollback.png) |
| Load error | [05-load-error.png](docs/screenshots/05-load-error.png) |
| Empty dataset | [06-empty.png](docs/screenshots/06-empty.png) |
| Unread caught up | [07-caught-up.png](docs/screenshots/07-caught-up.png) |
| Bangla | [08-bangla.png](docs/screenshots/08-bangla.png) |
| Dark theme | [09-dark.png](docs/screenshots/09-dark.png) |
| Bangla in dark theme | [10-bangla-dark.png](docs/screenshots/10-bangla-dark.png) |

[Watch the 30-second walkthrough](docs/demo/notice101-30s.mp4).

## Scope and next steps

The core assessment flows are implemented, with category filtering included as
an optional enhancement. Swipe actions/undo and attachment chips were cut to keep
the read/save/recovery behavior complete and reviewable. There is no backend,
authentication, push-notification service, or cross-device synchronization.
Native builds, signing, and real-device testing remain outstanding.

With more time, the next work would be native Android/iOS verification, additional
screen-reader and large-text checks on real devices, then swipe/undo and safe
attachment handling. A production version would also need a server-owned source
of truth, authenticated synchronization, and a storage strategy with explicit
crash-durability and migration guarantees.

## Documentation and AI use

| Document | Purpose |
| --- | --- |
| [Requirements](docs/REQUIREMENTS.md) | Assessment acceptance matrix and interpretation decisions |
| [Architecture](docs/ARCHITECTURE.md) | Concrete composition, API contract, transactions, and limitations |
| [Quality gates](docs/QUALITY_GATES.md) | Local/CI commands, automated policy checks, coverage, and enforcement |
| [Review](docs/REVIEW.md) | Independent findings, fixes, and verification notes |
| [Verification](docs/VERIFICATION.md) | Observed results, browser capture commands, and evidence limits |
| [AI prompt log](docs/AI_PROMPTS.md) | Ordered user and implementation prompts, with the role of AI assistance recorded |
| [Contributing](CONTRIBUTING.md) | Contribution and change-validation workflow |
| [Security](SECURITY.md) | Security scope and reporting guidance |

AI assistance was used for implementation, test design, review, documentation,
and tooling. The prompt log makes that work inspectable; generated source and
platform templates are identified separately from handwritten application code.
The project should be reviewed together with its tests and recorded decisions.

Bundled fonts retain their upstream licenses in
[`assets/fonts/`](assets/fonts/). No project-wide software license has been
selected on the owner's behalf.
