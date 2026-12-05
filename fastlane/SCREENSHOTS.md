<!--
SPDX-FileCopyrightText: 2026 Stanford University
SPDX-License-Identifier: MIT
-->

# Screenshot capture

Start a dedicated seeded Firebase emulator as described in the [project README](../README.md). Launch the Debug app on a simulator with `--skipOnboarding --setupTestEnvironment --useFirebaseEmulator --skipRemoteNotificationRegistration` to enroll the synthetic participant using the PATIENT0 invitation.

Copy the participant's UID from the local Authentication emulator. The backend's `defaultSeed` function replaces the selected participant's generated records. Run these commands only with the synthetic participant in the dedicated emulator. The second request computes medication recommendations and symptom scores from the first request's records.

```sh
export SCREENSHOT_PARTICIPANT_UID='<local synthetic participant UID>'
python3 - <<'PY'
import json
import os
import urllib.request

endpoint = "http://127.0.0.1:5001/demo-engage-hf/us-central1/defaultSeed"
uid = os.environ["SCREENSHOT_PARTICIPANT_UID"]
for collections in [
    ["appointments", "bloodPressureObservations", "bodyWeightObservations",
     "creatinineObservations", "dryWeightObservations", "eGfrObservations",
     "heartRateObservations", "medicationRequests", "messages", "potassiumObservations",
     "questionnaireResponses"],
    ["medicationRecommendations", "symptomScores"],
]:
    body = {"only": [], "userData": [{"userId": uid, "only": collections}]}
    request = urllib.request.Request(endpoint, data=json.dumps(body).encode(),
                                     headers={"Content-Type": "application/json"})
    with urllib.request.urlopen(request) as response:
        print(response.status)
PY
```

Install the matching iOS Simulator runtime for the selected Xcode and the RocketSim CLI, which controls the Duo hinge and renders the README device frame. Run the lane from the repository root.

```sh
fastlane ios screenshots
```

The lane writes the English App Store listing to `fastlane/screenshots/en-US`. The same six scenes appear in the project README in a black iPhone 18 Pro frame, which RocketSim renders into `docs/screenshots`; this part of the lane needs RocketSim running. To capture one device family, pass `device:pro`, `device:pro_max`, `device:ipad`, `device:duo`, or `device:readme`. Combine families with a comma, such as `device:ipad,duo`. Use `screens:02-Heart-Health` to refresh a single scene across the selected families. Multiple scene names can be separated by commas. To reuse a build directory, pass `derived_data:/path/to/DerivedData`.
