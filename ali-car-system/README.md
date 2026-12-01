# ALI CAR 3.11.2 — Source Project

This folder is the Android application project. Open **this folder** in VS Code (not just the repository root) when working on the app.

## Project baseline

- Version: **3.11.2**
- Package: `com.ali.carsystem`
- Minimum Android: **5.0 / API 21**
- Target SDK: **22**
- Compile SDK: **35**
- Android Gradle Plugin: **8.6.1**
- Java toolchain: **JDK 17** for the Android Gradle build
- Device target: ASUS Z170CG / P01Y, Intel SoFIA 3GR, 32-bit x86

## Open in VS Code

1. Download the repository ZIP from GitHub and extract it.
2. In VS Code, choose **File → Open Folder**.
3. Select the extracted `ali-car-system` folder.
4. Install the Java and Android development extensions if they are not already installed.
5. Make sure Android SDK Platform 35 and the Android build tools are installed.

## Build and tests

The repository does not include a Gradle Wrapper, so use a locally installed Gradle version compatible with Android Gradle Plugin 8.6.1.

From this folder:

```bash
gradle --no-daemon clean testDebugUnitTest assembleDebug
```

The debug APK is written to:

```
app/build/outputs/apk/debug/app-debug.apk
```

## Important offline-map build note

The GitHub Actions workflow at `../.github/workflows/build-car-app-3-11-2.yml` prepares the Syria offline map, POI database, and BRouter routing data before assembling the APK. Those generated map assets are supplied by the workflow and are not all stored as ordinary source files in this folder. A plain local Gradle build without preparing the same offline-map assets can produce an APK without the complete bundled offline map.

For the reproducible API 21 x86 build, use the **ALI CAR 3.11.2** workflow in GitHub Actions. It runs the unit tests, packages the offline assets, validates the APK, and performs the Android 5.0 x86 emulator checks.

## Scope

This directory contains the single active ALI CAR Android source baseline: **version 3.11.2**. Historical release notes and obsolete build workflows are kept out of the active source tree.
