--[[
Echo Point Nova Archipelago Runtime
Version: ap-only-runtime-v5-weapon-archetype-slots

This runtime intentionally does not advance, complete, restore, select, or save
quests. It only owns AP location checks, AP item delivery, physical location
state, and visual suppression of quest-marker actors.
]]

local observerVersion = "ap-only-runtime-v5-weapon-archetype-slots"
print("[EPNObserver] loaded | version=" .. observerVersion .. "\n")

local scriptSource = debug.getinfo(1, "S").source or ""
local scriptPath = string.gsub(scriptSource, "^@", "")
local scriptDirectory = string.match(scriptPath, "^(.*[\\/])") or ""
local observerDirectory = scriptDirectory .. "../"

local catalogLoadSucceeded, epnCatalog =
    pcall(dofile, scriptDirectory .. "catalog.lua")
if not catalogLoadSucceeded or type(epnCatalog) ~= "table" then
    error("EPN catalog failed to load: " .. tostring(epnCatalog))
end

local discoveryFilePath = observerDirectory .. "discovery.log"
local archipelagoOutboundPath = observerDirectory .. "ap_outbox.log"
local archipelagoInboundPath = observerDirectory .. "ap_inbox.log"
local archipelagoSessionPath = observerDirectory .. "ap_session.txt"
local archipelagoCheckedLocationsPath =
    observerDirectory .. "ap_checked_locations.log"
local archipelagoRuntimeGatePath =
    observerDirectory .. "ap_runtime_gate.txt"
local archipelagoBindingPath =
    observerDirectory .. "ap_profile_binding.txt"
local archipelagoIdentityPath =
    observerDirectory .. "ap_identity.txt"
local archipelagoWeaponSlotAssignmentsPath =
    observerDirectory .. "ap_weapon_slot_assignments.log"

local seenGuids = {}
local seenReceivedItems = {}
local appliedReceivedItems = {}
local queuedReceivedItems = {}
local deferredReceivedItemReasons = {}
local receivedItemRetryAfter = {}
local receivedMovementAbilities = {}
local receivedItemAuditScope = nil
local movementReconciliationQueued = false
local catalogLocationStateSyncGuids = {}
local catalogLocationReconciliationQueued = false
local observedLoadedZones = {}
local hiddenQuestMarkers = {}
local questMarkerSweepQueued = false
local confirmedWeaponSlotAssignments = {}

local function safeRead(reader, fallback)
    local succeeded, value = pcall(reader)
    if succeeded and value ~= nil then
        return value
    end
    return fallback
end

local function appendDiscoveryLine(line)
    local file = io.open(discoveryFilePath, "a")
    if not file then
        return false
    end
    file:write(string.format(
        "[%s] %s\n",
        os.date("!%Y-%m-%d %H:%M:%S"),
        tostring(line)
    ))
    file:close()
    return true
end

local function trimIdentityText(value)
    return tostring(value or ""):match("^%s*(.-)%s*$")
end

local function normalizeIdentityText(value)
    return string.lower(trimIdentityText(value))
end

local function sanitizeGateField(value)
    return tostring(value or ""):gsub("[\r\n|]", "_")
end

local function readKeyValueFile(path)
    local file = io.open(path, "r")
    if not file then
        return nil
    end

    local values = {}
    for line in file:lines() do
        local key, value = string.match(line, "^([^=]+)=(.*)$")
        if key then
            values[string.lower(trimIdentityText(key))] =
                trimIdentityText(value)
        end
    end
    file:close()
    return values
end

local function readCurrentAPSession()
    local file = io.open(archipelagoSessionPath, "r")
    if not file then
        return nil
    end
    local session = trimIdentityText(file:read("l"))
    file:close()
    return session ~= "" and session or nil
end

local apAuthorization = {
    authorized = false,
    reason = "startup",
    profileId = nil,
    apSlot = nil,
    session = nil,
}

local function setAPAuthorization(
    authorized,
    reason,
    profileId,
    apSlot,
    session
)
    local changed =
        apAuthorization.authorized ~= (authorized == true)
        or apAuthorization.reason ~= tostring(reason)
        or apAuthorization.profileId ~= profileId
        or apAuthorization.apSlot ~= apSlot
        or apAuthorization.session ~= session

    apAuthorization.authorized = authorized == true
    apAuthorization.reason = tostring(reason or "unspecified")
    apAuthorization.profileId = profileId
    apAuthorization.apSlot = apSlot
    apAuthorization.session = session

    local line
    if apAuthorization.authorized then
        line = string.format(
            "AUTHORIZED|%s|%s|%s",
            sanitizeGateField(profileId),
            sanitizeGateField(apSlot),
            sanitizeGateField(session)
        )
    else
        line = "LOCKED|" .. sanitizeGateField(apAuthorization.reason)
    end

    local file = io.open(archipelagoRuntimeGatePath, "w")
    if not file then
        apAuthorization.authorized = false
        return false
    end
    file:write(line .. "\n")
    file:close()

    if changed then
        local message = string.format(
            "AP GATE | state=%s | reason=%s",
            apAuthorization.authorized and "AUTHORIZED" or "LOCKED",
            apAuthorization.reason
        )
        print("[EPNObserver] " .. message .. "\n")
        appendDiscoveryLine(message)
    end
    return true
end

local function isAPAuthorized()
    return apAuthorization.authorized == true
end

local function weaponSlotAssignmentKey(weaponItem)
    if not isAPAuthorized()
        or not apAuthorization.session
        or not apAuthorization.profileId
    then
        return nil
    end

    return table.concat({
        sanitizeGateField(apAuthorization.session),
        sanitizeGateField(apAuthorization.profileId),
        sanitizeGateField(weaponItem.classFullName),
        tostring(weaponItem.slot),
    }, "|")
end

local function loadConfirmedWeaponSlotAssignments()
    local file = io.open(archipelagoWeaponSlotAssignmentsPath, "r")
    if not file then
        return
    end

    for line in file:lines() do
        local key = string.match(line, "^ASSIGNED|(.+)$")
        if key and key ~= "" then
            confirmedWeaponSlotAssignments[key] = true
        end
    end
    file:close()
end

local function confirmWeaponSlotAssignment(weaponItem)
    local key = weaponSlotAssignmentKey(weaponItem)
    if not key then
        return false
    end
    if confirmedWeaponSlotAssignments[key] then
        return true
    end

    local file = io.open(archipelagoWeaponSlotAssignmentsPath, "a")
    if not file then
        return false
    end
    file:write("ASSIGNED|" .. key .. "\n")
    file:close()
    confirmedWeaponSlotAssignments[key] = true
    return true
end

loadConfirmedWeaponSlotAssignments()

setAPAuthorization(false, "startup")

local function readActiveProfileIdentity()
    local progressSubsystem = FindFirstOf("GLProgressSubsystem")
    if not progressSubsystem or not progressSubsystem:IsValid() then
        return nil, "progression system not ready"
    end

    local storySave = safeRead(function()
        return progressSubsystem.StorySave
    end, nil)
    if not storySave or not storySave:IsValid() then
        return nil, "active story save not ready"
    end

    local profileId = safeRead(function()
        return storySave.ProfileName:ToString()
    end, nil)
    if profileId == nil then
        return nil, "active profile ID could not be read"
    end

    local saveObject = safeRead(function()
        return storySave:GetFullName()
    end, nil)
    if not saveObject or saveObject == "" then
        return nil, "active StorySave object could not be identified"
    end

    return {
        progression = progressSubsystem,
        storySave = storySave,
        profileId = tostring(profileId),
        saveObject = tostring(saveObject),
    }, nil
end

local function readProfileBinding()
    local values = readKeyValueFile(archipelagoBindingPath)
    if not values then
        return nil, "profile binding is missing"
    end

    local profileId = values.profile_id or values.game_profile
    if values.state ~= "active" then
        return nil, "profile binding is not active"
    end
    if not profileId or profileId == "" then
        return nil, "profile binding has no profile ID"
    end
    if not values.ap_slot or values.ap_slot == "" then
        return nil, "profile binding has no AP slot"
    end
    if not values.ap_session or values.ap_session == "" then
        return nil, "profile binding has no AP session"
    end

    return {
        profileId = profileId,
        apSlot = values.ap_slot,
        apSession = values.ap_session,
        createdUtc = values.created_utc or "",
    }, nil
end

local function verifyAPBinding()
    local identity = readKeyValueFile(archipelagoIdentityPath)
    local currentSession = readCurrentAPSession()

    if not identity or not identity.ap_slot or not identity.ap_session then
        setAPAuthorization(false, "AP identity unavailable")
        return false
    end
    if not currentSession or identity.ap_session ~= currentSession then
        setAPAuthorization(false, "AP session identity mismatch")
        return false
    end

    local binding, bindingError = readProfileBinding()
    if not binding then
        setAPAuthorization(false, bindingError)
        return false
    end

    local activeProfile, activeError = readActiveProfileIdentity()
    if not activeProfile then
        setAPAuthorization(false, activeError)
        return false
    end

    if activeProfile.profileId == "" then
        setAPAuthorization(false, "active profile has no confirmed profile ID")
        return false
    end

    -- The profile ID is opaque. It is created only by epbind confirm and is
    -- never inferred from, normalized against, or replaced by the slot name.
    if activeProfile.profileId ~= binding.profileId then
        setAPAuthorization(false, "active profile ID does not match binding")
        return false
    end

    if binding.apSlot ~= identity.ap_slot then
        setAPAuthorization(false, "connected AP slot does not match binding")
        return false
    end

    if binding.apSession ~= identity.ap_session then
        setAPAuthorization(false, "connected AP session does not match binding")
        return false
    end

    local alreadyMatches =
        apAuthorization.authorized
        and apAuthorization.profileId == activeProfile.profileId
        and apAuthorization.apSlot == identity.ap_slot
        and apAuthorization.session == identity.ap_session

    if not alreadyMatches then
        setAPAuthorization(
            true,
            "confirmed profile ID binding",
            activeProfile.profileId,
            identity.ap_slot,
            identity.ap_session
        )
    end
    return true
end

local selectedAPLocationGuids = {}
for guidText, _ in pairs(epnCatalog.locations_by_guid or {}) do
    selectedAPLocationGuids[string.upper(guidText)] = true
end

local function appendAPMessage(message)
    local file = io.open(archipelagoOutboundPath, "a")
    if not file then
        return false
    end
    file:write(message .. "\n")
    file:close()
    return true
end

local function appendAPCheck(guidText)
    guidText = string.upper(tostring(guidText or ""))
    if not selectedAPLocationGuids[guidText] then
        return false
    end
    if not verifyAPBinding() then
        return false
    end

    local session = readCurrentAPSession()
    if not session then
        return false
    end

    local queued = appendAPMessage(
        string.format("CHECK|%s|%s", session, guidText)
    )
    if queued then
        local location = epnCatalog.locations_by_guid[guidText]
        local message = string.format(
            "AP CHECK SENT | location=%s | id=%s",
            tostring(location and location.name or guidText),
            tostring(location and location.ap_id or "?")
        )
        print("[EPNObserver] " .. message .. "\n")
        appendDiscoveryLine(message)
    end
    return queued
end

local function readCheckedPickupGuids()
    local checked = {}
    local session = readCurrentAPSession()
    if not session then
        return checked
    end

    local file = io.open(archipelagoCheckedLocationsPath, "r")
    if not file then
        return checked
    end

    for line in file:lines() do
        local messageSession, locationId, guidText =
            string.match(line, "^CHECKED|([^|]+)|([^|]+)|([^|]+)$")
        if messageSession == session and guidText then
            checked[string.upper(guidText)] =
                tonumber(locationId) or locationId
        end
    end
    file:close()
    return checked
end

local function toUnsigned32(value)
    if value < 0 then
        return value + 0x100000000
    end
    return value
end

local function getPickupGuidText(pickup)
    local guid = pickup.MyGuid
    return string.format(
        "%08X-%08X-%08X-%08X",
        toUnsigned32(guid.A),
        toUnsigned32(guid.B),
        toUnsigned32(guid.C),
        toUnsigned32(guid.D)
    )
end

local function getPickupZoneName(pickup)
    local zone = safeRead(function() return pickup.MyZone end, nil)
    if zone and zone:IsValid() then
        return zone:GetFName():ToString()
    end
    return "unassigned"
end

-- Maps Archipelago item IDs to Echo Point Nova abilities.
--
-- EPlayerAbility values from the object dump:
--     DoubleJump      = 1
--     ClassicGrapple  = 4
--     Hoverboard      = 6
local movementItemsById = epnCatalog.movement_items_by_id

-- Maps Archipelago weapon item IDs to their in-game weapon classes and slots.
--
-- Slots:
--     0 = held weapon slot 1
--     6 = melee slot
local weaponItemsById = epnCatalog.weapon_items_by_id
local artifactItemsById = epnCatalog.artifact_items_by_id or {}
local powerItemsById = epnCatalog.power_items_by_id or {}
local agilityOrbItemsById = epnCatalog.agility_orb_items_by_id or {}
local noOpItemsById = epnCatalog.no_op_items_by_id or {}
local applyingAPArtifactGrant = false
local applyingAPPowerGrant = false

-- Weapon pickups contain the complete HandToolData struct required by the
-- game's normal grant function. Cache a value copy while each source pickup is
-- loaded so an AP item can still be granted after the player leaves its zone.
local weaponDataTemplatesByClass = {}

-- Most catalogued guns do not have a dedicated pickup Blueprint path. Keep a
-- value-only copy of the HandToolData fields from any real weapon pickup while
-- it is loaded. The Class field is rebuilt for the received AP item, so this
-- shell never decides which weapon the player receives.
local genericWeaponDataShell = nil
local genericWeaponDataShellSource = nil

-- Converts a generated Blueprint class name into the object path registered
-- for the Blueprint asset itself.
--
-- Examples:
--   /Game/Quests/Tutorial_TgtBase.Tutorial_TgtBase_C
--     -> /Game/Quests/Tutorial_TgtBase.Tutorial_TgtBase
--
--   BlueprintGeneratedClass /Game/Ents/BP_Item.BP_Item_C
--     -> /Game/Ents/BP_Item.BP_Item
--
-- LoadAsset uses the asset registry's object path. Passing only the package
-- path can report no error while leaving the generated class unavailable.
local function generatedClassObjectPath(classFullName)
    if not classFullName or classFullName == "" then
        return nil
    end

    return string.gsub(
        tostring(classFullName),
        "^BlueprintGeneratedClass%s+",
        ""
    )
end

local function blueprintAssetObjectPath(classFullName)
    local classObjectPath =
        generatedClassObjectPath(classFullName)

    if not classObjectPath then
        return nil
    end

    local assetObjectPath, replacements = string.gsub(
        classObjectPath,
        "_C$",
        ""
    )

    if replacements == 0 then
        return nil
    end

    return assetObjectPath
end

-- Converts a package-only asset path into the object path LoadAsset expects.
--
--   /Game/Folder/BP_Item -> /Game/Folder/BP_Item.BP_Item
local function normalizeAssetObjectPath(assetPath)
    if not assetPath or assetPath == "" then
        return nil
    end

    local text = tostring(assetPath)
    if string.find(text, ".", 1, true) then
        return text
    end

    local assetName = string.match(text, "([^/]+)$")
    if not assetName then
        return text
    end

    return text .. "." .. assetName
end

-- StaticFindObject needs the object path, not GetFullName's descriptive class
-- prefix (for example "BP_Thing_C /Game/...Default__BP_Thing_C").
local function normalizeUnrealObjectPath(fullName)
    if not fullName or fullName == "" then
        return nil
    end

    return (tostring(fullName):gsub("^[^%s]+%s+", ""))
end

-- Resolves a generated class, synchronously loading its Blueprint asset when
-- needed. Every caller runs inside ExecuteInGameThread; UE4SS explicitly
-- requires LoadAsset to stay on the game thread.
local function resolveGeneratedBlueprintClass(
    classFullName,
    fallbackAssetPath
)
    local classObjectPath =
        generatedClassObjectPath(classFullName)

    local loadedClass = safeRead(function()
        -- StaticFindObject expects the Unreal object path. GetFullName and the
        -- catalog include the descriptive "BlueprintGeneratedClass " prefix
        -- for weapons, while quest entries already contain only the path.
        return StaticFindObject(classObjectPath)
    end, nil)

    if loadedClass and loadedClass:IsValid() then
        return loadedClass, "already loaded"
    end

    local loadPaths = {}
    local inferredAssetPath =
        blueprintAssetObjectPath(classFullName)

    if inferredAssetPath then
        table.insert(loadPaths, inferredAssetPath)
    end

    if fallbackAssetPath
        and fallbackAssetPath ~= ""
        and fallbackAssetPath ~= inferredAssetPath
    then
        table.insert(loadPaths, fallbackAssetPath)
    end

    if #loadPaths == 0 then
        return nil, "no Blueprint asset path could be derived"
    end

    local attempts = {}

    for _, assetPath in ipairs(loadPaths) do
        local callSucceeded,
            _loadedAsset,
            assetFound,
            assetLoaded = pcall(LoadAsset, assetPath)

        loadedClass = safeRead(function()
            return StaticFindObject(classObjectPath)
        end, nil)

        table.insert(attempts, string.format(
            "%s(call=%s found=%s loaded=%s class=%s)",
            tostring(assetPath),
            tostring(callSucceeded),
            tostring(assetFound),
            tostring(assetLoaded),
            tostring(
                loadedClass ~= nil
                and loadedClass:IsValid()
            )
        ))

        if loadedClass and loadedClass:IsValid() then
            return loadedClass,
                "loaded from " .. tostring(assetPath)
        end
    end

    return nil, table.concat(attempts, "; ")
end

-- Finds a loaded physical pickup containing the weapon data we need.
--
-- The pickup is used only as a read-only template. This function does not
-- interact with it or change its collected state.
local function findLoadedWeaponSource(weaponItem)
    local pickups = FindAllOf("ProximityItem") or {}

    for _, pickup in ipairs(pickups) do
        if pickup and pickup:IsValid() then
            local sourceGuidMatches =
                not weaponItem.sourceGuid
                or weaponItem.sourceGuid == ""
                or getPickupGuidText(pickup)
                    == weaponItem.sourceGuid

            local classSucceeded, weaponClass =
                pcall(function()
                    return pickup:GetWepClass()
                end)

            if classSucceeded
                and weaponClass
                and weaponClass:IsValid()
            then
                local nameSucceeded, classFullName =
                    pcall(function()
                        return weaponClass:GetFullName()
                    end)

                if nameSucceeded
                    and sourceGuidMatches
                    and classFullName == weaponItem.classFullName
                then
                    return pickup, weaponClass
                end
            end
        end
    end

    return nil, nil
end

local function findLoadedPickupByGuid(guidText)
    if not guidText or guidText == "" then
        return nil
    end

    for _, pickup in ipairs(FindAllOf("ProximityItem") or {}) do
        if pickup and pickup:IsValid()
            and getPickupGuidText(pickup) == guidText
        then
            return pickup
        end
    end

    return nil
end


local function copyWeaponDataShell(sourceData)
    return {
        ScopeName = sourceData.ScopeName,
        TextureName = sourceData.TextureName,
        MuzzleName = sourceData.MuzzleName,
        GripName = sourceData.GripName,
        LaserName = sourceData.LaserName,
        DisplayName = sourceData.DisplayName,
        bIsExplosive = sourceData.bIsExplosive,
        MagOverride = sourceData.MagOverride,
    }
end

local function buildWeaponDataFromShell(shell, weaponClass)
    return pcall(function()
        if not shell then
            error("weapon data shell was unavailable")
        end

        local kismetSystemLibrary =
            StaticFindObject(
                "/Script/Engine.Default__KismetSystemLibrary"
            )

        if not kismetSystemLibrary
            or not kismetSystemLibrary:IsValid()
        then
            error("KismetSystemLibrary was not found")
        end

        local softWeaponClass =
            kismetSystemLibrary:Conv_ClassToSoftClassReference(
                weaponClass
            )

        return {
            Class = softWeaponClass,
            ScopeName = shell.ScopeName,
            TextureName = shell.TextureName,
            MuzzleName = shell.MuzzleName,
            GripName = shell.GripName,
            LaserName = shell.LaserName,
            DisplayName = shell.DisplayName,
            bIsExplosive = shell.bIsExplosive,
            MagOverride = shell.MagOverride,
        }
    end)
end

-- Copies safe fields from the pickup's HandDoolData and creates a fresh
-- SoftClass reference for the actual weapon class.
local function buildWeaponData(
    pickup,
    weaponClass
)
    local shellSucceeded, shell = pcall(function()
        return copyWeaponDataShell(pickup.HandDoolData)
    end)

    if not shellSucceeded or not shell then
        return false, shell
    end

    return buildWeaponDataFromShell(shell, weaponClass)
end

-- Captures a reusable shell before a physical pickup can be hidden or
-- streamed out. GetWepClass filters ordinary health/ammo proximity pickups.
local function captureGenericWeaponDataShell(pickup, reason)
    if genericWeaponDataShell then
        return true
    end
    if not pickup or not pickup:IsValid() then
        return false
    end

    local succeeded, shellOrError = pcall(function()
        local sourceClass = pickup:GetWepClass()
        if not sourceClass or not sourceClass:IsValid() then
            error("pickup has no valid weapon class")
        end

        return copyWeaponDataShell(pickup.HandDoolData)
    end)

    if not succeeded or not shellOrError then
        return false
    end

    genericWeaponDataShell = shellOrError
    genericWeaponDataShellSource = safeRead(function()
        return pickup:GetFullName()
    end, tostring(reason or "loaded pickup"))

    print(string.format(
        "[EPNObserver] AP WEAPON SHELL CACHED | source=%s | reason=%s\n",
        tostring(genericWeaponDataShellSource),
        tostring(reason or "loaded pickup")
    ))

    return true
end

local function scanLoadedWeaponDataShell(reason)
    if genericWeaponDataShell then
        return true
    end

    for _, pickup in ipairs(FindAllOf("ProximityItem") or {}) do
        if captureGenericWeaponDataShell(pickup, reason) then
            return true
        end
    end

    return false
end


local function cacheWeaponDataTemplate(
    pickup,
    weaponClass,
    classFullName
)
    if weaponDataTemplatesByClass[classFullName] then
        return weaponDataTemplatesByClass[classFullName]
    end

    local succeeded, weaponData =
        buildWeaponData(pickup, weaponClass)

    if not succeeded or not weaponData then
        return nil
    end

    weaponDataTemplatesByClass[classFullName] = weaponData

    print(string.format(
        "[EPNObserver] AP WEAPON TEMPLATE CACHED | class=%s\n",
        tostring(classFullName)
    ))

    return weaponData
end


-- Applies one received Archipelago weapon.
--
-- If a weapon predates the archetype-slot runtime, it is assigned once and
-- remembered. Later launches preserve any loadout choice the player made.
-- Missing weapons use the same normal first-pickup path.
local function applyWeaponItem(weaponItem, grantMode)
    local grantAsPower = grantMode == "power"

    local progressSubsystem =
        FindFirstOf("GLProgressSubsystem")

    if not progressSubsystem
        or not progressSubsystem:IsValid()
    then
        return false, "progress subsystem not found"
    end

    -- Do not begin loading weapon Blueprints until a live gameplay character
    -- exists. Besides avoiding wasted startup work, this prevents a deferred
    -- AP item from starting another asset load while Unreal is tearing the
    -- world down during Quit.
    local playerController =
        FindFirstOf("BP_GLPC_C")

    if not playerController
        or not playerController:IsValid()
    then
        return false, "player controller not found"
    end

    local human =
        playerController:GetMyHuman()

    if not human or not human:IsValid() then
        return false, "player human not found"
    end

    local pickup, weaponClass =
        findLoadedWeaponSource(weaponItem)

    local weaponClassLoadResult = "not needed"

    if not weaponClass then
        weaponClass, weaponClassLoadResult =
            resolveGeneratedBlueprintClass(
                weaponItem.classFullName,
                weaponItem.classAssetPath
            )
    end

    -- A gun whose own chest has not streamed in yet can use the verified
    -- revolver/pickaxe pickup strictly as a HandtoolData shell. The desired
    -- class above still determines the actual weapon that is granted.
    if not pickup then
        pickup = findLoadedPickupByGuid(
            weaponItem.fallbackSourceGuid
        )
    end

    -- A reload can begin in a zone where neither the requested weapon pickup
    -- nor its early-game fallback actor is streamed in. The Pickaxe pickup CDO
    -- is always loadable and contains the same HandToolData structure. It is
    -- used only as a value shell; buildWeaponData replaces Class with the
    -- requested gun or power class before anything enters the inventory.
    if not pickup then
        local pickaxeTemplate = weaponItemsById["2002"]

        if pickaxeTemplate
            and pickaxeTemplate.templateAssetPath
            and pickaxeTemplate.templateDefaultObjectFullName
        then
            local templateAssetObjectPath =
                normalizeAssetObjectPath(
                    pickaxeTemplate.templateAssetPath
                )

            pcall(function()
                LoadAsset(templateAssetObjectPath)
            end)

            pickup = safeRead(function()
                return StaticFindObject(
                    normalizeUnrealObjectPath(
                        pickaxeTemplate.templateDefaultObjectFullName
                    )
                )
            end, nil)

            if pickup and not pickup:IsValid() then
                pickup = nil
            end
        end
    end

    if not weaponClass or not weaponClass:IsValid() then
        return false,
            "weapon class is not loaded: " ..
            tostring(weaponClassLoadResult)
    end

    local ownershipSucceeded, alreadyOwned =
        pcall(function()
            return progressSubsystem:IsWeaponInArmory(
                weaponClass
            )
        end)

    if not ownershipSucceeded then
        return false, "armory ownership check failed"
    end

    -- A v4 grant may already be in the armory without occupying its correct
    -- live archetype slot. Repair that once. The persistent confirmation is
    -- scoped to AP session, bound profile ID, weapon class, and slot so it
    -- never leaks into another seed/save and never overwrites later manual
    -- loadout choices on every launch.
    local slotAssignmentKey =
        not grantAsPower
        and weaponSlotAssignmentKey(weaponItem)
        or nil

    if alreadyOwned
        and not grantAsPower
        and slotAssignmentKey
        and confirmedWeaponSlotAssignments[slotAssignmentKey]
    then
        return true, "already-owned-slot-confirmed"
    end

    local weaponData =
        weaponDataTemplatesByClass[weaponItem.classFullName]

    if pickup then
        weaponData = cacheWeaponDataTemplate(
            pickup,
            weaponClass,
            weaponItem.classFullName
        ) or weaponData
    end

    -- A level pickup actor may be unloaded after travelling or restarting.
    -- For catalogued weapons with a dedicated pickup Blueprint, load its CDO
    -- on the game thread and use that read-only default object as the same
    -- HandToolData template the physical actor would have supplied.
    if not weaponData
        and weaponItem.templateAssetPath
        and weaponItem.templateAssetPath ~= ""
        and weaponItem.templateDefaultObjectFullName
        and weaponItem.templateDefaultObjectFullName ~= ""
    then
        local templateAssetObjectPath =
            normalizeAssetObjectPath(
                weaponItem.templateAssetPath
            )

        pcall(function()
            LoadAsset(templateAssetObjectPath)
        end)

        local templateObject = safeRead(function()
            return StaticFindObject(
                normalizeUnrealObjectPath(
                    weaponItem.templateDefaultObjectFullName
                )
            )
        end, nil)

        if templateObject and templateObject:IsValid() then
            weaponData = cacheWeaponDataTemplate(
                templateObject,
                weaponClass,
                weaponItem.classFullName
            ) or weaponData
        end
    end

    -- Catalogued guns without a dedicated pickup Blueprint use the reusable
    -- value shell captured from a real weapon pickup. Rescan here as well so
    -- installing this update into an existing seed does not require replaying
    -- the crash-site pickup that originally supplied the fallback data.
    if not weaponData then
        scanLoadedWeaponDataShell("AP item grant")

        if genericWeaponDataShell then
            local shellSucceeded, shellWeaponData =
                buildWeaponDataFromShell(
                    genericWeaponDataShell,
                    weaponClass
                )

            if shellSucceeded and shellWeaponData then
                weaponData = shellWeaponData
                weaponDataTemplatesByClass[
                    weaponItem.classFullName
                ] = weaponData

                print(string.format(
                    "[EPNObserver] AP WEAPON TEMPLATE BUILT | class=%s | shell=%s\n",
                    tostring(weaponItem.classFullName),
                    tostring(genericWeaponDataShellSource)
                ))
            end
        end
    end

    if not weaponData then
        return false,
            "weapon data template unavailable; waiting for a loaded weapon pickup"
    end

    local grantSucceeded
    local grantError

    if grantAsPower then
        -- PickupNewHammerOrQueue is also observed below for discovery logs.
        -- Suppress that observer while this AP delivery calls the function so
        -- the hook does not try to unwrap its parameters re-entrantly.
        applyingAPPowerGrant = true
        grantSucceeded, grantError = pcall(function()
            playerController:PickupNewHammerOrQueue(
                weaponData,
                weaponItem.hammerType,
                true
            )
        end)
        applyingAPPowerGrant = false
    else
        -- The game has one live loadout slot per weapon archetype:
        -- pistol=0, SMG=1, shotgun=2, assault rifle=3, sniper=4,
        -- explosive=5, and melee=6. The catalog carries that authoritative
        -- slot, so the normal first-pickup path can both persist the weapon
        -- in the armory and equip it without displacing another archetype.
        grantSucceeded, grantError = pcall(function()
            human:PickupHandToolFirstTime(
                weaponData,
                weaponItem.slot,
                false,
                true
            )
        end)
    end

    if not grantSucceeded then
        return false,
            "weapon grant failed: " ..
            tostring(grantError)
    end

    if not grantAsPower then
        local verifySucceeded, nowOwned = pcall(function()
            return progressSubsystem:IsWeaponInArmory(
                weaponClass
            )
        end)

        if not verifySucceeded or not nowOwned then
            return false, "weapon was not present in armory after grant"
        end
    end

    -- Armory belongs to GLStorySave. Persist the normal game grant immediately
    -- so a later quest save or profile reload cannot discard the AP item.
    pcall(function()
        progressSubsystem:SaveStory()
    end)

    if not grantAsPower then
        confirmWeaponSlotAssignment(weaponItem)
    end

    return true,
        grantAsPower
            and "power-slot-granted"
            or string.format(
                "%s-slot-%d-granted",
                tostring(weaponItem.archetype or "weapon"),
                tonumber(weaponItem.slot) or -1
            )
end

-- Applies one movement ability to both the save and live character.
--
-- Returns:
--     true, moduleIndex  when fully applied
--     false, reason      when the player is not ready
local function applyMovementAbility(
    movementItem,
    report
)
    local function reportIfRequested(message)
        if report then
            report(message)
        end
    end

    local progressSubsystem =
        FindFirstOf("GLProgressSubsystem")

    if not progressSubsystem
        or not progressSubsystem:IsValid()
    then
        return false, "progress subsystem not found"
    end

    local playerController =
        FindFirstOf("BP_GLPC_C")

    if not playerController
        or not playerController:IsValid()
    then
        playerController =
            FindFirstOf("GLPlayerController")
    end

    if not playerController
        or not playerController:IsValid()
    then
        return false, "player controller not found"
    end

    local human = playerController:GetMyHuman()

    if not human or not human:IsValid() then
        return false, "player human not found"
    end

    local ability = movementItem.ability
    local abilityLabel = movementItem.label

    local moduleIndex =
        progressSubsystem:GetModuleIndex(
            ability
        )

    if moduleIndex < 0 then
        return false, "invalid module index"
    end

    reportIfRequested(string.format(
        "%s BEFORE | moduleIndex=%s | moduleUnlocked=%s | humanHasAbility=%s",
        abilityLabel,
        tostring(moduleIndex),
        tostring(
            progressSubsystem:IsModuleUnlocked_AsAbility(
                ability
            )
        ),
        tostring(
            human:HasAbility(ability)
        )
    ))

    -- Unlock the save-backed module first, then add the ability to the live
    -- player. Both operations are additive and never remove an existing grant.
    if not progressSubsystem:IsModuleUnlocked(moduleIndex) then
        progressSubsystem:UnlockModule(moduleIndex)
    end

    -- Add the ability to the already-spawned player.
    if not human:HasAbility(ability) then
        human:AddAbility(
            ability
        )
    end

    -- Double Jump also needs its live jump allowance refreshed.
    if movementItem.refreshJumps then
        human:RefreshJumpsLeft()
    end

    local moduleUnlocked =
        progressSubsystem:IsModuleUnlocked_AsAbility(
            ability
        )

    local humanHasAbility =
        human:HasAbility(
            ability
        )

    reportIfRequested(string.format(
        "%s AFTER | moduleUnlocked=%s | humanHasAbility=%s",
        abilityLabel,
        tostring(moduleUnlocked),
        tostring(humanHasAbility)
    ))

    pcall(function()
        progressSubsystem:SaveStory()
    end)

    return humanHasAbility,
        moduleIndex
end

local function applyArtifactProgress(artifactItem, ordinal)
    local progressSubsystem = FindFirstOf("GLProgressSubsystem")
    if not progressSubsystem or not progressSubsystem:IsValid() then
        return false, "progress subsystem not found"
    end

    local target = math.min(tonumber(ordinal) or 1, artifactItem.count)
    local count = progressSubsystem:GetArtifactsFoundCount()

    while count < target do
        local nextArtifact = nil
        for artifactNumber = 0, artifactItem.count - 1 do
            if not progressSubsystem:HasFoundArtifact(artifactNumber) then
                nextArtifact = artifactNumber
                break
            end
        end

        if nextArtifact == nil then
            return false, "no missing artifact ID was found"
        end

        applyingAPArtifactGrant = true
        local succeeded, grantError = pcall(function()
            progressSubsystem:CollectedArtifact(nextArtifact)
        end)
        applyingAPArtifactGrant = false

        if not succeeded then
            return false, "artifact grant failed: " .. tostring(grantError)
        end

        count = progressSubsystem:GetArtifactsFoundCount()
    end

    pcall(function() progressSubsystem:SaveStory() end)
    return true, "artifact-count=" .. tostring(count)
end

local function applyProgressivePower(powerItem, ordinal)
    local target = math.min(tonumber(ordinal) or 1, #powerItem.stages)

    for stageIndex = 1, target do
        local applied, result = applyWeaponItem(
            powerItem.stages[stageIndex],
            "power"
        )
        if not applied then
            return false, string.format(
                "%s deferred: %s",
                tostring(powerItem.stages[stageIndex].label),
                tostring(result)
            )
        end
    end

    return true, powerItem.stages[target].label
end

local function applyAgilityOrb(orbItem, ordinal)
    local progressSubsystem = FindFirstOf("GLProgressSubsystem")
    if not progressSubsystem or not progressSubsystem:IsValid() then
        return false, "progress subsystem not found"
    end

    local target = (tonumber(ordinal) or 1) * orbItem.amount
    local current = progressSubsystem:GetAgilityOrbs()
    if current < target then
        progressSubsystem:IncrementAgilityOrbs(target - current)
        pcall(function() progressSubsystem:SaveStory() end)
        current = progressSubsystem:GetAgilityOrbs()
    end

    return current >= target, "agility-orbs=" .. tostring(current)
end

local function queueMovementReconciliation()
    if movementReconciliationQueued then
        return
    end

    movementReconciliationQueued = true

    ExecuteInGameThread(function()
        movementReconciliationQueued = false

        local playerController =
            FindFirstOf("BP_GLPC_C")

        if not playerController
            or not playerController:IsValid()
        then
            playerController =
                FindFirstOf("GLPlayerController")
        end

        if not playerController
            or not playerController:IsValid()
        then
            return
        end

        local human = playerController:GetMyHuman()

        if not human or not human:IsValid() then
            return
        end

        local jumpStateChanged = false

        for _, movementItem in pairs(movementItemsById) do
            local ability = movementItem.ability
            local shouldHaveAbility =
                receivedMovementAbilities[ability] == true

            local currentlyHasAbility =
                human:HasAbility(ability)

            -- Reconciliation is deliberately additive. A vanilla quest, a
            -- previous AP grant, or another legitimate game system may have
            -- supplied an ability. The AP client must never remove it merely
            -- because it is absent from the current inbox snapshot.
            if shouldHaveAbility and not currentlyHasAbility then
                human:AddAbility(ability)

                print(string.format(
                    "[EPNObserver] AP RECONCILE | added=%s\n",
                    movementItem.label
                ))

                jumpStateChanged =
                    jumpStateChanged
                    or movementItem.refreshJumps

            end
        end

        if jumpStateChanged then
            human:RefreshJumpsLeft()
        end
    end)
end

-- Sends supported received-item effects to Unreal's game thread.
local function queueReceivedItemApp(
    receivedItemKey,
    itemId,
    itemName,
    ordinal
)
    local movementItem =
        movementItemsById[itemId]

    local weaponItem =
        weaponItemsById[itemId]

    local noOpItem =
        noOpItemsById[itemId]

    local artifactItem = artifactItemsById[itemId]
    local powerItem = powerItemsById[itemId]
    local agilityOrbItem = agilityOrbItemsById[itemId]

    if noOpItem then
        if not appliedReceivedItems[receivedItemKey] then
            appliedReceivedItems[receivedItemKey] = true

            local appliedLine = string.format(
                "AP ITEM APPLIED | itemId=%s | item=%s | result=test-no-op",
                itemId,
                itemName
            )

            print("[EPNObserver] " .. appliedLine .. "\n")
            appendDiscoveryLine(appliedLine)
        end

        return
    end

    -- Ignore items whose application has not been implemented yet.
    if not movementItem
        and not weaponItem
        and not artifactItem
        and not powerItem
        and not agilityOrbItem
    then
        return
    end

    if appliedReceivedItems[receivedItemKey]
        or queuedReceivedItems[receivedItemKey]
            == receivedItemAuditScope
    then
        return
    end

    local retryAfter = receivedItemRetryAfter[receivedItemKey]

    if retryAfter and os.time() < retryAfter then
        return
    end

    local queuedAuditScope = receivedItemAuditScope
    queuedReceivedItems[receivedItemKey] = queuedAuditScope

    ExecuteInGameThread(function()
        -- The player can change saves while a game-thread callback is queued.
        -- Never apply an item prepared for the previous StorySave.
        if queuedAuditScope ~= receivedItemAuditScope then
            if queuedReceivedItems[receivedItemKey]
                == queuedAuditScope
            then
                queuedReceivedItems[receivedItemKey] = nil
            end
            return
        end

        local callSucceeded
        local itemApplied
        local result

        if movementItem then
            callSucceeded,
                itemApplied,
                result = pcall(
                    applyMovementAbility,
                    movementItem
                )
        elseif weaponItem then
            callSucceeded,
                itemApplied,
                result = pcall(
                    applyWeaponItem,
                    weaponItem
                )
        elseif artifactItem then
            callSucceeded, itemApplied, result = pcall(
                applyArtifactProgress, artifactItem, ordinal
            )
        elseif powerItem then
            callSucceeded, itemApplied, result = pcall(
                applyProgressivePower, powerItem, ordinal
            )
        else
            callSucceeded, itemApplied, result = pcall(
                applyAgilityOrb, agilityOrbItem, ordinal
            )
        end

        queuedReceivedItems[receivedItemKey] = nil

        if not callSucceeded then
            receivedItemRetryAfter[receivedItemKey] = os.time() + 5

            print(string.format(
                "[EPNObserver] AP ITEM ERROR | key=%s | item=%s | error=%s\n",
                receivedItemKey,
                itemName,
                tostring(itemApplied)
            ))

            return
        end

        -- The game may not have finished loading. pollAPInbox will retry.
        if not itemApplied then
            local reasonText = tostring(result)
            receivedItemRetryAfter[receivedItemKey] = os.time() + 5

            if deferredReceivedItemReasons[receivedItemKey]
                ~= reasonText
            then
                deferredReceivedItemReasons[receivedItemKey] = reasonText

                print(string.format(
                    "[EPNObserver] AP ITEM DEFERRED | " ..
                    "key=%s | item=%s | reason=%s\n",
                    receivedItemKey,
                    itemName,
                    reasonText
                ))
            end

            return
        end

        appliedReceivedItems[receivedItemKey] = true
        deferredReceivedItemReasons[receivedItemKey] = nil
        receivedItemRetryAfter[receivedItemKey] = nil

        local appliedLine

        if movementItem then
            appliedLine = string.format(
                "AP ITEM APPLIED | itemId=%s | item=%s | ability=%s | moduleIndex=%s",
                itemId,
                itemName,
                movementItem.label,
                tostring(result)
            )
        elseif weaponItem then
            appliedLine = string.format(
                "AP ITEM APPLIED | itemId=%s | item=%s | weapon=%s | result=%s",
                itemId,
                itemName,
                weaponItem.label,
                tostring(result)
            )
        else
            appliedLine = string.format(
                "AP ITEM APPLIED | itemId=%s | item=%s | ordinal=%s | result=%s",
                itemId,
                itemName,
                tostring(ordinal),
                tostring(result)
            )
        end

        print(
            "[EPNObserver] " .. appliedLine .. "\n"
        )

        appendDiscoveryLine(appliedLine)
    end)
end

-- Identifies the exact loaded game save that must be reconciled against the
-- AP inbox. ProfileName contains the opaque ID created by epbind confirm; the
-- Unreal object name also distinguishes a StorySave replacement in-process.
local function getReceivedItemAuditSaveKey()
    local progressSubsystem =
        FindFirstOf("GLProgressSubsystem")

    if not progressSubsystem
        or not progressSubsystem:IsValid()
    then
        return nil, nil
    end

    local storySave = safeRead(function()
        return progressSubsystem.StorySave
    end, nil)

    if not storySave or not storySave:IsValid() then
        return nil, nil
    end

    local profileName = safeRead(function()
        return storySave.ProfileName:ToString()
    end, "")

    local saveObjectName = safeRead(function()
        return storySave:GetFullName()
    end, "")

    if profileName == "" or saveObjectName == "" then
        return nil, nil
    end

    return normalizeIdentityText(profileName)
            .. "|" .. saveObjectName,
        profileName
end

-- Reconciles the complete received-item snapshot with the loaded save. Every
-- new StorySave scope is audited from index zero; each grant function first
-- checks permanent weapon ownership or the live movement ability and therefore
-- adds only what that save is missing.
local function pollAPInbox()
    local currentSessionId = readCurrentAPSession()
    
    if verifyAPBinding then
        verifyAPBinding()
    end

    if not isAPAuthorized() then
        return
    end

    if not currentSessionId then
        return
    end

    local saveAuditKey, activeProfileName =
        getReceivedItemAuditSaveKey()

    if not saveAuditKey then
        return
    end

    local currentAuditScope =
        currentSessionId .. "|" .. saveAuditKey

    local inboxFile = io.open(
        archipelagoInboundPath,
        "r"
    )

    -- A different AP seed, slot, or loaded save needs a complete ownership
    -- audit. In-memory "already applied" state must never cross that boundary.
    if receivedItemAuditScope ~= currentAuditScope then
        receivedItemAuditScope = currentAuditScope
        receivedMovementAbilities = {}

        seenReceivedItems = {}
        appliedReceivedItems = {}
        queuedReceivedItems = {}
        deferredReceivedItemReasons = {}
        receivedItemRetryAfter = {}

        print(string.format(
            "[EPNObserver] AP INBOX RECONCILE BEGIN | " ..
            "profile=%s | session=%s\n",
            tostring(activeProfileName),
            tostring(currentSessionId)
        ))
    end

    -- check if python made the damn file
    if not inboxFile then
        return
    end

    local occurrenceByItemId = {}

    for line in inboxFile:lines() do 
        -- EXPECTED:
        -- ITEM|session|receive-index|item-id|item-name
        local messageSessionId,
        receiveIndex,
        itemId,
        itemName = string.match(
            line,
            "^ITEM|([^|]+)|([^|]+)|([^|]+)|(.+)$"
        )

        -- ignore old stuff
        if messageSessionId == currentSessionId then
            occurrenceByItemId[itemId] =
                (occurrenceByItemId[itemId] or 0) + 1

            local movementItem =
                movementItemsById[itemId]

            if movementItem then
                receivedMovementAbilities[
                    movementItem.ability
                ] = true
            end
            local receivedItemKey =
                messageSessionId .. "|" .. receiveIndex

            if not seenReceivedItems[receivedItemKey] then
                seenReceivedItems[receivedItemKey] = true

                local itemLine = string.format(
                    "AP ITEM RECEIVED | index=%s | itemId=%s | item=%s",
                    receiveIndex,
                    itemId,
                    itemName
                )

                print(
                    "[EPNObserver] " .. itemLine .. "\n"
                )

                appendDiscoveryLine(itemLine)
            end

            queueReceivedItemApp(
                receivedItemKey,
                itemId,
                itemName,
                occurrenceByItemId[itemId]
            )
        end
    end

    inboxFile:close()
    queueMovementReconciliation()

end    

local function queueCatalogLocationReconciliation(reason)
    if catalogLocationReconciliationQueued then
        return
    end
    catalogLocationReconciliationQueued = true

    ExecuteWithDelay(250, function()
        ExecuteInGameThread(function()
            catalogLocationReconciliationQueued = false
            if not verifyAPBinding() then
                return
            end

            local checkedGuids = readCheckedPickupGuids()
            for _, pickup in ipairs(FindAllOf("ProximityItem") or {}) do
                if pickup and pickup:IsValid() then
                    local guidText = safeRead(function()
                        return getPickupGuidText(pickup)
                    end, nil)
                    local location =
                        guidText
                        and epnCatalog.locations_by_guid[guidText]
                        or nil

                    if location and location.restore_if_unchecked then
                        local shouldBeCollected =
                            checkedGuids[guidText] ~= nil
                        local isCollected = safeRead(function()
                            return pickup.bBeenCollected == true
                        end, false)

                        if isCollected ~= shouldBeCollected then
                            catalogLocationStateSyncGuids[guidText] = true
                            local synchronized, syncError = pcall(function()
                                pickup:SetAsPickedUp(shouldBeCollected)
                            end)
                            catalogLocationStateSyncGuids[guidText] = nil

                            print(string.format(
                                "[EPNObserver] LOCATION SYNC | id=%s | state=%s | reason=%s | ok=%s | error=%s\n",
                                tostring(location.ap_id),
                                shouldBeCollected and "checked" or "unchecked",
                                tostring(reason),
                                tostring(synchronized),
                                tostring(syncError)
                            ))
                        end
                    end
                end
            end
        end)
    end)
end

RegisterHook(
    "/Script/Greylock.ProximityItem:SetAsPickedUp",
    function(context, pickedUpParameter)
        local pickup = context:get()
        if not pickup or not pickup:IsValid() then
            return
        end

        -- Capture the normal game's weapon-data shape while the actor is
        -- unquestionably alive. AP server latency can otherwise outlast the
        -- physical pickup actor.
        captureGenericWeaponDataShell(
            pickup,
            "SetAsPickedUp pre-hook"
        )

        if pickedUpParameter:get() ~= true then
            return
        end

        local isPermanent = safeRead(function()
            return pickup.bShouldDoPermaPickup == true
        end, false)
        if not isPermanent then
            return
        end

        local guidText = safeRead(function()
            return getPickupGuidText(pickup)
        end, nil)
        local location =
            guidText
            and epnCatalog.locations_by_guid[guidText]
            or nil
        if not location or catalogLocationStateSyncGuids[guidText] then
            return
        end

        -- A checked snapshot can hide the actor before Lua's delayed
        -- reconciliation. Never emit the same network check twice.
        if readCheckedPickupGuids()[guidText] ~= nil then
            return
        end

        local saveKey = select(1, getReceivedItemAuditSaveKey())
            or "<no-save>"
        local seenKey = saveKey .. "|" .. guidText
        if seenGuids[seenKey] then
            return
        end
        seenGuids[seenKey] = true

        if not appendAPCheck(guidText) then
            seenGuids[seenKey] = nil
            catalogLocationStateSyncGuids[guidText] = true
            pcall(function() pickup:SetAsPickedUp(false) end)
            catalogLocationStateSyncGuids[guidText] = nil
        end
    end
)

-- Artifact pickups do not use ProximityItem. Observe only real vanilla
-- CollectedArtifact changes. AP grants set applyingAPArtifactGrant and are
-- therefore never reflected back as location checks.
local artifactStateBeforeCollection = nil

local function readArtifactState(progressSubsystem)
    local state = { found = {} }
    for artifactNumber = 0, 7 do
        state.found[artifactNumber] = safeRead(function()
            return progressSubsystem:HasFoundArtifact(artifactNumber) == true
        end, false)
    end
    return state
end

RegisterHook(
    "/Script/Greylock.GLProgressSubsystem:CollectedArtifact",
    function(context)
        if applyingAPArtifactGrant then
            artifactStateBeforeCollection = nil
            return
        end
        local progressSubsystem = context:get()
        if progressSubsystem and progressSubsystem:IsValid() then
            artifactStateBeforeCollection =
                readArtifactState(progressSubsystem)
        end
    end,
    function(context)
        if applyingAPArtifactGrant then
            artifactStateBeforeCollection = nil
            return
        end
        local progressSubsystem = context:get()
        if not progressSubsystem or not progressSubsystem:IsValid() then
            artifactStateBeforeCollection = nil
            return
        end

        local after = readArtifactState(progressSubsystem)
        if artifactStateBeforeCollection then
            for artifactNumber = 0, 7 do
                if not artifactStateBeforeCollection.found[artifactNumber]
                    and after.found[artifactNumber]
                then
                    local guidText =
                        epnCatalog.artifact_locations_by_number[
                            tostring(artifactNumber)
                        ]
                    if guidText then
                        appendAPCheck(guidText)
                    end
                end
            end
        end
        artifactStateBeforeCollection = nil
    end
)

-- Quest logic remains entirely vanilla. Only the spawned marker actors are
-- hidden. No CompleteQuest, ForceQuest, CleanupQuest, PU, cursor, log, or save
-- function is called here.
local markerPropertyNames = {
    "MyMarker",
    "MyMarker1",
    "MyMarker2",
    "MyMarker3",
}

local function hideMarkerActor(marker)
    if not marker or not marker:IsValid() then
        return
    end

    local markerName = safeRead(function()
        return marker:GetFullName()
    end, tostring(marker))

    -- Quest code can reuse and re-show the same marker actor. Always reapply
    -- the hidden state; hiddenQuestMarkers is only an observation record, not
    -- a reason to skip subsequent cleanup.
    local hidden = pcall(function()
        marker:SetActorHiddenInGame(true)
    end)
    pcall(function() marker:SetActorEnableCollision(false) end)
    pcall(function() marker:SetActorTickEnabled(false) end)

    if hidden then
        hiddenQuestMarkers[markerName] = true
    end
end

local function hideQuestMarkersForObject(quest)
    if not isAPAuthorized()
        or not quest
        or not quest:IsValid()
    then
        return
    end

    for _, propertyName in ipairs(markerPropertyNames) do
        local marker = safeRead(function()
            return quest[propertyName]
        end, nil)
        hideMarkerActor(marker)
    end
end

local function hideAllLoadedQuestMarkers()
    if not isAPAuthorized() then
        return
    end
    for _, quest in ipairs(FindAllOf("Quest") or {}) do
        hideQuestMarkersForObject(quest)
    end
end

-- Quest activation can create the marker immediately, on the next frame, or
-- after a short UI delay. A compact cleanup burst covers all three timings.
-- A guard coalesces overlapping quest events so this never becomes an
-- unbounded queue or a source of transition lag.
local function scheduleQuestMarkerSweep()
    if questMarkerSweepQueued or not isAPAuthorized() then
        return
    end

    questMarkerSweepQueued = true
    local remainingSweeps = 4

    for _, delayMilliseconds in ipairs({ 0, 100, 400, 1200 }) do
        ExecuteWithDelay(delayMilliseconds, function()
            ExecuteInGameThread(function()
                if isAPAuthorized() then
                    hideAllLoadedQuestMarkers()
                end

                remainingSweeps = remainingSweeps - 1
                if remainingSweeps <= 0 then
                    questMarkerSweepQueued = false
                end
            end)
        end)
    end
end

RegisterHook(
    "/Script/Greylock.Quest:EnsureUIDisplayed",
    function(_context)
    end,
    function(context)
        hideQuestMarkersForObject(context:get())
        scheduleQuestMarkerSweep()
    end
)

RegisterHook(
    "/Script/Greylock.Zone:ZoneFinishedLoading",
    function(_context)
    end,
    function(context)
        local zone = context:get()
        local zoneName = safeRead(function()
            return zone:GetFName():ToString()
        end, "unknown")

        if observedLoadedZones[zoneName] then
            return
        end
        observedLoadedZones[zoneName] = true

        ExecuteWithDelay(750, function()
            scanLoadedWeaponDataShell(
                "zone loaded: " .. tostring(zoneName)
            )
            queueCatalogLocationReconciliation(
                "zone loaded: " .. tostring(zoneName)
            )
            scheduleQuestMarkerSweep()
            pollAPInbox()
        end)
    end
)

LoopAsync(500, function()
    pollAPInbox()
    return false
end)

LoopAsync(1500, function()
    verifyAPBinding()
    return false
end)

-- Safety net for vanilla code paths that re-show an existing marker without
-- calling EnsureUIDisplayed. This only changes actor visibility and never
-- reads or writes quest progression.
LoopAsync(1000, function()
    scheduleQuestMarkerSweep()
    return false
end)

-- Binding is intentionally separate from both the quest system and the visible
-- AP slot name. epbind creates a new opaque profile ID; epbind confirm writes
-- that ID into the active StorySave and atomically records its AP slot/session.
local pendingBindingProposal = nil

local function makeOpaqueProfileId(identity)
    local slotId = tostring(identity.ap_slot_id or "0")
        :gsub("[^%w%-_]", "-")
    local sessionTail = tostring(identity.ap_session or "")
        :gsub("[^%w]", "")
    sessionTail = string.sub(sessionTail, -10)

    return string.format(
        "epnap-id-%s-%s-%s",
        slotId,
        os.date("!%Y%m%d%H%M%S"),
        sessionTail
    )
end

local function stageProfileBinding(binding)
    local temporaryPath = archipelagoBindingPath .. ".tmp"
    local file, openError = io.open(temporaryPath, "w")
    if not file then
        return false, tostring(openError)
    end

    local function safeValue(value)
        return tostring(value or ""):gsub("[\r\n]", " ")
    end

    file:write(
        "version=2\n",
        "state=active\n",
        "profile_id=", safeValue(binding.profileId), "\n",
        "ap_slot=", safeValue(binding.apSlot), "\n",
        "ap_session=", safeValue(binding.apSession), "\n",
        "created_utc=", safeValue(binding.createdUtc), "\n"
    )
    file:close()
    return true, nil
end

local function publishStagedProfileBinding()
    local temporaryPath = archipelagoBindingPath .. ".tmp"
    local backupPath = archipelagoBindingPath .. ".bak"
    local existing = io.open(archipelagoBindingPath, "r")

    os.remove(backupPath)

    if existing then
        existing:close()
        local moved, moveError = os.rename(
            archipelagoBindingPath,
            backupPath
        )
        if not moved then
            return false, tostring(moveError), nil
        end
    else
        backupPath = nil
    end

    local published, publishError = os.rename(
        temporaryPath,
        archipelagoBindingPath
    )
    if not published then
        if backupPath then
            os.rename(backupPath, archipelagoBindingPath)
        end
        return false, tostring(publishError), nil
    end

    return true, nil, backupPath
end

local function rollbackPublishedProfileBinding(backupPath)
    os.remove(archipelagoBindingPath)
    if backupPath then
        os.rename(backupPath, archipelagoBindingPath)
    end
end

local function discardProfileBindingBackup(backupPath)
    if backupPath then
        os.remove(backupPath)
    end
end

RegisterConsoleCommandHandler(
    "epbind",
    function(_fullCommand, parameters, outputDevice)
        local action = string.lower(parameters[1] or "preview")
        if action ~= "preview" and action ~= "confirm" then
            outputDevice:Log("Usage: epbind OR epbind confirm")
            return true
        end

        local identity = readKeyValueFile(archipelagoIdentityPath)
        local currentSession = readCurrentAPSession()
        if not identity
            or not identity.ap_slot
            or not identity.ap_session
            or identity.ap_session ~= currentSession
        then
            outputDevice:Log(
                "EPN BIND BLOCKED | connected AP identity is unavailable"
            )
            return true
        end

        local activeProfile, activeError = readActiveProfileIdentity()
        if not activeProfile then
            outputDevice:Log(
                "EPN BIND BLOCKED | " .. tostring(activeError)
            )
            return true
        end

        if action == "confirm" then
            if not pendingBindingProposal then
                outputDevice:Log(
                    "EPN BIND BLOCKED | run epbind first"
                )
                return true
            end

            local proposal = pendingBindingProposal
            if activeProfile.saveObject ~= proposal.saveObject then
                pendingBindingProposal = nil
                outputDevice:Log(
                    "EPN BIND BLOCKED | active profile changed after preview"
                )
                return true
            end
            if activeProfile.profileId ~= proposal.originalProfileId then
                pendingBindingProposal = nil
                outputDevice:Log(
                    "EPN BIND BLOCKED | profile ID changed after preview"
                )
                return true
            end
            if identity.ap_slot ~= proposal.apSlot
                or identity.ap_session ~= proposal.apSession
            then
                pendingBindingProposal = nil
                outputDevice:Log(
                    "EPN BIND BLOCKED | AP slot or session changed after preview"
                )
                return true
            end

            local binding = {
                profileId = proposal.profileId,
                apSlot = proposal.apSlot,
                apSession = proposal.apSession,
                createdUtc = os.date("!%Y-%m-%dT%H:%M:%SZ"),
            }

            local staged, stageError = stageProfileBinding(binding)
            if not staged then
                outputDevice:Log(
                    "EPN BIND FAILED | could not stage binding: " ..
                    tostring(stageError)
                )
                return true
            end

            local idWritten, idError = pcall(function()
                activeProfile.storySave.ProfileName = binding.profileId
            end)
            local verifiedId = safeRead(function()
                return activeProfile.storySave.ProfileName:ToString()
            end, "")

            if not idWritten or verifiedId ~= binding.profileId then
                pcall(function()
                    activeProfile.storySave.ProfileName =
                        proposal.originalProfileId
                end)
                os.remove(archipelagoBindingPath .. ".tmp")
                outputDevice:Log(
                    "EPN BIND FAILED | profile ID write failed: " ..
                    tostring(idError)
                )
                return true
            end

            local saved, saveError = pcall(function()
                activeProfile.progression:SaveStory()
            end)
            if not saved then
                pcall(function()
                    activeProfile.storySave.ProfileName =
                        proposal.originalProfileId
                    activeProfile.progression:SaveStory()
                end)
                os.remove(archipelagoBindingPath .. ".tmp")
                outputDevice:Log(
                    "EPN BIND FAILED | SaveStory failed: " ..
                    tostring(saveError)
                )
                return true
            end

            local published, publishError, backupPath =
                publishStagedProfileBinding()
            if not published then
                pcall(function()
                    activeProfile.storySave.ProfileName =
                        proposal.originalProfileId
                    activeProfile.progression:SaveStory()
                end)
                outputDevice:Log(
                    "EPN BIND FAILED | could not publish binding: " ..
                    tostring(publishError)
                )
                return true
            end

            local verified = verifyAPBinding()
            if not verified then
                rollbackPublishedProfileBinding(backupPath)
                pcall(function()
                    activeProfile.storySave.ProfileName =
                        proposal.originalProfileId
                    activeProfile.progression:SaveStory()
                end)
                setAPAuthorization(false, "binding verification failed")
                outputDevice:Log(
                    "EPN BIND FAILED | strict profile ID verification failed"
                )
                pendingBindingProposal = nil
                return true
            end

            discardProfileBindingBackup(backupPath)
            pendingBindingProposal = nil
            receivedItemAuditScope = nil
            seenGuids = {}

            -- Apply the newly authorized session immediately. No game or mod
            -- restart is needed after confirmation.
            queueCatalogLocationReconciliation("epbind confirm")
            scheduleQuestMarkerSweep()
            pollAPInbox()

            local result = string.format(
                "EPN BIND ACTIVE | profileId=%s | apSlot=%s | session=%s | gate opened",
                binding.profileId,
                binding.apSlot,
                binding.apSession
            )
            outputDevice:Log(result)
            print("[EPNObserver] " .. result .. "\n")
            appendDiscoveryLine(result)
            return true
        end

        local existingBinding = readProfileBinding()
        if existingBinding
            and existingBinding.profileId == activeProfile.profileId
            and existingBinding.apSlot == identity.ap_slot
            and existingBinding.apSession == identity.ap_session
        then
            local verified = verifyAPBinding()
            outputDevice:Log(string.format(
                "EPN BIND ALREADY ACTIVE | verified=%s | profileId=%s",
                tostring(verified),
                tostring(activeProfile.profileId)
            ))
            return true
        end

        local proposedProfileId = makeOpaqueProfileId(identity)
        pendingBindingProposal = {
            saveObject = activeProfile.saveObject,
            originalProfileId = activeProfile.profileId,
            profileId = proposedProfileId,
            apSlot = identity.ap_slot,
            apSession = identity.ap_session,
        }

        setAPAuthorization(false, "binding confirmation pending")
        outputDevice:Log("EPN BIND PREVIEW")
        outputDevice:Log(
            "  Active StorySave: " .. activeProfile.saveObject
        )
        outputDevice:Log(
            "  Current profile ID: " ..
            (activeProfile.profileId == ""
                and "<unset>"
                or activeProfile.profileId)
        )
        outputDevice:Log(
            "  New profile ID: " .. proposedProfileId
        )
        outputDevice:Log("  AP slot: " .. identity.ap_slot)
        outputDevice:Log("  AP session: " .. identity.ap_session)
        outputDevice:Log(
            "  Run epbind confirm without changing profiles or AP sessions"
        )
        outputDevice:Log(
            "  Confirmation opens the AP gate immediately; no restart required"
        )
        return true
    end
)

RegisterConsoleCommandHandler(
    "epapstatus",
    function(_fullCommand, _parameters, outputDevice)
        verifyAPBinding()
        outputDevice:Log(string.format(
            "EPN AP-only runtime: %s | gate=%s | reason=%s",
            observerVersion,
            isAPAuthorized() and "AUTHORIZED" or "LOCKED",
            tostring(apAuthorization.reason)
        ))
        return true
    end
)

appendDiscoveryLine("SESSION | version=" .. observerVersion)
print("[EPNObserver] AP-only hooks registered; quest logic remains vanilla\n")

