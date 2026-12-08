# Verification and reproducible evidence

## Local quality gate

`bash tool/quality_gate.sh` completed successfully on Flutter 3.50.2 / Dart 3.14.2.
The exact original local application source commit and machine-readable results
are in [`verification/local-gates.json`](verification/local-gates.json). That file
remains the timestamped historical local-run record, including its then-pending
remote workflow status. Current publication and remote verification status are
recorded below.

| Gate | Observed result |
|---|---|
| Automated project review | Pass; zero findings |
| Generated Riverpod/Freezed/JSON code | Fresh; regeneration produced no diff |
| Dart formatting | Clean |
| Flutter analysis | No issues found, with fatal infos enabled |
| Behavioral suite | 46 passed, zero failed |
| Core coverage | 237/248 lines, 95.56%; required minimum 80% |
| Production web compilation | Pass; local renderer assets; demo controls disabled |

The test suite has 19 data/repository cases, 15 controller cases, and 12 widget
cases. Tests use controlled futures and clocks where appropriate. In particular,
the loading test checks that skeletons are still present at 4.9 seconds, while
rollback tests inspect optimistic state before resolving the save.

Core coverage covers handwritten feature data code and controllers; generated
models, platform scaffolding, and view styling are excluded. The report does not
represent whole-application coverage. See the [coverage report](verification/coverage.md)
and [automated review report](verification/review.md).

## Browser evidence

The capture program serves the compiled app from a temporary local HTTP server
and drives the real Flutter web app in Chromium. It enables Flutter's accessibility
surface for semantic selectors, uses real UI actions, and reads local storage only
to assert persistence. It never injects mock read flags into the running app.

All screenshots use **390 × 844 CSS pixels at device scale 2**, producing
780 × 1688 PNGs. They are mobile browser viewport emulation, not photographs of a
physical phone or native emulator screenshots. The recording captures actual
browser frames on a real-time 30-second timeline; FFmpeg only encodes those frames.
The delivered MP4 was inspected with `ffprobe`: **30.000 seconds**, H.264,
780 × 1688 pixels, and 30 frames per second. Visual review covered all ten states,
including Bengali glyph rendering and dark-theme readability.

Reproduce the captures with Node.js 22 or newer, FFmpeg with H.264 encoding, and
Playwright Chromium installed:

```sh
flutter build web --release --no-web-resources-cdn \
  --dart-define=ENABLE_DEMO_TOOLS=true --output=build/demo
npm ci --prefix tool/browser
npx --prefix tool/browser playwright install chromium
node tool/browser/capture.mjs
```

If Chromium is already installed, set `CHROME_BIN` to its executable path.
`APP_BUILD` can select another compiled demo directory, and `FFMPEG_BIN` can select
an FFmpeg executable. Run the capture command from the repository root.

The capture program verifies inline opening, successful writes, save rollback and
Retry, persistence after a full browser app reload, empty-response recovery,
global bulk reads, the caught-up view, English/Bangla, and light/dark rendering.
Its offline scenario uses actual browser network emulation and verifies that
`navigator.onLine` becomes false; it does not use the debug offline toggle.

It writes ten screenshots, a 30-second MP4, and
`docs/verification/browser.json`. The report is produced only after every browser
assertion completes. Unexpected JavaScript runtime errors or external app requests
fail the capture run. On a failure, diagnostic HTML and a screenshot are written
under the ignored `build/reports/` directory.

## Scope of the evidence

The SDK version is pinned for reproducibility. The release web build and the
separate demonstration build are both compiled from the application source. The
production build omits demo controls; screenshots and the recording use the
explicit demo build so failure and empty states can be reproduced.

Android/iOS platform projects are included, but native compilation, signing,
physical-device tests, and real assistive-technology sessions were not performed
in this environment. Browser connection availability is not a claim of Internet
reachability or a production network service.

The public repository has been created and populated. The delivery owner verified
that the [first GitHub Actions run](https://github.com/nirjharff2/notice-101/actions/runs/48086591681)
completed successfully. A subsequent settings refresh and public API checks found
no active protection for `main`. The remote result and observed settings are
recorded below; they were verified independently of the earlier local gate.

## Publication and commit history

The completed project is public at [nirjharff2/notice-101](https://github.com/nirjharff2/notice-101). The initial publication snapshot is [`fd5f70dd589c662a4efe600703b88b184e59f3b2`](https://github.com/nirjharff2/notice-101/commit/fd5f70dd589c662a4efe600703b88b184e59f3b2), with 144 files and tree `ec8d958e19f4f6212807801e4cb54a667472cfe4`. Later documentation updates are separate commits.

Publication replayed the six development commits through the Git data API after one repository-initialization commit. The original messages and their order were retained, with an `Original-local-commit` trailer added to each. The source snapshots are byte-for-byte equivalent: all six tree hashes and all 35 uploaded binary blob hashes matched their local originals. Commit IDs and author/committer metadata differ because the published commits have new parents and were created by the connected GitHub account. This is a replay of the meaningful history, not an unchanged-hash import.

| Step | Original local commit | Published commit | Verified identical tree |
| --- | --- | --- | --- |
| 1 | `3f0c0b85c0f6ff60eabed7be352e74b674cd8297` | [`3dc237268bee4253ac0bfe606c968c6b761ceca3`](https://github.com/nirjharff2/notice-101/commit/3dc237268bee4253ac0bfe606c968c6b761ceca3) | `b34fc18bb992b98db9bfb358cfef5e1dd9a55f99` |
| 2 | `be9f0b468c6898aa748cb41d7d77ab89ec36ae86` | [`d2fd167d821b34b9a7847166c1b8765790cbc574`](https://github.com/nirjharff2/notice-101/commit/d2fd167d821b34b9a7847166c1b8765790cbc574) | `1dc433d30abac1034e29f7b487ae9f7db81d8dc5` |
| 3 | `7c4f4156bbb0f019f81b299f8f7fa10cac142b4b` | [`35159b405171e8dd7539dc53bf8ba31142d86d08`](https://github.com/nirjharff2/notice-101/commit/35159b405171e8dd7539dc53bf8ba31142d86d08) | `9c9957f80889a0a924f110e8a74c0577a5290cad` |
| 4 | `e0a0d76bbb46238b48917cfa103d5eaa4c590552` | [`4c552a9a57bdf88a7c878df802ff0e1f9f090199`](https://github.com/nirjharff2/notice-101/commit/4c552a9a57bdf88a7c878df802ff0e1f9f090199) | `fcff6c68f7298cb9d4244d87c65522a1c41df017` |
| 5 | `8dfdddd0bcd50b27c68e70c51776064d8f6079b5` | [`2f2f98165b417bffebd57c40334fc44b4c443d67`](https://github.com/nirjharff2/notice-101/commit/2f2f98165b417bffebd57c40334fc44b4c443d67) | `e4e64edfe173a7773b5c9bc7c09a65262708dc1a` |
| 6 | `afce72b0343a4b90ab5dbd47b0deb9007bf63fb5` | [`fd5f70dd589c662a4efe600703b88b184e59f3b2`](https://github.com/nirjharff2/notice-101/commit/fd5f70dd589c662a4efe600703b88b184e59f3b2) | `ec8d958e19f4f6212807801e4cb54a667472cfe4` |

The six commit subjects, in the same order, are:

1. `docs: define assessment acceptance criteria and Flutter foundation`
2. `feat: add persistent mock notice repository and transactional read saves`
3. `feat: deliver polished bilingual notice board with optimistic recovery`
4. `ci: gate changes on review, analysis, behavior, coverage and release build`
5. `fix: finish Material migration without deprecated compatibility wrappers`
6. `docs: publish visual evidence, reproduction guide and AI prompt log`

The local quality gate ran against original commit `8dfdddd0bcd50b27c68e70c51776064d8f6079b5`. Its public equivalent is [`2f2f98165b417bffebd57c40334fc44b4c443d67`](https://github.com/nirjharff2/notice-101/commit/2f2f98165b417bffebd57c40334fc44b4c443d67); both reference tree `e4e64edfe173a7773b5c9bc7c09a65262708dc1a`. The following delivery commit adds documentation, captured evidence, and browser reproduction tooling without changing the application source, tests, dependencies, or quality workflow.

### Verified remote publication run

| Item | Status |
| --- | --- |
| Public repository and initial publication | Verified by the delivery owner; exact tree and binary checks passed |
| GitHub Actions run | [48086591681](https://github.com/nirjharff2/notice-101/actions/runs/48086591681), completed successfully for `fd5f70dd589c662a4efe600703b88b184e59f3b2` |
| Automated review | Completed successfully |
| Analyze and test | Completed successfully; 46 tests passed, no analysis issues, 95.56% core coverage (237/248 lines; minimum 80%) |
| Release web build | Completed successfully |
| Quality gate | Completed successfully after all three prerequisite jobs succeeded |
| Required-check branch protection | No active rule found on the subsequent settings refresh; public API reports `protected: false`. Restoring enforcement awaits the owner's preference |

The [machine-readable remote result](verification/github-actions.json) records
the published tree, run, job conclusions, test count, coverage, and observed
branch-protection state.

The delivery owner inspected the remote run and the **Analyze and test** job
`147548644973`. Its logs report 46 passing tests, `No issues found`, and a passing
95.56% coverage result. The run's completion update was recorded at
`2026-12-08T14:54:52Z`. This is the successful initial publication run, not a claim
that later documentation commits have already passed or merged.

The initial creation banner confirmed a classic rule for `main`, but a fresh
inspection of [branch settings](https://github.com/nirjharff2/notice-101/settings/branches)
found no saved rule. Independent public API calls also returned `protected: false`
and an empty protected-branch list. Accordingly, this delivery does not claim
that GitHub currently enforces required checks. Restoring the rule awaits the
repository owner's preference. The
[quality-gate guide](QUALITY_GATES.md#observed-protection-for-main) records the
observed state and recommended configuration. Passing CI does not constitute
human approval.
