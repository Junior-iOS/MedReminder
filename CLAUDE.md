# Med Reminder: project conventions

These rules add to the global `~/.claude/CLAUDE.md`. CineNow is the reference project for structure and style.

## Architecture

- MVVM + Clean Architecture, iOS 18+, Swift 6.
- `Core`: domain models, repository and service protocols, mocks, logging, analytics. No UI, no SwiftData.
- `DesignSystem`: reusable SwiftUI components and tokens.
- `Persistence`: SwiftData implementations of the `Core` repository protocols. ViewModels never import SwiftData.
- ViewModels are `@MainActor @Observable`, with dependencies injected through the initializer, behind protocols.
- Every View has a `#Preview` fed by `.mock` data. Flag any View over 400 lines.
- Logging through `Log` (`os.log`), never `print`.

## Language

- **Code comments in English**, as short as possible. Comment only the *why* that the code doesn't show.
- **`// MARK: -` sections** to organize types.
- **Commits, branch names and PR titles/descriptions in English.**
- User-facing text goes through `Core/Sources/Core/Localizable/Localizable.xcstrings` (en + pt-BR).

## Naming

Every new branch takes the next number (MED-001, MED-002…), never reusing one. Its commits and PR share that number:

- Branch: `MED-001/feature-description` (kebab-case)
- Commit: `MED-001 - Commit description`
- PR title: `[MED-001] - Description`

## Git

No commit, push or PR without explicit approval. Everything goes through the user's review first.

Never add AI attribution anywhere: no "Generated with Claude Code", `Co-Authored-By` trailers, session links or similar in code, commits or PRs.
