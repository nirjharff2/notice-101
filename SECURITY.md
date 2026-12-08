# Security

Notice 101 uses fictional local notices and a deterministic mock API. It has no authentication system, live student records, server credentials, or real production API. Device-local read flags are preferences, not sensitive storage or an authorization boundary.

## Report a vulnerability

For a concern involving confidential information, use the repository's **Security → Report a vulnerability** option if private vulnerability reporting is enabled. If it is unavailable, contact the repository owner through a private contact method shown on their GitHub profile. Do not publish credentials or private data in an issue.

For ordinary defects in this demonstration app, an issue with reproduction steps, platform/Flutter version, expected behavior, and observed behavior is sufficient. Redact personal information from screenshots and logs.

## Project controls

- The application has no real API keys, and repository review rejects common credential/config files and a limited set of known secret patterns.
- CI uses read-only repository permissions, pinned action revisions, isolated jobs, and explicit timeouts. Untrusted pull requests do not run through `pull_request_target`.
- Dependency versions are locked. Dependabot proposes updates for review; passing checks do not automatically merge them.
- Mock write failures are intentional and deterministic. A failed persistence operation must leave the authoritative read flags unchanged so the UI can roll back consistently.

These controls do not establish that the app is suitable for real student information. A production service would need authentication, authorization, a server-backed data model, privacy requirements, secure storage decisions, monitoring, and a separate threat review.
