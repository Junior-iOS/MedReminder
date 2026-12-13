# Med Reminder

A SwiftUI app to remember your medication: schedule doses, get reminded on time and keep a history of what you took. Everything stays on the device, with an optional Face ID lock.

## Requirements

- iOS 18.0+
- Xcode 26.0+
- Swift 6.0+
- [XcodeGen](https://github.com/yonaskolb/XcodeGen) — the `.xcodeproj` is generated, not committed
- [just](https://github.com/casey/just) (optional)

## Architecture

**MVVM + Clean Architecture**, with the platform-agnostic code in local Swift packages:

| Package | Responsibility |
| --- | --- |
| `Core` | Domain models, repository protocols, logging, analytics. No UI. |
| `DesignSystem` | Reusable SwiftUI components and tokens |
| `Persistence` | SwiftData implementations of the `Core` protocols |

## Project structure

```
MedReminder/        iPhone & iPad app
Core/               Shared domain layer (Swift package)
DesignSystem/       UI components (Swift package)
Persistence/        SwiftData layer (Swift package)
project.yml         XcodeGen spec
```

## Setup

```bash
just open        # or: xcodegen generate && open MedReminder.xcodeproj
```

## Testing

Written with [Swift Testing](https://developer.apple.com/documentation/testing).

```bash
just test-core          # Core package only
just test-persistence   # Persistence package only
```

---

NJ Development® by Nelson Junior
