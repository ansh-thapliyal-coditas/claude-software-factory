#!/usr/bin/env bash
# Validation item 3: full-stack onboarding activates both profiles, with their own paths and the
# backend's Gradle and Redis modules.
. "$(dirname "$0")/../lib.sh"
bash "$(dirname "$0")/01-onboard-java.sh" fullstack "java angular" ""; rc=$?
C="$EVIDENCE_ROOT/onboard-fullstack/config.yaml"
check "java path is the backend"     grep -Eq '^  java: *"?backend/' "$C"
check "angular path is the frontend" grep -Eq '^  angular: *"?frontend/' "$C"
check "gradle module detected"       grep -Eq '^modules:.*gradle' "$C"
check "redis module detected"        grep -Eq '^modules:.*redis' "$C"
check "gradle gates use the wrapper" grep -q 'gradlew' "$C"
check "angular gates present"        grep -q '^  angular-test:' "$C"
summary && [ $rc -eq 0 ]
