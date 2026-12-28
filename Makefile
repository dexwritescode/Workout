PROJECT := Workout.xcodeproj
SCHEME  := Workout
SIM     := iPhone 18 Pro
SIM_US  := iPhone 18 Pro Max
BUNDLE  := com.example.Workout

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
test: ## Full clean run before pushing: unit tests, plus UI tests as a Canadian and a US phone at once (~20 min)
	xcodebuild clean build-for-testing \
		-project $(PROJECT) \
		-scheme $(SCHEME) \
		-destination "generic/platform=iOS Simulator" \
		ARCHS=arm64 \
		CODE_SIGNING_ALLOWED=NO
	@set -o pipefail; \
	run() { \
		name=$$1; region=$$2; sim=$$3; shift 3; \
		TEST_RUNNER_UITEST_REGION=$$region xcodebuild test-without-building \
			-project $(PROJECT) \
			-scheme $(SCHEME) \
			-destination "platform=iOS Simulator,name=$$sim" \
			"$$@" \
			CODE_SIGNING_ALLOWED=NO 2>&1 | sed -l "s/^/[$$name] /"; \
	}; \
	run Canada en_CA "$(SIM)" & canada=$$!; \
	run US en_US "$(SIM_US)" -only-testing:WorkoutUITests & us=$$!; \
	failed=0; \
	wait $$canada && canada=passed || { canada=FAILED; failed=1; }; \
	wait $$us && us=passed || { us=FAILED; failed=1; }; \
	echo "Canada: $$canada · US: $$us"; \
	exit $$failed

.PHONY: test-unit
test-unit: ## Unit tests only, incremental (~30s) — the loop while coding
	xcodebuild test \
		-project $(PROJECT) \
		-scheme $(SCHEME) \
		-destination "platform=iOS Simulator,name=$(SIM)" \
		-only-testing:WorkoutTests \
		CODE_SIGNING_ALLOWED=NO

.PHONY: test-ui
test-ui: ## UI tests only, incremental (~5 min)
	xcodebuild test \
		-project $(PROJECT) \
		-scheme $(SCHEME) \
		-destination "platform=iOS Simulator,name=$(SIM)" \
		-only-testing:WorkoutUITests \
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
