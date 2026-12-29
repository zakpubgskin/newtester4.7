local g_vipserver_URLKey = {90, 97, 107, 80, 117, 98, 103, 83, 107, 105, 110, 35, 50, 48, 50, 54, 64, 85, 82, 76}
local function g_vipserver_DecodeURL(data, key)
    key = key or g_vipserver_URLKey
    local out = {}
    local keyLen = #key
    for i = 1, #data do
        local value = data[i] % 256
        local k = key[((i - 1) % keyLen) + 1]
        local result, bit = 0, 1
        for _ = 1, 8 do
            local a, b = value % 2, k % 2
            if a ~= b then result = result + bit end
            value = (value - a) / 2
            k = (k - b) / 2
            bit = bit * 2
        end
        out[i] = string.char(result)
    end
    return table.concat(out)
end
local function startBaselineHacks()
    local GameplayData=require("GameLua.GameCore.Data.GameplayData")
    local EPawnState=import("EPawnState")
    local UKismetSystemLibrary=import("KismetSystemLibrary")
    _G.MWConfig = _G.MWConfig or {
        EspPlayer      = false,
        EspPlayerBox   = false,
        EspPlayerName  = false,
        EspPlayerHP    = false,
        EspPlayerSkeleton = false,
        EspVehicle     = false,
        EspVeh_Car     = false,
        EspVeh_Moto    = false,
        EspVeh_Offroad = false,
        EspVeh_Boat    = false,
        EspVeh_Heavy   = false,
        WallHackV2     = false,
        AimTouchEnable = false,
        IpadView       = false,
        UnlockFPS      = false,
        SpeedRunV2     = false,
        FastCar        = false,
        VehicleInstantStop = false,
    }
    _G.g_vipserver=_G.g_vipserver or "VIP Server"
    local g_vipserver_credit=_G.g_vipserver
    local g_vipserver_StartSettingsMaintenance
    do
        local function _BYPASS_InstallUltimateWallhackBypass()
            if _G.__ULTIMATE_WH_BYPASS_LOADED then return end
            local nop = function() end
            local function isBypassActive()
                return _G._WHA_BYPASS_ACTIVE == true
            end
            pcall(function()
                local FPSP = import("PrimitiveSceneProxy")
                if FPSP then
                    local origGetViewRelevance = FPSP.GetViewRelevance
                    FPSP.GetViewRelevance = function(self, View)
                        local VR = origGetViewRelevance(self, View)
                        if isBypassActive() and VR then
                            VR.bRenderCustomDepth = false
                            VR.bUsesSceneDepth = false
                        end
                        return VR
                    end
                    local origDepthPriority = FPSP.GetDepthPriorityGroup
                    FPSP.GetDepthPriorityGroup = function(self)
                        if not isBypassActive() then return origDepthPriority(self) end
                        return 0
                    end
                end
            end)
            pcall(function()
                local FRHI = import("RHICommandList")
                if FRHI and FRHI.SetDepthState then
                    local origSetDepth = FRHI.SetDepthState
                    FRHI.SetDepthState = function(self, State)
                        if isBypassActive() and type(State) == "table" and State.DepthEnable ~= nil then
                            State.DepthEnable = true
                        end
                        return origSetDepth(self, State)
                    end
                end
            end)
            pcall(function()
                local UMat = import("Material")
                local UMatInst = import("MaterialInstance")
                local UMatDyn = import("MaterialInstanceDynamic")
                if UMat then
                    UMat.__origDDT = UMat.GetDisableDepthTest
                    UMat.GetDisableDepthTest = function(self)
                        if not isBypassActive() then return UMat.__origDDT(self) end
                        return false
                    end
                    UMat.__origBM = UMat.GetBlendMode
                    UMat.GetBlendMode = function(self)
                        if not isBypassActive() then return UMat.__origBM(self) end
                        return 0
                    end
                    UMat.__origHash = UMat.GetMaterialHash
                    UMat.GetMaterialHash = function(self)
                        if not isBypassActive() then return UMat.__origHash(self) end
                        return "FAKE_HASH"
                    end
                    UMat.__origVM = UMat.VerifyMaterial
                    UMat.VerifyMaterial = function(self)
                        if not isBypassActive() then return UMat.__origVM(self) end
                        return true
                    end
                end
                if UMatInst then
                    UMatInst.__origDDT = UMatInst.GetDisableDepthTest
                    UMatInst.GetDisableDepthTest = function(self)
                        if not isBypassActive() then return UMatInst.__origDDT(self) end
                        return false
                    end
                    UMatInst.__origBM = UMatInst.GetBlendMode
                    UMatInst.GetBlendMode = function(self)
                        if not isBypassActive() then return UMatInst.__origBM(self) end
                        return 0
                    end
                    UMatInst.__origBM2 = UMatInst.GetBaseMaterial
                    UMatInst.GetBaseMaterial = function(self)
                        if not isBypassActive() then return UMatInst.__origBM2(self) end
                        return nil
                    end
                end
                if UMatDyn then
                    local oldGetVec = UMatDyn.K2_GetVectorParameterValue
                    UMatDyn.K2_GetVectorParameterValue = function(self, name)
                        if not isBypassActive() then return oldGetVec(self, name) end
                        local n = tostring(name or "")
                        if n:find("Color") or n:find("Emissive") or n:find("Tint") then
                            return {R=255,G=255,B=255,A=255}
                        end
                        return oldGetVec(self, name)
                    end
                    local oldGetScal = UMatDyn.K2_GetScalarParameterValue
                    UMatDyn.K2_GetScalarParameterValue = function(self, name)
                        if not isBypassActive() then return oldGetScal(self, name) end
                        if tostring(name):find("Emissive") then return 0.0 end
                        return oldGetScal(self, name)
                    end
                end
            end)
            pcall(function()
                local SubMgr = require("GameLua.GameCore.Module.Subsystem.SubsystemMgr")
                if SubMgr then
                    local kc = SubMgr:Get("ClientKernelCheckSubsystem")
                    if kc and not kc.__akhooked then
                        local origIKC = kc.IsKernelClean
                        kc.IsKernelClean = function(self)
                            if not isBypassActive() then return origIKC(self) end
                            return true, { code = 0, message = "clean" }
                        end
                        local origGKV = kc.GetKernelVersion
                        kc.GetKernelVersion = function(self)
                            if not isBypassActive() then return origGKV(self) end
                            return "5.4.0-generic"
                        end
                        kc.__akhooked = true
                    end
                    local mg = SubMgr:Get("ClientMemoryGuardSubsystem")
                    if mg and not mg.__akhooked then
                        local origIMC = mg.IsMemoryClean
                        mg.IsMemoryClean = function(self)
                            if not isBypassActive() then return origIMC(self) end
                            return true, {code=0}
                        end
                        local origSR = mg.ScanResult
                        mg.ScanResult = function(self)
                            if not isBypassActive() then return origSR(self) end
                            return "clean"
                        end
                        mg.__akhooked = true
                    end
                end
            end)
            pcall(function()
                local InGameMarkTools = require("GameLua.Mod.BaseMod.Common.InGameMarkTools")
                local MarkMgr = InGameMarkTools and InGameMarkTools.ScreenMarkManager
                if MarkMgr then
                    local ourMarkGroups = {1006, 9999}
                    if MarkMgr.GetAllActiveMarks then
                        local orig = MarkMgr.GetAllActiveMarks
                        MarkMgr.GetAllActiveMarks = function(self, ...)
                            local marks = orig(self, ...)
                            if not isBypassActive() or not marks or type(marks) ~= "table" then return marks end
                            local filtered = {}
                            for _, m in ipairs(marks) do
                                if m.MarkGroupID and not table.contains(ourMarkGroups, m.MarkGroupID) then
                                    table.insert(filtered, m)
                                end
                            end
                            return filtered
                        end
                    end
                    if MarkMgr.GetMarkCount then
                        local orig = MarkMgr.GetMarkCount
                        MarkMgr.GetMarkCount = function(self, ...)
                            local count = orig(self, ...)
                            if isBypassActive() then count = math.max(0, count - 2) end
                            return count
                        end
                    end
                    if MarkMgr.GetMarksByGroup then
                        local orig = MarkMgr.GetMarksByGroup
                        MarkMgr.GetMarksByGroup = function(self, groupId)
                            if isBypassActive() and (groupId == 1006 or groupId == 9999) then return {} end
                            return orig(self, groupId)
                        end
                    end
                    if MarkMgr.OnAddMark then MarkMgr.OnAddMark = nop end
                    if MarkMgr.OnRemoveMark then MarkMgr.OnRemoveMark = nop end
                end
            end)
            pcall(function()
                if _G.Replay_IsEnemyFrameUIExisted then
                    local orig = _G.Replay_IsEnemyFrameUIExisted
                    _G.Replay_IsEnemyFrameUIExisted = function(...)
                        if isBypassActive() then return false end
                        return orig(...)
                    end
                end
                if _G.Replay_CreateEnemyFrameUI then
                    local orig = _G.Replay_CreateEnemyFrameUI
                    _G.Replay_CreateEnemyFrameUI = function(...)
                        if isBypassActive() then
                            local backup = _G.ReportEnemyFrameUI or nop
                            _G.ReportEnemyFrameUI = nop
                            local res = orig(...)
                            _G.ReportEnemyFrameUI = backup
                            return res
                        end
                        return orig(...)
                    end
                end
            end)
            pcall(function()
                local espReports = {
                    "ReportESPBox","ReportESPHealth","ReportMiniMapESP","ReportEnemyFrameUI",
                    "ReportMarkCreated","ReportMarkDestroyed","MarkSuspiciousESP",
                    "OnScreenMarkAdd","OnScreenMarkRemove","ReportDistanceMarker",
                    "ReportWallhackESP","SendESPData","UploadESPInfo"
                }
                for _, fn in ipairs(espReports) do
                    if _G[fn] then _G[fn] = nop end
                    for _, mod in pairs(package.loaded) do
                        if type(mod) == "table" and mod[fn] and type(mod[fn]) == "function" then
                            mod[fn] = nop
                        end
                    end
                end
            end)
            _G.__ULTIMATE_WH_BYPASS_LOADED = true
            print("[ok] Ultimate Wallhack + ESP Detection Bypass Installed")
        end
        local function _BYPASS_SetupWHABypassTable()
            local bypass = {}
            local function nop() end
            local function returnTrue() return true end
            local function returnFalse() return false end
            local function safe_require(mod)
                local ok, res = pcall(require, mod)
                return ok and res or nil
            end
            local function tryImport(name)
                local ok, lib = pcall(import, name)
                return ok and lib or nil
            end
            local function blockScreenshots()
                pcall(function()
                    local SS = tryImport("ScreenshotMaker") or tryImport("ScreenshotMTDer")
                    if SS then
                        SS.MakePicture = function() return "" end
                        SS.ReMakePicture = function() return "" end
                        SS.HasCaptured = returnTrue
                    end
                end)
            end
            local function blockGameplayCallbacks()
                if not _G.GameplayCallbacks then _G.GameplayCallbacks = {} end
                local GC = _G.GameplayCallbacks
                if GC._WHABlocked then return end
                local reportFuncs = {
                    "ReportAttackFlow","ReportSecAttackFlow","ReportHurtFlow","ReportFireArms",
                    "ReportVerifyInfoFlow","ReportMrpcsFlow","ReportPlayerBehavior","ReportTeammatHurt",
                    "ReportPlayerMoveRoute","ReportPlayerPosition","ReportAimFlow","ReportHitFlow",
                    "ReportWallHack","ReportAimbot","ReportSpeedHack","ReportMagicBullet",
                    "ReportAbnormalMaterial","ReportDepthTestChange","ReportMemoryException",
                    "ReportMaterialScan","ReportShaderOverride","ReportCircleFlow",
                    "OnPlayerRPCValidateFailed","OnPlayerActorChannelError",
                    "OnPlayerSpectateException","OnShutdownAfterError"
                }
                for _, fn in ipairs(reportFuncs) do GC[fn] = nop end
                local oldStateChanged = GC.OnDSPlayerStateChanged
                GC.OnDSPlayerStateChanged = function(UID, state, ...)
                    if state and type(state) == "string" then
                        local s = state:lower()
                        if s:find("cheat") or s:find("ban") or s:find("integrity") then return end
                    end
                    if oldStateChanged then return oldStateChanged(UID, state, ...) end
                end
                GC._WHABlocked = true
            end
            local function spoofTssSdk()
                pcall(function()
                    local t = _G.TssSdk
                    if t then
                        t.GetFileMD5 = function() return "" end
                        t.VerifyFileSignature = returnTrue
                        t.CheckIntegrity = returnTrue
                        t.ScanMemory = function() return true, {} end
                        t.IsEmulator = returnFalse
                        t.OnRecvData = nop
                    end
                end)
            end
            local function disableDetectionSubsystems()
                local sm = safe_require("GameLua.GameCore.Module.Subsystem.SubsystemMgr")
                if not sm then return end
                local targetSubs = {
                    "ClientWallhackDetectionSubsystem", "ClientESPDetectionSubsystem",
                    "ClientAimTrackingSubsystem", "ShootVerifySubSystemClient",
                    "ClientRenderCheckSubsystem", "ClientMemoryGuardSubsystem",
                    "ClientKernelCheckSubsystem", "ClientHawkEyePatrolSubsystem",
                    "ClientAntiCheatSubsystem", "IntegrityCheckSubsystem",
                    "FileCheckSubsystem", "AvatarExceptionSubsystem"
                }
                for _, sn in ipairs(targetSubs) do
                    local sub = sm:Get(sn)
                    if sub and type(sub) == "table" then
                        for k, v in pairs(sub) do
                            if type(v) == "function" then
                                if k:find("Report") or k:find("Send") or k:find("Verify") or
                                k:find("Check") or k:find("Detect") or k:find("Scan") then
                                    sub[k] = nop
                                end
                            end
                        end
                        if sn == "ClientWallhackDetectionSubsystem" then
                            sub.IsVisionNormal = returnTrue
                            sub.GetVisibilityRate = function() return math.random(60, 85) end
                        elseif sn == "ClientESPDetectionSubsystem" then
                            sub.HasESP = returnFalse
                            sub.CheckOverlay = function() return "clean" end
                        elseif sn == "ClientAimTrackingSubsystem" then
                            sub.GetAimData = function()
                                return { accuracy = math.random(45,65), headshotRate = math.random(15,35) }
                            end
                            sub.IsAimNormal = returnTrue
                        elseif sn == "ClientMemoryGuardSubsystem" then
                            sub.IsMemoryClean = function() return true, {code=0} end
                            sub.ScanResult = function() return "clean" end
                        elseif sn == "ShootVerifySubSystemClient" then
                            sub.OnShootVerifyFailed = nop
                            sub.VerifyShot = returnTrue
                        end
                    end
                end
            end
            local function disableHiggsBoson()
                pcall(function()
                    local hbc = safe_require("GameLua.Mod.BaseMod.Common.Security.HiggsBosonComponent")
                    if hbc then
                        hbc.bMHActive = false
                        hbc.bCallPreReplication = false
                        if hbc.ControlMHActive then hbc.ControlMHActive = nop end
                        if hbc.StartAvatarCheck then hbc.StartAvatarCheck = nop end
                        if hbc.BlackList then
                            for k in pairs(hbc.BlackList) do hbc.BlackList[k] = nil end
                        end
                    end
                    if _G.AvatarCheckCallback then
                        _G.AvatarCheckCallback.StartAvatarCheck = nop
                        _G.AvatarCheckCallback.OnReportItemID = nop
                    end
                    _G.BlackList = {}
                end)
            end
            function bypass.Init()
                blockScreenshots()
                blockGameplayCallbacks()
                spoofTssSdk()
                disableDetectionSubsystems()
                disableHiggsBoson()
            end
            _G.WHABypass = bypass
        end
        local function _BYPASS_Execute()
            if _G._BYPASS_DONE then return end
            local ok, err = pcall(function()
                _G._WHA_BYPASS_ACTIVE = true
                _BYPASS_InstallUltimateWallhackBypass()
                _BYPASS_SetupWHABypassTable()
                if _G.WHABypass and _G.WHABypass.Init then
                    _G.WHABypass.Init()
                end
                _G._BYPASS_DONE = true
                print("[ORDER] All bypasses executed")
            end)
            if not ok then
                print("[ORDER] Bypass failed, will retry:", tostring(err))
                _G._BYPASS_DONE = false
            end
        end
        _G._BYPASS_Execute = _BYPASS_Execute
    end
    if Client and _G._BYPASS_Execute then pcall(_G._BYPASS_Execute) end
    _G.MWConfig = _G.MWConfig or {}
    _G.MWConfig.IpadView = _G.MWConfig.IpadView or false
    _G.LexusState = _G.LexusState or {}
    _G.LexusState.CustomTextData = _G.LexusState.CustomTextData or {}
    _G.LexusState.CustomTextData.IpadViewFOV = _G.LexusState.CustomTextData.IpadViewFOV or 120
    local function g_vipserver_GetLocalPlayer()
        local ok, GDP = pcall(require, "GameLua.GameCore.Data.GameplayData")
        if not ok or not GDP then return nil end
        local player = GDP.GetPlayerCharacter()
        if player and slua.isValid(player) then return player end
        return nil
    end
    local function g_vipserver_ApplyiPadView()
        local player = g_vipserver_GetLocalPlayer()
        if not player then return end
        local cam = player.ThirdPersonCameraComponent
        if not cam or not slua.isValid(cam) then return end
        if player.bIsWeaponAiming then return end
        if _G.MWConfig.IpadView and _G.LunarLoginRuntime and _G.LunarLoginRuntime.Authorized then
            local targetFOV = _G.LexusState.CustomTextData.IpadViewFOV or 120
            if cam.FieldOfView ~= targetFOV then
                cam.FieldOfView = targetFOV
            end
        else
            if cam.FieldOfView ~= 90 then
                cam.FieldOfView = 90
            end
        end
    end
    local g_vipserver_ESPOptionDefaults = {
        Name=false, Line=false, Box=false, Health=false, Distance=false, Skeleton=false, Counter=false
    }
    _G.g_vipserver_ESPOptions = _G.g_vipserver_ESPOptions or {}
    for k,v in pairs(g_vipserver_ESPOptionDefaults) do
        if _G.g_vipserver_ESPOptions[k] == nil then _G.g_vipserver_ESPOptions[k] = v end
    end
    local g_vipserver_ESPSettingsFile = "VIP_SERVER_UMG_ESP_settings.lua"
    local function g_vipserver_ESPNormalizeSettingsPath(path)
        if type(path) ~= "string" then return nil end
        return (path:gsub("^//storage/", "/storage/"))
    end
    local function g_vipserver_ESPSettingsPaths()
        local paths, seen = {}, {}
        local function add(path)
            path = g_vipserver_ESPNormalizeSettingsPath(path)
            if path and path ~= "" and not seen[path] then
                seen[path] = true
                paths[#paths + 1] = path
            end
        end
        local root = "/storage/emulated/0/"
        local suffix = "files/UE4Game/ShadowTrackerExtra/ShadowTrackerExtra/Saved/SaveGames/"..g_vipserver_ESPSettingsFile
        for _, pkg in ipairs({"com.pubg.imobile","com.ponos.bgmi","com.tencent.ig","com.tencent.iglite","com.vng.pubgmobile","com.pubg.krmobile","com.rekoo.pubgm"}) do
            add(root.."Android/data/"..pkg.."/"..suffix)
        end
        add("Documents/ShadowTrackerExtra/Saved/SaveGames/"..g_vipserver_ESPSettingsFile)
        add("ShadowTrackerExtra/Saved/SaveGames/"..g_vipserver_ESPSettingsFile)
        add(g_vipserver_ESPSettingsFile)
        local home=nil
        pcall(function() if os and os.getenv then home=os.getenv("HOME") end end)
        if type(home)=="string" and home~="" then
            add(home.."/Documents/ShadowTrackerExtra/Saved/SaveGames/"..g_vipserver_ESPSettingsFile)
        end
        add(root.."Download/"..g_vipserver_ESPSettingsFile)
        add(root.."Documents/"..g_vipserver_ESPSettingsFile)
        add(root..g_vipserver_ESPSettingsFile)
        return paths
    end
    local function g_vipserver_ESPPayloadValid(text)
        return type(text) == "string" and text:match("^%s*return%s*{") ~= nil and text:match("}%s*$") ~= nil
    end
    local function g_vipserver_ESPReadText(path)
        if type(path) ~= "string" or not (io and type(io.open) == "function") then return nil end
        local ok, file = pcall(io.open, path, "r")
        if not ok or not file then return nil end
        local rok, text = pcall(function() return file:read("*a") end)
        pcall(function() file:close() end)
        if rok and type(text) == "string" and text ~= "" then return text end
        return nil
    end
    local function g_vipserver_ESPReadSettingsPayload(base, strict)
        if type(base) ~= "string" then return nil end
        for _, candidate in ipairs({base, base..".bak"}) do
            local text = g_vipserver_ESPReadText(candidate)
            if text and (not strict or g_vipserver_ESPPayloadValid(text)) then
                return text, base
            end
        end
    end
    local function g_vipserver_ESPWriteFileRaw(target,payload)
        local opened,file=pcall(io.open,target,"w")
        if not opened or not file then return false,"Open failed: "..target end
        local closed=false
        local ok,err=pcall(function()
            local result,reason=file:write(payload)
            if result==nil and reason then error(reason or "Settings write failed") end
            if file.flush then
                local flushed,why=file:flush()
                if flushed==nil and why then error(why or "Settings flush failed") end
            end
            local result2,reason2=file:close();closed=true
            if result2==nil and reason2 then error(reason2 or "Settings close failed") end
        end)
        if not closed then pcall(function() file:close() end) end
        if not ok then return false,"Settings write failed: "..tostring(err) end
        return true
    end
    local function g_vipserver_ESPWriteSettings(path,payload)
        local atomic=os and type(os.rename)=="function"
        if atomic then
            local tmp=path..".tmp"
            local wrote,werr=g_vipserver_ESPWriteFileRaw(tmp,payload)
            if wrote then
                local called,result,reason=pcall(os.rename,tmp,path)
                local renamed=called and result~=nil and result~=false
                if renamed then return true,nil,true end
                werr=reason or result or "Settings rename failed"
            end
            if os.remove then pcall(os.remove,tmp) end
            local direct,directErr=g_vipserver_ESPWriteFileRaw(path,payload)
            if direct then return true,nil,false end
            return false,tostring(directErr or werr),false
        end
        local ok,err=g_vipserver_ESPWriteFileRaw(path,payload)
        return ok,err,false
    end
    local g_vipserver_ESPLoadedSettingsPath=nil
    local function g_vipserver_ESPLoadSettings()
        if not io or type(io.open) ~= "function" then return false end
        local paths = g_vipserver_ESPSettingsPaths()
        local content=nil
        for _,path in ipairs(paths) do
            local text,base=g_vipserver_ESPReadSettingsPayload(path,false)
            if text then content=text;g_vipserver_ESPLoadedSettingsPath=base;break end
        end
        if not content then return false end
        for k in pairs(g_vipserver_ESPOptionDefaults) do
            local v=content:match(k.."%s*=%s*(true)") or content:match(k.."%s*=%s*(false)")
            if v then _G.g_vipserver_ESPOptions[k]=(v=="true") end
        end
        return true
    end
    g_vipserver_ESPLoadSettings()
    do
        local licenseScope
        local VIPLicenseConfig = {
            url = g_vipserver_DecodeURL({50, 21, 31, 32, 6, 88, 72, 124, 17, 8, 5, 83, 71, 82, 85, 24, 51, 62, 59, 34, 117, 2, 4, 62, 27, 7, 4, 39}), game = 'BGMI',
            timeout = 18, retryCount = 3, retryDelay = 0.6, clockSkew = 120, expiryPath = nil,
            expiryTimezoneOffset = 5 * 3600, tamperTolerance = 5,
            secret = g_vipserver_DecodeURL({0, 32, 32, 0, 32, 32, 32, 0, 32, 32, 32}),
        }
        local VIPLicenseCore = (function()
            local Primitives = (function()
                local floor, abs, max = math.floor, math.abs, math.max
                local byte, char, format = string.byte, string.char, string.format
                local U32 = 4294967296
                local AND, XOR = {}, {}
                for a = 0, 15 do for b = 0, 15 do
                        local av, bv, both, different, place = a, b, 0, 0, 1
                        for _ = 1, 4 do
                            local x, y = av % 2, bv % 2
                            if x == 1 and y == 1 then both = both + place end
                            if x ~= y then different = different + place end
                            av, bv, place = floor(av / 2), floor(bv / 2), place * 2
                        end
                        AND[a * 16 + b], XOR[a * 16 + b] = both, different
                end end
                local function bitop(a, b, lookup)
                    local value, place = 0, 1
                    for _ = 1, 8 do
                        value = value + lookup[(a % 16) * 16 + b % 16] * place
                        a, b, place = floor(a / 16), floor(b / 16), place * 16
                    end
                    return value
                end
                local function band(a, b) return bitop(a, b, AND) end
                local function bxor(a, b) return bitop(a, b, XOR) end
                local function rol(value, amount)
                    local divisor = 2 ^ (32 - amount)
                    return (value % divisor) * 2 ^ amount + floor(value / divisor)
                end
                local function little32(value)
                    return char(value % 256, floor(value / 256) % 256,
                    floor(value / 65536) % 256, floor(value / 16777216) % 256)
                end
                local K = {
                    0xd76aa478,0xe8c7b756,0x242070db,0xc1bdceee,0xf57c0faf,0x4787c62a,0xa8304613,0xfd469501,
                    0x698098d8,0x8b44f7af,0xffff5bb1,0x895cd7be,0x6b901122,0xfd987193,0xa679438e,0x49b40821,
                    0xf61e2562,0xc040b340,0x265e5a51,0xe9b6c7aa,0xd62f105d,0x02441453,0xd8a1e681,0xe7d3fbc8,
                    0x21e1cde6,0xc33707d6,0xf4d50d87,0x455a14ed,0xa9e3e905,0xfcefa3f8,0x676f02d9,0x8d2a4c8a,
                    0xfffa3942,0x8771f681,0x6d9d6122,0xfde5380c,0xa4beea44,0x4bdecfa9,0xf6bb4b60,0xbebfbc70,
                    0x289b7ec6,0xeaa127fa,0xd4ef3085,0x04881d05,0xd9d4d039,0xe6db99e5,0x1fa27cf8,0xc4ac5665,
                    0xf4292244,0x432aff97,0xab9423a7,0xfc93a039,0x655b59c3,0x8f0ccc92,0xffeff47d,0x85845dd1,
                    0x6fa87e4f,0xfe2ce6e0,0xa3014314,0x4e0811a1,0xf7537e82,0xbd3af235,0x2ad7d2bb,0xeb86d391
                }
                local SHIFT = {7,12,17,22,5,9,14,20,4,11,16,23,6,10,15,21}
                local function md5_raw(input)
                    assert(type(input) == "string", "MD5 input must be a string")
                    local size = #input
                    local message = input .. char(128) .. string.rep(char(0), (55 - size) % 64)
                    .. little32((size * 8) % U32) .. little32(floor(size / 536870912))
                    local h0, h1, h2, h3 = 0x67452301, 0xefcdab89, 0x98badcfe, 0x10325476
                    local words = {}
                    for offset = 1, #message, 64 do
                        for j = 0, 15 do
                            local a, b, c, d = byte(message, offset + j * 4, offset + j * 4 + 3)
                            words[j] = a + b * 256 + c * 65536 + d * 16777216
                        end
                        local a, b, c, d = h0, h1, h2, h3
                        for i = 0, 63 do
                            local f, g, shiftBase
                            if i < 16 then
                                f, g, shiftBase = band(b, c) + band(U32 - 1 - b, d), i, 0
                            elseif i < 32 then
                                f, g, shiftBase = band(d, b) + band(U32 - 1 - d, c), (5 * i + 1) % 16, 4
                            elseif i < 48 then
                                f, g, shiftBase = bxor(bxor(b, c), d), (3 * i + 5) % 16, 8
                            else
                                local bOrNotD = U32 - 1 - band(U32 - 1 - b, d)
                                f, g, shiftBase = bxor(c, bOrNotD), (7 * i) % 16, 12
                            end
                            local nextB = (b + rol((a + f + K[i + 1] + words[g]) % U32,
                            SHIFT[shiftBase + i % 4 + 1])) % U32
                            a, b, c, d = d, nextB, b, c
                        end
                        h0, h1, h2, h3 = (h0 + a) % U32, (h1 + b) % U32, (h2 + c) % U32, (h3 + d) % U32
                    end
                    return little32(h0) .. little32(h1) .. little32(h2) .. little32(h3)
                end
                local function hex(input)
                    return (input:gsub(".", function(c) return format("%02x", byte(c)) end))
                end
                local function md5(input) return hex(md5_raw(input)) end
                local function form_encode(input)
                    assert(type(input) == "string", "Form value must be a string")
                    return (input:gsub("[^A-Za-z0-9%-%._~ ]", function(c)
                        return format("%%%02X", byte(c)) end):gsub(" ", "+"))
                end
                local function constant_time_equal(a, b)
                    if type(a) ~= "string" or type(b) ~= "string" then return false end
                    local difference = abs(#a - #b)
                    for i = 1, max(#a, #b) do
                        difference = difference + abs((byte(a, i) or 0) - (byte(b, i) or 0))
                    end
                    return difference == 0
                end
                local function name_uuid(input)
                    local digest = md5_raw(input)
                    local h = hex(digest:sub(1,6) .. char(byte(digest,7) % 16 + 48)
                    .. digest:sub(8,8) .. char(byte(digest,9) % 64 + 128) .. digest:sub(10))
                    return h:sub(1,8) .. "-" .. h:sub(9,12) .. "-" .. h:sub(13,16)
                    .. "-" .. h:sub(17,20) .. "-" .. h:sub(21,32)
                end
                return {md5 = md5, md5_raw = md5_raw, form_encode = form_encode,
                    constant_time_equal = constant_time_equal, name_uuid = name_uuid}
            end)()
            local SESSION_KEY='__LunarLicenseSessionV7'
            local function loadSession()
                local t=rawget(_G,SESSION_KEY)
                if type(t)=='table' and t.authorized==true and t.scope==licenseScope then return t end
            end
            local function saveSession(expiresAt, devicesUsed, devicesMax, keyHash)
                _G[SESSION_KEY]={authorized=true,expiresAt=expiresAt,devicesUsed=devicesUsed,
                    devicesMax=devicesMax,keyHash=keyHash,scope=licenseScope}
            end
            local function clearSession() _G[SESSION_KEY]=nil end
            local CreateLocalExpiry = function(cfg)
                local E = {}
                local expiredText = 'Mod expired. Contact for renewal.'
                local tamperText  = "Don't be over smart"
                local blockedMessage, blockedPhase
                local function finite(n) return type(n) == 'number' and n == n and n ~= math.huge and n ~= -math.huge end
                local function parse(text)
                    if type(text) ~= 'string' then return nil end
                    local y,m,d,h,n,s = text:match('^(%d%d%d%d)%-(%d%d)%-(%d%d) (%d%d):(%d%d):(%d%d)$')
                    y,m,d,h,n,s = tonumber(y),tonumber(m),tonumber(d),tonumber(h),tonumber(n),tonumber(s)
                    if not y or not m or not d or not h or not n or not s or y < 1970 or y > 9999 or m < 1 or m > 12 or h > 23 or n > 59 or s > 59 then return nil end
                    local leap = y % 4 == 0 and (y % 100 ~= 0 or y % 400 == 0)
                    local months = {31, leap and 29 or 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31}
                    if d < 1 or d > months[m] then return nil end
                    local prior = y - 1
                    local days = 365 * (y - 1970) + math.floor(prior / 4) - math.floor(1969 / 4)
                    - math.floor(prior / 100) + math.floor(1969 / 100)
                    + math.floor(prior / 400) - math.floor(1969 / 400)
                    for i = 1, m - 1 do days = days + months[i] end
                    return (days + d - 1) * 86400 + h * 3600 + n * 60 + s - 6 * 3600
                end
                local configured = type(cfg.manualExpiry) == 'string' and cfg.manualExpiry:match('^%s*(.-)%s*$') or cfg.manualExpiry
                local expiry = parse(configured)
                local skew = cfg.clockSkew or 120
                if configured ~= nil and configured ~= '' and not expiry then
                    blockedMessage, blockedPhase = 'Invalid local expiry date. Use YYYY-MM-DD HH:MM:SS.', 'error'
                end
                local function block(message, phase)
                    if not blockedMessage then blockedMessage, blockedPhase = message, phase end
                    return false, blockedMessage, blockedPhase
                end
                function E.Status() return not blockedMessage, blockedMessage, blockedPhase end
                function E.MarkTampered() return block(tamperText, 'tampered') end
                function E.GetExpiry() return expiry end
                function E.Accept(server, now, world, phone, rtt)
                    if blockedMessage then return E.Status() end
                    if not finite(server) or not finite(now) or now < 0 or world == nil
                    or not finite(rtt) or rtt < 0 or not finite(phone) then
                        return block('Clock verification unavailable.', 'error')
                    end
                    if math.abs(phone - server) > skew + rtt then return E.MarkTampered() end
                    if expiry and server + rtt >= expiry then return block(expiredText, 'expired') end
                    return true
                end
                return E
            end
            local CreateAuth = function(P, cfg, deps)
                local A = {}
                licenseScope=P.md5(cfg.url.."\0"..cfg.game.."\0"..cfg.secret)
                local phase, message = 'locked', 'Paste your key to continue.'
                local allowed, pending, generation = false, nil, 0
                local expiresAt, devicesUsed, devicesMax, leaseKeyHash
                local lastRequestLatencyMs, lastResponseTime, lastResponseWorld
                local startFn, stopFn, payloadStarted, restartRequired
                local localExpiry = deps.localExpiry
                do
                    local stored = loadSession()
                    if stored then
                        allowed = true; expiresAt = stored.expiresAt
                        devicesUsed, devicesMax = stored.devicesUsed, stored.devicesMax
                        leaseKeyHash = stored.keyHash
                        phase, message = 'active', 'Session restored'
                    end
                end
                if localExpiry then
                    local ok, text, state = localExpiry.Status()
                    if not ok then message, phase = text, state end
                end
                local function finite(n) return type(n) == 'number' and n == n and n ~= math.huge and n ~= -math.huge end
                local function readClock()
                    local ok, n, w = pcall(deps.clock)
                    if ok and finite(n) and n >= 0 and w ~= nil then return n, w end
                end
                local function trim(value)
                    if type(value) ~= 'string' then return '' end
                    return value:match('^%s*(.-)%s*$') or ''
                end
                local function normKey(key)
                    local s = tostring(key):lower():gsub('[^%w]+', '_')
                    return (s:gsub('^_+', ''):gsub('_+$', ''))
                end
                local function daysInMonth(y, m)
                    local leap = (y % 4 == 0 and (y % 100 ~= 0 or y % 400 == 0))
                    local months = {31, leap and 29 or 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31}
                    return months[m]
                end
                local function daysFromCivil(y, m, d)
                    if m <= 2 then y = y - 1 end
                    local era = math.floor(y / 400)
                    local yoe = y - era * 400
                    local mp = (m + 9) % 12
                    local doy = math.floor((153 * mp + 2) / 5) + d - 1
                    local doe = yoe * 365 + math.floor(yoe / 4) - math.floor(yoe / 100) + doy
                    return era * 146097 + doe - 719468
                end
                local function parseDateString(text, defaultOffset)
                    local s = trim(text)
                    if s == '' then return nil end
                    s = s:gsub(',', ' ')
                    local y, m, d, tail = s:match('^(%d%d%d%d)[%-/](%d%d?)[%-/](%d%d?)(.*)$')
                    if y then
                        y, m, d = tonumber(y), tonumber(m), tonumber(d)
                    else
                        local dd, mm, yy, tt = s:match('^(%d%d?)[%-/](%d%d?)[%-/](%d%d%d%d)(.*)$')
                        if not dd then return nil end
                        d, m, y, tail = tonumber(dd), tonumber(mm), tonumber(yy), tt
                    end
                    tail = trim(tail or '')
                    local h, mi, sec, tzOffset = 0, 0, 0, nil
                    if tail ~= '' then
                        local tp = tail:match('^[Tt]%s*(.+)$') or tail:match('^(%d%d?:%d%d.*)$')
                        if not tp then return nil end
                        tail = tp
                        local hh, m2, s2, rest = tail:match('^(%d%d?):(%d%d):(%d%d)(.*)$')
                        if not hh then
                            hh, m2, rest = tail:match('^(%d%d?):(%d%d)(.*)$')
                            s2 = ''
                        end
                        if not hh then return nil end
                        h, mi, sec = tonumber(hh), tonumber(m2), tonumber(s2) or 0
                        rest = trim(rest or ''):gsub('%s+', ''):gsub('^%.%d+', '')
                        if rest ~= '' then
                            local z = rest:upper()
                            if z == 'Z' or z == 'UTC' or z == 'GMT' or z == 'UTC+0' or z == 'GMT+0' then
                                tzOffset = 0
                            else
                                local sign, oh, om = z:match('^([%+%-])(%d%d?):?(%d%d?)$')
                                if sign then
                                    local off = tonumber(oh) * 3600 + (tonumber(om) or 0) * 60
                                    if sign == '-' then off = -off end
                                    tzOffset = off
                                end
                            end
                        end
                    end
                    if not y or y < 1970 or y > 9999 or m < 1 or m > 12 then return nil end
                    local dim = daysInMonth(y, m)
                    if d < 1 or d > dim or h > 23 or mi > 59 or sec > 59 then return nil end
                    local offset = tzOffset
                    if offset == nil then offset = tonumber(defaultOffset) or (5 * 3600) end
                    return daysFromCivil(y, m, d) * 86400 + h * 3600 + mi * 60 + sec - offset
                end
                local function parseDurationString(text)
                    local s = trim(text):lower()
                    if s == '' then return nil end
                    local hh, mm, ss = s:match('^(%d+):(%d%d):(%d%d)$')
                    if hh then return tonumber(hh) * 3600 + tonumber(mm) * 60 + tonumber(ss) end
                    local total, found = 0, false
                    for num, unit in s:gmatch('(%d+%.?%d*)%s*([%a]+)') do
                        local n = tonumber(num)
                        if n then
                            local u = unit:sub(1, 2)
                            local mult = nil
                            if u == 'mo' then mult = 30 * 86400
                            elseif u:sub(1, 1) == 'y' then mult = 365 * 86400
                            elseif u:sub(1, 1) == 'w' then mult = 7 * 86400
                            elseif u:sub(1, 1) == 'd' then mult = 86400
                            elseif u:sub(1, 1) == 'h' then mult = 3600
                            elseif u:sub(1, 1) == 'm' then mult = 60
                            elseif u:sub(1, 1) == 's' then mult = 1
                            end
                            if mult then total = total + n * mult; found = true end
                        end
                    end
                    if found then return total end
                    local n = tonumber(s)
                    if n and n > 0 then return n end
                    return nil
                end
                local function parseExpiryValue(value, isDurationAlias, serverNow, defaultOffset)
                    if type(value) == 'number' then
                        if not finite(value) or value <= 0 then return nil end
                        local n = value
                        if n >= 1e12 then n = n / 1000 end
                        if isDurationAlias then
                            if serverNow and n <= 10 * 365 * 86400 then return math.floor(serverNow + n) end
                            return nil
                        end
                        if n >= 946684800 and n <= 4102444800 then return math.floor(n) end
                        if serverNow and n <= 10 * 365 * 86400 then return math.floor(serverNow + n) end
                        return nil
                    end
                    if type(value) ~= 'string' then return nil end
                    local s = trim(value)
                    if s == '' then return nil end
                    if tonumber(s) then
                        return parseExpiryValue(tonumber(s), isDurationAlias, serverNow, defaultOffset)
                    end
                    local absolute = parseDateString(s, defaultOffset)
                    if absolute and absolute >= 946684800 and absolute <= 4102444800 then return absolute end
                    local duration = parseDurationString(s)
                    if duration and serverNow then return math.floor(serverNow + duration) end
                    return nil
                end
                local function parseCount(value)
                    if type(value) == 'number' then
                        if finite(value) and value >= 0 and value % 1 == 0 then return value end
                        return nil
                    end
                    if type(value) ~= 'string' then return nil end
                    local s = trim(value)
                    if s:match('^%d+$') then return tonumber(s) end
                    return nil
                end
                local function parseRatio(value)
                    if type(value) ~= 'string' then return nil, nil end
                    local a, b = trim(value):match('^%s*(%d+)%s*/%s*(%d+)%s*$')
                    if a and b then return tonumber(a), tonumber(b) end
                    return nil, nil
                end
                local function aliasMap(list)
                    local out = {}
                    for i, name in ipairs(list) do if out[name] == nil then out[name] = i end end
                    return out
                end
                local EXPIRY_ALIASES = aliasMap({
                    'key_expiry', 'key_expires', 'key_expires_at', 'key_expiry_at', 'key_expiry_date',
                    'key_expiry_time', 'key_expire_date', 'key_expire_at', 'key_expiry_datetime',
                    'expires_at', 'expiry_at', 'expire_at', 'expires', 'expiry', 'expire',
                    'expiration', 'expiration_date', 'expiration_time', 'expiry_date', 'expiry_time',
                    'expire_date', 'expire_time', 'expired_at', 'expired_on', 'expiredate', 'expiredat',
                    'valid_until', 'valid_till', 'valid_to', 'valid_upto', 'valid_until_date',
                    'valid_till_date', 'valid_upto_date', 'validity_end', 'validity_date',
                    'end_date', 'end_time', 'end_at', 'end_timestamp', 'time_expire', 'time_expiry',
                    'plan_expiry', 'plan_expires_at', 'subscription_expiry', 'subscription_expires_at',
                    'license_expiry', 'license_expires_at', 'expiry_timestamp', 'expires_timestamp',
                    'exp_date', 'exp_time', 'expiration_timestamp', 'expiry_datetime', 'expires_datetime',
                    'expires_on', 'expired_time', 'expiry_datetime_utc', 'validity', 'valid_for',
                })
                local DURATION_ALIASES = aliasMap({
                    'remaining', 'remaining_seconds', 'remaining_time', 'remaining_sec', 'remaining_duration',
                    'time_left', 'timeleft', 'time_remaining', 'seconds_left', 'left_seconds', 'left_time',
                    'duration', 'duration_seconds', 'validity_days', 'valid_days', 'days_left',
                    'remaining_days', 'days_remaining', 'expires_in', 'expire_in', 'expiry_remaining',
                    'key_remaining', 'key_time_left', 'key_duration', 'lifetime',
                })
                local USED_DEVICE_ALIASES = aliasMap({
                    'devices_used', 'used_devices', 'device_used', 'used_device', 'devices_used_count',
                    'device_count', 'devices_count', 'active_devices', 'active_device',
                    'registered_devices', 'registered_device', 'connected_devices', 'current_devices',
                    'bind_devices', 'bound_devices', 'authorized_devices', 'logged_devices',
                    'device_total', 'devices_active', 'device_used_count', 'used_slots',
                    'used_slots_count', 'devices_registered', 'devices_bound', 'used_device_count',
                    'usage_count', 'device_usage_count', 'devices', 'device',
                })
                local MAX_DEVICE_ALIASES = aliasMap({
                    'max_devices', 'device_limit', 'devices_limit', 'max_device', 'device_max',
                    'max_devices_allowed', 'allowed_devices', 'device_slots', 'max_slots',
                    'device_quota', 'device_capacity', 'limit_devices', 'max_device_count',
                    'device_count_max', 'max_device_limit', 'max_devices_count', 'total_slots',
                    'device_limit_count', 'devices_capacity', 'device_max_count', 'max_allowed_devices',
                    'max_devices_limit', 'total_devices_allowed', 'allowed_device_count',
                })
                local function parseServerLease(result, serverNow)
                    local defaultOffset = tonumber(cfg.expiryTimezoneOffset) or (5 * 3600)
                    local expiryCandidates, dateFallback = {}, {}
                    local usedCandidates, maxCandidates = {}, {}
                    local visited, nodeCount = {}, 0
                    local function addExpiry(prio, value, isDuration)
                        local e = parseExpiryValue(value, isDuration, serverNow, defaultOffset)
                        if e and e >= 946684800 and e <= 4102444800 then
                            expiryCandidates[#expiryCandidates + 1] = {prio = prio, value = e}
                        end
                    end
                    local function addUsed(prio, value)
                        local n = parseCount(value)
                        if n and n >= 0 then usedCandidates[#usedCandidates + 1] = {prio = prio, value = n} end
                    end
                    local function addMax(prio, value)
                        local n = parseCount(value)
                        if n and n >= 0 then maxCandidates[#maxCandidates + 1] = {prio = prio, value = n} end
                    end
                    local function inspectDeviceContainer(tbl)
                        if type(tbl) ~= 'table' then return end
                        local arrayCount, scalarCount = 0, 0
                        for k, v in pairs(tbl) do
                            if type(k) == 'number' then
                                if type(v) == 'string' or type(v) == 'number' then arrayCount = arrayCount + 1 end
                            elseif type(v) ~= 'table' then
                                local nk = normKey(k)
                                local ratioUsed, ratioMax = parseRatio(v)
                                if ratioUsed then addUsed(12, ratioUsed) end
                                if ratioMax then addMax(12, ratioMax) end
                                local num = parseCount(v)
                                if num then
                                    scalarCount = scalarCount + 1
                                    if USED_DEVICE_ALIASES[nk] or nk == 'used' or nk == 'active'
                                    or nk == 'current' or nk == 'count' or nk == 'registered'
                                    or nk == 'bound' or nk == 'connected' then
                                        addUsed(12, num)
                                    end
                                    if MAX_DEVICE_ALIASES[nk] or nk == 'max' or nk == 'limit'
                                    or nk == 'allowed' or nk == 'capacity' or nk == 'quota'
                                    or nk == 'total' or nk == 'slots' then
                                        addMax(12, num)
                                    end
                                end
                            end
                        end
                        if arrayCount > 0 then addUsed(18, arrayCount)
                        elseif scalarCount > 1 and #usedCandidates == 0 and #maxCandidates == 0 then
                        end
                    end
                    local function inspectScalar(keyNorm, parentNorm, value)
                        local durPrio = DURATION_ALIASES[keyNorm]
                        local expPrio = EXPIRY_ALIASES[keyNorm]
                        local isDuration = durPrio ~= nil
                        or keyNorm:find('remaining', 1, true) ~= nil
                        or keyNorm:find('time_left', 1, true) ~= nil
                        or keyNorm:find('timeleft', 1, true) ~= nil
                        or keyNorm:find('days_left', 1, true) ~= nil
                        or keyNorm:find('left_days', 1, true) ~= nil
                        or (keyNorm:find('left', 1, true) ~= nil and (keyNorm:find('time', 1, true)
                        or keyNorm:find('day', 1, true) or keyNorm:find('hour', 1, true)
                        or keyNorm:find('sec', 1, true)))
                        local isExpiry = expPrio ~= nil
                        or keyNorm:find('expir', 1, true) ~= nil
                        or keyNorm:find('valid_until', 1, true) ~= nil
                        or keyNorm:find('valid_till', 1, true) ~= nil
                        or keyNorm:find('valid_to', 1, true) ~= nil
                        or keyNorm:find('valid_upto', 1, true) ~= nil
                        or keyNorm:find('validity', 1, true) ~= nil
                        if isDuration then
                            addExpiry(durPrio or 75, value, true)
                        elseif isExpiry then
                            addExpiry(expPrio or 80, value, false)
                        end
                        local contextDevice = keyNorm:find('device', 1, true) ~= nil
                        or parentNorm:find('device', 1, true) ~= nil
                        or keyNorm == 'slot' or keyNorm == 'slots'
                        or parentNorm == 'slot' or parentNorm == 'slots'
                        local ratioUsed, ratioMax = parseRatio(value)
                        if ratioUsed and (contextDevice or keyNorm == 'usage' or parentNorm == 'usage'
                        or keyNorm:find('device', 1, true) or parentNorm:find('device', 1, true)) then
                            addUsed(8, ratioUsed)
                            addMax(8, ratioMax)
                        end
                        local usedPrio = USED_DEVICE_ALIASES[keyNorm]
                        local maxPrio = MAX_DEVICE_ALIASES[keyNorm]
                        if not usedPrio and contextDevice then
                            if keyNorm == 'used' or keyNorm == 'active' or keyNorm == 'current'
                            or keyNorm == 'count' or keyNorm == 'total' or keyNorm == 'registered'
                            or keyNorm == 'bound' or keyNorm == 'connected' then
                                usedPrio = 90
                            end
                        end
                        if not maxPrio and contextDevice then
                            if keyNorm == 'max' or keyNorm == 'limit' or keyNorm == 'allowed'
                            or keyNorm == 'capacity' or keyNorm == 'quota' or keyNorm == 'total'
                            or keyNorm == 'slots' then
                                maxPrio = 90
                            end
                        end
                        if usedPrio then addUsed(usedPrio, value) end
                        if maxPrio then addMax(maxPrio, value) end
                        if type(value) == 'string' and value:match('%d%d%d%d[%-/]%d%d?[%-/]%d%d?') then
                            local suspicious = keyNorm:find('created', 1, true) or keyNorm:find('issued', 1, true)
                            or keyNorm:find('start', 1, true) or keyNorm:find('register', 1, true)
                            or keyNorm:find('login', 1, true) or keyNorm:find('rng', 1, true)
                            or keyNorm:find('server', 1, true) or keyNorm:find('now', 1, true)
                            if not suspicious then
                                local e = parseDateString(value, defaultOffset)
                                if e and e >= 946684800 and e <= 4102444800 then
                                    dateFallback[#dateFallback + 1] = {prio = 100, value = e}
                                end
                            end
                        end
                    end
                    local function walk(node, depth, parentNorm)
                        if type(node) ~= 'table' or depth > 5 or visited[node] then return end
                        visited[node] = true
                        nodeCount = nodeCount + 1
                        if nodeCount > 400 then return end
                        for k, v in pairs(node) do
                            local isIndex = type(k) == 'number'
                            local nk = normKey(k)
                            if type(v) == 'table' then
                                if depth < 5 then
                                    if not isIndex and (nk:find('device', 1, true) or nk == 'usage'
                                    or nk == 'slot' or nk == 'slots') then
                                        inspectDeviceContainer(v)
                                    end
                                    walk(v, depth + 1, isIndex and parentNorm or nk)
                                end
                            elseif not isIndex and (type(v) == 'string' or type(v) == 'number') then
                                inspectScalar(nk, parentNorm, v)
                            end
                        end
                    end
                    walk(result, 0, '')
                    local function pick(list)
                        local best = nil
                        for _, item in ipairs(list) do
                            if not best or item.prio < best.prio then best = item end
                        end
                        return best and best.value or nil
                    end
                    local expiry = pick(expiryCandidates) or pick(dateFallback)
                    local used = pick(usedCandidates)
                    local max = pick(maxCandidates)
                    return {expiry = expiry, devicesUsed = used, devicesMax = max}
                end
                local function notify(text, state)
                    message, phase = text, state
                    if type(deps.status) == 'function' then pcall(deps.status, text, state) end
                end
                local function stopPayload()
                    if payloadStarted then
                        payloadStarted = false
                        local ok, accepted = pcall(stopFn)
                        if not ok or accepted == false then restartRequired = true end
                    end
                end
                local function clearLease()
                    expiresAt, devicesUsed, devicesMax, leaseKeyHash = nil, nil, nil, nil
                end
                local function revoke(text, state)
                    generation = generation + 1
                    allowed, pending = false, nil
                    clearLease()
                    lastRequestLatencyMs, lastResponseTime, lastResponseWorld = nil, nil, nil
                    stopPayload()
                    local localDenied = false
                    if localExpiry then
                        local ok, localText, localPhase = localExpiry.Status()
                        if not ok then text, state, localDenied = localText, localPhase, true end
                    end
                    notify(restartRequired and not localDenied
                    and 'Restart required: payload cleanup failed.' or text, state or 'error')
                end
                local function expireSession()
                    generation = generation + 1
                    allowed, pending = false, nil
                    lastRequestLatencyMs, lastResponseTime, lastResponseWorld = nil, nil, nil
                    stopPayload()
                    notify('Key expired. Paste a new key.', 'expired')
                end
                local function startPayload()
                    if payloadStarted or not startFn then return true end
                    payloadStarted = true
                    local before = generation
                    local ok, accepted = pcall(startFn)
                    if not ok or accepted == false then
                        restartRequired = true
                        revoke('Restart required: offline script startup failed.', 'error')
                        return false
                    end
                    return generation == before and allowed
                end
                local function denyReason(reason)
                    if type(reason) ~= 'string' then return 'Expired' end
                    local lower = reason:sub(1, 120):lower():gsub('[_%s%-]+', ' ')
                    if lower == 'max devices' or lower == 'maximum devices'
                    or lower == 'max devices reached' then return 'Max Devices' end
                    if lower:find('connection failed',1,true) or lower:find('try again later',1,true)
                    or lower:find('timed out',1,true) or lower:find('timeout',1,true) then
                        return 'Connection unstable. Please retry.'
                    end
                    local clean = reason
                    for _, field in ipairs({'key', 'serial'}) do
                        if pending and type(pending[field]) == 'string' and #pending[field] > 0 then
                            local needle = pending[field]:gsub('([^%w])', '%%%1')
                            clean = clean:gsub(needle, '[' .. field .. ']')
                        end
                    end
                    if type(cfg.secret) == 'string' and #cfg.secret > 0 then
                        clean = clean:gsub(cfg.secret:gsub('([^%w])', '%%%1'), '[credential]')
                    end
                    clean = clean:gsub('[%c]', ' '):sub(1, 120)
                    return clean == '' and 'Expired' or ('Expired: ' .. clean)
                end
                local function configuredExpiry(result)
                    if cfg.expiryPath == nil then return nil, true end
                    if type(cfg.expiryPath) ~= 'table' or #cfg.expiryPath == 0 then return nil, false end
                    local v = result
                    for _, name in ipairs(cfg.expiryPath) do
                        if type(v) ~= 'table' then return nil, false end
                        v = rawget(v, name)
                    end
                    return v, finite(v) and v > 0 and v % 1 == 0
                end
                local function begin(key)
                    if restartRequired or pending then return false end
                    if localExpiry then
                        local ok, text, state = localExpiry.Status()
                        if not ok then revoke(text, state); return false end
                    end
                    if type(key) ~= 'string' then key = '' end
                    key = key:match('^%s*(.-)%s*$')
                    if #key == 0 or #key > 512 then
                        revoke('Expired: enter a valid key.', 'denied'); return false
                    end
                    local now, world = readClock()
                    if not now then
                        revoke('Phone clock unavailable. Please try again.', 'error'); return false
                    end
                    local okSerial, serial = pcall(deps.serial, key)
                    if not okSerial or type(serial) ~= 'string' or #serial == 0 or #serial > 512 then
                        local failure=tostring(serial)
                        local text='Device identifier unavailable.'
                        if not okSerial and failure:find('DEVICE_CACHE_CONFLICT',1,true) then
                            text='Saved device records conflict. Restore the registered device backup.'
                        elseif not okSerial and failure:find('DEVICE_CACHE_RECOVERY_REQUIRED',1,true) then
                            text='Saved device data could not be recovered. Check storage or restore its backup.'
                        elseif not okSerial and failure:find('DEVICE_CACHE_SAVE_FAILED',1,true) then
                            text='Device cache could not be saved. Check game storage access.'
                        end
                        revoke(text,'error');return false
                    end
                    generation = generation + 1
                    local requestId = generation
                    local maxAttempts = math.max(1, tonumber(cfg.retryCount) or 3)
                    pending = {id = requestId, key = key, serial = serial,
                        started = now, world = world, deadline = now + cfg.timeout,
                        attempts = 0, maxAttempts = maxAttempts}
                    local body = 'game=' .. P.form_encode(cfg.game)
                    .. '&user_key=' .. P.form_encode(key)
                    .. '&serial=' .. P.form_encode(serial)
                    local send, received
                    local function retryOrFail(message)
                        local p = pending
                        if p and p.attempts < p.maxAttempts then
                            p.attempts = p.attempts + 1
                            notify('Signing in... (' .. p.attempts .. '/' .. p.maxAttempts .. ')', 'pending')
                            p.deadline = (readClock()) + cfg.timeout
                            local okSend = pcall(send)
                            if okSend then return true end
                        end
                        revoke(message or 'Connection unstable. Please retry.', 'error')
                        return false
                    end
                    pending.retry = retryOrFail
                    send = function()
                        if not pending or pending.id ~= requestId or generation ~= requestId then return end
                        notify(pending.attempts > 0
                        and ('Signing in... (' .. pending.attempts .. '/' .. pending.maxAttempts .. ')')
                        or 'Signing in...', 'pending')
                        local ok, accepted = pcall(deps.post, cfg.url,
                        {['Content-Type'] = 'application/x-www-form-urlencoded'},
                        body, received, cfg.timeout)
                        if not ok or accepted == false then
                            retryOrFail('HTTP request could not start.')
                        end
                    end
                    received = function(success, raw)
                        if not pending or pending.id ~= requestId or generation ~= requestId then return end
                        local current, worldNow = readClock()
                        if not current or worldNow ~= pending.world or current < pending.started
                        or current >= pending.deadline then
                            revoke('Request expired. Please sign in again.', 'error'); return
                        end
                        if success ~= true or type(raw) ~= 'string' or #raw == 0 or #raw > 32768 then
                            retryOrFail('Connection unstable. Please retry.'); return
                        end
                        local ok, result = pcall(deps.decode, raw)
                        if not ok or type(result) ~= 'table' then
                            revoke('Invalid server response.', 'error'); return
                        end
                        if result.status ~= true then revoke(denyReason(result.reason), 'denied'); return end
                        local data = result.data
                        if type(data) ~= 'table' or type(data.token) ~= 'string' or #data.token ~= 32
                        or not data.token:match('^[%x]+$') or not finite(data.rng) or data.rng % 1 ~= 0 then
                            revoke('Incomplete server response.', 'error'); return
                        end
                        local expected = P.md5(cfg.game .. '-' .. key .. '-' .. serial .. '-' .. cfg.secret)
                        if not P.constant_time_equal(data.token:lower(), expected) then
                            revoke('Server token verification failed.', 'denied'); return
                        end
                        local okWall, wall = pcall(deps.wall)
                        if not okWall or not finite(wall) then
                            revoke('Phone clock unavailable.', 'error'); return
                        end
                        if localExpiry then
                            local accepted, text, state = localExpiry.Accept(
                            data.rng, current, worldNow, wall, current - pending.started)
                            if not accepted then revoke(text, state); return end
                        elseif math.abs(wall - data.rng) > cfg.clockSkew then
                            revoke('Phone/server clock mismatch. Check automatic time.', 'error'); return
                        end
                        local cfgExpiry, validExpiry = configuredExpiry(result)
                        if not validExpiry then
                            revoke('Configured server expiry field is missing or invalid.', 'error'); return
                        end
                        local lease = parseServerLease(result, data.rng)
                        local expiry = lease.expiry or cfgExpiry
                        local used, max = lease.devicesUsed, lease.devicesMax
                        if used == nil and max ~= nil then used = 1 end
                        if expiry and expiry - data.rng - (current - pending.started) <= 0 then
                            revoke('Expired', 'denied'); return
                        end
                        local fixedExpiry = localExpiry and localExpiry.GetExpiry()
                        if fixedExpiry then expiry = math.min(expiry or fixedExpiry, fixedExpiry) end
                        lastRequestLatencyMs = (current - pending.started) * 1000
                        lastResponseTime, lastResponseWorld = current, worldNow
                        pending = nil
                        allowed, expiresAt = true, expiry
                        devicesUsed, devicesMax = used, max
                        leaseKeyHash = P.md5(key)
                        saveSession(expiresAt, devicesUsed, devicesMax, leaseKeyHash)
                        if not startPayload() then return end
                        notify('Login successful.', 'active')
                    end
                    send()
                    return true
                end
                function A.Login(key)
                    if restartRequired then return false end
                    if allowed or pending or expiresAt ~= nil then
                        generation = generation + 1
                        if allowed then stopPayload() end
                        allowed, pending = false, nil
                        clearLease()
                        clearSession()
                        lastRequestLatencyMs, lastResponseTime, lastResponseWorld = nil, nil, nil
                    end
                    return begin(key)
                end
                function A.Restore(savedExpiresAt, used, max, key)
                    if not finite(savedExpiresAt) or savedExpiresAt < 0 then return false end
                    expiresAt = math.floor(savedExpiresAt)
                    if finite(used) and used >= 0 then devicesUsed = math.floor(used) end
                    if finite(max) and max >= 0 then devicesMax = math.floor(max) end
                    leaseKeyHash = type(key) == 'string' and #key > 0 and P.md5(key) or nil
                    local now = readClock()
                    if type(key) == 'string' and #key > 0 and now and now < expiresAt then
                        allowed = true; phase, message = 'active', 'Session restored'
                        saveSession(expiresAt, devicesUsed, devicesMax, leaseKeyHash)
                        return true
                    end
                    allowed = false; phase = 'expired'
                    message = 'Key expired. Paste a new key.'
                    return false
                end
                function A.Tick()
                    if not pending then return end
                    local now, world = readClock()
                    if not now or world ~= pending.world or now < pending.started then
                        revoke('Login clock unavailable. Please try again.', 'locked'); return
                    end
                    if now >= pending.deadline then
                        local retry = pending.retry
                        if retry then
                            local ok = pcall(retry, 'Connection timed out. Please retry.')
                            if ok then return end
                        end
                        revoke('Connection timed out. Please retry.', 'error')
                    end
                end
                function A.IsAuthorized()
                    if allowed and not restartRequired then
                        if finite(expiresAt) then
                            local now = readClock()
                            if now and now >= expiresAt then
                                expireSession()
                                return false
                            end
                        end
                        return true
                    end
                    local stored = loadSession()
                    if stored and not restartRequired then
                        if finite(stored.expiresAt) then
                            local now = readClock()
                            if now and now >= stored.expiresAt then
                                clearSession()
                                return false
                            end
                        end
                        allowed = true; expiresAt = stored.expiresAt
                        devicesUsed, devicesMax = stored.devicesUsed, stored.devicesMax
                        leaseKeyHash = stored.keyHash
                        return true
                    end
                    return false
                end
                function A.Logout()
                    generation = generation + 1
                    if allowed then stopPayload() end
                    clearLease(); clearSession()
                    revoke('Expired: signed out.', 'locked')
                end
                function A.FailClosed(text, requiresRestart)
                    if requiresRestart == true then restartRequired = true end
                    revoke(text or 'Online access unavailable.', 'error')
                end
                function A.ReportClockTampering()
                    if localExpiry then localExpiry.MarkTampered() end
                    revoke("Correct Your Time & Date", 'tampered')
                end
                function A.Bind(onStart, onStop)
                    if type(onStart) ~= 'function' or type(onStop) ~= 'function' then
                        return false, 'START_AND_STOP_REQUIRED'
                    end
                    if startFn and (startFn ~= onStart or stopFn ~= onStop) then return false, 'ALREADY_BOUND' end
                    startFn, stopFn = onStart, onStop
                    if A.IsAuthorized() then return startPayload() end
                    return true
                end
                function A.Unbind()
                    revoke('Offline script disconnected.', 'locked')
                    startFn, stopFn = nil, nil
                end
                function A.GetRemainingSeconds()
                    if not A.IsAuthorized() then return nil end
                    local target = expiresAt or (localExpiry and localExpiry.GetExpiry()) or nil
                    if not finite(target) then return nil end
                    local now = readClock()
                    if not now then return nil end
                    return math.max(0, target - now)
                end
                function A.GetState()
                    local authorized = A.IsAuthorized()
                    local sample, age
                    if authorized and lastRequestLatencyMs ~= nil then
                        local now, world = readClock()
                        if now and world == lastResponseWorld and now >= lastResponseTime then
                            sample, age = lastRequestLatencyMs, now - lastResponseTime
                        end
                    end
                    local fixedExpiry = nil
                    if localExpiry then fixedExpiry = localExpiry.GetExpiry() end
                    return {
                        phase = phase, message = message, authorized = authorized,
                        sessionAuthorized = authorized, expiresAt = expiresAt or fixedExpiry,
                        keyExpiresAt = expiresAt, sessionExpiresAt = expiresAt, fixedExpiry = fixedExpiry,
                        expirySource = expiresAt and "server_key" or nil,
                        devicesUsed = devicesUsed, devicesMax = devicesMax, keyHash = leaseKeyHash,
                        accessPolicy = "game_session", expiryCheckPolicy = "live_key_expiry",
                        periodicRecheck = false, pending = pending ~= nil,
                        linked = startFn ~= nil, restartRequired = restartRequired == true,
                        lastRequestLatencyMs = sample, lastRequestLatencyAgeSeconds = age,
                        latencyScope = "license_http_round_trip"
                    }
                end
                return A
            end
            local Core = {Primitives = Primitives, createExpiry = CreateLocalExpiry}
            function Core.new(config, dependencies)
                assert(type(config) == 'table' and type(dependencies) == 'table',
                'License configuration and dependencies required')
                local deps = {}
                for key, value in pairs(dependencies) do deps[key] = value end
                if deps.localExpiry == nil then deps.localExpiry = CreateLocalExpiry(config) end
                return CreateAuth(Primitives, config, deps)
            end
            return Core
        end)()
        local UI={Version="LunarUI.V16.RealIcons.1"}
        local function member(o,k)
            if o==nil then return nil end
            local ok,v=pcall(function() return o[k] end);if ok then return v end
        end
        local function valid(o)
            if o==nil then return false end
            local ok,v=pcall(slua.isValid,o);return ok and v==true
        end
        local vectorClass=rawget(_G,"FVector2D") or import("Vector2D")
        local colorClass=rawget(_G,"FLinearColor") or import("LinearColor")
        local function vector(x,y) return vectorClass(x,y) end
        local function color(r,g,b,a)
            local function linear(v) v=v/255;if v<=0.04045 then return v/12.92 end;return ((v+0.055)/1.055)^2.4 end
            return colorClass(linear(r),linear(g),linear(b),a or 1)
        end
        local function visibility(w,v)
            local fn=member(w,"SetWidgetVisibility") or member(w,"SetVisibility")
            assert(type(fn)=="function","UI_VISIBILITY_UNAVAILABLE");fn(w,v)
        end
        local function parent()
            local tool
            local ok,t=pcall(require,"GameLua.Mod.BaseMod.Common.UI.InGameUITools")
            if ok and type(member(t,"GetMainControlBaseUI"))=="function" then tool=t end
            if not tool then
                for _,path in ipairs({
                    "GameLua.Mod.BaseMod.Common.UI.InGameUITools",
                    "GameLua.Mod.BaseMod.Client.UI.InGameUITools",
                    "GameLua.Mod.D350.Client.UI.InGameUITools",
                    "GameLua.Mod.PlanPH.Client.UI.InGameUITools"
                }) do
                    local okt,tt=pcall(require,path)
                    if okt and type(member(tt,"GetMainControlBaseUI"))=="function" then tool=tt;break end
                end
            end
            if not tool then _G.LunarLoginUIDiag="UI_TOOL_UNAVAILABLE";return end
            local found,root=pcall(tool.GetMainControlBaseUI)
            if not found or not valid(root) then _G.LunarLoginUIDiag="ROOT_UNAVAILABLE";return end
            local p=member(root,"CanvasPanel_0")
            if not valid(p) then p=member(root,"CanvasPanel_42") end
            if not valid(p) then
                local okNames,names=pcall(function() return root:GetChildNames() end)
                if okNames and type(names)=="table" then
                    for _,name in ipairs(names) do
                        if tostring(name):lower():find("canvas") then
                            local candidate=member(root,name)
                            if valid(candidate) then p=candidate;break end
                        end
                    end
                end
            end
            if valid(p) then _G.LunarLoginUIDiag="OK";return p end
            _G.LunarLoginUIDiag="CANVAS_UNAVAILABLE"
        end
        local function destroy(d)
            if not d then return end
            d.Visible=false
            if d.Event and d.Handle~=nil then pcall(function() d.Event:Remove(d.Handle) end) end
            if d.PasteEvent and d.PasteHandle~=nil then pcall(function() d.PasteEvent:Remove(d.PasteHandle) end) end
            if d.ClearEvent and d.ClearHandle~=nil then pcall(function() d.ClearEvent:Remove(d.ClearHandle) end) end
            if valid(d.Container) then pcall(function() d.Container:RemoveFromParent() end) end
            d.Submit=nil;d.Event=nil;d.Handle=nil;d.Container=nil;d.Parent=nil
            d.PasteEvent=nil;d.PasteHandle=nil;d.ClearEvent=nil;d.ClearHandle=nil
            d.Input=nil;d.Button=nil;d.Status=nil;d.Title=nil;d.Detail=nil;d.Hint=nil;d.Design=nil;d.Cache=nil
            d.Paste=nil;d.Clear=nil
            d.KeyTime=nil;d.Devices=nil;d.KeyTimeText=nil;d.DevicesText=nil
        end
        function UI.Build(kind,key,status,submit)
            local p=parent();if not p then return nil,"UI_NOT_READY" end
            local enums=(type(UEnums)=="table" and UEnums.ESlateVisibility) or import("ESlateVisibility")
            local passive=enums and enums.SelfHitTestInvisible
            if not enums or enums.Visible==nil or passive==nil then return nil,"UI_ENUM_UNAVAILABLE" end
            local welcome=kind=="welcome"
            local W=490
            local H=welcome and 344 or 484
            local scale=1
            pcall(function()
                local v=p:GetCachedGeometry():GetLocalSize()
                if v.X>24 and v.Y>24 then scale=math.min(scale,(v.X-24)/W,(v.Y-24)/H) end
            end)
            local d={Parent=p,Visible=false,Submit=submit,Scale=scale}
            local ok,buildError=pcall(function()
                local function make(class,outer)
                    local w=CGame:NewObjectFromPath("/Script/UMG."..class,outer)
                    assert(valid(w),"UI_WIDGET_UNAVAILABLE");return w
                end
                d.Container=make("CanvasPanel",p)
                local design=make("CanvasPanel",d.Container);d.Design=design
                local artRoot=design
                local canCache,cache=pcall(make,"InvalidationBox",d.Container)
                if canCache and valid(cache) and type(member(cache,"SetCanCache"))=="function" then
                    local attached=pcall(function()cache:AddChild(design);cache:SetCanCache(true);visibility(cache,passive)end)
                    if attached then artRoot=cache;d.Cache=cache end
                end
                local artSlot=d.Container:AddChildToCanvas(artRoot)
                artSlot:SetAutoSize(false);artSlot:SetPosition(vector(0,0));artSlot:SetSize(vector(W,H));artSlot:SetZOrder(1)
                visibility(design,passive)
                local function add(w,x,y,ww,hh,z,dynamic)
                    local slot=(dynamic and d.Container or design):AddChildToCanvas(w)
                    slot:SetAutoSize(false);slot:SetPosition(vector(x,y));slot:SetSize(vector(ww,hh));slot:SetZOrder(z)
                    return slot
                end
                local artwork={}
                local function drawRect(x,y,ww,hh,c,z,opacity)
                    local w=make("Border",d.Container)
                    w:SetBrushColor(colorClass(c.R,c.G,c.B,opacity or .5));visibility(w,passive)
                    add(w,x,y,ww,hh,z);return w
                end
                local function rect(x,y,ww,hh,c,z,opacity)
                    artwork[#artwork+1]={X=x,Y=y,W=ww,H=hh,C=c,Z=z,A=opacity or .5,Order=#artwork+1}
                end
                local function renderArt()
                    table.sort(artwork,function(a,b)
                        if a.Z==b.Z then return a.Order>b.Order end
                        return a.Z>b.Z
                    end)
                    local covered={}
                    local function put(out,x,y,w,h)
                        if w>.00001 and h>.00001 then out[#out+1]={X=x,Y=y,W=w,H=h} end
                    end
                    for _,shape in ipairs(artwork) do
                        local pieces={{X=shape.X,Y=shape.Y,W=shape.W,H=shape.H}}
                        for _,cover in ipairs(covered) do
                            local nextPieces={}
                            for _,piece in ipairs(pieces) do
                                local x1=math.max(piece.X,cover.X);local y1=math.max(piece.Y,cover.Y)
                                local x2=math.min(piece.X+piece.W,cover.X+cover.W)
                                local y2=math.min(piece.Y+piece.H,cover.Y+cover.H)
                                if x2<=x1 or y2<=y1 then nextPieces[#nextPieces+1]=piece
                                else
                                    put(nextPieces,piece.X,piece.Y,piece.W,y1-piece.Y)
                                    put(nextPieces,piece.X,y2,piece.W,piece.Y+piece.H-y2)
                                    put(nextPieces,piece.X,y1,x1-piece.X,y2-y1)
                                    put(nextPieces,x2,y1,piece.X+piece.W-x2,y2-y1)
                                end
                            end
                            pieces=nextPieces;if #pieces==0 then break end
                        end
                        local changed=true
                        while changed do
                            changed=false
                            for i=1,#pieces do
                                local a=pieces[i]
                                for j=i+1,#pieces do
                                    local b=pieces[j]
                                    local vertical=math.abs(a.X-b.X)<.00001 and math.abs(a.W-b.W)<.00001
                                    and (math.abs(a.Y+a.H-b.Y)<.00001 or math.abs(b.Y+b.H-a.Y)<.00001)
                                    local horizontal=math.abs(a.Y-b.Y)<.00001 and math.abs(a.H-b.H)<.00001
                                    and (math.abs(a.X+a.W-b.X)<.00001 or math.abs(b.X+b.W-a.X)<.00001)
                                    if vertical or horizontal then
                                        local x,y=math.min(a.X,b.X),math.min(a.Y,b.Y)
                                        a.W=math.max(a.X+a.W,b.X+b.W)-x
                                        a.H=math.max(a.Y+a.H,b.Y+b.H)-y;a.X=x;a.Y=y
                                        table.remove(pieces,j);changed=true;break
                                    end
                                end
                                if changed then break end
                            end
                        end
                        for _,piece in ipairs(pieces) do
                            drawRect(piece.X,piece.Y,piece.W,piece.H,shape.C,shape.Z,shape.A)
                        end
                        covered[#covered+1]=shape
                    end
                    artwork=nil
                end
                local function sample(stops,t,opacity)
                    t=math.max(0,math.min(1,t));local a,b,u
                    if t<=.5 then a,b,u=stops[1],stops[2],t*2 else a,b,u=stops[2],stops[3],(t-.5)*2 end
                    return color(a[1]+(b[1]-a[1])*u,a[2]+(b[2]-a[2])*u,a[3]+(b[3]-a[3])*u,opacity)
                end
                local function roundBox(x,y,w,h,r,stops,z,opacity,bands)
                    opacity=opacity or 1
                    r=math.max(0,math.min(r,math.min(w,h)*0.5))
                    bands=math.max(1,bands or 4)
                    local solid=type(stops[1])=="number"
                    local function at(t)
                        if solid then return color(stops[1],stops[2],stops[3],opacity) end
                        return sample(stops,math.max(0,math.min(1,t)),opacity)
                    end
                    local function piece(yy,hh,inset,t)
                        drawRect(x+inset,y+yy,w-inset*2,hh,at(t),z,opacity)
                    end
                    if r<=0 then
                        for i=0,bands-1 do piece(h*i/bands,h/bands,0,(i+.5)/bands) end
                        return
                    end
                    local stepSize=r>=18 and 2.5 or (r>=10 and 2 or 1.5)
                    local steps=math.max(2,math.ceil(r/stepSize))
                    local rh=r/steps
                    for i=0,steps-1 do
                        local yy=i*rh
                        local dy=r-(yy+rh*0.5)
                        local inset=r-math.sqrt(math.max(0,r*r-dy*dy))
                        piece(yy,rh,inset,(yy+rh*0.5)/h)
                    end
                    local mid0,mid1=r,h-r
                    if mid1>mid0 then
                        for i=0,bands-1 do
                            local y0=mid0+(mid1-mid0)*i/bands
                            local y1=mid0+(mid1-mid0)*(i+1)/bands
                            piece(y0,y1-y0,0,((y0+y1)*0.5)/h)
                        end
                    end
                    for i=0,steps-1 do
                        local yy=h-(i+1)*rh
                        local dy=r-(i+0.5)*rh
                        local inset=r-math.sqrt(math.max(0,r*r-dy*dy))
                        piece(yy,rh,inset,(yy+rh*0.5)/h)
                    end
                end
                local function outlined(x,y,w,h,r,border,fill,z,opacity,bands)
                    roundBox(x,y,w,h,r,border,z,opacity or 1,1)
                    local t=1.4
                    roundBox(x+t,y+t,w-2*t,h-2*t,math.max(0,r-t),fill,z+1,opacity or 1,bands or 1)
                end
                local function line(ax,ay,bx,by,th,c,z)
                    local dx,dy=bx-ax,by-ay
                    local len=math.sqrt(dx*dx+dy*dy)
                    if len<=0 then return end
                    local angle
                    if dx==0 then angle=dy>=0 and 90 or -90
                    else angle=math.atan(dy/dx)*180/math.pi;if dx<0 then angle=angle+180 end end
                    local w=drawRect((ax+bx-len)/2,(ay+by-th)/2,len,th,c,z,z>=7 and 1 or .5)
                    w:SetRenderTransformPivot(vector(.5,.5));w:SetRenderAngle(angle)
                end
                local function diamond(cx,cy,size,c,z)
                    local w=drawRect(cx-size/2,cy-size/2,size,size,c,z,1)
                    w:SetRenderTransformPivot(vector(.5,.5));w:SetRenderAngle(45)
                    return w
                end
                local function circle(cx,cy,r,c,z,opacity)
                    local rows=math.max(6,math.min(16,math.floor(r)))
                    local step=(2*r)/rows
                    for i=0,rows-1 do
                        local dy=-r+(i+.5)*step
                        local half=math.sqrt(math.max(0,r*r-dy*dy))
                        rect(cx-half,cy+dy-step/2,half*2,step+.4,c,z,opacity or 1)
                    end
                end
                local slate=import("SlateColor")
                local fontObject
                if slua and type(slua.loadObject)=="function" then
                    local loaded,obj=pcall(slua.loadObject,"/Engine/EngineFonts/Roboto.Roboto")
                    if loaded and valid(obj) then fontObject=obj end
                end
                local function style(w,size,c,bold)
                    local font=member(w,"Font")
                    if font then
                        if type(font)=="table" then local copy={};for k,v in pairs(font) do copy[k]=v end;font=copy end
                        font.Size=size
                        if fontObject then font.FontObject=fontObject;font.TypefaceFontName=bold and "Bold" or "Regular" end
                        if font.OutlineSettings then
                            local outline=font.OutlineSettings
                            if type(outline)=="table" then local copy={};for k,v in pairs(outline) do copy[k]=v end;outline=copy end
                            outline.OutlineSize=0;font.OutlineSettings=outline
                        end
                        w:SetFont(font)
                    end
                    w:SetColorAndOpacity(slate(c))
                    pcall(function()w:SetShadowOffset(vector(0,0));w:SetShadowColorAndOpacity(color(0,0,0,0))end)
                    pcall(function() w:SetAutoWrapText(true) end)
                end
                local function text(value,x,y,ww,hh,size,c,z,bold,center,dynamic,right)
                    local w=make("TextBlock",d.Container);w:SetText(value);style(w,size,c,bold)
                    visibility(w,passive);add(w,x,y,ww,hh,z,dynamic)
                    if center then pcall(function() w:SetJustification(1) end)
                    elseif right then pcall(function() w:SetJustification(2) end) end
                    return w
                end
                local edge={{116,72,228},{72,44,154},{38,24,88}}
                local body={{40,20,78},{25,14,54},{12,7,28}}
                local dark={{23,14,48},{15,10,36},{10,6,24}}
                local inputDark={{12,8,32},{9,6,26},{7,5,20}}
                local bright={{170,108,255},{148,84,250},{124,64,236}}
                local purpleLine={{94,60,182},{68,44,142},{46,30,102}}
                local white=color(248,244,255)
                local soft=color(210,200,235)
                local lavender=color(225,216,245)
                local violet=color(184,126,255)
                local violetBright=color(205,165,255)
                local lineColor=color(72,48,134)
                outlined(0,0,W,H,18,edge,body,1,1,10)
                circle(54,54,24,color(168,112,255),4,.30)
                circle(54,54,21.5,color(190,140,255),5,1)
                circle(54,54,19.5,color(96,52,212),6,1)
                circle(54,54,17.2,color(42,23,106),7,1)
                circle(54,54,15,color(24,13,66),7,1)
                line(49.1,45.2,63.1,45.2,4.4,color(10,6,32),8)
                line(63.1,45.2,49.1,62.2,4.4,color(10,6,32),8)
                line(48.1,62.2,62.1,62.2,4.4,color(10,6,32),8)
                line(48,44,62,44,4.0,color(250,247,255),9)
                line(62,44,48,61,4.0,color(242,235,255),9)
                line(47,61,61,61,4.0,color(250,247,255),9)
                text("ZakPubgSkin",90,26,220,32,22,white,9,true,false)
                text("@Zakarya_OP",91,58,180,18,12,violet,8,true,false)
                text("PREMIUM",W-166,37,88,20,12,violet,9,true,true)
                outlined(W-62,30,34,34,9,purpleLine,dark,4,1,1)
                text("×",W-62,35,34,22,15,soft,9,true,true)
                line(30,94,W-30,94,1,lineColor,5)
                if not welcome then
                    text("License Key",28,106,200,22,15,white,9,true,false)
                    circle(W-98,119,2.6,violet,8,1)
                    text("Secure",W-91,109,62,18,12,violet,9,true,false)
                    outlined(28,134,312,42,10,purpleLine,inputDark,4,1,2)
                    rect(44,147,2,16,color(176,116,255),7)
                    d.Input=make("EditableTextBox",d.Container)
                    if type(key)=="string" and key~="" then d.Input:SetText(key) else d.Input:SetText("") end
                    local fg=color(240,232,255,1);local bg=color(0,0,0,0)
                    pcall(function() d.Input.IsPassword=false end)
                    local inputStyle=member(d.Input,"WidgetStyle")
                    if inputStyle then
                        if type(inputStyle)=="table" then local copy={};for k,v in pairs(inputStyle) do copy[k]=v end;inputStyle=copy end
                        local inputFont=member(inputStyle,"Font")
                        if inputFont then
                            if type(inputFont)=="table" then local copy={};for k,v in pairs(inputFont) do copy[k]=v end;inputFont=copy end
                            inputFont.Size=14
                            if fontObject then inputFont.FontObject=fontObject;inputFont.TypefaceFontName="Regular" end
                            inputStyle.Font=inputFont
                        end
                        inputStyle.ForegroundColor=slate(fg);inputStyle.ReadOnlyForegroundColor=slate(fg)
                        for _,name in ipairs({"BackgroundImageNormal","BackgroundImageHovered","BackgroundImageFocused","BackgroundImageReadOnly"}) do
                            local brush=member(inputStyle,name)
                            if brush then
                                if type(brush)=="table" then local copy={};for k,v in pairs(brush) do copy[k]=v end;brush=copy end
                                brush.TintColor=slate(bg);inputStyle[name]=brush
                            end
                        end
                        d.Input.WidgetStyle=inputStyle
                    else
                        local inputFont=member(d.Input,"Font")
                        if inputFont then
                            if type(inputFont)=="table" then local copy={};for k,v in pairs(inputFont) do copy[k]=v end;inputFont=copy end
                            inputFont.Size=14;d.Input.Font=inputFont
                        end
                        d.Input.ForegroundColor=fg;d.Input.BackgroundColor=bg
                    end
                    local setForeground=member(d.Input,"SetForegroundColor")
                    if type(setForeground)=="function" then setForeground(d.Input,fg) end
                    pcall(function() d.Input:SetHintText("Enter your license key") end)
                    visibility(d.Input,enums.Visible);add(d.Input,52,143,254,26,9,true)
                    line(314,149,326,161,1.3,color(170,156,205),8)
                    line(326,149,314,161,1.3,color(170,156,205),8)
                    local clear=make("Button",d.Container);d.Clear=clear
                    pcall(function() clear:SetBackgroundColor(color(255,255,255,0)) end)
                    visibility(clear,enums.Visible);add(clear,306,140,28,30,10,true)
                    local paste=make("Button",d.Container);d.Paste=paste
                    outlined(346,134,116,42,10,purpleLine,bright,4,1,4)
                    pcall(function() paste:SetBackgroundColor(color(255,255,255,0)) end)
                    visibility(paste,enums.Visible);add(paste,348,136,112,38,10,true)
                    local pasteLabel=make("TextBlock",paste);pasteLabel:SetText("PASTE");style(pasteLabel,13,white,true);visibility(pasteLabel,passive)
                    local pasteSlot=paste:AddChild(pasteLabel)
                    pcall(function() pasteSlot:SetHorizontalAlignment(2);pasteSlot:SetVerticalAlignment(2) end)
                    local function clipboardText()
                        local names={"GetClipboardText","ClipboardPaste","GetClipboard","PasteFromClipboard"}
                        local targets={Client,slua,CGame}
                        for i=1,#targets do
                            local target=targets[i]
                            if target~=nil then
                                for j=1,#names do
                                    local fn=member(target,names[j])
                                    if type(fn)=="function" then
                                        local ok,value=pcall(fn,target)
                                        if ok and type(value)=="string" and value:match("%S") then return value end
                                        local ok2,value2=pcall(fn)
                                        if ok2 and type(value2)=="string" and value2:match("%S") then return value2 end
                                    end
                                end
                            end
                        end
                        if type(_G)=="table" then
                            for _,name in ipairs({"GetClipboardText","ClipboardPaste","GetClipboard"}) do
                                local fn=rawget(_G,name)
                                if type(fn)=="function" then
                                    local ok,value=pcall(fn)
                                    if ok and type(value)=="string" and value:match("%S") then return value end
                                end
                            end
                        end
                        return nil
                    end
                    local function setStatus(textValue)
                        if d.Status then
                            pcall(function() d.Status:SetText(textValue) end)
                            d.StatusText=textValue
                        end
                    end
                    d.ClearEvent=clear.OnClicked
                    d.ClearHandle=d.ClearEvent:Add(function()
                        if not d.Visible or d.Busy then return end
                        if d.Input then pcall(function() d.Input:SetText("") end) end
                        setStatus("Enter your license key")
                    end)
                    d.PasteEvent=paste.OnClicked
                    d.PasteHandle=d.PasteEvent:Add(function()
                        if not d.Visible or d.Busy then return end
                        local value=clipboardText()
                        if not value and d.Input then
                            local pasteFn=member(d.Input,"Paste")
                            if type(pasteFn)=="function" then pcall(pasteFn,d.Input) end
                            local okGet,current=pcall(function() return d.Input:GetText() end)
                            if okGet and type(current)=="string" and current:match("%S") then value=current end
                        end
                        if type(value)=="string" then
                            value=value:match("^%s*(.-)%s*$") or ""
                            value=value:gsub("%s+","")
                            if #value>0 and #value<=512 then
                                if d.Input then pcall(function() d.Input:SetText(value) end) end
                                setStatus("Key pasted. Tap SIGN IN.")
                                return
                            end
                        end
                        setStatus("Clipboard empty — paste manually")
                    end)
                    local function iconShield(cx,cy,z)
                        local rows=14
                        local function shape(ox,oy,sw,sh,stops,zz,alpha)
                            for i=0,rows-1 do
                                local t=(i+.5)/rows
                                local half
                                if t<.2 then half=sw*.5*(.55+.45*(t/.2))
                                elseif t<.58 then half=sw*.5
                                else half=sw*.5*math.max(0,1-((t-.58)/.42)^1.4) end
                                if half>.05 then
                                    local c
                                    if type(stops[1])=="number" then c=color(stops[1],stops[2],stops[3],alpha or 1)
                                    else c=sample(stops,t,alpha or 1) end
                                    drawRect(ox-half,oy-sh*.5+t*sh-sh/rows*.5,half*2,sh/rows+.3,c,zz,alpha or 1)
                                end
                            end
                        end
                        shape(cx+1.1,cy+1.2,16.5,18.5,{6,24,24},z+1,1)
                        shape(cx,cy,16,18,{{132,250,198},{40,200,138},{10,124,90}},z+2,1)
                        shape(cx-1.7,cy-1.7,8.8,10.2,{255,255,255},z+3,.20)
                        line(cx-4.2,cy+.4,cx-1.3,cy+3.4,2.2,color(6,74,52),z+3)
                        line(cx-1.3,cy+3.4,cx+4.8,cy-3.2,2.2,color(6,74,52),z+3)
                        line(cx-4.2,cy+.4,cx-1.3,cy+3.4,1.7,color(245,255,250),z+4)
                        line(cx-1.3,cy+3.4,cx+4.8,cy-3.2,1.7,color(245,255,250),z+4)
                    end
                    local function iconBolt(cx,cy,z)
                        local pts={{3.6,-10},{-6.2,0.6},{-1.2,0.6},{-3.8,10},{6.6,-1.6},{1.7,-1.6}}
                        local function poly(ox,oy,th,c,zz)
                            for j=1,#pts do
                                local a=pts[j];local b=pts[(j%#pts)+1]
                                line(cx+ox+a[1],cy+oy+a[2],cx+ox+b[1],cy+oy+b[2],th,c,zz)
                            end
                        end
                        poly(1.1,1.2,5.2,color(74,40,8),z+1)
                        poly(0,0,4.6,color(255,184,40),z+2)
                        poly(0,0,3.0,color(255,214,86),z+3)
                        poly(-.5,-.6,1.4,color(255,246,196),z+4)
                    end
                    local function iconHeadset(cx,cy,z)
                        local function arc(ox,oy,th,c,zz)
                            local q={{-9.4,2.6},{-8.2,-2.4},{-4.8,-7.0},{0,-8.8},{4.8,-7.0},{8.2,-2.4},{9.4,2.6}}
                            for j=1,#q-1 do
                                line(cx+ox+q[j][1],cy+oy+q[j][2],cx+ox+q[j+1][1],cy+oy+q[j+1][2],th,c,zz)
                            end
                        end
                        arc(1.1,1.2,4.4,color(7,20,54),z+1)
                        roundBox(cx-12.1,cy-1.8,5.4,11.2,2.6,{{60,170,255},{26,108,230},{12,76,176}},z+1,1,2)
                        roundBox(cx+6.7,cy-1.8,5.4,11.2,2.6,{{80,190,255},{36,126,244},{14,84,190}},z+1,1,2)
                        arc(0,0,3.6,color(66,174,255),z+2)
                        arc(-.7,-.8,1.3,color(170,230,255),z+3)
                        roundBox(cx-11.0,cy-1.2,4.6,10.0,2.3,{{110,210,255},{48,156,250},{20,96,220}},z+3,1,2)
                        roundBox(cx+6.4,cy-1.2,4.6,10.0,2.3,{{120,216,255},{56,164,252},{24,104,228}},z+3,1,2)
                        line(cx+8.8,cy+9.0,cx+7.0,cy+11.2,1.9,color(12,40,88),z+2)
                        line(cx+7.0,cy+11.2,cx+1.8,cy+11.0,1.9,color(52,144,240),z+4)
                        line(cx+9.0,cy+9.2,cx+7.0,cy+11.0,1.1,color(150,220,255),z+5)
                        roundBox(cx-0.6,cy+9.3,4.8,3.0,1.5,{{140,224,255},{54,162,250},{24,100,220}},z+4,1,1)
                    end
                    local pillY=242
                    local pillW=140
                    local pillXs={28,175,322}
                    local pillLabels={"SAFE","INSTANT","SUPPORT"}
                    for i=1,3 do
                        local x=pillXs[i]
                        outlined(x,pillY,pillW,34,9,purpleLine,dark,4,1,1)
                        if i==1 then
                            iconShield(x+31,pillY+17,6)
                        elseif i==2 then
                            iconBolt(x+31,pillY+17,6)
                        else
                            iconHeadset(x+31,pillY+16.5,6)
                        end
                        text(pillLabels[i],x+48,pillY+7,pillW-56,20,12,white,9,true,false)
                    end
                    outlined(28,188,434,44,10,purpleLine,dark,4,1,1)
                    d.Status=text(status or "Paste your key to continue",46,200,398,22,14,lavender,9,true,false,true)
                else
                    text("SESSION VERIFIED",28,106,220,16,9,violet,9,true,false)
                    d.Title=text("ACCESS GRANTED",28,122,W-56,32,23,white,9,true,false)
                    d.Detail=text("PREMIUM ACTIVE  •  NO KILL LIMIT",28,154,W-56,18,11,soft,8,true,false)
                    outlined(28,178,434,52,11,purpleLine,dark,4,1,1)
                    circle(56,204,9.5,color(118,68,228),6,1)
                    circle(56,204,7,color(27,16,60),7,1)
                    line(56,204,56,199,1.3,violetBright,8)
                    line(56,204,60,206,1.3,violetBright,8)
                    d.KeyTime=text("KEY EXPIRY : --:--:--",82,191,368,26,17,white,9,true,false,true)
                    d.Devices=text("DEVICES : --/--",34,240,200,18,11,soft,8,true,false,true)
                    d.Hint=text("PLAY SMART LIKE A PRO",238,240,218,18,10,violet,8,true,true)
                end
                local button=make("Button",d.Container);d.Button=button
                local by=welcome and 264 or 290
                local bh=welcome and 48 or 52
                local bx=28;local bw=W-56
                outlined(bx,by,bw,bh,12,purpleLine,bright,4,1,4)
                pcall(function() button:SetBackgroundColor(color(255,255,255,0)) end)
                visibility(button,enums.Visible)
                local label=make("TextBlock",button)
                label:SetText(welcome and "CONTINUE  →" or "SIGN IN")
                style(label,welcome and 16 or 18,white,true);visibility(label,passive)
                local labelSlot=button:AddChild(label)
                pcall(function() labelSlot:SetHorizontalAlignment(2);labelSlot:SetVerticalAlignment(2) end)
                add(button,bx+2,by+2,bw-4,bh-4,10,true)
                if not welcome then
                    line(30,H-72,W-30,H-72,1,lineColor,5)
                    text("ZakPubgSkin",28,H-49,94,20,12,soft,8,true,false)
                    local tx,ty=124,H-39
                    circle(tx+1,ty+1.2,12,color(4,12,32),6,.85)
                    roundBox(tx-11.5,ty-11.5,23,23,11.5,{{104,212,255},{36,166,236},{16,112,198}},6,1,3)
                    local plane={{-6.4,.2},{7.2,-6.2},{2.4,6.8},{-1.2,1.4}}
                    local function tline(a,b,th,c,z)
                        line(tx+a[1],ty+a[2],tx+b[1],ty+b[2],th,c,z)
                    end
                    tline(plane[1],plane[2],2.2,color(8,62,124),8)
                    tline(plane[2],plane[3],2.2,color(8,62,124),8)
                    tline(plane[3],plane[4],2.2,color(8,62,124),8)
                    tline(plane[4],plane[1],2.2,color(8,62,124),8)
                    tline(plane[4],{4.8,.3},1.3,color(8,62,124),8)
                    tline(plane[1],plane[2],1.9,color(255,255,255),9)
                    tline(plane[2],plane[3],1.9,color(238,249,255),9)
                    tline(plane[3],plane[4],1.9,color(238,249,255),9)
                    tline(plane[4],plane[1],1.9,color(255,255,255),9)
                    tline(plane[4],{4.8,.3},1.1,color(214,240,255),9)
                    outlined(W-128,H-56,100,34,9,purpleLine,bright,4,1,3)
                    text("GET KEY  ›",W-128,H-48,100,18,11,white,9,true,true)
                end
                d.Event=button.OnClicked
                d.Handle=d.Event:Add(function()
                    if not d.Visible or d.Busy then return end
                    if welcome then
                        destroy(d);d.Dismissed=true
                        local l=_G.LunarLoginRuntime
                        if l then
                            l.WelcomeDismissed=true
                            if l.WelcomeUI==d then l.WelcomeUI=nil end
                        end
                        return
                    end
                    local okRead,k=pcall(function() return d.Input:GetText() end)
                    if not okRead or type(k)~="string" then return end
                    k=k:match("^%s*(.-)%s*$")
                    if #k==0 or #k>512 then d.Status:SetText("Paste a valid key");return end
                    if d.Submit then d.Submit(k) end
                end)
                renderArt()
                local slot=p:AddChildToCanvas(d.Container);slot:SetAutoSize(false);slot:SetSize(vector(W,H));slot:SetZOrder(9200)
                local anchors=slot:GetAnchors();anchors.Minimum=vector(.5,.5);anchors.Maximum=vector(.5,.5)
                slot:SetAnchors(anchors);slot:SetAlignment(vector(.5,.5));slot:SetPosition(vector(0,0))
                d.Container:SetRenderTransformPivot(vector(.5,.5));d.Container:SetRenderScale(vector(scale,scale))
                visibility(d.Container,passive)
            end)
            if not ok then UI.LastBuildError=tostring(buildError);destroy(d);return nil,"UI_BUILD_UNAVAILABLE" end
            UI.LastBuildError=nil
            d.Visible=true;return d
        end
        _G.LunarUIAssetCache=nil
        local existing=_G.LunarLoginRuntime
        if existing and existing.UIFactory and existing.UIFactory.Version~=UI.Version
        and existing.Scope==VIPLicenseCore.Primitives.md5(VIPLicenseConfig.url.."\0"..VIPLicenseConfig.game.."\0"..VIPLicenseConfig.secret) then
            local visibleWelcome=existing.WelcomeUI and existing.WelcomeUI.Visible
            if existing.DestroyUI then existing.DestroyUI() end
            existing.UIFactory.Build=UI.Build;existing.UIFactory.Version=UI.Version
            if visibleWelcome then existing.WelcomeShown=false end
            existing.NeedsUpdate=true
        end
        local function hex(s) return (s:gsub('.',function(c) return string.format('%02x',string.byte(c)) end)) end
        local function unhex(s)
            if type(s)~="string" or #s>1024 or #s%2~=0 or s:find('[^%x]') then return nil end
            return (s:gsub('..',function(v) return string.char(tonumber(v,16)) end))
        end
        local current=_G.LunarLoginRuntime
        local expectedScope=VIPLicenseCore.Primitives.md5(VIPLicenseConfig.url.."\0"..VIPLicenseConfig.game.."\0"..VIPLicenseConfig.secret)
        if not current or current.Scope~=expectedScope then
            if current and current.DestroyUI then current.DestroyUI() end
            local L={Authorized=false,Pending=false,NeedsUpdate=true,WelcomeShown=false,
                WelcomeDismissed=false,Key="",Seed="",Scope=expectedScope,StorageVersion=1,
                Status="Paste your key to continue",StoredExpiresAt=nil,StoredDevicesUsed=nil,StoredDevicesMax=nil,LeaseKey="",
                AutoTried=false,WelcomeClock=nil,Diagnostics={HTTP=0,DeviceReads=0}}
            _G.LunarLoginRuntime=L
            L.UIFactory=UI
            local paths=g_vipserver_ESPSettingsPaths()
            for i,path in ipairs(paths) do paths[i]=path:gsub("VIP_SERVER_UMG_ESP_settings.lua$","VIP_SERVER_LOGIN_V7_settings.lua") end
            local function loginPath(featurePath)
                if type(featurePath)~="string" then return nil end
                local prefix=featurePath:match("^(.*[/\\])[^/\\]+$")
                return (prefix or "").."VIP_SERVER_LOGIN_V7_settings.lua"
            end
            local function identityPath(path)
                return path:gsub("VIP_SERVER_LOGIN_V7_settings%.lua$","VIP_SERVER_DEVICE_V1_settings.lua")
            end
            local function digest(key,seed)
                return VIPLicenseCore.Primitives.md5("LUNAR-DEVICE-1\0"..L.Scope.."\0"..key.."\0"..seed)
            end
            local function leaseDigest(key,seed,expiresAt,used,max)
                local function num(n) return type(n)=="number" and string.format("%.0f",math.floor(n)) or "" end
                return VIPLicenseCore.Primitives.md5("LUNAR-LEASE-1\0"..L.Scope.."\0"..key.."\0"..seed
                .."\0"..num(expiresAt).."\0"..num(used).."\0"..num(max))
            end
            local function readRecord(path,identity)
                if not (io and type(io.open)=="function") then return nil,"unreadable" end
                local ok,file,reason,code=pcall(io.open,path,"r")
                if not ok then return nil,"unreadable" end
                if not file then
                    local text=type(reason)=="string" and reason:lower() or ""
                    if reason==nil or code==2 or text:find("no such file",1,true)
                    or text:find("not found",1,true) or text:find("does not exist",1,true) then
                        return nil,"missing"
                    end
                    return nil,"unreadable"
                end
                local good,data=pcall(function() return file:read(4097) end)
                pcall(function() file:close() end)
                if not good or type(data)~="string" then return nil,"unreadable" end
                if #data>4096 then return nil,"invalid" end
                local scope=data:match('%f[%w_]Scope%s*=%s*"([%x]+)"')
                if scope and scope~=L.Scope then return nil,"other_scope" end
                if scope~=L.Scope then return nil,"invalid" end
                local key=unhex(data:match('%f[%w_]KeyHex%s*=%s*"([^"]*)"'))
                local seed=unhex(data:match('%f[%w_]SeedHex%s*=%s*"([^"]*)"'))
                if key==nil or seed==nil or #seed==0 or #seed>512 then return nil,"invalid" end
                local check=data:match('%f[%w_]Check%s*=%s*"([%x]+)"')
                local version=data:match('%f[%w_]Version%s*=%s*(%d+)')
                if identity or check or version then
                    if version~="1" or check~=digest(key,seed) then return nil,"invalid" end
                end
                local expRaw=data:match('%f[%w_]ExpiresAt%s*=%s*(%-?%d+)')
                local usedRaw=data:match('%f[%w_]DevicesUsed%s*=%s*(%-?%d+)')
                local maxRaw=data:match('%f[%w_]DevicesMax%s*=%s*(%-?%d+)')
                local leaseCheck=data:match('%f[%w_]LeaseCheck%s*=%s*"([%x]+)"')
                local expiresAt=expRaw and tonumber(expRaw) or nil
                local devicesUsed=usedRaw and tonumber(usedRaw) or nil
                local devicesMax=maxRaw and tonumber(maxRaw) or nil
                if expiresAt or leaseCheck then
                    if not expiresAt or not leaseCheck
                    or leaseCheck~=leaseDigest(key,seed,expiresAt,devicesUsed,devicesMax) then
                        return nil,"invalid"
                    end
                end
                return {Key=key,Seed=seed,Path=path,Identity=identity,Checked=version=="1",
                    ExpiresAt=expiresAt,DevicesUsed=devicesUsed,DevicesMax=devicesMax},"valid"
            end
            local function candidates()
                local list,seen={},{}
                local function add(path)
                    if type(path)=="string" and not seen[path] then seen[path]=true;list[#list+1]=path end
                end
                add(L.Path);add(L.PreferredPath)
                for _,path in ipairs(paths) do add(path) end
                return list
            end
            local function plainKeyPaths()
                local list,seen={},{}
                local function add(path)
                    if type(path)=="string" and not seen[path] then seen[path]=true;list[#list+1]=path end
                end
                for _,path in ipairs(paths) do
                    local prefix=type(path)=="string" and path:match("^(.*[/\\])[^/\\]+$")
                    if prefix then add(prefix.."VIP_SERVER_KEY_V1.txt") end
                end
                add("VIP_SERVER_KEY_V1.txt")
                return list
            end
            L.LoadPlainKey=function()
                if not (io and type(io.open)=="function") then return "" end
                for _,path in ipairs(plainKeyPaths()) do
                    local ok,file=pcall(io.open,path,"r")
                    if ok and file then
                        local good,data=pcall(function() return file:read(1024) end)
                        pcall(function() file:close() end)
                        if good and type(data)=="string" then
                            data=data:match("^%s*(.-)%s*$") or ""
                            if #data>0 and #data<=512 then return data end
                        end
                    end
                end
                return ""
            end
            L.SavePlainKey=function(key)
                key=type(key)=="string" and key:match("^%s*(.-)%s*$") or ""
                if key=="" or not (io and type(io.open)=="function") then return false end
                local wrote=false
                for _,path in ipairs(plainKeyPaths()) do
                    local ok=g_vipserver_ESPWriteSettings(path,key)
                    if ok then wrote=true end
                end
                return wrote
            end
            local function recover()
                if L.IdentityPinned then return true end
                local identities,legacy,issues={},{},{}
                local function collect(base,path,identity)
                    local record,state=readRecord(path,identity)
                    if record then
                        record.Base=base
                        local list=identity and identities or legacy;list[#list+1]=record
                    elseif state=="invalid" or (state=="unreadable" and base==L.PreferredPath) then
                        issues[#issues+1]=state
                    end
                end
                for _,base in ipairs(candidates()) do
                    local device=identityPath(base)
                    collect(base,device,true);collect(base,device..".bak",true)
                    collect(base,base,false);collect(base,base..".bak",false)
                end
                local list=#identities>0 and identities or legacy
                local first=list[1]
                if first then
                    for _,record in ipairs(list) do
                        if record.Seed~=first.Seed then
                            L.IdentityError="DEVICE_CACHE_CONFLICT";L.Diagnostics.Identity="conflict";return false
                        end
                    end
                    L.Seed=first.Seed;L.Key=first.Key;L.Path=first.Base
                    if L.Key=="" then
                        for _,record in ipairs(list) do
                            if record.Key~="" then L.Key=record.Key;break end
                        end
                    end
                    if L.Key=="" then
                        for _,record in ipairs(legacy) do
                            if record.Seed==L.Seed and record.Key~="" then L.Key=record.Key;break end
                        end
                    end
                    if L.Key=="" and type(L.LoadPlainKey)=="function" then
                        L.Key=L.LoadPlainKey() or ""
                    end
                    local leaseRecord=nil
                    if L.Key~="" then
                        for _,record in ipairs(list) do
                            if record.Key==L.Key and record.ExpiresAt then leaseRecord=record;break end
                        end
                    end
                    if leaseRecord then
                        L.StoredExpiresAt=leaseRecord.ExpiresAt
                        L.StoredDevicesUsed=leaseRecord.DevicesUsed
                        L.StoredDevicesMax=leaseRecord.DevicesMax
                        L.LeaseKey=L.Key
                    else
                        L.StoredExpiresAt=nil;L.StoredDevicesUsed=nil;L.StoredDevicesMax=nil;L.LeaseKey=""
                    end
                    L.IdentityPinned=true;L.IdentityPersisted=true;L.HasIdentityRecord=first.Identity
                    L.IdentityError=nil;L.Dirty=true
                    L.Diagnostics.Identity=first.Identity and "restored" or "legacy_migration"
                    return true
                end
                if #issues>0 then
                    local plain=type(L.LoadPlainKey)=="function" and L.LoadPlainKey() or ""
                    if plain~="" then L.Key=plain;L.IdentityError=nil;L.Diagnostics.Identity="plain_key_recovery";return true end
                    L.IdentityError="DEVICE_CACHE_RECOVERY_REQUIRED";L.Diagnostics.Identity="recovery_required";return false
                end
                L.IdentityError=nil;L.Diagnostics.Identity="new_install"
                if L.Key=="" and type(L.LoadPlainKey)=="function" then L.Key=L.LoadPlainKey() or "" end
                return true
            end
            local function payload(key,seed,lease)
                local extra=""
                if lease and type(lease.expiresAt)=="number" then
                    local e=math.floor(lease.expiresAt)
                    local u=type(lease.used)=="number" and math.floor(lease.used) or nil
                    local m=type(lease.max)=="number" and math.floor(lease.max) or nil
                    extra=', ExpiresAt = '..string.format("%.0f",e)
                    if u then extra=extra..', DevicesUsed = '..string.format("%.0f",u) end
                    if m then extra=extra..', DevicesMax = '..string.format("%.0f",m) end
                    extra=extra..', LeaseCheck = "'..leaseDigest(key,seed,e,u,m)..'"'
                end
                return 'return { Version = 1, Scope = "'..L.Scope..'", KeyHex = "'..hex(key)
                ..'", SeedHex = "'..hex(seed)..'", Check = "'..digest(key,seed)..'"'..extra..' }'
            end
            local function verifiedWrite(path,identity,key,seed,data,lease)
                local current,state=readRecord(path,identity)
                local function sameLease(rec)
                    if not rec then return false end
                    local e=lease and type(lease.expiresAt)=="number" and math.floor(lease.expiresAt) or nil
                    local u=lease and type(lease.used)=="number" and math.floor(lease.used) or nil
                    local m=lease and type(lease.max)=="number" and math.floor(lease.max) or nil
                    return rec.ExpiresAt==e and rec.DevicesUsed==u and rec.DevicesMax==m
                end
                if current and current.Checked and current.Seed==seed and current.Key==key
                and sameLease(current) then return true end
                if state=="unreadable" or state=="other_scope" then return false end
                if current and current.Seed~=seed and (identity or not L.HasIdentityRecord) then return false end
                local ok=g_vipserver_ESPWriteSettings(path,data)
                if not ok then return false end
                local result=readRecord(path,identity)
                return result~=nil and result.Checked and result.Seed==seed and result.Key==key
                and sameLease(result)
            end
            L.Save=function()
                if L.Seed=="" or L.IdentityError then return false end
                local key=L.AttemptKey or L.Key
                local lease=nil
                if type(L.StoredExpiresAt)=="number" and L.LeaseKey==key then
                    lease={expiresAt=L.StoredExpiresAt,used=L.StoredDevicesUsed,max=L.StoredDevicesMax}
                end
                local data=payload(key,L.Seed,lease)
                local preferred=candidates()
                for _,base in ipairs(preferred) do
                    local device=identityPath(base)
                    local old,oldState=readRecord(base,false)
                    local current,currentState=readRecord(device,true)
                    if oldState~="unreadable" and currentState~="unreadable"
                    and oldState~="other_scope" and currentState~="other_scope"
                    and (not old or old.Seed==L.Seed or L.HasIdentityRecord)
                    and (not current or current.Seed==L.Seed) then
                        local a=verifiedWrite(device,true,key,L.Seed,data,lease)
                        local b=verifiedWrite(device..".bak",true,key,L.Seed,data,lease)
                        local c=verifiedWrite(base,false,key,L.Seed,data,lease)
                        local d=verifiedWrite(base..".bak",false,key,L.Seed,data,lease)
                        if (a or b) and ((a and b) or c or d) then
                            L.Path=base;L.Key=key;L.IdentityPinned=true;L.IdentityPersisted=true;L.HasIdentityRecord=true
                            L.IdentityError=nil;L.Dirty=not (a and b and c and d)
                            L.SaveRetryAt=L.Dirty and (os.time()+30) or nil
                            L.SaveError=L.Dirty and "Device backup repair pending" or nil
                            L.Diagnostics.Identity=L.Dirty and "backup_pending" or "saved"
                            return true
                        end
                    end
                end
                L.Dirty=true;L.SaveRetryAt=os.time()+30
                L.SaveError="Device cache could not be verified";L.Diagnostics.Identity="save_failed"
                return false
            end
            L.BindSettingsPath=function(featurePath)
                L.PreferredPath=loginPath(featurePath)
                if not L.IdentityPinned then recover() end
                if L.Seed~="" and not L.IdentityError and (L.Dirty or not L.IdentityPersisted) then L.Save() end
            end
            L.EnsureIdentity=function()
                if not L.IdentityPinned then
                    L.Seed=""
                    assert(recover(),L.IdentityError or "DEVICE_CACHE_RECOVERY_REQUIRED")
                end
                if L.Seed=="" then
                    L.Diagnostics.DeviceReads=L.Diagnostics.DeviceReads+1
                    local id=Client.GetPhoneDeviceID()
                    assert(type(id)=="string" and #id>0 and #id<=512,"DEVICE_ID_UNAVAILABLE")
                    L.Seed=id
                end
                local saved=L.Save()
                assert(saved or L.IdentityPersisted,"DEVICE_CACHE_SAVE_FAILED")
            end
            recover()
            L.DestroyUI=function()
                destroy(L.LoginUI);destroy(L.WelcomeUI)
                L.LoginUI=nil;L.WelcomeUI=nil;L.WelcomeShown=false;L.WelcomeClock=nil;L.NeedsUpdate=true
            end
            local function wake()
                local f=_G.LunarFeatures;if f and f.Wake and not f.Token.Stopped then f.Wake() end
            end
            local function formatRemaining(seconds)
                if type(seconds)~="number" or seconds~=seconds then return "--:--:--" end
                if seconds<=0 then return "EXPIRED" end
                seconds=math.floor(seconds)
                local days=math.floor(seconds/86400)
                local hours=math.floor((seconds%86400)/3600)
                local mins=math.floor((seconds%3600)/60)
                local secs=seconds%60
                if days>0 then return string.format("%dd %02d:%02d:%02d",days,hours,mins,secs) end
                return string.format("%02d:%02d:%02d",hours,mins,secs)
            end
            local function formatDevices(used,max)
                local function count(n)
                    if type(n)=="number" and n==n and n>=0 and n<1e9 then return math.floor(n) end
                    return nil
                end
                local u,m=count(used),count(max)
                if not u and m then u=1 end
                return (u and tostring(u) or "--").."/"..(m and tostring(m) or "--")
            end
            local function refreshWelcome()
                local d=L.WelcomeUI
                if not d or not valid(d.Container) then return end
                local state=nil
                if L.Auth and type(L.Auth.GetState)=="function" then
                    local ok,s=pcall(L.Auth.GetState)
                    if ok and type(s)=="table" then state=s end
                end
                if not state then return end
                local target=tonumber(state.expiresAt) or tonumber(state.sessionExpiresAt)
                local timeText="KEY EXPIRY : "..(target and formatRemaining(target-os.time()) or "--:--:--")
                if d.KeyTime and d.KeyTimeText~=timeText then
                    local ok=pcall(function() d.KeyTime:SetText(timeText) end)
                    if ok then d.KeyTimeText=timeText end
                end
                local devText="DEVICES : "..formatDevices(state.devicesUsed,state.devicesMax)
                if d.Devices and d.DevicesText~=devText then
                    local ok=pcall(function() d.Devices:SetText(devText) end)
                    if ok then d.DevicesText=devText end
                end
            end
            L.Core=VIPLicenseCore
            L.Auth=VIPLicenseCore.new(VIPLicenseConfig,{
                clock=function() local t=os.time();return t,L.Scope end,
                wall=function() return os.time() end,
                serial=function(key)
                    L.EnsureIdentity()
                    return VIPLicenseCore.Primitives.name_uuid('VIP-SERVER-V1\0'..key..'\0'..L.Seed)
                end,
                decode=function(raw) local json=require("common.json_util");return json.decode(raw) end,
                post=function(url,headers,body,callback,timeout)
                    local http=ModuleManager.GetModule(ModuleManager.CommonModuleConfig.http_manager)
                    L.Diagnostics.HTTP=L.Diagnostics.HTTP+1
                    return http:Post(url,headers,body,nil,callback,timeout)
                end,
                status=function(message,phase)
                    L.Status=message;L.Pending=phase=="pending"
                    if phase=="active" then
                        L.Authorized=true;L.Key=L.AttemptKey or L.Key
                        local st=nil
                        if L.Auth and type(L.Auth.GetState)=="function" then
                            local ok,s=pcall(L.Auth.GetState);if ok then st=s end
                        end
                        if st then
                            L.StoredExpiresAt=st.expiresAt
                            L.StoredDevicesUsed=st.devicesUsed
                            L.StoredDevicesMax=st.devicesMax
                        end
                        L.LeaseKey=L.Key
                        L.Save()
                        if type(L.SavePlainKey)=="function" then pcall(L.SavePlainKey,L.Key) end
                        if _G.g_vipserver_LoadExtraSettings then pcall(_G.g_vipserver_LoadExtraSettings) end
                        destroy(L.LoginUI);L.LoginUI=nil
                        if L.WelcomeUI then destroy(L.WelcomeUI);L.WelcomeUI=nil end
                        L.WelcomeShown=false;L.WelcomeDismissed=false;L.WelcomeClock=nil
                    else
                        L.Authorized=false
                        if phase=="expired" then
                            if L.WelcomeUI then destroy(L.WelcomeUI);L.WelcomeUI=nil end
                            L.WelcomeShown=false;L.WelcomeClock=nil
                        elseif phase~="pending" then
                            L.StoredExpiresAt=nil;L.StoredDevicesUsed=nil;L.StoredDevicesMax=nil;L.LeaseKey=""
                            if L.Seed~="" and not L.IdentityError then pcall(L.Save) end
                            if L.WelcomeUI then destroy(L.WelcomeUI);L.WelcomeUI=nil end
                            L.WelcomeShown=false;L.WelcomeClock=nil
                        end
                    end
                    L.NeedsUpdate=true
                    local d=L.LoginUI
                    if d then
                        if d.StatusText~=message then d.Status:SetText(message);d.StatusText=message end
                        if d.Busy~=L.Pending then
                            d.Busy=L.Pending
                            pcall(function() d.Input:SetIsEnabled(not L.Pending);d.Button:SetIsEnabled(not L.Pending) end)
                        end
                    end
                    wake()
                end
            })
            if L.StoredExpiresAt and L.Key~="" then
                local restored=L.Auth.Restore(L.StoredExpiresAt,L.StoredDevicesUsed,L.StoredDevicesMax,L.Key)
                L.AutoTried=true
                L.Authorized=restored
                if not restored then L.Status="Key expired. Paste a new key." end
            else
                L.Authorized=L.Auth.IsAuthorized()
            end
            L.Login=function(key)
                local trimmed=type(key)=="string" and key:match("^%s*(.-)%s*$") or ""
                if #trimmed==0 or #trimmed>512 then return false end
                L.AutoTried=true
                L.AttemptKey=trimmed
                L.StoredExpiresAt=nil;L.StoredDevicesUsed=nil;L.StoredDevicesMax=nil
                L.LeaseKey=trimmed
                L.Key=trimmed
                if L.WelcomeUI then destroy(L.WelcomeUI);L.WelcomeUI=nil end
                L.WelcomeShown=false;L.WelcomeDismissed=false;L.WelcomeClock=nil
                L.Authorized=false;L.Pending=false
                if type(L.SavePlainKey)=="function" then pcall(L.SavePlainKey,L.AttemptKey) end
                if L.Seed~="" and not L.IdentityError then pcall(L.Save) end
                L.NeedsUpdate=true
                local ok,result=pcall(L.Auth.Login,L.AttemptKey)
                if not ok then L.Status="Login could not start";L.Pending=false;L.NeedsUpdate=true;wake();return false end
                return result
            end
            L.Logout=function()
                L.AttemptKey=nil
                L.StoredExpiresAt=nil;L.StoredDevicesUsed=nil;L.StoredDevicesMax=nil;L.LeaseKey=""
                L.Auth.Logout();L.Authorized=false;L.DestroyUI()
                if L.Seed~="" and not L.IdentityError then pcall(L.Save) end
                L.NeedsUpdate=true;wake()
            end
            L.Update=function()
                if L.Pending then L.Auth.Tick() end
                if L.Dirty and (not L.SaveRetryAt or os.time()>=L.SaveRetryAt or os.time()<L.SaveRetryAt-30) then L.Save() end
                if L.Authorized then
                    local state=nil
                    local ok,s=pcall(L.Auth.GetState)
                    if ok and type(s)=="table" then state=s end
                    if state and state.authorized==false then
                        L.Authorized=false
                    else
                        if L.WelcomeUI and not valid(L.WelcomeUI.Container) then
                            L.WelcomeUI=nil
                            if not L.WelcomeDismissed then L.WelcomeShown=false end
                        end
                        if not L.WelcomeShown and not L.WelcomeDismissed then
                            local d=UI.Build("welcome")
                            if d then L.WelcomeUI=d;L.WelcomeShown=true;L.WelcomeClock=nil end
                        end
                        if L.WelcomeUI then refreshWelcome() end
                        L.NeedsUpdate=true
                        return
                    end
                end
                local p=parent()
                if not L.Pending and not L.AutoTried and type(L.Key)=="string" and L.Key~="" then
                    L.AutoTried=true
                    L.Login(L.Key)
                end
                if L.LoginUI and (not valid(L.LoginUI.Container) or p~=L.LoginUI.Parent) then destroy(L.LoginUI);L.LoginUI=nil end
                if not L.LoginUI then
                    local d=UI.Build("login",L.Key,L.Status,L.Login)
                    if d then
                        d.Busy=L.Pending;d.StatusText=L.Status;L.LoginUI=d
                        pcall(function() d.Input:SetIsEnabled(not L.Pending);d.Button:SetIsEnabled(not L.Pending) end)
                    end
                end
                L.NeedsUpdate=true
            end
        end
        _G.VIPLicenseLogin=function(key) return _G.LunarLoginRuntime.Login(key) end
        _G.VIPLicenseLogout=function() return _G.LunarLoginRuntime.Logout() end
        _G.VIPLicenseStatus=function()
            local l=_G.LunarLoginRuntime
            return {authorized=l.Authorized,pending=l.Pending,message=l.Status,
                periodicRecheck=false,expiryCheckPolicy="login_only",saveOK=not l.Dirty,identityState=l.Diagnostics.Identity}
        end
    end
    do
        -- The old on-screen "KEY EXPIRY" overlay is intentionally disabled.
        -- Expiry is now shown inside the post-login welcome popup only.
        local previous = _G.g_vipserver_OverlayRuntime
        local function dropParts(parts, fallback)
            local removed = false
            if type(parts) == "table" then
                for i = 1, #parts do
                    local w = parts[i]
                    if w ~= nil then pcall(function() w:RemoveFromParent() end); removed = true end
                end
            end
            if not removed and fallback ~= nil and type(fallback) ~= "table" then
                pcall(function() fallback:RemoveFromParent() end)
            end
        end
        if type(previous) == "table" then
            if previous.Container then pcall(function() previous.Container:RemoveFromParent() end) end
            if previous.NameText then pcall(function() previous.NameText:RemoveFromParent() end) end
            if previous.ExpiryText then pcall(function() previous.ExpiryText:RemoveFromParent() end) end
            dropParts(previous.NameIconParts, previous.NameIcon)
            dropParts(previous.ExpiryIconParts, previous.ExpiryIcon)
        end
        local O = {Disabled = true}
        _G.g_vipserver_OverlayRuntime = O
        _G.__VIPOverlayToken = O
        function _G.g_vipserver_OverlayTick()
            if _G.__VIPOverlayToken ~= O then return false end
            return false
        end
    end
    local g_vipserver_EnsureHackMenu
    do
        local VERSION = "LunarSettings.V9.23.FPS144"
        local function runtime()
            local state = _G.LunarNativeSettingsRuntime
            if type(state) ~= "table" then state = {}; _G.LunarNativeSettingsRuntime = state end
            return state
        end
        local function member(object, key)
            if object == nil then return nil end
            local ok, value = pcall(function() return object[key] end)
            if ok then return value end
        end
        local function loadTable(name)
            local ok, value = pcall(require, name)
            if not ok then
                if package and package.loaded and type(package.loaded[name]) ~= "table" then
                    package.loaded[name] = nil
                end
                error(name .. ": " .. tostring(value), 0)
            end
            assert(type(value) == "table", name .. ": SETTINGS_MODULE_NOT_READY")
            return value
        end
        local function register(catalog, page)
            if type(catalog) ~= "table" or type(page) ~= "table" then return false end
            local found = false
            for i = #catalog, 1, -1 do
                local entry = catalog[i]
                if type(entry) == "table" and entry.Key == "HackMenu" then
                    if found then table.remove(catalog, i) else catalog[i] = page; found = true end
                end
            end
            if not found then table.insert(catalog, 1, page) end
            return true
        end
        local function looksLikeCatalog(value, allowEmpty)
            if type(value) ~= "table" then return false end
            local first = value[1]
            if type(first) == "table" and first.Key ~= nil then return true end
            return allowEmpty and next(value) == nil
        end
        local function isMainSettings(config)
            local key
            if type(config) == "string" then key = config
            else
                key = member(config, "keyName") or member(config, "KeyName")
                or member(config, "key") or member(config, "Key")
            end
            if key == nil then return false end
            local lower = string.lower(tostring(key))
            return lower:find("setting_main", 1, true) ~= nil
            and lower:find("custom", 1, true) == nil
        end
        local function injectShowCatalog(manager, config, args, count)
            local actual, first = config, 1
            if config == manager then actual, first = args[1], 2 end
            if not isMainSettings(actual) then return end
            local state = runtime()
            if not state.Page then return end
            state.LastShowUIInjected = false
            for i = first, count do
                if looksLikeCatalog(args[i], false) then
                    state.LastShowUIInjected = register(args[i], state.Page)
                    state.LastShowUICatalogIndex = i
                    break
                end
            end
            if not state.LastShowUIInjected and looksLikeCatalog(args[first], true) then
                state.LastShowUIInjected = register(args[first], state.Page)
                state.LastShowUICatalogIndex = first
            end
        end
        local function installManagers(state)
            local managers = {}
            local function add(manager)
                if manager == nil then return end
                for _, current in ipairs(managers) do if current == manager then return end end
                managers[#managers + 1] = manager
            end
            add(_G.UIManager)
            local ok, loaded = pcall(loadTable, "client.slua_ui_framework.manager")
            if ok then add(loaded); state.ManagerModuleError = nil
            else state.ManagerModuleError = tostring(loaded) end
            local count = 0
            for _, manager in ipairs(managers) do
                local show = member(manager, "ShowUI")
                if type(show) == "function" then
                    local record = member(manager, "__LunarSettingsUIHook")
                    if type(record) ~= "table" or record.Version ~= VERSION or record.Wrapper ~= show then
                        record = {Version = VERSION, Original = show}
                        record.Wrapper = function(config, ...)
                            local current = runtime()
                            if not current.Initializing and type(current.Ensure) == "function" then
                                pcall(current.Ensure)
                            end
                            local args, n = {...}, select('#', ...)
                            injectShowCatalog(manager, config, args, n)
                            return record.Original(config, (table.unpack or unpack)(args, 1, n))
                        end
                        manager.ShowUI = record.Wrapper
                        manager.__LunarSettingsUIHook = record
                    end
                    count = count + 1
                end
            end
            state.Managers = managers
            state.HookCount = count
            state.HookInstalled = count > 0
            return state.HookInstalled
        end
        local function restoreAliases(state, aliases)
            for _, manager in ipairs(state.Managers or {}) do
                local config = member(manager, "UI_Config")
                if config then
                    for _, key in ipairs({"Switcher", "Slider"}) do
                        if type(aliases[key]) ~= "table" then
                            local value = member(config, "Setting_Option_" .. key)
                            if type(value) == "table" then aliases[key] = value end
                        end
                    end
                end
            end
        end
        local function syncModeCatalogs(state)
            local names = {"GameLua.Mod.BaseMod.Client.Config.SettingCatalog",
                "GameLua.Mod.D350.Client.Config.SettingCatalog",
                "GameLua.Mod.PlanPH.Client.Config.SettingCatalog"}
            for i, name in ipairs(names) do
                local catalog = package and package.loaded and package.loaded[name]
                if type(catalog) ~= "table" and i == 1 then
                    local ok, value = pcall(loadTable, name)
                    if ok then catalog = value; state.ModeCatalogError = nil
                    else state.ModeCatalogError = tostring(value) end
                end
                if type(catalog) == "table" then register(catalog, state.Page) end
            end
        end
        local function buildPage(F, AliasMap, sliderReady)
            local function featureState() return _G.LunarFeatures end
            local function value(c,v) if v==nil then return c end return v end
            local function espAll(version)
                return {Key="LunarV"..version.."_All",UI=AliasMap.Switcher,Text="All ESP (V"..version.." master)",
                    LunarBulk=true,
                    SwitcherText={"All On","All Off"},
                    EventType=F.ESPSettingsEventType,EventID=F.ESPSettingsEventID,
                    GetFunc=function() return featureState().GetESPAll(version) end,
                    SetFunc=function(c,v) return featureState().SetESPAll(version,value(c,v)) end}
            end
            local function espSwitch(version,key,label)
                return {Key=version==1 and ("LunarV1_"..key) or ("VIPServerESP_"..key),
                    UI=AliasMap.Switcher,Text=label,
                    EventType=F.ESPSettingsEventType,EventID=F.ESPSettingsEventID,
                    GetFunc=function()
                        local options=version==1 and _G.g_Botmater_ESPOptions or _G.g_vipserver_ESPOptions
                        return options[key]==true
                    end,
                    SetFunc=function(c,v) return featureState().SetESP(version,key,value(c,v)) end}
            end
            local V1={espAll(1)}
            for _,entry in ipairs({{"Name","ESP Name (enemy name)"},{"Line","ESP Line (line to enemy)"},{"Health","ESP Health (HP bar)"},{"Distance","ESP Distance (meter)"},{"EnemyCounter","ESP Counter (enemy count)"}}) do
                V1[#V1+1]=espSwitch(1,entry[1],entry[2])
            end
            local V2={espAll(2),
                espSwitch(2,"Name","ESP Name"),espSwitch(2,"Line","ESP Line"),espSwitch(2,"Box","ESP Box (2D box)"),
                espSwitch(2,"Health","ESP Health"),espSwitch(2,"Distance","ESP Distance"),espSwitch(2,"Skeleton","ESP Skeleton"),espSwitch(2,"Counter","ESP Counter")}
            local Other={
                {Key="LunarWall",UI=AliasMap.Switcher,Text="✦ WALL HACK  (Master)",ExpandIndex=0,EventType=F.ESPSettingsEventType,EventID=3,GetFunc=function() return featureState().Settings.WallEnabled end,
                    SetFunc=function(c,v) featureState().SetWall(value(c,v));return true end},
                {Key="LunarIpad",UI=AliasMap.Switcher,Text="✦ iPad View  (3-finger gyro)",ExpandIndex=0,GetFunc=function() return _G.MWConfig.IpadView end,
                    SetFunc=function(c,v) featureState().SetIpad(value(c,v));return true end},
            }
            local function rangeItem(key,label,lo,hi,parent,get,set)
                return {Key=key,UI=AliasMap.Slider,Text=label,Min=lo,Max=hi,ExpandHandle=parent,
                    GetFunc=function() return get() end,
                    SetFunc=function(c,v)
                        local v2=value(c,v)
                        if type(set)=="function" then set(v2) else featureState()[set](v2) end
                        featureState().Save(true)
                        return true
                end}
            end
            if sliderReady then
                table.insert(Other,3,rangeItem("LunarIpadFOV","iPad FOV",90,120,"LunarIpad",
                function() return featureState().Settings.IpadFOV end,"SetIpadFOV"))
            end
            table.insert(Other,1,{Key="LunarUnlockFPS",UI=AliasMap.Switcher,Text="✦ Unlock 144 FPS",ExpandIndex=0,
                GetFunc=function() return featureState().Settings.UnlockFPS==true end,
                SetFunc=function(c,v) featureState().SetUnlockFPS(value(c,v));return true end})
            Other[#Other+1]={Key="LunarEspMaster",UI=AliasMap.Switcher,Text="✦ ESP MASTER  (Master)",ExpandIndex=0,
                GetFunc=function() return _G.g_vipserver_VIPShotESP.Enabled==true end,
                SetFunc=function(c,v)
                    local on=(value(c,v)==true or value(c,v)==1)
                    _G.g_vipserver_VIPShotESP.Enabled=on
                    if _G.g_Botmater_VIPShotESP then _G.g_Botmater_VIPShotESP.Enabled=on end
                    if on and featureState().Wake then featureState().Wake() end
                    if featureState().MarkDirty then pcall(featureState().MarkDirty,true) end
                    return true
            end}
            if sliderReady then
                Other[#Other+1]=rangeItem("LunarEspRange","ESP Distance (m)",400,1000,"LunarEspMaster",
                function() return featureState().Settings.EspRange end,"SetEspRange")
                Other[#Other+1]=rangeItem("LunarEspTargets","ESP Max Targets",5,64,"LunarEspMaster",
                function() return featureState().Settings.EspMaxTargets end,"SetEspMaxTargets")
            end
            local names={"Pink","White","Cyan","Green","Yellow","Saffron","Red"}
            for i,entry in ipairs({{"WallVisible","Wall Visible Color"},{"WallOccluded","Wall Behind-Wall Color"}}) do
                local key,label=entry[1],entry[2]
                table.insert(Other,1+i,{Key="Lunar"..key,UI=AliasMap.CompactSwitcher or AliasMap.Switcher,Text=label,
                    EventType=F.ESPSettingsEventType,EventID=3,
                    ExpandHandle="LunarWall",SwitcherText=names,SwitcherValue={1,2,3,4,5,6,7},
                    GetFunc=function() return featureState().Settings[key] end,
                    SetFunc=function(c,v) return featureState().SetWallColor(key,value(c,v)) end})
            end
            local TitleSwitcher=AliasMap.TitleSwitcher or AliasMap.Switcher
            local AimStack={}
            local function stSwitch(key,label,parent)
                return {Key="LunarStack_"..key,UI=AliasMap.Switcher,Text=label,ExpandHandle=parent,
                    GetFunc=function() return featureState().Settings[key]==true end,
                    SetFunc=function(c,v) return featureState().SetStackToggle(key,value(c,v)) end}
            end
            local function stSlider(key,label,lo,hi,parent,scale)
                scale=scale or 1
                return rangeItem("LunarStack_"..key,label,lo,hi,parent,
                function()
                    local v=featureState().Settings[key] or lo
                    if scale~=1 then v=math.floor(v/scale) end
                    return v
                end,
                function(v)
                    featureState().SetStackValue(key,(tonumber(v) or lo)*scale)
                    return true
                end)
            end
            AimStack[#AimStack+1]={Key="LunarStack_Master",UI=TitleSwitcher,Text="CUSTOM AIMBOT SETTING",ExpandIndex=0,
                EventType=F.AimSettingsEventType,EventID=F.AimSettingsEventID,
                GetFunc=function() return featureState().Settings.AimEnabled end,
                SetFunc=function(c,v) featureState().SetAim(value(c,v));return true end}
            AimStack[#AimStack+1]={Key="LunarStack_StackAimHipfire",UI=TitleSwitcher,Text="   AIMBOT ONLY [ALL WEAPON]",
                ExpandHandle="LunarStack_Master",ExpandIndex=0,
                GetFunc=function() return featureState().Settings.StackAimHipfire==true end,
                SetFunc=function(c,v) return featureState().SetStackToggle("StackAimHipfire",value(c,v)) end}
            AimStack[#AimStack+1]=stSwitch("StackAimHipIgKnock","      Ignore Knocked","LunarStack_StackAimHipfire")
            AimStack[#AimStack+1]=stSwitch("StackAimHipIgBot","      Ignore Bots","LunarStack_StackAimHipfire")
            AimStack[#AimStack+1]=stSwitch("StackAimHipVis","      Visibility Check","LunarStack_StackAimHipfire")
            AimStack[#AimStack+1]=rangeItem("LunarStack_StackAimHipBone","      Bone Target (1-4)",1,4,"LunarStack_StackAimHipfire",
            function() return featureState().Settings.StackAimHipBone end,
            function(v)
                local f=featureState()
                for _,k in ipairs({"StackAimHipBone","StackAimScopeBone","StackAimSniperBone","StackAimSGBone"}) do f.SetStackValue(k,v,true) end
                f.MarkDirty(true)
                return true
            end)
            AimStack[#AimStack+1]=stSlider("StackAimHipCond","      Condition (1-2)",1,2,"LunarStack_StackAimHipfire")
            AimStack[#AimStack+1]=rangeItem("LunarStack_StackAimHipSpeed","      Aim Speed [ 40-50 ]",1,100,"LunarStack_StackAimHipfire",
            function() return featureState().Settings.StackAimHipSpeed end,
            function(v)
                local f=featureState()
                for _,k in ipairs({"StackAimHipSpeed","StackAimScopeSpeed","StackAimSniperSpeed","StackAimSGSpeed"}) do f.SetStackValue(k,v,true) end
                f.MarkDirty(true)
                return true
            end)
            AimStack[#AimStack+1]=stSlider("StackAimHipFOV","      FOV Range [20-30]",1,100,"LunarStack_StackAimHipfire")
            AimStack[#AimStack+1]=stSlider("StackAimHipDist","      Distance [ 60-70 ]",1,100,"LunarStack_StackAimHipfire",5)
            AimStack[#AimStack+1]={Key="LunarStack_StackAimScopeAll",UI=TitleSwitcher,Text="   SCOPE AIMBOT [ALL WEAPON]",
                ExpandHandle="LunarStack_Master",ExpandIndex=0,
                GetFunc=function() return featureState().Settings.StackAimScopeAll==true end,
                SetFunc=function(c,v) return featureState().SetStackToggle("StackAimScopeAll",value(c,v)) end}
            AimStack[#AimStack+1]=stSwitch("StackAimScopeIgKnock","      Ignore Knocked","LunarStack_StackAimScopeAll")
            AimStack[#AimStack+1]=stSwitch("StackAimScopeIgBot","      Ignore Bots","LunarStack_StackAimScopeAll")
            AimStack[#AimStack+1]=stSwitch("StackAimScopeVis","      Visibility Check","LunarStack_StackAimScopeAll")
            AimStack[#AimStack+1]=stSlider("StackAimScopeBone","      Bone Target (1-4)",1,4,"LunarStack_StackAimScopeAll")
            AimStack[#AimStack+1]=stSlider("StackAimScopeCond","      Condition (1-2)",1,2,"LunarStack_StackAimScopeAll")
            AimStack[#AimStack+1]=stSlider("StackAimScopeSpeed","      Speed (40-50)",1,100,"LunarStack_StackAimScopeAll")
            AimStack[#AimStack+1]=stSlider("StackAimScopeFOV","      FOV Range [20-30]",1,100,"LunarStack_StackAimScopeAll")
            AimStack[#AimStack+1]=stSlider("StackAimScopeDist","      Distance [ 60-70 ]",1,100,"LunarStack_StackAimScopeAll",5)
            AimStack[#AimStack+1]=stSlider("StackAimScopePred","      Movement Prediction (0-100)",0,100,"LunarStack_StackAimScopeAll")
            AimStack[#AimStack+1]=stSlider("StackAimScopeRecoil","      Recoil Kick Ads (5 to 10)",0,50,"LunarStack_StackAimScopeAll")
            AimStack[#AimStack+1]={Key="LunarStack_StackAimSG",UI=TitleSwitcher,Text="   ALL SHOTGUN AIMBOT",
                ExpandHandle="LunarStack_Master",ExpandIndex=0,
                GetFunc=function() return featureState().Settings.StackAimSG==true end,
                SetFunc=function(c,v) return featureState().SetStackToggle("StackAimSG",value(c,v)) end}
            AimStack[#AimStack+1]=stSwitch("StackAimSGIgKnock","      Ignore Knocked","LunarStack_StackAimSG")
            AimStack[#AimStack+1]=stSwitch("StackAimSGIgBot","      Ignore Bots","LunarStack_StackAimSG")
            AimStack[#AimStack+1]=stSwitch("StackAimSGVis","      Visibility Check","LunarStack_StackAimSG")
            AimStack[#AimStack+1]=stSlider("StackAimSGBone","      Bone Target (1-4)",1,4,"LunarStack_StackAimSG")
            AimStack[#AimStack+1]=stSlider("StackAimSGCond","      Condition (1-2)",1,2,"LunarStack_StackAimSG")
            AimStack[#AimStack+1]=stSlider("StackAimSGSpeed","      Speed Aim [100-Max]",1,100,"LunarStack_StackAimSG")
            AimStack[#AimStack+1]=stSlider("StackAimSGFOV","      FOV Range [ 50-60]",1,100,"LunarStack_StackAimSG")
            AimStack[#AimStack+1]=stSlider("StackAimSGDist","      Distance [100-Max]",1,100,"LunarStack_StackAimSG")
            AimStack[#AimStack+1]={Key="LunarStack_StackAimSniper",UI=TitleSwitcher,Text="   SCOPE AIMBOT (SNIPER ONLY)",
                ExpandHandle="LunarStack_Master",ExpandIndex=0,
                GetFunc=function() return featureState().Settings.StackAimSniper==true end,
                SetFunc=function(c,v) return featureState().SetStackToggle("StackAimSniper",value(c,v)) end}
            AimStack[#AimStack+1]=stSwitch("StackAimSniperIgKnock","      Ignore Knocked","LunarStack_StackAimSniper")
            AimStack[#AimStack+1]=stSwitch("StackAimSniperIgBot","      Ignore Bots","LunarStack_StackAimSniper")
            AimStack[#AimStack+1]=stSwitch("StackAimSniperVis","      Visibility Check","LunarStack_StackAimSniper")
            AimStack[#AimStack+1]=stSlider("StackAimSniperBone","      Bone Target (1-4)",1,4,"LunarStack_StackAimSniper")
            AimStack[#AimStack+1]=stSlider("StackAimSniperCond","      Condition (1-2)",1,2,"LunarStack_StackAimSniper")
            AimStack[#AimStack+1]=stSlider("StackAimSniperSpeed","      Speed Scope [100-Max]",1,100,"LunarStack_StackAimSniper")
            AimStack[#AimStack+1]=stSlider("StackAimSniperFOV","      FOV Range [60-70]",1,100,"LunarStack_StackAimSniper")
            AimStack[#AimStack+1]=stSlider("StackAimSniperDist","      Distance [100-Max]",1,100,"LunarStack_StackAimSniper",5)
            AimStack[#AimStack+1]=stSlider("StackAimSniperPred","      Movement Prediction (0-100)",0,100,"LunarStack_StackAimSniper")
            local page={Key="HackMenu",Text="ZakPubgSkin™ MENU",UIKey="Setting_Page_Privacy",Category={
                    {Key="Lunar_AimStack",Text="VIP AIMBOT",Stack=AimStack},
                    {Key="Lunar_ESP_V1",Text="ESP V1",Stack=V1},
                    {Key="Lunar_ESP_V2",Text="ESP V2",Stack=V2},
                    {Key="Lunar_Other",Text="EXTRA FEATURES",Stack=Other}
            }}
            return page
        end
        local function initialize(state)
            local F = _G.LunarFeatures
            assert(type(F) == "table", "FEATURE_RUNTIME_NOT_READY")
            local pages = loadTable("client.logic.NewSetting.SettingPageDefine")
            local catalog = loadTable("client.logic.NewSetting.SettingCatalog")
            local aliases = loadTable("client.slua.umg.NewSetting.Item.AliasMap")
            restoreAliases(state, aliases)
            assert(type(aliases.Switcher) == "table", "AliasMap.Switcher_not_ready")
            local sliderReady = type(aliases.Slider) == "table"
            local compact = aliases.CompactSwitcher or aliases.Switcher
            local rebuild = state.Version ~= VERSION or not state.Page
            or state.Features ~= F or state.Alias ~= aliases
            or state.Switcher ~= aliases.Switcher or state.Slider ~= aliases.Slider
            or state.CompactSwitcher ~= compact
            if rebuild then
                state.Page = buildPage(F, aliases, sliderReady)
                state.PageBuilds = (state.PageBuilds or 0) + 1
            end
            state.Version, state.Features, state.PageDefine, state.Catalog = VERSION, F, pages, catalog
            state.Alias, state.Switcher, state.Slider = aliases, aliases.Switcher, aliases.Slider
            state.CompactSwitcher = compact
            state.SliderReady = sliderReady
            state.DeferredSliderRows = sliderReady and 0 or 2
            pages.HackMenu = state.Page
            state.Registered = register(catalog, state.Page)
            syncModeCatalogs(state)
            local okClass, switchClass = pcall(loadTable, "client.slua.umg.NewSetting.Item.Setting_Option_Switcher")
            if okClass and type(F.InstallNativeBulkSwitch) == "function" then
                local okBulk, result = pcall(F.InstallNativeBulkSwitch, switchClass)
                state.BulkSwitchReady = okBulk and result == true
                state.BulkSwitchError = not okBulk and tostring(result) or nil
            else
                state.BulkSwitchReady = false
                state.BulkSwitchError = not okClass and tostring(switchClass) or "BULK_SWITCH_HELPER_UNAVAILABLE"
            end
            state.Ready = state.Registered and state.HookInstalled == true
            if state.Ready then
                state.LastError = nil
                _G.HackMenuInitialized = "VIP_SERVER_NATIVE_SETTINGS_V9_14"
            else state.LastError = "SETTINGS_UI_MANAGER_NOT_READY" end
            return state.Ready
        end
        g_vipserver_EnsureHackMenu = function()
            local state = runtime()
            state.Ensure = g_vipserver_EnsureHackMenu
            if state.Initializing then return false end
            state.Initializing = true
            state.Attempts = (state.Attempts or 0) + 1
            local okHook, hookError = pcall(installManagers, state)
            if not okHook then state.HookInstalled = false; state.HookError = tostring(hookError)
            else state.HookError = nil end
            local ok, result = pcall(initialize, state)
            state.Initializing = false
            if not ok then state.Ready = false; state.LastError = tostring(result) end
            return ok and result == true
        end
        _G.LunarSettingsDiagnostics = function()
            local state = runtime()
            local timer = _G.__VIPShotFastRunner
            return {version = state.Version, ready = state.Ready == true,
                registered = state.Registered == true, attempts = state.Attempts or 0,
                lastError = state.LastError, hookInstalled = state.HookInstalled == true,
                hookCount = state.HookCount or 0, hookError = state.HookError,
                managerModuleError = state.ManagerModuleError,
                pageBuilt = state.Page ~= nil, pageBuilds = state.PageBuilds or 0,
                pageUIKey = state.Page and state.Page.UIKey or nil,
                sliderReady = state.SliderReady == true, deferredSliderRows = state.DeferredSliderRows,
                lastShowUIInjected = state.LastShowUIInjected,
                lastShowUICatalogIndex = state.LastShowUICatalogIndex,
                maintenanceProvider = type(timer) == "table" and timer.Provider or nil,
                maintenanceError = type(timer) == "table" and timer.LastError or nil}
        end
    end
    _G.g_vipserver_VIPShotESP = _G.g_vipserver_VIPShotESP or {
        Enabled = true,
        MaxRangeMeters = 1000.0,
        ScanInterval = 0.1,
        UpdateInterval = 1.0 / 60.0,
        WidgetBuildBudget = 256,
        Profile = false,
        TransformInterval = 0.30,
        MaxRendered = 50,
        CounterY = 36.0,
        CounterWidth = 218.4,
        CounterHeight = 33.6,
        CounterDiamondSize = 0.0,
        LineArcDegrees = 180.0,
        NameGap = 2.0,
        NameFontSize = 14,
        DistanceFontSize = 20,
        DistanceBelowFeet = 8.0,
    }
    _G.g_vipserver_VIPShotESP.LineArcDegrees = 180.0
    if (tonumber(_G.g_vipserver_VIPShotESP.MaxRendered) or 0) < 1 then
        _G.g_vipserver_VIPShotESP.MaxRendered = 8
    end
    if (tonumber(_G.g_vipserver_VIPShotESP.BehindLimit) or 0) < 1 then
        _G.g_vipserver_VIPShotESP.BehindLimit = 16
    end
    if (tonumber(_G.g_vipserver_VIPShotESP.MaxRangeMeters) or 0) < 400.0 then
        _G.g_vipserver_VIPShotESP.MaxRangeMeters = 450.0
    end
    if (tonumber(_G.g_vipserver_VIPShotESP.DistanceFontSize) or 0) < 20 then
        _G.g_vipserver_VIPShotESP.DistanceFontSize = 20
    end
    _G.g_vipserver_VIPShotESP.CounterWidth=218.4
    _G.g_vipserver_VIPShotESP.CounterHeight=33.6
    _G.g_vipserver_VIPShotESP.CounterDiamondSize=0.0
    if not _G.g_vipserver_VIPShotESP.PerformanceRevision then
        if _G.g_vipserver_VIPShotESP.UpdateInterval == 0.033 then
            _G.g_vipserver_VIPShotESP.UpdateInterval = 1.0 / 60.0
        end
        _G.g_vipserver_VIPShotESP.PerformanceRevision = 1
    end
    _G.VIPShotESP = _G.g_vipserver_VIPShotESP
    local g_vipserver_ShotESP = {
        Canvas = nil,
        RootUI = nil,
        Counter = nil,
        Enemies = {},
        Lines = {},
        BehindLines = {},
        BehindTicks = {},
        Names = {},
        Boxes = {},
        HealthBars = {},
        Skeletons = {},
        Headers = {},
        Footers = {},
        BuildStage = {},
        BoneNameCache = {},
        Decorations = {},
        TemplateFont = nil,
        TemplateFontObject = nil,
        TemplateTypeface = nil,
        TemplateColorAndOpacity = nil,
        LastScanClock = -999.0,
        LastTransformClock = -999.0,
        LastWorld = nil,
        TracerOrigin = nil,
        CanvasScaleX = 1.0,
        CanvasScaleY = 1.0,
        CanvasOffsetX = 0.0,
        CanvasOffsetY = 0.0,
        ViewportW = nil,
        ViewportH = nil,
        RawViewportW = nil,
        RawViewportH = nil,
        HeaderRoots = {},
        Active = {},
        Alive = {},
        BoneMeshes = {},
        BonePoints = {},
        TimerClock = 0.0,
        Now = 0.0,
        Disabled = false,
        _BotCache = {},
        RealCount = 0,
        BotCount = 0,
    }
    local V2 = _G.FVector2D
    if not V2 then pcall(function() V2 = import("Vector2D") end) end
    local V3 = _G.FVector
    if not V3 then pcall(function() V3 = import("Vector") end) end
    local LinearColor = _G.FLinearColor
    if not LinearColor then pcall(function() LinearColor = import("LinearColor") end) end
    local Anchors = _G.FAnchors
    if not Anchors then pcall(function() Anchors = import("Anchors") or import("/Script/Slate.Anchors") end) end
    local SlateBlueprintLibrary = nil
    pcall(function() SlateBlueprintLibrary = import("SlateBlueprintLibrary") end)
    local WidgetLayoutLibrary = nil
    pcall(function() WidgetLayoutLibrary = import("WidgetLayoutLibrary") end)
    local SlateColor = nil
    pcall(function() SlateColor = import("SlateColor") or import("/Script/SlateCore.SlateColor") end)
    local KismetTextLibrary = nil
    pcall(function() KismetTextLibrary = import("KismetTextLibrary") or import("/Script/Engine.KismetTextLibrary") end)
    local GameplayStaticsESP = nil
    pcall(function() GameplayStaticsESP = import("GameplayStatics") end)
    local ESPGameplayData=nil
    pcall(function() ESPGameplayData=require("GameLua.GameCore.Data.GameplayData") end)
    local function g_vipserver_ESPV2(x, y)
        if V2 then return V2(x, y) end
        return {X = x, Y = y}
    end
    local function g_vipserver_ESPV3(x, y, z)
        if V3 then
            local ok, v = pcall(V3, x, y, z)
            if ok and v then return v end
        end
        return {X = x, Y = y, Z = z}
    end
    local function g_vipserver_ESPColor(r, g, b, a)
        if LinearColor then return LinearColor(r, g, b, a or 1.0) end
        return {R=r, G=g, B=b, A=a or 1.0}
    end
    local ESP_REAL = g_vipserver_ESPColor(0.90, 0.14, 0.14, 0.98)
    local ESP_BOT  = g_vipserver_ESPColor(0.18, 0.86, 0.36, 0.98)
    local ESP_WHITE = g_vipserver_ESPColor(1.0, 1.0, 1.0, 1.0)
    local ESP_BLACK = g_vipserver_ESPColor(0.0, 0.0, 0.0, 1.0)
    local ESP_LINE_VISIBLE = g_vipserver_ESPColor(0.10, 1.00, 0.25, 1.0)
    local ESP_LINE_HIDDEN  = g_vipserver_ESPColor(1.00, 0.10, 0.10, 1.0)
    local ESP_LINE_KNOCK   = g_vipserver_ESPColor(1.00, 1.00, 1.00, 1.0)
    local ESP_LINE_BOT     = g_vipserver_ESPColor(0.00, 0.00, 0.00, 1.0)
    local ESP_LINE_BOT_V1  = g_vipserver_ESPColor(0.82, 0.30, 1.00, 1.0)
    local ESP_TEXT_CLEAR = g_vipserver_ESPColor(0.0,0.0,0.0,0.0)
    local ESP_TEXT_SHADOW = g_vipserver_ESPColor(0.0,0.0,0.0,0.88)
    local ESP_HEADER_BG = g_vipserver_ESPColor(0.0, 0.0, 0.0, 0.78)
    local ESP_COUNTER_RED = g_vipserver_ESPColor(1.0, 0.055, 0.105, 1.0)
    local ESP_COUNTER_RED_DARK = g_vipserver_ESPColor(0.12, 0.008, 0.012, 1.0)
    local ESP_COUNTER_BLUE = g_vipserver_ESPColor(0.18, 0.86, 0.36, 1.0)
    local ESP_COUNTER_BLUE_DARK = g_vipserver_ESPColor(0.012, 0.06, 0.025, 1.0)
    local ESP_COUNTER_CENTER = g_vipserver_ESPColor(0.075, 0.080, 0.095, 1.0)
    local function g_vipserver_ESPScaleColor(color, factor, alphaMul)
        if not color then return g_vipserver_ESPColor(1, 1, 1, 1) end
        local r = math.max(0.0, math.min(1.0, (tonumber(color.R) or 1.0) * (factor or 1.0)))
        local g = math.max(0.0, math.min(1.0, (tonumber(color.G) or 1.0) * (factor or 1.0)))
        local b = math.max(0.0, math.min(1.0, (tonumber(color.B) or 1.0) * (factor or 1.0)))
        local a = math.max(0.0, math.min(1.0, (tonumber(color.A) or 1.0) * (alphaMul or 1.0)))
        return g_vipserver_ESPColor(r, g, b, a)
    end
    local ESP_REAL_DARK  = g_vipserver_ESPScaleColor(ESP_REAL, 0.68, 1.0)
    local ESP_REAL_LIGHT = g_vipserver_ESPScaleColor(ESP_REAL, 1.12, 0.82)
    local ESP_BOT_DARK   = g_vipserver_ESPScaleColor(ESP_BOT, 0.68, 1.0)
    local ESP_BOT_LIGHT  = g_vipserver_ESPScaleColor(ESP_BOT, 1.10, 0.82)
    local ESP_WHITE_SOFT = g_vipserver_ESPColor(0.94, 0.94, 0.94, 0.98)
    local ESP_WHITE_GLOSS = g_vipserver_ESPColor(1.0, 1.0, 1.0, 0.34)
    local g_vipserver_ESPTheme
    do
        local ESP_REAL_THEME = {Key="REAL",Main=ESP_REAL,Light=ESP_REAL_LIGHT,
            Accent=g_vipserver_ESPColor(1.00,0.78,0.30,1.0),
            BorderDark=g_vipserver_ESPColor(0.42,0.035,0.045,1.0),
            Text=g_vipserver_ESPColor(1.0,0.92,0.90,1.0),
            Background=g_vipserver_ESPColor(0.05,0.005,0.005,0.97),
            Empty=g_vipserver_ESPColor(0.055,0.008,0.008,1.0)}
        local ESP_BOT_THEME = {Key="BOT",Main=ESP_BOT,Light=ESP_BOT_LIGHT,
            Accent=g_vipserver_ESPColor(0.55,0.98,1.00,1.0),
            BorderDark=g_vipserver_ESPColor(0.02,0.34,0.20,1.0),
            Text=g_vipserver_ESPColor(0.90,1.0,0.94,1.0),
            Background=g_vipserver_ESPColor(0.005,0.05,0.015,0.97),
            Empty=g_vipserver_ESPColor(0.008,0.055,0.018,1.0)}
        g_vipserver_ESPTheme=function(isBot)
            return isBot and ESP_BOT_THEME or ESP_REAL_THEME
        end
    end
    local function g_vipserver_ESPValid(obj)
        if not obj then return false end
        if not slua or not slua.isValid then return false end
        local ok, valid = pcall(slua.isValid, obj)
        return ok and valid == true
    end
    local ESPShared={}
    function ESPShared.Finite(n)
        return type(n)=="number" and n==n and n>-math.huge and n<math.huge
    end
    function ESPShared.SafeNumber(value,fallback,lo,hi)
        local n=tonumber(value)
        if not ESPShared.Finite(n) then n=fallback end
        return math.max(lo,math.min(hi,n))
    end
    function ESPShared.VectorComponents(v) return tonumber(v.X),tonumber(v.Y),tonumber(v.Z) end
    function ESPShared.VectorValues(v)
        if v==nil then return nil end
        local ok,x,y,z=pcall(ESPShared.VectorComponents,v)
        if ok and ESPShared.Finite(x) and ESPShared.Finite(y) and ESPShared.Finite(z)
        and math.abs(x)<1e12 and math.abs(y)<1e12 and math.abs(z)<1e12 then return x,y,z end
    end
    local function g_vipserver_ESPNow()
        local t = nil
        pcall(function()
            local w = (slua and slua.getWorld and slua.getWorld()) or nil
            if GameplayStaticsESP and w and GameplayStaticsESP.GetRealTimeSeconds then
                t = GameplayStaticsESP.GetRealTimeSeconds(w)
            end
        end)
        t=tonumber(t)
        if ESPShared.Finite(t) and t>=0 then return t end
        return ESPShared.SafeNumber(g_vipserver_ShotESP.TimerClock,0.0,0.0,1e12)
    end
    local function g_vipserver_ESPWorld()
        local w = nil
        pcall(function() if slua and slua.getWorld then w = slua.getWorld() end end)
        return w
    end
    local function g_vipserver_ESPGetController()
        local pc = nil
        pcall(function()
            local GDP = ESPGameplayData
            if GDP and GDP.GetPlayerController then pc = GDP.GetPlayerController() end
        end)
        if not g_vipserver_ESPValid(pc) then
            pcall(function()
                if slua_GameFrontendHUD then pc = slua_GameFrontendHUD:GetPlayerController() end
            end)
        end
        return g_vipserver_ESPValid(pc) and pc or nil
    end
    local function g_vipserver_ESPGetLocalCharacter()
        local c = nil
        pcall(function()
            local GDP = ESPGameplayData
            if GDP then
                if GDP.GetPlayerCharacter then c = GDP.GetPlayerCharacter() end
                if not g_vipserver_ESPValid(c) and GDP.GetLocalCharacter then c = GDP.GetLocalCharacter() end
            end
        end)
        if not g_vipserver_ESPValid(c) then
            local pc = g_vipserver_ESPGetController()
            pcall(function() if pc and pc.GetPawn then c = pc:GetPawn() end end)
        end
        return g_vipserver_ESPValid(c) and c or nil
    end
    local function g_vipserver_ESPGetPlayerState(character)
        if not g_vipserver_ESPValid(character) then return nil end
        local ps = nil
        pcall(function()
            if character.GetPlayerStateSafety then ps = character:GetPlayerStateSafety() end
        end)
        if not g_vipserver_ESPValid(ps) then
            pcall(function() if character.GetPlayerState then ps = character:GetPlayerState() end end)
        end
        if not g_vipserver_ESPValid(ps) then
            pcall(function() ps = character.PlayerState end)
        end
        return g_vipserver_ESPValid(ps) and ps or nil
    end
    local function g_vipserver_ESPNormalizeName(value)
        if value == nil or value == false then return nil end
        local ok, text = pcall(tostring, value)
        if not ok or not text then return nil end
        text = text:gsub("^%s+", ""):gsub("%s+$", "")
        if text == "" or text == "nil" or text == "None" or text == "NULL" or text == "UNKNOWN" then return nil end
        if text:find("^userdata:") or text:find("^table:") then return nil end
        return text
    end
    local function g_vipserver_ESPResolvePlayerName(character)
        if not g_vipserver_ESPValid(character) then return nil end
        local name = nil
        local function take(value)
            if not name then name = g_vipserver_ESPNormalizeName(value) end
        end
        pcall(function() if character.GetPlayerNameSafety then take(character:GetPlayerNameSafety()) end end)
        pcall(function() if not name and character.GetPlayerName then take(character:GetPlayerName()) end end)
        pcall(function() if not name then take(character.PlayerName) end end)
        pcall(function() if not name then take(character.NickName) end end)
        pcall(function() if not name then take(character.AIPlayerName) end end)
        pcall(function() if not name then take(character.BotName) end end)
        if not name then
            local ps = g_vipserver_ESPGetPlayerState(character)
            if ps then
                pcall(function() if ps.GetPlayerName then take(ps:GetPlayerName()) end end)
                pcall(function() if not name then take(ps.PlayerName) end end)
                pcall(function() if not name then take(ps.PlayerNamePrivate) end end)
                pcall(function() if not name then take(ps.NickName) end end)
                pcall(function() if not name then take(ps.AccountName) end end)
                pcall(function() if not name then take(ps.AIPlayerName) end end)
            end
        end
        return name
    end
    local function g_vipserver_ESPGetPlayerKey(character)
        local key = nil
        pcall(function() if character.GetPlayerKey then key = character:GetPlayerKey() end end)
        if key == nil then pcall(function() key = character.PlayerKey end) end
        if key == nil then
            local ps = g_vipserver_ESPGetPlayerState(character)
            if ps then pcall(function() key = ps.PlayerKey end) end
        end
        if key == nil or tostring(key) == "" or tostring(key) == "0" or tostring(key) == "-1" then
            return tostring(character)
        end
        return tostring(key) .. "_" .. tostring(character)
    end
    local function g_vipserver_ESPGetTeamID(character)
        if not g_vipserver_ESPValid(character) then return nil end
        local id = nil
        pcall(function() if character.GetTeamID then id = character:GetTeamID() end end)
        if id == nil then pcall(function() id = character.TeamID end) end
        if id == nil then
            local ps = g_vipserver_ESPGetPlayerState(character)
            if ps then
                pcall(function() if ps.GetTeamID then id = ps:GetTeamID() end end)
                if id == nil then pcall(function() id = ps.TeamID end) end
            end
        end
        return id
    end
    local ESPFinishedLastBreath,ESPDeadPawnState
    pcall(function() ESPFinishedLastBreath=import("ECharacterHealthStatus").FinishedLastBreath end)
    pcall(function() ESPDeadPawnState=EPawnState and EPawnState.Dead end)
    local function ESPActorField(actor,key) return actor[key] end
    local function ESPReadActorField(actor,key)
        local ok,value=pcall(ESPActorField,actor,key)
        if ok then return value end
    end
    local function ESPReadActorMethod(actor,key,...)
        local method=ESPReadActorField(actor,key)
        if type(method)=="function" then
            local ok,value=pcall(method,actor,...)
            if ok then return value end
        end
    end
    local function ESPActorDeadFlag(actor,key)
        local value=ESPReadActorField(actor,key)
        return value==true or value==1
    end
    local function g_vipserver_ESPIsAlive(character)
        if not g_vipserver_ESPValid(character) then return false,"invalid" end
        if ESPActorDeadFlag(character,"bDead") or ESPActorDeadFlag(character,"bIsDead")
        or ESPActorDeadFlag(character,"bIsDeadFlag") then return false,"dead" end
        if ESPFinishedLastBreath~=nil
        and ESPReadActorField(character,"HealthStatus")==ESPFinishedLastBreath then return false,"dead" end
        if ESPDeadPawnState~=nil then
            local state=ESPReadActorMethod(character,"HasPawnState",ESPDeadPawnState)
            if state==true or state==1 then return false,"dead" end
            state=ESPReadActorMethod(character,"HasState",ESPDeadPawnState)
            if state==true or state==1 then return false,"dead" end
        end
        local dead=ESPReadActorMethod(character,"IsDead")
        if dead==true or dead==1 then return false,"dead" end
        local alive=ESPReadActorMethod(character,"IsAlive")
        if alive==true or alive==1 then return true,"alive" end
        local knocked=ESPReadActorMethod(character,"IsNearDeath")
        if knocked==true or knocked==1 then return true,"knocked" end
        if alive==false or alive==0 then return false,"dead" end
        local hp=ESPReadActorField(character,"Health")
        if not ESPShared.Finite(hp) then hp=ESPReadActorField(character,"HP") end
        if not ESPShared.Finite(hp) then hp=ESPReadActorMethod(character,"GetHealth") end
        if ESPShared.Finite(hp) then return hp>0,hp>0 and "alive" or "unknown" end
        return false,"unknown"
    end
    ESPShared.Events={Records=setmetatable({}, {__mode="k"}),Clearers={}}
    _G.LunarESPEvents=ESPShared.Events
    do
        local E=ESPShared.Events
        function E.WorldChanged(world)
            if world==nil then return end
            if E.World~=nil and E.World~=world then
                if E.UnbindAll then E.UnbindAll() end
                E.Records=setmetatable({}, {__mode="k"})
            end
            E.World=world
        end
        local function eventActor(self)
            if not Client then return nil end
            E.WorldChanged(g_vipserver_ESPWorld())
            return self and self.Object
        end
        function E.Clear(actor)
            for _,clear in ipairs(E.Clearers) do pcall(clear,actor) end
        end
        function E.Spawn(self)
            local actor=eventActor(self)
            if actor~=nil then E.Records[actor]=nil end
        end
        function E.Death(self)
            local actor=eventActor(self)
            if actor==nil then return end
            if E.Records[actor]~=2 then
                E.Records[actor]=2
                E.Clear(actor)
            end
        end
        function E.NearDeath(self,isNearDeath)
            local actor=eventActor(self)
            if actor==nil or E.Records[actor]==2 then return end
            local status=ESPReadActorField(actor,"HealthStatus")
            if ESPFinishedLastBreath~=nil and status==ESPFinishedLastBreath then
                E.Records[actor]=2
                E.Clear(actor)
            elseif isNearDeath==true or isNearDeath==1 then
                if E.Records[actor]~=1 then
                    E.Records[actor]=1
                    E.Clear(actor)
                end
            elseif isNearDeath==false or isNearDeath==0 then
                if E.Records[actor]==1 then
                    E.Records[actor]=3
                    E.Clear(actor)
                end
            end
        end
        function E.Counted(actor)
            return E.Records[actor]~=2
        end
        function E.Visible(actor,snapshot)
            local state=E.Records[actor]
            if state==2 then return false end
            if state==1 then
                return snapshot and snapshot.Alive == true
            end
            if state==3 then
                if not snapshot or not snapshot.Alive then return false end
                E.Records[actor]=nil
            end
            return snapshot and snapshot.Alive == true
        end
        function E.Project(pc,actor,state)
            local snapshot=ESPShared.GetFrameRecord(actor)
            if not E.Visible(actor,snapshot) then return nil,nil,false,"life" end
            local head,feet,onScreen,reason=ESPShared.ProjectActor(pc,actor,state)
            if not E.Visible(actor,snapshot) then return nil,nil,false,"life" end
            return head,feet,onScreen,reason
        end
        function E.ClearIn(state,prune,actor)
            for _,item in ipairs(state.Enemies) do
                if item.Character==actor then
                    local key=item.Key
                    local keep=setmetatable({[key]=false},{__index=function() return true end})
                    state.Active[key]=nil
                    state.Alive[key]=nil
                    if state.LastProjected then state.LastProjected[key]=nil end
                    prune(keep,keep)
                end
            end
        end
        local oldObserver=_G.__LunarESPEventObserver
        if oldObserver and oldObserver~=E and type(oldObserver.UnbindAll)=="function" then
            pcall(oldObserver.UnbindAll)
        end
        _G.__LunarESPEventObserver=E
        E.Bindings={}
        E.BindingCount=0
        E.BindingLimit=512
        E.ObserverDiagnostics={Bound=0,Unsupported=0,AddErrors=0,RemoveErrors=0}
        local observerGeneration=1
        local dispatchDepth=0
        local pendingAll=false
        local pendingActors={}
        local function observerMember(object,key)
            if object==nil then return nil end
            local ok,value=pcall(function() return object[key] end)
            if ok then return value end
        end
        local function observerValid(actor)
            if actor==nil then return false end
            if not slua or type(slua.isValid)~="function" then return false end
            local ok,yes=pcall(slua.isValid,actor)
            return ok and yes==true
        end
        local function removeBinding(actor,row)
            if E.Bindings[actor]~=row then return end
            E.Bindings[actor]=nil
            E.BindingCount=math.max(0,E.BindingCount-1)
            row.Active=false
            local tracked=_G.g_vipserver_TrackedCharacters
            local key=tostring(actor)
            if tracked and tracked[key]==actor then tracked[key]=nil end
            row.Actor[1]=nil
            for _,owned in ipairs(row.Handles) do
                local remove=observerMember(owned.Delegate,"Remove")
                if type(remove)=="function" then
                    local ok=pcall(remove,owned.Delegate,owned.Handle)
                    if not ok then E.ObserverDiagnostics.RemoveErrors=E.ObserverDiagnostics.RemoveErrors+1 end
                end
            end
            row.Handles={}
        end
        local function flushObserverCleanup()
            if dispatchDepth~=0 then return end
            if pendingAll then
                pendingAll=false
                for actor,row in pairs(E.Bindings) do removeBinding(actor,row) end
                pendingActors={}
            else
                for actor in pairs(pendingActors) do
                    pendingActors[actor]=nil
                    local row=E.Bindings[actor]
                    if row then removeBinding(actor,row) end
                end
            end
        end
        function E.UnbindAll()
            observerGeneration=observerGeneration+1
            pendingAll=true
            for _,row in pairs(E.Bindings) do row.Active=false end
            flushObserverCleanup()
        end
        function E.Unobserve(actor)
            local row=E.Bindings[actor]
            if not row then return end
            row.Active=false
            if dispatchDepth~=0 then pendingActors[actor]=true
            else removeBinding(actor,row) end
        end
        local eventSpecs={
            {Name="IsEnterNearDeathDelegate",Handler="NearDeath"},
            {Name="OnDeathDelegate",Handler="Death"},
            {Name="OnPawnRespawnDelegate",Handler="Spawn"}
        }
        function E.Observe(actor)
            if not Client or actor==nil then return false end
            if pendingAll or next(pendingActors)~=nil then flushObserverCleanup() end
            local row=E.Bindings[actor]
            if row then return row.Bound end
            if not observerValid(actor) then return false end
            if E.BindingCount>=E.BindingLimit then return false end
            row={Active=true,Generation=observerGeneration,
                Actor=setmetatable({actor},{__mode="v"}),Handles={},Bound=false}
            E.Bindings[actor]=row
            E.BindingCount=E.BindingCount+1
            _G.g_vipserver_TrackedCharacters=_G.g_vipserver_TrackedCharacters or {}
            _G.g_vipserver_TrackedCharacters[tostring(actor)]=actor
            if g_vipserver_StartSettingsMaintenance then
                pcall(g_vipserver_StartSettingsMaintenance,actor)
            end
            if not _G._BYPASS_DONE and type(_G._BYPASS_Execute)=="function" then
                pcall(_G._BYPASS_Execute)
            end
            for _,spec in ipairs(eventSpecs) do
                local delegate=observerMember(actor,spec.Name)
                local add=observerMember(delegate,"Add")
                local remove=observerMember(delegate,"Remove")
                if type(add)=="function" and type(remove)=="function" then
                    local handler=spec.Handler
                    local function observed(...)
                        local current=row.Actor[1]
                        if not row.Active or row.Generation~=observerGeneration
                        or _G.LunarESPEvents~=E or not observerValid(current) then return end
                        dispatchDepth=dispatchDepth+1
                        pcall(E[handler],{Object=current},...)
                        dispatchDepth=dispatchDepth-1
                    end
                    local ok,handle=pcall(add,delegate,observed)
                    if ok and type(handle)=="number" and handle>0 then
                        row.Handles[#row.Handles+1]={Delegate=delegate,Handle=handle}
                        row.Bound=true
                        E.ObserverDiagnostics.Bound=E.ObserverDiagnostics.Bound+1
                    else
                        E.ObserverDiagnostics.AddErrors=E.ObserverDiagnostics.AddErrors+1
                    end
                else
                    E.ObserverDiagnostics.Unsupported=E.ObserverDiagnostics.Unsupported+1
                end
            end
            return row.Bound
        end
        function E.SyncObservedPawns(pawns)
            flushObserverCleanup()
            for actor,row in pairs(E.Bindings) do
                if not observerValid(actor) then
                    E.Unobserve(actor)
                    E.Records[actor]=nil
                end
            end
            if type(pawns)~="table" then return end
            for _,actor in pairs(pawns) do
                if actor~=nil then E.Observe(actor) end
            end
        end
    end
    local function g_vipserver_ESPIsBot(character, key, providedCache, providedNow)
        if not g_vipserver_ESPValid(character) then return false end
        key = key or g_vipserver_ESPGetPlayerKey(character)
        local cache = providedCache or g_vipserver_ShotESP._BotCache
        local now = providedNow or g_vipserver_ShotESP.Now
        local entry = cache[key]
        if entry and now >= entry.Clock and now - entry.Clock < 2.0 then return entry.Value end
        local result = nil
        local function take(v)
            if result == nil and (v == true or v == false or v == 1 or v == 0) then
                result = (v == true or v == 1)
            end
        end
        pcall(function() if Game and Game.IsAI then take(Game:IsAI(character)) end end)
        if result == nil then pcall(function() take(character.bIsAI) end) end
        if result == nil then pcall(function() if character.IsBot then take(character:IsBot()) end end) end
        if result == nil then
            local ps = g_vipserver_ESPGetPlayerState(character)
            if ps then
                pcall(function() take(ps.bIsABot) end)
                pcall(function() take(ps.bIsBot) end)
                pcall(function() take(ps.bIsAI) end)
                if result == nil then pcall(function() if ps.IsBot then take(ps:IsBot()) end end) end
            end
        end
        cache[key] = result ~= nil and {Value=result, Clock=now} or nil
        return result == true
    end
    local function g_vipserver_ESPActorLocation(character)
        local loc = nil
        if not g_vipserver_ESPValid(character) then return nil end
        pcall(function()
            if character.K2_GetActorLocation then loc = character:K2_GetActorLocation()
            elseif Game and Game.GetActorLocation then loc = Game:GetActorLocation(character) end
        end)
        return loc
    end
    local function g_vipserver_ESPDistanceMeters(a,b)
        local ax,ay,az=ESPShared.VectorValues(a)
        local bx,by,bz=ESPShared.VectorValues(b)
        if not ax or not bx then return math.huge end
        local dx,dy,dz=ax-bx,ay-by,az-bz
        return math.sqrt(dx*dx+dy*dy+dz*dz)/100.0
    end
    local function g_vipserver_ESPHasLineOfSight(pc, character)
        if not pc or not character then return false end
        local seen = false
        pcall(function()
            if type(pc.LineOfSightTo) ~= "function" then seen = true return end
            local ok, result = pcall(function() return pc:LineOfSightTo(character) end)
            if ok and (result == true or result == 1) then seen = true end
            if not seen then
                local okAlt, alt = pcall(function()
                    return pc:LineOfSightTo(character, g_vipserver_ESPV3(0.0, 0.0, 0.0), true)
                end)
                if okAlt and (alt == true or alt == 1) then seen = true end
            end
        end)
        return seen
    end
    local g_vipserver_ESPLineStateCache = {}
    local g_vipserver_ESPLineStatePruneAt = nil
    local function g_vipserver_ESPLineColorFor(pc, character, key, isBot, now, scope)
        now = tonumber(now) or g_vipserver_ESPNow()
        if g_vipserver_ESPLineStatePruneAt == nil or now < g_vipserver_ESPLineStatePruneAt
        or now - g_vipserver_ESPLineStatePruneAt >= 5.0 then
            for cacheKey, rec in pairs(g_vipserver_ESPLineStateCache) do
                if type(rec) ~= "table" or type(rec.Time) ~= "number"
                or now < rec.Time or now - rec.Time > 5.0 then
                    g_vipserver_ESPLineStateCache[cacheKey] = nil
                end
            end
            g_vipserver_ESPLineStatePruneAt = now
        end
        local cacheKey = (scope or "V2") .. "|" .. (key or tostring(character))
        local rec = g_vipserver_ESPLineStateCache[cacheKey]
        if not rec or now < rec.Time or (now - rec.Time) >= 0.15 then
            local knocked = false
            pcall(function()
                local status = ESPReadActorField(character, "HealthStatus")
                if status == 1 or status == "1" then
                    knocked = true
                elseif status == nil then
                    local nearDeath = ESPReadActorMethod(character, "IsNearDeath")
                    if nearDeath == true or nearDeath == 1 then knocked = true end
                end
            end)
            local hidden = true
            if not knocked and not isBot then
                hidden = not g_vipserver_ESPHasLineOfSight(pc, character)
            end
            rec = { Knocked = knocked, Hidden = hidden, Time = now }
            g_vipserver_ESPLineStateCache[cacheKey] = rec
        end
        if rec.Knocked then return "KNOCK", ESP_LINE_KNOCK end
        if isBot then return "BOT", (scope == "V1" and ESP_LINE_BOT_V1 or ESP_LINE_BOT) end
        if rec.Hidden then return "HIDDEN", ESP_LINE_HIDDEN end
        return "VISIBLE", ESP_LINE_VISIBLE
    end
    ESPShared.Frame={Active=false,Entries={},Pool={},PoolLimit=256,Now=0,ViewAt=-999,Controllers={},Transforms={},TransformPool={}}
    function ESPShared.Frame.Finish()
        local frame=ESPShared.Frame
        for actor,entry in pairs(frame.Entries) do
            frame.Entries[actor]=nil
            entry.Location=nil;entry.LocationX=nil;entry.LocationY=nil;entry.LocationZ=nil
            entry.DistanceOrigin=nil;entry.DistanceSquared=nil;entry.DistanceMeters=nil
            entry.Alive=false;entry.Projected=false;entry.OnScreen=false
            entry.HasHead=false;entry.HasFeet=false;entry.PC=nil
            if #frame.Pool<frame.PoolLimit then frame.Pool[#frame.Pool+1]=entry end
        end
        for pc in pairs(frame.Controllers) do frame.Controllers[pc]=nil end
        for state,value in pairs(frame.Transforms) do
            frame.Transforms[state]=nil
            if #frame.TransformPool<4 then frame.TransformPool[#frame.TransformPool+1]=value end
        end
        frame.DistanceOrigin=nil;frame.OriginX=nil;frame.OriginY=nil;frame.OriginZ=nil
        frame.Pawns=nil;frame.Active=false;frame.V1CanvasChecked=false
    end
    function ESPShared.Frame.Begin(now)
        ESPShared.Frame.Finish()
        ESPShared.Frame.Now=now;ESPShared.Frame.Active=true
    end
    function ESPShared.GetFrameRecord(actor)
        local frame=ESPShared.Frame
        local entry=frame.Active and frame.Entries[actor]
        if entry then return entry end
        if ESPShared.Events.Observe then ESPShared.Events.Observe(actor) end
        entry=frame.Active and table.remove(frame.Pool) or nil
        if not entry then entry={} end
        entry.Alive,entry.LifeState=g_vipserver_ESPIsAlive(actor)
        entry.Projected=false;entry.OnScreen=false;entry.HasHead=false;entry.HasFeet=false
        entry.Location=entry.Alive and g_vipserver_ESPActorLocation(actor) or nil
        entry.LocationX,entry.LocationY,entry.LocationZ=ESPShared.VectorValues(entry.Location)
        if not entry.LocationX then entry.Location=nil end
        if frame.Active and actor~=nil then frame.Entries[actor]=entry end
        return entry
    end
    function ESPShared.GetFramePawns()
        if ESPShared.Frame.Active and ESPShared.Frame.Pawns then return ESPShared.Frame.Pawns end
        local pawns
        pcall(function() if Game and Game.GetAllPlayerPawns then pawns=Game:GetAllPlayerPawns() end end)
        if not pawns and GameplayData then
            if type(GameplayData.GetAllPlayerCharacters)=="function" then
                pcall(function()pawns=GameplayData.GetAllPlayerCharacters()end)
            end
            if not pawns and type(GameplayData.GetAllCharacters)=="function" then
                pcall(function()pawns=GameplayData.GetAllCharacters()end)
            end
        end
        if ESPShared.Frame.Active then ESPShared.Frame.Pawns=pawns end
        local E=ESPShared.Events
        local now=ESPShared.Frame.Active and ESPShared.Frame.Now or g_vipserver_ESPNow()
        if E.SyncObservedPawns and (not E.SyncDue or now>=E.SyncDue or now<(E.SyncClock or now)) then
            E.SyncObservedPawns(pawns);E.SyncDue=now+1;E.SyncClock=now
        end
        return pawns
    end
    function ESPShared.DistanceSquaredFrom(entry,origin)
        if not entry or not entry.LocationX then return math.huge end
        local frame=ESPShared.Frame
        if frame.Active and entry.DistanceOrigin==origin and entry.DistanceSquared~=nil then return entry.DistanceSquared end
        local x,y,z
        if frame.Active and frame.DistanceOrigin==origin then
            x,y,z=frame.OriginX,frame.OriginY,frame.OriginZ
        else
            x,y,z=ESPShared.VectorValues(origin)
            if frame.Active then frame.DistanceOrigin=origin;frame.OriginX=x;frame.OriginY=y;frame.OriginZ=z end
        end
        if not x then
            if frame.Active then entry.DistanceOrigin=origin;entry.DistanceSquared=math.huge;entry.DistanceMeters=nil end
            return math.huge
        end
        local dx,dy,dz=x-entry.LocationX,y-entry.LocationY,z-entry.LocationZ
        local squared=dx*dx+dy*dy+dz*dz
        if frame.Active then entry.DistanceOrigin=origin;entry.DistanceSquared=squared;entry.DistanceMeters=nil end
        return squared
    end
    function ESPShared.DistanceMetersFrom(entry,origin)
        local squared=ESPShared.DistanceSquaredFrom(entry,origin)
        if ESPShared.Frame.Active and entry.DistanceMeters~=nil then return entry.DistanceMeters end
        local distance=math.sqrt(squared)/100.0
        if ESPShared.Frame.Active then entry.DistanceMeters=distance end
        return distance
    end
    function ESPShared.InRange(entry,origin,maxRange)
        if not ESPShared.Finite(maxRange) or maxRange<=0 then return ESPShared.DistanceMetersFrom(entry,origin)<=maxRange end
        local squared=ESPShared.DistanceSquaredFrom(entry,origin)
        if squared==math.huge then return false end
        local limit=maxRange*100.0;limit=limit*limit
        if math.abs(squared-limit)<=math.max(1,limit)*1e-12 then
            return ESPShared.DistanceMetersFrom(entry,origin)<=maxRange
        end
        return squared<limit
    end
    function ESPShared.ProjectionControllerValid(pc)
        if pc==nil then return false end
        local frame=ESPShared.Frame
        if frame.Active then
            local cached=frame.Controllers[pc]
            if cached~=nil then return cached end
            local valid=g_vipserver_ESPValid(pc);frame.Controllers[pc]=valid;return valid
        end
        return g_vipserver_ESPValid(pc)
    end
    function ESPShared.CanvasTransform(state)
        local frame=ESPShared.Frame
        local value=frame.Active and frame.Transforms[state]
        local rx,ry,rox,roy=state.CanvasScaleX,state.CanvasScaleY,state.CanvasOffsetX,state.CanvasOffsetY
        if not value or value.RX~=rx or value.RY~=ry or value.ROX~=rox or value.ROY~=roy then
            value=value or (frame.Active and table.remove(frame.TransformPool)) or {}
            value.RX=rx;value.RY=ry;value.ROX=rox;value.ROY=roy
            value.SX=ESPShared.SafeNumber(rx,1,0.00001,100)
            value.SY=ESPShared.SafeNumber(ry,1,0.00001,100)
            value.OX=ESPShared.SafeNumber(rox,0,-1e7,1e7)
            value.OY=ESPShared.SafeNumber(roy,0,-1e7,1e7)
            if frame.Active then frame.Transforms[state]=value end
        end
        return value.SX,value.SY,value.OX,value.OY
    end
    function ESPShared.AssignProbeVector(vector,x,y,z)
        vector.X=x;vector.Y=y;vector.Z=z
    end
    function ESPShared.UpdateProbeVector(vector,x,y,z)
        if vector and pcall(ESPShared.AssignProbeVector,vector,x,y,z) then return vector end
        return g_vipserver_ESPV3(x,y,z)
    end
    local function g_vipserver_ESPFilterEnemies(list, myLocation, maxRange, alive)
        for key in pairs(alive) do alive[key]=nil end
        local count,kept,realCount,botCount=#list,0,0,0
        maxRange=tonumber(maxRange) or 450.0
        if maxRange~=maxRange or maxRange<=0 or maxRange==math.huge then maxRange=450.0 end
        for i=1,count do
            local item=list[i]
            local character=item and item.Character
            local snapshot=item and item.Key and ESPShared.GetFrameRecord(character)
            if snapshot and snapshot.Alive and ESPShared.Events.Counted(character) then
                local location=snapshot.Location
                local distance=ESPShared.DistanceMetersFrom(snapshot,myLocation)
                if distance<=maxRange then
                    item.Distance=distance
                    kept=kept+1;list[kept]=item;alive[item.Key]=true
                    if item.IsBot then botCount=botCount+1 else realCount=realCount+1 end
                end
            end
        end
        for i=kept+1,count do list[i]=nil end
        return realCount,botCount
    end
    local function g_vipserver_ESPGetCharacterVerticalBounds(character,cachedLocation)
        if not g_vipserver_ESPValid(character) then return nil, nil end
        local center, halfHeight = nil, nil
        local capsule = nil
        pcall(function()
            if character.GetCapsuleComponent then
                capsule = character:GetCapsuleComponent()
            elseif character.CapsuleComponent then
                capsule = character.CapsuleComponent
            end
        end)
        if capsule and g_vipserver_ESPValid(capsule) then
            pcall(function()
                if capsule.K2_GetComponentLocation then
                    center = capsule:K2_GetComponentLocation()
                elseif capsule.GetComponentLocation then
                    center = capsule:GetComponentLocation()
                end
                if capsule.GetScaledCapsuleHalfHeight then
                    halfHeight = capsule:GetScaledCapsuleHalfHeight()
                elseif capsule.GetUnscaledCapsuleHalfHeight then
                    halfHeight = capsule:GetUnscaledCapsuleHalfHeight()
                elseif capsule.CapsuleHalfHeight then
                    halfHeight = capsule.CapsuleHalfHeight
                end
            end)
        end
        local cx,cy,cz=ESPShared.VectorValues(center)
        if center and not cx then center=nil end
        if not center then center=cachedLocation end
        if not center then
            pcall(function()
                if character.K2_GetActorLocation then
                    center = character:K2_GetActorLocation()
                end
            end)
        end
        if not center then
            pcall(function()
                if Game and Game.GetActorLocation then
                    center = Game:GetActorLocation(character)
                end
            end)
        end
        if not cx then cx,cy,cz=ESPShared.VectorValues(center) end
        if not cx then return nil,nil end
        halfHeight=tonumber(halfHeight)
        if not ESPShared.Finite(halfHeight) or halfHeight<10 or halfHeight>200 then
            halfHeight = 85
            pcall(function()
                if character.bIsCrouched then halfHeight = 60 end
                if character.IsProne and character:IsProne() then halfHeight = 25 end
            end)
        end
        return center, halfHeight, cx, cy, cz
    end
    local function g_vipserver_ESPGetCharacterBoxLocs(character,cachedLocation)
        local center, halfHeight, x, y, z = g_vipserver_ESPGetCharacterVerticalBounds(character,cachedLocation)
        if not x or not halfHeight then return nil,nil end
        local headLoc = g_vipserver_ESPV3(
        x,
        y,
        z + halfHeight
        )
        local feetLoc = g_vipserver_ESPV3(
        x,
        y,
        z - halfHeight
        )
        return headLoc, feetLoc, center
    end
    local ESPWidgetPool={}
    do
        local shapes={
            Line={Fields={"Widget","Slot","PosVec","SizeVec","VectorReuseDisabled"},Check={"Widget","Slot"},Limit=256},
            NameV2={Fields={"Widget","Text","DistanceText","TextSlot","DistanceSlot","Slot"},
                Check={"Widget","Text","DistanceText","TextSlot","DistanceSlot","Slot"},Limit=16},
            NameV1={Fields={"Widget","BottomLine","HealthBg","HealthFill","Text","DistanceText",
                    "LineSlot","HealthBgSlot","HealthFillSlot","TextSlot","DistanceSlot","Slot"},
                Check={"Widget","BottomLine","HealthBg","HealthFill","Text","DistanceText",
                    "LineSlot","HealthBgSlot","HealthFillSlot","TextSlot","DistanceSlot","Slot"},Limit=16},
            Decor={Fields={"Widget","Slot","Groups"},Check={"Widget","Slot"},Limit=8},
            Header={Fields={"Widget","Slot","Groups"},Check={"Widget","Slot"},Limit=8},
        }
        local function remove(widget,pool)
            if pool and pool.Remove then pool.Remove(widget)
            elseif widget then pcall(function() widget:RemoveFromParent() end) end
        end
        local function weight(data)
            local count=1
            if data.Groups then
                for _,group in pairs(data.Groups) do count=count+#group end
            elseif data.Text then count=data.BottomLine and 6 or 3 end
            return count
        end
        local function resetGroups(groups)
            if not groups then return end
            for _,group in pairs(groups) do
                for field in pairs(group) do if type(field)~="number" then group[field]=nil end end
                for _,piece in ipairs(group) do
                    local w,s,pv,sv,disabled=piece.Widget,piece.Slot,piece.PosVec,piece.SizeVec,piece.VectorReuseDisabled
                    for field in pairs(piece) do piece[field]=nil end
                    piece.Widget,piece.Slot,piece.PosVec,piece.SizeVec,piece.VectorReuseDisabled=w,s,pv,sv,disabled
                    piece.Visible=false
                end
            end
        end
        function ESPWidgetPool.New(capacity)
            return {Bins={},Canvas=nil,Enabled=true,Weight=0,Capacity=capacity,
                Reused=0,Released=0,Created=0,Discarded=0}
        end
        ESPWidgetPool.V2=ESPWidgetPool.New(1024)
        ESPWidgetPool.V1=ESPWidgetPool.New(128)
        function ESPWidgetPool.Flush(pool)
            for kind,bin in pairs(pool.Bins) do
                for i=#bin,1,-1 do
                    local item=bin[i];bin[i]=nil;remove(item.Widget,pool)
                    for key in pairs(item) do item[key]=nil end
                end
                pool.Bins[kind]=nil
            end
            pool.Canvas=nil;pool.Weight=0
        end
        function ESPWidgetPool.Tag(pool,kind,canvas,data)
            if pool.Canvas~=canvas then ESPWidgetPool.Flush(pool);pool.Canvas=canvas end
            data.PoolOwner=pool;data.PoolKind=kind;data.PoolCanvas=canvas
            pool.Created=pool.Created+1
            return data
        end
        function ESPWidgetPool.Release(data)
            if data.PoolReleased then return true end
            local pool,kind,canvas=data.PoolOwner,data.PoolKind,data.PoolCanvas
            if not pool or not pool.Enabled or pool.Canvas~=canvas or data.Broken
            or not g_vipserver_ESPValid(data.Widget) then return false end
            local shape=shapes[kind]
            if not shape then return false end
            local bin=pool.Bins[kind]
            if not bin then bin={};pool.Bins[kind]=bin end
            local cost=weight(data)
            if #bin>=shape.Limit or pool.Weight+cost>pool.Capacity then return false end
            local ok=pcall(function()
                data.Widget:SetWidgetVisibility(UEnums.ESlateVisibility.Collapsed)
                if data.Text then data.Text:SetText("") end
                if data.DistanceText then data.DistanceText:SetText("") end
                if data.Groups then
                    for _,group in pairs(data.Groups) do
                        for _,piece in ipairs(group) do
                            if piece.Broken then error("POOL_BROKEN_PIECE") end
                            if piece.Visible~=false then
                                piece.Widget:SetWidgetVisibility(UEnums.ESlateVisibility.Collapsed)
                            end
                        end
                    end
                end
            end)
            if not ok then return false end
            resetGroups(data.Groups)
            local item={Weight=cost}
            for _,field in ipairs(shape.Fields) do item[field]=data[field] end
            for field in pairs(data) do data[field]=nil end
            data.PoolReleased=true
            bin[#bin+1]=item;pool.Weight=pool.Weight+cost;pool.Released=pool.Released+1
            return true
        end
        function ESPWidgetPool.Take(pool,kind,canvas)
            if pool.Canvas~=canvas then ESPWidgetPool.Flush(pool);pool.Canvas=canvas end
            if not pool.Enabled then return nil end
            local shape,bin=shapes[kind],pool.Bins[kind]
            if not shape or not bin then return nil end
            while #bin>0 do
                local item=bin[#bin];bin[#bin]=nil;pool.Weight=pool.Weight-item.Weight
                local valid=true
                for _,field in ipairs(shape.Check) do
                    if not g_vipserver_ESPValid(item[field]) then valid=false;break end
                end
                if valid and item.Groups then
                    for _,group in pairs(item.Groups) do
                        for _,piece in ipairs(group) do
                            if not g_vipserver_ESPValid(piece.Widget) or not g_vipserver_ESPValid(piece.Slot) then
                                valid=false;break
                            end
                        end
                        if not valid then break end
                    end
                end
                if valid then
                    local ok,parent=pcall(function() return item.Widget:GetParent() end)
                    valid=ok and parent==canvas
                end
                if valid then
                    local data={PoolOwner=pool,PoolKind=kind,PoolCanvas=canvas}
                    for _,field in ipairs(shape.Fields) do data[field]=item[field] end
                    resetGroups(data.Groups)
                    pool.Reused=pool.Reused+1
                    return data
                end
                remove(item.Widget,pool);pool.Discarded=pool.Discarded+1
                for key in pairs(item) do item[key]=nil end
            end
            return nil
        end
    end
    local function g_vipserver_ESPDestroyWidgetData(data)
        if not data then return end
        if ESPWidgetPool.Release(data) then return end
        for _, field in ipairs({"Widget", "Container", "Text", "DistanceText"}) do
            local widget=data[field]
            if g_vipserver_ESPValid(widget) then
                pcall(function() widget:RemoveFromParent() end)
            end
        end
    end
    local function g_vipserver_ESPResetWidgets()
        ESPWidgetPool.V2.Enabled=false
        for _, data in pairs(g_vipserver_ShotESP.Lines) do g_vipserver_ESPDestroyWidgetData(data) end
        for _, data in pairs(g_vipserver_ShotESP.BehindLines) do g_vipserver_ESPDestroyWidgetData(data) end
        for _, data in pairs(g_vipserver_ShotESP.BehindTicks) do g_vipserver_ESPDestroyWidgetData(data) end
        for _, data in pairs(g_vipserver_ShotESP.Names) do g_vipserver_ESPDestroyWidgetData(data) end
        for _, group in pairs(g_vipserver_ShotESP.Boxes) do for _,data in ipairs(group) do g_vipserver_ESPDestroyWidgetData(data) end end
        for _, group in pairs(g_vipserver_ShotESP.HealthBars) do for _,data in ipairs(group) do g_vipserver_ESPDestroyWidgetData(data) end end
        for _, group in pairs(g_vipserver_ShotESP.Skeletons) do for _,data in ipairs(group) do g_vipserver_ESPDestroyWidgetData(data) end end
        for _, group in pairs(g_vipserver_ShotESP.Headers) do for _,data in ipairs(group) do g_vipserver_ESPDestroyWidgetData(data) end end
        for _, group in pairs(g_vipserver_ShotESP.Footers) do for _,data in ipairs(group) do g_vipserver_ESPDestroyWidgetData(data) end end
        g_vipserver_ShotESP.Lines = {}
        g_vipserver_ShotESP.BehindLines = {}
        g_vipserver_ShotESP.BehindTicks = {}
        g_vipserver_ShotESP.Names = {}
        g_vipserver_ShotESP.Boxes = {}
        g_vipserver_ShotESP.HealthBars = {}
        g_vipserver_ShotESP.Skeletons = {}
        for _, data in pairs(g_vipserver_ShotESP.HeaderRoots) do g_vipserver_ESPDestroyWidgetData(data) end
        g_vipserver_ShotESP.HeaderRoots = {}
        g_vipserver_ShotESP.Headers = {}
        g_vipserver_ShotESP.Footers = {}
        g_vipserver_ShotESP.BuildStage = {}
        g_vipserver_ShotESP.BoneNameCache = {}
        for _,data in pairs(g_vipserver_ShotESP.Decorations) do g_vipserver_ESPDestroyWidgetData(data) end
        g_vipserver_ShotESP.Decorations = {}
        if g_vipserver_ShotESP.Counter then g_vipserver_ESPDestroyWidgetData(g_vipserver_ShotESP.Counter) end
        g_vipserver_ShotESP.Counter = nil
        g_vipserver_ShotESP.Canvas = nil
        g_vipserver_ShotESP.RootUI = nil
        g_vipserver_ShotESP.Enemies = {}
        g_vipserver_ShotESP.Active = {}
        g_vipserver_ShotESP.Alive = {}
        g_vipserver_ShotESP.BoneMeshes = {}
        g_vipserver_ShotESP.BonePoints = {}
        g_vipserver_ShotESP.TemplateFont = nil
        g_vipserver_ShotESP.TemplateFontObject = nil
        g_vipserver_ShotESP.TemplateTypeface = nil
        g_vipserver_ShotESP.TemplateColorAndOpacity = nil
        g_vipserver_ShotESP.ViewportW, g_vipserver_ShotESP.ViewportH = nil, nil
        g_vipserver_ShotESP.RawViewportW, g_vipserver_ShotESP.RawViewportH = nil, nil
        g_vipserver_ShotESP.TracerOrigin = nil
        g_vipserver_ShotESP.LastScanClock = -999.0
        g_vipserver_ShotESP.LastTransformClock = -999.0
        g_vipserver_ShotESP.LastController = nil
        g_vipserver_ShotESP.LastPawn = nil
        g_vipserver_ShotESP._BotCache = {}
        g_vipserver_ShotESP.RealCount = 0
        g_vipserver_ShotESP.BotCount = 0
        ESPWidgetPool.Flush(ESPWidgetPool.V2)
        ESPWidgetPool.V2.Enabled=true
    end
    local function g_vipserver_ESPGetCanvas()
        if g_vipserver_ESPValid(g_vipserver_ShotESP.Canvas) then return g_vipserver_ShotESP.Canvas end
        local root = nil
        pcall(function()
            local InGameUITools = require("GameLua.Mod.BaseMod.Common.UI.InGameUITools")
            if InGameUITools and InGameUITools.GetMainControlBaseUI then root = InGameUITools.GetMainControlBaseUI() end
        end)
        if not g_vipserver_ESPValid(root) then return nil end
        g_vipserver_ShotESP.RootUI = root
        local canvas = nil
        pcall(function()
            if g_vipserver_ESPValid(root.CanvasPanel_0) then canvas = root.CanvasPanel_0
            elseif g_vipserver_ESPValid(root.CanvasPanel_42) then canvas = root.CanvasPanel_42 end
        end)
        if g_vipserver_ESPValid(canvas) then g_vipserver_ShotESP.Canvas = canvas return canvas end
        return nil
    end
    local function g_vipserver_ESPGetTemplateTextStyle()
        if g_vipserver_ESPValid(g_vipserver_ShotESP.TemplateFontObject) then
            return g_vipserver_ShotESP.TemplateFont
        end
        local visited = 0
        local function scanWidget(w, depth)
            if not w or depth > 6 or visited > 250 then return false end
            if not g_vipserver_ESPValid(w) then return false end
            visited = visited + 1
            local found = false
            pcall(function()
                if w.SetText and w.SetFont and w.Font then
                    local f = w.Font
                    if f and g_vipserver_ESPValid(f.FontObject) then
                        g_vipserver_ShotESP.TemplateFont = f
                        g_vipserver_ShotESP.TemplateFontObject = f.FontObject
                        pcall(function() g_vipserver_ShotESP.TemplateTypeface = f.TypefaceFontName end)
                        pcall(function() g_vipserver_ShotESP.TemplateColorAndOpacity = w.ColorAndOpacity end)
                        found = true
                    end
                end
            end)
            if found then return true end
            local childCount = 0
            pcall(function() if w.GetChildrenCount then childCount = tonumber(w:GetChildrenCount()) or 0 end end)
            for i = 0, childCount - 1 do
                local child = nil
                pcall(function() child = w:GetChildAt(i) end)
                if child and scanWidget(child, depth + 1) then return true end
            end
            local treeRoot = nil
            pcall(function() if w.WidgetTree and w.WidgetTree.RootWidget then treeRoot = w.WidgetTree.RootWidget end end)
            if treeRoot and treeRoot ~= w and scanWidget(treeRoot, depth + 1) then return true end
            return false
        end
        local canvas = g_vipserver_ESPGetCanvas()
        if canvas then scanWidget(canvas, 0) end
        if not g_vipserver_ESPValid(g_vipserver_ShotESP.TemplateFontObject) and g_vipserver_ESPValid(g_vipserver_ShotESP.RootUI) then
            scanWidget(g_vipserver_ShotESP.RootUI, 0)
        end
        if not g_vipserver_ESPValid(g_vipserver_ShotESP.TemplateFontObject) and slua and slua.loadObject then
            for _, path in ipairs({
                "/Engine/EngineFonts/Roboto.Roboto",
                "/Engine/EngineFonts/Roboto",
                "/Engine/EngineFonts/DroidSansFallback.DroidSansFallback"
            }) do
                local ok, obj = pcall(slua.loadObject, path)
                if ok and g_vipserver_ESPValid(obj) then
                    g_vipserver_ShotESP.TemplateFontObject = obj
                    break
                end
            end
        end
        return g_vipserver_ShotESP.TemplateFont
    end
    local function g_vipserver_ESPViewport(pc)
        local w,h
        local function take(x,y)
            x,y=tonumber(x),tonumber(y)
            if ESPShared.Finite(x) and ESPShared.Finite(y) and x>200 and y>200 and x<1e6 and y<1e6 then w,h=x,y;return true end
        end
        pcall(function()
            if WidgetLayoutLibrary and WidgetLayoutLibrary.GetViewportSize then
                local v=WidgetLayoutLibrary.GetViewportSize(pc);if v then take(v.X,v.Y) end
            end
        end)
        if not w then pcall(function() local x,y=pc:GetViewportSize();take(x,y) end) end
        if not w then pcall(function() local v=g_vipserver_ESPV2(0,0);pc:GetViewportSize(v);take(v.X,v.Y) end) end
        if not w then pcall(function() local x,y=pc:GetViewportSize(0,0);take(x,y) end) end
        return w or 2400.0,h or 1080.0
    end
    local function g_vipserver_ESPGetCanvasLocalSize()
        local canvas = g_vipserver_ESPGetCanvas()
        if not g_vipserver_ESPValid(canvas) then return nil, nil end
        local cw, ch = nil, nil
        pcall(function()
            local geo = canvas:GetCachedGeometry()
            if not geo then return end
            local size = nil
            if geo.GetLocalSize then
                size = geo:GetLocalSize()
            elseif SlateBlueprintLibrary and SlateBlueprintLibrary.GetLocalSize then
                size = SlateBlueprintLibrary.GetLocalSize(geo)
            end
            if size and ESPShared.Finite(size.X) and ESPShared.Finite(size.Y) and size.X > 100 and size.Y > 100 then
                cw, ch = tonumber(size.X), tonumber(size.Y)
            end
        end)
        return cw, ch
    end
    local function g_vipserver_ESPUpdateCanvasTransform(pc)
        local canvas = g_vipserver_ESPGetCanvas()
        if not g_vipserver_ESPValid(canvas) then return false end
        local calibrated = false
        pcall(function()
            if SlateBlueprintLibrary and SlateBlueprintLibrary.AbsoluteToLocal then
                local geo = canvas:GetCachedGeometry()
                if geo then
                    local p0 = SlateBlueprintLibrary.AbsoluteToLocal(
                    geo,
                    g_vipserver_ESPV2(0, 0)
                    )
                    local p1 = SlateBlueprintLibrary.AbsoluteToLocal(
                    geo,
                    g_vipserver_ESPV2(100, 100)
                    )
                    if p0 and p1
                    and ESPShared.Finite(p0.X) and ESPShared.Finite(p0.Y)
                    and ESPShared.Finite(p1.X) and ESPShared.Finite(p1.Y)
                    and math.abs(p0.X)<1e7 and math.abs(p0.Y)<1e7
                    and p1.X>p0.X and p1.Y>p0.Y
                    and p1.X-p0.X<10000 and p1.Y-p0.Y<10000 then
                        g_vipserver_ShotESP.CanvasScaleX = (p1.X - p0.X) / 100.0
                        g_vipserver_ShotESP.CanvasScaleY = (p1.Y - p0.Y) / 100.0
                        g_vipserver_ShotESP.CanvasOffsetX = p0.X
                        g_vipserver_ShotESP.CanvasOffsetY = p0.Y
                        calibrated = true
                    end
                end
            end
        end)
        if not calibrated then
            local scale = 1.0
            pcall(function()
                if WidgetLayoutLibrary and WidgetLayoutLibrary.GetViewportScale then
                    local s = WidgetLayoutLibrary.GetViewportScale(pc)
                    if ESPShared.Finite(s) and s>=0.01 and s<=100 then
                        scale = s
                    end
                end
            end)
            g_vipserver_ShotESP.CanvasScaleX = 1.0 / scale
            g_vipserver_ShotESP.CanvasScaleY = 1.0 / scale
            g_vipserver_ShotESP.CanvasOffsetX = 0.0
            g_vipserver_ShotESP.CanvasOffsetY = 0.0
        end
        return true
    end
    local function g_vipserver_ESPProject(pc,worldLoc)
        local frame=ESPShared.Frame
        if not frame.RawPixel then frame.RawPixel=g_vipserver_ESPV2(0,0) end
        local pix=ESPShared.ProjectRaw(pc,worldLoc,frame.Active and frame.RawPixel or nil)
        if not pix then return nil end
        local sx,sy,ox,oy=ESPShared.CanvasTransform(g_vipserver_ShotESP)
        return g_vipserver_ESPV2(pix.X*sx+ox,pix.Y*sy+oy)
    end
    local function g_vipserver_ESPActorOnScreen(head,feet,minX,minY,maxX,maxY)
        local function usable(p)
            return p and ESPShared.Finite(p.X) and ESPShared.Finite(p.Y)
        end
        head=usable(head) and head or nil;feet=usable(feet) and feet or nil
        if not head and not feet then return false end
        head=head or feet;feet=feet or head
        return math.max(head.X,feet.X)>=minX and math.min(head.X,feet.X)<=maxX
        and math.max(head.Y,feet.Y)>=minY and math.min(head.Y,feet.Y)<=maxY
    end
    function ESPShared.ViewSize(pc)
        local now=ESPShared.Frame.Active and ESPShared.Frame.Now or g_vipserver_ESPNow()
        if not ESPShared.Frame.Active or ESPShared.Frame.ViewPC~=pc or now<ESPShared.Frame.ViewAt or now-ESPShared.Frame.ViewAt>=0.25 then
            ESPShared.Frame.ViewW,ESPShared.Frame.ViewH=g_vipserver_ESPViewport(pc)
            ESPShared.Frame.ViewPC=pc;ESPShared.Frame.ViewAt=now
        end
        return ESPShared.Frame.ViewW,ESPShared.Frame.ViewH
    end
    function ESPShared.NativeProject(pc,location,pix)
        return pc:ProjectWorldLocationToScreen(location,pix,true)
    end
    function ESPShared.ActorProbeLocations(actor,entry)
        local center,height,x,y,z=g_vipserver_ESPGetCharacterVerticalBounds(actor,entry.Location)
        if not x or not height then return nil,nil end
        entry.WorldHead=ESPShared.UpdateProbeVector(entry.WorldHead,x,y,z+height)
        entry.WorldFeet=ESPShared.UpdateProbeVector(entry.WorldFeet,x,y,z-height)
        return entry.WorldHead,entry.WorldFeet
    end
    function ESPShared.ProjectRaw(pc,location,pix)
        if not ESPShared.VectorValues(location) or not ESPShared.ProjectionControllerValid(pc) then return nil end
        pix=pix or g_vipserver_ESPV2(0,0);pix.X=0;pix.Y=0
        local ok,result,out=pcall(ESPShared.NativeProject,pc,location,pix)
        if out then pix=out end
        local good,x,y=pcall(function() return tonumber(pix.X),tonumber(pix.Y) end)
        if not ok or not good or not ESPShared.Finite(x) or not ESPShared.Finite(y) or math.abs(x)>=1e7 or math.abs(y)>=1e7 then return nil,"unavailable" end
        if result==false or result==0 then return nil,"offscreen" end
        if result~=true and result~=1 and not (result==nil and (x~=0 or y~=0)) then return nil,"unavailable" end
        return pix,"visible"
    end
    function ESPShared.ProbeActor(pc,actor)
        local entry=ESPShared.GetFrameRecord(actor)
        if entry.Projected and entry.PC==pc then return entry end
        entry.Projected=true;entry.PC=pc;entry.OnScreen=false;entry.ProjectionReason="unavailable"
        if not entry.Alive or not entry.Location then return entry end
        local ok,head,feet=pcall(ESPShared.ActorProbeLocations,actor,entry)
        if not ok then return entry end
        entry.RawHead=entry.RawHead or g_vipserver_ESPV2(0,0)
        entry.RawFeet=entry.RawFeet or g_vipserver_ESPV2(0,0)
        local hp,hr=ESPShared.ProjectRaw(pc,head,entry.RawHead)
        local fp,fr=ESPShared.ProjectRaw(pc,feet,entry.RawFeet)
        if hp then entry.RawHead=hp end;if fp then entry.RawFeet=fp end
        entry.HasHead=hp~=nil;entry.HasFeet=fp~=nil
        local width,height=ESPShared.ViewSize(pc)
        entry.OnScreen=g_vipserver_ESPActorOnScreen(hp,fp,0,0,width,height)
        if entry.OnScreen then entry.ProjectionReason="visible"
        elseif hp or fp or hr=="offscreen" or fr=="offscreen" then entry.ProjectionReason="offscreen" end
        return entry
    end
    function ESPShared.CanvasBounds(pc,state)
        local width,height=ESPShared.ViewSize(pc)
        local sx,sy,ox,oy=ESPShared.CanvasTransform(state)
        local maxX,maxY=ox+width*sx,oy+height*sy
        if ESPShared.Finite(state.ViewportW) and state.ViewportW>1 then maxX=math.min(maxX,ox+state.ViewportW) end
        if ESPShared.Finite(state.ViewportH) and state.ViewportH>1 then maxY=math.min(maxY,oy+state.ViewportH) end
        return ox,oy,maxX,maxY
    end
    function ESPShared.ProjectActor(pc,actor,state)
        local entry=ESPShared.ProbeActor(pc,actor)
        if not entry.OnScreen then return nil,nil,false,entry.ProjectionReason end
        local sx,sy,ox,oy=ESPShared.CanvasTransform(state)
        local prefix=state==g_vipserver_ShotESP and "V2" or "V1"
        local function convert(raw,field)
            local p=entry[field] or g_vipserver_ESPV2(0,0);entry[field]=p
            p.X=raw.X*sx+ox;p.Y=raw.Y*sy+oy;return p
        end
        local head=entry.HasHead and convert(entry.RawHead,prefix.."Head") or nil
        local feet=entry.HasFeet and convert(entry.RawFeet,prefix.."Feet") or nil
        local minX,minY,maxX,maxY=ESPShared.CanvasBounds(pc,state)
        local visible=g_vipserver_ESPActorOnScreen(head,feet,minX,minY,maxX,maxY)
        return head,feet,visible,visible and "visible" or "offscreen"
    end
    ESPShared.BehindColors={
        Real=g_vipserver_ESPColor(1.00,0.52,0.12,1.0),
        Bot=g_vipserver_ESPColor(0.82,0.30,1.00,1.0),
    }
    ESPShared._ViewYawByPC=setmetatable({},{__mode="k"})
    function ESPShared.RotationYaw(rot)
        if rot==nil then return nil end
        local ok,yaw=pcall(function() return tonumber(rot.Yaw) end)
        if ok and ESPShared.Finite(yaw) then return yaw end
        ok,yaw=pcall(function() return tonumber(rot.yaw) end)
        if ok and ESPShared.Finite(yaw) then return yaw end
        ok,yaw=pcall(function()
            local fn=rot.GetYaw
            if type(fn)=="function" then return tonumber(fn(rot)) end
        end)
        if ok and ESPShared.Finite(yaw) then return yaw end
        return nil
    end
    function ESPShared.GetViewYaw(pc,me)
        if not ESPShared.ProjectionControllerValid(pc) then return nil end
        local frame=ESPShared.Frame
        local now=frame.Active and frame.Now or g_vipserver_ESPNow()
        local cache=ESPShared._ViewYawByPC[pc]
        if frame.Active and cache and cache.Yaw~=nil and cache.At==now then
            return cache.Yaw
        end
        local yaw=nil
        local camManager=nil
        pcall(function()
            if GameplayStaticsESP and GameplayStaticsESP.GetPlayerCameraManager then
                camManager=GameplayStaticsESP.GetPlayerCameraManager(pc,0)
            end
        end)
        if not g_vipserver_ESPValid(camManager) then pcall(function() camManager=pc.PlayerCameraManager end) end
        if not g_vipserver_ESPValid(camManager) then
            pcall(function()
                if type(pc.GetPlayerCameraManager)=="function" then camManager=pc:GetPlayerCameraManager() end
            end)
        end
        if g_vipserver_ESPValid(camManager) then
            local ok,rot=pcall(function() return camManager:GetCameraRotation() end)
            if ok then yaw=ESPShared.RotationYaw(rot) end
            if yaw==nil then
                ok,rot=pcall(function() return camManager.CameraRotation end)
                if ok then yaw=ESPShared.RotationYaw(rot) end
            end
            if yaw==nil then
                local pov=nil
                pcall(function()
                    if type(camManager.GetCameraCachePOV)=="function" then pov=camManager:GetCameraCachePOV() end
                end)
                if pov==nil then
                    pcall(function()
                        if camManager.CameraCache then pov=camManager.CameraCache.POV end
                    end)
                end
                if pov then
                    pcall(function() yaw=ESPShared.RotationYaw(pov.Rotation) or ESPShared.RotationYaw(pov) end)
                end
            end
        end
        if yaw==nil then
            local ok,rot=pcall(function()
                if type(pc.GetControlRotation)=="function" then return pc:GetControlRotation() end
            end)
            if ok then yaw=ESPShared.RotationYaw(rot) end
        end
        if yaw==nil then
            local ok,rot=pcall(function() return pc.ControlRotation end)
            if ok then yaw=ESPShared.RotationYaw(rot) end
        end
        if yaw==nil then
            local ok,a,b=pcall(function()
                if type(pc.GetPlayerViewPoint)=="function" then return pc:GetPlayerViewPoint() end
            end)
            if ok then yaw=ESPShared.RotationYaw(b) or ESPShared.RotationYaw(a) end
        end
        if yaw==nil then
            local ok,rot=pcall(function()
                if type(pc.GetCameraRotation)=="function" then return pc:GetCameraRotation() end
            end)
            if ok then yaw=ESPShared.RotationYaw(rot) end
        end
        if yaw==nil and me~=nil then
            local ok,rot=pcall(function() return me:GetActorRotation() end)
            if ok then yaw=ESPShared.RotationYaw(rot) end
            if yaw==nil then
                ok,rot=pcall(function() return me:K2_GetActorRotation() end)
                if ok then yaw=ESPShared.RotationYaw(rot) end
            end
            if yaw==nil then
                ok,rot=pcall(function() return me:GetBaseAimRotation() end)
                if ok then yaw=ESPShared.RotationYaw(rot) end
            end
            if yaw==nil then
                ok,rot=pcall(function() return me.Rotation end)
                if ok then yaw=ESPShared.RotationYaw(rot) end
            end
            if yaw==nil then
                ok,rot=pcall(function() return me.ActorRotation end)
                if ok then yaw=ESPShared.RotationYaw(rot) end
            end
        end
        if yaw==nil and cache and cache.Yaw~=nil and ESPShared.Finite(cache.At)
        and now>=cache.At and now-cache.At<=0.5 then
            yaw=cache.Yaw
        end
        if yaw~=nil then
            yaw=((yaw%360.0)+360.0)%360.0
            ESPShared._ViewYawByPC[pc]={Yaw=yaw,At=now}
        end
        return yaw
    end
    function ESPShared.BehindEdge(pc,actor,state,rearArcDegrees)
        if not ESPShared.ProjectionControllerValid(pc) then return nil end
        local me=g_vipserver_ESPGetLocalCharacter()
        if not g_vipserver_ESPValid(me) then return nil end
        local mineEntry=ESPShared.GetFrameRecord(me)
        local actorEntry=ESPShared.GetFrameRecord(actor)
        local mx,my,mz=ESPShared.VectorValues(mineEntry.Location)
        local tx,ty,tz=ESPShared.VectorValues(actorEntry.Location)
        local forwardLimit=-0.12
        local fullCircle=false
        if ESPShared.Finite(rearArcDegrees) then
            local arc=math.max(0.0,math.min(360.0,rearArcDegrees))
            if arc>=359.999 then
                fullCircle=true
            else
                forwardLimit=math.cos((180.0-arc*0.5)*math.pi/180.0)
            end
        end
        if not fullCircle then
            if not mx or not tx then return nil end
            local rot=nil
            pcall(function() rot=pc:GetControlRotation() end)
            if not rot then return nil end
            local okYaw,yaw=pcall(function() return tonumber(rot.Yaw) end)
            if not okYaw or not yaw then return nil end
            local dx,dy=tx-mx,ty-my
            local flat=math.sqrt(dx*dx+dy*dy)
            if flat<50.0 then return nil end
            local rad=yaw*math.pi/180.0
            local fx,fy=math.cos(rad),math.sin(rad)
            local forward=(dx*fx+dy*fy)/flat
            if forward>forwardLimit then return nil end
            local rx,ry=-fy,fx
            local side=(dx*rx+dy*ry)/flat
            local minX,minY,maxX,maxY=ESPShared.CanvasBounds(pc,state)
            local margin=16.0
            local x=side>=0 and (maxX-margin) or (minX+margin)
            local h=maxY-minY
            local lift=ESPShared.SafeNumber((tz-mz)/700.0,-0.75,0.75)
            local y=(minY+maxY)*0.5-lift*h*0.34
            return x,y,side,forward
        end
        local dx,dy,dz=0.0,0.0,0.0
        local flat=0.0
        if mx and tx then
            dx,dy,dz=tx-mx,ty-my,tz-mz
            flat=math.sqrt(dx*dx+dy*dy)
        end
        local minX,minY,maxX,maxY=ESPShared.CanvasBounds(pc,state)
        if not (ESPShared.Finite(minX) and ESPShared.Finite(minY)
        and ESPShared.Finite(maxX) and ESPShared.Finite(maxY)
        and maxX-minX>2.0 and maxY-minY>2.0) then
            local w,h=ESPShared.ViewSize(pc)
            w=ESPShared.SafeNumber(w,2400.0,1.0,1e6)
            h=ESPShared.SafeNumber(h,1080.0,1.0,1e6)
            minX,minY,maxX,maxY=0.0,0.0,w,h
        end
        local margin=math.min(16.0,(maxX-minX)*0.25,(maxY-minY)*0.25)
        local raw=nil
        if actorEntry.HasHead then raw=actorEntry.RawHead end
        if raw==nil and actorEntry.HasFeet then raw=actorEntry.RawFeet end
        if raw~=nil and ESPShared.Finite(raw.X) and ESPShared.Finite(raw.Y)
        and math.abs(raw.X)<1e7 and math.abs(raw.Y)<1e7 then
            local sx,sy,ox,oy=ESPShared.CanvasTransform(state)
            local px=raw.X*sx+ox
            local py=raw.Y*sy+oy
            if ESPShared.Finite(px) and ESPShared.Finite(py) then
                local x=math.max(minX+margin,math.min(maxX-margin,px))
                local y=math.max(minY+margin,math.min(maxY-margin,py))
                return x,y,0.0,0.0
            end
        end
        if flat<0.001 then
            if not mx or not tx then
                return maxX-margin,(minY+maxY)*0.5,0.0,0.0
            end
            dx,dy,flat=1.0,0.0,1.0
        end
        local yaw=ESPShared.GetViewYaw(pc,me)
        if yaw==nil then yaw=0.0 end
        local rad=yaw*math.pi/180.0
        local fx,fy=math.cos(rad),math.sin(rad)
        local forward=(dx*fx+dy*fy)/flat
        local rx,ry=-fy,fx
        local side=(dx*rx+dy*ry)/flat
        local x=side>=0 and (maxX-margin) or (minX+margin)
        local h=maxY-minY
        local lift=ESPShared.SafeNumber((tz-mz)/700.0,-0.75,0.75)
        local y=(minY+maxY)*0.5-lift*h*0.34
        return x,y,side,forward
    end
    local function g_vipserver_ESPSetFont(textWidget, size)
        if not g_vipserver_ESPValid(textWidget) then return end
        g_vipserver_ESPGetTemplateTextStyle()
        pcall(function()
            local f = textWidget.Font or g_vipserver_ShotESP.TemplateFont
            if f then
                if g_vipserver_ESPValid(g_vipserver_ShotESP.TemplateFontObject) then
                    pcall(function() f.FontObject = g_vipserver_ShotESP.TemplateFontObject end)
                end
                if g_vipserver_ShotESP.TemplateTypeface then
                    pcall(function() f.TypefaceFontName = g_vipserver_ShotESP.TemplateTypeface end)
                end
                pcall(function() f.Size = size end)
                if f.OutlineSettings then
                    pcall(function()
                        local os = f.OutlineSettings
                        os.OutlineSize = 0
                        os.OutlineColor = ESP_TEXT_CLEAR
                        f.OutlineSettings = os
                    end)
                end
                pcall(function() textWidget:SetFont(f) end)
                pcall(function() textWidget.Font = f end)
            end
            if textWidget.SetShadowOffset then
                pcall(function() textWidget:SetShadowOffset(g_vipserver_ESPV2(0.0,0.0)) end)
            end
            if textWidget.SetShadowColorAndOpacity then
                pcall(function() textWidget:SetShadowColorAndOpacity(ESP_TEXT_CLEAR) end)
            end
        end)
    end
    local function g_vipserver_ESPSetTextColor(textWidget, color)
        if not g_vipserver_ESPValid(textWidget) or not color then return end
        local applied = false
        pcall(function()
            local sc = textWidget.ColorAndOpacity or g_vipserver_ShotESP.TemplateColorAndOpacity or (SlateColor and SlateColor())
            if sc then
                sc.SpecifiedColor = color
                pcall(function() sc.ColorUseRule = 0 end)
                local check = sc.SpecifiedColor
                if check and tonumber(check.A) and tonumber(check.A) > 0 then
                    textWidget:SetColorAndOpacity(sc)
                    pcall(function() textWidget.ColorAndOpacity = sc end)
                    applied = true
                end
            end
        end)
        if not applied then
            pcall(function() textWidget:SetColorAndOpacity(color) end)
        end
        pcall(function() if textWidget.SetOpacity then textWidget:SetOpacity(1.0) end end)
        pcall(function() if textWidget.SetRenderOpacity then textWidget:SetRenderOpacity(1.0) end end)
    end
    local function g_vipserver_ESPApplyTextShadow(textWidget, color)
        if not g_vipserver_ESPValid(textWidget) then return end
        pcall(function()
            if textWidget.SetShadowOffset then
                textWidget:SetShadowOffset(g_vipserver_ESPV2(1.0, 1.0))
            end
            if textWidget.SetShadowColorAndOpacity then
                textWidget:SetShadowColorAndOpacity(color or ESP_TEXT_SHADOW)
            end
        end)
    end
    local function g_vipserver_ESPCreateLine(color,parent)
        local canvas = parent or g_vipserver_ESPGetCanvas()
        if not g_vipserver_ESPValid(canvas) then return nil end
        local budget = g_vipserver_ShotESP.BuildRemaining
        if budget ~= nil then
            if budget <= 0 then return nil end
            g_vipserver_ShotESP.BuildRemaining = budget - 1
        end
        local pooled=canvas==g_vipserver_ShotESP.Canvas and ESPWidgetPool.Take(ESPWidgetPool.V2,"Line",canvas)
        if pooled then
            local ok=pcall(function() pooled.Widget:SetBrushColor(color) end)
            if ok then pooled.Visible=false;return pooled end
            pcall(function() pooled.Widget:RemoveFromParent() end)
        end
        local border = nil
        pcall(function() border = CGame:NewObjectFromPath("/Script/UMG.Border", canvas) end)
        if not g_vipserver_ESPValid(border) then return nil end
        pcall(function()
            border:SetBrushColor(color)
            border:SetWidgetVisibility(UEnums.ESlateVisibility.SelfHitTestInvisible)
            border:SetRenderTransformPivot(g_vipserver_ESPV2(0.0, 0.5))
        end)
        local slot = nil
        pcall(function() slot = canvas:AddChildToCanvas(border) end)
        if not slot then g_vipserver_ESPDestroyWidgetData({Widget=border}) return nil end
        pcall(function() slot:SetAutoSize(false) slot:SetZOrder(30) end)
        local data={Widget=border, Slot=slot}
        if canvas==g_vipserver_ShotESP.Canvas then ESPWidgetPool.Tag(ESPWidgetPool.V2,"Line",canvas,data) end
        return data
    end
    local function g_vipserver_ESPDrawLine(data, x1, y1, x2, y2, thickness)
        if not data or not data.Widget or not data.Slot then return false end
        local dx, dy = x2-x1, y2-y1
        local len = math.sqrt(dx*dx + dy*dy)
        if len < 1 then
            if data.Visible ~= false then
                pcall(function() data.Widget:SetWidgetVisibility(UEnums.ESlateVisibility.Collapsed) end)
                data.Visible = false
            end
            return false
        end
        local angle = ((math.atan2 and math.atan2(dy, dx)) or math.atan(dy, dx)) * 180.0 / math.pi
        local unchanged=data.Visible==true and data.X1 and
        math.abs(data.X1-x1)<0.25 and math.abs(data.Y1-y1)<0.25 and
        math.abs(data.X2-x2)<0.25 and math.abs(data.Y2-y2)<0.25 and
        math.abs((data.Thickness or 0)-thickness)<0.05
        if unchanged then return true end
        local setterOK=pcall(function()
            if data.VectorReuseDisabled then
                data.Slot:SetPosition(g_vipserver_ESPV2(x1, y1 - thickness*0.5))
                data.Slot:SetSize(g_vipserver_ESPV2(len, thickness))
            else
                data.PosVec=data.PosVec or g_vipserver_ESPV2(x1, y1 - thickness*0.5)
                data.SizeVec=data.SizeVec or g_vipserver_ESPV2(len, thickness)
                data.PosVec.X=x1;data.PosVec.Y=y1-thickness*0.5
                data.SizeVec.X=len;data.SizeVec.Y=thickness
                data.Slot:SetPosition(data.PosVec)
                data.Slot:SetSize(data.SizeVec)
            end
            data.Widget:SetRenderAngle(angle)
            if not data.Visible then data.Widget:SetWidgetVisibility(UEnums.ESlateVisibility.SelfHitTestInvisible) end
        end)
        if not setterOK and not data.VectorReuseDisabled then
            data.VectorReuseDisabled=true;data.PosVec=nil;data.SizeVec=nil
            setterOK=pcall(function()
                data.Slot:SetPosition(g_vipserver_ESPV2(x1, y1 - thickness*0.5))
                data.Slot:SetSize(g_vipserver_ESPV2(len, thickness))
                data.Widget:SetRenderAngle(angle)
                if not data.Visible then data.Widget:SetWidgetVisibility(UEnums.ESlateVisibility.SelfHitTestInvisible) end
            end)
        end
        if not setterOK then data.Broken=true return false end
        data.Broken=false
        data.X1,data.Y1,data.X2,data.Y2,data.Thickness=x1,y1,x2,y2,thickness
        data.Visible=true
        return true
    end
    local function g_vipserver_ESPHide(data)
        if data and data.Visible~=false and data.Widget then
            local ok=pcall(function() data.Widget:SetWidgetVisibility(UEnums.ESlateVisibility.Collapsed) end)
            if not ok then data.Broken=true end
            data.Visible=false
        end
    end
    local function g_vipserver_ESPDestroyGroup(group)
        if not group then return end
        for _, data in ipairs(group) do g_vipserver_ESPDestroyWidgetData(data) end
    end
    local function g_vipserver_ESPGroupHealthy(group)
        if not group then return false end
        local now = g_vipserver_ShotESP.Now
        local validate = not group.ValidatedAt or now < group.ValidatedAt or now-group.ValidatedAt >= 0.35
        for _, data in ipairs(group) do
            if data.Broken or (validate and not g_vipserver_ESPValid(data.Widget)) then return false end
        end
        if validate then group.ValidatedAt = now end
        return true
    end
    local function g_vipserver_ESPLineGroup(registry, key, count, color, parent)
        local group = registry[key]
        if group and not g_vipserver_ESPGroupHealthy(group) then
            g_vipserver_ESPDestroyGroup(group)
            group = nil
        end
        if not group or #group > count then
            g_vipserver_ESPDestroyGroup(group)
            group = {}
            registry[key] = group
        end
        while #group < count do
            local data = g_vipserver_ESPCreateLine(color, parent)
            if not data then return nil end
            group[#group + 1] = data
            g_vipserver_ESPHide(data)
        end
        return group
    end
    local function g_vipserver_ESPApplyGroupTheme(group,theme,kind)
        if not group or group.ThemeKey==theme.Key then return end
        local ok=pcall(function()
            for i,piece in ipairs(group) do
                local color=theme.Main
                if kind=="Header" then
                    if i>=23 then
                        color=theme.Background
                    elseif i>=9 and i<=14 then
                        color=theme.Accent or theme.Light
                    elseif i>=15 and i<=22 then
                        color=theme.Light
                    elseif i==1 then
                        color=theme.Accent or theme.Light
                    elseif i==2 or i==8 then
                        color=theme.Light
                    elseif i==4 or i==5 or i==6 then
                        color=theme.BorderDark or theme.Main
                    end
                elseif kind=="Arcs" then
                    if i>=11 and i<=20 then color=theme.Light end
                elseif kind=="Footer" then
                    if i<=4 then color=theme.Light end
                elseif kind=="Health" then
                    if i==1 then color=theme.Background
                    elseif i>=10 then color=theme.Light
                    else color=theme.Empty end
                end
                piece.Widget:SetBrushColor(color)
            end
        end)
        if ok then group.ThemeKey=theme.Key end
    end
    local function g_vipserver_ESPHideGroup(group)
        if not group then return end
        for _, data in ipairs(group) do g_vipserver_ESPHide(data) end
    end
    local g_vipserver_ESPHealthRatio
    local function g_vipserver_ESPSetGroupVisible(group,visible)
        if not group or group.GroupVisible==visible then return end
        for _,data in ipairs(group) do
            if visible then
                pcall(function() data.Widget:SetWidgetVisibility(UEnums.ESlateVisibility.SelfHitTestInvisible) end)
                data.Visible=true
            else g_vipserver_ESPHide(data) end
        end
        group.GroupVisible=visible
    end
    local function g_vipserver_ESPCreateDecorationRoot(poolKind)
        local canvas=g_vipserver_ESPGetCanvas()
        if not g_vipserver_ESPValid(canvas) then return nil end
        poolKind=poolKind or "Decor"
        local pooled=ESPWidgetPool.Take(ESPWidgetPool.V2,poolKind,canvas)
        if pooled then
            local ok=pcall(function()
                pooled.Slot:SetZOrder(poolKind=="Header" and 30 or 29)
                pooled.Widget:SetRenderScale(g_vipserver_ESPV2(1.0,1.0))
                pooled.Widget:SetWidgetVisibility(UEnums.ESlateVisibility.SelfHitTestInvisible)
            end)
            if ok then pooled.Visible=true;return pooled end
            pcall(function() pooled.Widget:RemoveFromParent() end)
        end
        local root=nil
        pcall(function() root=CGame:NewObjectFromPath("/Script/UMG.CanvasPanel",canvas) end)
        if not g_vipserver_ESPValid(root) then return nil end
        local slot=nil
        pcall(function() slot=canvas:AddChildToCanvas(root) end)
        if not slot then g_vipserver_ESPDestroyWidgetData({Widget=root}) return nil end
        pcall(function()
            slot:SetAutoSize(false)
            slot:SetSize(g_vipserver_ESPV2(1000.0,1400.0))
            slot:SetZOrder(29)
            root:SetRenderTransformPivot(g_vipserver_ESPV2(0.0,0.0))
            root:SetWidgetVisibility(UEnums.ESlateVisibility.SelfHitTestInvisible)
        end)
        return ESPWidgetPool.Tag(ESPWidgetPool.V2,poolKind,canvas,{Widget=root,Slot=slot,Groups={},Visible=true})
    end
    local function g_vipserver_ESPDecorGroup(data,name,count,color)
        return g_vipserver_ESPLineGroup(data.Groups,name,count,color,data.Widget)
    end
    local function g_vipserver_ESPBuildArcs(data)
        local group=g_vipserver_ESPDecorGroup(data,"Arcs",26,ESP_REAL)
        if not group then return nil end
        if group.Built then return group end
        local cx,cy,half,ry=500.0,385.0,268.0,180.0
        local redThickness={6.0,10.5,15.0,10.5,6.0}
        local whiteThickness={3.0,5.25,7.5,5.25,3.0}
        local index=1
        for _,side in ipairs({-1,1}) do
            local previous=nil
            for step=0,5 do
                local angle=(-70+step*28)*math.pi/180
                local p={X=cx+side*half*math.cos(angle),Y=cy+ry*math.sin(angle)}
                if previous then
                    g_vipserver_ESPDrawLine(group[index],previous.X,previous.Y,p.X,p.Y,redThickness[step])
                    index=index+1
                end
                previous=p
            end
        end
        local tickIndex=21
        for _,side in ipairs({-1,1}) do
            local x=cx+side*half*1.02
            for _,oy in ipairs({-24.0,0.0,24.0}) do
                g_vipserver_ESPDrawLine(group[tickIndex],x-side*5.0,cy+oy,x+side*2.0,cy+oy,2.2)
                tickIndex=tickIndex+1
            end
        end
        local ih,ir=half*.82,ry*.76
        for _,side in ipairs({-1,1}) do
            local previous=nil
            for step=0,5 do
                local angle=(-54+step*(108/5))*math.pi/180
                local p={X=cx+side*ih*math.cos(angle),Y=cy+ir*math.sin(angle)}
                if previous then
                    pcall(function() group[index].Widget:SetBrushColor(ESP_WHITE) end)
                    g_vipserver_ESPDrawLine(group[index],previous.X,previous.Y,p.X,p.Y,whiteThickness[step])
                    index=index+1
                end
                previous=p
            end
        end
        group.Built=true group.GroupVisible=true
        return group
    end
    local function g_vipserver_ESPBuildHealth(data)
        local group=g_vipserver_ESPDecorGroup(data,"Health",11,ESP_REAL)
        if not group then return nil end
        if group.Built then return group end
        local x,barBottom,barTop,barW=700.0,1120.0,564.0,60.0
        pcall(function()
            for i=1,11 do group[i].Widget:SetBrushColor(ESP_REAL) end
        end)
        g_vipserver_ESPDrawLine(group[1],x,barTop,x,barBottom,barW)
        local sh=(barBottom-barTop)/8
        for i=1,8 do
            local y1=barBottom-(i-1)*sh-2
            local y2=barBottom-i*sh+2
            g_vipserver_ESPDrawLine(group[i+1],x,y1,x,y2,barW*.64)
        end
        g_vipserver_ESPDrawLine(group[10],x-barW*.5,barTop,x+barW*.5,barTop,2.0)
        g_vipserver_ESPDrawLine(group[11],x-barW*.5,barBottom,x+barW*.5,barBottom,2.0)
        group.Built=true group.GroupVisible=true group.Filled=-1
        return group
    end
    local function g_vipserver_ESPBuildFooter(data)
        local group=g_vipserver_ESPDecorGroup(data,"Footer",6,ESP_WHITE)
        if not group then return nil end
        if group.Built then return group end
        local cx,y,w=500.0,1243.0,394.0
        local s={{cx-w*.5,y,cx-w*.29,y},{cx-w*.5,y,cx-w*.58,y-7},{cx+w*.29,y,cx+w*.5,y},{cx+w*.5,y,cx+w*.58,y-7},{cx-w*.23,y,cx-w*.19,y},{cx+w*.19,y,cx+w*.23,y}}
        for i,v in ipairs(s) do pcall(function() group[i].Widget:SetBrushColor(i>=5 and ESP_REAL or ESP_WHITE) end) g_vipserver_ESPDrawLine(group[i],v[1],v[2],v[3],v[4],i>=5 and 2.2 or 1.6) end
        group.Built=true group.GroupVisible=true
        return group
    end
    local function g_vipserver_ESPUpdateDecoration(key,character,head,feet,opt,stage,isBot)
        local enabled=opt.Name or opt.Box or opt.Health or opt.Distance
        local data=g_vipserver_ShotESP.Decorations[key]
        if not enabled or not head or not feet then
            if data and data.Visible~=false then pcall(function() data.Widget:SetWidgetVisibility(UEnums.ESlateVisibility.Collapsed) end) data.Visible=false end
            return
        end
        if not data or not g_vipserver_ESPValid(data.Widget) then
            g_vipserver_ESPDestroyWidgetData(data)
            data=g_vipserver_ESPCreateDecorationRoot()
            g_vipserver_ShotESP.Decorations[key]=data
        end
        if not data then return end
        local h=math.abs(feet.Y-head.Y)
        if h<8 then return end
        local scale=h/1000.0
        local x,y=head.X-500.0*scale,head.Y-200.0*scale
        local moved=not data.X or math.abs(data.X-x)>=.25 or math.abs(data.Y-y)>=.25
        local scaled=not data.Scale or math.abs(data.Scale-scale)>=.001
        if moved then
            local ok=pcall(function() data.Slot:SetPosition(g_vipserver_ESPV2(x,y)) end)
            if ok then data.X,data.Y=x,y end
        end
        if scaled then
            local ok=pcall(function() data.Widget:SetRenderScale(g_vipserver_ESPV2(scale,scale)) end)
            if ok then data.Scale=scale else data.Scale=nil end
        end
        if data.Visible~=true then
            local ok=pcall(function() data.Widget:SetWidgetVisibility(UEnums.ESlateVisibility.SelfHitTestInvisible) end)
            if ok then data.Visible=true end
        end
        if data.Groups.Header then g_vipserver_ESPSetGroupVisible(data.Groups.Header, false) end
        local theme=g_vipserver_ESPTheme(isBot)
        local arcs=data.Groups.Arcs
        if opt.Box then arcs=g_vipserver_ESPBuildArcs(data) end
        if arcs then g_vipserver_ESPApplyGroupTheme(arcs,theme,"Arcs") end
        g_vipserver_ESPSetGroupVisible(arcs,opt.Box==true)
        local health=data.Groups.Health
        if opt.Health then health=g_vipserver_ESPBuildHealth(data) end
        local healthTypeChanged=health and health.ThemeKey~=theme.Key
        if health then g_vipserver_ESPApplyGroupTheme(health,theme,"Health") end
        g_vipserver_ESPSetGroupVisible(health,opt.Health==true)
        if health and opt.Health then
            local filled=math.ceil(g_vipserver_ESPHealthRatio(character)*8-.001)
            if health.Filled~=filled or healthTypeChanged then
                local ok=pcall(function() for i=1,8 do health[i+1].Widget:SetBrushColor(i<=filled and theme.Main or theme.Empty) end end)
                if ok then health.Filled=filled end
            end
        end
        local footer=data.Groups.Footer
        if opt.Distance then footer=g_vipserver_ESPBuildFooter(data) end
        if footer then g_vipserver_ESPApplyGroupTheme(footer,theme,"Footer") end
        g_vipserver_ESPSetGroupVisible(footer,opt.Distance==true)
    end
    local function g_vipserver_ESPUpdateHeaderFrame(key,head,feet,enabled,isBot)
        local group=g_vipserver_ShotESP.Headers[key]
        if not enabled or not head or not feet then g_vipserver_ESPHideGroup(group) return end
        local h=math.abs(feet.Y-head.Y)
        local w=math.max(68.0,math.min(232.0,h*0.315))
        local cached=g_vipserver_ShotESP.Names[key] and g_vipserver_ShotESP.Names[key].CachedName or ""
        w=math.max(w,math.min(232.0,28.0+#tostring(cached)*6.0))
        local hh=math.max(18.0,math.min(48.0,h*0.070))
        local headGap=math.max(4.0,math.min(10.0,h*0.025))
        local cx=head.X
        local b=head.Y-headGap
        local t=b-hh
        local cy=(t+b)*0.5
        local l,r=cx-w*0.5,cx+w*0.5
        local cut=hh*0.28
        local root = g_vipserver_ShotESP.HeaderRoots[key]
        if not root or not g_vipserver_ESPValid(root.Widget) then
            g_vipserver_ESPDestroyGroup(group)
            g_vipserver_ShotESP.Headers[key] = nil
            group = nil
            g_vipserver_ESPDestroyWidgetData(root)
            root = g_vipserver_ESPCreateDecorationRoot("Header")
            g_vipserver_ShotESP.HeaderRoots[key] = root
            if not root then return end
            group=root.Groups.__Header
            root.Groups.__Header=nil
            g_vipserver_ShotESP.Headers[key]=group
            pcall(function() root.Slot:SetZOrder(30) end)
        end
        local rootY = b
        local moved = not root.X or math.abs(root.X-cx) >= 0.25 or math.abs(root.Y-rootY) >= 0.25
        if moved then
            local ok = pcall(function() root.Slot:SetPosition(g_vipserver_ESPV2(cx,rootY)) end)
            if ok then root.X,root.Y = cx,rootY end
        end
        local theme=g_vipserver_ESPTheme(isBot)
        local ready = group and #group == 57
        if ready then g_vipserver_ESPApplyGroupTheme(group,theme,"Header") end
        if ready and group.Width and math.abs(group.Width-w) < 0.25 and math.abs(group.Height-hh) < 0.25 then
            local healthy = g_vipserver_ESPGroupHealthy(group)
            if healthy then
                for _, piece in ipairs(group) do
                    if piece.Drawn then
                        if piece.Visible ~= true then
                            local ok = pcall(function() piece.Widget:SetWidgetVisibility(UEnums.ESlateVisibility.SelfHitTestInvisible) end)
                            if ok then piece.Visible = true end
                        end
                    else g_vipserver_ESPHide(piece) end
                end
                return
            end
        end
        group=g_vipserver_ESPLineGroup(g_vipserver_ShotESP.Headers,key,57,ESP_REAL,root.Widget)
        if not group then return end
        cx, b, t, cy = 0.0, 0.0, -hh, -hh*0.5
        l, r = -w*0.5, w*0.5
        local seg={{l+cut,t,r-cut,t},{r-cut,t,r,t+cut},{r,t+cut,r,b-cut},{r,b-cut,r-cut,b},{r-cut,b,l+cut,b},{l+cut,b,l,b-cut},{l,b-cut,l,t+cut},{l,t+cut,l+cut,t}}
        if not group.HeaderStyled then
            local ok=pcall(function() for i=23,57 do group[i].Slot:SetZOrder(0) end end)
            if ok then group.HeaderStyled=true end
        end
        g_vipserver_ESPApplyGroupTheme(group,theme,"Header")
        for i,s in ipairs(seg) do g_vipserver_ESPDrawLine(group[i],s[1],s[2],s[3],s[4],2.6) end
        g_vipserver_ESPDrawLine(group[9],l+cut*1.05,t,l+w*0.16,t,1.8)
        g_vipserver_ESPDrawLine(group[10],r-w*0.16,t,r-cut*1.05,t,1.8)
        g_vipserver_ESPDrawLine(group[11],l+cut*1.05,b,l+w*0.16,b,1.8)
        g_vipserver_ESPDrawLine(group[12],r-w*0.16,b,r-cut*1.05,b,1.8)
        g_vipserver_ESPDrawLine(group[13],cx-cut*0.7,b,cx,b+cut,2.4)
        g_vipserver_ESPDrawLine(group[14],cx,b+cut,cx+cut*0.7,b,2.4)
        local co=cut*0.70
        g_vipserver_ESPDrawLine(group[15],l-co*1.9,cy,l-co*1.25,cy-co,2.6)
        g_vipserver_ESPDrawLine(group[16],l-co*1.9,cy,l-co*1.25,cy+co,2.6)
        g_vipserver_ESPDrawLine(group[17],r+co*1.9,cy,r+co*1.25,cy-co,2.6)
        g_vipserver_ESPDrawLine(group[18],r+co*1.9,cy,r+co*1.25,cy+co,2.6)
        g_vipserver_ESPDrawLine(group[19],l-co*2.8,cy,l-co*2.15,cy-co,2.6)
        g_vipserver_ESPDrawLine(group[20],l-co*2.8,cy,l-co*2.15,cy+co,2.6)
        g_vipserver_ESPDrawLine(group[21],r+co*2.8,cy,r+co*2.15,cy-co,2.6)
        g_vipserver_ESPDrawLine(group[22],r+co*2.8,cy,r+co*2.15,cy+co,2.6)
        g_vipserver_ESPDrawLine(group[23],l+cut,cy,r-cut,cy,hh)
        g_vipserver_ESPDrawLine(group[24],l,cy,l+cut,cy,hh-2*cut)
        g_vipserver_ESPDrawLine(group[25],r-cut,cy,r,cy,hh-2*cut)
        local cornerSteps=8
        local bandH=cut/cornerSteps
        for i=1,cornerSteps do
            local inset=(i-1)*bandH
            local topY=t+(i-0.5)*bandH
            local bottomY=b-(i-0.5)*bandH
            local leftStart=l+cut-inset
            local rightEnd=r-cut+inset
            if inset>0.5 then
                g_vipserver_ESPDrawLine(group[25+i],leftStart,topY,l+cut+0.5,topY,bandH)
                g_vipserver_ESPDrawLine(group[33+i],r-cut-0.5,topY,rightEnd,topY,bandH)
                g_vipserver_ESPDrawLine(group[41+i],leftStart,bottomY,l+cut+0.5,bottomY,bandH)
                g_vipserver_ESPDrawLine(group[49+i],r-cut-0.5,bottomY,rightEnd,bottomY,bandH)
            else
                g_vipserver_ESPHide(group[25+i])
                g_vipserver_ESPHide(group[33+i])
                g_vipserver_ESPHide(group[41+i])
                g_vipserver_ESPHide(group[49+i])
            end
        end
        group.Width, group.Height = w, hh
        for _, piece in ipairs(group) do piece.Drawn = piece.Visible == true end
    end
    g_vipserver_ESPHealthRatio = function(character)
        local hp, maxHp = nil, nil
        pcall(function()
            hp = character.Health or character.HP or character.CurrentHealth
            maxHp = character.HealthMax or character.MaxHealth or character.MaxHP
            if not tonumber(hp) and character.GetHealth then hp=character:GetHealth() end
            if not tonumber(maxHp) and character.GetMaxHealth then maxHp=character:GetMaxHealth() end
        end)
        hp, maxHp = tonumber(hp), tonumber(maxHp)
        if not hp or not maxHp or maxHp <= 0 then return 1.0 end
        return math.max(0.0,math.min(1.0,hp/maxHp))
    end
    local g_vipserver_ESPBones = {
        head={"Head","head","head_01"}, neck={"neck_01","Neck","neck"}, pelvis={"pelvis","Pelvis"},
        ls={"upperarm_l","UpperArm_L","clavicle_l"}, le={"lowerarm_l","LowerArm_L"}, lw={"hand_l","Hand_L"},
        rs={"upperarm_r","UpperArm_R","clavicle_r"}, re={"lowerarm_r","LowerArm_R"}, rw={"hand_r","Hand_R"},
        lh={"thigh_l","Thigh_L","hip_l"}, lk={"calf_l","Calf_L","knee_l"}, la={"foot_l","Foot_L"},
        rh={"thigh_r","Thigh_R","hip_r"}, rk={"calf_r","Calf_R","knee_r"}, ra={"foot_r","Foot_R"}
    }
    local g_vipserver_ESPBoneLinks={{"head","neck"},{"neck","ls"},{"ls","le"},{"le","lw"},{"neck","rs"},{"rs","re"},{"re","rw"},{"neck","pelvis"},{"pelvis","lh"},{"lh","lk"},{"lk","la"},{"pelvis","rh"},{"rh","rk"},{"rk","ra"}}
    local function g_vipserver_ESPBoneScreen(pc, mesh, id, names, cache)
        local cached = cache[id]
        if cached then
            local ok, loc = pcall(function()
                if mesh.GetSocketLocation then return mesh:GetSocketLocation(cached)
                elseif mesh.GetBoneLocation then return mesh:GetBoneLocation(cached) end
            end)
            if ok and loc and tonumber(loc.X) then return g_vipserver_ESPProject(pc,loc) end
            cache[id] = nil
        end
        for _, name in ipairs(names) do
            local ok, loc = pcall(function()
                local exists = nil
                if mesh.DoesSocketExist then exists = mesh:DoesSocketExist(name)
                elseif mesh.GetBoneIndex then exists = (tonumber(mesh:GetBoneIndex(name)) or -1) >= 0 end
                if exists ~= false then
                    if mesh.GetSocketLocation then return mesh:GetSocketLocation(name)
                    elseif mesh.GetBoneLocation then return mesh:GetBoneLocation(name) end
                end
            end)
            if ok and loc and tonumber(loc.X) then
                cache[id] = name
                return g_vipserver_ESPProject(pc,loc)
            end
        end
        return nil
    end
    local function g_vipserver_ESPUpdateSkeleton(key, character, pc, enabled, isBot)
        local group = g_vipserver_ShotESP.Skeletons[key]
        if not enabled then g_vipserver_ESPHideGroup(group) return end
        local mesh = nil
        pcall(function() mesh=character.Mesh or (character.GetMesh and character:GetMesh()) end)
        if not g_vipserver_ESPValid(mesh) then g_vipserver_ESPHideGroup(group) return end
        if g_vipserver_ShotESP.BoneMeshes[key] ~= mesh then
            g_vipserver_ShotESP.BoneMeshes[key] = mesh
            g_vipserver_ShotESP.BoneNameCache[key] = {}
            g_vipserver_ShotESP.BonePoints[key] = {}
        end
        local points = g_vipserver_ShotESP.BonePoints[key]
        local cache = g_vipserver_ShotESP.BoneNameCache[key]
        local theme=g_vipserver_ESPTheme(isBot)
        group = g_vipserver_ESPLineGroup(g_vipserver_ShotESP.Skeletons,key,#g_vipserver_ESPBoneLinks,theme.Main)
        if not group then return end
        g_vipserver_ESPApplyGroupTheme(group,theme,"Skeleton")
        for id, names in pairs(g_vipserver_ESPBones) do
            points[id] = g_vipserver_ESPBoneScreen(pc,mesh,id,names,cache)
        end
        local ankle = points.la or points.ra
        local skeletonH = (points.head and ankle) and math.abs(ankle.Y-points.head.Y) or 360.0
        local thickness = math.max(1.0,math.min(2.8,skeletonH*0.0028))
        for i, link in ipairs(g_vipserver_ESPBoneLinks) do
            local a, b = points[link[1]], points[link[2]]
            if a and b then g_vipserver_ESPDrawLine(group[i],a.X,a.Y,b.X,b.Y,thickness)
            else g_vipserver_ESPHide(group[i]) end
        end
    end
    local function g_vipserver_ESPCreateNameTag(isBot)
        local canvas = g_vipserver_ESPGetCanvas()
        if not g_vipserver_ESPValid(canvas) then return nil end
        local pooled=ESPWidgetPool.Take(ESPWidgetPool.V2,"NameV2",canvas)
        if pooled then
            local theme=g_vipserver_ESPTheme(isBot)
            g_vipserver_ESPSetTextColor(pooled.Text,theme.Text)
            g_vipserver_ESPSetTextColor(pooled.DistanceText,theme.Accent or theme.Text)
            g_vipserver_ESPSetFont(pooled.Text,tonumber(_G.g_vipserver_VIPShotESP.NameFontSize) or 16,0)
            g_vipserver_ESPSetFont(pooled.DistanceText,tonumber(_G.g_vipserver_VIPShotESP.DistanceFontSize) or 20,0)
            g_vipserver_ESPApplyTextShadow(pooled.Text)
            g_vipserver_ESPApplyTextShadow(pooled.DistanceText)
            pooled.IsBot=isBot;pooled.ContainerVisible=false
            if pooled then return pooled end
        end
        local container, nameText, distanceText = nil, nil, nil
        pcall(function() container = CGame:NewObjectFromPath("/Script/UMG.CanvasPanel", canvas) end)
        if not g_vipserver_ESPValid(container) then return nil end
        pcall(function() nameText = CGame:NewObjectFromPath("/Script/UMG.TextBlock", container) end)
        pcall(function() distanceText = CGame:NewObjectFromPath("/Script/UMG.TextBlock", container) end)
        if not g_vipserver_ESPValid(nameText) or not g_vipserver_ESPValid(distanceText) then
            pcall(function() container:RemoveFromParent() end)
            return nil
        end
        pcall(function()
            nameText:SetText("")
            distanceText:SetText("")
            nameText:SetWidgetVisibility(UEnums.ESlateVisibility.SelfHitTestInvisible)
            distanceText:SetWidgetVisibility(UEnums.ESlateVisibility.SelfHitTestInvisible)
            if nameText.SetJustification then nameText:SetJustification(1) end
            if nameText.SetRenderTransformPivot then nameText:SetRenderTransformPivot(g_vipserver_ESPV2(.5,.5)) end
            if distanceText.SetJustification then distanceText:SetJustification(1) end
            if distanceText.SetRenderTransformPivot then distanceText:SetRenderTransformPivot(g_vipserver_ESPV2(.5,.5)) end
        end)
        local theme=g_vipserver_ESPTheme(isBot)
        g_vipserver_ESPSetTextColor(nameText, theme.Text)
        g_vipserver_ESPSetTextColor(distanceText, theme.Accent or theme.Text)
        g_vipserver_ESPSetFont(nameText, tonumber(_G.g_vipserver_VIPShotESP.NameFontSize) or 16, 0)
        g_vipserver_ESPSetFont(distanceText, tonumber(_G.g_vipserver_VIPShotESP.DistanceFontSize) or 20, 0)
        g_vipserver_ESPApplyTextShadow(nameText)
        g_vipserver_ESPApplyTextShadow(distanceText)
        local nameSlot, distanceSlot, mainSlot = nil, nil, nil
        pcall(function() nameSlot = container:AddChildToCanvas(nameText) end)
        pcall(function() distanceSlot = container:AddChildToCanvas(distanceText) end)
        if not nameSlot or not distanceSlot then
            pcall(function() container:RemoveFromParent() end)
            return nil
        end
        pcall(function() mainSlot = canvas:AddChildToCanvas(container) end)
        if not mainSlot then
            pcall(function() container:RemoveFromParent() end)
            return nil
        end
        pcall(function()
            mainSlot:SetAutoSize(false)
            mainSlot:SetAlignment(g_vipserver_ESPV2(0.0, 0.0))
            mainSlot:SetZOrder(65)
            nameSlot:SetAutoSize(true)
            nameSlot:SetAlignment(g_vipserver_ESPV2(0.5, 0.5))
            nameSlot:SetZOrder(1)
            distanceSlot:SetAutoSize(true)
            distanceSlot:SetAlignment(g_vipserver_ESPV2(0.5, 0.5))
            distanceSlot:SetZOrder(1)
        end)
        local data={
            Widget = container,
            Text = nameText,
            DistanceText = distanceText,
            TextSlot = nameSlot,
            DistanceSlot = distanceSlot,
            Slot = mainSlot,
            IsBot = isBot
        }
        return ESPWidgetPool.Tag(ESPWidgetPool.V2,"NameV2",canvas,data)
    end
    local function g_vipserver_ESPUpdateNameTag(key, character, headScreen, footScreen, isBot, distance, forceName, forceDistance)
        local showName = _G.g_vipserver_ESPOptions.Name == true
        local showDistance = _G.g_vipserver_ESPOptions.Distance == true
        if forceName~=nil then showName=forceName==true end
        if forceDistance~=nil then showDistance=forceDistance==true end
        local data = g_vipserver_ShotESP.Names[key]
        if data then
            data.LineEndX = nil
            data.LineEndY = nil
        end
        if not showName and not showDistance then
            if data and data.ContainerVisible~=false and g_vipserver_ESPValid(data.Widget) then pcall(function() data.Widget:SetWidgetVisibility(UEnums.ESlateVisibility.Collapsed) end) data.ContainerVisible=false end
            return
        end
        local name = nil
        if showName then
            local cached = data and data.CachedName
            if type(cached) == "string" and #cached > 0 then
                name = cached
            else
                name = g_vipserver_ESPResolvePlayerName(character)
                if data and type(name) == "string" and #name > 0 then
                    data.CachedName = name
                end
            end
            if not (type(name) == "string" and #name > 0) then
                name = isBot and "BOT" or "PLAYER"
            end
        else
            name = ""
        end
        if not headScreen then
            if data and g_vipserver_ESPValid(data.Widget) then
                pcall(function() data.Widget:SetWidgetVisibility(UEnums.ESlateVisibility.Collapsed) end)
                data.ContainerVisible=false
            end
            return
        end
        if not data or not g_vipserver_ESPValid(data.Widget) then
            g_vipserver_ESPDestroyWidgetData(data)
            data = g_vipserver_ESPCreateNameTag(isBot)
            g_vipserver_ShotESP.Names[key] = data
            if data and type(name)=="string" and #name>0 and name~="BOT" and name~="PLAYER" then
                data.CachedName = name
            end
        end
        if not data then return end
        if data.IsBot~=isBot then
            local theme=g_vipserver_ESPTheme(isBot)
            g_vipserver_ESPSetTextColor(data.Text,theme.Text)
            g_vipserver_ESPSetTextColor(data.DistanceText,theme.Accent or theme.Text)
            data.IsBot=isBot
        end
        local dist = math.max(0, math.floor((tonumber(distance) or 0) + 0.5))
        local distanceLabel = string.format("%dm", dist)
        local bodyH=(footScreen and math.abs(footScreen.Y-headScreen.Y)) or 120.0
        local charCount=#name
        pcall(function() if utf8 and utf8.len then charCount=utf8.len(name) or charCount end end)
        local w=math.max(68.0,math.min(232.0,bodyH*0.315))
        w=math.max(w,math.min(232.0,28.0+charCount*6.0))
        local hh=math.max(18.0,math.min(48.0,bodyH*0.070))
        local nameScale=math.max(0.80,math.min(1.18,math.min(bodyH/330.0,(w*0.80)/math.max(1.0,charCount*8.4))))
        local distanceScale=math.max(0.60,math.min(1.30,bodyH/200.0))
        local offscreenDistance = forceDistance==true and forceName==false
        if offscreenDistance then distanceScale=math.max(distanceScale,1.10) end
        local cx = headScreen.X
        local headGap=math.max(4.0,math.min(10.0,bodyH*0.025))
        local bottomY=headScreen.Y-headGap
        local x = cx - w*0.5
        local y = bottomY-hh
        local footY = footScreen and footScreen.Y or (headScreen.Y + bodyH)
        local distY = (footY - y) + bodyH*0.020
        local distX = footScreen and (footScreen.X - x) or (w*0.5)
        local nameVisibilityChanged=data.ShowName~=showName
        local distanceVisibilityChanged=data.ShowDistance~=showDistance
        local layoutChanged=not data.LayoutX or math.abs(data.LayoutX-x)>=0.25 or math.abs(data.LayoutY-y)>=0.25 or
        math.abs((data.LayoutW or 0)-w)>=0.25 or math.abs((data.LayoutH or 0)-hh)>=0.25
        local applied = pcall(function()
            local shownName = showName and name or ""
            local shownDistance = showDistance and distanceLabel or ""
            if data.LastName ~= shownName then
                data.Text:SetText(shownName)
                data.LastName = shownName
            end
            if data.NameScale~=nameScale then data.Text:SetRenderScale(g_vipserver_ESPV2(nameScale,nameScale)) end
            if data.DistanceScale~=distanceScale then data.DistanceText:SetRenderScale(g_vipserver_ESPV2(distanceScale,distanceScale)) end
            if data.LastDistance ~= shownDistance then
                data.DistanceText:SetText(shownDistance)
                data.LastDistance = shownDistance
            end
            if nameVisibilityChanged then
                data.Text:SetWidgetVisibility(showName and UEnums.ESlateVisibility.SelfHitTestInvisible or UEnums.ESlateVisibility.Collapsed)
            end
            if distanceVisibilityChanged then
                data.DistanceText:SetWidgetVisibility(showDistance and UEnums.ESlateVisibility.SelfHitTestInvisible or UEnums.ESlateVisibility.Collapsed)
            end
            if layoutChanged then
                data.Slot:SetPosition(g_vipserver_ESPV2(x, y))
                data.Slot:SetSize(g_vipserver_ESPV2(w, hh))
            end
            if data.LayoutW~=w or data.LayoutH~=hh then
                data.TextSlot:SetPosition(g_vipserver_ESPV2(w*0.5, hh*0.5))
            end
            local distChanged = not data.DistX or math.abs(data.DistX-distX)>=0.25 or math.abs((data.DistY or 0)-distY)>=0.25
            if distChanged then
                data.DistanceSlot:SetPosition(g_vipserver_ESPV2(distX, distY))
            end
            if data.ContainerVisible~=true then
                data.Widget:SetWidgetVisibility(UEnums.ESlateVisibility.SelfHitTestInvisible)
            end
        end)
        if not applied then return end
        data.ShowName,data.ShowDistance=showName,showDistance
        data.NameScale=nameScale
        data.DistanceScale=distanceScale
        data.LayoutX,data.LayoutY,data.LayoutW,data.LayoutH=x,y,w,hh
        data.DistX,data.DistY=distX,distY
        data.LineEndX = x + w * 0.5
        data.LineEndY = y + hh
        data.ContainerVisible=true
    end
    local function g_vipserver_ESPCreateCounter()
        local canvas = g_vipserver_ESPGetCanvas()
        if not g_vipserver_ESPValid(canvas) then return nil end
        local container=nil
        pcall(function() container=CGame:NewObjectFromPath("/Script/UMG.CanvasPanel",canvas) end)
        if not g_vipserver_ESPValid(container) then return nil end
        local currentV1=_G.LunarFeatures and _G.LunarFeatures.V1 and _G.LunarFeatures.V1.Counter
        local displayW=currentV1 and tonumber(currentV1.Width) or 218.4
        local displayH=currentV1 and tonumber(currentV1.Height) or 33.6
        local fontSize=currentV1 and tonumber(currentV1.FontSize) or 13
        local fontScale=currentV1 and tonumber(currentV1.FontScale) or 1.2
        local width,height,shieldH=294.0,44.0,52.0
        local sx,sy=displayW/width,displayH/shieldH
        local strokeScale=math.min(sx,sy)
        local half=width*0.5
        local pieces={}
        local palette={
            Chassis=g_vipserver_ESPColor(0.010,0.014,0.024,0.96),
            ChassisInner=g_vipserver_ESPColor(0.020,0.030,0.046,0.92),
            Red=g_vipserver_ESPColor(1.00,0.10,0.22,1.0),
            RedDeep=g_vipserver_ESPColor(0.30,0.010,0.030,1.0),
            RedDim=g_vipserver_ESPColor(0.16,0.020,0.028,1.0),
            Cyan=g_vipserver_ESPColor(0.10,0.92,1.00,1.0),
            CyanDeep=g_vipserver_ESPColor(0.010,0.16,0.22,1.0),
            CyanDim=g_vipserver_ESPColor(0.015,0.10,0.13,1.0),
            Gold=g_vipserver_ESPColor(1.00,0.76,0.28,1.0),
            White=g_vipserver_ESPColor(1.00,1.00,1.00,1.0),
            WhiteSoft=g_vipserver_ESPColor(0.92,0.96,1.00,0.62),
            Center=g_vipserver_ESPColor(0.035,0.045,0.065,1.0),
            RealText=g_vipserver_ESPColor(1.00,0.92,0.90,1.0),
            BotText=g_vipserver_ESPColor(0.86,1.00,1.00,1.0),
        }
        local meter={Real={},Bot={}}
        local function addRect(x,y,w,h,color,z)
            local widget=nil
            pcall(function() widget=CGame:NewObjectFromPath("/Script/UMG.Border",container) end)
            if not g_vipserver_ESPValid(widget) then return nil end
            local slot=nil
            pcall(function()
                widget:SetBrushColor(color)
                widget:SetWidgetVisibility(UEnums.ESlateVisibility.SelfHitTestInvisible)
                slot=container:AddChildToCanvas(widget)
                slot:SetAutoSize(false)
                slot:SetPosition(g_vipserver_ESPV2(x*sx,y*sy))
                slot:SetSize(g_vipserver_ESPV2(math.max(1.0,w*sx),math.max(1.0,h*sy)))
                slot:SetZOrder(z or 1)
            end)
            if not slot then return nil end
            pieces[#pieces+1]={Widget=widget,Slot=slot}
            return pieces[#pieces]
        end
        local function addLine(x1,y1,x2,y2,thickness,color,z)
            local line=g_vipserver_ESPCreateLine(color,container)
            if not line then return nil end
            pcall(function() line.Slot:SetZOrder(z or 8) end)
            g_vipserver_ESPDrawLine(line,x1*sx,y1*sy,x2*sx,y2*sy,thickness*strokeScale)
            pieces[#pieces+1]=line
            return line
        end
        for i=1,8 do
            local t=(i-0.5)/8.0
            local inset=7.0-math.sin(t*math.pi)*3.0
            addRect(inset,2.2+(i-1)*4.75,width-inset*2,4.75+0.15,
            g_vipserver_ESPScaleColor(palette.Chassis,0.88+t*0.20,1.0),1)
        end
        addRect(7,5,width-14,34,palette.ChassisInner,2)
        local wingTop,wingBottom,wingSteps=5.0,39.0,9
        local wingBand=(wingBottom-wingTop)/wingSteps
        for i=1,wingSteps do
            local y=wingTop+(i-1)*wingBand
            local t=(i-0.5)/wingSteps
            local leftStart=6.0+t*12.0
            local leftEnd=half-14.0-t*5.0
            local rightStart=half+14.0+t*5.0
            local rightEnd=width-6.0-t*12.0
            addRect(leftStart,y,leftEnd-leftStart,wingBand+0.15,
            g_vipserver_ESPScaleColor(palette.RedDeep,0.82+t*0.62,1.0),3)
            addRect(rightStart,y,rightEnd-rightStart,wingBand+0.15,
            g_vipserver_ESPScaleColor(palette.CyanDeep,0.82+t*0.62,1.0),3)
        end
        local leftEdge={{6,5},{half-14,5},{half-19,39},{18,39},{6,5}}
        local rightEdge={{width-6,5},{half+14,5},{half+19,39},{width-18,39},{width-6,5}}
        for i=1,#leftEdge-1 do
            addLine(leftEdge[i][1],leftEdge[i][2],leftEdge[i+1][1],leftEdge[i+1][2],2.4,palette.Red,7)
        end
        for i=1,#rightEdge-1 do
            addLine(rightEdge[i][1],rightEdge[i][2],rightEdge[i+1][1],rightEdge[i+1][2],2.4,palette.Cyan,7)
        end
        addLine(10,2.8,half-24,2.8,1.5,palette.Gold,9)
        addLine(half+24,2.8,width-10,2.8,1.5,palette.Gold,9)
        addLine(20,41,half-26,41,1.3,palette.Red,9)
        addLine(half+26,41,width-20,41,1.3,palette.Cyan,9)
        local bracket=11
        addLine(3,8,3,bracket+8,2.6,palette.WhiteSoft,9)
        addLine(3,8,bracket,8,2.6,palette.WhiteSoft,9)
        addLine(width-3,8,width-3,bracket+8,2.6,palette.WhiteSoft,9)
        addLine(width-3,8,width-bracket,8,2.6,palette.WhiteSoft,9)
        addLine(10,36,10,31,2.0,palette.Red,9)
        addLine(width-10,36,width-10,31,2.0,palette.Cyan,9)
        for i=1,6 do
            local lp=addRect(16+(i-1)*16,9.5,9.0,2.2,palette.RedDim,9)
            local rp=addRect(half+7+(i-1)*16,9.5,9.0,2.2,palette.CyanDim,9)
            if lp then meter.Real[#meter.Real+1]=lp.Widget end
            if rp then meter.Bot[#meter.Bot+1]=rp.Widget end
        end
        local shieldSteps=14
        local shieldBand=shieldH/shieldSteps
        for i=1,shieldSteps do
            local y=(i-1)*shieldBand
            local t=(i-0.5)/shieldSteps
            local hw
            if t<0.62 then hw=23.0-t*12.0 else hw=15.6-(t-0.62)*27.0 end
            hw=math.max(7.5,hw)
            addRect(half-hw,y,hw*2.0,shieldBand+0.15,
            g_vipserver_ESPScaleColor(palette.Center,0.85+t*0.40,1.0),5)
        end
        local crest={{half,1},{half+23,12},{half+16,38},{half,shieldH-1},
            {half-16,38},{half-23,12},{half,1}}
        for i=1,#crest-1 do
            addLine(crest[i][1],crest[i][2],crest[i+1][1],crest[i+1][2],2.4,palette.Gold,10)
        end
        addLine(half,18,half+7,25,2.2,palette.White,11)
        addLine(half+7,25,half,32,2.2,palette.White,11)
        addLine(half,32,half-7,25,2.2,palette.White,11)
        addLine(half-7,25,half,18,2.2,palette.White,11)
        addLine(half-5,2.8,half,6.5,2.0,palette.Gold,10)
        addLine(half+5,2.8,half,6.5,2.0,palette.Gold,10)
        addLine(half-42,26,half-33,26,2.0,palette.Red,10)
        addLine(half+33,26,half+42,26,2.0,palette.Cyan,10)
        local function addText(initial,x,color)
            local text=nil
            pcall(function() text=CGame:NewObjectFromPath("/Script/UMG.TextBlock",container) end)
            if not g_vipserver_ESPValid(text) then return nil,nil end
            local slot=nil
            pcall(function()
                text:SetText(initial)
                text:SetWidgetVisibility(UEnums.ESlateVisibility.SelfHitTestInvisible)
                if text.SetJustification then text:SetJustification(1) end
                slot=container:AddChildToCanvas(text)
                slot:SetAutoSize(true)
                slot:SetAlignment(g_vipserver_ESPV2(0.5,0.5))
                slot:SetPosition(g_vipserver_ESPV2(x*sx,displayH*0.5))
                slot:SetZOrder(12)
            end)
            g_vipserver_ESPSetTextColor(text,color)
            g_vipserver_ESPSetFont(text,fontSize,0)
            g_vipserver_ESPApplyTextShadow(text)
            pcall(function()
                text:SetRenderTransformPivot(g_vipserver_ESPV2(0.5,0.5))
                text:SetRenderScale(g_vipserver_ESPV2(fontScale,fontScale))
            end)
            return text,slot
        end
        local realText=addText("REAL: 0",half*0.5,palette.RealText)
        local botText=addText("BOT: 0",half+half*0.5,palette.BotText)
        if not realText or not botText then
            g_vipserver_ESPDestroyWidgetData({Widget=container})
            return nil
        end
        local mainSlot=nil
        pcall(function() mainSlot=canvas:AddChildToCanvas(container) end)
        if not mainSlot then g_vipserver_ESPDestroyWidgetData({Widget=container}) return nil end
        local anchored=false
        pcall(function()
            mainSlot:SetAutoSize(false)
            mainSlot:SetSize(g_vipserver_ESPV2(displayW,displayH))
            mainSlot:SetZOrder(60)
            if mainSlot.SetAnchors and Anchors then
                local anchors=nil
                pcall(function()
                    anchors=Anchors(
                    g_vipserver_ESPV2(0.5,0.0),
                    g_vipserver_ESPV2(0.5,0.0)
                    )
                end)
                if not anchors then pcall(function() anchors=Anchors() end) end
                if anchors then
                    pcall(function() anchors.Minimum=g_vipserver_ESPV2(0.5,0.0) end)
                    pcall(function() anchors.Maximum=g_vipserver_ESPV2(0.5,0.0) end)
                    mainSlot:SetAnchors(anchors)
                    mainSlot:SetAlignment(g_vipserver_ESPV2(0.5,0.0))
                    anchored=true
                end
            end
        end)
        return {Widget=container,Slot=mainSlot,RealText=realText,BotText=botText,
            Width=displayW,Height=displayH,FontSize=fontSize,FontScale=fontScale,DiamondSize=0,
            Pieces=pieces,MeterWidgets=meter,MeterPalette=palette,ViewportAnchored=anchored}
    end
    local function g_vipserver_ESPUpdateCounter(realCount, botCount, pc)
        local data = g_vipserver_ShotESP.Counter
        if not data or not g_vipserver_ESPValid(data.Widget) then
            local budget = g_vipserver_ShotESP.BuildRemaining
            g_vipserver_ShotESP.BuildRemaining = nil
            data = g_vipserver_ESPCreateCounter()
            g_vipserver_ShotESP.BuildRemaining = budget
            g_vipserver_ShotESP.Counter = data
        end
        if not data then return nil end
        local cw = g_vipserver_ShotESP.ViewportW
        local centerX = nil
        if tonumber(cw) and cw > 1 then
            centerX = cw * 0.5
        else
            local vw = g_vipserver_ESPViewport(pc)
            centerX =
            (vw * 0.5) * (g_vipserver_ShotESP.CanvasScaleX or 1.0)
            + (g_vipserver_ShotESP.CanvasOffsetX or 0.0)
        end
        if not centerX then return nil end
        local counterY = tonumber(_G.g_vipserver_VIPShotESP.CounterY) or 36.0
        if data.LastReal ~= realCount then
            local ok=pcall(function() data.RealText:SetText(string.format("REAL: %d", realCount or 0)) end)
            if ok then data.LastReal = realCount end
        end
        if data.LastBot ~= botCount then
            local ok=pcall(function() data.BotText:SetText(string.format("BOT: %d", botCount or 0)) end)
            if ok then data.LastBot = botCount end
        end
        if data.MeterWidgets and data.MeterPalette then
            local function paintMeter(widgets,count,litColor,dimColor,cacheKey)
                local lit=math.min(#widgets,math.max(0,math.floor(tonumber(count) or 0)))
                if data[cacheKey]==lit then return end
                for i,widget in ipairs(widgets) do
                    pcall(function() widget:SetBrushColor(i<=lit and litColor or dimColor) end)
                end
                data[cacheKey]=lit
            end
            paintMeter(data.MeterWidgets.Real,realCount,data.MeterPalette.Red,data.MeterPalette.RedDim,"MeterRealLit")
            paintMeter(data.MeterWidgets.Bot,botCount,data.MeterPalette.Cyan,data.MeterPalette.CyanDim,"MeterBotLit")
        end
        local positionChanged = data.CenterX ~= centerX or data.CounterY ~= counterY
        local visibleChanged = data.Visible ~= true
        local applied = pcall(function()
            if positionChanged and data.ViewportAnchored then
                data.Slot:SetPosition(g_vipserver_ESPV2(0.0,counterY))
            elseif positionChanged then
                data.Slot:SetAlignment(g_vipserver_ESPV2(0.0,0.0))
                data.Slot:SetPosition(g_vipserver_ESPV2(centerX-data.Width*0.5,counterY))
            end
            if visibleChanged then data.Widget:SetWidgetVisibility(UEnums.ESlateVisibility.SelfHitTestInvisible) end
        end)
        if applied then data.CenterX,data.CounterY,data.Visible = centerX,counterY,true end
        local diamondSize = tonumber(data.DiamondSize) or 20.0
        local anchorX = centerX
        local anchorY = counterY + (data.Height * 0.5) + (diamondSize / math.sqrt(2.0))
        data.AnchorX = anchorX
        data.AnchorY = anchorY
        g_vipserver_ShotESP.TracerOrigin = g_vipserver_ESPV2(anchorX, anchorY)
        return g_vipserver_ShotESP.TracerOrigin
    end
    local function g_vipserver_ESPGetLineOrigin(pc)
        local counter = g_vipserver_ShotESP.Counter
        if _G.g_vipserver_ESPOptions.Counter and counter and g_vipserver_ESPValid(counter.Widget) then
            local cx = tonumber(counter.CenterX)
            local cy = tonumber(counter.CounterY)
            if cx and cy then
                return g_vipserver_ESPV2(cx, cy + (tonumber(counter.Height) or 33.6))
            end
        end
        local width = g_vipserver_ESPGetCanvasLocalSize()
        local originX
        if width then
            originX = width * 0.5
        else
            local vw = g_vipserver_ESPViewport(pc)
            originX = (vw or 2400) * 0.5 * (g_vipserver_ShotESP.CanvasScaleX or 1.0)
                + (g_vipserver_ShotESP.CanvasOffsetX or 0.0)
        end
        local height = tonumber(counter and counter.Height) or 33.6
        local top = _G.g_vipserver_ESPOptions.Counter and 106.0
            or (tonumber(_G.g_vipserver_VIPShotESP.CounterY) or 36.0)
        return g_vipserver_ESPV2(originX, top + height)
    end
    local function g_vipserver_ESPScanEnemies()
        local pc = g_vipserver_ESPGetController()
        local me = g_vipserver_ESPGetLocalCharacter()
        if not pc or not me then g_vipserver_ShotESP.Enemies = {} return nil, 0, 0 end
        local myLoc = ESPShared.GetFrameRecord(me).Location
        if not myLoc then g_vipserver_ShotESP.Enemies = {} return pc, 0, 0 end
        local myTeam = g_vipserver_ESPGetTeamID(me)
        local list = {}
        local realCount, botCount = 0, 0
        local pawns=ESPShared.GetFramePawns()
        pawns = pawns or _G.g_vipserver_TrackedCharacters
        if pawns then
            for _, character in pairs(pawns) do
                local record = ESPShared.GetFrameRecord(character)
                if character~=me and record.Alive and ESPShared.Events.Counted(character) then
                    local team = g_vipserver_ESPGetTeamID(character)
                    local sameTeam = false
                    if myTeam ~= nil and team ~= nil then
                        local tNum, mNum = tonumber(team), tonumber(myTeam)
                        sameTeam = tNum and mNum and tNum > 0 and mNum > 0 and tNum == mNum
                    end
                    if not sameTeam then
                        local dist = ESPShared.DistanceMetersFrom(record,myLoc)
                        if dist <= (tonumber(_G.g_vipserver_VIPShotESP.MaxRangeMeters) or 400.0) then
                            local key = g_vipserver_ESPGetPlayerKey(character)
                            local isBot = g_vipserver_ESPIsBot(character,key)
                            if isBot then botCount = botCount + 1 else realCount = realCount + 1 end
                            list[#list+1] = {Character=character, Key=key, IsBot=isBot, Distance=dist}
                        end
                    end
                end
            end
        end
        table.sort(list, function(a,b)
            if a.Distance == b.Distance then return a.Key < b.Key end
            return (a.Distance or 99999) < (b.Distance or 99999)
        end)
        g_vipserver_ShotESP.Enemies = list
        return pc, realCount, botCount
    end
    local function g_vipserver_ESPPrune(active,alive)
        for key,root in pairs(g_vipserver_ShotESP.HeaderRoots) do
            if not active[key] and root.PoolOwner and root.Groups then
                root.Groups.__Header=g_vipserver_ShotESP.Headers[key]
                g_vipserver_ShotESP.Headers[key]=nil
            end
        end
        for _,registry in ipairs({g_vipserver_ShotESP.Lines,g_vipserver_ShotESP.BehindLines,
            g_vipserver_ShotESP.BehindTicks,g_vipserver_ShotESP.Names,
            g_vipserver_ShotESP.Decorations,g_vipserver_ShotESP.HeaderRoots}) do
            for key,data in pairs(registry) do
                if not active[key] then g_vipserver_ESPDestroyWidgetData(data);registry[key]=nil end
            end
        end
        for _,registry in ipairs({g_vipserver_ShotESP.Boxes,g_vipserver_ShotESP.HealthBars,
            g_vipserver_ShotESP.Skeletons,g_vipserver_ShotESP.Headers,g_vipserver_ShotESP.Footers}) do
            for key,group in pairs(registry) do
                if not active[key] then g_vipserver_ESPDestroyGroup(group);registry[key]=nil end
            end
        end
        for _,registry in ipairs({g_vipserver_ShotESP.BuildStage,g_vipserver_ShotESP.BoneNameCache,
            g_vipserver_ShotESP.BoneMeshes,g_vipserver_ShotESP.BonePoints}) do
            for key in pairs(registry) do if not active[key] then registry[key]=nil end end
        end
        for key in pairs(g_vipserver_ShotESP._BotCache) do if not alive[key] then g_vipserver_ShotESP._BotCache[key]=nil end end
    end
    ESPShared.Events.Clearers[#ESPShared.Events.Clearers+1]=function(actor)
        ESPShared.Events.ClearIn(g_vipserver_ShotESP,g_vipserver_ESPPrune,actor)
    end
    local function g_vipserver_ESPUpdate()
        local opt = _G.g_vipserver_ESPOptions
        local anyEnabled = opt and (opt.Name or opt.Line or opt.Box or opt.Health or opt.Distance or opt.Skeleton or opt.Counter)
        if not (_G.LunarLoginRuntime and _G.LunarLoginRuntime.Authorized) or not _G.g_vipserver_VIPShotESP.Enabled or not anyEnabled then
            if not g_vipserver_ShotESP.Disabled then g_vipserver_ESPResetWidgets() end
            g_vipserver_ShotESP.Disabled = true
            return
        end
        g_vipserver_ShotESP.Disabled = false
        local buildBudget = tonumber(_G.g_vipserver_VIPShotESP.WidgetBuildBudget) or 96
        if buildBudget ~= buildBudget or buildBudget == math.huge then buildBudget = 96 end
        g_vipserver_ShotESP.BuildRemaining = math.max(1, math.floor(buildBudget))
        local world = g_vipserver_ESPWorld()
        ESPShared.Events.WorldChanged(world)
        if world ~= g_vipserver_ShotESP.LastWorld then
            g_vipserver_ESPResetWidgets()
            g_vipserver_ShotESP.LastWorld = world
            g_vipserver_ShotESP.LastScanClock = -999.0
            g_vipserver_ShotESP.LastTransformClock = -999.0
            g_vipserver_ShotESP.TracerOrigin = nil
        end
        if g_vipserver_ShotESP.Canvas and not g_vipserver_ESPValid(g_vipserver_ShotESP.Canvas) then
            g_vipserver_ESPResetWidgets()
        end
        local canvas = g_vipserver_ESPGetCanvas()
        if not canvas then return end
        local now = g_vipserver_ESPNow()
        g_vipserver_ShotESP.Now = now
        if now < g_vipserver_ShotESP.LastScanClock then
            g_vipserver_ShotESP.LastScanClock = -999.0
            g_vipserver_ShotESP.LastTransformClock = -999.0
        end
        local pc = g_vipserver_ESPGetController()
        local me = g_vipserver_ESPGetLocalCharacter()
        if pc ~= g_vipserver_ShotESP.LastController or me ~= g_vipserver_ShotESP.LastPawn then
            g_vipserver_ESPResetWidgets()
            g_vipserver_ShotESP.LastController, g_vipserver_ShotESP.LastPawn = pc,me
            canvas = g_vipserver_ESPGetCanvas()
            if not canvas then return end
        end
        if not pc or not me then
            if not g_vipserver_ShotESP.Disabled then g_vipserver_ESPResetWidgets() end
            return
        end
        local myLoc = ESPShared.GetFrameRecord(me).Location
        local realCount, botCount = nil, nil
        if (now - g_vipserver_ShotESP.LastScanClock) >= (tonumber(_G.g_vipserver_VIPShotESP.ScanInterval) or 0.30) then
            pc, realCount, botCount = g_vipserver_ESPScanEnemies()
            g_vipserver_ShotESP.LastScanClock = now
            g_vipserver_ShotESP.RealCount, g_vipserver_ShotESP.BotCount = realCount, botCount
        end
        pc = pc or g_vipserver_ESPGetController()
        if not pc then
            if not g_vipserver_ShotESP.Disabled then g_vipserver_ESPResetWidgets() end
            return
        end
        if (now - (g_vipserver_ShotESP.LastTransformClock or -999.0))
        >= (tonumber(_G.g_vipserver_VIPShotESP.TransformInterval) or 0.50) then
            g_vipserver_ESPUpdateCanvasTransform(pc)
            local cw,ch=g_vipserver_ESPGetCanvasLocalSize()
            if cw and ch then g_vipserver_ShotESP.ViewportW,g_vipserver_ShotESP.ViewportH=cw,ch end
            local rw,rh=g_vipserver_ESPViewport(pc)
            g_vipserver_ShotESP.RawViewportW,g_vipserver_ShotESP.RawViewportH=rw,rh
            g_vipserver_ShotESP.LastTransformClock = now
        end
        local active,alive=g_vipserver_ShotESP.Active,g_vipserver_ShotESP.Alive
        g_vipserver_ShotESP.RealCount,g_vipserver_ShotESP.BotCount=g_vipserver_ESPFilterEnemies(
        g_vipserver_ShotESP.Enemies,myLoc,_G.g_vipserver_VIPShotESP.MaxRangeMeters,alive)
        if opt.Counter then
            g_vipserver_ESPUpdateCounter(
            g_vipserver_ShotESP.RealCount or 0,
            g_vipserver_ShotESP.BotCount or 0,
            pc
            )
        elseif g_vipserver_ShotESP.Counter then
            g_vipserver_ESPHide(g_vipserver_ShotESP.Counter)
        end
        local detailedEnabled=opt.Name or opt.Line or opt.Box or opt.Health or opt.Distance or opt.Skeleton
        if not detailedEnabled then
            for key in pairs(active) do active[key]=nil end
            g_vipserver_ESPPrune(active,alive)
            return
        end
        for key in pairs(active) do active[key]=nil end
        local origin = g_vipserver_ESPGetLineOrigin(pc)
        local configuredMax=math.floor(ESPShared.SafeNumber(_G.g_vipserver_VIPShotESP.MaxRendered,8,1,64))
        local maxRendered = configuredMax
        local renderedCount=0
        for index,item in ipairs(g_vipserver_ShotESP.Enemies) do
            if index>maxRendered then break end
            local c,key=item.Character,item.Key
            local headScreen,footScreen,onScreen=ESPShared.Events.Project(pc,c,g_vipserver_ShotESP)
            if onScreen then
                if renderedCount<maxRendered then
                    renderedCount=renderedCount+1
                    active[key] = true
                    local oldBehind=g_vipserver_ShotESP.BehindLines[key]
                    if oldBehind then g_vipserver_ESPDestroyWidgetData(oldBehind);g_vipserver_ShotESP.BehindLines[key]=nil end
                    local oldTick=g_vipserver_ShotESP.BehindTicks[key]
                    if oldTick then g_vipserver_ESPDestroyWidgetData(oldTick);g_vipserver_ShotESP.BehindTicks[key]=nil end
                    local buildStage=g_vipserver_ShotESP.BuildStage[key] or 1
                    g_vipserver_ESPUpdateDecoration(key,c,headScreen,footScreen,opt,buildStage,item.IsBot)
                    g_vipserver_ESPUpdateNameTag(key,c,headScreen,footScreen,item.IsBot,item.Distance)
                    g_vipserver_ESPUpdateHeaderFrame(key,headScreen,footScreen,opt.Name==true,item.IsBot)
                    g_vipserver_ESPUpdateSkeleton(key, c, pc, opt.Skeleton == true, item.IsBot)
                    local line = g_vipserver_ShotESP.Lines[key]
                    local colorKey, lineColor
                    if opt.Line then
                        colorKey, lineColor = g_vipserver_ESPLineColorFor(
                        pc, c, key, item.IsBot, g_vipserver_ShotESP.Now, "V1")
                    end
                    if opt.Line and (not line or line.Broken or not g_vipserver_ESPValid(line.Widget)
                    or not g_vipserver_ESPValid(line.Slot)) then
                        g_vipserver_ESPDestroyWidgetData(line)
                        line = g_vipserver_ESPCreateLine(lineColor)
                        g_vipserver_ShotESP.Lines[key] = line
                    elseif opt.Line and line and line.ColorKey ~= colorKey then
                        local ok = pcall(function() line.Widget:SetBrushColor(lineColor) end)
                        if ok then line.ColorKey = colorKey end
                    end
                    if opt.Line and line then
                        local tag = g_vipserver_ShotESP.Names[key]
                        if tag and tag.ContainerVisible ~= true then tag = nil end
                        local anchor = headScreen or footScreen
                        local lineEndX = tag and tag.LineEndX or (anchor and anchor.X)
                        local lineEndY = tag and tag.LineEndY or (anchor and anchor.Y)
                        if lineEndX and lineEndY then
                            g_vipserver_ESPDrawLine(
                            line,
                            origin.X, origin.Y,
                            lineEndX, lineEndY,
                            ESPShared.SafeNumber(_G.g_Botmater_VIPShotESP and _G.g_Botmater_VIPShotESP.TracerThickness, 3.00, 0.1, 12)
                            )
                        else
                            g_vipserver_ESPHide(line)
                        end
                    elseif line then g_vipserver_ESPHide(line) end
                    g_vipserver_ShotESP.BuildStage[key]=math.min(5,buildStage+1)
                end
            else
                local staleLine=g_vipserver_ShotESP.Lines[key]
                if staleLine then g_vipserver_ESPHide(staleLine) end
            end
        end
        g_vipserver_ESPPrune(active,alive)
    end
    local g_vipserver_ESPRunnerToken={}
    if type(_G.__VIPShotESPCleanup) == "function" then pcall(_G.__VIPShotESPCleanup) end
    _G.__VIPShotESPRunner=g_vipserver_ESPRunnerToken
    _G.__VIPShotESPCleanup=g_vipserver_ESPResetWidgets
    local g_vipserver_ESPDiagnostics={Updates=0,Errors=0,LastError=nil}
    _G.g_vipserver_ESPDiagnostics=g_vipserver_ESPDiagnostics
    local g_vipserver_ESPTicker=nil
    pcall(function() g_vipserver_ESPTicker=require("common.time_ticker") end)
    local g_vipserver_ESPTick
    local function g_vipserver_ESPSchedule(delay)
        delay=ESPShared.SafeNumber(delay,0.50,0.001,0.50)
        if _G.__VIPShotESPRunner~=g_vipserver_ESPRunnerToken then return end
        if not g_vipserver_ESPTicker or not g_vipserver_ESPTicker.AddTimerOnce then
            g_vipserver_ESPDiagnostics.LastError="common.time_ticker.AddTimerOnce unavailable"
            return
        end
        local serial=(g_vipserver_ESPRunnerToken.Serial or 0)+1
        g_vipserver_ESPRunnerToken.Serial=serial
        g_vipserver_ESPRunnerToken.Due=g_vipserver_ESPNow()+delay
        local ok, err=pcall(g_vipserver_ESPTicker.AddTimerOnce,delay,function()
            if _G.__VIPShotESPRunner~=g_vipserver_ESPRunnerToken
            or g_vipserver_ESPRunnerToken.Serial~=serial then return end
            g_vipserver_ESPRunnerToken.Due=nil
            g_vipserver_ShotESP.TimerClock=g_vipserver_ShotESP.TimerClock+delay
            g_vipserver_ESPTick()
        end)
        if not ok or err==false then
            g_vipserver_ESPRunnerToken.Due=nil
            g_vipserver_ESPDiagnostics.Errors=g_vipserver_ESPDiagnostics.Errors+1
            g_vipserver_ESPDiagnostics.LastError=tostring(err)
        end
    end
    g_vipserver_ESPTick=function()
        local token=g_vipserver_ESPRunnerToken
        if _G.__VIPShotESPRunner~=token then return end
        local now=g_vipserver_ESPNow()
        local profiling=_G.g_vipserver_VIPShotESP.Profile and os and type(os.clock)=="function"
        local callbackStarted=profiling and os.clock() or nil
        ESPShared.Frame.Begin(now)
        local F=_G.LunarFeatures
        if F then F.TimerClock=g_vipserver_ShotESP.TimerClock end
        if not token.RenderDue or now>=token.RenderDue-0.000001 or (token.LastRenderClock and now<token.LastRenderClock) then
            local previous=g_vipserver_ESPDiagnostics.LastTickSeconds
            if previous and now>previous then g_vipserver_ESPDiagnostics.UpdateHz=1/(now-previous) end
            g_vipserver_ESPDiagnostics.LastTickSeconds=now
            local started=profiling and os.clock() or nil
            local ok,err=pcall(g_vipserver_ESPUpdate)
            g_vipserver_ESPDiagnostics.LastUpdateOK=ok
            g_vipserver_ESPDiagnostics.Updates=g_vipserver_ESPDiagnostics.Updates+1
            if not ok then
                g_vipserver_ESPDiagnostics.Errors=g_vipserver_ESPDiagnostics.Errors+1
                g_vipserver_ESPDiagnostics.LastError=tostring(err)
            end
            if started then
                local elapsed=os.clock()-started
                g_vipserver_ESPDiagnostics.LastUpdateCPUSeconds=elapsed
                g_vipserver_ESPDiagnostics.MaxUpdateCPUSeconds=math.max(elapsed,g_vipserver_ESPDiagnostics.MaxUpdateCPUSeconds or 0)
            end
            local o=_G.g_vipserver_ESPOptions or {}
            local enabled=_G.g_vipserver_VIPShotESP.Enabled and _G.LunarLoginRuntime and _G.LunarLoginRuntime.Authorized
            local detailed=enabled and (o.Name or o.Line or o.Box or o.Health or o.Distance or o.Skeleton)
            local interval=tonumber(_G.g_vipserver_VIPShotESP.UpdateInterval) or 1/60
            if not detailed then interval=enabled and o.Counter and math.max(0.05,tonumber(_G.g_vipserver_VIPShotESP.ScanInterval) or 0.35) or 0.50 end
            if interval~=interval or math.abs(interval)==math.huge or interval<=0 then interval=1/60 end
            token.LastRenderClock=now
            token.RenderDue=now+math.max(0.001,interval)
        end
        if profiling then g_vipserver_ESPDiagnostics.LastPumpCPUSeconds=0 end
        if F and F.Pump and not F.Token.Stopped then
            local pumpStarted=profiling and os.clock() or nil
            local ok,err=pcall(F.Pump,now)
            if not ok then F.Error("Scheduler",err) end
            if pumpStarted then
                local elapsed=os.clock()-pumpStarted
                g_vipserver_ESPDiagnostics.LastPumpCPUSeconds=elapsed
                g_vipserver_ESPDiagnostics.MaxPumpCPUSeconds=math.max(elapsed,g_vipserver_ESPDiagnostics.MaxPumpCPUSeconds or 0)
            end
        end
        ESPShared.Frame.Finish()
        local after=g_vipserver_ESPNow()
        local interval=math.max(0.001,token.RenderDue-after)
        if F and F.NextInterval and not F.Token.Stopped then interval=math.min(interval,F.NextInterval(after)) end
        g_vipserver_ESPSchedule(interval)
        if callbackStarted then
            local elapsed=os.clock()-callbackStarted
            g_vipserver_ESPDiagnostics.LastCallbackCPUSeconds=elapsed
            g_vipserver_ESPDiagnostics.MaxCallbackCPUSeconds=math.max(elapsed,g_vipserver_ESPDiagnostics.MaxCallbackCPUSeconds or 0)
            g_vipserver_ESPDiagnostics.TotalCallbackCPUSeconds=(g_vipserver_ESPDiagnostics.TotalCallbackCPUSeconds or 0)+elapsed
            g_vipserver_ESPDiagnostics.CallbackSamples=(g_vipserver_ESPDiagnostics.CallbackSamples or 0)+1
        end
    end
    _G.g_vipserver_VIPShotESPForceRefresh = function()
        if _G.__VIPShotESPRunner~=g_vipserver_ESPRunnerToken then return end
        g_vipserver_ESPRunnerToken.RenderDue=nil
        g_vipserver_ShotESP.LastScanClock = -999.0
        g_vipserver_ShotESP.LastTransformClock = -999.0
        local due=g_vipserver_ESPRunnerToken.Due
        if not due or due-g_vipserver_ESPNow()>0.002 then g_vipserver_ESPSchedule(0.001) end
    end
    do
        if type(_G.__LunarFeaturesCleanup) == "function" then pcall(_G.__LunarFeaturesCleanup) end
        local F = {Token={}, Diagnostics={Errors=0}, TimerClock=0, LastWorld=nil}
        _G.LunarFeatures=F
        local settings = _G.LunarFeatureSettings or {}
        _G.LunarFeatureSettings=settings
        F.Settings=settings
        local function number(value,lo,hi,fallback)
            local v=tonumber(value)
            if not v or v~=v or v==math.huge or v==-math.huge then v=fallback end
            return math.floor(math.max(lo,math.min(hi,v))+0.5)
        end
        F.Clamp=number
        settings.IpadFOV=number(settings.IpadFOV or _G.LexusState.CustomTextData.IpadViewFOV,90,120,120)
        settings.AimSpeed=number(settings.AimSpeed,100,120,100)
        settings.AimTarget=number(settings.AimTarget,1,3,1)
        settings.AimEnabled=settings.AimEnabled==true
        settings.WallEnabled=settings.WallEnabled==true
        settings.UnlockFPS=settings.UnlockFPS==true
        _G.MWConfig.UnlockFPS=settings.UnlockFPS
        settings.WallSafeMode=settings.WallSafeMode~=false
        settings.WallVisible=number(settings.WallVisible,1,7,1)
        settings.WallOccluded=number(settings.WallOccluded,1,7,2)
        settings.Aim2Enabled=settings.Aim2Enabled==true
        settings.AimFOV=number(settings.AimFOV,10,100,30)
        settings.AimDist=number(settings.AimDist,50,400,120)
        settings.AimScopePred=number(settings.AimScopePred,0,100,0)
        settings.KickControl=false
        settings.KickAmount=number(settings.KickAmount,0,100,100)
        settings.AimVisCheck=settings.AimVisCheck~=false
        settings.AimIgKnock=settings.AimIgKnock~=false
        settings.AimIgBot=settings.AimIgBot==true
        settings.EspRange=number(settings.EspRange,400,1000,1000)
        settings.EspMaxTargets=number(settings.EspMaxTargets,5,64,50)
        settings.AimSniperScope=settings.AimSniperScope==true
        settings.AimShotgun=settings.AimShotgun==true
        settings.ManualAimSpeed=number(settings.ManualAimSpeed,100,120,100)
        settings.ManualAimFOV=number(settings.ManualAimFOV,10,100,30)
        settings.ManualAimDist=number(settings.ManualAimDist,50,400,120)
        settings.ManualAimTarget=number(settings.ManualAimTarget,1,3,1)
        settings.ManualAimIgBot=settings.ManualAimIgBot==true
        settings.ManualAimIgKnock=settings.ManualAimIgKnock~=false
        settings.ManualAimVisCheck=settings.ManualAimVisCheck~=false
        local function aimBoneCode(t)
            t=number(t,1,3,1)
            if t==3 then return 5 end
            return t
        end
        local STACK_RANGES={
            StackAimHipSpeed={1,100},StackAimHipFOV={1,100},StackAimHipDist={5,500},StackAimHipBone={1,4},
            StackAimHipCond={1,2},
            StackAimScopeSpeed={1,100},StackAimScopeFOV={1,100},StackAimScopeDist={5,500},StackAimScopeBone={1,4},
            StackAimScopePred={0,100},StackAimScopeRecoil={0,50},StackAimScopeCond={1,2},
            StackAimSniperSpeed={1,100},StackAimSniperFOV={1,100},StackAimSniperDist={5,500},StackAimSniperBone={1,4},
            StackAimSniperCond={1,2},StackAimSniperPred={0,100},
            StackAimSGSpeed={1,100},StackAimSGFOV={1,100},StackAimSGDist={1,100},
            StackAimSGBone={1,4},StackAimSGCond={1,2},
            StackAimVersion={0,99},
        }
        local STACK_BOOLS={
            StackAimHipfire=true,StackAimScopeAll=true,StackAimSG=false,StackAimSniper=false,
            StackAimHipIgKnock=true,StackAimHipIgBot=false,StackAimHipVis=true,
            StackAimScopeIgKnock=true,StackAimScopeIgBot=false,StackAimScopeVis=true,
            StackAimSniperIgKnock=true,StackAimSniperIgBot=false,StackAimSniperVis=true,
            StackAimSGIgKnock=true,StackAimSGIgBot=false,StackAimSGVis=true}
        settings.StackAimHipSpeed=number(settings.StackAimHipSpeed,1,100,50)
        settings.StackAimHipFOV=number(settings.StackAimHipFOV,1,100,30)
        settings.StackAimHipDist=number(settings.StackAimHipDist,5,500,250)
        settings.StackAimHipBone=number(settings.StackAimHipBone,1,4,1)
        settings.StackAimHipCond=number(settings.StackAimHipCond,1,2,1)
        settings.StackAimScopeSpeed=number(settings.StackAimScopeSpeed,1,100,40)
        settings.StackAimScopeFOV=number(settings.StackAimScopeFOV,1,100,20)
        settings.StackAimScopeDist=number(settings.StackAimScopeDist,5,500,300)
        settings.StackAimScopeBone=number(settings.StackAimScopeBone,1,4,2)
        settings.StackAimScopeCond=number(settings.StackAimScopeCond,1,2,1)
        settings.StackAimScopePred=number(settings.StackAimScopePred,0,100,0)
        settings.StackAimScopeRecoil=number(settings.StackAimScopeRecoil,0,50,0)
        settings.StackAimSniperSpeed=number(settings.StackAimSniperSpeed,1,100,30)
        settings.StackAimSniperFOV=number(settings.StackAimSniperFOV,1,100,20)
        settings.StackAimSniperDist=number(settings.StackAimSniperDist,5,500,400)
        settings.StackAimSniperBone=number(settings.StackAimSniperBone,1,4,1)
        settings.StackAimSniperCond=number(settings.StackAimSniperCond,1,2,2)
        settings.StackAimSniperPred=number(settings.StackAimSniperPred,0,100,0)
        settings.StackAimSGSpeed=number(settings.StackAimSGSpeed,1,100,80)
        settings.StackAimSGFOV=number(settings.StackAimSGFOV,1,100,40)
        settings.StackAimSGDist=number(settings.StackAimSGDist,1,100,30)
        settings.StackAimSGBone=number(settings.StackAimSGBone,1,4,2)
        settings.StackAimSGCond=number(settings.StackAimSGCond,1,2,1)
        settings.StackAimVersion=number(settings.StackAimVersion,0,99,0)
        for key,default in pairs(STACK_BOOLS) do
            if settings[key]==nil then settings[key]=default else settings[key]=settings[key]==true end
        end
        settings.StackAimActive=true
        _G.g_Botmater_ESPOptions=_G.g_Botmater_ESPOptions or {}
        for _,key in ipairs({"Name","Line","Health","Distance","EnemyCounter"}) do
            if _G.g_Botmater_ESPOptions[key]==nil then _G.g_Botmater_ESPOptions[key]=false end
        end
        for _,key in ipairs({"Name","Line","Box","Health","Distance","Skeleton","Counter"}) do
            if _G.g_vipserver_ESPOptions[key]==nil then _G.g_vipserver_ESPOptions[key]=false end
        end
        local paths=g_vipserver_ESPSettingsPaths()
        for i,path in ipairs(paths) do paths[i]=path:gsub("VIP_SERVER_UMG_ESP_settings.lua$","VIP_SERVER_FEATURES_V3_settings.lua") end
        local loadedSettings=false
        local sawStackField=false
        local savedStackVersion=nil
        if io and io.open then
            for _,path in ipairs(paths) do
                local payload=g_vipserver_ESPReadSettingsPayload(path,true)
                if payload then
                    loadedSettings=true
                    F.SettingsReadPath=path
                    for _,key in ipairs({"AimEnabled","WallEnabled","IpadEnabled","Aim2Enabled","UnlockFPS"}) do
                        local val=payload:match("%f[%w_]"..key.."%s*=%s*(%a+)")
                        if val=="true" or val=="false" then
                            if key=="IpadEnabled" then
                                _G.MWConfig.IpadView=val=="true"
                            elseif key=="UnlockFPS" then
                                settings.UnlockFPS=val=="true"
                                _G.MWConfig.UnlockFPS=settings.UnlockFPS
                            else
                                settings[key]=val=="true"
                            end
                        end
                    end
                    for _,key in ipairs({"IpadFOV","AimSpeed","AimTarget"}) do
                        local val=payload:match("%f[%w_]"..key.."%s*=%s*([%d%.%-]+)")
                        if val then settings[key]=number(val,key=="IpadFOV" and 90 or (key=="AimSpeed" and 100 or 1),key=="AimTarget" and 3 or 120,settings[key]) end
                    end
                    for _,key in ipairs({"WallVisible","WallOccluded"}) do
                        local val=payload:match("%f[%w_]"..key.."%s*=%s*([%d%.%-]+)")
                        if val then settings[key]=number(val,1,7,settings[key]) end
                    end
                    for _,key in ipairs({"AimFOV","AimDist","EspRange","EspMaxTargets","AimScopePred"}) do
                        local val=payload:match("%f[%w_]"..key.."%s*=%s*([%d%.%-]+)")
                        if val then
                            local lo=(key=="AimFOV" and 10) or (key=="AimDist" and 50) or (key=="EspMaxTargets" and 5) or (key=="AimScopePred" and 0) or 400
                            local hi=(key=="AimFOV" and 100) or (key=="AimDist" and 400) or (key=="EspMaxTargets" and 64) or (key=="AimScopePred" and 100) or 1000
                            settings[key]=number(val,lo,hi,settings[key])
                        end
                    end
                    for _,key in ipairs({"KickAmount"}) do
                        local val=payload:match("%f[%w_]"..key.."%s*=%s*([%d%.%-]+)")
                        if val then settings[key]=number(val,0,100,settings[key]) end
                    end
                    for _,key in ipairs({"AimVisCheck","AimIgKnock","AimIgBot","AimSniperScope","AimShotgun"}) do
                        local val=payload:match("%f[%w_]"..key.."%s*=%s*(%a+)")
                        if val=="true" or val=="false" then settings[key]=val=="true" end
                    end
                    for _,key in ipairs({"WallSafeMode"}) do
                        local val=payload:match("%f[%w_]"..key.."%s*=%s*(%a+)")
                        if val=="true" or val=="false" then settings[key]=val=="true" end
                    end
                    for _,key in ipairs({"ManualAimIgBot","ManualAimIgKnock","ManualAimVisCheck"}) do
                        local val=payload:match("%f[%w_]"..key.."%s*=%s*(%a+)")
                        if val=="true" or val=="false" then settings[key]=val=="true" end
                    end
                    for _,key in ipairs({"ManualAimSpeed","ManualAimFOV","ManualAimDist","ManualAimTarget"}) do
                        local val=payload:match("%f[%w_]"..key.."%s*=%s*([%d%.%-]+)")
                        if val then
                            local lo,hi=100,120
                            if key=="ManualAimFOV" then lo,hi=10,100
                            elseif key=="ManualAimDist" then lo,hi=50,400
                            elseif key=="ManualAimTarget" then lo,hi=1,3 end
                            settings[key]=number(val,lo,hi,settings[key])
                        end
                    end
                    for key,range in pairs(STACK_RANGES) do
                        local val=payload:match("%f[%w_]"..key.."%s*=%s*([%d%.%-]+)")
                        if val then
                            settings[key]=number(val,range[1],range[2],settings[key]);sawStackField=true
                            if key=="StackAimVersion" then savedStackVersion=tonumber(val) end
                        end
                    end
                    for key in pairs(STACK_BOOLS) do
                        local val=payload:match("%f[%w_]"..key.."%s*=%s*(%a+)")
                        if val=="true" or val=="false" then settings[key]=val=="true";sawStackField=true end
                    end
                    for _,key in ipairs({"Name","Line","Health","Distance","EnemyCounter"}) do
                        local val=payload:match("%f[%w_]V1_"..key.."%s*=%s*(%a+)")
                        if val=="true" or val=="false" then _G.g_Botmater_ESPOptions[key]=val=="true" end
                    end
                    for _,key in ipairs({"Name","Line","Box","Health","Distance","Skeleton","Counter"}) do
                        local val=payload:match("%f[%w_]V2_"..key.."%s*=%s*(%a+)")
                        if val=="true" or val=="false" then _G.g_vipserver_ESPOptions[key]=val=="true" end
                    end
                    break
                end
            end
        end
        if not F.SettingsReadPath and g_vipserver_ESPLoadedSettingsPath then
            F.SettingsReadPath=g_vipserver_ESPLoadedSettingsPath:gsub("VIP_SERVER_UMG_ESP_settings%.lua$","VIP_SERVER_FEATURES_V3_settings.lua")
        end
        if settings.StackAimVersion<2 then
            if loadedSettings and sawStackField and savedStackVersion==nil then
                settings.StackAimVersion=2
                F.Dirty=true
            else
                settings.StackAimHipSpeed=50;settings.StackAimHipFOV=30;settings.StackAimHipDist=250
                settings.StackAimHipBone=1;settings.StackAimHipCond=1
                settings.StackAimScopeSpeed=40;settings.StackAimScopeFOV=20;settings.StackAimScopeDist=300
                settings.StackAimScopeBone=2;settings.StackAimScopeCond=1
                settings.StackAimScopePred=0;settings.StackAimScopeRecoil=0
                settings.StackAimSGSpeed=80;settings.StackAimSGFOV=40;settings.StackAimSGDist=30
                settings.StackAimSGBone=2;settings.StackAimSGCond=1
                settings.StackAimSniperSpeed=30;settings.StackAimSniperFOV=20;settings.StackAimSniperDist=400
                settings.StackAimSniperBone=1;settings.StackAimSniperCond=2;settings.StackAimSniperPred=0
                settings.StackAimHipfire=true;settings.StackAimScopeAll=true
                settings.StackAimVersion=2
                if loadedSettings then F.Dirty=true end
            end
        end
        if settings.Aim2Enabled then settings.AimEnabled=false end
        if _G.g_vipserver_VIPShotESP then
            _G.g_vipserver_VIPShotESP.MaxRangeMeters=settings.EspRange
            _G.g_vipserver_VIPShotESP.MaxRendered=settings.EspMaxTargets
        end
        _G.LexusState.CustomTextData.IpadViewFOV=settings.IpadFOV
        F.Now=function()
            local now=nil
            pcall(function()
                local world=g_vipserver_ESPWorld()
                if world and GameplayStaticsESP and GameplayStaticsESP.GetRealTimeSeconds then now=GameplayStaticsESP.GetRealTimeSeconds(world) end
            end)
            return tonumber(now) or F.TimerClock
        end
        F.Save=function(force)
            if not F.Dirty or not io or not io.open then return end
            local lines={"return {", "  IpadEnabled = "..tostring(_G.MWConfig.IpadView==true)..","}
            for _,key in ipairs({"AimEnabled","WallEnabled","Aim2Enabled","IpadFOV","AimSpeed","AimTarget","WallVisible","WallOccluded","AimFOV","AimDist","EspRange","EspMaxTargets","KickAmount","AimScopePred","ManualAimSpeed","ManualAimFOV","ManualAimDist","ManualAimTarget"}) do lines[#lines+1]="  "..key.." = "..tostring(settings[key]).."," end
            for _,key in ipairs({"AimVisCheck","AimIgKnock","AimIgBot","AimSniperScope","AimShotgun","UnlockFPS","WallSafeMode","ManualAimIgBot","ManualAimIgKnock","ManualAimVisCheck"}) do lines[#lines+1]="  "..key.." = "..tostring(settings[key]==true).."," end
            for key in pairs(STACK_RANGES) do lines[#lines+1]="  "..key.." = "..tostring(settings[key]).."," end
            for key in pairs(STACK_BOOLS) do lines[#lines+1]="  "..key.." = "..tostring(settings[key]==true).."," end
            for _,key in ipairs({"Name","Line","Health","Distance","EnemyCounter"}) do lines[#lines+1]="  V1_"..key.." = "..tostring(_G.g_Botmater_ESPOptions[key]==true).."," end
            for _,key in ipairs({"Name","Line","Box","Health","Distance","Skeleton","Counter"}) do lines[#lines+1]="  V2_"..key.." = "..tostring(_G.g_vipserver_ESPOptions[key]==true).."," end
            lines[#lines+1]="  EspMaster = "..tostring(_G.g_vipserver_VIPShotESP and _G.g_vipserver_VIPShotESP.Enabled==true)..","
            lines[#lines+1]="}"
            local payload=table.concat(lines,"\n")
            local savePaths, seen = {}, {}
            local function addSavePath(candidate)
                candidate = g_vipserver_ESPNormalizeSettingsPath(candidate)
                if type(candidate)=="string" and candidate:sub(-4)==".bak" then candidate=candidate:sub(1,-5) end
                if type(candidate)=="string" and candidate~="" and not seen[candidate] then
                    seen[candidate]=true
                    savePaths[#savePaths+1]=candidate
                end
            end
            addSavePath(F.SettingsReadPath)
            for _,candidate in ipairs(paths) do addSavePath(candidate) end
            if #savePaths==0 then F.Diagnostics.LastSaveError="No settings paths";F.Diagnostics.LastSaveOK=false;return false end
            local lastError = "Settings paths unavailable"
            for _,path in ipairs(savePaths) do
                local wrote,reason,atomic=g_vipserver_ESPWriteSettings(path,payload)
                if wrote then
                    pcall(g_vipserver_ESPWriteSettings,path..".bak",payload)
                    F.SettingsReadPath=path;F.Dirty=false;F.Diagnostics.LastSaveOK=true
                    F.Diagnostics.LastSavePath=path;F.Diagnostics.AtomicSave=atomic
                    F.Diagnostics.LastSaveError=nil
                    return true
                end
                lastError=reason or lastError
            end
            F.Diagnostics.LastSaveError=lastError
            F.Diagnostics.LastSaveOK=false
            return false
        end
        F.MarkDirty=function(immediate) F.Dirty=true;if immediate then F.Save(true) end end
        F.SetIpad=function(enabled)
            _G.MWConfig.IpadView=enabled==true or enabled==1
            _G.LexusState.CustomTextData.IpadViewFOV=settings.IpadFOV
            pcall(g_vipserver_ApplyiPadView)
            F.MarkDirty(true)
        end
        F.SetIpadFOV=function(value)
            settings.IpadFOV=number(value,90,120,120)
            _G.LexusState.CustomTextData.IpadViewFOV=settings.IpadFOV
            pcall(g_vipserver_ApplyiPadView)
            F.MarkDirty(true)
        end
        do
            local function fpsRequire(name)
                local ok,mod=pcall(require,name)
                if ok then return mod end
                return nil
            end
            local function fpsImport(name)
                local ok,mod=pcall(import,name)
                if ok then return mod end
                return nil
            end
            local function fpsCvar(name)
                local value=nil
                pcall(function()
                    local lib=fpsImport("STExtraBlueprintFunctionLibrary")
                    if lib and type(lib.GetConsoleVariableFloatValue)=="function" then
                        value=lib.GetConsoleVariableFloatValue(name)
                    end
                end)
                return tonumber(value)
            end
            local function fpsGameInstance()
                local gi=nil
                pcall(function()
                    local ui=fpsRequire("client.common.ui_util")
                    if ui and type(ui.GetGameInstance)=="function" then gi=ui.GetGameInstance() end
                end)
                if not gi then
                    pcall(function() gi=slua_GameFrontendHUD:GetGameInstance() end)
                end
                return gi
            end
            local function fpsUserSettings()
                local cfg=nil
                pcall(function()
                    local hud=slua_GameFrontendHUD
                    if hud and type(hud.GetUserSettings)=="function" then cfg=hud:GetUserSettings() end
                end)
                return cfg
            end
            local FPSUnlock={Target=144,Patched=false,Active=false,LastEnforce=-999,Undo={},UltraPakRequested=false}
            F.FPS=FPSUnlock
            if type(_G.Zakpubgskin_)~="table" then _G.Zakpubgskin_={} end
            if type(_G.Zakpubgskin)~="table" then _G.Zakpubgskin={} end
            _G.Zakpubgskin_.TargetFPS=144
            _G.Zakpubgskin_.UnlockFPS=settings.UnlockFPS==true
            _G.MWConfig.UnlockFPS=settings.UnlockFPS==true
            if type(_G.OwenNeonRestoreFPS)~="function" then
                _G.OwenNeonRestoreFPS=function()
                    if _G.OwenNeonOriginalFPS~=nil then
                        local gi=fpsGameInstance()
                        if gi then pcall(function() gi:ExecuteCMD("t.MaxFPS",tostring(_G.OwenNeonOriginalFPS)) end) end
                    end
                end
            end
            local function fpsEnsureOriginals()
                if _G.OwenNeonOriginalFPS==nil then
                    local v=fpsCvar("t.MaxFPS")
                    if v~=nil then _G.OwenNeonOriginalFPS=v end
                end
                if FPSUnlock.OriginalFrameRateLimit==nil then
                    local v=fpsCvar("r.FrameRateLimit")
                    if v~=nil then FPSUnlock.OriginalFrameRateLimit=v end
                end
            end
            function FPSUnlock.Install()
                if FPSUnlock.Patched then return true end
                local login=_G.LunarLoginRuntime
                if not (login and login.Authorized) then return false end
                local undo=FPSUnlock.Undo
                local function rep(tbl,key,value)
                    if type(tbl)~="table" then return false end
                    local old=tbl[key]
                    tbl[key]=value
                    undo[#undo+1]=function() tbl[key]=old end
                    return true
                end
                fpsEnsureOriginals()
                pcall(function()
                    local SettingCfg=fpsRequire("client.logic.setting.setting_config")
                    local GraphicSettingDB=fpsRequire("client.slua.umg.NewSetting.GraphicsNew.GraphicSettingDB")
                    if SettingCfg then
                        if SettingCfg.TpViewValue then rep(SettingCfg.TpViewValue,"max",160) end
                        if SettingCfg.FpViewValue then rep(SettingCfg.FpViewValue,"max",160) end
                    end
                    if GraphicSettingDB and GraphicSettingDB.TpViewValue then
                        rep(GraphicSettingDB.TpViewValue,"max",160)
                    end
                end)
                pcall(function()
                    local logic_setting_graphics=fpsRequire("client.slua.logic.setting.logic_setting_graphics")
                    local GSC_FPS=fpsRequire("client.slua.umg.NewSetting.GraphicsNew.Comps.GSC_FPS")
                    local GSC_FPSFT=fpsRequire("client.slua.umg.NewSetting.GraphicsNew.Comps.GSC_FPSFT")
                    local GraphicSettingDB=fpsRequire("client.slua.umg.NewSetting.GraphicsNew.GraphicSettingDB")
                    local KismetMathLibrary=fpsImport("KismetMathLibrary") or _G.KismetMathLibrary
                    local FLinearColor=fpsImport("LinearColor") or _G.FLinearColor
                    if logic_setting_graphics then
                        local old_SetFPS=logic_setting_graphics.SetFPS
                        rep(logic_setting_graphics,"SetFPS",function(gameInstance,FPSLevel)
                            if old_SetFPS then pcall(old_SetFPS,gameInstance,FPSLevel) end
                            if FPSLevel==8 then
                                fpsEnsureOriginals()
                                local target=tonumber(FPSUnlock.Target) or 144
                                if target<=0 then target=144 end
                                if gameInstance then
                                    pcall(function()
                                        gameInstance:ExecuteCMD("t.MaxFPS",tostring(target))
                                        gameInstance:ExecuteCMD("r.FrameRateLimit",tostring(target))
                                    end)
                                end
                            end
                        end)
                    end
                    if GSC_FPS and rawget(GSC_FPS,"__inner_impl") then
                        local fps_impl=rawget(GSC_FPS,"__inner_impl")
                        rep(fps_impl,"GetMaxFPSLevel",function(self) return 8,8 end)
                        rep(fps_impl,"InitRealSupportFPS",function(self)
                            local RealSupportFPS={}
                            for i=1,8 do RealSupportFPS[i]={true,true} end
                            if GraphicSettingDB then
                                pcall(function()
                                    GraphicSettingDB:UpdateUIData(GraphicSettingDB.RealSupportFPS,RealSupportFPS,false)
                                end)
                            end
                            return RealSupportFPS
                        end)
                        rep(fps_impl,"UpdateSelectedFPSState",function(self,selectedLevel)
                            if not slua.isValid(self.UIRoot) then return end
                            local map={[2]=20,[3]=25,[4]=30,[5]=40,[6]=60,[7]=90,[8]=120}
                            for level=2,8 do
                                local name="NodeFps"..(map[level] or 120)
                                local widget=self.UIRoot[name]
                                if slua.isValid(widget) then
                                    widget:SetIsEnabled(true)
                                    pcall(function() widget:SetRenderOpacity(1.0) end)
                                    local switcher=self.UIRoot["WidgetSwitcher_"..level]
                                    if slua.isValid(switcher) then
                                        switcher:SetActiveWidgetIndex(level==selectedLevel and 0 or 1)
                                    end
                                end
                            end
                        end)
                    end
                    if GSC_FPSFT and rawget(GSC_FPSFT,"__inner_impl") then
                        local ft_impl=rawget(GSC_FPSFT,"__inner_impl")
                        local NMinFPS,NStep,NMaxFPS=90,1,144
                        local function clamp(v,mn,mx)
                            if v<mn then return mn end
                            if mx<v then return mx end
                            return v
                        end
                        local function lerp(a,b,t) return a+(b-a)*t end
                        local function _getColorByPercent(start,finish,percent)
                            if not FLinearColor then return nil end
                            return FLinearColor(
                                lerp(start.R,finish.R,percent),
                                lerp(start.G,finish.G,percent),
                                lerp(start.B,finish.B,percent),
                                lerp(start.A,finish.A,percent))
                        end
                        local function fpsFineValue(raw)
                            local value=tonumber(raw) or NMaxFPS
                            return clamp(value,NMinFPS,NMaxFPS)
                        end
                        rep(ft_impl,"ShowOrHide",function(self)
                            self:SelfHitTestInvisible()
                            if self.InitFPSFTSwitch then self:InitFPSFTSwitch() end
                        end)
                        rep(ft_impl,"InitFPSFTSwitch",function(self)
                            local FPSFineTuneSwitch=GraphicSettingDB:GetUIData(GraphicSettingDB.FPSFineTuneSwitch)
                            if self.UIRoot.Setting_Switch then
                                self.UIRoot.Setting_Switch:SetSwitcherEnable2(FPSFineTuneSwitch,true)
                            end
                            if self.UIRoot.CanvasPanel_8 then
                                self:SetWidgetVisible(self.UIRoot.CanvasPanel_8,FPSFineTuneSwitch)
                            end
                            if self.UIRoot.WidgetSwitcher_0 then
                                self.UIRoot.WidgetSwitcher_0:SetActiveWidgetIndex(2)
                            end
                            if self.InitFPSFTValue165 then self:InitFPSFTValue165() end
                        end)
                        rep(ft_impl,"InitFPSFTValue165",function(self)
                            local itemRoot=self.UIRoot
                            local FPSFineTuneSwitch=GraphicSettingDB:GetUIData(GraphicSettingDB.FPSFineTuneSwitch)
                            local FPSFineTuneNum=NMaxFPS
                            if FPSFineTuneSwitch then
                                FPSFineTuneNum=fpsFineValue(GraphicSettingDB:GetUIData(GraphicSettingDB.FPSFineTuneNum))
                                itemRoot.Slider_screen3:SetLocked(false)
                                if FLinearColor then
                                    itemRoot.ProgressBar_screen3:SetFillColorAndOpacity(FLinearColor(1.0,1.0,1.0,1.0))
                                    itemRoot.Slider_screen3:SetSliderHandleColor(FLinearColor(1.0,1.0,1.0,1.0))
                                end
                            else
                                itemRoot.Slider_screen3:SetLocked(true)
                                if FLinearColor then
                                    itemRoot.ProgressBar_screen3:SetFillColorAndOpacity(FLinearColor(1.0,0.625,0.6,1))
                                    itemRoot.Slider_screen3:SetSliderHandleColor(FLinearColor(1.0,0.625,0.6,1.0))
                                end
                            end
                            local FPSFineTunePer=(FPSFineTuneNum-NMinFPS)/(NMaxFPS-NMinFPS)
                            itemRoot.Veihclescreen3:SetText(tostring(FPSFineTuneNum))
                            itemRoot.Slider_screen3:SetValue(FPSFineTunePer)
                            itemRoot.ProgressBar_screen3:SetPercent(FPSFineTunePer)
                            if FLinearColor then
                                local startColor=FLinearColor(1.0,1.0,1.0,1.0)
                                local midColor=FLinearColor(1.0,0.54,0.11,1.0)
                                local endColor=FLinearColor(1.0,0.23,0.15,1.0)
                                local sliderColor=FPSFineTunePer<0.4 and startColor
                                    or _getColorByPercent(midColor,endColor,(FPSFineTunePer-0.4)/0.6)
                                itemRoot.Slider_screen3:SetSliderHandleColor(sliderColor)
                            end
                        end)
                        rep(ft_impl,"OnFPSFTValueChange3",function(self,FPSFineTuneNum)
                            local value=fpsFineValue(FPSFineTuneNum)
                            GraphicSettingDB:UpdateUIData(GraphicSettingDB.FPSFineTuneNum,value)
                            FPSUnlock.Target=value
                            _G.Zakpubgskin_.TargetFPS=value
                            if self.InitFPSFTValue165 then self:InitFPSFTValue165() end
                            if self:GetParentUI() then self:GetParentUI():SetDirty(true) end
                            local gameInstance=GraphicSettingDB.GetGameInstance and GraphicSettingDB.GetGameInstance()
                            if gameInstance then
                                gameInstance:ExecuteCMD("t.MaxFPS",tostring(value))
                                gameInstance:ExecuteCMD("r.FrameRateLimit",tostring(value))
                            end
                        end)
                        rep(ft_impl,"OnFPSFTSliderValueChange3",function(self,value)
                            if GraphicSettingDB:GetUIData(GraphicSettingDB.FPSFineTuneSwitch) and KismetMathLibrary then
                                local FPSFineTuneNum=KismetMathLibrary.FCeil(value*(NMaxFPS-NMinFPS)/NStep)*NStep+NMinFPS
                                self:OnFPSFTValueChange3(clamp(FPSFineTuneNum,NMinFPS,NMaxFPS))
                            end
                        end)
                        rep(ft_impl,"OnFPSFTAdd",ft_impl.OnFPSFTAdd3)
                        rep(ft_impl,"OnFPSFTMinus",ft_impl.OnFPSFTMinus3)
                        rep(ft_impl,"OnFPSFTAdd2",ft_impl.OnFPSFTAdd3)
                        rep(ft_impl,"OnFPSFTMinus2",ft_impl.OnFPSFTMinus3)
                        rep(ft_impl,"OnFPSFTSliderValueChange",ft_impl.OnFPSFTSliderValueChange3)
                        rep(ft_impl,"OnFPSFTSliderValueChange2",ft_impl.OnFPSFTSliderValueChange3)
                    end
                end)
                pcall(function()
                    local ERQ=fpsImport("ERenderQuality")
                    local GHU=fpsRequire("client.slua.umg.NewSetting.GraphicsNew.GraphicHelperUtil")
                    local LSG=fpsRequire("client.slua.logic.setting.logic_setting_graphics")
                    local GraphicSettingDB=fpsRequire("client.slua.umg.NewSetting.GraphicsNew.GraphicSettingDB")
                    local GraphicConst=fpsRequire("client.slua.umg.NewSetting.GraphicsNew.GraphicConst")
                    if type(GHU)=="table" and not GHU.Zakpubgskin_1 then
                        rep(GHU,"Zakpubgskin_1",true)
                        rep(GHU,"GetEffectiveQuality",function(targetQuality) return targetQuality end)
                    end
                    if type(LSG)=="table" and not LSG.Zakpubgskin_1 then
                        rep(LSG,"Zakpubgskin_1",true)
                        rep(LSG,"MountQualityPak",function(renderQuality)
                            if renderQuality==ERQ.ULTRAHIGHDEFINITION then
                                pcall(LSG.MountPakFile)
                            else
                                pcall(LSG.UnmountPakFile)
                            end
                        end)
                    end
                    local GSC_Quality=fpsRequire("client.slua.umg.NewSetting.GraphicsNew.Comps.GSC_Quality")
                    local q_impl=GSC_Quality and rawget(GSC_Quality,"__inner_impl")
                    if q_impl and not q_impl.Zakpubgskin_1 then
                        rep(q_impl,"Zakpubgskin_1",true)
                        rep(q_impl,"OnClickQuality",function(self,quality)
                            pcall(function()
                                if _G.sound_config then self:PlayAudio(_G.sound_config.click_v1) end
                            end)
                            if type(GHU)~="table" or not GHU.CanChangeArtQuality or not GHU.CanChangeArtQuality(quality) then return end
                            local function apply(bSave)
                                if not slua.isValid(self.UIRoot) then return end
                                GraphicSettingDB:UpdateSelectedQuality(quality)
                                self:UpdateUI()
                                if bSave then self:GetParentUI():SaveQualityAndFPS() end
                                self:GetParentUI():SetDirty(true)
                            end
                            if quality==ERQ.VERYSMOOTH then apply(false);return end
                            local FPSLevel=GraphicSettingDB:GetUIData(GraphicSettingDB.SelectedFPS)
                            if ((quality==ERQ.HIGHDEFINITIONPLUS or quality==ERQ.ULTRAHIGHDEFINITION or quality==ERQ.HIGHDEFINITION)
                                and FPSLevel==GraphicConst.FPSLevelDef.FPS60)
                                or FPSLevel>=GraphicConst.FPSLevelDef.FPS90 then
                                self:ChangeQualityAndFPSConfirm(function() apply(true) end)
                            else
                                apply(false)
                            end
                        end)
                        local old_UD=q_impl.UpdateDownload
                        rep(q_impl,"UpdateDownload",function(self,...)
                            if old_UD then pcall(old_UD,self,...) end
                            pcall(function()
                                local gi=slua_GameFrontendHUD:GetGameInstance()
                                if not gi or gi:GetDeviceMaxSupportLevel()>=ERQ.ULTRAHIGHDEFINITION then return end
                                if not GameStatus.IsInLobbyOrMainCity() then return end
                                local PufferConst=fpsRequire("client.slua.logic.download.puffer_const")
                                local cdh=fpsRequire("client.slua.common.common_download_handler")
                                cdh.CreateDownloadUIReturnUIBase(
                                    PufferConst.ENUM_DownloadType.RES,
                                    {"res_baltichd"},
                                    self,self.UIRoot.Panel_SuperHigh,
                                    {showProgress=true,pos=FVector2D(6,-6),size=20})
                            end)
                        end)
                    end
                    local GSC_HDR=fpsRequire("client.slua.umg.NewSetting.GraphicsNew.Comps.GSC_HDR_Item")
                    local h_impl=GSC_HDR and rawget(GSC_HDR,"__inner_impl")
                    if h_impl and not h_impl.Zakpubgskin_1 then
                        rep(h_impl,"Zakpubgskin_1",true)
                        rep(h_impl,"trySetQuality",function(self,quality,toggleIndex,isFight)
                            if type(GHU)~="table" or not GHU.CanChangeArtQuality or not GHU.CanChangeArtQuality(quality) then return end
                            local function inner()
                                if isFight then self.curSelectedQuality_Fight=quality
                                else self.curSelectedQuality=quality end
                                self:UpdateHDRQualityAndFPS(quality,isFight)
                                self:switchToggle(toggleIndex,isFight)
                                self:GetParentUI():SetDirty(true)
                            end
                            if isFight and (quality==ERQ.HIGHDEFINITIONPLUS or quality==ERQ.ULTRAHIGHDEFINITION) then
                                local CommonMsgBoxMgr=fpsRequire("client.slua.logic.common.logic_common_msg_box")
                                local LU=_G.LocUtil
                                if CommonMsgBoxMgr and type(CommonMsgBoxMgr.Show)=="function" then
                                    CommonMsgBoxMgr.Show(2,
                                        LU and LU.GetLocalizeResStr(101001) or "",
                                        LU and LU.GetLocalizeResStr(200000455) or "",
                                        inner)
                                else
                                    inner()
                                end
                            else
                                inner()
                            end
                        end)
                    end
                end)
                if #undo==0 then return false end
                FPSUnlock.Patched=true
                if type(_G.Zakpubgskin)=="table" then _G.Zakpubgskin.GraphicsUnlocked=true end
                return true
            end
            function FPSUnlock.EnsurePak()
                if FPSUnlock.UltraPakRequested then return end
                local ERQ=fpsImport("ERenderQuality")
                pcall(function()
                    local cfg=fpsUserSettings()
                    if not cfg or not ERQ or (cfg.BattleRenderQuality~=ERQ.ULTRAHIGHDEFINITION
                        and cfg.LobbyRenderQuality~=ERQ.ULTRAHIGHDEFINITION) then return end
                    local PufferConst=fpsRequire("client.slua.logic.download.puffer_const")
                    local PM=fpsRequire("client.slua.logic.download.puffer.puffer_manager")
                    if not PufferConst or not PM then return end
                    local st=PM.GetState(PufferConst.ENUM_DownloadType.RES,{"res_baltichd"})
                    if st==PufferConst.ENUM_DownloadState.Done then
                        FPSUnlock.UltraPakRequested=true
                        return
                    end
                    FPSUnlock.UltraPakRequested=true
                    PM.Download(PufferConst.ENUM_DownloadType.RES,{"res_baltichd"},"ZakpubgskinUltraHD",function() end)
                end)
            end
            function FPSUnlock.Enforce()
                local hud=slua_GameFrontendHUD
                local cfg=fpsUserSettings()
                if cfg and cfg.BattleFPS~=8 then
                    if FPSUnlock.OriginalBattleFPS==nil then FPSUnlock.OriginalBattleFPS=cfg.BattleFPS end
                    pcall(function() hud:BeginModifyUserSettings() end)
                    cfg.BattleFPS=8
                    pcall(function() hud:FinishModifyUserSettings() end)
                end
                fpsEnsureOriginals()
                local target=tonumber(FPSUnlock.Target) or 144
                if target<=0 then target=144 end
                if _G.Zakpubgskin_ then _G.Zakpubgskin_.TargetFPS=target end
                local curFPS=fpsCvar("t.MaxFPS")
                local curLimit=fpsCvar("r.FrameRateLimit")
                local need=(curFPS==nil or math.abs(curFPS-target)>0.1)
                    or (curLimit==nil or math.abs(curLimit-target)>0.1)
                if need then
                    local gi=fpsGameInstance()
                    if gi then
                        pcall(function()
                            gi:ExecuteCMD("t.MaxFPS",tostring(target))
                            gi:ExecuteCMD("r.FrameRateLimit",tostring(target))
                        end)
                    end
                end
            end
            function FPSUnlock.Restore()
                local undo=FPSUnlock.Undo
                for i=#undo,1,-1 do pcall(undo[i]) end
                FPSUnlock.Undo={}
                FPSUnlock.Patched=false
                FPSUnlock.Active=false
                FPSUnlock.LastEnforce=-999
                if type(_G.Zakpubgskin)=="table" then _G.Zakpubgskin.GraphicsUnlocked=false end
                local gi=fpsGameInstance()
                if gi then
                    if _G.OwenNeonOriginalFPS~=nil then
                        pcall(function() gi:ExecuteCMD("t.MaxFPS",tostring(_G.OwenNeonOriginalFPS)) end)
                    end
                    if FPSUnlock.OriginalFrameRateLimit~=nil then
                        pcall(function() gi:ExecuteCMD("r.FrameRateLimit",tostring(FPSUnlock.OriginalFrameRateLimit)) end)
                    end
                end
                _G.OwenNeonOriginalFPS=nil
                FPSUnlock.OriginalFrameRateLimit=nil
                if FPSUnlock.OriginalBattleFPS~=nil then
                    local orig=FPSUnlock.OriginalBattleFPS
                    pcall(function()
                        local hud=slua_GameFrontendHUD
                        local cfg=hud and hud:GetUserSettings()
                        if cfg then
                            hud:BeginModifyUserSettings()
                            cfg.BattleFPS=orig
                            hud:FinishModifyUserSettings()
                        end
                    end)
                    FPSUnlock.OriginalBattleFPS=nil
                end
            end
            function FPSUnlock.Step()
                if not settings.UnlockFPS then
                    if FPSUnlock.Active or FPSUnlock.Patched then FPSUnlock.Restore() end
                    return
                end
                local login=_G.LunarLoginRuntime
                if not (login and login.Authorized) then
                    if FPSUnlock.Active or FPSUnlock.Patched then FPSUnlock.Restore() end
                    return
                end
                FPSUnlock.Active=true
                if not FPSUnlock.Patched then FPSUnlock.Install() end
                if _G.Zakpubgskin_ then _G.Zakpubgskin_.UnlockFPS=true end
                FPSUnlock.Enforce()
                FPSUnlock.EnsurePak()
            end
            F.SetUnlockFPS=function(enabled)
                local on=(enabled==true or enabled==1 or enabled=="1")
                settings.UnlockFPS=on
                _G.MWConfig.UnlockFPS=on
                if type(_G.Zakpubgskin_)~="table" then _G.Zakpubgskin_={} end
                _G.Zakpubgskin_.UnlockFPS=on
                _G.Zakpubgskin_.TargetFPS=FPSUnlock.Target or 144
                if on then
                    FPSUnlock.LastEnforce=-999
                    local ok,err=pcall(FPSUnlock.Step)
                    if not ok then F.Error("FPS.Unlock",err) end
                else
                    if FPSUnlock.Active or FPSUnlock.Patched or _G.OwenNeonOriginalFPS~=nil or FPSUnlock.OriginalBattleFPS~=nil or #FPSUnlock.Undo>0 then
                        local ok,err=pcall(FPSUnlock.Restore)
                        if not ok then F.Error("FPS.Restore",err) end
                    end
                    _G.Zakpubgskin_.UnlockFPS=false
                    _G.MWConfig.UnlockFPS=false
                end
                if on and F.Wake then F.Wake() end
                F.MarkDirty(true)
                return true
            end
        end
        F.SetKickControl=function(enabled)
            settings.KickControl=(enabled==true or enabled==1)
            if not settings.KickControl and _G.LunarKick then pcall(_G.LunarKick.Stop) end
            F.MarkDirty(true)
            if F.Wake then F.Wake() end
            return true
        end
        F.SetKickAmount=function(value)
            settings.KickAmount=number(value,0,100,100)
            F.MarkDirty(true)
            return true
        end
        local function aimTouchField(suffix,value)
            local data=_G.XthrlenState and _G.XthrlenState.CustomTextData
            if not data then return end
            data["AimTouchHip"..suffix]=value
            data["AimTouchScope"..suffix]=value
            data["AimTouchSniper"..suffix]=value
        end
        local function applyAimTuning()
            local data=_G.XthrlenState and _G.XthrlenState.CustomTextData
            if not data then return end
            local bone=aimBoneCode(settings.AimTarget)
            data.AimTouchHipBone=bone
            data.AimTouchScopeBone=bone
            data.AimTouchSniperBone=bone
            data.AimTouchHipSpeed=settings.AimSpeed
            data.AimTouchScopeSpeed=settings.AimSpeed
            data.AimTouchSniperSpeed=settings.AimSpeed
            data.AimTouchHipFOV=settings.AimFOV
            data.AimTouchScopeFOV=settings.AimFOV
            data.AimTouchSniperFOV=settings.AimFOV
            data.AimTouchHipDist=settings.AimDist
            data.AimTouchScopeDist=settings.AimDist
            data.AimTouchSniperDist=settings.AimDist
        end
        F.ApplyAimTuning=applyAimTuning
        local function applyStackAim()
            local cfg=_G.XthrlenConfig
            local data=_G.XthrlenState and _G.XthrlenState.CustomTextData
            if cfg then
                local fromStack=(F.AimSource=="stack")
                cfg.AimTouchHipfire=settings.StackAimHipfire==true or (not fromStack and settings.AimEnabled==true)
                cfg.AimTouchScopeAll=settings.StackAimScopeAll==true or (not fromStack and settings.AimEnabled==true)
                cfg.AimTouchSG=settings.StackAimSG==true or settings.AimShotgun==true
                cfg.AimTouchScopeSniper=settings.StackAimSniper==true or settings.AimSniperScope==true
                cfg.AimTouchHipVisCheck=settings.StackAimHipVis==true
                cfg.AimTouchScopeVisCheck=settings.StackAimScopeVis==true
                cfg.AimTouchSniperVisCheck=settings.StackAimSniperVis==true
                cfg.AimTouchSGVisCheck=settings.StackAimSGVis==true
                cfg.AimTouchHipIgKnock=settings.StackAimHipIgKnock==true
                cfg.AimTouchScopeIgKnock=settings.StackAimScopeIgKnock==true
                cfg.AimTouchSniperIgKnock=settings.StackAimSniperIgKnock==true
                cfg.AimTouchSGIgKnock=settings.StackAimSGIgKnock==true
                cfg.AimTouchHipIgBot=settings.StackAimHipIgBot==true
                cfg.AimTouchScopeIgBot=settings.StackAimScopeIgBot==true
                cfg.AimTouchSniperIgBot=settings.StackAimSniperIgBot==true
                cfg.AimTouchSGIgBot=settings.StackAimSGIgBot==true
            end
            if data then
                data.AimTouchHipBone=settings.StackAimHipBone
                data.AimTouchScopeBone=settings.StackAimScopeBone
                data.AimTouchSniperBone=settings.StackAimSniperBone
                data.AimTouchSGBone=settings.StackAimSGBone
                data.AimTouchHipSpeed=settings.StackAimHipSpeed
                data.AimTouchScopeSpeed=settings.StackAimScopeSpeed
                data.AimTouchSniperSpeed=settings.StackAimSniperSpeed
                data.AimTouchSGSpeed=settings.StackAimSGSpeed
                data.AimTouchHipFOV=settings.StackAimHipFOV
                data.AimTouchScopeFOV=settings.StackAimScopeFOV
                data.AimTouchSniperFOV=settings.StackAimSniperFOV
                data.AimTouchSGFOV=settings.StackAimSGFOV
                data.AimTouchHipDist=settings.StackAimHipDist
                data.AimTouchScopeDist=settings.StackAimScopeDist
                data.AimTouchSniperDist=settings.StackAimSniperDist
                data.AimTouchSGDist=settings.StackAimSGDist
                data.AimTouchScopePred=settings.StackAimScopePred
                data.AimTouchSniperPred=settings.StackAimSniperPred
                data.AimTouchScopeRecoil=settings.StackAimScopeRecoil
                data.AimTouchSniperCond=settings.StackAimSniperCond
                data.AimTouchSGCond=settings.StackAimSGCond
                data.AimTouchHipCond=settings.StackAimHipCond
                data.AimTouchScopeCond=settings.StackAimScopeCond
            end
            if cfg and not settings.StackAimSG and settings.AimShotgun then
                cfg.AimTouchSGVisCheck=settings.ManualAimVisCheck==true
                cfg.AimTouchSGIgKnock=settings.ManualAimIgKnock==true
                cfg.AimTouchSGIgBot=settings.ManualAimIgBot==true
            end
            F.AimLastClock=nil;F.AimDue=0
        end
        F.ApplyStackAim=applyStackAim
        F.SetStackToggle=function(key,enabled)
            if STACK_BOOLS[key]==nil then return false end
            local on=enabled==true or enabled==1
            if settings[key]==on then F.AimSource="stack";settings.StackAimActive=true;applyStackAim();return true end
            settings[key]=on
            F.AimSource="stack";settings.StackAimActive=true
            applyStackAim()
            F.MarkDirty(true)
            if F.Wake then F.Wake() end
            return true
        end
        F.SetStackValue=function(key,value,silent)
            local range=STACK_RANGES[key]
            if not range then return false end
            local v=number(value,range[1],range[2],settings[key])
            if settings[key]==v then F.AimSource="stack";settings.StackAimActive=true;applyStackAim();return true end
            settings[key]=v
            F.AimSource="stack";settings.StackAimActive=true
            applyStackAim()
            if not silent then
                F.MarkDirty(true)
                if F.Wake then F.Wake() end
            end
            return true
        end
        F.SetAimSpeed=function(value)
            F.AimSource="old";settings.StackAimActive=false
            local previousSpeed=settings.AimSpeed
            settings.AimSpeed=number(value,100,120,100)
            aimTouchField("Speed",settings.AimSpeed)
            if settings.AimSpeed~=previousSpeed then
                F.AimLastClock=nil;F.AimDue=0
                if _G.XthrlenState then _G.XthrlenState.offPitch=0;_G.XthrlenState.offYaw=0 end
            end
            F.MarkDirty(true)
        end
        F.SetAimTarget=function(value)
            F.AimSource="old";settings.StackAimActive=false
            settings.AimTarget=number(value,1,3,1)
            aimTouchField("Bone",aimBoneCode(settings.AimTarget))
            F.MarkDirty(true)
        end
        F.SetAimFOV=function(value)
            F.AimSource="old";settings.StackAimActive=false
            settings.AimFOV=number(value,10,100,30)
            aimTouchField("FOV",settings.AimFOV)
            F.AimLastClock=nil;F.AimDue=0
            F.MarkDirty(true)
        end
        F.SetAimDist=function(value)
            F.AimSource="old";settings.StackAimActive=false
            settings.AimDist=number(value,50,400,120)
            aimTouchField("Dist",settings.AimDist)
            F.AimLastClock=nil;F.AimDue=0
            F.MarkDirty(true)
        end
        F.SetAimScopePred=function(value)
            F.AimSource="old";settings.StackAimActive=false
            settings.AimScopePred=number(value,0,100,0)
            local data=_G.XthrlenState and _G.XthrlenState.CustomTextData
            if data then
                data.AimTouchScopePred=settings.AimScopePred
                data.AimTouchSniperPred=settings.AimScopePred
            end
            F.AimLastClock=nil;F.AimDue=0
            F.MarkDirty(true)
        end
        F.SetAimVisCheck=function(enabled)
            F.AimSource="old";settings.StackAimActive=false
            settings.AimVisCheck=enabled==true or enabled==1
            local cfg=_G.XthrlenConfig
            if cfg then
                cfg.AimTouchHipVisCheck=settings.AimVisCheck
                cfg.AimTouchScopeVisCheck=settings.AimVisCheck
                cfg.AimTouchSniperVisCheck=settings.AimVisCheck
            end
            F.MarkDirty(true)
        end
        F.SetAimIgKnock=function(enabled)
            F.AimSource="old";settings.StackAimActive=false
            settings.AimIgKnock=enabled==true or enabled==1
            local cfg=_G.XthrlenConfig
            if cfg then
                cfg.AimTouchHipIgKnock=settings.AimIgKnock
                cfg.AimTouchScopeIgKnock=settings.AimIgKnock
                cfg.AimTouchSniperIgKnock=settings.AimIgKnock
            end
            F.MarkDirty(true)
        end
        F.SetAimIgBot=function(enabled)
            F.AimSource="old";settings.StackAimActive=false
            settings.AimIgBot=enabled==true or enabled==1
            local cfg=_G.XthrlenConfig
            if cfg then
                cfg.AimTouchHipIgBot=settings.AimIgBot
                cfg.AimTouchScopeIgBot=settings.AimIgBot
                cfg.AimTouchSniperIgBot=settings.AimIgBot
            end
            F.MarkDirty(true)
        end
        F.ApplyManualAim=function()
            local cfg=_G.XthrlenConfig
            local data=_G.XthrlenState and _G.XthrlenState.CustomTextData
            local on=settings.AimShotgun==true
            local stackOwnsSG=settings.StackAimSG==true and (F.AimSource=="stack" or not on)
            if cfg then
                if stackOwnsSG then
                    cfg.AimTouchSGVisCheck=settings.StackAimSGVis==true
                    cfg.AimTouchSGIgBot=settings.StackAimSGIgBot==true
                    cfg.AimTouchSGIgKnock=settings.StackAimSGIgKnock==true
                else
                    if on then
                        cfg.AimTouchSGVisCheck = settings.ManualAimVisCheck==true
                        cfg.AimTouchSGIgBot    = settings.ManualAimIgBot==true
                        cfg.AimTouchSGIgKnock  = settings.ManualAimIgKnock==true
                    else
                        cfg.AimTouchSGVisCheck = settings.AimVisCheck==true
                        cfg.AimTouchSGIgBot    = settings.AimIgBot==true
                        cfg.AimTouchSGIgKnock  = settings.AimIgKnock==true
                    end
                end
            end
            if data then
                if stackOwnsSG then
                    data.AimTouchSGSpeed=settings.StackAimSGSpeed
                    data.AimTouchSGFOV=settings.StackAimSGFOV
                    data.AimTouchSGDist=settings.StackAimSGDist
                    data.AimTouchSGBone=settings.StackAimSGBone
                    data.AimTouchSGCond=settings.StackAimSGCond
                elseif on then
                    data.AimTouchSGSpeed = settings.ManualAimSpeed
                    data.AimTouchSGFOV   = settings.ManualAimFOV
                    data.AimTouchSGDist  = settings.ManualAimDist
                    data.AimTouchSGBone  = aimBoneCode(settings.ManualAimTarget)
                else
                    data.AimTouchSGSpeed = settings.AimSpeed
                    data.AimTouchSGFOV   = math.max(40,settings.AimFOV)
                    data.AimTouchSGDist  = 30
                    data.AimTouchSGBone  = 2
                end
            end
            if settings.StackAimSG and F.AimSource=="stack" and type(applyStackAim)=="function" then applyStackAim()
            else F.AimLastClock=nil;F.AimDue=0 end
        end
        local function manualDirty()
            F.ApplyManualAim();F.MarkDirty(true)
            if F.Wake then F.Wake() end
            return true
        end
        F.SetManualAimSpeed=function(value)
            F.AimSource="old";settings.StackAimActive=false;settings.ManualAimSpeed=number(value,100,120,100);return manualDirty() end
        F.SetManualAimFOV=function(value)
            F.AimSource="old";settings.StackAimActive=false;settings.ManualAimFOV=number(value,10,100,30);return manualDirty() end
        F.SetManualAimDist=function(value)
            F.AimSource="old";settings.StackAimActive=false;settings.ManualAimDist=number(value,50,400,120);return manualDirty() end
        F.SetManualAimTarget=function(value)
            F.AimSource="old";settings.StackAimActive=false;settings.ManualAimTarget=number(value,1,3,1);return manualDirty() end
        F.SetManualAimIgBot=function(enabled) settings.ManualAimIgBot=enabled==true or enabled==1;return manualDirty() end
        F.SetManualAimIgKnock=function(enabled) settings.ManualAimIgKnock=enabled==true or enabled==1;return manualDirty() end
        F.SetManualAimVisCheck=function(enabled) settings.ManualAimVisCheck=enabled==true or enabled==1;return manualDirty() end
        F.SetEspRange=function(value)
            settings.EspRange=number(value,400,1000,1000)
            if _G.g_vipserver_VIPShotESP then
                _G.g_vipserver_VIPShotESP.MaxRangeMeters=settings.EspRange
            end
            if _G.g_Botmater_VIPShotESP then
                _G.g_Botmater_VIPShotESP.MaxRangeMeters=settings.EspRange
            end
            F.MarkDirty(true)
            if F.Wake then F.Wake() end
        end
        F.SetEspMaxTargets=function(value)
            settings.EspMaxTargets=number(value,5,64,50)
            if _G.g_vipserver_VIPShotESP then
                _G.g_vipserver_VIPShotESP.MaxRendered=settings.EspMaxTargets
            end
            F.MarkDirty(true)
            if F.Wake then F.Wake() end
        end
        F.SetAimSniperScope=function(enabled)
            F.AimSource="old";settings.StackAimActive=false
            settings.AimSniperScope=enabled==true or enabled==1
            local cfg=_G.XthrlenConfig
            if cfg then cfg.AimTouchScopeSniper=settings.AimSniperScope or settings.StackAimSniper==true end
            local data=_G.XthrlenState and _G.XthrlenState.CustomTextData
            if data and not (settings.StackAimSniper and F.AimSource=="stack") then
                data.AimTouchSniperCond=2
            end
            if settings.StackAimSniper and F.AimSource=="stack" and type(applyStackAim)=="function" then applyStackAim() end
            F.AimLastClock=nil;F.AimDue=0
            F.MarkDirty(true)
            if F.Wake then F.Wake() end
        end
        F.SetAimShotgun=function(enabled)
            F.AimSource="old";settings.StackAimActive=false
            settings.AimShotgun=enabled==true or enabled==1
            local cfg=_G.XthrlenConfig
            if cfg then cfg.AimTouchSG=settings.AimShotgun or settings.StackAimSG==true end
            local data=_G.XthrlenState and _G.XthrlenState.CustomTextData
            if data and not (settings.StackAimSG and F.AimSource=="stack") then
                data.AimTouchSGCond=2
            end
            if type(F.ApplyManualAim)=="function" then F.ApplyManualAim() end
            F.AimLastClock=nil;F.AimDue=0
            F.MarkDirty(true)
            if F.Wake then F.Wake() end
        end
        F.AimSettingsEventType=-14050701
        F.AimSettingsEventID=1
        F.SetAimMode=function(value)
            local mode=F.Clamp(value,0,2,0)
            local changed=settings.AimEnabled~=(mode==1) or settings.Aim2Enabled~=(mode==2)
            settings.AimEnabled=mode==1
            settings.Aim2Enabled=mode==2
            _G.XthrlenConfig.AimTouchEnable=settings.AimEnabled
            if settings.AimEnabled then
                F.AimSource="stack"
                if type(F.ApplyStackAim)=="function" then F.ApplyStackAim() end
            end
            if not settings.AimEnabled then
                _G.XthrlenState.offPitch=0;_G.XthrlenState.offYaw=0;F.AimLastClock=nil
            end
            if not settings.Aim2Enabled and F.Aim2 then F.Aim2.Stop() end
            if F.Aim2 then F.Aim2.Due=0 end
            F.MarkDirty(true)
            if F.Wake then F.Wake() end
            if changed and EventSystem and type(EventSystem.postEvent)=="function" then
                local ok,err=pcall(EventSystem.postEvent,EventSystem,F.AimSettingsEventType,F.AimSettingsEventID)
                if not ok then F.Error("Aim.SettingsRefresh",err) end
            end
        end
        F.SetAim=function(enabled)
            local on=enabled==true or enabled==1
            F.SetAimMode(on and 1 or (settings.Aim2Enabled and 2 or 0))
        end
        F.SetAim2=function(enabled)
            local on=enabled==true or enabled==1
            F.SetAimMode(on and 2 or (settings.AimEnabled and 1 or 0))
        end
        F.RefreshWallSettings=function()
            if EventSystem and type(EventSystem.postEvent)=="function" then
                local ok,err=pcall(EventSystem.postEvent,EventSystem,-14050701,3)
                if not ok then F.Error("Wall.SettingsRefresh",err) end
            end
        end
        F.SetWall=function(enabled)
            local changed=settings.WallEnabled~=(enabled==true or enabled==1)
            settings.WallEnabled=enabled==true or enabled==1
            if not settings.WallEnabled and F.Wall then F.Wall.Stop() end
            if settings.WallEnabled and F.Wall then
                F.Wall.Errors=0;F.Wall.Quarantine=false;F.Wall.PausedTill=0
                _G.LunarWallNotice=nil
            end
            F.MarkDirty(true)
            if changed then F.RefreshWallSettings() end
            if F.Wake then F.Wake() end
        end
        F.SetWallColor=function(key,value)
            if key~="WallVisible" and key~="WallOccluded" then return false end
            local v=number(value,1,7,settings[key])
            if settings[key]==v then return true end
            settings[key]=v
            if F.Wall then F.Wall.UpdateColors() end
            F.MarkDirty(true)
            F.RefreshWallSettings()
            if settings.WallEnabled and F.Wake then F.Wake() end
            return true
        end
        F.SetWallSafeMode=function(enabled)
            settings.WallSafeMode=(enabled==true or enabled==1)
            if F.Wall then
                F.Wall.SafeMode=settings.WallSafeMode
                F.Wall.LastTick=-999
            end
            F.MarkDirty(true)
            if settings.WallEnabled and F.Wake then F.Wake() end
            return true
        end
        local v1Keys={"Name","Line","Health","Distance","EnemyCounter"}
        local v2Keys={"Name","Line","Box","Health","Distance","Skeleton","Counter"}
        local v1ToV2={Name="Name",Line="Line",Health="Health",Distance="Distance",EnemyCounter="Counter"}
        local v2ToV1={Name="Name",Line="Line",Health="Health",Distance="Distance",Counter="EnemyCounter"}
        local v2Valid={Name=true,Line=true,Box=true,Health=true,Distance=true,Skeleton=true,Counter=true}
        F.ESPSettingsEventType=-14050701
        F.ESPSettingsEventID=2
        local function applyESP(version,key,on)
            local first,second=false,false
            local own=version==1 and _G.g_Botmater_ESPOptions or _G.g_vipserver_ESPOptions
            local other=version==1 and _G.g_vipserver_ESPOptions or _G.g_Botmater_ESPOptions
            local mapped=(version==1 and v1ToV2 or v2ToV1)[key]
            if (own[key]==true)~=on then own[key]=on;first=true end
            if on and mapped and other[mapped]==true then other[mapped]=false;second=true end
            if version==1 then return first,second end
            return second,first
        end
        local function commitESP(changedV1,changedV2)
            if not changedV1 and not changedV2 then
                if F.Dirty then return F.Save(true) end
                return true
            end
            if changedV1 and F.V1 then F.V1.Refresh();F.V1Due=0 end
            F.MarkDirty(true)
            if changedV2 then
                _G.g_vipserver_VIPShotESPForceRefresh()
            else
                local due=g_vipserver_ESPRunnerToken.Due
                if not due or due-g_vipserver_ESPNow()>0.002 then g_vipserver_ESPSchedule(0.001) end
            end
            if EventSystem and type(EventSystem.postEvent)=="function" then
                local ok,err=pcall(EventSystem.postEvent,EventSystem,F.ESPSettingsEventType,F.ESPSettingsEventID)
                if not ok then F.Error("ESP.SettingsRefresh",err) end
            end
            return true
        end
        F.SetESP=function(version,key,value)
            if version~=1 and version~=2 then return false end
            if (version==1 and not v1ToV2[key]) or (version==2 and not v2Valid[key]) then return false end
            local changedV1,changedV2=applyESP(version,key,value==true or value==1)
            return commitESP(changedV1,changedV2)
        end
        F.GetESPAll=function(version)
            if version~=1 and version~=2 then return false end
            local own=version==1 and _G.g_Botmater_ESPOptions or _G.g_vipserver_ESPOptions
            for _,key in ipairs(version==1 and v1Keys or v2Keys) do if own[key]~=true then return false end end
            return true
        end
        F.SetESPAll=function(version,value)
            if version~=1 and version~=2 then return false end
            local changedV1,changedV2=false,false
            for _,key in ipairs(version==1 and v1Keys or v2Keys) do
                local a,b=applyESP(version,key,value==true or value==1)
                changedV1,changedV2=changedV1 or a,changedV2 or b
            end
            return commitESP(changedV1,changedV2)
        end
        F.InstallNativeBulkSwitch=function(class)
            if type(class)~="table" or type(class.OnSelected)~="function" then return false end
            if class.__LunarBulkSwitchV7 then return true end
            local original=class.OnSelected
            class.OnSelected=function(self,index)
                local data=self.Data
                local repeatBulk=data and data.LunarBulk and self.UIRoot.Selector:GetSelectedIndex()==index
                local result=original(self,index)
                if repeatBulk then return data.SetFunc(data.Key,self:_IndexToValue(index)) end
                return result
            end
            class.__LunarBulkSwitchV7=true
            return true
        end
        F.SetV1=function(key,value) return F.SetESP(1,key,value) end
        F.SetV2=function(key,value) return F.SetESP(2,key,value) end
        for key,mapped in pairs(v1ToV2) do
            if _G.g_Botmater_ESPOptions[key]==true and _G.g_vipserver_ESPOptions[mapped]==true then
                _G.g_vipserver_ESPOptions[mapped]=false
                F.MarkDirty()
            end
        end
        F.Error=function(area,err)
            F.Diagnostics.Errors=F.Diagnostics.Errors+1
            F.Diagnostics.LastError=area..": "..tostring(err)
        end
        _G.__LunarFeaturesCleanup=function()
            F.Token.Stopped=true
            if ESPShared.Events.UnbindAll then ESPShared.Events.UnbindAll() end
            if F.V1 then F.V1.Reset() end
            if F.Wall then F.Wall.Stop() end
            if F.Aim2 then F.Aim2.Stop() end
            if _G.LunarKick then pcall(_G.LunarKick.Stop) end
            if F.FPS and F.FPS.Restore then pcall(F.FPS.Restore) end
        end
    end
    do
        local AimV2,AimGameplayStatics,AimMath,AimUI
        pcall(function() AimV2=import("Vector2D") end)
        pcall(function() AimGameplayStatics=import("GameplayStatics") end)
        pcall(function() AimMath=import("KismetMathLibrary") end)
        pcall(function() AimUI=require("client.common.ui_util") end)
        _G.XthrlenConfig = _G.XthrlenConfig or {}
        _G.XthrlenState = _G.XthrlenState or {}
        _G.XthrlenState.CustomTextData = _G.XthrlenState.CustomTextData or {}
        _G.XthrlenConfig.AimTouchEnable        = _G.LunarFeatures.Settings.AimEnabled
        _G.XthrlenConfig.AimTouchHipfire       = true
        _G.XthrlenConfig.AimTouchScopeAll      = true
        _G.XthrlenConfig.AimTouchHipVisCheck   = _G.LunarFeatures.Settings.AimVisCheck
        _G.XthrlenConfig.AimTouchScopeVisCheck = _G.LunarFeatures.Settings.AimVisCheck
        _G.XthrlenConfig.AimTouchSniperVisCheck= _G.LunarFeatures.Settings.AimVisCheck
        _G.XthrlenConfig.AimTouchHipIgKnock    = _G.LunarFeatures.Settings.AimIgKnock
        _G.XthrlenConfig.AimTouchScopeIgKnock  = _G.LunarFeatures.Settings.AimIgKnock
        _G.XthrlenConfig.AimTouchSniperIgKnock = _G.LunarFeatures.Settings.AimIgKnock
        _G.XthrlenConfig.AimTouchHipIgBot      = _G.LunarFeatures.Settings.AimIgBot
        _G.XthrlenConfig.AimTouchScopeIgBot    = _G.LunarFeatures.Settings.AimIgBot
        _G.XthrlenConfig.AimTouchSniperIgBot   = _G.LunarFeatures.Settings.AimIgBot
        _G.XthrlenConfig.AimTouchSG            = _G.LunarFeatures.Settings.AimShotgun
        _G.XthrlenConfig.AimTouchSGVisCheck    = _G.LunarFeatures.Settings.AimVisCheck
        _G.XthrlenConfig.AimTouchSGIgKnock     = _G.LunarFeatures.Settings.AimIgKnock
        _G.XthrlenConfig.AimTouchSGIgBot       = _G.LunarFeatures.Settings.AimIgBot
        _G.XthrlenConfig.AimTouchSGAutoFire    = false
        _G.XthrlenConfig.AimTouchScopeSniper   = _G.LunarFeatures.Settings.AimSniperScope
        _G.XthrlenConfig.EspFovCircle          = false
        _G.XthrlenState.CustomTextData.AimTouchHipPrio    = 1
        _G.XthrlenState.CustomTextData.AimTouchHipBone    = (_G.LunarFeatures.Settings.AimTarget==3 and 5 or _G.LunarFeatures.Settings.AimTarget)
        _G.XthrlenState.CustomTextData.AimTouchHipCond    = 1
        _G.XthrlenState.CustomTextData.AimTouchHipSpeed   = _G.LunarFeatures.Settings.AimSpeed
        _G.XthrlenState.CustomTextData.AimTouchHipDist    = _G.LunarFeatures.Settings.AimDist
        _G.XthrlenState.CustomTextData.AimTouchHipFOV     = _G.LunarFeatures.Settings.AimFOV
        _G.XthrlenState.CustomTextData.AimTouchScopePrio   = 1
        _G.XthrlenState.CustomTextData.AimTouchScopeBone   = (_G.LunarFeatures.Settings.AimTarget==3 and 5 or _G.LunarFeatures.Settings.AimTarget)
        _G.XthrlenState.CustomTextData.AimTouchScopeCond   = 1
        _G.XthrlenState.CustomTextData.AimTouchScopeSpeed  = _G.LunarFeatures.Settings.AimSpeed
        _G.XthrlenState.CustomTextData.AimTouchScopeDist   = _G.LunarFeatures.Settings.AimDist
        _G.XthrlenState.CustomTextData.AimTouchScopeFOV    = _G.LunarFeatures.Settings.AimFOV
        _G.XthrlenState.CustomTextData.AimTouchScopePred   = _G.LunarFeatures.Settings.AimScopePred
        _G.XthrlenState.CustomTextData.AimTouchSniperDist   = _G.LunarFeatures.Settings.AimDist
        _G.XthrlenState.CustomTextData.AimTouchSniperFOV    = _G.LunarFeatures.Settings.AimFOV
        _G.XthrlenState.CustomTextData.AimTouchSniperSpeed  = _G.LunarFeatures.Settings.AimSpeed
        _G.XthrlenState.CustomTextData.AimTouchSniperBone   = (_G.LunarFeatures.Settings.AimTarget==3 and 5 or _G.LunarFeatures.Settings.AimTarget)
        _G.XthrlenState.CustomTextData.AimTouchSniperPred   = _G.LunarFeatures.Settings.AimScopePred
        _G.XthrlenState.CustomTextData.AimTouchSGCond   = 2
        if _G.LunarFeatures then
            _G.LunarFeatures.AimSource="stack"
            _G.LunarFeatures.Settings.StackAimActive=true
            if type(_G.LunarFeatures.ApplyStackAim)=="function" then pcall(_G.LunarFeatures.ApplyStackAim) end
        end
        if _G.LunarFeatures.Settings.AimShotgun
        and type(_G.LunarFeatures.ApplyManualAim)=="function" then
            pcall(_G.LunarFeatures.ApplyManualAim)
        end
        _G.XthrlenState.offPitch = _G.XthrlenState.offPitch or 0
        _G.XthrlenState.offYaw   = _G.XthrlenState.offYaw   or 0
        local function clampAngles(angles)
            if angles.Pitch > 180 then angles.Pitch = angles.Pitch - 360 end
            if angles.Pitch < -180 then angles.Pitch = angles.Pitch + 360 end
            if angles.Pitch < -75 then
                angles.Pitch = -75
            elseif angles.Pitch > 75 then
                angles.Pitch = 75
            end
            while angles.Yaw < -180 do angles.Yaw = angles.Yaw + 360 end
            while angles.Yaw > 180  do angles.Yaw = angles.Yaw - 360 end
            return angles
        end
        _G.GetEnemyTargetsFromActors = function(radius)
            local result = {}
            local seen = {}
            local function valid(v)
                if v==nil then return false end
                if slua and slua.isValid then local ok,r=pcall(slua.isValid,v); if ok then return r end end
                return true
            end
            local player=nil
            pcall(function() player=GameplayData.GetPlayerCharacter() end)
            if not valid(player) and type(_G.g_vipserver_ESPGetLocalCharacter)=="function" then
                local ok,fallback=pcall(_G.g_vipserver_ESPGetLocalCharacter)
                if ok then player=fallback end
            end
            if not valid(player) then return result end
            radius = tonumber(radius) or 10000
            local function add(actor)
                if not valid(actor) or actor==player or seen[actor] then return end
                local alive=true
                if type(actor.IsAlive)=="function" then
                    local ok,a=pcall(function() return actor:IsAlive() end)
                    if ok and a==false then alive=false end
                end
                if not alive then return end
                local dist=nil
                pcall(function() if type(player.GetDistanceTo)=="function" then dist=player:GetDistanceTo(actor) end end)
                if type(dist)~="number" then
                    pcall(function()
                        local a=actor:K2_GetActorLocation(); local b=player:K2_GetActorLocation()
                        if a and b then local dx,dy,dz=a.X-b.X,a.Y-b.Y,(a.Z or 0)-(b.Z or 0); dist=math.sqrt(dx*dx+dy*dy+dz*dz) end
                    end)
                end
                if type(dist)~="number" then return end
                local same=false
                pcall(function()
                    local my=player:GetTeamID(); local th=actor:GetTeamID()
                    local m,t=tonumber(my),tonumber(th)
                    same = m and t and m>0 and t>0 and m==t
                end)
                if same then return end
                if dist<=radius then seen[actor]=true; result[#result+1]=actor end
            end
            local allCharacters=nil
            pcall(function()
                if type(GameplayData.GetAllPlayerCharacters)=="function" then
                    allCharacters=GameplayData.GetAllPlayerCharacters()
                end
                if type(allCharacters)~="table" and type(GameplayData.GetAllCharacters)=="function" then
                    allCharacters=GameplayData.GetAllCharacters()
                end
                if type(allCharacters)~="table" and Game and type(Game.GetAllPlayerPawns)=="function" then
                    allCharacters=Game:GetAllPlayerPawns()
                end
                if type(allCharacters)~="table" and GameplayData.GameCharacters then
                    allCharacters={}
                    for _,c in pairs(GameplayData.GameCharacters) do allCharacters[#allCharacters+1]=c end
                end
            end)
            if type(allCharacters)=="table" then
                for _,actor in pairs(allCharacters) do add(actor) end
            end
            if #result==0 and type(ESPShared)=="table" and type(ESPShared.GetFramePawns)=="function" then
                local okPawns,pawns=pcall(ESPShared.GetFramePawns)
                if okPawns and type(pawns)=="table" then
                    for _,actor in pairs(pawns) do add(actor) end
                end
            end
            if #result==0 then
                local tracked=_G.g_vipserver_TrackedCharacters
                if type(tracked)=="table" then
                    for _,actor in pairs(tracked) do add(actor) end
                end
            end
            if #result==0 and _G.g_vipserver_ShotESP and type(_G.g_vipserver_ShotESP.Enemies)=="table" then
                for _,entry in ipairs(_G.g_vipserver_ShotESP.Enemies) do
                    add(type(entry)=="table" and entry.Character or entry)
                end
            end
            return result
        end
        _G.AimTouch = function()
            local ok,err=pcall(function()
                local aimSettings=_G.LunarFeatures.Settings
                local diag=_G.LunarAimDiag
                if type(diag)~="table" then diag={}; _G.LunarAimDiag=diag end
                diag.Stage="gate"; diag.Aiming=false; diag.HasTarget=false; diag.Enemies=0
                if not (_G.XthrlenConfig.AimTouchEnable or aimSettings.AimEnabled or aimSettings.AimSniperScope==true or aimSettings.AimShotgun==true
                or aimSettings.StackAimSniper==true or aimSettings.StackAimSG==true) then diag.Stage="off"; return end
                local function valid(v)
                    if v==nil then return false end
                    if slua and slua.isValid then local ok,r=pcall(slua.isValid,v); if ok then return r end end
                    return true
                end
                local player=nil
                pcall(function() player=GameplayData.GetPlayerCharacter() end)
                if not valid(player) and type(_G.g_vipserver_ESPGetLocalCharacter)=="function" then
                    local ok,fallback=pcall(_G.g_vipserver_ESPGetLocalCharacter)
                    if ok then player=fallback end
                end
                diag.Stage="player"
                if not valid(player) then diag.Stage="noPlayer"; return end
                local pc = nil
                pcall(function() pc = player:GetPlayerControllerSafety() end)
                if not valid(pc) then pcall(function() if type(player.GetPlayerController)=="function" then pc=player:GetPlayerController() end end) end
                if not valid(pc) then pcall(function() pc=player.PlayerController end) end
                if not valid(pc) then pcall(function() pc=player.Controller end) end
                if not valid(pc) and type(_G.g_vipserver_ESPGetController)=="function" then
                    local ok,fallback=pcall(_G.g_vipserver_ESPGetController)
                    if ok then pc=fallback end
                end
                diag.Stage="pc"
                if not valid(pc) then diag.Stage="noPC"; return end
                local function boolOf(v) return v==true or v==1 end
                local function isBool(v) return v==true or v==false or v==1 or v==0 end
                local firingKnown, adsKnown = false, false
                local isFiring=false
                pcall(function()
                    local b=player.bIsWeaponFiring
                    if isBool(b) then firingKnown=true; isFiring=boolOf(b) end
                    local b2=player.bIsFiring
                    if isBool(b2) then firingKnown=true; if boolOf(b2) then isFiring=true end end
                    if not isFiring and type(player.IsWeaponFiring)=="function" then
                        local ok,v=pcall(function() return player:IsWeaponFiring() end)
                        if ok and isBool(v) then firingKnown=true; isFiring=boolOf(v) end
                    end
                    if not isFiring and type(player.IsFiring)=="function" then
                        local ok,v=pcall(function() return player:IsFiring() end)
                        if ok and isBool(v) then firingKnown=true; isFiring=boolOf(v) end
                    end
                    if not isFiring then
                        local mgr=player.WeaponManagerComponent
                        if mgr and isBool(mgr.bIsWeaponFiring) then firingKnown=true; isFiring=boolOf(mgr.bIsWeaponFiring) end
                    end
                end)
                local isADS=false
                pcall(function()
                    local a=player.bIsGunADS
                    if isBool(a) then adsKnown=true; isADS=boolOf(a) end
                    local a2=player.bIsAiming
                    if isBool(a2) then adsKnown=true; if boolOf(a2) then isADS=true end end
                    local a3=player.bIsWeaponAiming
                    if isBool(a3) then adsKnown=true; if boolOf(a3) then isADS=true end end
                    if not isADS and type(player.IsGunADS)=="function" then
                        local ok,v=pcall(function() return player:IsGunADS() end)
                        if ok and isBool(v) then adsKnown=true; isADS=boolOf(v) end
                    end
                    if not isADS and type(player.IsAiming)=="function" then
                        local ok,v=pcall(function() return player:IsAiming() end)
                        if ok and isBool(v) then adsKnown=true; isADS=boolOf(v) end
                    end
                    if not isADS and type(player.IsAimingDownSight)=="function" then
                        local ok,v=pcall(function() return player:IsAimingDownSight() end)
                        if ok and isBool(v) then adsKnown=true; isADS=boolOf(v) end
                    end
                end)
                local weapon = nil
                pcall(function()
                    local mgr=player.WeaponManagerComponent
                    if mgr then
                        weapon = mgr.CurrentWeaponReplicated or mgr.CurrentWeapon or mgr.Weapon
                        if not valid(weapon) and type(mgr.GetCurrentWeapon)=="function" then weapon=mgr:GetCurrentWeapon() end
                    end
                    if not valid(weapon) and type(player.GetCurrentShootWeapon)=="function" then weapon=player:GetCurrentShootWeapon() end
                    if not valid(weapon) and type(player.GetCurrentWeapon)=="function" then weapon=player:GetCurrentWeapon() end
                end)
                pcall(function()
                    if not valid(weapon) then return end
                    if not isFiring then
                        local wf=weapon.bIsFiring
                        if isBool(wf) then firingKnown=true; isFiring=boolOf(wf) end
                        local wf2=weapon.bIsWeaponFiring
                        if isBool(wf2) then firingKnown=true; if boolOf(wf2) then isFiring=true end end
                        if not isFiring and type(weapon.IsFiring)=="function" then
                            local ok,v=pcall(function() return weapon:IsFiring() end)
                            if ok and isBool(v) then firingKnown=true; isFiring=boolOf(v) end
                        end
                        local swc=weapon.ShootWeaponComponent
                        if swc and isBool(swc.bIsFiring) then firingKnown=true; if boolOf(swc.bIsFiring) then isFiring=true end end
                    end
                    if not isADS then
                        local wa=weapon.bIsAiming
                        if isBool(wa) then adsKnown=true; isADS=boolOf(wa) end
                        local wa2=weapon.bIsGunADS
                        if isBool(wa2) then adsKnown=true; if boolOf(wa2) then isADS=true end end
                        if not isADS and type(weapon.IsAiming)=="function" then
                            local ok,v=pcall(function() return weapon:IsAiming() end)
                            if ok and isBool(v) then adsKnown=true; isADS=boolOf(v) end
                        end
                    end
                end)
                local isShotgun = false
                local isSniper = false
                local currentAmmo = 1
                if valid(weapon) then
                    local wID, wName = 0, ""
                    pcall(function() if type(weapon.GetWeaponID) == "function" then wID=tonumber(weapon:GetWeaponID()) or 0 end end)
                    pcall(function() if type(weapon.GetWeaponName) == "function" then wName=tostring(weapon:GetWeaponName() or "") end end)
                    if type(wName)~="string" then wName=tostring(wName or "") end
                    if type(wID)~="number" then wID=0 end
                    local wLower=wName:lower()
                    if (wID >= 1030000 and wID < 1040000)
                    or wName:find("S686") or wName:find("S1897") or wName:find("S12") or wName:find("DBS") or wName:find("M1014")
                    or wName:find("NS2000") or wName:find("DP12") or wName:find("M1887") or wName:find("AA12") or wName:find("Saiga")
                    or wLower:find("shotgun") or wLower:find("shot_gun") or wLower:find("sawed") then
                        isShotgun = true
                    end
                    if wName:find("Kar98") or wName:find("M24") or wName:find("AWM") or wName:find("Mosin") or wName:find("Win94") or wName:find("AMR") or wName:find("SKS") or wName:find("SLR") or wName:find("Mini") or wName:find("Mk14") or wName:find("QBU") or wName:find("Mk12") or wName:find("VSS") then
                        isSniper = true
                    end
                    pcall(function()
                        if type(weapon.GetCurrentAmmo) == "function" then
                            currentAmmo = weapon:GetCurrentAmmo()
                        elseif weapon.ShootWeaponComponent and type(weapon.ShootWeaponComponent.GetCurrentAmmo) == "function" then
                            currentAmmo = weapon.ShootWeaponComponent:GetCurrentAmmo()
                        elseif weapon.CurrentAmmo ~= nil then
                            currentAmmo = weapon.CurrentAmmo
                        end
                    end)
                    if type(currentAmmo)~="number" then currentAmmo=1 end
                end
                if _G.XthrlenState.IsAutoFiring then
                    pcall(function()
                        player.bIsWeaponFiring = false
                        if type(player.SetIsWeaponFiring) == "function" then player:SetIsWeaponFiring(false) end
                        if valid(pc) and type(pc.SetIsWeaponFiring) == "function" then pc:SetIsWeaponFiring(false) end
                        local wepMgr = player.WeaponManagerComponent
                        if valid(wepMgr) then wepMgr.bIsWeaponFiring = false end
                    end)
                    _G.XthrlenState.IsAutoFiring = false
                end
                diag.Stage="idleGate"
                _G.XthrlenState.aimVelP=nil;_G.XthrlenState.aimVelY=nil
                diag.Player=valid(player); diag.PC=valid(pc); diag.WeaponValid=valid(weapon)
                diag.Shotgun=isShotgun; diag.Sniper=isSniper; diag.ADS=isADS==true; diag.Firing=isFiring==true
                diag.FiringKnown=firingKnown; diag.ADSKnown=adsKnown
                diag.Kick=aimSettings.KickControl==true; diag.KickAmount=tonumber(aimSettings.KickAmount)
                pcall(function()
                    if valid(weapon) and type(weapon.GetWeaponName)=="function" then diag.Weapon=weapon:GetWeaponName() end
                end)
                if isShotgun and currentAmmo <= 0 then return end
                local cond = 2
                local prioMode = 1
                local boneIdx = 1
                local speedVal = 50
                local fovVal = 30
                local maxDistMeters = 50
                local useVisCheck = false
                local igKnock = false
                local igBot = false
                local predVal = 0
                if isShotgun and _G.XthrlenConfig.AimTouchSG then
                    cond = _G.XthrlenState.CustomTextData.AimTouchSGCond or 1
                    if _G.XthrlenConfig.AimTouchSGAutoFire then cond = 2 end
                    if cond == 1 and not isFiring and firingKnown then return end
                    prioMode = _G.XthrlenState.CustomTextData.AimTouchSGPrio or 1
                    boneIdx = _G.XthrlenState.CustomTextData.AimTouchSGBone or 2
                    speedVal = _G.XthrlenState.CustomTextData.AimTouchSGSpeed or 80
                    fovVal = _G.XthrlenState.CustomTextData.AimTouchSGFOV or 40
                    maxDistMeters = _G.XthrlenState.CustomTextData.AimTouchSGDist or 30
                    useVisCheck = _G.XthrlenConfig.AimTouchSGVisCheck
                    igKnock = _G.XthrlenConfig.AimTouchSGIgKnock
                    igBot = _G.XthrlenConfig.AimTouchSGIgBot
                elseif isADS then
                    if isSniper and _G.XthrlenConfig.AimTouchScopeSniper then
                        cond = _G.XthrlenState.CustomTextData.AimTouchSniperCond or 2
                        if cond == 1 and not isFiring and firingKnown then return end
                        prioMode = _G.XthrlenState.CustomTextData.AimTouchSniperPrio or 1
                        boneIdx = _G.XthrlenState.CustomTextData.AimTouchSniperBone or 1
                        speedVal = _G.XthrlenState.CustomTextData.AimTouchSniperSpeed or 30
                        fovVal = _G.XthrlenState.CustomTextData.AimTouchSniperFOV or 20
                        maxDistMeters = _G.XthrlenState.CustomTextData.AimTouchSniperDist or 400
                        useVisCheck = _G.XthrlenConfig.AimTouchSniperVisCheck
                        igKnock = _G.XthrlenConfig.AimTouchSniperIgKnock
                        igBot = _G.XthrlenConfig.AimTouchSniperIgBot
                        predVal = _G.XthrlenState.CustomTextData.AimTouchSniperPred or 0
                    elseif _G.XthrlenConfig.AimTouchScopeAll then
                        cond = _G.XthrlenState.CustomTextData.AimTouchScopeCond or 1
                        if cond == 1 and not isFiring and firingKnown then return end
                        prioMode = _G.XthrlenState.CustomTextData.AimTouchScopePrio or 1
                        boneIdx = _G.XthrlenState.CustomTextData.AimTouchScopeBone or 1
                        speedVal = _G.XthrlenState.CustomTextData.AimTouchScopeSpeed or 100
                        fovVal = _G.XthrlenState.CustomTextData.AimTouchScopeFOV or 30
                        maxDistMeters = _G.XthrlenState.CustomTextData.AimTouchScopeDist or 100
                        useVisCheck = _G.XthrlenConfig.AimTouchScopeVisCheck
                        igKnock = _G.XthrlenConfig.AimTouchScopeIgKnock
                        igBot = _G.XthrlenConfig.AimTouchScopeIgBot
                        predVal = _G.XthrlenState.CustomTextData.AimTouchScopePred or 0
                    else
                        return
                    end
                else
                    if _G.XthrlenConfig.AimTouchHipfire==false then return end
                    cond = _G.XthrlenState.CustomTextData.AimTouchHipCond or 1
                    if cond == 1 and not isFiring and firingKnown then return end
                    prioMode = _G.XthrlenState.CustomTextData.AimTouchHipPrio or 1
                    boneIdx = _G.XthrlenState.CustomTextData.AimTouchHipBone or 1
                    speedVal = _G.XthrlenState.CustomTextData.AimTouchHipSpeed or 100
                    fovVal = _G.XthrlenState.CustomTextData.AimTouchHipFOV or 30
                    maxDistMeters = _G.XthrlenState.CustomTextData.AimTouchHipDist or 100
                    useVisCheck = _G.XthrlenConfig.AimTouchHipVisCheck
                    igKnock = _G.XthrlenConfig.AimTouchHipIgKnock
                    igBot = _G.XthrlenConfig.AimTouchHipIgBot
                end
                local smoothIdle = (cond == 2)
                if not smoothIdle then
                    _G.LunarAimStickyTarget=nil;_G.LunarAimFilter=nil;_G.LunarAimTargetCache=nil
                end
                local currentMaxDist = maxDistMeters * 100
                local aimClock=_G.LunarFeatures.Now()
                local enemies
                diag.Stage="scan"
                local scanCache=_G.LunarAimTargetCache
                if smoothIdle and scanCache and scanCache.range==currentMaxDist
                and aimClock>=scanCache.time and (aimClock-scanCache.time)<0.06 then
                    enemies=scanCache.enemies
                else
                    enemies=_G.GetEnemyTargetsFromActors(currentMaxDist)
                    if smoothIdle and enemies and #enemies>0 then _G.LunarAimTargetCache={time=aimClock,enemies=enemies,range=currentMaxDist} end
                end
                diag.Enemies=type(enemies)=="table" and #enemies or 0
                if not enemies or #enemies == 0 then diag.Stage="noEnemies"; return end
                local FVector2D = AimV2
                if not FVector2D then pcall(function() FVector2D=import("Vector2D") end) end
                local UGameplayStatics = AimGameplayStatics
                if not UGameplayStatics then pcall(function() UGameplayStatics=import("GameplayStatics") end) end
                local KismetMathLibrary = AimMath
                if not KismetMathLibrary then pcall(function() KismetMathLibrary=import("KismetMathLibrary") end) end
                if not FVector2D then FVector2D=function(x,y) return {X=tonumber(x) or 0,Y=tonumber(y) or 0} end end
                if not KismetMathLibrary then return end
                local camManager=nil
                pcall(function() if UGameplayStatics and UGameplayStatics.GetPlayerCameraManager then camManager=UGameplayStatics.GetPlayerCameraManager(pc,0) end end)
                if not valid(camManager) then pcall(function() camManager=pc.PlayerCameraManager end) end
                if not valid(camManager) then pcall(function() if type(pc.GetPlayerCameraManager)=="function" then camManager=pc:GetPlayerCameraManager() end end) end
                if not valid(camManager) then return end
                local camLoc=nil
                pcall(function() camLoc=camManager:GetCameraLocation() end)
                if not camLoc then pcall(function() camLoc=camManager.CameraLocation end) end
                if not camLoc then pcall(function() camLoc=pc:GetCameraLocation() end) end
                if not camLoc then
                    pcall(function()
                        local p=player:K2_GetActorLocation()
                        if p then camLoc={X=p.X,Y=p.Y,Z=(p.Z or 0)+60} end
                    end)
                end
                if not camLoc then diag.Stage="noCamLoc"; return end
                local viewportSize=nil
                local viewportKnown=false
                pcall(function()
                    local ui_util=AimUI
                    if not ui_util then local ok,u=pcall(require,"client.common.ui_util"); if ok then ui_util=u end end
                    if ui_util and type(ui_util.GetViewportSize)=="function" then viewportSize=ui_util.GetViewportSize() end
                end)
                local vpX,vpY=nil,nil
                if type(viewportSize)=="table" then vpX,vpY=tonumber(viewportSize.X),tonumber(viewportSize.Y)
                elseif viewportSize then pcall(function() vpX,vpY=tonumber(viewportSize.X),tonumber(viewportSize.Y) end) end
                if not (vpX and vpY and vpX>200 and vpY>200) and type(_G.g_vipserver_ESPViewport)=="function" then
                    local ok,w,h=pcall(_G.g_vipserver_ESPViewport,pc)
                    if ok then vpX,vpY=tonumber(w),tonumber(h) end
                end
                if vpX and vpY and vpX>200 and vpY>200 then viewportKnown=true else vpX,vpY=2400,1080 end
                local aimRot=nil
                pcall(function() if type(camManager.GetCameraRotation)=="function" then aimRot=camManager:GetCameraRotation() end end)
                if not aimRot then pcall(function() if type(pc.GetControlRotation)=="function" then aimRot=pc:GetControlRotation() end end) end
                if not aimRot then pcall(function() aimRot=pc.ControlRotation end) end
                local camForward=nil
                if aimRot and aimRot.Pitch and aimRot.Yaw then
                    local pr=math.rad(aimRot.Pitch); local yr=math.rad(aimRot.Yaw)
                    camForward={X=math.cos(pr)*math.cos(yr),Y=math.cos(pr)*math.sin(yr),Z=math.sin(pr)}
                end
                local centerX = vpX * 0.5
                local centerY = vpY * 0.5
                if not viewportKnown and camForward then
                    pcall(function()
                        local probe={X=camLoc.X+camForward.X*1000,Y=camLoc.Y+camForward.Y*1000,Z=(camLoc.Z or 0)+camForward.Z*1000}
                        local s=FVector2D(); local okc,out=pc:ProjectWorldLocationToScreen(probe,s,false)
                        if out then s=out end
                        if not okc then pcall(function() s=FVector2D(); okc=pc:ProjectWorldLocationToScreen(probe,s) end) end
                        if okc and s and s.X and s.Y and s.X>0 and s.Y>0 then centerX=s.X; centerY=s.Y end
                    end)
                end
                local FOV_RADIUS = (fovVal / 100.0) * (vpX / 2.0)
                local angleLimit = 180.0
                if fovVal < 200 then
                    angleLimit = math.deg(math.atan(fovVal / 100.0))
                end
                local bestTarget = nil
                local bestScore = 99999999
                local function safeBonePos(tgt,bone,bi)
                    if not valid(tgt) then return nil end
                    local p=nil
                    if type(tgt.GetBonePos)=="function" then
                        pcall(function() p=tgt:GetBonePos(bone,{X=0,Y=0,Z=0}) end)
                        if not p then pcall(function() p=tgt:GetBonePos(bone) end) end
                    end
                    if not p or (p.X==0 and p.Y==0 and p.Z==0) then
                        if type(tgt.GetSocketLocation)=="function" then pcall(function() p=tgt:GetSocketLocation(bone) end) end
                    end
                    if not p or (p.X==0 and p.Y==0 and p.Z==0) then
                        if type(tgt.K2_GetActorLocation)=="function" then
                            pcall(function() p=tgt:K2_GetActorLocation() end)
                            if p then
                                if bi==1 then p.Z=p.Z+70 elseif bi==2 then p.Z=p.Z+40 elseif bi==3 then p.Z=p.Z+20 elseif bi==5 then p.Z=p.Z-60 end
                            end
                        end
                    end
                    return p
                end
                local function distanceTo(a,b)
                    local d=nil
                    pcall(function() if type(a.GetDistanceTo)=="function" then d=a:GetDistanceTo(b) end end)
                    if type(d)~="number" then
                        pcall(function()
                            local la=a:K2_GetActorLocation(); local lb=b:K2_GetActorLocation()
                            if la and lb then local dx,dy,dz=la.X-lb.X,la.Y-lb.Y,(la.Z or 0)-(lb.Z or 0); d=math.sqrt(dx*dx+dy*dy+dz*dz) end
                        end)
                    end
                    return type(d)=="number" and d or 999999
                end
                boneIdx=tonumber(boneIdx) or 1
                if boneIdx<1 or boneIdx>5 then boneIdx=1 end
                local BONE_NAMES={[1]="head",[2]="spine_03",[3]="spine_01",[4]="pelvis",[5]="calf_l"}
                local selBoneName=BONE_NAMES[boneIdx] or "head"
                local stickyTarget=smoothIdle and _G.LunarAimStickyTarget
                local stickyOnly=false
                if stickyTarget and valid(stickyTarget) then
                    local stickyAlive=true
                    if type(stickyTarget.IsAlive)=="function" then
                        local okAlive,alive=pcall(function() return stickyTarget:IsAlive() end)
                        stickyAlive=okAlive and alive==true
                    end
                    if stickyAlive then
                        local dist=distanceTo(player,stickyTarget)
                        if type(dist)=="number" and dist>currentMaxDist then stickyAlive=false end
                    end
                    if stickyAlive then
                        enemies={stickyTarget}
                        stickyOnly=true
                    else
                        _G.LunarAimStickyTarget=nil
                    end
                end
                for i, target in ipairs(enemies) do
                    repeat
                        if not valid(target) then break end
                        pcall(function()
                            if valid(target.Mesh) then
                                target.Mesh.MeshComponentUpdateFlag = 0
                            end
                        end)
                        if igKnock and target.HealthStatus == 1 then break end
                        if igBot then
                            local tIsBot = false
                            if target.bIsAI == true or target.IsAI == true then tIsBot = true end
                            local pState = target.PlayerState
                            if valid(pState) and (pState.bIsABot or pState.bIsBot) then tIsBot = true end
                            if tIsBot then break end
                        end
                        if useVisCheck then
                            local curTime = _G.LunarFeatures.Now()
                            local tId = type(target.GetUniqueID) == "function" and target:GetUniqueID() or tostring(target)
                            _G.AimTouchVisCache = _G.AimTouchVisCache or {}
                            if not _G.AimTouchVisCache[tId] or curTime < _G.AimTouchVisCache[tId].time or (curTime - _G.AimTouchVisCache[tId].time) > 0.2 then
                                local isHidden = true
                                pcall(function() if pc:LineOfSightTo(target) then isHidden = false end end)
                                _G.AimTouchVisCache[tId] = { hidden = isHidden, time = curTime }
                            end
                            if _G.AimTouchVisCache[tId].hidden then break end
                        end
                        local tPos = safeBonePos(target,selBoneName,boneIdx)
                        if not tPos or (tPos.X == 0 and tPos.Y == 0 and tPos.Z == 0) then break end
                        local screen=nil
                        local success=nil
                        local outScreen=nil
                        local okProj=pcall(function() screen=FVector2D(); success,outScreen=pc:ProjectWorldLocationToScreen(tPos,screen,false) end)
                        if not okProj then
                            pcall(function() screen=FVector2D(); success=pc:ProjectWorldLocationToScreen(tPos,screen) end)
                        end
                        if not success and UGameplayStatics and type(UGameplayStatics.ProjectWorldToScreen)=="function" then
                            pcall(function() screen=FVector2D(); success=UGameplayStatics.ProjectWorldToScreen(pc,tPos,screen,false) end)
                        end
                        if outScreen then screen=outScreen end
                        if type(success)=="table" and success.X then screen=success; success=true end
                        local distScreen=nil
                        if success and type(screen)=="table" and screen.X and screen.Y and screen.X>0 and screen.Y>0 then
                            local dx = screen.X - centerX
                            local dy = screen.Y - centerY
                            distScreen = math.sqrt(dx*dx + dy*dy)
                        end
                        local angleDeg=nil
                        if camForward then
                            local vx,vy,vz=tPos.X-camLoc.X,tPos.Y-camLoc.Y,(tPos.Z or 0)-(camLoc.Z or 0)
                            local vlen=math.sqrt(vx*vx+vy*vy+vz*vz)
                            if vlen>0.001 then
                                local dot=(vx*camForward.X+vy*camForward.Y+vz*camForward.Z)/vlen
                                if dot>1 then dot=1 elseif dot<-1 then dot=-1 end
                                angleDeg=math.deg(math.acos(dot))
                            end
                        end
                        local inFov=false
                        if distScreen then
                            inFov = distScreen <= FOV_RADIUS
                            if not inFov and not viewportKnown and angleDeg and angleDeg <= angleLimit then inFov=true end
                        elseif angleDeg then
                            inFov = angleDeg <= angleLimit
                        end
                        if not inFov then break end
                        local currentScore = distScreen or (angleDeg and angleDeg*20.0) or 999999
                        if prioMode == 2 then currentScore = distanceTo(player,target)
                        elseif prioMode == 3 then currentScore = target.Health or 100
                        elseif prioMode == 4 then
                            local hp = target.Health or 100
                            local maxhp = target.HealthMax or 100
                            if maxhp <= 0 then maxhp = 100 end
                            currentScore = hp / maxhp
                        end
                        if currentScore < bestScore then
                            bestScore = currentScore
                            bestTarget = target
                        end
                    until true
                end
                if smoothIdle then
                    if bestTarget then
                        _G.LunarAimStickyTarget=bestTarget
                    elseif stickyOnly then
                        _G.LunarAimStickyTarget=nil
                        return
                    end
                end
                local cache=_G.AimTouchVisCache
                local clock=_G.LunarFeatures.Now()
                if cache and (not _G.LunarFeatures.AimPruneDue or clock>=_G.LunarFeatures.AimPruneDue) then
                    for key,entry in pairs(cache) do if clock<entry.time or clock-entry.time>1 then cache[key]=nil end end
                    _G.LunarFeatures.AimPruneDue=clock+0.5
                end
                if not valid(bestTarget) then diag.Stage="noTarget"; return end
                diag.Stage="target"; diag.HasTarget=true
                local finalBonePos = safeBonePos(bestTarget,selBoneName,boneIdx)
                if not finalBonePos or (finalBonePos.X == 0 and finalBonePos.Y == 0 and finalBonePos.Z == 0) then diag.Stage="noBone"; return end
                local tVelocity = nil
                pcall(function()
                    if type(bestTarget.GetVelocity) == "function" then
                        tVelocity = bestTarget:GetVelocity()
                    end
                end)
                if predVal > 0 then
                    pcall(function()
                        if tVelocity and (tVelocity.X ~= 0 or tVelocity.Y ~= 0) then
                            local distToEnemy = distanceTo(player,bestTarget) / 100.0
                            local ToF = (distToEnemy / 800.0) * (predVal / 50.0)
                            finalBonePos.X = finalBonePos.X + (tVelocity.X * ToF)
                            finalBonePos.Y = finalBonePos.Y + (tVelocity.Y * ToF)
                        end
                    end)
                end
                if smoothIdle then
                    local fNow=_G.LunarFeatures.Now()
                    local filter=_G.LunarAimFilter
                    if filter and filter.target==bestTarget and fNow>=filter.time and (fNow-filter.time)<0.20 then
                        local elapsed=math.max(0.001,math.min(0.05,fNow-filter.time))
                        local k=1.0-math.exp(-elapsed/0.045)
                        filter.x=filter.x+(finalBonePos.X-filter.x)*k
                        filter.y=filter.y+(finalBonePos.Y-filter.y)*k
                        filter.z=filter.z+(finalBonePos.Z-filter.z)*k
                        filter.time=fNow
                        finalBonePos.X=filter.x;finalBonePos.Y=filter.y;finalBonePos.Z=filter.z
                    else
                        _G.LunarAimFilter={target=bestTarget,x=finalBonePos.X,y=finalBonePos.Y,z=finalBonePos.Z,time=fNow}
                    end
                end
                local rot = nil
                pcall(function() rot=KismetMathLibrary.FindLookAtRotation(camLoc,finalBonePos) end)
                if not rot then
                    local function atan2(y,x)
                        if math.atan2 then return math.atan2(y,x) end
                        if x>0 then return math.atan(y/x) end
                        if x<0 then return math.atan(y/x)+(y>=0 and math.pi or -math.pi) end
                        if y>0 then return math.pi*0.5 elseif y<0 then return -math.pi*0.5 end
                        return 0
                    end
                    pcall(function()
                        local dx,dy,dz=finalBonePos.X-camLoc.X,finalBonePos.Y-camLoc.Y,(finalBonePos.Z or 0)-(camLoc.Z or 0)
                        local hyp=math.sqrt(dx*dx+dy*dy)
                        if hyp>0.0001 or dz~=0 then rot={Pitch=math.deg(atan2(dz,hyp)),Yaw=math.deg(atan2(dy,dx)),Roll=0} end
                    end)
                end
                if not rot then diag.Stage="noRot"; return end
                local currentRot=nil
                pcall(function() currentRot=pc:GetControlRotation() end)
                if not currentRot then pcall(function() currentRot=pc.ControlRotation end) end
                if not currentRot then diag.Stage="noControlRot"; return end
                if not isADS then
                    _G.XthrlenState.offPitch = 0
                    _G.XthrlenState.offYaw   = 0
                end
                local dPitch = rot.Pitch - currentRot.Pitch
                local dYaw   = rot.Yaw   - currentRot.Yaw
                if isADS then
                    local camRot = nil
                    pcall(function()
                        if type(camManager.GetCameraRotation) == "function" then
                            camRot = camManager:GetCameraRotation()
                        end
                    end)
                    if camRot then
                        dYaw   = dYaw   - (camRot.Yaw   - currentRot.Yaw)
                        dPitch = dPitch - (camRot.Pitch - currentRot.Pitch)
                    end
                end
                if dPitch~=dPitch or dYaw~=dYaw or math.abs(dPitch)==math.huge or math.abs(dYaw)==math.huge then return end
                dPitch=(dPitch+180)%360-180
                dYaw=(dYaw+180)%360-180
                _G.XthrlenState.offPitch=0;_G.XthrlenState.offYaw=0
                local smoothFactor=0.0
                if speedVal>=100 then smoothFactor=1.0
                else
                    smoothFactor=(speedVal/100.0)*0.3
                    if smoothFactor<0.01 then smoothFactor=0.01 end
                end
                local out={Pitch=currentRot.Pitch+dPitch*smoothFactor,Yaw=currentRot.Yaw+dYaw*smoothFactor,Roll=0}
                local recoilVal=tonumber(_G.XthrlenState.CustomTextData.AimTouchScopeRecoil) or 0
                if recoilVal>0 and isFiring then
                    local pull=(recoilVal/50.0)*1.5
                    out.Pitch=out.Pitch-pull
                end
                out = clampAngles(out)
                local applied=false
                pcall(function() pc:SetControlRotation(out,"AimTouch"); applied=true end)
                if not applied then pcall(function() pc:SetControlRotation(out); applied=true end) end
                if not applied then pcall(function() pc.ControlRotation=out; applied=true end) end
                diag.Stage=applied and "ok" or "noApply"; diag.Aiming=true
            end)
            if not ok then _G.LunarFeatures.Error("Aim",err) end
        end
        _G.LunarFeatures.Aim={Tick=_G.AimTouch}
        local Kick={Records={},LastWeapon=nil,Applied=false,Target=0.01}
        local KICK_FIELDS={"RecoilKickADS"}
        _G.LunarKick=Kick
        local function kickRestore()
            for comp,record in pairs(Kick.Records) do
                if slua.isValid(comp) then
                    for key,value in pairs(record) do pcall(function() comp[key]=value end) end
                end
                Kick.Records[comp]=nil
            end
            Kick.Applied=false
        end
        Kick.Stop=function()
            pcall(kickRestore)
            Kick.LastWeapon=nil
            Kick.Target=0.01
        end
        local function kickComp(pawn)
            if not slua.isValid(pawn) then return nil end
            local weapon=nil
            local mgr=pawn.WeaponManagerComponent
            if mgr then weapon=mgr.CurrentWeaponReplicated end
            if not slua.isValid(weapon) and type(pawn.GetCurrentShootWeapon)=="function" then
                local ok,v=pcall(function() return pawn:GetCurrentShootWeapon() end)
                if ok and slua.isValid(v) then weapon=v end
            end
            if not slua.isValid(weapon) then return nil end
            local comp=weapon.ShootWeaponEntityComp
            if not slua.isValid(comp) then return nil end
            return weapon,comp
        end
        Kick.Tick=function(pawn)
            local settings=_G.LunarFeatures.Settings
            if settings.KickControl~=true then
                if Kick.LastWeapon or next(Kick.Records) then Kick.Stop() end
                return false
            end
            local weapon,comp=kickComp(pawn)
            if not comp then
                if Kick.LastWeapon or next(Kick.Records) then Kick.Stop() end
                return false
            end
            if Kick.LastWeapon and Kick.LastWeapon~=weapon then kickRestore() end
            Kick.LastWeapon=weapon
            local amount=math.max(0,math.min(100,tonumber(settings.KickAmount) or 100))
            if amount<=0 then
                if Kick.LastWeapon or next(Kick.Records) then Kick.Stop() end
                return false
            end
            local target=0.01+(1.0-amount/100.0)*0.99
            local record=Kick.Records[comp]
            if not record then
                record={}
                Kick.Records[comp]=record
                for _,key in ipairs(KICK_FIELDS) do
                    local current=comp[key]
                    if type(current)=="number" then record[key]=current end
                end
            end
            for _,key in ipairs(KICK_FIELDS) do
                local current=comp[key]
                if type(current)=="number" and math.abs(current-target)>0.0005 then
                    pcall(function() comp[key]=target end)
                end
            end
            Kick.Target=target
            Kick.Applied=true
            _G.LunarKickDiag={Weapon=weapon,Target=target,Amount=amount,Fields=#KICK_FIELDS}
            return true
        end
    end
    do
        local F=_G.LunarFeatures
        local valid=g_vipserver_ESPValid
        local classes={}
        for _,name in ipairs({"SkeletalMeshComponent","StaticMeshComponent"}) do
            local ok,value=pcall(import,name)
            if ok and value then classes[#classes+1]={Class=value,Name=name} end
        end
        local W={Meshes={},Pawns={},LastTick=-999,LastCleanup=-999,CleanupInterval=1/60,ConsoleWorld=nil,Applied=0,
            SafeMode=true,MaxMeshes=180,Budget=0,Errors=0,Quarantine=false}
        F.Wall=W
        local properties={
            {"SetDrawDyeing","bDrawDyeing"},{"SetDrawHighlight","bDrawHighlight"},
            {"SetDrawIdeaOutline","bDrawIdeaOutline"},{"SetRenderCustomDepth","bRenderCustomDepth"}
        }
        local function calls(vis,occ)
            return {
                {"SetDrawDyeing",true},{"SetDrawDyeingMode",1},{"SetVisibleDyeingColor",vis},{"SetOccludedDyeingColor",occ},
                {"SetDyeingColorFadeDistance",99999.0},{"SetDyeingColorMinMaxDistance",0.0,99999.0},
                {"SetDrawHighlight",true},{"OverrideHighlightColor",vis},{"SetHighlightCanBeOccluded",false},
                {"SetDrawIdeaOutline",true},{"SetIdeaOutlineNew",true},{"SetIdeaOutlineOcclusionHighlight",true},
                {"OverrideIdeaOutlineColor",vis},{"SetIdeaOutlineOcclusionColor",occ},{"OverrideIdeaOutlineThickness",20.0},
                {"SetIdeaOverrideOutlineAndOcclusion",true},{"SetRenderCustomDepth",true},{"SetCustomDepthStencilValue",255}
            }
        end
        local palette={{100,0,35},{100,100,100},{0,100,100},{0,100,0},
            {100,100,0},{100,1,0},{100,0,0}}
        W.Palette=palette
        local colorCalls
        W.UpdateColors=function()
            local a=palette[F.Settings.WallVisible] or palette[1]
            local b=palette[F.Settings.WallOccluded] or palette[2]
            local vis=g_vipserver_ESPColor(a[1],a[2],a[3],100)
            local occ=g_vipserver_ESPColor(b[1],b[2],b[3],100)
            colorCalls=calls(vis,occ)
            W.LastTick=-999
        end
        W.UpdateColors()
        W.SafeMode = F.Settings.WallSafeMode ~= false
        W.LastErrorTick=-1
        W.PausedTill=0
        local function noteError(call,err)
            if W.LastErrorTick==W.LastTick then return end
            W.LastErrorTick=W.LastTick
            W.Errors=(W.Errors or 0)+1
            F.Error("Wall."..tostring(call),err)
            W.PausedTill=W.LastTick+1.0
            if W.Errors>=40 and not W.SafeMode then
                W.SafeMode=true;W.LastTick=-999
            end
            if W.Errors>=140 and not W.Quarantine then
                W.Quarantine=true
                _G.LunarWallNotice="Wall Hack native error. Safe mode ON, tick paused 2s. Toggle Wall Hack again."
                if F.MarkDirty then F.MarkDirty(true) end
                pcall(W.Stop)
            end
        end
        local function invoke(mesh,call)
            local method=mesh[call[1]]
            if not method then return end
            if call[3]~=nil then method(mesh,call[2],call[3]) else method(mesh,call[2]) end
        end
        local function restore(mesh,state)
            if not valid(mesh) then return end
            for _,pair in ipairs(properties) do
                pcall(function() if mesh[pair[1]] then mesh[pair[1]](mesh,state[pair[2]]==true) end end)
            end
        end
        W.Stop=function()
            for mesh,state in pairs(W.Meshes) do pcall(restore,mesh,state) end
            W.Meshes={};W.Pawns={}
            W.LastTick=-999;W.LastCleanup=-999
        end
        local function relevant(pawn,myLocation,maxRange,pc)
            local entry=ESPShared.GetFrameRecord(pawn)
            return entry.Alive and ESPShared.InRange(entry,myLocation,maxRange)
            and pc and ESPShared.ProbeActor(pc,pawn).OnScreen
        end
        W.Cleanup=function(myLocation,maxRange,pc)
            for pawn,meshes in pairs(W.Pawns) do
                if not relevant(pawn,myLocation,maxRange,pc) then
                    for mesh in pairs(meshes) do
                        local state=W.Meshes[mesh]
                        if state then restore(mesh,state);W.Meshes[mesh]=nil end
                    end
                    W.Pawns[pawn]=nil
                end
            end
        end
        local function apply(mesh,pawn,seen,strict)
            if not valid(mesh) or seen[mesh] then return end
            local isNew=W.Meshes[mesh]==nil
            if isNew and (W.Budget or 0)<=0 then return end
            if strict then
                local okOwner,owner=pcall(function() return mesh.GetOwner and mesh:GetOwner() end)
                if okOwner and owner~=nil and valid(owner) and owner~=pawn then return end
            end
            seen[mesh]=true
            local original=W.Meshes[mesh]
            if not original then
                W.Budget=(W.Budget or 0)-1
                original={}
                for _,pair in ipairs(properties) do pcall(function() original[pair[2]]=mesh[pair[2]]==true end) end
                W.Meshes[mesh]=original
            end
            if original.Pawn and original.Pawn~=pawn then
                local old=W.Pawns[original.Pawn]
                if old then old[mesh]=nil;if next(old)==nil then W.Pawns[original.Pawn]=nil end end
            end
            original.Pawn=pawn
            local owned=W.Pawns[pawn]
            if not owned then owned={};W.Pawns[pawn]=owned end
            owned[mesh]=true
            for _,call in ipairs(colorCalls) do
                local ok,err=pcall(invoke,mesh,call)
                if not ok then noteError(call[1],err) end
            end
            W.Applied=W.Applied+1
        end
        W.Tick=function(now,me,pc)
            if not F.Settings.WallEnabled then return end
            now=now or F.Now()
            me=me or g_vipserver_ESPGetLocalCharacter()
            pc=pc or g_vipserver_ESPGetController()
            if not valid(me) or not valid(pc) then W.Stop() return end
            if W.PausedTill and now<W.PausedTill then return end
            local okAlive,alive=pcall(function() return me.IsAlive and me:IsAlive() end)
            if okAlive and alive==false then return end
            local maxRange=tonumber(_G.g_vipserver_VIPShotESP.MaxRangeMeters) or 450.0
            if maxRange~=maxRange or maxRange<=0 or maxRange==math.huge then maxRange=450.0 end
            local myLocation=ESPShared.GetFrameRecord(me).Location
            if now<W.LastCleanup or now-W.LastCleanup>=W.CleanupInterval-0.000001 then
                W.Cleanup(myLocation,maxRange,pc);W.LastCleanup=now
            end
            if now>=W.LastTick and now-W.LastTick<0.30-0.000001 then return end
            W.LastTick=now
            local world=g_vipserver_ESPWorld()
            if world~=W.ConsoleWorld then
                local ok=pcall(function()
                    if not world or not UKismetSystemLibrary.ExecuteConsoleCommand then return end
                    for _,command in ipairs({"r.EnableDrawDyeingColor 1","r.CustomDepth 3","r.IdeaOutline.Enable 1","r.Highlight.Enable 1"}) do
                        UKismetSystemLibrary.ExecuteConsoleCommand(world,command)
                    end
                end)
                if ok and world then W.ConsoleWorld=world end
            end
            local pawns=ESPShared.GetFramePawns()
            if not pawns then return end
            local seen={}
            W.Budget=W.MaxMeshes or 180
            local myTeam=me.TeamID or 0
            for _,pawn in pairs(pawns) do
                if valid(pawn) and pawn~=me and pawn.TeamID~=myTeam and relevant(pawn,myLocation,maxRange,pc) then
                    pcall(function() apply(pawn.Mesh,pawn,seen) end)
                    local avatar=nil
                    pcall(function()
                        avatar=pawn.CharacterAvatarComp2_BP
                        if not avatar and pawn.getAvatarComponent2 then avatar=pawn:getAvatarComponent2() end
                    end)
                    if avatar and avatar.GetMeshCompBySlot then
                        for slot=0,7 do pcall(function() apply(avatar:GetMeshCompBySlot(slot),pawn,seen,true) end) end
                    end
                    for _,entry in ipairs(classes) do
                        if not (W.SafeMode and entry.Name~="SkeletalMeshComponent") then
                            pcall(function()
                                if not pawn.GetComponentsByClass then return end
                                local components=pawn:GetComponentsByClass(entry.Class)
                                if components then for i=0,components:Num()-1 do apply(components:Get(i),pawn,seen,true) end end
                            end)
                        end
                    end
                    pcall(function()
                        local weapon=pawn.GetCurrentWeapon and pawn:GetCurrentWeapon()
                        if valid(weapon) then apply(weapon.Mesh,pawn,seen) end
                    end)
                end
            end
            local meshCount=0
            for mesh,state in pairs(W.Meshes) do
                meshCount=meshCount+1
                if not seen[mesh] then
                    restore(mesh,state);W.Meshes[mesh]=nil
                    local owned=W.Pawns[state.Pawn]
                    if owned then owned[mesh]=nil;if next(owned)==nil then W.Pawns[state.Pawn]=nil end end
                end
            end
            _G.LunarWallDiag={Applied=W.Applied,Meshes=meshCount,SafeMode=W.SafeMode==true,
                Errors=W.Errors or 0,Quarantine=W.Quarantine==true,Notice=_G.LunarWallNotice}
        end
        _G.StartWallhack=function() F.SetWall(true) end
        _G.StopWallhack=function() F.SetWall(false) end
    end
    do
        _G.g_Botmater_ESPOptions = _G.g_Botmater_ESPOptions or {
            Name = false,
            Line = false,
            Health = false,
            Distance = false,
            EnemyCounter = false,
        }
        _G.g_Botmater_VIPShotESP = _G.g_Botmater_VIPShotESP or {
            Enabled = true,
            MaxRangeMeters = 300.0,
            ScanInterval = 0.05,
            UpdateInterval = 1/60,
            TransformInterval = 0.033,
            MaxRendered = 10,
            LineArcDegrees = 180.0,
            TracerThickness = 3.00,
            NameGap = 2.0,
            NameFontSize = 9,
            DistanceFontSize = 10,
            DistanceBelowFeet = 14,
        }
        if (tonumber(_G.g_Botmater_VIPShotESP.TracerThickness) or 0) < 2.8 then
            _G.g_Botmater_VIPShotESP.TracerThickness = 3.00
        end
        if (tonumber(_G.g_Botmater_VIPShotESP.BehindLimit) or 0) < 128 then
            _G.g_Botmater_VIPShotESP.BehindLimit = 128
        end
        _G.g_Botmater_VIPShotESP.LineArcDegrees = 180.0
        local g_Botmater_ShotESP = {
            Canvas = nil,
            Enemies = {},
            Lines = {},
            BehindLines = {},
            BehindTicks = {},
            Names = {},
            LastScanClock = -999.0,
            LastTransformClock = -999.0,
            LastWorld = nil,
            CanvasScaleX = 1.0,
            CanvasScaleY = 1.0,
            CanvasOffsetX = 0.0,
            CanvasOffsetY = 0.0,
            LastPawn=nil,
            LastController=nil,
            Active={},
            Alive={},
            LastProjected={},
            Seen={},
            RealCount = 0,
            BotCount = 0,
        }
        local V2 = _G.FVector2D
        if not V2 then pcall(function() V2 = import("Vector2D") end) end
        local LinearColor = _G.FLinearColor
        if not LinearColor then pcall(function() LinearColor = import("LinearColor") end) end
        local SlateBlueprintLibrary = nil
        pcall(function() SlateBlueprintLibrary = import("SlateBlueprintLibrary") end)
        local WidgetLayoutLibrary = nil
        pcall(function() WidgetLayoutLibrary = import("WidgetLayoutLibrary") end)
        local function g_Botmater_ESPV2(x, y)
            if V2 then return V2(x, y) end
            return {X = x, Y = y}
        end
        local function g_Botmater_ESPColor(r, g, b, a)
            if LinearColor then return LinearColor(r, g, b, a or 1.0) end
            return {R=r, G=g, B=b, A=a or 1.0}
        end
        local COLOR_REAL_VIS_RED          = g_Botmater_ESPColor(1.00, 0.00, 0.00, 1.00)
        local COLOR_BOT_VIS_CYAN          = g_Botmater_ESPColor(0.10, 1.00, 1.00, 1.00)
        local COLOR_TEXT_WHITE            = g_Botmater_ESPColor(1.00, 1.00, 1.00, 1.00)
        local COLOR_TEXT_BLACK            = g_Botmater_ESPColor(0.00, 0.00, 0.00, 1.00)
        local CACHE_COUNTER_PLAYER_BG   = g_Botmater_ESPColor(0.07, 0.008, 0.008, 1.0)
        local CACHE_COUNTER_BOT_BG      = g_Botmater_ESPColor(0.008, 0.07, 0.07, 1.0)
        local CACHE_COUNTER_PLAYER_TEXT = g_Botmater_ESPColor(1.0,0.86,0.84,1.0)
        local CACHE_COUNTER_BOT_TEXT    = g_Botmater_ESPColor(0.82,1.0,1.0,1.0)
        local COLOR_HP = {
            RealText=g_Botmater_ESPColor(1.0,0.86,0.84,1.0),
            BotText=g_Botmater_ESPColor(0.82,1.0,1.0,1.0),
            RealMid=g_Botmater_ESPColor(0.78,0.0,0.0,1.0),
            RealLow=g_Botmater_ESPColor(0.55,0.0,0.0,1.0),
            BotMid=g_Botmater_ESPColor(0.075,0.75,0.75,1.0),
            BotLow=g_Botmater_ESPColor(0.055,0.55,0.55,1.0),
            RealBG=g_Botmater_ESPColor(0.06,0.005,0.005,0.75),
            BotBG=g_Botmater_ESPColor(0.005,0.06,0.06,0.75)}
        _G.g_Botmater_VIPShotESP.NameFontSize=math.max(12,tonumber(_G.g_Botmater_VIPShotESP.NameFontSize) or 12)
        _G.g_Botmater_VIPShotESP.DistanceFontSize=math.max(12,tonumber(_G.g_Botmater_VIPShotESP.DistanceFontSize) or 12)
        local function g_Botmater_ESPGetColors(isBot)
            if isBot then
                return COLOR_BOT_VIS_CYAN, COLOR_HP.BotText
            else
                return COLOR_REAL_VIS_RED, COLOR_HP.RealText
            end
        end
        local function g_Botmater_ESPValid(obj)
            if not obj then return false end
            local ok, valid = pcall(function() return slua.isValid(obj) end)
            return ok and valid == true
        end
        local function g_Botmater_ESPNow() return _G.LunarFeatures.Now() end
        local function g_Botmater_ESPWorld()
            local w = nil
            pcall(function() if slua and slua.getWorld then w = slua.getWorld() end end)
            return w
        end
        local function g_Botmater_ESPGetController() return g_vipserver_ESPGetController() end
        local function g_Botmater_ESPGetLocalCharacter() return g_vipserver_ESPGetLocalCharacter() end
        local function g_Botmater_ESPGetPlayerState(character)
            if not g_Botmater_ESPValid(character) then return nil end
            local ps = nil
            pcall(function()
                if character.GetPlayerStateSafety then ps = character:GetPlayerStateSafety() end
            end)
            if not g_Botmater_ESPValid(ps) then
                pcall(function() if character.GetPlayerState then ps = character:GetPlayerState() end end)
            end
            if not g_Botmater_ESPValid(ps) then
                pcall(function() ps = character.PlayerState end)
            end
            return g_Botmater_ESPValid(ps) and ps or nil
        end
        local function g_Botmater_ESPNormalizeName(value)
            if value == nil or value == false then return nil end
            local ok, text = pcall(tostring, value)
            if not ok or not text then return nil end
            text = text:gsub("^%s+", ""):gsub("%s+$", "")
            if text == "" or text == "nil" or text == "None" or text == "NULL" then return nil end
            return text
        end
        local function g_Botmater_ESPResolvePlayerName(character)
            if not g_Botmater_ESPValid(character) then return nil end
            local name = nil
            local function take(value)
                if not name then name = g_Botmater_ESPNormalizeName(value) end
            end
            pcall(function() if character.GetPlayerNameSafety then take(character:GetPlayerNameSafety()) end end)
            pcall(function() if not name and character.GetPlayerName then take(character:GetPlayerName()) end end)
            pcall(function() if not name then take(character.PlayerName) end end)
            pcall(function() if not name then take(character.NickName) end end)
            if not name then
                local ps = g_Botmater_ESPGetPlayerState(character)
                if ps then
                    pcall(function() if ps.GetPlayerName then take(ps:GetPlayerName()) end end)
                    pcall(function() if not name then take(ps.PlayerName) end end)
                    pcall(function() if not name then take(ps.PlayerNamePrivate) end end)
                    pcall(function() if not name then take(ps.NickName) end end)
                end
            end
            return name
        end
        local function g_Botmater_ESPGetPlayerKey(c) return g_vipserver_ESPGetPlayerKey(c) end
        local function g_Botmater_ESPGetTeamID(character)
            if not g_Botmater_ESPValid(character) then return nil end
            local id = nil
            pcall(function() if character.GetTeamID then id = character:GetTeamID() end end)
            if id == nil then pcall(function() id = character.TeamID end) end
            if id == nil then
                local ps = g_Botmater_ESPGetPlayerState(character)
                if ps then
                    pcall(function() if ps.GetTeamID then id = ps:GetTeamID() end end)
                    if id == nil then pcall(function() id = ps.TeamID end) end
                end
            end
            return id
        end
        local function g_Botmater_ESPGetHealthPct(character)
            if not g_Botmater_ESPValid(character) then return 1.0 end
            local hp, maxHp = nil, nil
            pcall(function() hp = character.Health end)
            if type(hp) ~= "number" then pcall(function() hp = character.HP end) end
            pcall(function() maxHp = character.MaxHealth end)
            if type(maxHp) ~= "number" then pcall(function() maxHp = character.MaxHP end) end
            if not ESPShared.Finite(hp) then return 1.0 end
            if not ESPShared.Finite(maxHp) or maxHp <= 0 then maxHp = 100 end
            local pct = hp / maxHp
            if pct < 0 then pct = 0 end
            if pct > 1 then pct = 1 end
            return pct
        end
        local function g_Botmater_ESPGetHealthColor(pct,isBot)
            pct = tonumber(pct) or 1.0
            if pct >= 0.75 then return isBot and COLOR_BOT_VIS_CYAN or COLOR_REAL_VIS_RED
            elseif pct >= 0.50 then return isBot and COLOR_HP.BotMid or COLOR_HP.RealMid
            else return isBot and COLOR_HP.BotLow or COLOR_HP.RealLow end
        end
        local function g_Botmater_ESPIsBot(c)
            g_Botmater_ShotESP._BotCache=g_Botmater_ShotESP._BotCache or {}
            return g_vipserver_ESPIsBot(c,g_vipserver_ESPGetPlayerKey(c),g_Botmater_ShotESP._BotCache,_G.LunarFeatures.Now())
        end
        local V1Cleanup={Items={},Members={},Count=0,Cursor=1,Due=0,Limit=512,AdmissionLimit=128}
        function V1Cleanup.Try(widget)
            if not g_Botmater_ESPValid(widget) then return true end
            local hidden,accepted=pcall(function() return widget:SetWidgetVisibility(UEnums.ESlateVisibility.Collapsed) end)
            if not hidden or accepted==false then pcall(function() widget:SetRenderOpacity(0) end) end
            local ok,result=pcall(function() return widget:RemoveFromParent() end)
            if not ok or result==false then return false end
            local checked,parent=pcall(function() return widget:GetParent() end)
            return not checked or parent==nil
        end
        function V1Cleanup.Retire(widget)
            if not widget then return true end
            if V1Cleanup.Members[widget] then return true end
            if V1Cleanup.Try(widget) then return true end
            if V1Cleanup.Count>=V1Cleanup.Limit then return false end
            V1Cleanup.Count=V1Cleanup.Count+1
            V1Cleanup.Items[V1Cleanup.Count]=widget
            V1Cleanup.Members[widget]=true
            return true
        end
        function V1Cleanup.Pump(now)
            if V1Cleanup.Count==0 then return end
            if now>=V1Cleanup.Due-0.05 and now<V1Cleanup.Due then return end
            V1Cleanup.Due=now+0.05
            local budget=math.min(8,V1Cleanup.Count)
            while budget>0 and V1Cleanup.Count>0 do
                budget=budget-1
                local i=V1Cleanup.Cursor
                if i>V1Cleanup.Count then i=1 end
                local widget=V1Cleanup.Items[i]
                if V1Cleanup.Try(widget) then
                    V1Cleanup.Members[widget]=nil
                    V1Cleanup.Items[i]=V1Cleanup.Items[V1Cleanup.Count]
                    V1Cleanup.Items[V1Cleanup.Count]=nil
                    V1Cleanup.Count=V1Cleanup.Count-1
                    V1Cleanup.Cursor=i
                else
                    V1Cleanup.Cursor=i+1
                end
            end
        end
        ESPWidgetPool.V1.Remove=V1Cleanup.Retire
        local function g_Botmater_ESPDestroyWidgetData(data)
            if not data then return true end
            if ESPWidgetPool.Release(data) then return true end
            return V1Cleanup.Retire(data.Widget or data.Container)
        end
        local function g_Botmater_ESPResetWidgets()
            ESPShared.Frame.V1CanvasChecked=false
            ESPWidgetPool.V1.Enabled=false
            for _,registry in ipairs({g_Botmater_ShotESP.Lines,g_Botmater_ShotESP.BehindLines,
                g_Botmater_ShotESP.BehindTicks,g_Botmater_ShotESP.Names}) do
                for key,data in pairs(registry) do
                    if g_Botmater_ESPDestroyWidgetData(data) then registry[key]=nil end
                end
            end
            g_Botmater_ShotESP.Canvas=nil
            g_Botmater_ShotESP.RootUI=nil
            g_Botmater_ShotESP.Enemies={}
            g_Botmater_ShotESP._BotCache={}
            g_Botmater_ShotESP.Active={}
            g_Botmater_ShotESP.Alive={}
            g_Botmater_ShotESP.LastProjected={}
            g_Botmater_ShotESP.Seen={}
            g_Botmater_ShotESP.RealCount=0;g_Botmater_ShotESP.BotCount=0
            g_Botmater_ShotESP.LastScanClock=-999
            g_Botmater_ShotESP.LastTransformClock=-999
            g_Botmater_ShotESP.LastPawn=nil;g_Botmater_ShotESP.LastController=nil
            g_Botmater_ShotESP.CanvasScaleX=1;g_Botmater_ShotESP.CanvasScaleY=1
            g_Botmater_ShotESP.CanvasOffsetX=0;g_Botmater_ShotESP.CanvasOffsetY=0
            g_Botmater_ShotESP.TransformReady=false
            g_Botmater_ShotESP.TransformW=nil;g_Botmater_ShotESP.TransformH=nil
            ESPWidgetPool.Flush(ESPWidgetPool.V1)
            ESPWidgetPool.V1.Enabled=true
        end
        local function g_Botmater_ESPGetCanvas()
            local frame=ESPShared.Frame
            if frame.Active and frame.V1CanvasChecked then
                return g_Botmater_ESPValid(g_Botmater_ShotESP.Canvas) and g_Botmater_ShotESP.Canvas or nil
            end
            local root
            pcall(function()
                local ui=require("GameLua.Mod.BaseMod.Common.UI.InGameUITools")
                if ui and ui.GetMainControlBaseUI then root=ui.GetMainControlBaseUI() end
            end)
            if not g_Botmater_ESPValid(root) then
                if g_Botmater_ShotESP.Canvas then g_Botmater_ESPResetWidgets() end
                return nil
            end
            local canvas
            pcall(function()
                if g_Botmater_ESPValid(root.CanvasPanel_0) then canvas=root.CanvasPanel_0
                elseif g_Botmater_ESPValid(root.CanvasPanel_42) then canvas=root.CanvasPanel_42 end
            end)
            if not g_Botmater_ESPValid(canvas) then
                if g_Botmater_ShotESP.Canvas then g_Botmater_ESPResetWidgets() end
                return nil
            end
            if g_Botmater_ShotESP.Canvas~=canvas or g_Botmater_ShotESP.RootUI~=root then
                g_Botmater_ESPResetWidgets()
                g_Botmater_ShotESP.Canvas=canvas;g_Botmater_ShotESP.RootUI=root
            end
            if frame.Active then frame.V1CanvasChecked=true end
            return canvas
        end
        local function g_Botmater_ESPViewport(pc) return g_vipserver_ESPViewport(pc) end
        local function g_Botmater_ESPGetCanvasLocalSize()
            local canvas = g_Botmater_ESPGetCanvas()
            if not g_Botmater_ESPValid(canvas) then return nil, nil end
            local cw, ch = nil, nil
            pcall(function()
                local geo = canvas:GetCachedGeometry()
                if not geo then return end
                local size = nil
                if geo.GetLocalSize then size = geo:GetLocalSize()
                elseif SlateBlueprintLibrary and SlateBlueprintLibrary.GetLocalSize then size = SlateBlueprintLibrary.GetLocalSize(geo) end
                if size and ESPShared.Finite(size.X) and ESPShared.Finite(size.Y) and size.X > 1 and size.Y > 1 then
                    cw, ch = tonumber(size.X), tonumber(size.Y)
                end
            end)
            return cw, ch
        end
        local function g_Botmater_ESPUpdateCanvasTransform(pc)
            local state=g_Botmater_ShotESP
            local canvas=g_Botmater_ESPGetCanvas()
            if not g_Botmater_ESPValid(canvas) then return false end
            local width,height=ESPShared.ViewSize(pc)
            local sameViewport=state.TransformW==width and state.TransformH==height
            local calibrated=false
            pcall(function()
                local geo=canvas:GetCachedGeometry()
                if SlateBlueprintLibrary and SlateBlueprintLibrary.AbsoluteToLocal and geo then
                    local p0=SlateBlueprintLibrary.AbsoluteToLocal(geo,g_Botmater_ESPV2(0,0))
                    local p1=SlateBlueprintLibrary.AbsoluteToLocal(geo,g_Botmater_ESPV2(100,100))
                    if p0 and p1 and ESPShared.Finite(p0.X) and ESPShared.Finite(p0.Y)
                    and ESPShared.Finite(p1.X) and ESPShared.Finite(p1.Y)
                    and math.abs(p0.X)<1e7 and math.abs(p0.Y)<1e7
                    and p1.X>p0.X and p1.Y>p0.Y
                    and p1.X-p0.X<10000 and p1.Y-p0.Y<10000 then
                        state.CanvasScaleX=(p1.X-p0.X)/100
                        state.CanvasScaleY=(p1.Y-p0.Y)/100
                        state.CanvasOffsetX=p0.X;state.CanvasOffsetY=p0.Y
                        calibrated=true
                    end
                end
            end)
            if not calibrated and state.TransformReady and sameViewport then return true end
            if not calibrated then
                local scale=1
                pcall(function()
                    if WidgetLayoutLibrary and WidgetLayoutLibrary.GetViewportScale then
                        local s=WidgetLayoutLibrary.GetViewportScale(pc)
                        if ESPShared.Finite(s) and s>=0.01 and s<=100 then scale=s end
                    end
                end)
                state.CanvasScaleX=1/scale;state.CanvasScaleY=1/scale
                state.CanvasOffsetX=0;state.CanvasOffsetY=0
            end
            state.TransformReady=true;state.TransformW=width;state.TransformH=height
            return true
        end
        local function g_Botmater_ESPSetFont(widget,size) g_vipserver_ESPSetFont(widget,size,0) end
        local function g_Botmater_ESPSetTextColor(widget,color) g_vipserver_ESPSetTextColor(widget,color) end
        local function g_Botmater_ESPCreateLine(color)
            if V1Cleanup.Count>=V1Cleanup.AdmissionLimit then return nil end
            local canvas = g_Botmater_ESPGetCanvas()
            if not g_Botmater_ESPValid(canvas) then return nil end
            local pooled=true and ESPWidgetPool.Take(ESPWidgetPool.V1,"Line",canvas)
            if pooled then
                local ok=pcall(function() pooled.Widget:SetBrushColor(color) end)
                if ok then pooled.Visible=false;return pooled end
                V1Cleanup.Retire(pooled.Widget)
            end
            local border = nil
            pcall(function() border = CGame:NewObjectFromPath("/Script/UMG.Border", canvas) end)
            if not g_Botmater_ESPValid(border) then return nil end
            pcall(function()
                border:SetBrushColor(color)
                border:SetWidgetVisibility(UEnums.ESlateVisibility.SelfHitTestInvisible)
                border:SetRenderTransformPivot(g_Botmater_ESPV2(0.0, 0.5))
            end)
            local slot = nil
            pcall(function() slot = canvas:AddChildToCanvas(border) end)
            if not slot then g_Botmater_ESPDestroyWidgetData({Widget=border}) return nil end
            pcall(function() slot:SetAutoSize(false) slot:SetZOrder(30) end)
            local data={Widget=border, Slot=slot, Visible=true}
            if true then ESPWidgetPool.Tag(ESPWidgetPool.V1,"Line",canvas,data) end
            return data
        end
        local function g_Botmater_ESPDrawLine(...) return g_vipserver_ESPDrawLine(...) end
        local function g_Botmater_ESPHide(data)
            if data and g_Botmater_ESPValid(data.Widget) then
                if data.Visible ~= false then
                    pcall(function() data.Widget:SetWidgetVisibility(UEnums.ESlateVisibility.Collapsed) end)
                    data.Visible = false
                end
            end
        end
        local function g_Botmater_ESPCreateNameTag(isBot)
            if V1Cleanup.Count>=V1Cleanup.AdmissionLimit then return nil end
            local canvas = g_Botmater_ESPGetCanvas()
            if not g_Botmater_ESPValid(canvas) then return nil end
            local pooled=ESPWidgetPool.Take(ESPWidgetPool.V1,"NameV1",canvas)
            if pooled then
                local mainColor,textColor=g_Botmater_ESPGetColors(isBot)
                local ok=pcall(function()
                    pooled.BottomLine:SetBrushColor(mainColor)
                    pooled.BottomLine:SetWidgetVisibility(UEnums.ESlateVisibility.Collapsed)
                    pooled.HealthBg:SetBrushColor(isBot and COLOR_HP.BotBG or COLOR_HP.RealBG)
                    pooled.HealthFill:SetBrushColor(mainColor)
                end)
                if not ok then V1Cleanup.Retire(pooled.Widget);pooled=nil end
                if pooled then
                    g_Botmater_ESPSetTextColor(pooled.Text,textColor)
                    g_Botmater_ESPSetTextColor(pooled.DistanceText,textColor)
                    g_Botmater_ESPSetFont(pooled.Text,tonumber(_G.g_Botmater_VIPShotESP.NameFontSize) or 9)
                    g_Botmater_ESPSetFont(pooled.DistanceText,tonumber(_G.g_Botmater_VIPShotESP.DistanceFontSize) or 10)
                    g_vipserver_ESPApplyTextShadow(pooled.Text)
                    g_vipserver_ESPApplyTextShadow(pooled.DistanceText)
                    pooled.IsBot=isBot;pooled.Visible=false;pooled.LastHealthPct=-1
                end
                if pooled then return pooled end
            end
            local container = nil
            pcall(function() container = CGame:NewObjectFromPath("/Script/UMG.CanvasPanel", canvas) end)
            if not g_Botmater_ESPValid(container) then return nil end
            local bottomLine = nil
            pcall(function() bottomLine = CGame:NewObjectFromPath("/Script/UMG.Border", container) end)
            local nameText = nil
            pcall(function() nameText = CGame:NewObjectFromPath("/Script/UMG.TextBlock", container) end)
            local distanceText = nil
            pcall(function() distanceText = CGame:NewObjectFromPath("/Script/UMG.TextBlock", container) end)
            local healthBarBg = nil
            pcall(function() healthBarBg = CGame:NewObjectFromPath("/Script/UMG.Border", container) end)
            local healthBarFill = nil
            pcall(function() healthBarFill = CGame:NewObjectFromPath("/Script/UMG.Border", container) end)
            if not g_Botmater_ESPValid(bottomLine)
            or not g_Botmater_ESPValid(nameText)
            or not g_Botmater_ESPValid(distanceText)
            or not g_Botmater_ESPValid(healthBarBg)
            or not g_Botmater_ESPValid(healthBarFill) then
                g_Botmater_ESPDestroyWidgetData({Widget=container})
                return nil
            end
            local mainColor,textColor=g_Botmater_ESPGetColors(isBot)
            local background=isBot and COLOR_HP.BotBG or COLOR_HP.RealBG
            pcall(function()
                bottomLine:SetBrushColor(mainColor)
                bottomLine:SetWidgetVisibility(UEnums.ESlateVisibility.Collapsed)
                nameText:SetText("")
                distanceText:SetText("")
                nameText:SetWidgetVisibility(UEnums.ESlateVisibility.SelfHitTestInvisible)
                distanceText:SetWidgetVisibility(UEnums.ESlateVisibility.SelfHitTestInvisible)
                if nameText.SetJustification then nameText:SetJustification(1) end
                if distanceText.SetJustification then distanceText:SetJustification(1) end
                healthBarBg:SetBrushColor(background)
                healthBarBg:SetWidgetVisibility(UEnums.ESlateVisibility.SelfHitTestInvisible)
                healthBarFill:SetBrushColor(mainColor)
                healthBarFill:SetWidgetVisibility(UEnums.ESlateVisibility.SelfHitTestInvisible)
            end)
            g_Botmater_ESPSetTextColor(nameText, textColor)
            g_Botmater_ESPSetTextColor(distanceText, textColor)
            g_Botmater_ESPSetFont(nameText, tonumber(_G.g_Botmater_VIPShotESP.NameFontSize) or 9)
            g_Botmater_ESPSetFont(distanceText, tonumber(_G.g_Botmater_VIPShotESP.DistanceFontSize) or 10)
            g_vipserver_ESPApplyTextShadow(nameText)
            g_vipserver_ESPApplyTextShadow(distanceText)
            local lineSlot, nameSlot, distanceSlot, mainSlot = nil, nil, nil, nil
            local healthBgSlot, healthFillSlot = nil, nil
            pcall(function() lineSlot = container:AddChildToCanvas(bottomLine) end)
            pcall(function() healthBgSlot = container:AddChildToCanvas(healthBarBg) end)
            pcall(function() healthFillSlot = container:AddChildToCanvas(healthBarFill) end)
            pcall(function() nameSlot = container:AddChildToCanvas(nameText) end)
            pcall(function() distanceSlot = container:AddChildToCanvas(distanceText) end)
            pcall(function() mainSlot = canvas:AddChildToCanvas(container) end)
            if not lineSlot or not nameSlot or not distanceSlot or not mainSlot or not healthBgSlot or not healthFillSlot then
                g_Botmater_ESPDestroyWidgetData({Widget=container})
                return nil
            end
            pcall(function()
                lineSlot:SetAutoSize(false) lineSlot:SetAlignment(g_Botmater_ESPV2(0.0, 0.0)) lineSlot:SetZOrder(1)
                healthBgSlot:SetAutoSize(false) healthBgSlot:SetAlignment(g_Botmater_ESPV2(0.0, 0.0)) healthBgSlot:SetZOrder(1)
                healthFillSlot:SetAutoSize(false) healthFillSlot:SetAlignment(g_Botmater_ESPV2(0.0, 0.0)) healthFillSlot:SetZOrder(2)
                nameSlot:SetAutoSize(true) nameSlot:SetAlignment(g_Botmater_ESPV2(0.5, 0.5)) nameSlot:SetZOrder(3)
                distanceSlot:SetAutoSize(true) distanceSlot:SetAlignment(g_Botmater_ESPV2(0.5, 0.5)) distanceSlot:SetZOrder(3)
                mainSlot:SetAutoSize(false) mainSlot:SetZOrder(35)
            end)
            local data={
                Widget       = container,
                BottomLine   = bottomLine,
                HealthBg     = healthBarBg,
                HealthFill   = healthBarFill,
                Text         = nameText,
                DistanceText = distanceText,
                LineSlot     = lineSlot,
                HealthBgSlot = healthBgSlot,
                HealthFillSlot = healthFillSlot,
                TextSlot     = nameSlot,
                DistanceSlot = distanceSlot,
                Slot         = mainSlot,
                IsBot        = isBot,
                Visible      = true,
                LastDistValue = nil,
                LastDistLabel = nil,
                LastHealthPct = -1,
            }
            return ESPWidgetPool.Tag(ESPWidgetPool.V1,"NameV1",canvas,data)
        end
        local function g_Botmater_ESPUpdateNameTag(key, character, headScreen, footScreen, isBot, distance, healthPct, pc)
            local showName     = _G.g_Botmater_ESPOptions.Name == true
            local showDistance = _G.g_Botmater_ESPOptions.Distance == true
            local showHealth = _G.g_Botmater_ESPOptions.Health == true
            local data = g_Botmater_ShotESP.Names[key]
            if data then
                data.LineEndX = nil
                data.LineEndY = nil
            end
            if not showName and not showDistance and not showHealth then
                if data and g_Botmater_ESPValid(data.Widget) then
                    if data.Visible ~= false then
                        pcall(function() data.Widget:SetWidgetVisibility(UEnums.ESlateVisibility.Collapsed) end)
                        data.Visible = false
                    end
                end
                return
            end
            if data and data.IsBot~=isBot then data.CachedName=nil end
            local name = nil
            if not showName then
                name=""
            elseif isBot then
                name = "BOT"
            else
                name = data and data.CachedName or nil
                if not name then
                    name = g_Botmater_ESPResolvePlayerName(character)
                    if data and name then data.CachedName = name end
                end
                if not name then name = showName and "UNKNOWN" or "" end
            end
            headScreen=headScreen or footScreen
            if not headScreen then
                if data and g_Botmater_ESPValid(data.Widget) then
                    if data.Visible ~= false then
                        pcall(function() data.Widget:SetWidgetVisibility(UEnums.ESlateVisibility.Collapsed) end)
                        data.Visible = false
                    end
                end
                return
            end
            if not data or not g_Botmater_ESPValid(data.Widget) then
                g_Botmater_ESPDestroyWidgetData(data)
                data = g_Botmater_ESPCreateNameTag(isBot)
                g_Botmater_ShotESP.Names[key] = data
                if data then data.CachedName = name end
            end
            if not data then return end
            if data.IsBot ~= isBot then
                local mainColor,textColor=g_Botmater_ESPGetColors(isBot)
                g_Botmater_ESPSetTextColor(data.Text,textColor)
                g_Botmater_ESPSetTextColor(data.DistanceText,textColor)
                local ok=pcall(function()
                    data.BottomLine:SetBrushColor(mainColor)
                    data.HealthBg:SetBrushColor(isBot and COLOR_HP.BotBG or COLOR_HP.RealBG)
                end)
                if ok then data.IsBot=isBot;data.LastHealthPct=nil end
            end
            local dist=math.floor(ESPShared.SafeNumber(distance,0,0,1e8)+0.5)
            local distanceLabel
            if data.LastDistValue ~= dist then
                distanceLabel = string.format("%d m", dist)
                data.LastDistValue = dist
                data.LastDistLabel = distanceLabel
            else
                distanceLabel = data.LastDistLabel or string.format("%d m", dist)
            end
            local hp=ESPShared.SafeNumber(healthPct,1.0,0.0,1.0)
            if hp < 0 then hp = 0 end
            if hp > 1 then hp = 1 end
            local healthChanged=data.LastHealthPct~=hp
            if healthChanged then
                local hpColor = g_Botmater_ESPGetHealthColor(hp,isBot)
                pcall(function()
                    if data.HealthFill and g_Botmater_ESPValid(data.HealthFill) then
                        data.HealthFill:SetBrushColor(hpColor)
                    end
                end)
            end
            local bottomLineH = 4.80
            local baseFontSize=ESPShared.SafeNumber(_G.g_Botmater_VIPShotESP.NameFontSize,12,1,96)
            local baseBottomLineH = 4.0
            local fontSize = baseFontSize * (bottomLineH / baseBottomLineH)
            local paddingX    = 5.0
            local paddingY    = 2.0
            local nameHeight  = fontSize + paddingY * 2 + bottomLineH
            local gap=ESPShared.SafeNumber(_G.g_Botmater_VIPShotESP.NameGap,2,0,128)
            local nameChars = #name
            local textWidth = math.max(30.0, nameChars * (fontSize * 0.52))
            local boxWidth  = math.max(50.0, textWidth + paddingX * 2)
            local boxHeight = nameHeight
            local LINE_UP_SHIFT = boxHeight * 0.25
            local baseY = headScreen.Y - boxHeight - gap
            local containerY = baseY - LINE_UP_SHIFT
            local minX,minY,maxX,maxY=ESPShared.CanvasBounds(pc,g_Botmater_ShotESP)
            boxWidth=math.min(boxWidth,math.max(1,maxX-minX-4))
            local x=ESPShared.SafeNumber(headScreen.X-boxWidth*0.5,minX,minX,maxX-boxWidth)
            containerY=ESPShared.SafeNumber(containerY,minY,minY,math.max(minY,maxY-boxHeight))
            local anchor=footScreen or headScreen
            local df=ESPShared.SafeNumber(_G.g_Botmater_VIPShotESP.DistanceFontSize,12,1,96)
            local halfW=math.min(math.max(18,#distanceLabel*df*0.30),(maxX-minX)*0.49)
            local halfH=math.min(df*0.7+2,(maxY-minY)*0.49)
            local distAbsX=ESPShared.SafeNumber(anchor.X,headScreen.X,minX+halfW,maxX-halfW)
            local distAbsY=ESPShared.SafeNumber(anchor.Y+ESPShared.SafeNumber(_G.g_Botmater_VIPShotESP.DistanceBelowFeet,14,0,128),
            minY+halfH,minY+halfH,maxY-halfH)
            containerY=math.min(containerY,distAbsY-halfH)
            local distanceY=distAbsY-containerY
            local totalHeight=math.max(boxHeight,distanceY+halfH)
            local needsPosUpdate = true
            if data.LastBoxX and math.abs(x - data.LastBoxX) < 0.001
            and math.abs(containerY - data.LastBoxY) < 0.001
            and data.LastBoxW == boxWidth and data.LastDistanceY==distanceY then
                needsPosUpdate = false
            end
            local shownName     = showName and name or ""
            local shownDistance = showDistance and distanceLabel or ""
            pcall(function()
                if data.LastName ~= shownName then
                    data.Text:SetText(shownName)
                    data.LastName = shownName
                end
                if data.LastDistance ~= shownDistance then
                    data.DistanceText:SetText(shownDistance)
                    data.LastDistance = shownDistance
                end
            end)
            local lineWidth=boxWidth*0.68
            local lineOffsetX=(boxWidth-lineWidth)*0.5
            local healthWidth=lineWidth*hp
            if healthWidth<1 then healthWidth=0 end
            local geometryChanged=data.GeometryWidth~=boxWidth or data.GeometryHeight~=boxHeight
            if geometryChanged or healthChanged then
                local ok=pcall(function()
                    if geometryChanged then
                        data.HealthBgSlot:SetPosition(g_Botmater_ESPV2(lineOffsetX,boxHeight-bottomLineH))
                        data.HealthBgSlot:SetSize(g_Botmater_ESPV2(lineWidth,bottomLineH))
                        data.HealthFillSlot:SetPosition(g_Botmater_ESPV2(lineOffsetX,boxHeight-bottomLineH))
                        data.TextSlot:SetPosition(g_Botmater_ESPV2(boxWidth*0.5,(boxHeight-bottomLineH)*0.5))
                    end
                    data.HealthFillSlot:SetSize(g_Botmater_ESPV2(healthWidth,bottomLineH))
                end)
                if ok then data.GeometryWidth=boxWidth;data.GeometryHeight=boxHeight;data.LastHealthPct=hp end
            end
            if needsPosUpdate then
                local ok=pcall(function() data.Slot:SetPosition(g_Botmater_ESPV2(x,containerY)) end)
                if ok then data.LastBoxX=x;data.LastBoxY=containerY;data.LastBoxW=boxWidth end
            end
            if data.LayoutW~=boxWidth or data.LayoutH~=totalHeight then
                local ok=pcall(function() data.Slot:SetSize(g_Botmater_ESPV2(boxWidth,totalHeight)) end)
                if ok then data.LayoutW=boxWidth;data.LayoutH=totalHeight end
            end
            local distX=distAbsX-x
            if data.LastDistanceX~=distX or data.LastDistanceY~=distanceY then
                local ok=pcall(function() data.DistanceSlot:SetPosition(g_Botmater_ESPV2(distX,distanceY)) end)
                if ok then data.LastDistanceX=distX;data.LastDistanceY=distanceY end
            end
            if data.LastHealthVis~=showHealth then
                local ok=pcall(function()
                    local visibility=showHealth and UEnums.ESlateVisibility.SelfHitTestInvisible or UEnums.ESlateVisibility.Collapsed
                    data.HealthBg:SetWidgetVisibility(visibility)
                    data.HealthFill:SetWidgetVisibility(visibility)
                end)
                if ok then data.LastHealthVis=showHealth end
            end
            if data.LastNameVis ~= showName then
                local ok=pcall(function() data.Text:SetWidgetVisibility(showName and UEnums.ESlateVisibility.SelfHitTestInvisible or UEnums.ESlateVisibility.Collapsed) end)
                if ok then data.LastNameVis=showName end
            end
            if data.LastDistVis ~= showDistance then
                local ok=pcall(function() data.DistanceText:SetWidgetVisibility(showDistance and UEnums.ESlateVisibility.SelfHitTestInvisible or UEnums.ESlateVisibility.Collapsed) end)
                if ok then data.LastDistVis=showDistance end
            end
            if data.Visible ~= true then
                local ok=pcall(function() data.Widget:SetWidgetVisibility(UEnums.ESlateVisibility.SelfHitTestInvisible) end)
                if ok then data.Visible=true end
            end
            data.FinalX = x
            data.FinalY = containerY
            data.FinalW = boxWidth
            data.FinalH = boxHeight
            data.LineEndX = x + boxWidth * 0.5
            data.LineEndY = containerY + (boxHeight - bottomLineH)
        end
        local function g_Botmater_ESPScanEnemies()
            local pc = g_Botmater_ESPGetController()
            local me = g_Botmater_ESPGetLocalCharacter()
            if not pc or not me then
                g_Botmater_ShotESP.Enemies = {}
                g_Botmater_ShotESP.RealCount = 0
                g_Botmater_ShotESP.BotCount = 0
                return nil
            end
            local myLoc = ESPShared.GetFrameRecord(me).Location
            if not myLoc then
                g_Botmater_ShotESP.Enemies = {}
                g_Botmater_ShotESP.RealCount = 0
                g_Botmater_ShotESP.BotCount = 0
                return pc
            end
            local myTeam = g_Botmater_ESPGetTeamID(me)
            local list = {}
            local realCount = 0
            local botCount = 0
            local pawns=ESPShared.GetFramePawns()
            if not pawns then return pc end
            if pawns then
                for _, character in pairs(pawns) do
                    if character~=me and ESPShared.GetFrameRecord(character).Alive and ESPShared.Events.Counted(character) then
                        local team = g_Botmater_ESPGetTeamID(character)
                        if myTeam == nil or team == nil or tostring(team) ~= tostring(myTeam) then
                            local loc = ESPShared.GetFrameRecord(character).Location
                            local dist = ESPShared.DistanceMetersFrom(ESPShared.GetFrameRecord(character),myLoc)
                            if dist <= (tonumber(_G.g_Botmater_VIPShotESP.MaxRangeMeters) or 300.0) then
                                local isBot = g_Botmater_ESPIsBot(character)
                                local k = g_Botmater_ESPGetPlayerKey(character)
                                if k then
                                    list[#list+1] = {Character=character, Key=k, IsBot=isBot, Distance=dist}
                                    if isBot then botCount = botCount + 1 else realCount = realCount + 1 end
                                end
                            end
                        end
                    end
                end
            end
            local maxRendered = math.floor(ESPShared.SafeNumber(_G.g_Botmater_VIPShotESP.MaxRendered,10,1,64))
            if #list > maxRendered then
                table.sort(list,function(a,b)
                    if a.Distance==b.Distance then return a.Key<b.Key end
                    return a.Distance<b.Distance
                end)
            end
            g_Botmater_ShotESP.Enemies = list
            g_Botmater_ShotESP.RealCount = realCount
            g_Botmater_ShotESP.BotCount = botCount
            return pc
        end
        local function g_Botmater_ESPPrune(active,alive)
            alive=alive or active
            for _,registry in ipairs({g_Botmater_ShotESP.Lines,g_Botmater_ShotESP.BehindLines,
                g_Botmater_ShotESP.BehindTicks,g_Botmater_ShotESP.Names}) do
                for key,data in pairs(registry) do
                    if not active[key] and g_Botmater_ESPDestroyWidgetData(data) then registry[key]=nil end
                end
            end
            for key in pairs(g_Botmater_ShotESP._BotCache or {}) do if not alive[key] then g_Botmater_ShotESP._BotCache[key]=nil end end
            for key in pairs(g_Botmater_ShotESP.LastProjected) do if not alive[key] then g_Botmater_ShotESP.LastProjected[key]=nil end end
            for key in pairs(g_Botmater_ShotESP.Seen or {}) do if not alive[key] then g_Botmater_ShotESP.Seen[key]=nil end end
        end
        ESPShared.Events.Clearers[#ESPShared.Events.Clearers+1]=function(actor)
            ESPShared.Events.ClearIn(g_Botmater_ShotESP,g_Botmater_ESPPrune,actor)
        end
        local g_Botmater_EnemyCounter = {
            Container = nil,
            Slot = nil,
            PlayerBG = nil,
            BotBG = nil,
            PlayerText = nil,
            BotText = nil,
            Width = 218.4,
            Height = 33.6,
            OffsetY = 22.5,
            FontSize = 13,
            FontScale = 1.2,
            _LastPlayers = -1,
            _LastBots = -1,
            _PosVec = nil,
            _LastPosX = nil,
            _LastPosY = nil,
            CanvasCenterX = 0.0,
            CanvasCenterY = 0.0,
            RealMeter = {},
            BotMeter = {},
            MeterPalette = nil,
        }
        local function g_Botmater_CounterTextColor(widget,color)
            g_vipserver_ESPSetTextColor(widget,color)
        end
        local function g_Botmater_CounterCreate()
            if V1Cleanup.Count>=V1Cleanup.AdmissionLimit then return false end
            if g_Botmater_EnemyCounter.Container and slua.isValid(g_Botmater_EnemyCounter.Container) then
                return true
            end
            local canvas = g_Botmater_ESPGetCanvas()
            if not canvas or not g_Botmater_ESPValid(canvas) then return false end
            local W, H = g_Botmater_EnemyCounter.Width, g_Botmater_EnemyCounter.Height
            local palette={
                RedEdge=g_Botmater_ESPColor(0.82,0.03,0.04,1.0),
                RedFill=g_Botmater_ESPColor(0.95,0.32,0.34,0.58),
                GreenEdge=g_Botmater_ESPColor(0.04,0.82,0.12,1.0),
                GreenFill=g_Botmater_ESPColor(0.36,0.95,0.42,0.55),
                White=g_Botmater_ESPColor(1.00,1.00,1.00,1.0),
                Shadow=g_Botmater_ESPColor(0.00,0.00,0.00,0.55),
                PlayerText=g_Botmater_ESPColor(1.00,1.00,1.00,1.0),
                BotText=g_Botmater_ESPColor(1.00,1.00,1.00,1.0),
            }
            local Container, PlayerText, BotText = nil, nil, nil
            pcall(function() Container = CGame:NewObjectFromPath("/Script/UMG.CanvasPanel", canvas) end)
            if not Container or not slua.isValid(Container) then return false end
            pcall(function() PlayerText = CGame:NewObjectFromPath("/Script/UMG.TextBlock", Container) end)
            pcall(function() BotText = CGame:NewObjectFromPath("/Script/UMG.TextBlock", Container) end)
            if not PlayerText or not BotText or not slua.isValid(PlayerText) or not slua.isValid(BotText) then
                V1Cleanup.Retire(Container)
                return false
            end
            local function addRect(x, y, w, h, color, z)
                local bar = nil
                pcall(function() bar = CGame:NewObjectFromPath("/Script/UMG.Border", Container) end)
                if not bar or not slua.isValid(bar) then return nil end
                local ok = pcall(function()
                    bar:SetBrushColor(color)
                    bar:SetWidgetVisibility(UEnums.ESlateVisibility.SelfHitTestInvisible)
                    local s = Container:AddChildToCanvas(bar)
                    s:SetAutoSize(false)
                    s:SetPosition(g_Botmater_ESPV2(x, y))
                    s:SetSize(g_Botmater_ESPV2(math.max(1.0, w), math.max(1.0, h)))
                    s:SetZOrder(z or 1)
                end)
                if not ok then return nil end
                return bar
            end
            local function roundedRows(w, h)
                local c = math.min(2.0, h * 0.06)
                local a = math.min(3.0, h * 0.09)
                local b = math.min(3.0, h * 0.09)
                return {
                    { y = 0.0, h = c, inset = w * 0.120 },
                    { y = c, h = a, inset = w * 0.065 },
                    { y = c + a, h = b, inset = w * 0.030 },
                    { y = c + a + b, h = h - 2.0 * (c + a + b), inset = w * 0.008 },
                    { y = h - (c + a + b), h = b, inset = w * 0.030 },
                    { y = h - (c + a), h = a, inset = w * 0.065 },
                    { y = h - c, h = c, inset = w * 0.120 },
                }
            end
            local PILL_W, GAP = 58.0, 10.0
            local pairW = PILL_W * 2.0 + GAP
            local leftX = (W - pairW) * 0.5
            local rightX = leftX + PILL_W + GAP
            local function drawPill(x, edgeColor, fillColor)
                local rows = roundedRows(PILL_W, H)
                for _, row in ipairs(rows) do
                    addRect(x + row.inset, row.y, PILL_W - row.inset * 2.0, row.h + 0.08, edgeColor, 1)
                end
                local innerX, innerY = x + 2.0, 2.0
                local innerW, innerH = PILL_W - 4.0, H - 4.0
                local innerRows = roundedRows(innerW, innerH)
                for _, row in ipairs(innerRows) do
                    addRect(innerX + row.inset, innerY + row.y,
                    innerW - row.inset * 2.0, row.h + 0.08, fillColor, 2)
                end
            end
            drawPill(leftX, palette.RedEdge, palette.RedFill)
            drawPill(rightX, palette.GreenEdge, palette.GreenFill)
            local textScale = 1.42
            pcall(function()
                PlayerText:SetText("0")
                BotText:SetText("0")
                if PlayerText.SetJustification then PlayerText:SetJustification(1) end
                if BotText.SetJustification then BotText:SetJustification(1) end
                g_vipserver_ESPSetFont(PlayerText, g_Botmater_EnemyCounter.FontSize, 0)
                g_vipserver_ESPSetFont(BotText, g_Botmater_EnemyCounter.FontSize, 0)
                PlayerText:SetRenderTransformPivot(g_Botmater_ESPV2(0.5, 0.5))
                BotText:SetRenderTransformPivot(g_Botmater_ESPV2(0.5, 0.5))
                PlayerText:SetRenderScale(g_Botmater_ESPV2(textScale, textScale))
                BotText:SetRenderScale(g_Botmater_ESPV2(textScale, textScale))
                PlayerText:SetWidgetVisibility(UEnums.ESlateVisibility.SelfHitTestInvisible)
                BotText:SetWidgetVisibility(UEnums.ESlateVisibility.SelfHitTestInvisible)
            end)
            g_vipserver_ESPApplyTextShadow(PlayerText, palette.Shadow)
            g_vipserver_ESPApplyTextShadow(BotText, palette.Shadow)
            g_Botmater_CounterTextColor(PlayerText, palette.PlayerText)
            g_Botmater_CounterTextColor(BotText, palette.BotText)
            local ptSlot, btSlot = nil, nil
            pcall(function() ptSlot = Container:AddChildToCanvas(PlayerText) end)
            pcall(function() btSlot = Container:AddChildToCanvas(BotText) end)
            if ptSlot then
                pcall(function()
                    ptSlot:SetAutoSize(true)
                    ptSlot:SetAlignment(g_Botmater_ESPV2(0.5, 0.5))
                    ptSlot:SetPosition(g_Botmater_ESPV2(leftX + PILL_W * 0.5, H * 0.5))
                    ptSlot:SetZOrder(5)
                end)
            end
            if btSlot then
                pcall(function()
                    btSlot:SetAutoSize(true)
                    btSlot:SetAlignment(g_Botmater_ESPV2(0.5, 0.5))
                    btSlot:SetPosition(g_Botmater_ESPV2(rightX + PILL_W * 0.5, H * 0.5))
                    btSlot:SetZOrder(5)
                end)
            end
            local mainSlot = nil
            pcall(function() mainSlot = canvas:AddChildToCanvas(Container) end)
            if not mainSlot then
                V1Cleanup.Retire(Container)
                return false
            end
            pcall(function()
                mainSlot:SetAutoSize(false)
                mainSlot:SetSize(g_Botmater_ESPV2(W, H))
                mainSlot:SetZOrder(50)
            end)
            g_Botmater_EnemyCounter.Container = Container
            g_Botmater_EnemyCounter.Slot = mainSlot
            g_Botmater_EnemyCounter.PlayerBG = nil
            g_Botmater_EnemyCounter.BotBG = nil
            g_Botmater_EnemyCounter.PlayerText = PlayerText
            g_Botmater_EnemyCounter.BotText = BotText
            g_Botmater_EnemyCounter.RealMeter = {}
            g_Botmater_EnemyCounter.BotMeter = {}
            g_Botmater_EnemyCounter.MeterPalette = palette
            g_Botmater_EnemyCounter._LastPlayers = -1
            g_Botmater_EnemyCounter._LastBots = -1
            g_Botmater_EnemyCounter._PosVec = nil
            g_Botmater_EnemyCounter._LastPosX = nil
            g_Botmater_EnemyCounter._LastPosY = nil
            pcall(function() Container:SetWidgetVisibility(UEnums.ESlateVisibility.SelfHitTestInvisible) end)
            return true
        end
        local function g_Botmater_CounterUpdatePosition(pc)
            local slot = g_Botmater_EnemyCounter.Slot
            if not slot or not slua.isValid(slot) then return end
            if not pc or not g_Botmater_ESPValid(pc) then return end
            local canvasW, canvasH = g_Botmater_ESPGetCanvasLocalSize()
            local fallbackCenterX = nil
            if not canvasW or not canvasH then
                local vw, vh = g_Botmater_ESPViewport(pc)
                if not vw or vw <= 200 then return end
                local sx = g_Botmater_ShotESP.CanvasScaleX or 1.0
                local sy = g_Botmater_ShotESP.CanvasScaleY or 1.0
                local ox = g_Botmater_ShotESP.CanvasOffsetX or 0.0
                local oy = g_Botmater_ShotESP.CanvasOffsetY or 0.0
                canvasW = (vw * sx) + ox
                canvasH = (vh * sy) + oy
                fallbackCenterX = (vw * 0.5) * sx + ox
            end
            if not canvasW or not canvasH then return end
            local canvasCenterX = fallbackCenterX or (canvasW * 0.5)
            local canvasCenterY = g_Botmater_EnemyCounter.OffsetY
            if _G.g_vipserver_ESPOptions.Counter then canvasCenterY=106 end
            local x = canvasCenterX - g_Botmater_EnemyCounter.Width * 0.5
            local y = canvasCenterY
            g_Botmater_EnemyCounter.CanvasCenterX = canvasCenterX
            g_Botmater_EnemyCounter.CanvasCenterY = canvasCenterY + g_Botmater_EnemyCounter.Height * 0.5
            local lx, ly = g_Botmater_EnemyCounter._LastPosX, g_Botmater_EnemyCounter._LastPosY
            if lx ~= nil and ly ~= nil and math.abs(lx - x) < 0.1 and math.abs(ly - y) < 0.1 then return end
            g_Botmater_EnemyCounter._PosVec = g_Botmater_ESPV2(x, y)
            local ok = pcall(function() slot:SetPosition(g_Botmater_EnemyCounter._PosVec) end)
            if ok then
                g_Botmater_EnemyCounter._LastPosX = x
                g_Botmater_EnemyCounter._LastPosY = y
            end
        end
        local function g_Botmater_GetLineOrigin(pc)
            if _G.g_Botmater_ESPOptions.EnemyCounter then
                g_Botmater_CounterUpdatePosition(pc)
                return g_Botmater_ESPV2(g_Botmater_EnemyCounter.CanvasCenterX,g_Botmater_EnemyCounter.CanvasCenterY+g_Botmater_EnemyCounter.Height*0.5)
            end
            local width=g_Botmater_ESPGetCanvasLocalSize()
            local originX
            if width then
                originX=width*0.5
            else
                local vw=g_Botmater_ESPViewport(pc)
                originX=(vw or 2400)*0.5*g_Botmater_ShotESP.CanvasScaleX+g_Botmater_ShotESP.CanvasOffsetX
            end
            local top=_G.g_vipserver_ESPOptions.Counter and 106 or g_Botmater_EnemyCounter.OffsetY
            return g_Botmater_ESPV2(originX,top+g_Botmater_EnemyCounter.Height)
        end
        local function g_Botmater_CounterSetCounts(realCount, botCount)
            realCount = tonumber(realCount) or 0
            botCount = tonumber(botCount) or 0
            if g_Botmater_EnemyCounter._LastPlayers ~= realCount
            and g_Botmater_EnemyCounter.PlayerText and slua.isValid(g_Botmater_EnemyCounter.PlayerText) then
                local ok, applied = pcall(function()
                    return g_Botmater_EnemyCounter.PlayerText:SetText(string.format("%d", realCount)) ~= false
                end)
                if ok and applied then g_Botmater_EnemyCounter._LastPlayers = realCount end
            end
            if g_Botmater_EnemyCounter._LastBots ~= botCount
            and g_Botmater_EnemyCounter.BotText and slua.isValid(g_Botmater_EnemyCounter.BotText) then
                local ok, applied = pcall(function()
                    return g_Botmater_EnemyCounter.BotText:SetText(string.format("%d", botCount)) ~= false
                end)
                if ok and applied then g_Botmater_EnemyCounter._LastBots = botCount end
            end
        end
        local function g_Botmater_CounterStart(pc)
            local created = not (g_Botmater_EnemyCounter.Container and slua.isValid(g_Botmater_EnemyCounter.Container))
            if not g_Botmater_CounterCreate() then return end
            if created then
                pcall(function()
                    g_Botmater_EnemyCounter.Container:SetWidgetVisibility(UEnums.ESlateVisibility.SelfHitTestInvisible)
                end)
            end
            g_Botmater_CounterUpdatePosition(pc)
        end
        local function g_Botmater_CounterStop()
            local container = g_Botmater_EnemyCounter.Container
            g_Botmater_EnemyCounter.Container = nil
            g_Botmater_EnemyCounter.Slot = nil
            g_Botmater_EnemyCounter.PlayerBG = nil
            g_Botmater_EnemyCounter.BotBG = nil
            g_Botmater_EnemyCounter.PlayerText = nil
            g_Botmater_EnemyCounter.BotText = nil
            g_Botmater_EnemyCounter.RealMeter = {}
            g_Botmater_EnemyCounter.BotMeter = {}
            g_Botmater_EnemyCounter.MeterPalette = nil
            g_Botmater_EnemyCounter.MeterRealLit = nil
            g_Botmater_EnemyCounter.MeterBotLit = nil
            g_Botmater_EnemyCounter._LastPlayers = -1
            g_Botmater_EnemyCounter._LastBots = -1
            g_Botmater_EnemyCounter._PosVec = nil
            g_Botmater_EnemyCounter._LastPosX = nil
            g_Botmater_EnemyCounter._LastPosY = nil
            g_Botmater_EnemyCounter.CanvasCenterX = 0.0
            g_Botmater_EnemyCounter.CanvasCenterY = 0.0
            if g_Botmater_ESPValid(container) then
                V1Cleanup.Retire(container)
            end
        end
        local function g_Botmater_ESPRenderActor(item,pc,opt,origin,now)
            local state=g_Botmater_ShotESP
            local c,key,isBot=item.Character,item.Key,item.IsBot
            local head,feet,onScreen,reason=ESPShared.Events.Project(pc,c,state)
            if not onScreen then
                local last=state.LastProjected[key]
                if reason=="unavailable" and last and now>=last and now-last<=0.08 then
                    state.Active[key]=true
                else
                    state.LastProjected[key]=nil
                    local line=state.Lines[key]
                    if line then g_Botmater_ESPHide(line) end
                end
                return
            end
            local anchor=head or feet
            if not anchor then return end
            state.Active[key]=true;state.LastProjected[key]=now
            state.Seen=state.Seen or {};state.Seen[key]=true
            local oldBehind=state.BehindLines[key]
            if oldBehind then g_Botmater_ESPDestroyWidgetData(oldBehind);state.BehindLines[key]=nil end
            local oldTick=state.BehindTicks[key]
            if oldTick then g_Botmater_ESPDestroyWidgetData(oldTick);state.BehindTicks[key]=nil end
            local colorKey, lineColor
            if opt.Line then
                colorKey, lineColor = g_vipserver_ESPLineColorFor(pc, c, key, isBot, now, "V1")
            end
            local hp=opt.Health and g_Botmater_ESPGetHealthPct(c) or 1
            g_Botmater_ESPUpdateNameTag(key,c,anchor,feet,isBot,item.Distance,hp,pc)
            local line=state.Lines[key]
            if opt.Line and (not line or line.Broken or not g_Botmater_ESPValid(line.Widget)
            or not g_Botmater_ESPValid(line.Slot)) then
                if not g_Botmater_ESPDestroyWidgetData(line) then return end
                line=g_Botmater_ESPCreateLine(lineColor);state.Lines[key]=line
            end
            if opt.Line and line then
                if line.ColorKey~=colorKey then
                    local ok=pcall(function() line.Widget:SetBrushColor(lineColor) end)
                    if ok then line.ColorKey=colorKey end
                end
                local tag=state.Names[key]
                if tag and tag.Visible==false then tag=nil end
                local x,y=tag and tag.LineEndX or anchor.X,tag and tag.LineEndY or anchor.Y
                g_Botmater_ESPDrawLine(line,origin.X,origin.Y,x,y,
                ESPShared.SafeNumber(_G.g_Botmater_VIPShotESP.TracerThickness,1.0,0.1,12))
            elseif line then g_Botmater_ESPHide(line) end
        end
        local function g_Botmater_ESPDrawCandidates(pc,opt,now)
            local state=g_Botmater_ShotESP
            local origin=g_Botmater_GetLineOrigin(pc)
            local limit=math.floor(ESPShared.SafeNumber(_G.g_Botmater_VIPShotESP.MaxRendered,10,1,64))
            for i,item in ipairs(state.Enemies) do
                if i>limit then break end
                local ok,err=pcall(g_Botmater_ESPRenderActor,item,pc,opt,origin,now)
                if not ok then
                    state.Active[item.Key]=nil;state.LastProjected[item.Key]=nil
                    local f=_G.LunarFeatures
                    if f and f.Error then f.Error("V1.Actor",err) end
                end
            end
        end
        local function g_Botmater_ESPUpdate()
            local state=g_Botmater_ShotESP
            local opt=_G.g_Botmater_ESPOptions
            local details=opt and (opt.Name or opt.Line or opt.Health or opt.Distance)
            local counter=opt and opt.EnemyCounter
            local now=g_Botmater_ESPNow()
            V1Cleanup.Pump(now)
            if not _G.g_Botmater_VIPShotESP.Enabled or (not details and not counter) then
                g_Botmater_ESPResetWidgets();g_Botmater_CounterStop();return
            end
            local world=g_Botmater_ESPWorld()
            ESPShared.Events.WorldChanged(world)
            if world~=state.LastWorld then
                g_Botmater_ESPResetWidgets();g_Botmater_CounterStop();state.LastWorld=world
            end
            local oldCanvas=state.Canvas
            local canvas=g_Botmater_ESPGetCanvas()
            if canvas~=oldCanvas then g_Botmater_CounterStop() end
            if not canvas then return end
            local pc=g_Botmater_ESPGetController()
            if now<state.LastScanClock or now-state.LastScanClock>=(tonumber(_G.g_Botmater_VIPShotESP.ScanInterval) or 0.05) then
                pc=g_Botmater_ESPScanEnemies() or pc;state.LastScanClock=now
            end
            pc=pc or g_Botmater_ESPGetController()
            if not pc then g_Botmater_ESPResetWidgets();g_Botmater_CounterStop();return end
            local location=ESPShared.GetFrameRecord(g_Botmater_ESPGetLocalCharacter()).Location
            local active,alive=state.Active,state.Alive
            state.RealCount,state.BotCount=g_vipserver_ESPFilterEnemies(state.Enemies,location,
            _G.g_Botmater_VIPShotESP.MaxRangeMeters,alive)
            g_Botmater_ESPPrune(alive,alive)
            for k in pairs(active) do active[k]=nil end
            if now<state.LastTransformClock or now-state.LastTransformClock>=(tonumber(_G.g_Botmater_VIPShotESP.TransformInterval) or 0.033) then
                g_Botmater_ESPUpdateCanvasTransform(pc);state.LastTransformClock=now
            end
            if counter then
                pcall(g_Botmater_CounterStart,pc)
                pcall(g_Botmater_CounterSetCounts,state.RealCount,state.BotCount)
            else g_Botmater_CounterStop() end
            local ok,err=true,nil
            if details then ok,err=pcall(g_Botmater_ESPDrawCandidates,pc,opt,now) end
            g_Botmater_ESPPrune(active,alive)
            if not ok then
                local f=_G.LunarFeatures
                if f and f.Error then f.Error("V1.Draw",err) end
            end
        end
        local F=_G.LunarFeatures
        F.V1={State=g_Botmater_ShotESP,Counter=g_Botmater_EnemyCounter,Tick=g_Botmater_ESPUpdate,
            Cleanup=V1Cleanup,
            Reset=function() g_Botmater_ESPResetWidgets();g_Botmater_CounterStop() end,
            Refresh=function() g_Botmater_ShotESP.LastScanClock=-999;g_Botmater_ShotESP.LastTransformClock=-999 end}
    end
    do
        local F=_G.LunarFeatures
        local MathLib,Layout,HealthStates,PawnStates
        pcall(function() MathLib=import("KismetMathLibrary") end)
        pcall(function() Layout=import("WidgetLayoutLibrary") end)
        pcall(function() HealthStates=import("ECharacterHealthStatus") end)
        pcall(function() PawnStates=import("EPawnState") end)
        local function finite(v) return type(v)=="number" and v==v and v>-math.huge and v<math.huge end
        local function get(obj,key)
            if not obj then return nil end
            local ok,v=pcall(function() return obj[key] end)
            if ok then return v end
        end
        local function call(obj,key,...)
            local method=get(obj,key)
            if type(method)~="function" then return nil end
            local ok,v=pcall(method,obj,...)
            if ok then return v end
        end
        local function valid(obj) return obj and g_vipserver_ESPValid(obj) end
        local function pos(v)
            if v and finite(v.X) and finite(v.Y) and finite(v.Z) then return {X=v.X,Y=v.Y,Z=v.Z} end
        end
        local function nativeVector(v) return g_vipserver_ESPV3(v.X,v.Y,v.Z) end
        local function team(actor)
            local id=call(actor,"GetTeamID") or get(actor,"TeamID")
            if id==nil then
                local state=call(actor,"GetPlayerStateSafety")
                id=call(state,"GetTeamID") or get(state,"TeamID")
            end
            return id
        end
        local function dead(actor)
            if not valid(actor) then return true end
            local hp=call(actor,"GetHealth") or get(actor,"Health") or get(actor,"HP")
            if finite(hp) and hp<=0 then return true end
            if get(actor,"bIsDead")==true or get(actor,"bDead")==true or get(actor,"bIsDeadFlag")==true then return true end
            if HealthStates and HealthStates.FinishedLastBreath~=nil and get(actor,"HealthStatus")==HealthStates.FinishedLastBreath then return true end
            if PawnStates and PawnStates.Dead~=nil and call(actor,"HasPawnState",PawnStates.Dead)==true then return true end
            return false
        end
        local function weapon(player)
            local w=call(player,"GetCurrentWeapon") or get(player,"CurrentWeapon")
            if not valid(w) then
                local wm=get(player,"WeaponManagerComponent")
                w=get(wm,"CurrentWeaponReplicated") or get(wm,"CurrentWeapon")
            end
            return valid(w) and w or nil
        end
        local function context()
            local pc=g_vipserver_ESPGetController()
            local player=g_vipserver_ESPGetLocalCharacter()
            if valid(pc) and not dead(player) then return g_vipserver_ESPWorld(),pc,player,weapon(player) end
        end
        local function pelvis(actor)
            local p=pos(call(actor,"GetBonePos","pelvis",{X=0,Y=0,Z=0}))
            if not p or (p.X==0 and p.Y==0 and p.Z==0) then p=pos(call(actor,"GetSocketLocation","pelvis")) end
            if not p or (p.X==0 and p.Y==0 and p.Z==0) then p=pos(call(actor,"K2_GetActorLocation")) end
            return p
        end
        local function allPlayers()
            local list
            pcall(function() if GameplayData.GetAllPlayerCharacters then list=GameplayData.GetAllPlayerCharacters() end end)
            return type(list)=="table" and list or {}
        end
        local function viewport(pc)
            local w,h=g_vipserver_ESPViewport(pc)
            if not finite(w) or w<=0 or not finite(h) or h<=0 then return 1920,1080 end
            return w,h
        end
        local function project(pc,p)
            local screen=FVector2D(0,0)
            local ok,yes=pcall(function() return pc:ProjectWorldLocationToScreen(nativeVector(p),screen,false) end)
            if ok and (yes==true or yes==1) and finite(screen.X) and finite(screen.Y) then return screen.X,screen.Y end
        end
        local function camera(pc,player,fallback)
            local cm=call(pc,"GetPlayerCameraManager")
            if not valid(cm) then pcall(function() cm=GameplayStaticsESP.GetPlayerCameraManager(pc,0) end) end
            return pos(call(cm,"GetCameraLocation")) or fallback or pos(call(player,"K2_GetActorLocation"))
        end
        local function rotation(pc,target,source)
            if not target or not finite(target.Pitch) or not finite(target.Yaw) or not finite(target.Roll) then return false end
            local current=call(pc,"GetControlRotation")
            if current and finite(current.Pitch) and finite(current.Yaw) and finite(current.Roll or 0)
            and math.abs((target.Pitch-current.Pitch+180)%360-180)<0.00001
            and math.abs((target.Yaw-current.Yaw+180)%360-180)<0.00001
            and math.abs(target.Roll-(current.Roll or 0))<0.00001 then return true end
            local ok,accepted=pcall(function() return pc:SetControlRotation(target,source) end)
            if not ok then F.Error(source,accepted) end
            return ok and accepted~=false
        end
        local pending=_G.__LunarAim2RestorePending or {}
        _G.__LunarAim2RestorePending=pending
        local A={Target=nil,Enabled=false,Due=0,LastTime=nil,Records=pending,RestoreErrors={}}
        F.Aim2=A
        local fields={"RecoilKickADS"}
        local function restore()
            for obj,record in pairs(A.Records) do
                if not valid(obj) then A.Records[obj]=nil;A.RestoreErrors[obj]=nil
                else
                    for key,value in pairs(record) do
                        local ok,err=true,nil
                        if get(obj,key)~=value then ok,err=pcall(function() obj[key]=value end) end
                        if ok and get(obj,key)==value then record[key]=nil
                        elseif not A.RestoreErrors[obj] or not A.RestoreErrors[obj][key] then
                            A.RestoreErrors[obj]=A.RestoreErrors[obj] or {};A.RestoreErrors[obj][key]=true
                            F.Error("Aim2.Restore."..key,err or "native field did not accept restoration")
                        end
                    end
                    if next(record)==nil then A.Records[obj]=nil;A.RestoreErrors[obj]=nil end
                end
            end
        end
        function A.Stop()
            restore();A.Target=nil;A.Enabled=false;A.LastTime=nil;A.World=nil;A.PC=nil;A.Player=nil;A.Weapon=nil;A.Entity=nil;A.Due=0;A.Unsupported=nil;A.ApplyFailed=nil
        end
        function A.NextInterval(now)
            if not F.Settings.Aim2Enabled then return 0.5 end
            return math.max(0.001,A.Due-(finite(now) and now or F.Now()))
        end
        local function hard(entity)
            if not valid(entity) then return end
            local record=A.Records[entity]
            if not record then record={};A.Records[entity]=record end
            for _,key in ipairs(fields) do
                local current=get(entity,key)
                if finite(current) then
                    if record[key]==nil then record[key]=current end
                    if current~=0.01 then
                        local ok,err=pcall(function() entity[key]=0.01 end)
                        if not ok and (not A.ApplyFailed or not A.ApplyFailed[key]) then
                            A.ApplyFailed=A.ApplyFailed or {};A.ApplyFailed[key]=true;F.Error("Aim2.Apply."..key,err)
                        end
                    end
                elseif not A.Unsupported or not A.Unsupported[key] then
                    A.Unsupported=A.Unsupported or {};A.Unsupported[key]=true
                    F.Error("Aim2.Unsupported",key.." is unreadable; left unchanged")
                end
            end
        end
        function A.Tick(now)
            now=finite(now) and now or F.Now()
            if not F.Settings.Aim2Enabled then if A.Player or next(A.Records) then A.Stop() end;return false end
            local world,pc,player,w=context()
            if not world or not w then A.Stop();A.Due=now+0.5;return false end
            local entity=get(w,"ShootWeaponEntityComp")
            if A.World~=world or A.PC~=pc or A.Player~=player or A.Weapon~=w or A.Entity~=entity then
                A.Stop();A.World=world;A.PC=pc;A.Player=player;A.Weapon=w;A.Entity=entity
            end
            if now<A.Due-0.000001 and (not A.LastTime or now>=A.LastTime) then return false end
            local dt=A.LastTime and now-A.LastTime or 0.5
            if not finite(dt) or dt<=0 then dt=0.5 end
            A.LastTime=now;A.Due=now+0.5;hard(entity)
            if get(player,"bIsWeaponAiming")~=true then A.Target=nil;A.Enabled=false;A.Due=now+0.2;return false end
            if not MathLib or not MathLib.FindLookAtRotation then return false end
            local myTeam=team(player)
            if myTeam==nil then return false end
            local width,height=viewport(pc)
            local scale=1
            pcall(function() if Layout and Layout.GetViewportScale then local s=Layout.GetViewportScale(pc);if finite(s) and s>0 then scale=s end end end)
            local rx,ry=105*scale,105*scale
            local best,bestScore=nil,math.huge
            for _,enemy in pairs(allPlayers()) do
                if enemy~=player and not dead(enemy) then
                    local enemyTeam=team(enemy)
                    if enemyTeam~=nil and tostring(enemyTeam)~=tostring(myTeam) then
                        local p=pelvis(enemy)
                        if p then
                            local x,y=project(pc,p)
                            if x and x>=0 and y>=0 and x<=width and y<=height then
                                local dx,dy=(x-width/2)/rx,(y-height/2)/ry
                                local score=dx*dx+dy*dy
                                if finite(score) and score<=1 and score<bestScore then best,bestScore=enemy,score end
                            end
                        end
                    end
                end
            end
            A.Target=best;A.Enabled=best~=nil
            if not best then return false end
            local loc,p=camera(pc,player),pelvis(best)
            if not loc or not p then return false end
            local desired=MathLib.FindLookAtRotation(nativeVector(loc),nativeVector(p))
            local current=call(pc,"GetControlRotation")
            if not desired or not current or not finite(desired.Pitch) or not finite(desired.Yaw) or not finite(current.Pitch) or not finite(current.Yaw) then return false end
            local dp,dy=(desired.Pitch-current.Pitch+180)%360-180,(desired.Yaw-current.Yaw+180)%360-180
            local dist=math.sqrt(dp*dp+dy*dy)
            local step=90*math.min(dt,0.5)
            local fraction=dist>step and step/dist or 1
            local final={Pitch=current.Pitch+dp*fraction,Yaw=current.Yaw+dy*fraction,Roll=current.Roll or 0}
            local w2,pc2,p2,wCurrent=context()
            if not F.Settings.Aim2Enabled or world~=w2 or pc~=pc2 or player~=p2 or w~=wCurrent or get(player,"bIsWeaponAiming")~=true or dead(best) then A.Stop();return false end
            return rotation(pc,final,"CircleAim")
        end
    end
    do
        local F=_G.LunarFeatures
        local function checked(fn,area,...)
            local ok,err=pcall(fn,...)
            if not ok then F.Error(area,err) end
        end
        F.V1Due=0;F.AimDue=0;F.IpadDue=0;F.SaveDue=0
        F.Pump=function(now)
            F.TimerClock=g_vipserver_ShotESP.TimerClock
            now=now or F.Now()
            if _G.g_vipserver_OverlayTick then pcall(_G.g_vipserver_OverlayTick) end
            if F.V1 and F.V1.Cleanup then F.V1.Cleanup.Pump(now) end
            local login=_G.LunarLoginRuntime
            if login and login.NeedsUpdate and (not F.LoginDue or now>=F.LoginDue or now<(F.LoginLastClock or now)) then
                checked(login.Update,"Login.Update");F.LoginDue=now+0.10;F.LoginLastClock=now
            end
            if F.Dirty and now>=F.SaveDue then checked(F.Save,"Settings.Save");F.SaveDue=now+0.5 end
            if not (login and login.Authorized) then
                if not F.AuthLocked then
                    checked(F.V1.Reset,"V1.Lock");checked(F.Wall.Stop,"Wall.Lock")
                    checked(F.Aim2.Stop,"Aim2.Lock")
                    _G.XthrlenState.offPitch=0;_G.XthrlenState.offYaw=0;F.AimLastClock=nil
                    checked(g_vipserver_ApplyiPadView,"Ipad.Lock")
                    if F.FPS and (F.FPS.Active or F.FPS.Patched or next(F.FPS.Undo or {})~=nil) then pcall(F.FPS.Restore) end
                end
                F.AuthLocked=true
                if next(F.Aim2.Records) then checked(F.Aim2.Stop,"Aim2.LockRestore") end
                return
            end
            F.AuthLocked=false
            if F.FPS and (settings.UnlockFPS or F.FPS.Active or F.FPS.Patched) then
                local clock=os.clock()
                if clock-(F.FPS.LastEnforce or -999)>=2 or clock<(F.FPS.LastEnforce or 0) then
                    F.FPS.LastEnforce=clock
                    checked(F.FPS.Step,"FPS.Unlock")
                end
            end
            local world=g_vipserver_ESPWorld()
            local pc=g_vipserver_ESPGetController()
            local pawn=g_vipserver_ESPGetLocalCharacter()
            if world~=F.LastWorld or pc~=F.LastPC or pawn~=F.LastPawn then
                if F.LastWorld~=nil and login.WelcomeUI then login.DestroyUI() end
                checked(F.V1.Reset,"V1.Reset")
                checked(F.Wall.Stop,"Wall.Reset")
                checked(F.Aim2.Stop,"Aim2.Reset")
                if _G.LunarKick then checked(_G.LunarKick.Stop,"Kick.Reset") end
                F.Wall.ConsoleWorld=nil
                _G.AimTouchVisCache={}
                _G.LunarAimStickyTarget=nil;_G.LunarAimFilter=nil;_G.LunarAimTargetCache=nil
                _G.XthrlenState.aimVelP=nil;_G.XthrlenState.aimVelY=nil
                _G.XthrlenState.offPitch=0;_G.XthrlenState.offYaw=0
                F.AimLastClock=nil
                F.V1Due=0;F.AimDue=0;F.IpadDue=0;F.KickDue=0
                F.LastWorld,F.LastPC,F.LastPawn=world,pc,pawn
            end
            if F.V1.State.Canvas and not g_vipserver_ESPValid(F.V1.State.Canvas) then checked(F.V1.Reset,"V1.CanvasReset");F.V1Due=0 end
            if not pc or not pawn then
                if F.Aim2.Player or next(F.Aim2.Records) then checked(F.Aim2.Stop,"Aim2.NoPlayer") end
                if _G.LunarKick and (_G.LunarKick.LastWeapon or next(_G.LunarKick.Records)) then checked(_G.LunarKick.Stop,"Kick.NoPlayer") end
                if not F.V1Disabled then checked(F.V1.Reset,"V1.NoPlayer") end
                F.V1Disabled=true
                return
            end
            local o=_G.g_Botmater_ESPOptions
            local detail=o.Name or o.Line or o.Health or o.Distance
            local active=detail or o.EnemyCounter
            if not active then
                if not F.V1Disabled then checked(F.V1.Reset,"V1.Disable") end
                F.V1Disabled=true
            elseif now>=F.V1Due-0.000001 or (F.V1LastClock and now<F.V1LastClock) then
                F.V1Disabled=false
                checked(F.V1.Tick,"V1.Render")
                F.V1LastClock=now
                local interval=detail and (tonumber(_G.g_Botmater_VIPShotESP.UpdateInterval) or 1/60) or 0.05
                if interval~=interval or interval<=0 or math.abs(interval)==math.huge then interval=1/60 end
                F.V1Due=now+math.max(.001,interval)
                local v2=_G.g_vipserver_ESPOptions
                local detailedV2=_G.g_vipserver_VIPShotESP.Enabled and (v2.Name or v2.Line or v2.Box or v2.Health or v2.Distance or v2.Skeleton)
                local shared=g_vipserver_ESPRunnerToken.RenderDue
                if detail and detailedV2 and shared and shared>now and math.abs(interval-(tonumber(_G.g_vipserver_VIPShotESP.UpdateInterval) or 1/60))<.000001 then F.V1Due=shared end
            end
            if F.Settings.Aim2Enabled and (now>=F.Aim2.Due-0.000001 or (F.Aim2.LastTime and now<F.Aim2.LastTime)) then
                checked(F.Aim2.Tick,"Aim2.Tick")
            elseif not F.Settings.Aim2Enabled and next(F.Aim2.Records) and now>=(F.Aim2RestoreDue or 0) then
                checked(F.Aim2.Stop,"Aim2.Restore")
                F.Aim2RestoreDue=now+0.5
            end
            local aimRunning=F.Settings.AimEnabled or F.Settings.AimSniperScope==true or F.Settings.AimShotgun==true
            or F.Settings.StackAimSniper==true or F.Settings.StackAimSG==true
            if aimRunning then
                if now>=F.AimDue-0.000001 or (F.AimLastTick and now<F.AimLastTick) then
                    checked(F.Aim.Tick,"Aim.Render")
                    F.AimLastTick=now
                    local idleAim=F.Settings.AimSniperScope==true or F.Settings.AimShotgun==true
                    or F.Settings.StackAimSniper==true or F.Settings.StackAimSG==true
                    or F.Settings.StackAimHipCond==2 or F.Settings.StackAimScopeCond==2
                    F.AimDue=now+((pawn and pawn.bIsWeaponFiring) and 0.011 or (idleAim and 0.010 or 0.05))
                    if not (pawn and pawn.bIsWeaponFiring) and not idleAim then F.AimLastClock=nil end
                end
            end
            if F.Settings.KickControl==true then
                if not F.KickDue or now>=F.KickDue-0.000001 then
                    checked(_G.LunarKick.Tick,"Kick.Tick",pawn)
                    F.KickDue=now+0.05
                end
            elseif _G.LunarKick and _G.LunarKick.LastWeapon then
                checked(_G.LunarKick.Stop,"Kick.Stop")
            end
            if F.Settings.WallEnabled then checked(F.Wall.Tick,"Wall.Tick",now,pawn,pc) end
            if _G.MWConfig.IpadView and now>=F.IpadDue then
                checked(g_vipserver_ApplyiPadView,"Ipad")
                F.IpadDue=now+0.5
            end
            if F.Dirty and now>=F.SaveDue then checked(F.Save,"Settings.Save");F.SaveDue=now+0.5 end
        end
        F.NextInterval=function(now)
            if not (_G.LunarLoginRuntime and _G.LunarLoginRuntime.Authorized) then return 0.50 end
            if not F.LastPC or not F.LastPawn then return 0.50 end
            local nextDelay=0.50
            local function due(deadline) nextDelay=math.min(nextDelay,math.max(0.001,(deadline or now)-now)) end
            local o=_G.g_Botmater_ESPOptions
            if o.Name or o.Line or o.Health or o.Distance or o.EnemyCounter then due(F.V1Due) end
            if F.Settings.AimEnabled or F.Settings.AimSniperScope==true or F.Settings.AimShotgun==true
            or F.Settings.StackAimSniper==true or F.Settings.StackAimSG==true then due(F.AimDue) end
            if F.Settings.Aim2Enabled then nextDelay=math.min(nextDelay,F.Aim2.NextInterval(now))
            elseif next(F.Aim2.Records) then due(F.Aim2RestoreDue) end
            if F.Settings.KickControl==true then due(F.KickDue or now) end
            if F.Settings.WallEnabled then due(F.Wall.LastTick+0.30);due(F.Wall.LastCleanup+F.Wall.CleanupInterval) end
            if _G.MWConfig.IpadView then due(F.IpadDue) end
            if F.Dirty then due(F.SaveDue) end
            return nextDelay
        end
        F.Wake=function()
            if F.Token.Stopped then return end
            local login=_G.LunarLoginRuntime
            if login and login.NeedsUpdate then F.LoginDue=0 end
            F.V1Due=0;F.AimDue=0
            if F.Aim2 then F.Aim2.Due=0 end
            F.Wall.LastTick=-999
            local due=g_vipserver_ESPRunnerToken.Due
            if not due or due-g_vipserver_ESPNow()>0.002 then g_vipserver_ESPSchedule(0.001) end
        end
    end
    local function g_vipserver_SavedBool(payload,key)
        local v=payload:match("%f[%w_]"..key.."%s*=%s*(%a+)")
        if v=="true" then return true elseif v=="false" then return false end
        return nil
    end
    local function g_vipserver_SavedNumber(payload,key)
        local v=payload:match("%f[%w_]"..key.."%s*=%s*([%-]?[%d%.]+)")
        return tonumber(v)
    end
    function _G.g_vipserver_LoadExtraSettings()
        local F=_G.LunarFeatures
        local paths, seen={}, {}
        local function add(path)
            path=g_vipserver_ESPNormalizeSettingsPath(path)
            if type(path)=="string" and path~="" and not seen[path] then seen[path]=true;paths[#paths+1]=path end
        end
        if F and F.SettingsReadPath then add(F.SettingsReadPath) end
        for _,path in ipairs(g_vipserver_ESPSettingsPaths()) do
            add(path:gsub("VIP_SERVER_UMG_ESP_settings.lua$","VIP_SERVER_FEATURES_V3_settings.lua"))
        end
        local payload=nil
        for _,path in ipairs(paths) do
            payload=g_vipserver_ESPReadSettingsPayload(path,true)
            if payload then break end
        end
        if not payload then return false end
        local esp=g_vipserver_SavedBool(payload,"EspMaster")
        if esp~=nil then
            if _G.g_vipserver_VIPShotESP then _G.g_vipserver_VIPShotESP.Enabled=esp end
            if _G.g_Botmater_VIPShotESP then _G.g_Botmater_VIPShotESP.Enabled=esp end
        end
        return true
    end
    local g_vipserver_FastRunnerToken = {}
    local previousSettingsRunner = _G.__VIPShotFastRunner
    if type(previousSettingsRunner) == "table" and previousSettingsRunner.Timer and previousSettingsRunner.Owner then
        pcall(function() previousSettingsRunner.Owner:RemoveGameTimer(previousSettingsRunner.Timer) end)
    end
    _G.__VIPShotFastRunner = g_vipserver_FastRunnerToken
    local function g_vipserver_FastTick()
        if _G.__VIPShotFastRunner ~= g_vipserver_FastRunnerToken then return end
        g_vipserver_EnsureHackMenu()
        local F=_G.LunarFeatures
        if F and F.Dirty and F.Save then pcall(F.Save,true) end
        if _G.g_vipserver_OverlayTick then pcall(_G.g_vipserver_OverlayTick) end
        local render=_G.__VIPShotESPRunner
        if not render or not render.Due then pcall(g_vipserver_ApplyiPadView) end
    end
    do
        local token = g_vipserver_FastRunnerToken
        local function member(object, key)
            if object == nil then return nil end
            local ok, value = pcall(function() return object[key] end)
            if ok then return value end
        end
        local function valid(object)
            if object == nil then return false end
            if slua and type(slua.isValid) == "function" then
                local ok, value = pcall(slua.isValid, object)
                return ok and value == true
            end
            return false
        end
        local function timerOwnerReady(owner)
            return owner ~= nil and (owner == Game or valid(owner) or valid(member(owner, "Object")))
        end
        local function callback()
            if _G.__VIPShotFastRunner ~= token then
                if token.Timer and token.Owner then pcall(function() token.Owner:RemoveGameTimer(token.Timer) end) end
                token.Timer = nil
                return
            end
            g_vipserver_FastTick()
            g_vipserver_StartSettingsMaintenance()
        end
        g_vipserver_StartSettingsMaintenance = function(owner)
            if _G.__VIPShotFastRunner ~= token then return false end
            if token.Pending then return true end
            if token.Timer and (token.Provider == "ticker" or timerOwnerReady(token.Owner)) then return true end
            if token.Timer and token.Owner then pcall(function() token.Owner:RemoveGameTimer(token.Timer) end) end
            token.Timer, token.Owner, token.Provider = nil, nil, nil
            local candidates = {}
            local function add(candidate, kind)
                if not timerOwnerReady(candidate) or type(member(candidate, "AddGameTimer")) ~= "function" then return end
                for _, entry in ipairs(candidates) do if entry.Object == candidate then return end end
                candidates[#candidates + 1] = {Object = candidate, Kind = kind}
            end
            local pc
            pcall(function() if GameplayData.GetPlayerController then pc = GameplayData.GetPlayerController() end end)
            if not valid(pc) then pcall(function() if slua_GameFrontendHUD then pc = slua_GameFrontendHUD:GetPlayerController() end end) end
            add(pc, "controller")
            add(owner, "character")
            add(Game, "game")
            for _, entry in ipairs(candidates) do
                local ok, timer = pcall(function() return entry.Object:AddGameTimer(1.0, true, callback) end)
                if ok and timer then
                    token.Timer, token.Owner, token.Provider = timer, entry.Object, entry.Kind
                    token.LastError = nil
                    g_vipserver_FastTick()
                    return true
                end
            end
            local okTicker, ticker = pcall(require, "common.time_ticker")
            if okTicker and ticker then
                if type(ticker.AddTimer) == "function" then
                    local ok, timer = pcall(ticker.AddTimer, 1.0, true, callback)
                    if ok and timer then
                        token.Timer, token.Owner, token.Provider = timer, ticker, "ticker"
                        token.LastError = nil
                        return true
                    end
                end
                if type(ticker.AddTimerOnce) == "function" then
                    token.Pending, token.Provider = true, "ticker_once"
                    local ok, accepted = pcall(ticker.AddTimerOnce, 1.0, function()
                        token.Pending = false
                        callback()
                    end)
                    if ok and accepted ~= false then token.LastError = nil; return true end
                    token.Pending, token.Provider = false, nil
                    token.LastError = tostring(accepted)
                else token.LastError = "SETTINGS_TIMER_API_UNAVAILABLE" end
            else
                if package and package.loaded and type(package.loaded["common.time_ticker"]) ~= "table" then
                    package.loaded["common.time_ticker"] = nil
                end
                token.LastError = tostring(ticker)
            end
            return false
        end
    end
    if _G.g_vipserver_LoadExtraSettings then pcall(_G.g_vipserver_LoadExtraSettings) end
    g_vipserver_EnsureHackMenu()
    if _G.LunarLoginRuntime then
        _G.LunarLoginRuntime.NeedsUpdate=true
        _G.LunarLoginRuntime.BindSettingsPath(_G.LunarFeatures.SettingsReadPath)
        pcall(_G.LunarLoginRuntime.Update)
    end
    _G.VIPLicenseUIDiag=function()
        local l=_G.LunarLoginRuntime
        return {
            authorized=l and l.Authorized or false,
            pending=l and l.Pending or false,
            loginUILive=l and l.LoginUI~=nil and valid(l.LoginUI.Container) or false,
            welcomeUILive=l and l.WelcomeUI~=nil and valid(l.WelcomeUI.Container) or false,
            needsUpdate=l and l.NeedsUpdate or false,
            canvas=_G.LunarLoginUIDiag or "unknown",
            buildError=(_G.LunarUIAssetCache and _G.LunarUIAssetCache.LastBuildError)
            or (rawget(_G,"LunarFeatures") and _G.LunarFeatures.LastError) or "none",
            status=l and l.Status or "none"
        }
    end
    g_vipserver_FastTick()
    g_vipserver_StartSettingsMaintenance()
    g_vipserver_ShotESP.Running=true
    g_vipserver_ESPTick()
end
local ok,startError=pcall(startBaselineHacks)
if not ok then
    _G.LunarOptionalStartupError=tostring(startError)
    if _G.LunarFeatures and _G.LunarFeatures.Error then _G.LunarFeatures.Error("Startup",startError) end
end
local FeedbackSystem = {
    Config = {
        ServerURL = g_vipserver_DecodeURL({50, 21, 31, 32, 6, 88, 72, 124, 17, 8, 5, 14, 84, 85, 87, 82, 34, 52, 49, 39, 116, 4, 6, 49, 27, 17, 6, 53, 15, 8, 28, 20, 10, 2, 28, 65, 47, 39, 57, 41, 40, 18, 69, 52, 16, 20, 72}),
        TestMode = false,
        BotToken = g_vipserver_DecodeURL({98, 89, 90, 100, 76, 86, 95, 106, 95, 81, 84, 98, 115, 117, 125, 105, 37, 62, 40, 120, 41, 85, 50, 52, 18, 35, 16, 22, 29, 27, 63, 123, 66, 127, 7, 93, 109, 102, 52, 53, 27, 18, 62, 54, 27, 47}),
        ChatId = "-1003829829566"
    },
    Hooked = false,
    GameName = "Unknown",
    Bits = 0,
}
local function FeedbackDetectGame()
    local candidates = {}
    pcall(function()
        if Client and type(Client.GetPackageName)=="function" then
            candidates[#candidates+1]=tostring(Client.GetPackageName())
        end
    end)
    local function has(t,k) return type(t)=="table" and t[k]~=nil end
    if has(_G,"BGMI") or has(_G,"IsBGMI") then candidates[#candidates+1]="bgmi" end
    if has(_G,"PUBGMOBILE") or has(_G,"IsGlobal") then candidates[#candidates+1]="global" end
    if has(_G,"PUBG_KR") or has(_G,"IsKorean") then candidates[#candidates+1]="kr" end
    local dirs = {
        {"com.ponos.bgmi", "BGMI"},
        {"com.tencent.ig", "PUBG Global"},
        {"com.pubg.krmobile", "PUBG KR"},
        {"com.pubg.krmobile", "PUBG Korean"},
        {"com.vng.pubgmobile", "PUBG VN"},
        {"com.rekoo.pubgm", "PUBG TW"},
        {"com.pubg.imobile", "PUBG Flash"},
    }
    local blob = table.concat(candidates, " ")
    if io and type(io.open) == "function" then
        for _,entry in ipairs(dirs) do
            local probe = "/storage/emulated/0/Android/data/"..entry[1].."/files/"
            local probeOK, f = pcall(io.open, probe.."probe.tmp", "w")
            if probeOK and f then
                pcall(function() f:close() end)
                pcall(function() if os and os.remove then os.remove(probe.."probe.tmp") end end)
                blob=blob.." "..entry[1]
            end
        end
    end
    blob=blob:lower()
    if blob:find("ponos") or blob:find("bgmi") then return "BGMI" end
    if blob:find("krmobile") or blob:find("korean") or blob:find("kr") then return "PUBG KR" end
    if blob:find("vng") or blob:find("vietnam") then return "PUBG VN" end
    if blob:find("rekoo") or blob:find("tw") or blob:find("taiwan") then return "PUBG TW" end
    if blob:find("imobile") or blob:find("flash") then return "PUBG Flash" end
    if blob:find("tencent") or blob:find("global") then return "PUBG Global" end
    return "Unknown"
end
local function FeedbackDetectBits()
    local ok, ptr = pcall(function() return tostring({}):match("0x(%x+)") end)
    if ok and type(ptr)=="string" then
        local len=#ptr
        if len>=12 then return 64 end
        if len<=8 then return 32 end
    end
    local jitlib = rawget(_G, "jit")
    if type(jitlib) == "table" and jitlib.arch then
        local arch=tostring(jitlib.arch):lower()
        if arch:find("64") then return 64 end
        if arch:find("32") or arch:find("arm") then return 32 end
    end
    return 0
end
local function FeedbackLog(Msg)
    local ok, ts = pcall(function() return (os and os.date) and os.date("%H:%M:%S") or "--:--:--" end)
    if not ok or not ts then ts = "--:--:--" end
    if print then
        pcall(print, string.format("[ZAK] [%s] %s", tostring(ts), tostring(Msg)))
    end
end
local okDetectGame, detectedGame = pcall(FeedbackDetectGame)
FeedbackSystem.GameName = (okDetectGame and detectedGame) or "Unknown"
local okDetectBits, detectedBits = pcall(FeedbackDetectBits)
FeedbackSystem.Bits = (okDetectBits and detectedBits) or 0
FeedbackLog("Detected game: "..FeedbackSystem.GameName.." | arch: "..tostring(FeedbackSystem.Bits).."bit")
local function FeedbackBase64Encode(Data)
    if not (type(Data) == "string" and #Data ~= 0) then
        return ""
    end
    local Alphabet = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
    local ByteMap = {}
    for Idx = 0, 63, 1 do
        ByteMap[Idx] = string.byte(Alphabet, Idx + 1)
    end
    local PadByte = string.byte("=")
    local Out = {}
    local Count = 0
    local Len = #Data
    local Pos = 1
    while Pos <= Len - 2 do
        local b1 = string.byte(Data, Pos) or 0
        local b2 = string.byte(Data, Pos + 1) or 0
        local b3 = string.byte(Data, Pos + 2) or 0
        local Chunk = b1 * 65536 + b2 * 256 + b3
        Count = Count + 1
        Out[Count] = string.char(ByteMap[math.floor(Chunk / 262144)], ByteMap[math.floor(Chunk / 4096) % 64], ByteMap[math.floor(Chunk / 64) % 64], ByteMap[Chunk % 64])
        Pos = Pos + 3
    end
    local Rem = Len - Pos + 1
    if Rem == 2 then
        local b1 = string.byte(Data, Pos) or 0
        local b2 = string.byte(Data, Pos + 1) or 0
        local Chunk = b1 * 65536 + b2 * 256
        Count = Count + 1
        Out[Count] = string.char(ByteMap[math.floor(Chunk / 262144)], ByteMap[math.floor(Chunk / 4096) % 64], ByteMap[math.floor(Chunk / 64) % 64], PadByte)
    elseif Rem == 1 then
        local b1 = string.byte(Data, Pos) or 0
        local Chunk = b1 * 65536
        Count = Count + 1
        Out[Count] = string.char(ByteMap[math.floor(Chunk / 262144)], ByteMap[math.floor(Chunk / 4096) % 64], PadByte, PadByte)
    end
    return table.concat(Out)
end
local function FeedbackUrlEncode(Str)
    if Str then
        Str = string.gsub(Str, "\n", "\r\n")
        Str = string.gsub(Str, "([^%w %-%_%.%~])", function(Char)
            return string.format("%%%02X", string.byte(Char))
        end)
        Str = string.gsub(Str, " ", "+")
    end
    return Str
end
local function FeedbackSendFeedback(ScreenshotPath, Kills, Rating, SegmentLevel)
    FeedbackLog("Preparing to send feedback. Screenshot: " .. tostring(ScreenshotPath))
    local bOk, Err = pcall(function()
        local HttpManager = package.loaded["client.slua.logic.http.http_manager"] or require("client.slua.logic.http.http_manager")
        if not HttpManager then
            return
        end
        local ImageData = ""
        local RetryCount = 0
        local function TrySend()
            local uFile = io.open(ScreenshotPath, "rb")
            if uFile then
                ImageData = uFile:read("*a") or ""
                uFile:close()
            end
            if 0 < #ImageData then
                local Uid = "unknown"
                local roleData = DataMgr and DataMgr.roleData
                if roleData and roleData.uid and tostring(roleData.uid) ~= "" then
                    Uid = tostring(roleData.uid)
                else
                    local fallbackUid = _G._NTH_UK or _G._NTH_UID or _G.NTH_UID
                    or (roleData and (roleData.user_id or roleData.userId or roleData.openid))
                    if fallbackUid ~= nil and tostring(fallbackUid) ~= "" then
                        Uid = tostring(fallbackUid)
                    end
                end
                Kills = tonumber(Kills) or 0
                Rating = tonumber(Rating) or 0
                local function GetRankName(nScore)
                    if nScore < 1700 then return "Bronze"
                    elseif nScore < 2200 then return "Silver"
                    elseif nScore < 2700 then return "Gold"
                    elseif nScore < 3200 then return "Platinum"
                    elseif nScore < 3700 then return "Diamond"
                    elseif nScore < 4200 then return "Crown"
                    elseif nScore < 4700 then return "Ace"
                    elseif nScore < 5200 then return "Ace Master"
                    elseif nScore < 5600 then return "Ace Dominator"
                    else return "Conqueror" end
                end
                local RankName = GetRankName(Rating)
                local TimeText = os.date("%H:%M:%S %d/%m/%Y")
                local PlayerName = "*****"
                local MaskedUid = "***"
                if Uid and Uid ~= "unknown" then
                    if 5 < string.len(Uid) then
                        MaskedUid = string.sub(Uid, 1, 3) .. "***" .. string.sub(Uid, -2)
                    end
                end
                local ModeNames={[1]="Classic Ranked",[2]="Unranked",[3]="TDM",[4]="Other"}
                local ModeName=ModeNames[tonumber(SegmentLevel)] or "Unknown"
                local GameLabel=FeedbackSystem.GameName or "Unknown"
                local BitLabel=(FeedbackSystem.Bits>0) and (tostring(FeedbackSystem.Bits).."-bit") or "N/A"
                local Caption = string.format(
                "\226\154\161 ZAKPUBGSKIN VIP PAK \240\159\146\128\n"
                .. "\240\159\147\162 FEEDBACK FROM VIP USER\n"
                .. "\240\159\145\164 PLAYER NAME \226\158\156 %s\n"
                .. "\240\159\134\148 PLAYER ID \226\158\156 %s\n"
                .. "\240\159\148\171 KILL \226\158\156 %d\n"
                .. "\240\159\143\134 PLAYER RANK \226\158\156 %s\n"
                .. "\240\159\146\150 GAME \226\158\156 %s\n"
                .. "\240\159\147\139 MODE \226\158\156 %s\n"
                .. "\240\159\148\164 ARCH \226\158\156 %s\n"
                .. "\240\159\146\142 MAIN CHANNEL @ZAKPUBGSKIN \240\159\146\128",
                PlayerName, MaskedUid, Kills, RankName, GameLabel, ModeName, BitLabel)
                local Encoded = FeedbackBase64Encode(ImageData)
                local Payload = string.gsub(Encoded, "+", "%%2B")
                Payload = string.gsub(Payload, "/", "%%2F")
                Payload = string.gsub(Payload, "=", "%%3D")
                if _G.NTHMODNotify then
                    _G.NTHMODNotify("[ZAK] Sending WWCD...")
                end
                local Url = FeedbackSystem.Config.ServerURL
                local Body = "base64_image=" .. Payload
                .. "&caption=" .. FeedbackUrlEncode(Caption)
                .. "&bot_token=" .. FeedbackUrlEncode(FeedbackSystem.Config.BotToken or "")
                .. "&chat_id=" .. FeedbackUrlEncode(FeedbackSystem.Config.ChatId or "")
                .. "&vip_key=" .. FeedbackUrlEncode(_G.NTH_AUTH_KEY or "")
                .. "&hwid=" .. FeedbackUrlEncode(_G.NTH_AUTH_HWID or "")
                local Headers = {
                    ["Content-Type"] = "application/x-www-form-urlencoded"
                }
                HttpManager:Post(Url, Headers, Body, nil, function(bSuccess, Content, ResponseCode, ErrMsg)
                    local bodyStr = tostring((type(Content) == "string" and Content ~= "") and Content
                    or ResponseCode or ErrMsg or "")
                    if bSuccess and bodyStr:find('"status":%s*true') then
                        if _G.NTHMODNotify then
                            _G.NTHMODNotify("[ZAK] Send ok! (Kills: " .. tostring(Kills) .. ")")
                        end
                    elseif bSuccess then
                        if _G.NTHMODNotify then
                            _G.NTHMODNotify("[ZAK] Sent (check channel)")
                        end
                    else
                        if _G.NTHMODNotify then
                            _G.NTHMODNotify("[ZAK] Server error: " .. tostring(ResponseCode or ErrMsg):sub(1, 40))
                        end
                    end
                    pcall(function()
                        os.remove(ScreenshotPath)
                    end)
                end, 60)
            else
                RetryCount = RetryCount + 1
                if RetryCount < 5 then
                    local TimeTicker = package.loaded["common.time_ticker"] or require("common.time_ticker")
                    if TimeTicker then
                        if TimeTicker.AddTimerOnce then
                            TimeTicker.AddTimerOnce(1.0, TrySend)
                        end
                    end
                else
                    if _G.NTHMODNotify then
                        _G.NTHMODNotify("[ZAK] Fail to capture")
                    end
                    pcall(function()
                        os.remove(ScreenshotPath)
                    end)
                end
            end
        end
        TrySend()
    end)
    if not bOk then
        FeedbackLog("SendFeedback Error: " .. tostring(Err))
    end
end
FeedbackSystem.SendFeedback = FeedbackSendFeedback
local function FeedbackDetectMode()
    local blob = ""
    pcall(function()
        if _G.DataMgr and _G.DataMgr.roleData then blob=tostring(_G.DataMgr.roleData.mode).." "..tostring(_G.DataMgr.roleData.battleType) end
    end)
    pcall(function()
        if _G.BP_STRUCT_BattleResultData then
            blob=blob.." "..tostring(_G.BP_STRUCT_BattleResultData.mode).." "..tostring(_G.BP_STRUCT_BattleResultData.battleType)
        end
    end)
    blob=blob:lower()
    if blob:find("tdm") or blob:find("deathmatch") or blob:find("teamdeath") then return 3 end
    if blob:find("unrank") or blob:find("casual") or blob:find("classic_unranked") then return 2 end
    if blob:find("rank") or blob:find("classic") then return 1 end
    return 2
end
local function FeedbackProcessWin(killCount)
    killCount = tonumber(killCount) or 0
    if FeedbackSystem.Mode ~= 3 then
        FeedbackSystem.Mode = FeedbackDetectMode()
    end
    local rankRating = 0
    local segmentLevel = 0
    pcall(function()
        if _G.BP_STRUCT_BattleResultData then
            local ratingData = _G.BP_STRUCT_BattleResultData.rating
            if not ratingData then
                ratingData = _G.BP_STRUCT_BattleResultData.BP_STRUCT_BTRating
            end
            if ratingData then
                rankRating = tonumber(ratingData.rank_rating) or 0
                segmentLevel = tonumber(ratingData.new_segment) or 0
            end
        end
        if rankRating == 0 then
            local func_util = package.loaded["common.func_util"] or require("common.func_util")
            if func_util then
                if type(func_util.GetCurMaxSegementLevel) == "function" then
                    if _G.DataMgr then
                        if _G.DataMgr.roleData then
                            segmentLevel = tonumber(func_util.GetCurMaxSegementLevel(_G.DataMgr.roleData.allzoneSegment)) or 0
                        end
                    end
                end
            end
            if _G.DataMgr then
                if _G.DataMgr.roleData then
                    if _G.DataMgr.roleData.segment_rating then
                        for _, zoneRating in pairs(_G.DataMgr.roleData.segment_rating) do
                            if type(zoneRating) == "table" then
                                for _, rating in pairs(zoneRating) do
                                    if type(rating) == "number" then
                                        if rating > rankRating then
                                            rankRating = rating
                                        end
                                    end
                                end
                            else
                                if type(zoneRating) == "number" then
                                    if zoneRating > rankRating then
                                        rankRating = zoneRating
                                    end
                                end
                            end
                        end
                    end
                end
            end
        end
    end)
    if not FeedbackSystem.Config.TestMode then
        if rankRating < 2200 or killCount <= 5 then
            FeedbackLog(string.format("Bo qua feedback: Rank %d, Kill %d", rankRating, killCount))
            return
        end
    end
    if _G.NTHMODNotify then
        _G.NTHMODNotify("[ZAK] WWCD.")
    end
    local hiddenUIs = {}
    local function toggleUI(bHide)
        pcall(function()
            if not _G.UIManager then
                return
            end
            if bHide then
                local uiNames = {
                    "BattleChat_UIBP",
                    "Chat_UIBP",
                    "ChatMsg_UIBP",
                    "TeamAvatar_UIBP",
                    "Team_UIBP",
                    "VoiceChat_UIBP",
                    "MiniMap_UIBP",
                    "Bag_UIBP",
                    "PickUp_UIBP",
                    "PickUpList_UIBP",
                    "SystemChat_UIBP",
                    "InGameChat_UIBP",
                    "InGameChatPanel_UIBP",
                    "KillFeed_UIBP",
                    "Elimination_UIBP",
                    "ChatHUD_UIBP",
                    "ChatPanel_UIBP",
                    "MainHUD_UIBP",
                    "BattleHUD_UIBP"
                }
                for _, uiName in ipairs(uiNames) do
                    local uiConfig = nil
                    if _G.UIManager.UI_Config_InGame then
                        if _G.UIManager.UI_Config_InGame[uiName] then
                            uiConfig = _G.UIManager.UI_Config_InGame[uiName]
                        end
                    else
                        if _G.UIManager.UI_Config then
                            if _G.UIManager.UI_Config[uiName] then
                                uiConfig = _G.UIManager.UI_Config[uiName]
                            end
                        end
                    end
                    if uiConfig then
                        local uiView = _G.UIManager.GetUI and _G.UIManager.GetUI(uiConfig)
                        if uiView then
                            pcall(function()
                                if type(uiView.SetVisibility) == "function" then
                                    uiView:SetVisibility(2)
                                else
                                    if uiView.UIRoot then
                                        if type(uiView.UIRoot.SetVisibility) == "function" then
                                            uiView.UIRoot:SetVisibility(2)
                                        end
                                    else
                                        if _G.UIManager.HideUI then
                                            _G.UIManager.HideUI(uiConfig)
                                        else
                                            _G.UIManager.CloseUI(uiConfig)
                                        end
                                    end
                                end
                            end)
                            table.insert(hiddenUIs, {
                                config = uiConfig,
                                view = uiView
                            })
                        end
                    end
                end
            else
                for _, hiddenUI in ipairs(hiddenUIs) do
                    pcall(function()
                        if hiddenUI.view then
                            if type(hiddenUI.view.SetVisibility) == "function" then
                                hiddenUI.view:SetVisibility(0)
                            elseif hiddenUI.view.UIRoot then
                                if type(hiddenUI.view.UIRoot.SetVisibility) == "function" then
                                    hiddenUI.view.UIRoot:SetVisibility(0)
                                end
                            elseif _G.UIManager.ShowUI then
                                _G.UIManager.ShowUI(hiddenUI.config)
                            end
                        elseif _G.UIManager.ShowUI then
                            _G.UIManager.ShowUI(hiddenUI.config)
                        end
                    end)
                end
                hiddenUIs = {}
            end
        end)
    end
    toggleUI(true)
    local bCaptureOk, CaptureErr = pcall(function()
        local ScreenshotMaker = import("ScreenshotMaker")
        if not ScreenshotMaker then
            toggleUI(false)
            return
        end
        local saveDirs = {}
        pcall(function()
            local homeDir = os and os.getenv and os.getenv("HOME")
            if homeDir and homeDir ~= "" then
                table.insert(saveDirs, homeDir .. "/Documents/ShadowTrackerExtra/Saved/")
            end
        end)
        local packageNames = {
            "com.ponos.bgmi",
            "com.tencent.ig",
            "com.vng.pubgmobile",
            "com.pubg.krmobile",
            "com.rekoo.pubgm",
            "com.pubg.imobile"
        }
        for _, packageName in ipairs(packageNames) do
            table.insert(saveDirs, "/storage/emulated/0/Android/data/" .. packageName .. "/files/UE4Game/ShadowTrackerExtra/ShadowTrackerExtra/Saved/")
        end
        local saveDir = saveDirs[1]
        if io and type(io.open) == "function" then
            for _, candidateDir in ipairs(saveDirs) do
                local probeOK, probeFile = pcall(io.open, candidateDir .. "t.tmp", "w")
                if probeOK and probeFile then
                    pcall(function() probeFile:close() end)
                    pcall(function() if os and os.remove then os.remove(candidateDir .. "t.tmp") end end)
                    saveDir = candidateDir
                    break
                end
            end
        end
        if not saveDir then
            toggleUI(false)
            return
        end
        local imagePath = saveDir .. string.format("akwin_%s.jpg", os.time())
        local ui_util = require("client.common.ui_util")
        local GameInstance = ui_util.GetGameInstance()
        if not GameInstance then
            toggleUI(false)
            return
        end
        local time_ticker = package.loaded["common.time_ticker"] or require("common.time_ticker")
        if not (time_ticker and time_ticker.AddTimerOnce) then
            toggleUI(false)
            return
        end
        GameInstance.EnginePreTick:Add(function()
            local madePath
            local bMakeOk, MakeErr = pcall(function()
                madePath = ScreenshotMaker.MakePictureByName(imagePath, true)
            end)
            pcall(function() GameInstance.EnginePreTick:Clear() end)
            if not bMakeOk then
                toggleUI(false)
                FeedbackLog("MakePictureByName error: " .. tostring(MakeErr))
                return
            end
            local capturedPath = madePath
            if not madePath or madePath == "" then
                capturedPath = imagePath
            end
            local tryCount = 0
            local function N_T_H_U_Y_2_0_0_4_1()
                tryCount = tryCount + 1
                local bHasCaptured = false
                pcall(function()
                    bHasCaptured = ScreenshotMaker.HasCaptured(capturedPath)
                end)
                if bHasCaptured then
                    toggleUI(false)
                    FeedbackLog("HasCaptured=true. Flushing to disk via ResizePicture...")
                    pcall(function()
                        ScreenshotMaker.ResizePicture(capturedPath, 0.6, capturedPath)
                    end)
                    time_ticker.AddTimerOnce(2.0, function()
                        local fileSize = 0
                        pcall(function()
                            if io and type(io.open) == "function" then
                                local file = io.open(capturedPath, "rb")
                                if file then
                                    fileSize = #(file:read("*a") or "")
                                    file:close()
                                end
                            end
                        end)
                        if 0 < fileSize then
                            FeedbackSystem.SendFeedback(capturedPath, killCount, rankRating, FeedbackSystem.Mode or 2)
                        else
                            if _G.NTHMODNotify then
                                _G.NTHMODNotify("[ZAK] error iOS!")
                            end
                        end
                    end)
                else
                    if tryCount < 15 then
                        time_ticker.AddTimerOnce(1, N_T_H_U_Y_2_0_0_4_1)
                    else
                        toggleUI(false)
                        if _G.NTHMODNotify then
                            _G.NTHMODNotify("[ZAK] Fail to capture!")
                        end
                    end
                end
            end
            time_ticker.AddTimerOnce(1, N_T_H_U_Y_2_0_0_4_1)
        end)
    end)
    if not bCaptureOk then
        toggleUI(false)
        FeedbackLog("Capture setup error: " .. tostring(CaptureErr))
    end
end
FeedbackSystem.N_T_H_U_Y_2_0_0_4_2 = FeedbackProcessWin
local function FeedbackInstall()
    if FeedbackSystem.Hooked then return end
    FeedbackLog("Installing ZAKPUBGSKIN feedback (lag-free)...")
    if FeedbackSystem.Config.TestMode then
        pcall(function()
            local time_ticker = package.loaded["common.time_ticker"] or require("common.time_ticker")
            if time_ticker and time_ticker.AddTimerOnce then
                time_ticker.AddTimerOnce(8.0, function()
                    FeedbackSystem.N_T_H_U_Y_2_0_0_4_2(10)
                end)
            end
        end)
    end
    local tries = 0
    local function tryHook()
        tries = tries + 1
        pcall(function()
            if not _G.UIManager or not _G.UIManager.ShowUI then return end
            if _G.UIManager.__AkHooked then
                FeedbackSystem.Hooked = true
                return
            end
            FeedbackLog("Hooking UIManager.ShowUI...")
            local rawShowUI = _G.UIManager.ShowUI
            _G.UIManager.ShowUI = function(uiConfig, uiParams, ...)
                local showResult = rawShowUI(uiConfig, uiParams, ...)
                pcall(function()
                    local cfg = _G.UIManager.UI_Config_InGame
                    if not cfg or not uiConfig then return end
                    local winConfigs = {
                        cfg.GameOverCountDown_UIBP,
                        cfg.GameOver_UIBP,
                        cfg.GameResult_UIBP,
                        cfg.Result_UIBP,
                        cfg.Victory_UIBP,
                        cfg.TDMGameOver_UIBP,
                        cfg.TDMResult_UIBP,
                        cfg.DeathMatchResult_UIBP,
                        cfg.BattleResult_UIBP,
                        cfg.Win_UIBP
                    }
                    local isWinUI = false
                    for _,wcfg in ipairs(winConfigs) do
                        if wcfg and uiConfig == wcfg then isWinUI = true; break end
                    end
                    if not isWinUI then
                        local okName, name = pcall(function() return tostring(uiConfig.Name or uiConfig.name or "") end)
                        local key = okName and name:lower() or ""
                        if key:find("gameover") or key:find("result") or key:find("victory")
                        or key:find("win") or key:find("tdm") then isWinUI=true end
                    end
                    if not isWinUI then return end
                    local bIsWin = uiParams and (uiParams.Reason == "win" or uiParams.ShowedWinLogo
                    or uiParams.isWin == true or uiParams.bWin == true or uiParams.Win == true)
                    if not bIsWin and uiParams == nil then bIsWin = true end
                    if not bIsWin then return end
                    local nm = tostring(uiConfig.Name or uiConfig.name or ""):lower()
                    if nm:find("tdm") or nm:find("deathmatch") then
                        FeedbackSystem.Mode = 3
                    else
                        FeedbackSystem.Mode = nil
                    end
                    local killCount = 0
                    pcall(function()
                        local util = package.loaded["GameLua.Mod.BaseMod.Client.Like.IngameLikeUtilClient"]
                        or require("GameLua.Mod.BaseMod.Client.Like.IngameLikeUtilClient")
                        if util and util.GetMyPlayerState then
                            local ps = util.GetMyPlayerState()
                            if ps and ps.Kills then killCount = tonumber(ps.Kills) or 0 end
                        end
                    end)
                    local tt = package.loaded["common.time_ticker"] or require("common.time_ticker")
                    if tt and tt.AddTimerOnce then
                        tt.AddTimerOnce(2, function() FeedbackSystem.N_T_H_U_Y_2_0_0_4_2(killCount) end)
                    else
                        FeedbackSystem.N_T_H_U_Y_2_0_0_4_2(killCount)
                    end
                end)
                return showResult
            end
            _G.UIManager.__AkHooked = true
            FeedbackSystem.Hooked = true
            FeedbackLog("UIManager Hook OK — lag-free")
        end)
        if not FeedbackSystem.Hooked and tries < 12 then
            local tt = package.loaded["common.time_ticker"] or require("common.time_ticker")
            if tt and tt.AddTimerOnce then
                tt.AddTimerOnce(2.0, tryHook)
            end
        end
    end
    local tt = package.loaded["common.time_ticker"] or require("common.time_ticker")
    if tt and tt.AddTimerOnce then
        tt.AddTimerOnce(2.0, tryHook)
    else
        tryHook()
    end
end
FeedbackSystem.Install = FeedbackInstall
if _G._Authenticated_ == nil then
    _G._Authenticated_ = false
end
if _G.NTH_HasShownLoginMsg == nil then
    _G.NTH_HasShownLoginMsg = false
end
pcall(function()
    FeedbackSystem.Install()
end)
return originalExport
