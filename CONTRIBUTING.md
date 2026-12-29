# Contributing

## Architecture

**Pattern**: MVVM + Services — `SwiftData Models → Services → @Observable ViewModels → SwiftUI Views`

iOS 27+, built with Xcode 27. One external dependency: [`MuscleMap`](https://github.com/melihcolpan/MuscleMap) (SPM) for the interactive muscle silhouette view.

### Data layer (SwiftData, 10 models)

```
Exercise           — seeded from exercises.json; enums stored as String raw values
WorkoutTemplate    ─┬─ TemplateExercise ─┬─ TemplateSet   (per-set weight/rep targets)
                    │                    └─ Exercise
WorkoutSession     ─┴─ CompletedExercise ─── ExerciseSet   (actual logged sets)
UserSettings       — singleton; weight unit, rest time, plates, reminders, synced catalog version
MuscleRecoveryState — one row per MuscleGroup; stores fatigueLevel (0–1) + lastUpdated
DayTemplateAssignment — one row per weekday; the template scheduled for it, if any
```

Enums stored as `String` raw values with typed computed accessors. `exercises.json` (in `resources/` at repo root) is generated from free-exercise-db by `scripts/import_exercises.py`; never edit it by hand. The script bumps `catalogVersion` when the exercises change, and `SeedDataService` syncs existing stores to it at launch (new exercises added, changed ones updated, dropped ones retired).

### Services

- **RecoveryEngine** — deterministic fatigue model: `tanh(volume/5000) × 0.85`, exponential decay with a half-life set by each muscle's recovery time (24, 48 or 72 h). A muscle counts as recovered from 75%. Secondary muscles receive 50% of volume. Updates are additive.
- **RecoverySummary** — which muscles are still recovering and when they will all be ready
- **SeedDataService** — first-launch data and the exercise catalog sync
- **NotificationManager** — daily workout reminders and rest-timer background notifications
- **ExportService / ImportService** — full JSON backup & restore

### Views (5-tab navigation)

- **Workout** — staging view (today's scheduled template, or a blank plan to load a template into) → active workout flow (set logging, rest timer, plate calculator, workout summary). `ActiveWorkoutCoordinator` maintains session state across all tabs and surfaces a persistent mini-bar via `tabViewBottomAccessory`.
- **Recovery** — an interactive `MuscleMap` body map (swipe for the back, tap a muscle for its recovery) with a summary line; Muscle Groups opens the full list
- **History** — chronological session list with detail view; toolbar icon opens the Analytics screen (weekly volume, muscle volume, 1RM trend, 12-week activity heatmap, personal records, workout frequency)
- **Exercises** — library with search and filters (muscle group, difficulty), with exercise detail (muscle targets, difficulty, media images, per-exercise history)
- **Settings** — weight unit, plate setup, default rest time, workout reminders, data export/import. The weekly schedule is in Workout Settings, on the Workout tab

### Design system

- `AppStyle.swift` — dark-theme color palette, spacing tokens (xxs–xxxl), radius tokens, icon sizes; one accent color, `AppStyle.Colors.brand` (orange)
- `ScaledFont.swift` — `.appFont()`, which scales with Dynamic Type; use it for all text
- `AdaptiveStack.swift` — a row that stacks vertically at the accessibility text sizes
- `ButtonStyles.swift` — `PrimaryActionButtonStyle`, `SecondaryButtonStyle`, `ScaleButtonStyle`
- `ViewModifiers.swift` — `.sectionHeader()`, `.setValueFieldStyle()`, `.setValueText()`, `.dismissesKeyboardOnTap()`

## Getting started

```bash
# 1. Clone the repo
git clone https://github.com/dexwritescode/Workout.git
cd Workout

# 2. Set up code signing (required once before opening in Xcode)
cp Config/Signing.xcconfig.example Config/Signing.xcconfig
# Fill in DEVELOPMENT_TEAM and BUNDLE_ID_PREFIX in the new file

# 3. Open in Xcode
open Workout.xcodeproj
```

`Config/Signing.xcconfig` is gitignored — your developer credentials stay local. CI uses `CODE_SIGNING_ALLOWED=NO`.

## Build & test

```bash
# Build (no signing required)
xcodebuild -scheme Workout -configuration Debug -sdk iphonesimulator \
  CODE_SIGNING_ALLOWED=NO build -project Workout.xcodeproj

# Run tests (always use clean to avoid stale derived data masking failures)
xcodebuild clean test -scheme Workout \
  -destination "platform=iOS Simulator,name=iPhone 18 Pro" \
  CODE_SIGNING_ALLOWED=NO -project Workout.xcodeproj
```

Or use the Makefile (`make help` lists every target):

- `make test-unit` — unit tests only, the loop while coding
- `make test` — clean build, unit and UI tests on an iPhone 18 Pro Max; run it before pushing
- `make test-accessibility` — the VoiceOver and largest-text UI tests, which `make test` skips; run it after changing labels, layout or text sizes
- `make test-release` — every test, then the UI tests on the other devices; run it before a release

**Unit tests** (`WorkoutTests/`, Swift Testing) cover the models, services and the calculations behind the views, using in-memory SwiftData stores. **UI tests** (`WorkoutUITests/`, XCTest) launch the app with `--ui-testing`, which starts each run from an empty in-memory store. They run as a Canadian phone, starting in kg; `make test-release` also runs them as a US one, starting in lbs, or set `TEST_RUNNER_UITEST_REGION=en_US`.

CI compiles the app and runs the unit tests on every pull request and again on `main`. It doesn't run the UI tests, so run them locally before pushing. Changes to docs alone skip CI.

## Repo layout

```
Workout/
├── Workout.xcodeproj/
├── Workout/                iOS app source
│   ├── Models/Domain/      the other 9 @Model classes: Exercise, WorkoutTemplate, UserSettings…
│   ├── Models/Recovery/    MuscleRecoveryState
│   ├── Models/Enums.swift  MuscleGroup, DifficultyLevel, WeightUnit, Weekday
│   ├── Services/           RecoveryEngine, SeedDataService, Export/Import, NotificationManager
│   ├── Views/              one subfolder per tab + shared ActiveWorkout flow
│   └── Design/             AppStyle, ScaledFont, ButtonStyles, ViewModifiers, shared controls
├── WorkoutTests/           unit tests
├── WorkoutUITests/         UI tests
├── scripts/                import_exercises.py, walkthrough.sh
├── Config/                 Signing.xcconfig (gitignored), .example committed
├── resources/
│   ├── exercises.json      exercise database
│   └── media/              exercise images, one folder per exercise
├── CONTRIBUTING.md
└── README.md
```
