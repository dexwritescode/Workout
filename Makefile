PROJECT := Workout.xcodeproj
SCHEME  := Workout
SIM     := iPhone 18 Pro Max
# The other devices, tested only for a release
RELEASE_SIMS := iPhone 18 Pro,iPhone 17e
# VoiceOver and largest-text tests: run for a release, or with make test-accessibility
ACCESSIBILITY := testVoiceOverReadsSetsAndNamesEveryControl testEveryTabWorksAtTheLargestTextSize
SKIP := $(ACCESSIBILITY:%=-skip-testing:WorkoutUITests/ScreenUITests/%)
BUNDLE  := com.example.Workout
SHELL   := /bin/bash

.DEFAULT_GOAL := help

# ── Build & Test ──────────────────────────────────────────────────────────────

.PHONY: build
build: ## Build for simulator (no signing required)
	xcodebuild \
		-project $(PROJECT) \
		-scheme $(SCHEME) \
		-configuration Debug \
		-sdk iphonesimulator \
		CODE_SIGNING_ALLOWED=NO \
		build

.PHONY: test
test: ## Full clean run, unit + UI tests on $(SIM), without the accessibility ones — once, before pushing
	caffeinate -i xcodebuild clean test \
		-project $(PROJECT) \
		-scheme $(SCHEME) \
		-destination "platform=iOS Simulator,name=$(SIM)" \
		$(SKIP) \
		CODE_SIGNING_ALLOWED=NO

.PHONY: test-release
test-release: SKIP :=
test-release: test ## Before a release: every test, then the UI tests on the other devices at once, as US phones
	@xcrun simctl list devices available | grep -q "iPhone 17e (" || xcrun simctl create "iPhone 17e" "iPhone 17e"
	@set -o pipefail; failed=0; pids=(); IFS=, read -ra sims <<< "$(RELEASE_SIMS)"; \
	for sim in "$${sims[@]}"; do \
		TEST_RUNNER_UITEST_REGION=en_US caffeinate -i xcodebuild test-without-building \
			-project $(PROJECT) \
			-scheme $(SCHEME) \
			-destination "platform=iOS Simulator,name=$$sim" \
			-only-testing:WorkoutUITests \
			CODE_SIGNING_ALLOWED=NO 2>&1 | sed -l "s/^/[$$sim] /" & \
		pids+=($$!); \
	done; \
	for i in "$${!sims[@]}"; do \
		wait "$${pids[$$i]}" && result=passed || { result=FAILED; failed=1; }; \
		summary="$$summary$${sims[$$i]}: $$result  "; \
	done; \
	echo "$$summary"; exit $$failed

.PHONY: test-unit
test-unit: ## Unit tests only, incremental (~30s) — the loop while coding
	xcodebuild test \
		-project $(PROJECT) \
		-scheme $(SCHEME) \
		-destination "platform=iOS Simulator,name=$(SIM)" \
		-only-testing:WorkoutTests \
		CODE_SIGNING_ALLOWED=NO

.PHONY: test-ui
test-ui: ## UI tests only, incremental, without the accessibility ones
	xcodebuild test \
		-project $(PROJECT) \
		-scheme $(SCHEME) \
		-destination "platform=iOS Simulator,name=$(SIM)" \
		-only-testing:WorkoutUITests \
		$(SKIP) \
		CODE_SIGNING_ALLOWED=NO

.PHONY: test-accessibility
test-accessibility: ## The VoiceOver and largest-text UI tests (~2 min) — after changing labels, layout or text sizes
	xcodebuild test \
		-project $(PROJECT) \
		-scheme $(SCHEME) \
		-destination "platform=iOS Simulator,name=$(SIM)" \
		$(ACCESSIBILITY:%=-only-testing:WorkoutUITests/ScreenUITests/%) \
		CODE_SIGNING_ALLOWED=NO

.PHONY: walkthrough
walkthrough: ## Tap through the whole app with screenshots + accessibility audit (local only, ~20-30 min)
	scripts/walkthrough.sh

# ── Run ───────────────────────────────────────────────────────────────────────

.PHONY: run
run: ## Build and launch in the simulator
	@SIM_ID=$$(xcrun simctl list devices available | grep "$(SIM)" | head -1 | sed 's/.*(\([A-F0-9-]*\)).*/\1/') && \
	xcodebuild \
		-project $(PROJECT) \
		-scheme $(SCHEME) \
		-configuration Debug \
		-destination "platform=iOS Simulator,id=$$SIM_ID" \
		CODE_SIGNING_ALLOWED=NO \
		build && \
	xcrun simctl boot $$SIM_ID 2>/dev/null || true && \
	open -a Simulator && \
	APP_PATH=$$(find ~/Library/Developer/Xcode/DerivedData -name "$(SCHEME).app" -path "*iphonesimulator*" 2>/dev/null | head -1) && \
	xcrun simctl install $$SIM_ID "$$APP_PATH" && \
	xcrun simctl launch $$SIM_ID $(BUNDLE)

# ── Help ──────────────────────────────────────────────────────────────────────

.PHONY: help
help: ## Show available targets
	@echo "Usage: make [target]"
	@echo ""
	@awk 'BEGIN {FS = ":.*##"} /^[a-zA-Z_-]+:.*##/ { printf "  \033[1;32m%-18s\033[0m %s\n", $$1, $$2 }' $(MAKEFILE_LIST)
