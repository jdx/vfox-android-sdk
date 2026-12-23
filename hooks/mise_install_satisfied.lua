--- Report an install that lacks a package from the `packages` option, so mise
--- runs PostInstall on it again.
--- @param ctx {path: string, version: string, options: table}
function PLUGIN:MiseInstallSatisfied(ctx)
    local missing = require("sdk_packages").missing(ctx.path, ctx.options)
    if #missing > 0 then
        return { satisfied = false, reason = "missing SDK packages: " .. table.concat(missing, ", ") }
    end
    return { satisfied = true }
end
