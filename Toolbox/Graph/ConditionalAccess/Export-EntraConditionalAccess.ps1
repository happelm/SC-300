<#
.SYNOPSIS
    Exports every Conditional Access policy as JSON with a readable summary and an inventory of all
    exclusions, and compares the export with an earlier one to show what changed.

.DESCRIPTION
    The admin center has no export, no version history and no list of exclusions - and exclusions
    are the first finding in every Conditional Access audit. This script writes one folder per run:

      CA-Export-<timestamp>\
        <policy id>.json     The policy exactly as Graph returns it (one file per policy).
        NamedLocations.json  All named locations.
        Policies.csv         One row per policy with names instead of IDs: state, users, resources,
                             conditions, grant and session controls.
        Exclusions.csv       One row per excluded user, group, role, guest type, app or location.
        Changes.csv          Only with -CompareTo: added, removed and changed policies with every
                             changed property, old and new value.

    Keep the folders: together they are the version history the portal doesn't have. Entra Backup and
    Recovery (Lab 4.6) rolls objects back for seven days; Tenant Configuration Management (Lab 4.7)
    watches for drift. This export is the plain copy you can store, diff and keep for years.

    Every request is GET. Nothing is changed in the tenant.

.PARAMETER CompareTo
    Folder of an earlier export. Writes Changes.csv into the new folder.

.PARAMETER OutputFolder
    Folder in which the CA-Export-<timestamp> folder is created. Default: the current folder.

.PARAMETER TenantId
    Tenant for app-only sign-in (with -ClientId and -CertificateThumbprint), or to pick the tenant
    of an interactive sign-in.

.PARAMETER ClientId
    App registration for unattended runs. Needs Policy.Read.All, Directory.Read.All and
    Application.Read.All as application permissions.

.PARAMETER CertificateThumbprint
    Certificate of that app registration in the current user's certificate store.

.EXAMPLE
    .\Export-EntraConditionalAccess.ps1

.EXAMPLE
    .\Export-EntraConditionalAccess.ps1 -CompareTo .\CA-Export-20261203-0815

.NOTES
    Version : 1.0 (2026-12-03)
    Requires: Microsoft.Graph.Authentication 2.x, Windows PowerShell 5.1 or PowerShell 7
    Scopes  : Policy.Read.All, Directory.Read.All, Application.Read.All
    Role    : Security Reader, Conditional Access Administrator or Global Reader
    Graph   : v1.0 - identity/conditionalAccess/policies, identity/conditionalAccess/namedLocations,
              users, groups, roleManagement/directory/roleDefinitions, servicePrincipals
#>
param(
    [string] $CompareTo,
    [string] $OutputFolder = (Get-Location).Path,
    [string] $TenantId,
    [string] $ClientId,
    [string] $CertificateThumbprint
)

$ErrorActionPreference = 'Stop'
$scopes = 'Policy.Read.All', 'Directory.Read.All', 'Application.Read.All'
if ($CompareTo -and -not (Test-Path -LiteralPath $CompareTo -PathType Container)) { throw "Folder not found: $CompareTo" }

if (-not (Get-Module -ListAvailable -Name Microsoft.Graph.Authentication)) {
    Install-Module Microsoft.Graph.Authentication -Scope CurrentUser -Force
}
if ($ClientId) {
    if (-not $TenantId -or -not $CertificateThumbprint) { throw '-ClientId needs -TenantId and -CertificateThumbprint.' }
    Connect-MgGraph -TenantId $TenantId -ClientId $ClientId -CertificateThumbprint $CertificateThumbprint -NoWelcome
}
else {
    $connect = @{ Scopes = $scopes; NoWelcome = $true }
    if ($TenantId) { $connect.TenantId = $TenantId }
    Connect-MgGraph @connect
}
$ctx = Get-MgContext
$who = $ctx.Account
if (-not $who) { $who = "app $($ctx.ClientId)" }
Write-Host "Connected to tenant $($ctx.TenantId) as $who"

$graph = 'https://graph.microsoft.com/v1.0'

# GET with paging: follows @odata.nextLink until the last page
function Get-GraphAll ([string] $Uri) {
    while ($Uri) {
        $page = Invoke-MgGraphRequest -Method GET -Uri $Uri -OutputType HashTable
        foreach ($item in $page.value) { $item }
        $Uri = $page.'@odata.nextLink'
    }
}

# ---------- Name resolution (cached) ----------
$special = @{ 'All' = 'All'; 'None' = 'None'; 'GuestsOrExternalUsers' = 'All guests and external users'; 'Office365' = 'Office 365'; 'MicrosoftAdminPortals' = 'Microsoft Admin Portals'; 'AllTrusted' = 'All trusted locations' }
$nameCache = @{}

$roleNames = @{}
foreach ($r in (Get-GraphAll "$graph/roleManagement/directory/roleDefinitions?`$select=displayName,templateId")) { $roleNames[[string]$r.templateId] = [string]$r.displayName }
$locations = @(Get-GraphAll "$graph/identity/conditionalAccess/namedLocations")
$locationNames = @{}
foreach ($l in $locations) { $locationNames[[string]$l.id] = [string]$l.displayName }

function Resolve-Name ([string] $Kind, [string] $Id) {
    if (-not $Id) { return '' }
    if ($special.ContainsKey($Id)) { return $special[$Id] }
    $key = "$Kind|$Id"
    if ($nameCache.ContainsKey($key)) { return $nameCache[$key] }
    $name = $Id
    try {
        switch ($Kind) {
            'User'     { $u = Invoke-MgGraphRequest -Method GET -Uri "$graph/users/$Id`?`$select=displayName,userPrincipalName" -OutputType HashTable; $name = "$($u.displayName) ($($u.userPrincipalName))" }
            'Group'    { $name = [string](Invoke-MgGraphRequest -Method GET -Uri "$graph/groups/$Id`?`$select=displayName" -OutputType HashTable).displayName }
            'Role'     { if ($roleNames.ContainsKey($Id)) { $name = $roleNames[$Id] } }
            'App'      {
                $sp = @(Get-GraphAll "$graph/servicePrincipals?`$filter=appId eq '$Id'&`$select=displayName")
                if ($sp.Count -gt 0) { $name = [string]$sp[0].displayName }
            }
            'Location' { if ($locationNames.ContainsKey($Id)) { $name = $locationNames[$Id] } }
        }
    }
    catch { $name = "$Id (not found)" }
    $nameCache[$key] = $name
    return $name
}
function Resolve-List ([string] $Kind, $Ids) {
    return ((@($Ids) | Where-Object { $_ } | ForEach-Object { Resolve-Name $Kind ([string]$_) }) -join '; ')
}

# ---------- Export ----------
$policies = @(Get-GraphAll "$graph/identity/conditionalAccess/policies")
Write-Host "Conditional Access policies: $($policies.Count), named locations: $($locations.Count)"

$folder = Join-Path $OutputFolder ('CA-Export-{0}' -f (Get-Date -Format 'yyyyMMdd-HHmmss'))
New-Item -Path $folder -ItemType Directory -Force | Out-Null

$summary = New-Object System.Collections.Generic.List[object]
$exclusions = New-Object System.Collections.Generic.List[object]

foreach ($p in $policies) {
    $p | ConvertTo-Json -Depth 20 | Set-Content -LiteralPath (Join-Path $folder "$($p.id).json") -Encoding UTF8
    $c = $p.conditions
    $u = $c.users
    $a = $c.applications

    $usersIn = @()
    if ($u.includeUsers)  { $usersIn += 'Users: ' + (Resolve-List 'User' $u.includeUsers) }
    if ($u.includeGroups) { $usersIn += 'Groups: ' + (Resolve-List 'Group' $u.includeGroups) }
    if ($u.includeRoles)  { $usersIn += 'Roles: ' + (Resolve-List 'Role' $u.includeRoles) }
    if ($u.includeGuestsOrExternalUsers) { $usersIn += 'Guests: ' + [string]$u.includeGuestsOrExternalUsers.guestOrExternalUserTypes }

    $resources = @()
    if ($a.includeApplications) { $resources += Resolve-List 'App' $a.includeApplications }
    if ($a.includeUserActions)  { $resources += 'User actions: ' + (@($a.includeUserActions) -join ', ') }
    if ($a.includeAuthenticationContextClassReferences) { $resources += 'Authentication context: ' + (@($a.includeAuthenticationContextClassReferences) -join ', ') }
    if ($a.applicationFilter)   { $resources += 'Filter: ' + [string]$a.applicationFilter.rule }

    $cond = @()
    if (@($c.signInRiskLevels).Count) { $cond += 'Sign-in risk: ' + (@($c.signInRiskLevels) -join ', ') }
    if (@($c.userRiskLevels).Count)   { $cond += 'User risk: ' + (@($c.userRiskLevels) -join ', ') }
    if ($c.platforms)                 { $cond += 'Platforms: ' + (@($c.platforms.includePlatforms) -join ', ') }
    if ($c.locations)                 { $cond += 'Locations: ' + (Resolve-List 'Location' $c.locations.includeLocations) }
    if (@($c.clientAppTypes).Count -and -not (@($c.clientAppTypes) -contains 'all')) { $cond += 'Client apps: ' + (@($c.clientAppTypes) -join ', ') }
    if ($c.authenticationFlows)       { $cond += 'Authentication flows: ' + [string]$c.authenticationFlows.transferMethods }
    if ($c.devices -and $c.devices.deviceFilter) { $cond += 'Device filter: ' + [string]$c.devices.deviceFilter.rule }

    $grant = ''
    if ($p.grantControls) {
        $g = @($p.grantControls.builtInControls)
        if ($p.grantControls.authenticationStrength) { $g += 'Authentication strength: ' + [string]$p.grantControls.authenticationStrength.displayName }
        if (@($p.grantControls.termsOfUse).Count)    { $g += 'Terms of use' }
        $grant = ($g -join " $($p.grantControls.operator) ")
    }
    $session = @()
    if ($p.sessionControls) {
        foreach ($k in $p.sessionControls.Keys) {
            $v = $p.sessionControls[$k]
            if ($v -and $k -notlike '*@odata*') { $session += $k }
        }
    }

    $summary.Add([pscustomobject][ordered]@{
        'Policy'          = [string]$p.displayName
        'State'           = [string]$p.state
        'Users include'   = ($usersIn -join ' | ')
        'Users exclude'   = (@(
                                $(if ($u.excludeUsers)  { 'Users: ' + (Resolve-List 'User' $u.excludeUsers) }),
                                $(if ($u.excludeGroups) { 'Groups: ' + (Resolve-List 'Group' $u.excludeGroups) }),
                                $(if ($u.excludeRoles)  { 'Roles: ' + (Resolve-List 'Role' $u.excludeRoles) }),
                                $(if ($u.excludeGuestsOrExternalUsers) { 'Guests: ' + [string]$u.excludeGuestsOrExternalUsers.guestOrExternalUserTypes })
                            ) | Where-Object { $_ }) -join ' | '
        'Resources'       = ($resources -join ' | ')
        'Exclude resources' = Resolve-List 'App' $a.excludeApplications
        'Conditions'      = ($cond -join ' | ')
        'Grant'           = $grant
        'Session'         = ($session -join ', ')
        'Modified'        = [string]$p.modifiedDateTime
        'Id'              = [string]$p.id
    })

    $excl = @(
        @{ Kind = 'User';     Ids = $u.excludeUsers },
        @{ Kind = 'Group';    Ids = $u.excludeGroups },
        @{ Kind = 'Role';     Ids = $u.excludeRoles },
        @{ Kind = 'App';      Ids = $a.excludeApplications }
    )
    if ($c.locations) { $excl += @{ Kind = 'Location'; Ids = $c.locations.excludeLocations } }
    foreach ($e in $excl) {
        foreach ($id in @($e.Ids)) {
            if (-not $id) { continue }
            $exclusions.Add([pscustomobject][ordered]@{ Policy = [string]$p.displayName; State = [string]$p.state; Excluded = $e.Kind; Name = Resolve-Name $e.Kind ([string]$id); Id = [string]$id })
        }
    }
    if ($u.excludeGuestsOrExternalUsers) {
        $exclusions.Add([pscustomobject][ordered]@{ Policy = [string]$p.displayName; State = [string]$p.state; Excluded = 'Guests'; Name = [string]$u.excludeGuestsOrExternalUsers.guestOrExternalUserTypes; Id = '' })
    }
}

$locations | ConvertTo-Json -Depth 10 | Set-Content -LiteralPath (Join-Path $folder 'NamedLocations.json') -Encoding UTF8
$summary | Sort-Object Policy | Export-Csv -Path (Join-Path $folder 'Policies.csv') -Delimiter ';' -Encoding UTF8 -NoTypeInformation
$exclusions | Sort-Object Name, Policy | Export-Csv -Path (Join-Path $folder 'Exclusions.csv') -Delimiter ';' -Encoding UTF8 -NoTypeInformation

Write-Host ''
$summary | Group-Object State | ForEach-Object { [pscustomobject]@{ State = $_.Name; Policies = $_.Count } } | Format-Table -AutoSize | Out-Host
Write-Host 'Most excluded objects:'
$exclusions | Group-Object Excluded, Name | Sort-Object Count -Descending | Select-Object -First 10 |
    ForEach-Object { [pscustomobject]@{ Excluded = $_.Name; Policies = $_.Count } } | Format-Table -AutoSize | Out-Host

# ---------- Compare ----------
# Flattens a JSON object into path = value pairs; arrays of plain values become one sorted list
function ConvertTo-Flat ($Node, [string] $Path, $Result) {
    if ($null -eq $Node) { $Result[$Path] = ''; return }
    if ($Node -is [System.Management.Automation.PSCustomObject]) {
        foreach ($prop in $Node.PSObject.Properties) {
            if ($prop.Name -like '*@odata*' -or $prop.Name -eq 'modifiedDateTime') { continue }
            $child = $prop.Name
            if ($Path) { $child = "$Path.$($prop.Name)" }
            ConvertTo-Flat $prop.Value $child $Result
        }
        return
    }
    if ($Node -is [System.Array]) {
        if (@($Node | Where-Object { $_ -is [System.Management.Automation.PSCustomObject] }).Count -gt 0) {
            for ($i = 0; $i -lt $Node.Count; $i++) { ConvertTo-Flat $Node[$i] "$Path[$i]" $Result }
        }
        else { $Result[$Path] = ((@($Node) | ForEach-Object { [string]$_ } | Sort-Object) -join ', ') }
        return
    }
    $Result[$Path] = [string]$Node
}
function Read-Export ([string] $Folder) {
    $map = @{}
    foreach ($f in (Get-ChildItem -LiteralPath $Folder -Filter '*.json' | Where-Object { $_.Name -ne 'NamedLocations.json' })) {
        $obj = Get-Content -LiteralPath $f.FullName -Raw -Encoding UTF8 | ConvertFrom-Json
        $map[[string]$obj.id] = $obj
    }
    return $map
}

if ($CompareTo) {
    $old = Read-Export $CompareTo
    $new = Read-Export $folder
    $changes = New-Object System.Collections.Generic.List[object]
    foreach ($id in $new.Keys) {
        if (-not $old.ContainsKey($id)) {
            $changes.Add([pscustomobject][ordered]@{ Change = 'Added'; Policy = [string]$new[$id].displayName; Property = ''; Old = ''; New = [string]$new[$id].state; Id = $id })
            continue
        }
        $a = @{}; ConvertTo-Flat $old[$id] '' $a
        $b = @{}; ConvertTo-Flat $new[$id] '' $b
        foreach ($k in (@($a.Keys) + @($b.Keys) | Sort-Object -Unique)) {
            $ov = ''; $nv = ''
            if ($a.ContainsKey($k)) { $ov = $a[$k] }
            if ($b.ContainsKey($k)) { $nv = $b[$k] }
            if ($ov -ne $nv) {
                $changes.Add([pscustomobject][ordered]@{ Change = 'Changed'; Policy = [string]$new[$id].displayName; Property = $k; Old = $ov; New = $nv; Id = $id })
            }
        }
    }
    foreach ($id in $old.Keys) {
        if (-not $new.ContainsKey($id)) {
            $changes.Add([pscustomobject][ordered]@{ Change = 'Removed'; Policy = [string]$old[$id].displayName; Property = ''; Old = [string]$old[$id].state; New = ''; Id = $id })
        }
    }
    $changes | Export-Csv -Path (Join-Path $folder 'Changes.csv') -Delimiter ';' -Encoding UTF8 -NoTypeInformation
    Write-Host "Compared with $CompareTo"
    if ($changes.Count -eq 0) { Write-Host 'No changes.' }
    else { $changes | Select-Object Change, Policy, Property, Old, New | Format-Table -AutoSize -Wrap | Out-Host }
}

Write-Host ''
Write-Host "Written: $folder"
