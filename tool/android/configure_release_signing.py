#!/usr/bin/env python3
"""Configure a private, stable Android release key in a generated Flutter project."""
from __future__ import annotations

import base64
import json
import os
from pathlib import Path
import subprocess
import sys

ENV_NAMES = (
    "ORBIT_RELEASE_KEYSTORE_BASE64",
    "ORBIT_RELEASE_KEYSTORE_PASSWORD",
    "ORBIT_RELEASE_KEY_ALIAS",
    "ORBIT_RELEASE_KEY_PASSWORD",
)


def main() -> int:
    bundle_text = os.environ.get("ORBIT_RELEASE_BUNDLE", "")
    if bundle_text:
        try:
            bundle = json.loads(bundle_text)
            if not isinstance(bundle, dict):
                raise ValueError("The bundle must be a JSON object.")
            bundle_fields = (
                "keystore_base64",
                "keystore_password",
                "key_alias",
                "key_password",
            )
            values = {}
            for env_name, bundle_name in zip(ENV_NAMES, bundle_fields, strict=True):
                value = bundle.get(bundle_name, "")
                values[env_name] = value if isinstance(value, str) else ""
        except (json.JSONDecodeError, ValueError) as error:
            print(f"Invalid ORBIT_RELEASE_BUNDLE secret: {error}", file=sys.stderr)
            return 1
    else:
        # Keep compatibility with repositories still using the original four secrets.
        values = {name: os.environ.get(name, "") for name in ENV_NAMES}

    present = {name for name, value in values.items() if value}
    runner_temp = Path(os.environ.get("RUNNER_TEMP", "/tmp"))
    runner_temp.mkdir(parents=True, exist_ok=True)
    mode_file = runner_temp / "orbit-release-signing-mode"

    if not present:
        mode_file.write_text("debug-fallback\n", encoding="utf-8")
        print(
            "::warning::Stable ORBIT AI release signing is not configured. "
            "This build will use the temporary Android Debug certificate. "
            "Future APKs may not install as updates over this build."
        )
        return 0

    missing = [name for name in ENV_NAMES if not values[name]]
    if missing:
        print(
            "Missing required GitHub Actions secrets: " + ", ".join(missing),
            file=sys.stderr,
        )
        return 1

    for name in (
        "ORBIT_RELEASE_KEYSTORE_PASSWORD",
        "ORBIT_RELEASE_KEY_ALIAS",
        "ORBIT_RELEASE_KEY_PASSWORD",
    ):
        if "\n" in values[name] or "\r" in values[name]:
            print(f"Invalid newline in {name}.", file=sys.stderr)
            return 1

    try:
        encoded = "".join(values["ORBIT_RELEASE_KEYSTORE_BASE64"].split())
        keystore_bytes = base64.b64decode(encoded, validate=True)
    except Exception as error:  # noqa: BLE001 - show an explicit CI failure
        print(f"Invalid base64 in ORBIT_RELEASE_KEYSTORE_BASE64: {error}", file=sys.stderr)
        return 1

    if len(keystore_bytes) < 1024:
        print("The supplied release keystore is unexpectedly small.", file=sys.stderr)
        return 1

    gradle_file = Path("android/app/build.gradle.kts")
    if not gradle_file.is_file():
        print("Generated Android Gradle Kotlin file was not found.", file=sys.stderr)
        return 1

    gradle = gradle_file.read_text(encoding="utf-8")
    debug_assignment = 'signingConfig = signingConfigs.getByName("debug")'
    if gradle.count(debug_assignment) != 1:
        print("Could not safely locate Flutter's generated debug signing assignment.", file=sys.stderr)
        return 1

    if not gradle.startswith("plugins {"):
        print("Unexpected generated Gradle template: plugins block is not at the top.", file=sys.stderr)
        return 1
    plugin_end = gradle.find("\n}\n")
    if plugin_end < 0:
        print("Could not locate the end of the Gradle plugins block.", file=sys.stderr)
        return 1
    plugin_end += len("\n}\n")

    imports = "import java.io.FileInputStream\nimport java.util.Properties\n\n"
    gradle = imports + gradle
    plugin_end += len(imports)
    properties_loader = (
        "\nval keystoreProperties = Properties()\n"
        'val keystorePropertiesFile = rootProject.file("key.properties")\n'
        "if (keystorePropertiesFile.exists()) {\n"
        "    FileInputStream(keystorePropertiesFile).use { keystoreProperties.load(it) }\n"
        "}\n\n"
    )
    gradle = gradle[:plugin_end] + properties_loader + gradle[plugin_end:]

    build_types_marker = "    buildTypes {\n"
    if gradle.count(build_types_marker) != 1:
        print("Could not safely locate the Android buildTypes block.", file=sys.stderr)
        return 1

    signing_config = (
        "    signingConfigs {\n"
        '        create("orbitRelease") {\n'
        '            keyAlias = keystoreProperties.getProperty("keyAlias")\n'
        '            keyPassword = keystoreProperties.getProperty("keyPassword")\n'
        '            storeFile = file(keystoreProperties.getProperty("storeFile"))\n'
        '            storePassword = keystoreProperties.getProperty("storePassword")\n'
        "        }\n"
        "    }\n\n"
    )
    gradle = gradle.replace(build_types_marker, signing_config + build_types_marker, 1)
    gradle = gradle.replace(
        debug_assignment,
        'signingConfig = signingConfigs.getByName("orbitRelease")',
        1,
    )

    keystore_path = Path("android/app/orbit-ai-release-key.p12")
    keystore_path.write_bytes(keystore_bytes)
    keystore_path.chmod(0o600)

    properties_path = Path("android/key.properties")
    properties_path.write_text(
        "storePassword=" + values["ORBIT_RELEASE_KEYSTORE_PASSWORD"] + "\n"
        "keyPassword=" + values["ORBIT_RELEASE_KEY_PASSWORD"] + "\n"
        "keyAlias=" + values["ORBIT_RELEASE_KEY_ALIAS"] + "\n"
        "storeFile=orbit-ai-release-key.p12\n",
        encoding="utf-8",
    )
    properties_path.chmod(0o600)
    gradle_file.write_text(gradle, encoding="utf-8")

    checked = subprocess.run(
        [
            "keytool",
            "-list",
            "-keystore",
            str(keystore_path),
            "-storetype",
            "PKCS12",
            "-storepass",
            values["ORBIT_RELEASE_KEYSTORE_PASSWORD"],
            "-alias",
            values["ORBIT_RELEASE_KEY_ALIAS"],
        ],
        check=False,
        capture_output=True,
        text=True,
    )
    if checked.returncode != 0:
        print(
            "The provided PKCS12 keystore could not be opened with the supplied alias/password.",
            file=sys.stderr,
        )
        return 1

    mode_file.write_text("stable\n", encoding="utf-8")
    print("Stable ORBIT AI release signing has been configured. Secret values were not printed.")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
