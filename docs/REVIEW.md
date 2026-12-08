# Independent implementation review

Review date: 2026-12-08. This record covers an independent, AI-assisted source review of the Notice 101 implementation. The reviewer examined files separately from the implementation tasks and reported concrete defects to the implementers. Validation results below distinguish the reviewer's source inspection and report-file inspection from runtime checks executed by the delivery team. The final local gate and browser capture passed, and [the public repository](https://github.com/nirjharff2/notice-101) has been published. The delivery owner verified a successful remote Actions run. Fresh UI and public API checks found no active protection for `main`; restoring required-check enforcement awaits the owner's preference. This is not a human approval or a penetration test.

## Reviewed areas

| Area | Files and behaviors examined |
| --- | --- |
| API and repository | `mock_notice_api_adapter.dart`, `dio_notice_repository.dart`: the four required routes, five-second fetch delay, one-shot failures, write serialization, GET visibility after writes, request error mapping |
| Persistence | `read_state_store.dart`: complete-snapshot writes, rejected writes, preference-cache reload, initialization and recreation |
| Application state | `notices_controller.dart`, `notice_board_state.dart`: optimistic reads, bulk writes, rollback ownership, repeated taps, refresh/write coordination, captured retries, filter membership, global unread counts, provider lifetime |
| Composition and settings | Domain repository boundary, provider injection, routing, locale/theme wiring, theme persistence |
| Interface failure paths | `notice_board_screen.dart`, notice cards, filters, demo controls, empty/loading/error widgets, snackbar delivery, pending affordances, removal of the optional attachment-copy path |
| Automated gates | Workflow permissions and action pins, policy-review checks, generated-file freshness, core coverage calculation, aggregate required-check behavior |

## Findings and resolutions

### R1 — A snackbar retry could be silently discarded during refresh

**Priority:** High. **Status:** Fixed; the controller regression passed within the final local gate reported by the delivery owner.

Start a single-notice save, pull to refresh while that save is pending, then fail the save. The rollback snackbar is displayed while the refresh is waiting or fetching. Previously, pressing Retry called `_markRead()`, whose `refreshing` guard returned without making a request. The snackbar action dismissed the message, leaving the original operation untried. A stale snackbar could encounter the same problem behind other conflicting work.

`retrySave()` now waits for the active load and tracked writes to settle before replaying the action captured by the failure. It checks provider lifetime after waiting, attempts load recovery if the board is in an error state, and preserves the original single-notice ID or bulk operation. Existing in-flight guards still prevent duplicate requests.

The controller test named **“snackbar Retry waits behind refresh instead of silently dropping the save”** in `test/notices_controller_test.dart` recreates the overlap using controlled futures. It checks that Retry does not issue a premature save and then issues the captured save after refresh completes. The reviewer inspected the final implementation and test assertions. The delivery owner reported the final consolidated local gate passing at application source commit `8dfdddd0bcd50b27c68e70c51776064d8f6079b5`, including all fifteen controller tests and 46 tests in total; the reviewer inspected the corresponding persisted gate report.

### R2 — A pending card still exposed an enabled action

**Priority:** Low. **Status:** Fixed and verified in source.

For an individual pending save, the screen previously passed a non-null `onToggle` callback to the card. The controller correctly rejected repeated taps, but semantics and the visible action remained enabled. The screen now passes `null` when `pendingIds` contains the notice ID, as well as during refresh and bulk operations. The expanded text remains available while its action is disabled.

### R3 — Attachment-copy failure had no friendly recovery

**Priority:** Low. **Status:** Resolved by removing the optional attachment UI.

The optional attachment-copy implementation awaited `Clipboard.setData()` without handling a rejected platform operation. Rather than add another optional interaction before delivery, the implementers cut attachment presentation from this version. The reviewer confirmed the final notice card contains no clipboard or attachment action. This resolution removes the failing path; it does not claim that attachment support was implemented or tested.

### R4 — Application title used a missing translation key

**Priority:** Low. **Status:** Fixed in both locales; automated review reports zero findings.

The automated review found `app_name` referenced by `notice_app.dart` without a matching entry in the English/Bangla translation assets. Both assets now contain the key. The reviewer inspected those entries and the generated `build/reports/review.json`, which reports a passing review with no findings.

### R5 — Material UI migration required matching localization wiring

**Priority:** Medium. **Status:** Fixed during integration; the final local gate and browser language/theme scenarios passed according to the delivery owner's reports.

Integration with the pinned Flutter 3.50 SDK required the current `material_ui` imports and the corresponding localization setup. The final `NoticeApp` includes `GlobalMaterialLocalizations.delegates` alongside the application localization delegates without a deprecated compatibility wrapper. The final aggregate gate flagged the temporary bridge itself as deprecated; removing it was safe because every application widget already imports `material_ui`. The reviewer inspected that final wiring. The interface implementer reported successful Bangla and dark-mode widget scenarios, and the integration owner reported clean analysis. This was an integration finding, not an additional defect discovered by the independent source reviewer.

## Source-level conclusions

The following implementation choices were inspected and are consistent with the intended behavior:

- API writes persist the proposed complete flag snapshot before updating API memory. A failed persistence operation does not commit its optimistic flags to subsequent GET responses.
- Single-notice rollback changes only the failed notice. It does not restore a stale whole-list snapshot over unrelated successful saves.
- Bulk changes are blocked while individual writes are pending, and individual changes are blocked during a bulk operation.
- Refresh waits for tracked writes and prevents new mutations while fetching, avoiding stale fetches replacing optimistic state.
- The API's write queue recovers after failed operations, and GET waits for accepted writes at its read boundary.
- Debug failure flags are consumed once at request start, with no random errors.
- An expanded notice remains readable when it becomes read under the Unread filter; the count still changes immediately.
- The unread badge is computed from all notices, independently of category filtering.
- Persisted preferences are reloaded before recreation trusts their cached values.

The final queued-retry implementation was reread after the fix. It waits for tracked operations, rechecks provider lifetime, and retains duplicate-operation guards when replaying the captured action. No additional material defect was identified in the reviewed final controller paths. These conclusions do not imply that every interleaving, platform, or storage implementation has been exercised.

## Validation evidence at this review update

| Evidence | Status and provenance |
| --- | --- |
| Repository/data tests | Delivery owner reported nineteen passing tests within the final local gate |
| Controller tests | Delivery owner reported fifteen passing tests, including the refresh/retry regression, within the final local gate |
| Interface widget tests | Delivery owner reported twelve passing scenarios, including Bangla and dark mode, within the final local gate |
| Static analysis | Final local gate reports `No issues found`; formatting and generated-code freshness checks also passed |
| Automated policy review | Reviewer read `build/reports/review.json`: passed, zero findings, twelve fixture notices, matching locale inventory |
| Core coverage | Reviewer read `build/reports/coverage.json`: 237/248 lines covered, 95.56%, above the 80% threshold; no missing core source records |
| Final consolidated local gate | Delivery owner reported exit code 0 at source commit `8dfdddd0bcd50b27c68e70c51776064d8f6079b5`; reviewer read `docs/verification/local-gates.json`, including the passing production web build with demo controls disabled |
| Browser capture | Delivery owner reported all eleven browser assertions passing; reviewer read `docs/verification/browser.json`, including actual browser offline/reconnect recovery and persistence after app reload |
| Screenshots and recording | Delivery owner reported ten state screenshots and a verified 30.000-second MP4; reviewer confirmed the artifact files exist. Captures use a 390 × 844 mobile browser viewport at device scale 2, not a physical phone |
| Public Git repository | Delivery owner reported verified publication at `fd5f70dd589c662a4efe600703b88b184e59f3b2`: 144 files, all 35 binary hashes and six historical tree hashes matched the originals |
| Remote quality gate | Delivery owner verified [run 48086591681](https://github.com/nirjharff2/notice-101/actions/runs/48086591681) completed successfully on `fd5f70dd589c662a4efe600703b88b184e59f3b2`; all four jobs passed, with 46 tests, clean analysis, and 95.56% core coverage |
| Branch enforcement | No active protection observed on the final settings refresh; public API reports `protected: false`. The required-check configuration in the quality-gate guide is a recommendation pending the owner's preference |

The publication used Git data API replay, preserving the six file snapshots and original messages in order while creating new commit IDs and metadata. Each published commit carries an `Original-local-commit` trailer. The [full mapping](VERIFICATION.md#publication-and-commit-history) includes the local-gate snapshot `8dfdddd0bcd50b27c68e70c51776064d8f6079b5`, whose published equivalent is `2f2f98165b417bffebd57c40334fc44b4c443d67` with the identical tree. The reviewer inspected the saved mapping; publication integrity checks were executed and reported by the delivery owner.

The delivery owner inspected the remote run and refreshed branch settings. The independent reviewer also queried the public branch API and confirmed that it classified `main` as unprotected. The reviewer did not administer the repository. The successful run concerns the published application snapshot; it does not claim that a subsequent documentation pull request has already passed or merged.

## Review and validation boundaries

[`tool/review.dart`](../tool/review.dart) supplies deterministic policy checks. It can identify explicit import violations, fixture errors, translation mismatches, common literal UI text, and selected credential patterns. Its findings complement this review; it does not reason about arbitrary concurrency or prove security.

The tool scripts were separately checked for Dart analysis, shell/YAML syntax, and coverage-gate behavior using small synthetic LCOV fixtures. Those tooling checks are distinct from the application's test suite and release compilation. The aggregate **Quality gate** can report success only after its upstream jobs actually succeed.

The delivery owner's final local gate and capture results are recorded in [the verification documentation](VERIFICATION.md), [the gate report](verification/local-gates.json), and [the browser report](verification/browser.json). The independent reviewer inspected the reports and confirmed artifact presence; the reviewer did not rerun the full suite, independently watch the recording, or repeat the browser capture. Actual browser network emulation verified offline/reconnect recovery, and the browser runs verified saved state after reload. Physical-device behavior, native Android/iOS compilation, and real assistive-technology sessions remain outside the delivered evidence. A phone-sized browser capture is not a physical-device test.

Before merging future changes, obtain a human review when an additional maintainer is available and confirm the repository's live branch-protection settings. Workflow files and an AI-assisted review record do not themselves enforce a GitHub approval requirement.
