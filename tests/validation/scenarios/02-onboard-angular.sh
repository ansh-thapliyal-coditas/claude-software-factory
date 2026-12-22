#!/usr/bin/env bash
# Validation item 2: Angular-only onboarding activates no Java capabilities.
exec bash "$(dirname "$0")/01-onboard-java.sh" angular-app angular java
