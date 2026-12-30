PROJECT := RemoteExecute.xcodeproj
SCHEME := RemoteExecute
IOS_DEST ?= generic/platform=iOS Simulator
SIM_NAME ?= iPhone 17 Pro Max

.PHONY: lint format check build-release test test-kit test-mac test-ios dead-code

lint:
	swiftlint --strict
	swiftformat --lint RemoteExecuteKit/Sources RemoteExecuteKit/Tests RemoteExecute RemoteExecuteTests

format:
	swiftformat RemoteExecuteKit/Sources RemoteExecuteKit/Tests RemoteExecute RemoteExecuteTests

check:
	swift build --package-path RemoteExecuteKit
	xcodebuild build -project $(PROJECT) -scheme $(SCHEME) -destination 'platform=macOS' CODE_SIGNING_ALLOWED=NO -quiet
	xcodebuild build -project $(PROJECT) -scheme $(SCHEME) -destination '$(IOS_DEST)' CODE_SIGNING_ALLOWED=NO -quiet

build-release:
	xcodebuild build -project $(PROJECT) -scheme $(SCHEME) -configuration Release -destination 'platform=macOS' -allowProvisioningUpdates
	xcodebuild build -project $(PROJECT) -scheme $(SCHEME) -configuration Release -destination 'generic/platform=iOS' -allowProvisioningUpdates

test-kit:
	swift test --package-path RemoteExecuteKit

test-mac:
	xcodebuild test -project $(PROJECT) -scheme $(SCHEME) -destination 'platform=macOS' -skip-testing:RemoteExecuteUITests

test-ios:
	xcodebuild test -project $(PROJECT) -scheme $(SCHEME) -destination 'platform=iOS Simulator,name=$(SIM_NAME)' -skip-testing:RemoteExecuteUITests

test: test-kit test-mac

dead-code:
	@if command -v periphery >/dev/null 2>&1; then \
		periphery scan --project $(PROJECT) --schemes $(SCHEME) --targets RemoteExecute --strict; \
	else \
		echo "periphery not installed (brew install periphery)"; \
	fi
