local plugin_dir = assert(arg[1], "plugin directory argument is required")
package.path = plugin_dir .. "/lib/?.lua;" .. package.path

local files = { ["/sdk/platform-tools/package.xml"] = true }

package.preload.file = function()
    return {
        exists = function(path)
            return files[path] == true
        end,
        join_path = function(...)
            return table.concat({ ... }, "/")
        end,
    }
end

local packages = require("sdk_packages")

assert(#packages.requested({}) == 0, "no packages option means no packages")

local requested = packages.requested({ packages = "platform-tools, build-tools;35.0.0" })
assert(#requested == 2 and requested[2] == "build-tools;35.0.0", "a string should be split on commas")

for _, name in ipairs({ 'x"; rm -rf ~; "', "../x", "--update", "platforms;..;..", "$(id)" }) do
    assert(not pcall(packages.requested, { packages = { name } }), "should reject " .. name)
end

local options = { packages = { "platform-tools", "platforms;android-36" } }
local missing = packages.missing("/sdk", options)
assert(#missing == 1 and missing[1] == "platforms;android-36", "installed packages should be skipped")

-- Only the command-line tools may be recognised by source.properties.
files["/sdk/ndk/1/source.properties"] = true
files["/sdk/cmdline-tools/13.0/source.properties"] = true
missing = packages.missing("/sdk", { packages = { "ndk;1", "cmdline-tools;13.0" } })
assert(#missing == 1 and missing[1] == "ndk;1", "a partial package should be installed again")

local accepted
os.getenv = function(name)
    return name == "ANDROID_SDK_ACCEPT_LICENSES" and accepted or nil
end
io.open = function()
    return { write = function() end, close = function() end }
end
os.remove = function() end

local commands = {}
local installs = true
os.execute = function(command)
    table.insert(commands, command)
    local dir = command:match('"platforms;(android%-%d+)"')
    if installs and dir then
        files["/sdk/platforms/" .. dir .. "/package.xml"] = true
    end
end

local ok, err = pcall(packages.install, "/sdk", "/sdk/sdkmanager", options)
assert(not ok and tostring(err):find("ANDROID_SDK_ACCEPT_LICENSES", 1, true), "licenses need consent")
assert(#commands == 0, "sdkmanager should not run without consent")

accepted = "1"
installs = false
ok, err = pcall(packages.install, "/sdk", "/sdk/sdkmanager", options)
assert(not ok and tostring(err):find("platforms;android-36", 1, true), "a skipped package should fail")

-- The hooks, against an SDK that PostInstall has already arranged.
installs = true
RUNTIME = { osType = "linux" }
PLUGIN = {}
assert(loadfile(plugin_dir .. "/hooks/mise_install_satisfied.lua"))()
assert(loadfile(plugin_dir .. "/hooks/post_install.lua"))()
files["/sdk/cmdline-tools/13.0/bin/sdkmanager"] = true

local function satisfied(opts)
    return PLUGIN:MiseInstallSatisfied({ path = "/sdk", version = "13.0", options = opts }).satisfied
end
assert(not satisfied(options), "a missing package should be reported")
assert(not satisfied({ packages = { "../x" } }), "an invalid name should not pass as installed")

commands = {}
PLUGIN:PostInstall({
    rootPath = "/sdk",
    runtimeVersion = "13.0",
    sdkInfo = { sdk = { path = "/sdk", version = "13.0" } },
    options = options,
})
assert(satisfied(options), "the added package should be installed")
for _, command in ipairs(commands) do
    assert(not command:match("^mv ") and not command:match("^rm "), "the SDK should not be moved again")
end
assert(
    commands[#commands]
        == '"/sdk/cmdline-tools/13.0/bin/sdkmanager" "--sdk_root=/sdk" "platforms;android-36" < "/sdk/.mise-license-answers"',
    "only the missing package should be passed to sdkmanager"
)

local count = #commands
packages.install("/sdk", "/sdk/sdkmanager", options)
assert(#commands == count, "sdkmanager should not run when nothing is missing")
