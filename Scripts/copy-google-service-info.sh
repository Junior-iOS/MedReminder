#!/bin/bash
# Copies GoogleService-Info.plist into the app when this machine has one.
# It isn't versioned; without it the app runs with Firebase disabled.

SOURCE="${PROJECT_DIR}/MedReminder/App/GoogleService-Info.plist"
DESTINATION="${BUILT_PRODUCTS_DIR}/${UNLOCALIZED_RESOURCES_FOLDER_PATH}/GoogleService-Info.plist"

if [ -f "$SOURCE" ]; then
  cp "$SOURCE" "$DESTINATION"
else
  rm -f "$DESTINATION"
  echo "note: GoogleService-Info.plist missing, Firebase stays disabled in this build"
fi
