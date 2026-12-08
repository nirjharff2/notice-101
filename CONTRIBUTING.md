# Contributing

Notice 101 is a small, single-screen notice board. Preserve its calm interaction model: notices expand in place, read changes are immediate, failures recover clearly, and the app works in English and Bangla.

## Work locally

1. Install the Flutter version in `.flutter-version` and follow the README setup instructions.
2. Create a focused branch from `main`.
3. Keep each feature under `lib/features/<feature>/{data,domain,presentation}`. Inject repositories through the composition root; presentation never directly imports data.
4. Add or update both localization files for visible copy, tooltips, and accessibility labels. Use the shared theme for color and spacing.
5. Add meaningful tests for changed behavior, including rollback and retry when changing writes.
6. Regenerate models/providers with `dart run build_runner build --delete-conflicting-outputs`, format with `dart format lib test tool`, and commit intentional generated output and lockfile updates.
7. Run `bash tool/quality_gate.sh`. See [the gate documentation](docs/QUALITY_GATES.md) for its stages and coverage scope.

## Submit a reviewable change

Use a short commit subject describing the resulting change, such as `fix: preserve expanded notice after optimistic read`. Keep unrelated work in separate commits. Do not rewrite published history merely to hide a failed check; follow-up fixes make the development history useful.

The pull request description should explain the problem, the behavior after the change, and the evidence used to verify it. For interface changes, include screenshots at the same phone viewport and check both languages, both themes, and larger text. Describe any limits to device or network testing honestly.

Record actual AI assistance in the project's prompt log. Review generated code before committing it and be prepared to explain the responsibilities and tradeoffs of every changed file. Do not include credentials, personal data, or the assessment's original PDF in a public contribution.

Passing checks are necessary for merging. Independent review should still examine concurrency, persistence, failure handling, accessibility, and whether the test assertions establish the intended behavior. A maintainer's server-side branch rules determine whether GitHub blocks an unapproved or failing merge.
