# Quality gates and review

The repository has a reproducible local gate and a GitHub Actions workflow. A passing workflow means its explicit checks passed for that commit. It does not mean a human approved the implementation or that GitHub branch protection is enabled.

## Run the complete gate

Install the exact Flutter release in [`.flutter-version`](../.flutter-version), then run from the repository root:

```sh
bash tool/quality_gate.sh
```

The script checks the installed SDK against that pin and obtains dependencies with `flutter pub get --enforce-lockfile`. It sets `CI=true` and `FLUTTER_SUPPRESS_ANALYTICS=true` before invoking Flutter so the gate uses its noninteractive bot path without host-metadata detection. Commit intentional changes to generated files and `pubspec.lock` before running the complete gate: regeneration must leave those tracked files unchanged. Missing generated files must also be committed.

The same entry point exposes the three independent CI stages:

```sh
bash tool/quality_gate.sh review
bash tool/quality_gate.sh verify
bash tool/quality_gate.sh build
```

| Job | Required checks | Evidence |
| --- | --- | --- |
| Automated review | Feature boundaries, English/Bangla translation parity and placeholders, referenced literal translation keys, twelve valid bilingual notices, required stack usage, SDK/lockfile presence, obvious credential/config patterns, pinned workflow actions | `build/reports/review.json` and `review.md` |
| Analyze and test | Generated-code freshness, formatting, Flutter analysis with fatal infos, all Flutter tests, at least 80% line coverage of handwritten data and notice-controller code | `coverage/lcov.info`, `build/reports/coverage.json` and `coverage.md` |
| Release web build | A release-mode Flutter web compilation with renderer resources bundled locally (`--no-web-resources-cdn`) | `build/web/` |
| Quality gate | Every job above must finish with `success`; failures, skips, and cancellations cannot count as a pass | Stable required-check name |

### What the automated review checks

[`tool/review.dart`](../tool/review.dart) uses Dart's standard library and exits nonzero for findings. It checks direct imports/exports across feature layers; it is not a transitive dependency analyzer. Presentation cannot directly import data, and domain cannot directly import either data or presentation. Every feature must have data, domain, and presentation source.

It validates both translation assets, equal keys and interpolation placeholders, literal `.tr()`/`.plural()` lookups, and common untranslated `Text`/tooltip/input-label literals. Dynamic translation keys and runtime text composition still require widget tests and review. The fixture gate checks unique IDs, the twelve-record requirement, nonempty bilingual fields, Bangla characters, category syntax, valid times, Boolean read flags, and safe HTTPS attachment URL shape.

The credential check detects a small set of known token/private-key patterns and prohibited configuration files in tracked and nonignored files. It never prints matched credential values. This limited check is not a comprehensive secret scanner or a security audit.

### Coverage scope

[`tool/check_coverage.dart`](../tool/check_coverage.dart) measures executable LCOV lines in `lib/features/**/data/*.dart` (including nested files) and feature files ending in `_controller.dart`. Generated `.g.dart` and `.freezed.dart` files are excluded. Every handwritten core source must appear in the coverage report; silently omitting an untested file fails the check. The combined coverage must be at least 80%.

Coverage demonstrates execution, not assertion quality. The meaningful scenarios are optimistic success/failure, exact rollback, retry, persistence, overlapping operations, double taps, five-second loading, and refresh behavior. UI layout, theme, language, and accessibility need their own widget tests and visual evidence.

## GitHub enforcement

[`.github/workflows/quality.yml`](../.github/workflows/quality.yml) runs on pull requests, pushes to `main`, and manual dispatch. Jobs use read-only repository permissions, explicit timeouts, and concurrency cancellation. Checkout does not retain credentials, and the workflow does not use `pull_request_target`. External actions are pinned to full upstream commit SHAs. Flutter's version comes from `.flutter-version`; the Flutter action's `flutter-version-file` option is not used because it expects a pubspec or FVM configuration, rather than this plain version file.

For remote enforcement, the repository owner must configure a branch ruleset or protection rule for `main` that:

1. Requires pull requests before merging.
2. Requires the **Quality gate** status check.
3. Requires the branch to be up to date and review conversations to be resolved.
4. Prevents force pushes and branch deletion.

Requiring one approving review is appropriate when another maintainer is available. An automated policy report is not an approving review. Enforce rules for administrators too if the repository's ownership model permits it. Check the repository's live settings to confirm enforcement; these files cannot configure a server-side rule by themselves.

### Observed protection for main

The initial creation screen confirmed a classic rule for `main`. A subsequent
fresh inspection of [the repository's branch settings](https://github.com/nirjharff2/notice-101/settings/branches)
showed no saved rule. The public branch API independently returned
`protected: false`, and its protected-branch listing was empty. The current
observed state is therefore **no active branch protection**; the creation banner
is not evidence of continuing enforcement. Restoring protection awaits the
repository owner's preference.

The recommended configuration, if protection is restored, is:

| Setting | Recommended configuration |
| --- | --- |
| Pull request before merging | Required |
| Required status check | **Quality gate**, with GitHub Actions as the expected source |
| Branch up to date before merging | Required |
| Review conversations resolved | Required |
| Required human approvals | Zero |
| Administrator bypass | Disabled |
| Force pushes | Disabled |
| Branch deletion | Disabled |

[Run 48086591681](https://github.com/nirjharff2/notice-101/actions/runs/48086591681)
completed successfully on the initial published snapshot
`fd5f70dd589c662a4efe600703b88b184e59f3b2`. **Automated review**, **Analyze and test**,
**Release web build**, and **Quality gate** all passed. The test job reported 46
passing tests, clean analysis, and 95.56% core line coverage.

The successful run is verified evidence for that commit. It does not establish
human approval, active required-check enforcement, or the result of a later pull
request. Until protection is restored, maintainers must inspect all check
conclusions before merging; GitHub does not enforce the recommended settings
above. The delivery documentation is submitted as a pull request and checked
before merge.

The workflow stores its review/coverage reports for 30 days and the web build for 14 days. It builds an artifact; it does not deploy a public website.

## Independent implementation review

Review the actual diff after implementation and after any substantial fix. Focus on transaction boundaries, stale fetches, rollback ownership, persistence failure, widget lifetime, accessibility, and whether evidence matches the claimed behavior. Record findings and resolutions in the project's review documentation. Do not substitute the existence of these scripts for a completed review.

## Dependency maintenance

Dependabot is configured for GitHub Actions and Dart `pub` dependencies. Updates remain pull requests and must pass the same checks; there is no automatic merge. Revalidate generated output and the SDK pin when updating Dart packages.

Upstream action references were resolved against the official GitHub API on 2026-12-08:

| Action | Verified tag | Pinned commit |
| --- | --- | --- |
| `actions/checkout` | `v6` | [`d23441a48e516b6c34aea4fa41551a30e30af803`](https://github.com/actions/checkout/commit/d23441a48e516b6c34aea4fa41551a30e30af803) |
| `subosito/flutter-action` | `v2` | [`1a449444c387b1966244ae4d4f8c696479add0b2`](https://github.com/subosito/flutter-action/commit/1a449444c387b1966244ae4d4f8c696479add0b2) |
| `actions/upload-artifact` | `v4` | [`ea165f8d65b6e75b540449e92b4886f43607fa02`](https://github.com/actions/upload-artifact/commit/ea165f8d65b6e75b540449e92b4886f43607fa02) |

References: [Flutter action configuration](https://github.com/subosito/flutter-action), [GitHub required status checks](https://docs.github.com/en/repositories/configuring-branches-and-merges-in-your-repository/managing-protected-branches/about-protected-branches), and [Dependabot package ecosystems](https://docs.github.com/en/code-security/reference/supply-chain-security/dependabot-options-reference#package-ecosystem).
