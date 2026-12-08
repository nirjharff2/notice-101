# Assessment acceptance matrix

The source is the user-supplied **Assessment Brief.pdf**, Notice 101, four pages. The private uploaded brief is not redistributed in this public repository.

| Requirement | Implementation commitment | Verification |
|---|---|---|
| Single notice screen | Expand notice cards in place; no detail route | Widget and visual review |
| Loading state | Exactly five-second mock GET, visible skeletons | Fake-clock test and recording |
| Empty and load failure | Dedicated empty view, friendly error with Retry | Widget and repository tests |
| All / Unread | Global unread count and explicit unread label | Controller and widget tests |
| Mark read / all | Optimistic updates, single and bulk rollback, Retry | Controlled asynchronous tests |
| Double taps | Guard duplicate writes; block overlapping bulk writes | Controller tests |
| Local persistence | Persist complete read flags before committing mock memory | Repository restart/storage failure tests |
| Pull to refresh | Always-scrollable refreshable states | Widget gesture test |
| Languages and themes | English/Bangla; light/dark; bundled fonts | Localization gate and screenshots |
| Data | Twelve fictional notices from five provided examples | Automated fixture validation |
| Architecture | Feature folders; presentation has no data imports | Automated source gate |
| Dependencies | Required packages used, code generation checked | Analyze and regeneration gate |
| Delivery | At least three meaningful commits, docs, prompt log, screenshots and 30s video | Delivery checklist |

## Decisions resolving contradictions

1. Five seconds is the fetch delay because the state-verification section explicitly requires it twice. The half-second API suggestion is used for approximate save latency only.
2. The five starter notice meanings are retained and seven fictional notices are added to satisfy the twelve-notice requirement. Extracted Bangla typographic duplication is corrected.
3. An expanded card remains visible in the Unread filter until closed or the filter changes. Its read label and global unread count change instantly; this keeps its body readable.
4. Mark all read applies globally, including notices outside the current category filter.
5. Device disconnection is observed explicitly; the fake transport never calls an external API. Connectivity does not claim proof of upstream Internet reachability.
6. Demo controls supply deterministic one-shot failures and an empty dataset without editing JSON; the same empty state supports an actual empty JSON response.
