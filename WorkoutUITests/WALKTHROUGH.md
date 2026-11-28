# Walkthrough coverage

`make walkthrough` runs `WalkthroughUITests` on iPhone 18 Pro Max and iPhone 17e. It writes
screenshots, the accessibility audit and an `index.html` contact sheet to `build/walkthrough/`.
It runs locally only and is skipped in `make test` and CI.

Passes:
1. **test1_FullJourney** covers every control below.
2. **test2_LargestText** revisits every screen at the largest accessibility text size.
3. **test3_AccentColours** revisits every screen in the Carbon and Pulse accent colours.

Each screenshot also runs Apple's accessibility audit. The audit checks contrast, clipped
text, tap-target size, Dynamic Type support, missing labels and element traits.

When you add a screen or control, add a row here and a step in the journey.

| Screen | Control | Journey section |
|---|---|---|
| Tab bar | Workout, Recovery, History, Exercises, Settings | every section |
| Workout tab (blank plan) | Load Template, Add Exercise | Fresh install, Staging |
| Workout tab (toolbar) | Workout Settings, Templates | Schedule, Templates |
| Workout tab (plan) | exercise row (opens editor), swipe Delete, Start Workout | Staging, Workout |
| Workout tab | Replace plan alert: Cancel / Load | Staging, helpers |
| Load Template sheet | Manage Templates, template row, Cancel | Templates |
| Manage Templates | + Add Template, row (edit), swipe Delete, delete alert Cancel, Cancel | Templates |
| Template editor | name, description, Add Exercise, exercise row, swipe Delete, Save (disabled/enabled), Cancel | Templates |
| Exercise picker | search, no-results, select, Cancel | Templates, Staging, Workout |
| Template exercise editor | weight field, Add Set, swipe Delete set, rest field, Done, Cancel | Templates, Staging |
| Rest time popover | wheel, dismiss | Templates, Settings |
| Workout Settings | Weekly Schedule row | Schedule |
| Weekly Schedule | weekday row | Schedule |
| Assign Template sheet | template row | Schedule |
| Active workout | Minimize, Cancel (x), exercise row, swipe Delete, Add Exercise, Finish | Workout, Cancel & discard |
| Mini bar | tap to expand, shown on other tabs | Workout |
| Cancel dialog | Keep Going, Cancel Workout | Workout, Cancel & discard |
| Exercise tracking | info, plate calculator (enabled/disabled), Log Set (enabled/disabled), current weight/reps cells, completed row edit, Update Set, Cancel edit, Add Set, swipe Delete extra set, Done | Workout |
| Rest timer | +10s, −10s, Skip, runs out by itself | Workout |
| Plate calculator | Done, both units | Workout, Other unit |
| Summary | Add a note, note Done, Save Workout, Discard, Keep, Discard Workout | Workout, Cancel & discard |
| Save confirmation | auto-dismiss | Workout |
| History | session row, Progress button | History, Other unit |
| History detail | scroll | History, Other unit |
| Progress | Select Exercise, exercise sheet row, period menu, scroll | History |
| Recovery | muscle row select / deselect, scroll | Recovery |
| Exercise library | search, no results, filter menu, Muscle Group, Difficulty, Clear Filters, row | Exercises |
| Exercise detail | + Add to Template, history button, scroll | Exercises, Workout |
| Exercise history | with data, empty | Exercises |
| Settings | accent swatches, Weight Unit menu, Plate Setup, default rest, Workout Reminders, Export & Import | Settings |
| Plate Setup | stepper +/−, plate toggle | Settings |
| Notifications | Daily Reminder toggle, permission alert, Reminder Time | Settings |
| Data Management | Export (share sheet), Import (file picker) | Settings |

Not covered: whether notifications are actually delivered, the contents of the share sheet
and file picker, haptics, and what happens when the app is backgrounded.
