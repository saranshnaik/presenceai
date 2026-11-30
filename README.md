# PresenceAI

An Android app that learns when and how to nudge you to put your phone down, using usage signals, an online logistic regression, a multi-armed bandit and Gemini-written messages.

[![docker](https://github.com/saranshnaik/presenceai/actions/workflows/docker.yml/badge.svg)](https://github.com/saranshnaik/presenceai/actions/workflows/docker.yml)
![Kotlin](https://img.shields.io/badge/language-Kotlin-7F52FF)
![Android](https://img.shields.io/badge/platform-Android-3DDC84)
![Docker](https://img.shields.io/badge/docker-APK%20build-2496ED)

## Demo

N/A: no screenshots are committed yet. The app has a dashboard (presence score, insights, categories) and a permission screen; see `app/src/main/java/com/nophubbing/presenceai/ui/`.

## Problem

Phone overuse and "phubbing" (ignoring the people around you for your phone) are usually tackled with fixed screen-time limits that ignore context. PresenceAI was built at the HackCrux 2026 hackathon (LNMIIT, Jaipur) to adapt instead: it estimates the user's current state from behaviour, chooses a nudge strategy that has worked for this user before, and writes the nudge text with a generative model.

## Features

- Tracks app usage and notification-related behavioural signals; classifies apps into categories
- Online logistic regression that estimates the user's current state and keeps learning from new interactions
- ε-greedy multi-armed bandit that selects the nudge strategy, with a reward function driven by user feedback
- Personalised nudge text from the Google Gemini API
- Feedback collection after each nudge, fed back into the learning components
- Background monitoring through Android services and a notification listener; Jetpack Compose UI

## Architecture

```mermaid
flowchart LR
    S["Usage + notification signals<br/>(analytics, services)"] --> F["Feature extraction"] --> LR["Online logistic regression<br/>(ml)"]
    LR --> ST["User state / risk estimate"] --> B["ε-greedy bandit<br/>(rl)"]
    B --> N["Nudge selection"] --> G["Gemini nudge text<br/>(genai)"] --> U["User interaction"]
    U --> FB["Feedback + reward"]
    FB --> B
    FB --> LR
```

Modules under `app/src/main/java/com/nophubbing/presenceai/`: `analytics`, `ml`, `rl`, `genai`, `services`, `storage`, `integration`, `viewmodel` and `ui`.

## Tech stack

| Part | Choice |
|---|---|
| Language / UI | Kotlin, Jetpack Compose, Material 3 |
| Android | compileSdk 36, minSdk 26, Gradle 8.13, Android Gradle Plugin 8.11 |
| ML / RL | Online logistic regression, ε-greedy bandit (written in Kotlin, no ML library) |
| Generative AI | Google Gemini API |
| Build in Docker | `eclipse-temurin:17-jdk-jammy` + Android command-line tools, build only |

## Quickstart (Docker)

An Android app has no server to run, so Docker is a **build image**: it compiles the debug APK (about 21 MB) and the APK is copied out. The unit tests are a separate target.

```bash
git clone https://github.com/saranshnaik/presenceai.git && cd presenceai
docker build --target apk --output type=local,dest=build-out .
adb install build-out/presenceai-debug.apk
```

The first build downloads the Android SDK and Gradle dependencies and takes a long time (about 20 minutes on a slow connection). The same build runs in CI and uploads the APK as a workflow artifact. Unit tests: `docker build --target unit-tests .` (CI reports them without blocking the APK). Smoke test: `sh scripts/smoke-test.sh` (builds and checks the APK).

## Local development (without Docker)

Needs JDK 17 (the Docker image uses it) and the Android SDK (API 36).

```bash
./gradlew build            # build and test
./gradlew installDebug     # install on a connected device or emulator
./gradlew test             # unit tests
./gradlew connectedAndroidTest   # instrumented tests (device or emulator)
```

The app looks up a `GEMINI_API_KEY` field on `BuildConfig` by reflection (`DashboardViewModel.kt`). The Gradle files in this repository do not define that field yet, so Gemini features stay unavailable until you add it from your own, uncommitted local configuration (for example `local.properties`, which is git-ignored). Never commit the key. After installing, grant the usage-access and notification-access permissions. A `.gitattributes` keeps `gradlew` on LF line endings so it also runs from a Windows checkout inside Docker.

## Project structure

```text
app/src/main/java/com/nophubbing/presenceai/
  analytics/  signals, categories, feature extraction
  ml/         online logistic regression pipeline
  rl/         bandit, actions, reward, state
  genai/      Gemini integration
  services/   monitoring, notification listener, feedback
  storage/    CSV logging and reading
  ui/         Compose screens and components
app/src/test/ unit tests (bandit, GenAi module)
PRESENCE_AI_56k_FULL.csv   sample behavioural dataset (4.5 MB)
Dockerfile, scripts/smoke-test.sh, .github/workflows/docker.yml
```

## Results / metrics

N/A: the repository contains no evaluation numbers. The debug APK is about 21 MB. It includes a development dataset (`PRESENCE_AI_56k_FULL.csv`; `presenceai_dataset.csv` is empty) and unit tests for the bandit and the Gemini module.

## Limitations & roadmap

- Hackathon prototype: not a validated digital-wellbeing or medical tool. The ML and RL parts demonstrate the adaptive approach.
- **Git history contains Gemini/GCP-style API keys** (gitleaks found 4 in the March 2026 commits). The current code reads the key from `BuildConfig`, but revoke any key that was ever committed.
- Development leftovers are committed: `.idea/`, `.kotlin/errors/*.log` and two `hs_err_pid*.log` crash logs, plus `presenceai.zip` inside the source tree. They could be removed from the repository.
- The old README said API level 24, JDK 11 and Gradle 8.0; the build files actually need minSdk 26, JDK 17 and Gradle 8.13.
- **As committed, 3 of the 68 unit tests fail** (`BanditStoreSerdeTest`, a `RuntimeException`); I did not investigate the cause. CI reports them but does not block the APK build. Instrumented tests need a device or emulator and are not run in CI.
- **The app did not compile as committed**: a merge-conflict resolution left duplicate imports and a duplicated copy of the reader functions in `CSVReader.kt`. This PR removes them (two small commits).
- Roadmap: screenshots, evaluation of the learning loop on the dataset, a proper secrets setup for the Gemini key, cleanup of committed build leftovers.

## References

- HackCrux 2026, LNMIIT Jaipur (hackathon).
- Google Gemini API, Jetpack Compose, Android developer documentation.
- Team: Protoc01.

## License

No license granted; all rights reserved.
