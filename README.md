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

`sdkmanager` asks you to accept Android's licenses, and needs your terminal to do
it:

```sh
mise install --raw
```

In CI, if you agree to the licenses, `yes | mise install --raw` answers the
prompts. Acceptance is stored in the SDK root, so a new command-line tools version
asks again.

The `packages` option needs mise 2026.10.0 or newer.
