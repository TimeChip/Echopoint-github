[CmdletBinding()]
param(
    [string]$DataDirectory = (Join-Path $PSScriptRoot "..\worlds\echopoint_nova\data")
)

$ErrorActionPreference = "Stop"

function ConvertTo-FriendlyArea([string]$Zone) {
    $overrides = @{
        "crashsite" = "Crash Site"
        "tutorial" = "Tutorial"
        "findboard" = "Hoverboard Area"
        "nadezone" = "Grenade Course"
        "assault" = "Assault Course"
        "WindTemple" = "Wind Temple"
        "asctravel" = "Ascension Travel"
        "dahq" = "DA Headquarters"
        "bunderground" = "Underground"
        "fOREST1" = "Forest 1"
        "Forest2" = "Forest 2"
        "fARMLANDS 1" = "Farmlands 1"
        "Farmslands 2" = "Farmlands 2"
        "CHRISROGUE1" = "Rogue Zone 1"
        "CHRISROGUE3" = "Rogue Zone 3"
        "PYRAMIDS" = "Pyramids"
        "PYRAMIDDUNGEON" = "Pyramid Dungeon"
        "ICICLES" = "Icicles"
        "OUTPOST" = "Outpost"
        "SENTRY" = "Sentry"
        "RAMP" = "Ramp"
        "DESPO2" = "Despot Zone 2"
        "uppert" = "Upper Territory"
        "bhead2" = "Beachhead 2"
        "charredo" = "Charred Zone"
        "split2" = "Split Island 2"
        "very big surf" = "Great Surf"
        "sURFER ENEMY 2" = "Surfer Enemy 2"
    }

    if ($overrides.ContainsKey($Zone)) {
        return $overrides[$Zone]
    }

    $text = $Zone -replace "_", " "
    $text = $text -creplace "(?<=[a-z])(?=[A-Z])", " "
    $text = $text -replace "(?<=[A-Za-z])(?=[0-9])", " "
    $text = $text -replace "(?<=[0-9])(?=[A-Za-z])", " "
    $text = ($text -replace "\s+", " ").Trim()
    return (Get-Culture).TextInfo.ToTitleCase($text.ToLowerInvariant())
}

function Get-Sphere([string]$Zone) {
    $normalized = $Zone.ToLowerInvariant()
    $sphereOne = @("crashsite", "tutorial", "findboard", "lab", "nadezone", "assault")

    if ($sphereOne -contains $normalized) { return 1 }
    if ($normalized -match "lava|volcano") { return 5 }
    if ($normalized -match "ice|icicle|annulus|mountain|mountaintest") { return 4 }
    if ($normalized -match "desert|pyramid|farm|grass|sand") { return 3 }
    if ($normalized -match "dahq|outpost|sentry|rogue|charred|charredo|despo|uppert|village|zone 46|zone_46|zone 47|zone_47") { return 6 }
    return 2
}

function New-SyntheticGuid([int]$Family, [int]$Number) {
    return ("{0:X8}-{1:X8}-00000000-00000000" -f $Family, $Number)
}

$locationsPath = Join-Path $DataDirectory "locations.json"
$itemsPath = Join-Path $DataDirectory "items.json"
$routesPath = Join-Path $DataDirectory "quest_routes.json"

$locationPayload = Get-Content -LiteralPath $locationsPath -Raw | ConvertFrom-Json
$physical = @(
    $locationPayload.locations |
        Where-Object { $_.guid -and -not $_.event }
)
$areaCounts = @{}
$newLocations = [System.Collections.Generic.List[object]]::new()

for ($index = 0; $index -lt $physical.Count; $index++) {
    $record = $physical[$index]
    $area = ConvertTo-FriendlyArea $record.zone
    $areaCounts[$area] = 1 + [int]($areaCounts[$area])
    $sphere = Get-Sphere $record.zone

    $record.enabled = $true
    $record.verification = "recorded_permanent_pickup"
    if ($null -eq $record.ap_id) { $record.ap_id = 10000 + $index }
    $record.region = "Sphere $sphere"
    $record | Add-Member -NotePropertyName area -NotePropertyValue $area -Force
    $record | Add-Member -NotePropertyName sphere -NotePropertyValue $sphere -Force
    $record.restore_if_unchecked = $true
    $record.suppress_vanilla_reward = $true
    if ($record.key -eq "assault_course_grapple" -and $record.quest) {
        $record.quest.next_property = "GoToLabQuest"
    }
    $record.name = "$area - Chest"
    $newLocations.Add($record)
}

foreach ($record in $newLocations) {
    $area = $record.area
    if ($areaCounts[$area] -gt 1) {
        if (-not $script:seenAreaCounts) { $script:seenAreaCounts = @{} }
        $script:seenAreaCounts[$area] = 1 + [int]($script:seenAreaCounts[$area])
        $record.name = "$area - Chest $($script:seenAreaCounts[$area])"
    }
}

$artifactSpheres = @(2, 3, 4, 4, 4, 5, 5, 6)
for ($artifact = 0; $artifact -lt 8; $artifact++) {
    $sphere = $artifactSpheres[$artifact]
    $area = if ($artifact -eq 0) { "Massive Icicle" } else { "Artifact Site $($artifact + 1)" }
    $newLocations.Add([pscustomobject]@{
        key = "artifact_$artifact"
        name = "$area - Artifact"
        ap_id = 12000 + $artifact
        enabled = $true
        verification = "engine_artifact_id"
        guid = New-SyntheticGuid 0xE0010000 $artifact
        zone = $area
        area = $area
        region = "Sphere $sphere"
        sphere = $sphere
        kind = "artifact"
        actor_class = "BP_Artifact_Base_C"
        vanilla_item = $null
        restore_if_unchecked = $false
        suppress_vanilla_reward = $false
        quest = $null
        event = [pscustomobject]@{ type = "artifact"; artifact_number = $artifact }
    })
}

$bosses = @(
    @{ Key="boss_worm"; Name="Sandworm - Boss"; Id=12100; Sphere=3; Type=1; Zone="Sandworm" },
    @{ Key="boss_dragonfly"; Name="Dragonfly - Boss"; Id=12101; Sphere=4; Type=2; Zone="Colossus Demo" },
    @{ Key="boss_lizard"; Name="Lizard - Boss"; Id=12102; Sphere=5; Type=3; Zone="Huge Volcano" }
)

foreach ($boss in $bosses) {
    $newLocations.Add([pscustomobject]@{
        key = $boss.Key
        name = $boss.Name
        ap_id = $boss.Id
        enabled = $true
        verification = "runtime_boss_completion_event"
        guid = New-SyntheticGuid 0xB0550000 $boss.Type
        zone = $boss.Zone
        area = $boss.Zone
        region = "Sphere $($boss.Sphere)"
        sphere = $boss.Sphere
        kind = "boss"
        actor_class = $null
        vanilla_item = $null
        restore_if_unchecked = $false
        suppress_vanilla_reward = $false
        quest = $null
        event = [pscustomobject]@{ type = "boss"; boss_type = $boss.Type }
    })
}

$newLocations.Add([pscustomobject]@{
    key = "final_boss"
    name = "Final Boss"
    ap_id = 12199
    enabled = $true
    verification = "finale_quest_completion_event"
    guid = New-SyntheticGuid 0xF1A10000 1
    zone = "Finale"
    area = "Finale"
    region = "Sphere 6"
    sphere = 6
    kind = "goal"
    actor_class = $null
    vanilla_item = $null
    restore_if_unchecked = $false
    suppress_vanilla_reward = $false
    quest = [pscustomobject]@{ property = "FinaleQuest"; script_id = $null; next_property = $null }
    event = [pscustomobject]@{ type = "quest"; quest_property = "FinaleQuest" }
})

$locationPayload.test_generation = [pscustomobject]@{
    enable_all_guid_locations = $false
    generated_location_id_base = 10000
    generated_region_from_zone = $false
    restore_unchecked_locations = $true
}
$locationPayload.locations = $newLocations
$locationPayload | ConvertTo-Json -Depth 12 | Set-Content -LiteralPath $locationsPath -Encoding utf8

$knownTemplateByClass = @{}
foreach ($location in $physical) {
    if ($location.weapon_class) { $knownTemplateByClass[$location.weapon_class] = $location.key }
}
$knownTemplateByClass["BlueprintGeneratedClass /Game/Ents/BasicGuns/BP_LPSP_WEP_Handgun_Revolver.BP_LPSP_WEP_Handgun_Revolver_C"] = "crash_site_revolver"

$gunNames = [ordered]@{
    "BP_LPSP_WEP_AR_01" = "Assault Rifle 01"
    "BP_LPSP_WEP_AR_02" = "Assault Rifle 02"
    "BP_LPSP_WEP_AR_03" = "Assault Rifle 03"
    "BP_LPSP_WEP_GL_01" = "Grenade Launcher"
    "BP_LPSP_WEP_Handgun_01" = "Handgun 01"
    "BP_LPSP_WEP_Handgun_02" = "Handgun 02"
    "BP_LPSP_WEP_Handgun_03" = "Handgun 03"
    "BP_LPSP_WEP_Handgun_Revolver" = "Revolver"
    "BP_LPSP_WEP_LMG" = "Light Machine Gun"
    "BP_LPSP_WEP_MR22" = "MR-22"
    "BP_LPSP_WEP_RL_01" = "Rocket Launcher"
    "BP_LPSP_WEP_SawnOff" = "Sawn-Off Shotgun"
    "BP_LPSP_WEP_Shotgun_01" = "Shotgun"
    "BP_LPSP_WEP_ShotgunAuto" = "Automatic Shotgun"
    "BP_LPSP_WEP_SMG_01" = "SMG 01"
    "BP_LPSP_WEP_SMG_02" = "SMG 02"
    "BP_LPSP_WEP_SMG_03" = "SMG 03"
    "BP_LPSP_WEP_SMG_04" = "SMG 04"
    "BP_LPSP_WEP_SMG_05" = "SMG 05"
    "BP_LPSP_WEP_Sniper_01" = "Sniper Rifle 01"
    "BP_LPSP_WEP_Sniper_02" = "Sniper Rifle 02"
    "BP_LPSP_WEP_Sniper_03" = "Sniper Rifle 03"
    "BP_LPSP_WEP_Sniper_Explosive" = "Explosive Sniper Rifle"
    "BP_LPSP_WEP_X13" = "X-13"
}

$items = [System.Collections.Generic.List[object]]::new()
$items.Add([pscustomobject]@{
    key="jump_boots"; name="Jump Boots"; ap_id=2001; enabled=$true; verification="runtime_verified"; classification="progression"; kind="movement"; pool_count=1
    grant=[pscustomobject]@{ method="player_ability"; template_location_key="crash_site_jump_boots"; ability_name="DoubleJump"; ability_value=1; refresh_jumps=$true }
})
$items.Add([pscustomobject]@{
    key="pickaxe"; name="Pickaxe"; ap_id=2002; enabled=$true; verification="runtime_verified"; classification="progression"; kind="weapon"; pool_count=1
    grant=[pscustomobject]@{ method="weapon_class"; template_location_key="tutorial_pickaxe"; class_full_name="BlueprintGeneratedClass /Game/Ents/BasicGuns/BP_PickAxe.BP_PickAxe_C"; class_asset_path="/Game/Ents/BasicGuns/BP_PickAxe"; template_asset_path="/Game/Ents/ProxItems/WeaponPickups/BP_WeaponPickup_Pickaxe"; template_default_object_full_name="BP_WeaponPickup_Pickaxe_C /Game/Ents/ProxItems/WeaponPickups/BP_WeaponPickup_Pickaxe.Default__BP_WeaponPickup_Pickaxe_C"; archetype="melee"; slot=6 }
})
$items.Add([pscustomobject]@{
    key="hoverboard"; name="Hoverboard"; ap_id=2003; enabled=$true; verification="runtime_verified"; classification="progression"; kind="movement"; pool_count=1
    grant=[pscustomobject]@{ method="player_ability"; template_location_key="hoverboard_area_hoverboard"; ability_name="Hoverboard"; ability_value=6; refresh_jumps=$false }
})
$items.Add([pscustomobject]@{
    key="grapple"; name="Grapple"; ap_id=2004; enabled=$true; verification="runtime_verified"; classification="progression"; kind="movement"; pool_count=1
    grant=[pscustomobject]@{ method="player_ability"; template_location_key="assault_course_grapple"; ability_name="ClassicGrapple"; ability_value=4; refresh_jumps=$false }
})
$items.Add([pscustomobject]@{
    key="progressive_artifact"; name="Progressive Artifact"; ap_id=3001; enabled=$true; verification="engine_api_verified"; classification="progression"; kind="progressive_artifact"; pool_count=8
    grant=[pscustomobject]@{ method="artifact_progress"; count=8 }
})
$items.Add([pscustomobject]@{
    key="progressive_power"; name="Progressive Power"; ap_id=3002; enabled=$true; verification="engine_enum_and_classes_verified"; classification="progression"; kind="progressive_power"; pool_count=4
    grant=[pscustomobject]@{ method="progressive_power"; stages=@(
        [pscustomobject]@{ name="Grenade"; hammer_type=3; class_full_name="BlueprintGeneratedClass /Game/Ents/BasicGuns/BP_Sledge_Nade.BP_Sledge_Nade_C"; class_asset_path="/Game/Ents/BasicGuns/BP_Sledge_Nade" },
        [pscustomobject]@{ name="Wind Blast"; hammer_type=1; class_full_name="BlueprintGeneratedClass /Game/Ents/BasicGuns/BP_Sledge_Wind.BP_Sledge_Wind_C"; class_asset_path="/Game/Ents/BasicGuns/BP_Sledge_Wind" },
        [pscustomobject]@{ name="Ice Blast"; hammer_type=4; class_full_name="BlueprintGeneratedClass /Game/Ents/BasicGuns/BP_Sledge_Ice.BP_Sledge_Ice_C"; class_asset_path="/Game/Ents/BasicGuns/BP_Sledge_Ice" },
        [pscustomobject]@{ name="Fire Blast"; hammer_type=2; class_full_name="BlueprintGeneratedClass /Game/Ents/BasicGuns/BP_Sledge_Flame.BP_Sledge_Flame_C"; class_asset_path="/Game/Ents/BasicGuns/BP_Sledge_Flame" }
    ) }
})

$gunId = 4001
foreach ($entry in $gunNames.GetEnumerator()) {
    $asset = $entry.Key
    $name = $entry.Value
    $classFullName = "BlueprintGeneratedClass /Game/Ents/BasicGuns/$asset.$($asset)_C"
    $apId = if ($name -eq "Revolver") { 1001 } else { $gunId }
    if ($name -ne "Revolver") { $gunId++ }
    $archetype = switch -Regex ($asset) {
        "^BP_LPSP_WEP_(Handgun|X13)" { "pistol"; break }
        "^BP_LPSP_WEP_SMG" { "smg"; break }
        "^BP_LPSP_WEP_(SawnOff|Shotgun)" { "shotgun"; break }
        "^BP_LPSP_WEP_(AR|LMG|MR22)" { "assault_rifle"; break }
        "^BP_LPSP_WEP_Sniper" { "sniper"; break }
        "^BP_LPSP_WEP_(GL|RL)" { "explosive"; break }
        default { throw "Unknown weapon archetype for $asset" }
    }
    $slot = @{
        pistol = 0
        smg = 1
        shotgun = 2
        assault_rifle = 3
        sniper = 4
        explosive = 5
    }[$archetype]
    $grant = [ordered]@{
        method = "weapon_class"
        class_full_name = $classFullName
        class_asset_path = "/Game/Ents/BasicGuns/$asset"
        fallback_template_location_key = "crash_site_revolver"
        archetype = $archetype
        slot = $slot
    }
    if ($knownTemplateByClass.ContainsKey($classFullName)) {
        $grant.template_location_key = $knownTemplateByClass[$classFullName]
    }
    $items.Add([pscustomobject]@{
        key = ($asset -replace "^BP_LPSP_WEP_", "" -replace "[^A-Za-z0-9]+", "_").ToLowerInvariant()
        name = $name
        ap_id = $apId
        enabled = $true
        verification = "game_weapon_class"
        classification = "useful"
        kind = "weapon"
        pool_count = 1
        grant = [pscustomobject]$grant
    })
}

$items.Add([pscustomobject]@{
    key="agility_orb"; name="Agility Orb"; ap_id=9001; enabled=$true; verification="engine_api_verified"; classification="filler"; kind="filler"; pool_count="fill"
    grant=[pscustomobject]@{ method="agility_orb"; amount=1 }
})
$items.Add([pscustomobject]@{
    key="victory"; name="Victory"; ap_id=9999; enabled=$true; verification="locked_final_boss_item"; classification="progression"; kind="goal"; pool_count=0
    grant=[pscustomobject]@{ method="no_op"; note="Locked to Final Boss and used by the AP completion condition." }
})

$itemPayload = [pscustomobject]@{
    schema_version = 1
    game = "Echo Point Nova"
    catalog_policy = "Enabled entries form the complete randomized item pool. IDs are stable after release."
    test_generation = [pscustomobject]@{ fill_item_key = "agility_orb" }
    items = $items
}
$itemPayload | ConvertTo-Json -Depth 12 | Set-Content -LiteralPath $itemsPath -Encoding utf8

$routePayload = Get-Content -LiteralPath $routesPath -Raw | ConvertFrom-Json
if (-not ($routePayload.routes | Where-Object { $_.key -eq "grapple_to_lab" })) {
    $routePayload.routes += [pscustomobject]@{
        key = "grapple_to_lab"
        enabled = $true
        verification = "observed_natural_successor_and_required_regression_fix"
        trigger = [pscustomobject]@{ type="location_checked"; location_key="assault_course_grapple" }
        story_pickup_script_id = "Grapple"
        from_property = "GrappleQuest"
        to_property = "GoToLabQuest"
        redirect_properties = @("PistolQuest", "BootsQuest", "SMGQuest", "TargetPracticeQuest", "SledgeQuest", "BoardQuest", "NadeQuest", "ShotgunQuest", "GrappleQuest")
    }
}
$routePayload | ConvertTo-Json -Depth 12 | Set-Content -LiteralPath $routesPath -Encoding utf8

$regions = [pscustomobject]@{
    schema_version = 1
    game = "Echo Point Nova"
    regions = @(
        [pscustomobject]@{ name="Sphere 1"; sphere=1; requires=@() },
        [pscustomobject]@{ name="Sphere 2"; sphere=2; requires=@([pscustomobject]@{ item="Grapple"; count=1 }) },
        [pscustomobject]@{ name="Sphere 3"; sphere=3; requires=@([pscustomobject]@{ item="Progressive Artifact"; count=1 }) },
        [pscustomobject]@{ name="Sphere 4"; sphere=4; requires=@([pscustomobject]@{ item="Progressive Power"; count=2 }) },
        [pscustomobject]@{ name="Sphere 5"; sphere=5; requires=@([pscustomobject]@{ item="Progressive Power"; count=3 }) },
        [pscustomobject]@{ name="Sphere 6"; sphere=6; requires=@([pscustomobject]@{ item="Progressive Power"; count=4 }) }
    )
}
$regions | ConvertTo-Json -Depth 8 | Set-Content -LiteralPath (Join-Path $DataDirectory "regions.json") -Encoding utf8

Write-Host "Built full catalog: $($newLocations.Count) locations, $($items.Count) item types."
