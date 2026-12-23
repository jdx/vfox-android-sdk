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

local commands = {}
local installs = true
os.execute = function(command)
    table.insert(commands, command)
    if installs then
        files["/sdk/platforms/android-36/package.xml"] = true
    end
end

installs = false
local ok, err = pcall(packages.install, "/sdk", "/sdk/sdkmanager", options)
assert(not ok and tostring(err):find("platforms;android-36", 1, true), "a skipped package should fail")

installs = true
packages.install("/sdk", "/sdk/sdkmanager", options)
assert(
    commands[#commands] == '"/sdk/sdkmanager" "--sdk_root=/sdk" "platforms;android-36"',
    "only missing packages should be passed to sdkmanager"
)

local count = #commands
packages.install("/sdk", "/sdk/sdkmanager", options)
assert(#commands == count, "sdkmanager should not run when nothing is missing")
