# Workout

[![iOS Build](https://github.com/dexwritescode/Workout/actions/workflows/ios-build.yml/badge.svg)](https://github.com/dexwritescode/Workout/actions/workflows/ios-build.yml)
[![iOS Test](https://github.com/dexwritescode/Workout/actions/workflows/ios-test.yml/badge.svg)](https://github.com/dexwritescode/Workout/actions/workflows/ios-test.yml)
[![License: AGPL-3.0](https://img.shields.io/badge/License-AGPL%203.0-blue.svg)](LICENSE)

Offline-first workout tracking app for iPhone. No account, no cloud, no subscription — your data stays on your device.

## Features

**Workout planning**
- Create, edit, and delete workout templates with per-set weight and rep targets
- Weekly schedule: today's assigned template loads automatically; otherwise start blank, load any template, or pick exercises
- Review and adjust the workout before starting it
- Add exercises mid-session without modifying the underlying template

**Active workout**
- Set-by-set logging with weight, reps, and completion tracking
- Last-session context for each exercise, with a progressive overload hint
- Optional session notes when finishing a workout
- Persistent mini-bar keeps your session accessible across all tabs
- Rest timer that survives app backgrounding
- Plate calculator for loading the bar

**Recovery**
- Per-muscle fatigue model updated after every session
- Interactive body map, front and back, colored by fatigue; tap a muscle to see when it will be ready
- Summary of which muscles are still recovering, and a list of every muscle group

**History & analytics**
- Full session history with per-exercise set breakdown
- Per-exercise strength history with estimated 1RM chart
- Weekly volume, muscle volume, 1RM trend, 12-week activity heatmap, and personal records

**Exercise library**
- 876 exercises with muscle targets, difficulty ratings, instructions, and images
- Search by name, muscle, or equipment; filter by muscle group and difficulty

**Settings**
- Weight unit (kg / lb)
- Default rest time
- Plate configuration
- Daily workout reminders
- Full JSON export and import

## Requirements

iOS 27+. No external accounts or network access required.

## Development

See [CONTRIBUTING.md](CONTRIBUTING.md) for architecture, build instructions, and how to run the tests.
