# mise android-sdk

The Android SDK command-line-tools plugin for [mise](https://mise.jdx.dev).

Installed `platform-tools`, `emulator`, and the highest installed semantic
`build-tools` version are added to `PATH`. To leave build-tools off `PATH`, use:

```toml
[tools]
android-sdk = { version = "13.0", build_tools = false }
```

## SDK packages

List the SDK packages a project needs, by their `sdkmanager --list` names:

```toml
[tools]
java = "17"

[tools.android-sdk]
version = "latest"
packages = [
  "platform-tools",
  "platforms;android-36",
  "build-tools;35.0.0",
  "ndk;28.2.13676358",
]
```

`mise install` installs the ones that are missing. It does not update or remove
installed packages, so projects that share a command-line tools version also
share their packages.

Installing packages means accepting
[Android's licenses](https://developer.android.com/studio/terms), so the plugin
does not do it until you say you accept them:

```sh
ANDROID_SDK_ACCEPT_LICENSES=1 mise install
```

Set the variable in your shell or CI if you want later installs to work too.

The `packages` option needs mise 2026.10.0 or newer.
