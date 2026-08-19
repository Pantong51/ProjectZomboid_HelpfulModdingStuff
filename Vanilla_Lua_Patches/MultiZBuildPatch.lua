--b42
print("[MultiZBuildPatch] patch file loaded")

MultiZBuildPatch = MultiZBuildPatch or {}
MultiZBuildPatch.Entities = MultiZBuildPatch.Entities or {}

-- Register an entity script that needs its Z-level squares created before build.
function MultiZBuildPatch.Register(scriptName)
    if not scriptName then
        return
    end

    MultiZBuildPatch.Entities[scriptName] = true

    print("[MultiZBuildPatch] registered entity: " .. tostring(scriptName))
end

function MultiZBuildPatch.Unregister(scriptName)
    if not scriptName then
        return
    end

    MultiZBuildPatch.Entities[scriptName] = nil
end

function MultiZBuildPatch.IsRegistered(scriptName)
    return scriptName and MultiZBuildPatch.Entities[scriptName] == true
end


local function installMultiZBuildPatch()
    if not ISBuildIsoEntity then
        print("[MultiZBuildPatch] ISBuildIsoEntity not ready")
        return
    end

    if ISBuildIsoEntity._MultiZBuildPatched then
        return
    end

    local vanillaCreate = ISBuildIsoEntity.create

    if not vanillaCreate then
        print("[MultiZBuildPatch] ISBuildIsoEntity.create not ready")
        return
    end

    function ISBuildIsoEntity:create( x, y, z, north, sprite)
        local scriptName = nil

        if self.objectInfo
            and self.objectInfo:getScript()
        then
            scriptName = self.objectInfo:getScript():getName()
        end

        if MultiZBuildPatch.IsRegistered(scriptName) then
            print("[MultiZBuildPatch] Preparing multi-Z squares for " .. tostring(scriptName))

            self:ensureSquaresExist(x, y, z)

            print("[MultiZBuildPatch] Multi-Z squares prepared for " .. tostring(scriptName))
        end

        return vanillaCreate(self, x, y, z, north, sprite)
    end

    ISBuildIsoEntity._MultiZBuildPatched = true

    print("[MultiZBuildPatch] patch installed")
end

MultiZBuildPatch.Install = installMultiZBuildPatch

Events.OnGameStart.Add(installMultiZBuildPatch)

if Events.OnServerStarted then
    Events.OnServerStarted.Add(installMultiZBuildPatch) 
end
