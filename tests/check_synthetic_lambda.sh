#!/bin/bash
# Copyright (C) 2026 The Android Open Source Project
#
# Licensed under the Apache License, Version 2.0 (the "License");
# you may not use this file except in compliance with the License.
# You may obtain a copy of the License at
#
#      http://www.apache.org/licenses/LICENSE-2.0
#
# Unless required by applicable law or agreed to in writing, software
# distributed under the License is distributed on an "AS IS" BASIS,
# WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
# See the License for the specific language governing permissions and
# limitations under the License.

# Simple test to check if the synthetic lambda was successfully matched
# and written to the binary profile.

# Find all profile files and iterate through them
PROF_FILES=$(find . -name "*.prof")

if [ -z "$PROF_FILES" ]; then
  echo "No profile files found"
  exit 1
fi

FAILED=0

for PROF_FILE in $PROF_FILES; do
  # Determine the corresponding JAR file. The build system places the profile
  # at dexpreopt/<ModuleName>/profile.prof. We extract the <ModuleName>
  # and look for <ModuleName>.jar.
  DIR_NAME=$(dirname "$PROF_FILE")
  MODULE_NAME=$(basename "$DIR_NAME")
  JAR_FILE=$(find . -name "${MODULE_NAME}.jar" | head -n 1)

  if [ -z "$JAR_FILE" ]; then
    echo "JAR file for $PROF_FILE not found (checked for ${MODULE_NAME}.jar)"
    FAILED=1
    continue
  fi

  echo "--------------------------------------------------------"
  echo "Checking profile: $PROF_FILE with JAR: $JAR_FILE"

  # Use profman to dump the contents of the binary profile
  ./profman --dump-only --profile-file="$PROF_FILE" --apk="$JAR_FILE" > profile_dump.txt

  # We check for either the full name or the minimized name in the output.
  # Full name: com/android/tests/syntheticlambda/SyntheticLambdaSample$$ExternalSyntheticLambda0
  # Minimized name: com/android/tests/syntheticlambda/SyntheticLambdaSample$$0
  if grep -qE 'SyntheticLambdaSample\$\$(ExternalSyntheticLambda)?0\.accept' profile_dump.txt; then
    echo "Found synthetic lambda symbol in $PROF_FILE. Profile matching worked!"
  else
    echo "Synthetic lambda symbol not found in $PROF_FILE. Profile matching failed."
    echo "Profile dump:"
    cat profile_dump.txt
    FAILED=1
  fi
done

exit $FAILED
