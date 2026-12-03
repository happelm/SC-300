<#
.SYNOPSIS
    Lists every Microsoft Entra role assignment in the tenant - active and eligible, direct and through
    groups, with scope - and flags the ones an audit asks about.

.DESCRIPTION
    The admin center shows role assignments one role or one user at a time. An access review of
    administrators needs the whole picture in one list: who holds which role, permanently or just in
    time, on the whole tenant or only on an administrative unit or one app, and through which group.

    The script reads
      - active assignments    roleManagement/directory/roleAssignmentScheduleInstances
                              (permanent and currently activated PIM assignments)
      - eligible assignments  roleManagement/directory/roleEligibilityScheduleInstances
    and expands every group that holds a role: its current members (transitive) and, for groups
    managed by PIM for Groups, the members that are only eligible.

    One CSV row per person (or service principal) and role.

    Columns
      Role, Privileged          Microsoft marks some roles as privileged (beta isPrivileged).
      Assignment                Active or Eligible.
      Duration                  Permanent, or the end date.
      Activated                 Yes when the active assignment comes from a PIM activation.
      Principal, Type, UPN      User, Guest, Service principal.
      Via group                 Name of the group that carries the role - empty for direct assignments.
      Group membership          Member, or Eligible member (PIM for Groups).
      Scope                     Tenant, Administrative unit: <name>, or the object the role is scoped to.
      Flags                     Permanent privileged role, Guest with role, Service principal with role.

    Every request is GET. Nothing is changed in the tenant.

.PARAMETER PrivilegedOnly
    Only roles that Microsoft marks as privileged.

.PARAMETER OutputFolder
    Folder for the CSV file. Default: the current folder.

.PARAMETER TenantId
    Tenant for app-only sign-in (with -ClientId and -CertificateThumbprint), or to pick the tenant
    of an interactive sign-in.

.PARAMETER ClientId
    App registration for unattended runs. Needs the application permissions listed under Scopes.

.PARAMETER CertificateThumbprint
    Certificate of that app registration in the current user's certificate store.

.EXAMPLE
    .\Get-EntraPrivilegedRoleReport.ps1

.EXAMPLE
    .\Get-EntraPrivilegedRoleReport.ps1 -PrivilegedOnly -OutputFolder 'C:\Temp\Roles'

.NOTES
    Version : 1.0 (2026-12-03)
    Requires: Microsoft.Graph.Authentication 2.x, Windows PowerShell 5.1 or PowerShell 7
    Scopes  : RoleManagement.Read.Directory, Directory.Read.All,
              PrivilegedEligibilitySchedule.ReadWrite.AzureADGroup (the script only reads; in tests the PIM for
              Groups endpoints returned 403 with the documented Read permission)
    Role    : Global Reader or Privileged Role Administrator
    Graph   : v1.0 - roleAssignmentScheduleInstances, roleEligibilityScheduleInstances, groups/transitiveMembers,
              identityGovernance/privilegedAccess/group/eligibilityScheduleInstances
              beta - roleDefinitions (isPrivileged)
#>
param(
    [switch] $PrivilegedOnly,
    [string] $OutputFolder = (Get-Location).Path,
    [string] $TenantId,
    [string] $ClientId,
    [string] $CertificateThumbprint
)

$ErrorActionPreference = 'Stop'
$scopes = 'RoleManagement.Read.Directory', 'Directory.Read.All', 'PrivilegedEligibilitySchedule.ReadWrite.AzureADGroup'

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
$beta  = 'https://graph.microsoft.com/beta'

# GET with paging: follows @odata.nextLink until the last page
function Get-GraphAll ([string] $Uri) {
    while ($Uri) {
        $page = Invoke-MgGraphRequest -Method GET -Uri $Uri -OutputType HashTable
        foreach ($item in $page.value) { $item }
        $Uri = $page.'@odata.nextLink'
    }
}

function Format-Date ($Value) {
    if (-not $Value) { return '' }
    if ($Value -isnot [datetime]) {
        $Value = [datetime]::Parse([string]$Value, [Globalization.CultureInfo]::InvariantCulture, [Globalization.DateTimeStyles]::AdjustToUniversal)
    }
    return $Value.ToLocalTime().ToString('yyyy-MM-dd HH:mm')
}

# Directory object by ID, cached (display name and type)
$objectCache = @{}
function Get-DirectoryObject ([string] $Id) {
    if (-not $Id) { return $null }
    if (-not $objectCache.ContainsKey($Id)) {
        try { $objectCache[$Id] = Invoke-MgGraphRequest -Method GET -Uri "$graph/directoryObjects/$Id" -OutputType HashTable }
        catch { $objectCache[$Id] = @{ id = $Id; displayName = $Id; '@odata.type' = '' } }
    }
    return $objectCache[$Id]
}

function Get-PrincipalType ($Principal) {
    $type = [string]$Principal.'@odata.type'
    if ($type -like '*group') { return 'Group' }
    if ($type -like '*servicePrincipal') { return 'Service principal' }
    if ($type -like '*user') {
        if ([string]$Principal.userPrincipalName -like '*#EXT#*' -or $Principal.userType -eq 'Guest') { return 'Guest' }
        return 'User'
    }
    return $type.Replace('#microsoft.graph.', '')
}

$scopeCache = @{}
function Get-ScopeName ([string] $DirectoryScopeId) {
    if (-not $DirectoryScopeId -or $DirectoryScopeId -eq '/') { return 'Tenant' }
    if ($scopeCache.ContainsKey($DirectoryScopeId)) { return $scopeCache[$DirectoryScopeId] }
    $name = $DirectoryScopeId
    if ($DirectoryScopeId -like '/administrativeUnits/*') {
        $auId = $DirectoryScopeId.Split('/')[-1]
        try { $name = 'Administrative unit: ' + (Invoke-MgGraphRequest -Method GET -Uri "$graph/directory/administrativeUnits/$auId`?`$select=displayName" -OutputType HashTable).displayName }
        catch { $name = "Administrative unit: $auId" }
    }
    else {
        $obj = Get-DirectoryObject $DirectoryScopeId.TrimStart('/')
        $name = '{0}: {1}' -f ([string]$obj.'@odata.type').Replace('#microsoft.graph.', ''), $obj.displayName
    }
    $scopeCache[$DirectoryScopeId] = $name
    return $name
}

# 1. Role definitions (beta for isPrivileged)
$roles = @{}
foreach ($d in (Get-GraphAll "$beta/roleManagement/directory/roleDefinitions?`$select=id,displayName,isPrivileged,isBuiltIn")) {
    $roles[[string]$d.id] = $d
}

# 2. Active and eligible assignments
$active   = @(Get-GraphAll "$graph/roleManagement/directory/roleAssignmentScheduleInstances?`$expand=principal")
$eligible = @(Get-GraphAll "$graph/roleManagement/directory/roleEligibilityScheduleInstances?`$expand=principal")
Write-Host "Active assignments: $($active.Count), eligible assignments: $($eligible.Count)"

$rows = New-Object System.Collections.Generic.List[object]

function Add-Row ($Instance, [string] $Assignment, $Principal, [string] $ViaGroup, [string] $GroupMembership) {
    $role = $roles[[string]$Instance.roleDefinitionId]
    $roleName = [string]$Instance.roleDefinitionId
    $privileged = ''
    if ($role) {
        $roleName = $role.displayName
        if ($null -ne $role.isPrivileged) { $privileged = $(if ($role.isPrivileged) { 'Yes' } else { 'No' }) }
    }
    if ($PrivilegedOnly -and $privileged -ne 'Yes') { return }
    $type = Get-PrincipalType $Principal
    $duration = 'Permanent'
    if ($Instance.endDateTime) { $duration = 'Until ' + (Format-Date $Instance.endDateTime) }
    $activated = ''
    if ($Assignment -eq 'Active' -and $Instance.assignmentType -eq 'Activated') { $activated = 'Yes' }
    if ($GroupMembership -eq 'Eligible member (PIM for Groups)') { $activated = '' }

    $flags = @()
    if ($privileged -eq 'Yes' -and $Assignment -eq 'Active' -and $duration -eq 'Permanent' -and $activated -ne 'Yes' -and $GroupMembership -ne 'Eligible member (PIM for Groups)') { $flags += 'Permanent privileged role' }
    if ($type -eq 'Guest') { $flags += 'Guest with role' }
    if ($type -eq 'Service principal') { $flags += 'Service principal with role' }

    $rows.Add([pscustomobject][ordered]@{
        'Role'             = $roleName
        'Privileged'       = $privileged
        'Assignment'       = $Assignment
        'Duration'         = $duration
        'Activated'        = $activated
        'Principal'        = [string]$Principal.displayName
        'Type'             = $type
        'UPN'              = [string]$Principal.userPrincipalName
        'Via group'        = $ViaGroup
        'Group membership' = $GroupMembership
        'Scope'            = Get-ScopeName ([string]$Instance.directoryScopeId)
        'Flags'            = ($flags -join ', ')
        'Principal ID'     = [string]$Principal.id
    })
}

# 3. Expand groups: current members plus members that are only eligible through PIM for Groups
$groupMembers = @{}
$groupEligible = @{}
function Expand-Group ([string] $GroupId) {
    if (-not $groupMembers.ContainsKey($GroupId)) {
        $groupMembers[$GroupId] = @(Get-GraphAll "$graph/groups/$GroupId/transitiveMembers?`$select=id,displayName,userPrincipalName,userType")
        $eligibleMembers = @()
        try {
            $instances = @(Get-GraphAll "$graph/identityGovernance/privilegedAccess/group/eligibilityScheduleInstances?`$filter=groupId eq '$GroupId'")
            foreach ($i in $instances) {
                if ($i.accessId -eq 'member') { $eligibleMembers += (Get-DirectoryObject ([string]$i.principalId)) }
            }
        }
        catch { Write-Verbose "No PIM for Groups data for group $GroupId" }
        $groupEligible[$GroupId] = $eligibleMembers
    }
}

foreach ($set in @(@{ Name = 'Active'; Items = $active }, @{ Name = 'Eligible'; Items = $eligible })) {
    foreach ($inst in $set.Items) {
        $principal = $inst.principal
        if (-not $principal) { $principal = Get-DirectoryObject ([string]$inst.principalId) }
        if ((Get-PrincipalType $principal) -eq 'Group') {
            $gid = [string]$principal.id
            Expand-Group $gid
            if ($groupMembers[$gid].Count -eq 0 -and $groupEligible[$gid].Count -eq 0) {
                Add-Row $inst $set.Name $principal '' 'Group without members'
            }
            foreach ($m in $groupMembers[$gid]) { Add-Row $inst $set.Name $m ([string]$principal.displayName) 'Member' }
            foreach ($m in $groupEligible[$gid]) { Add-Row $inst $set.Name $m ([string]$principal.displayName) 'Eligible member (PIM for Groups)' }
        }
        else {
            Add-Row $inst $set.Name $principal '' ''
        }
    }
}

# 4. Summary and CSV
$sorted = @($rows | Sort-Object { $_.Privileged -ne 'Yes' }, Role, Assignment, Principal)
Write-Host ''
$rows | Group-Object Role | Sort-Object Count -Descending |
    ForEach-Object { [pscustomobject]@{ Role = $_.Name; Active = @($_.Group | Where-Object Assignment -eq 'Active').Count; Eligible = @($_.Group | Where-Object Assignment -eq 'Eligible').Count } } |
    Format-Table -AutoSize | Out-Host

$ga = @($rows | Where-Object { $_.Role -eq 'Global Administrator' -and $_.Assignment -eq 'Active' } | Select-Object -ExpandProperty 'Principal ID' -Unique)
Write-Host ("Global Administrators active right now: {0} (Microsoft recommends fewer than five)" -f $ga.Count)
foreach ($f in 'Permanent privileged role', 'Guest with role', 'Service principal with role') {
    $n = @($rows | Where-Object { ($_.Flags -split ', ') -contains $f }).Count
    Write-Host ("{0,-30} {1}" -f $f, $n)
}

New-Item -Path $OutputFolder -ItemType Directory -Force | Out-Null
$csvFile = Join-Path $OutputFolder ('EntraPrivilegedRoles-{0}.csv' -f (Get-Date -Format 'yyyyMMdd-HHmm'))
$sorted | Export-Csv -Path $csvFile -Delimiter ';' -Encoding UTF8 -NoTypeInformation
Write-Host ''
Write-Host "Written: $csvFile"
