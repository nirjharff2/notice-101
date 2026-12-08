# Independent implementation review

Review date: 2026-12-08. This record covers an independent, AI-assisted source review of the Notice 101 implementation. The reviewer examined files separately from the implementation tasks and reported concrete defects to the implementers. Validation results below distinguish observed report files and implementation-team test results from the final consolidated gate. This is not a human approval or a penetration test.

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

**Priority:** High. **Status:** Fixed; the controller regression suite passed in a separate run reported by the implementation owner.

Start a single-notice save, pull to refresh while that save is pending, then fail the save. The rollback snackbar is displayed while the refresh is waiting or fetching. Previously, pressing Retry called `_markRead()`, whose `refreshing` guard returned without making a request. The snackbar action dismissed the message, leaving the original operation untried. A stale snackbar could encounter the same problem behind other conflicting work.

`retrySave()` now waits for the active load and tracked writes to settle before replaying the action captured by the failure. It checks provider lifetime after waiting, attempts load recovery if the board is in an error state, and preserves the original single-notice ID or bulk operation. Existing in-flight guards still prevent duplicate requests.

The controller test named **“snackbar Retry waits behind refresh instead of silently dropping the save”** in `test/notices_controller_test.dart` recreates the overlap using controlled futures. It checks that Retry does not issue a premature save and then issues the captured save after refresh completes. The reviewer inspected the final implementation and test assertions. The implementation owner reported all fifteen controller tests passing; the final consolidated gate was still pending when this record was updated.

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

**Priority:** Medium. **Status:** Fixed during integration; language/theme widget checks passed in the interface team's separate run.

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
| Repository/data tests | Implementation owner reported nineteen passing tests in a separate run |
| Controller tests | Implementation owner reported fifteen passing tests, including the refresh/retry regression |
| Interface widget tests | Interface team reported twelve passing scenarios, including Bangla and dark mode |
| Static analysis | Integration owner reported verified `No issues found!` output |
| Automated policy review | Reviewer read `build/reports/review.json`: passed, zero findings, twelve fixture notices, matching locale inventory |
| Core coverage | Reviewer read `build/reports/coverage.json`: 237/248 lines covered, 95.56%, above the 80% threshold; no missing core source records |
| Final consolidated gate and visual capture | In progress with the delivery owner at this update; no final-gate or physical-device result is claimed here |

## Review and validation boundaries

[`tool/review.dart`](../tool/review.dart) supplies deterministic policy checks. It can identify explicit import violations, fixture errors, translation mismatches, common literal UI text, and selected credential patterns. Its findings complement this review; it does not reason about arbitrary concurrency or prove security.

The tool scripts were separately checked for Dart analysis, shell/YAML syntax, and coverage-gate behavior using small synthetic LCOV fixtures. Those tooling checks are distinct from the application's test suite and release compilation. The aggregate **Quality gate** can report success only after its upstream jobs actually succeed.

The delivery owner must update the delivery evidence after running the full gate and inspecting the final captures. Physical-device behavior, actual disconnected-network recovery, final rendered layout, contrast, and the thirty-second recording require their own observed results. A phone-sized browser capture must be labeled as such; it is not a physical-device test. The separate widget results above are not a substitute for those observations.

Before merging future changes, obtain a human review when an additional maintainer is available and confirm the repository's live branch-protection settings. Workflow files and an AI-assisted review record do not themselves enforce a GitHub approval requirement.
