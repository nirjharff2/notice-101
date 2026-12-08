# Verification and reproducible evidence

## Local quality gate

`bash tool/quality_gate.sh` completed successfully on Flutter 3.50.2 / Dart 3.14.2.
The exact application source commit and machine-readable results are in
[`verification/local-gates.json`](verification/local-gates.json).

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

GitHub Actions execution and branch-protection enforcement require the public
repository to be created and configured. The included workflow and passing local
gate are not presented as proof that server-side branch protection is active.
