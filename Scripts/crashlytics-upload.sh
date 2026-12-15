#!/bin/bash
# Uploads the dSYM to Crashlytics so release crashes come back symbolicated.
# The script ships inside the SPM checkout, which only exists after the package
# is resolved — missing it degrades to a warning instead of failing the build.

RUN_SCRIPT="${BUILD_DIR%/Build/*}/SourcePackages/checkouts/firebase-ios-sdk/Crashlytics/run"

if [ ! -f "${PROJECT_DIR}/MedReminder/App/GoogleService-Info.plist" ]; then
  echo "note: GoogleService-Info.plist missing, skipping the Crashlytics dSYM upload"
elif [ -x "$RUN_SCRIPT" ]; then
  "$RUN_SCRIPT"
else
  echo "warning: Crashlytics run script not found. Resolve the packages (File > Packages > Resolve Package Versions)"
fi
