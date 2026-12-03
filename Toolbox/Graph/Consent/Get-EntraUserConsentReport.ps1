<#
.SYNOPSIS
    Lists every delegated permission grant (user and admin consent) with the app, its publisher, the
    user and the scopes, flags risky ones - and revokes selected user consents with preview, CSV log
    and undo.

.DESCRIPTION
    The admin center shows consents per enterprise app (Enterprise apps -> app -> Permissions) and has
    no button to remove a user's consent. After a consent-phishing incident you need the opposite view:
    every grant in the tenant, which ones carry mail, files or offline access, and a way to take them
    back. This script reads all oauth2PermissionGrants and writes one CSV row per grant.

    Columns
      Consent        User (consentType Principal) or Admin (AllPrincipals - for every user).
      App, Publisher Client app, verified publisher, and whether the app belongs to another tenant.
      User           The user who consented (empty for admin consent).
      API            Resource the scopes belong to (Microsoft Graph, your own API ...).
      Scopes         The granted delegated permissions.
      Risky scopes   Scopes that read or send mail, files, chats, calendars, contacts, the directory,
                     or keep access alive (offline_access).
      Flags          Risky scopes, Unverified publisher, Other tenant.

    Modes
      Report : default, read-only.
      Revoke : -Revoke -ClientApp <name or appId> [-UserPrincipalName <upn>] - deletes the matching
               USER consents. Admin consents only with -IncludeAdminConsent. Preview with -WhatIf.
               Every deleted grant is written to a CSV log.
      Undo   : -UndoCsv <log> - creates every grant with Result = Revoked again.

    Revoking a grant does not end sessions that already have tokens. After an incident also revoke
    the user's sessions and disable the app (Enterprise apps -> Properties -> Enabled for users to sign in).

.PARAMETER Revoke
    Delete the user consents that match -ClientApp (and -UserPrincipalName).

.PARAMETER ClientApp
    Display name or application (client) ID of the app whose grants are revoked.

.PARAMETER UserPrincipalName
    Only revoke the consent of this user.

.PARAMETER IncludeAdminConsent
    Also revoke admin consent (AllPrincipals) of the app - affects every user.

.PARAMETER UndoCsv
    CSV log of an earlier -Revoke run. Recreates every grant with Result = Revoked.

.PARAMETER Force
    Revoke without the y/N question after the preview. -WhatIf still only previews.

.PARAMETER OutputFolder
    Folder for the CSV files. Default: the current folder.

.PARAMETER TenantId
    Tenant for app-only sign-in (with -ClientId and -CertificateThumbprint), or to pick the tenant
    of an interactive sign-in.

.PARAMETER ClientId
    App registration for unattended report runs. Needs DelegatedPermissionGrant.Read.All,
    Application.Read.All and User.Read.All as application permissions.

.PARAMETER CertificateThumbprint
    Certificate of that app registration in the current user's certificate store.

.EXAMPLE
    .\Get-EntraUserConsentReport.ps1

.EXAMPLE
    .\Get-EntraUserConsentReport.ps1 -Revoke -ClientApp 'Graph Explorer' -UserPrincipalName 'AlexW@contoso.onmicrosoft.com' -WhatIf

.EXAMPLE
    .\Get-EntraUserConsentReport.ps1 -UndoCsv .\EntraConsentRevoke-20261203-1015.csv

.NOTES
    Version : 1.0 (2026-12-03)
    Requires: Microsoft.Graph.Authentication 2.x, Windows PowerShell 5.1 or PowerShell 7
    Scopes  : Report - DelegatedPermissionGrant.Read.All, Application.Read.All, User.Read.All
              Revoke/Undo - DelegatedPermissionGrant.ReadWrite.All, Application.Read.All, User.Read.All
    Role    : Report - Global Reader. Revoke - Cloud Application Administrator or Application Administrator
    Graph   : v1.0 - oauth2PermissionGrants (GET, DELETE, POST), servicePrincipals, users
#>
[CmdletBinding(SupportsShouldProcess = $true)]
param(
    [switch] $Revoke,
    [string] $ClientApp,
    [string] $UserPrincipalName,
    [switch] $IncludeAdminConsent,
    [string] $UndoCsv,
    [switch] $Force,
    [string] $OutputFolder = (Get-Location).Path,
    [string] $TenantId,
    [string] $ClientId,
    [string] $CertificateThumbprint
)

$ErrorActionPreference = 'Stop'
if ($Revoke -and -not $ClientApp) { throw '-Revoke needs -ClientApp.' }
$change = ($Revoke -or $UndoCsv)
$scopes = 'DelegatedPermissionGrant.Read.All', 'Application.Read.All', 'User.Read.All'
if ($change) { $scopes = 'DelegatedPermissionGrant.ReadWrite.All', 'Application.Read.All', 'User.Read.All' }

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
New-Item -Path $OutputFolder -ItemType Directory -Force | Out-Null

# GET with paging: follows @odata.nextLink until the last page
function Get-GraphAll ([string] $Uri) {
    while ($Uri) {
        $page = Invoke-MgGraphRequest -Method GET -Uri $Uri -OutputType HashTable
        foreach ($item in $page.value) { $item }
        $Uri = $page.'@odata.nextLink'
    }
}

# ---------- Undo ----------
if ($UndoCsv) {
    $undoRows = @(Import-Csv -LiteralPath $UndoCsv -Delimiter ';' | Where-Object { $_.Result -eq 'Revoked' })
    Write-Host "Grants to recreate: $($undoRows.Count)"
    $log = New-Object System.Collections.Generic.List[object]
    foreach ($r in $undoRows) {
        $body = @{ clientId = $r.ClientSpId; consentType = $r.ConsentType; resourceId = $r.ResourceSpId; scope = $r.Scope }
        if ($r.ConsentType -eq 'Principal') { $body.principalId = $r.PrincipalId }
        $result = 'Recreated'
        if ($PSCmdlet.ShouldProcess("$($r.App) / $($r.User) / $($r.Scope)", 'Recreate grant')) {
            try { Invoke-MgGraphRequest -Method POST -Uri "$graph/oauth2PermissionGrants" -Body ($body | ConvertTo-Json) -ContentType 'application/json' | Out-Null }
            catch { $result = "Failed: $($_.Exception.Message)" }
        }
        else { $result = 'WhatIf' }
        $log.Add([pscustomobject][ordered]@{ App = $r.App; User = $r.User; API = $r.API; Scope = $r.Scope; Result = $result })
    }
    $log | Format-Table -AutoSize | Out-Host
    $logFile = Join-Path $OutputFolder ('EntraConsentUndo-{0}.csv' -f (Get-Date -Format 'yyyyMMdd-HHmm'))
    $log | Export-Csv -Path $logFile -Delimiter ';' -Encoding UTF8 -NoTypeInformation
    Write-Host "Written: $logFile"
    return
}

# ---------- Read ----------
$riskPattern = '^(Mail\.|Files\.|Sites\.|Calendars\.|Contacts\.|Chat\.|ChannelMessage\.|Notes\.|Tasks\.|MailboxSettings\.|People\.Read|Directory\.|Group\.ReadWrite|User\.Read\.All|User\.ReadWrite|User\.ReadBasic\.All|EWS\.|IMAP\.|POP\.|EAS\.|SMTP\.|offline_access$)'

$spCache = @{}
function Get-ServicePrincipal ([string] $Id) {
    if (-not $spCache.ContainsKey($Id)) {
        try { $spCache[$Id] = Invoke-MgGraphRequest -Method GET -Uri "$graph/servicePrincipals/$Id`?`$select=id,appId,displayName,appOwnerOrganizationId,verifiedPublisher,publisherName" -OutputType HashTable }
        catch { $spCache[$Id] = @{ id = $Id; displayName = $Id } }
    }
    return $spCache[$Id]
}
$userCache = @{}
function Get-UserUpn ([string] $Id) {
    if (-not $Id) { return '' }
    if (-not $userCache.ContainsKey($Id)) {
        try { $userCache[$Id] = [string](Invoke-MgGraphRequest -Method GET -Uri "$graph/users/$Id`?`$select=userPrincipalName" -OutputType HashTable).userPrincipalName }
        catch { $userCache[$Id] = $Id }
    }
    return $userCache[$Id]
}

$grants = @(Get-GraphAll "$graph/oauth2PermissionGrants")
Write-Host "Delegated permission grants: $($grants.Count)"

$rows = New-Object System.Collections.Generic.List[object]
foreach ($g in $grants) {
    $client = Get-ServicePrincipal ([string]$g.clientId)
    $api    = Get-ServicePrincipal ([string]$g.resourceId)
    $scopeList = @(([string]$g.scope).Split(' ') | Where-Object { $_ } | Sort-Object -Unique)
    $risky = @($scopeList | Where-Object { $_ -match $riskPattern })
    $publisher = ''
    if ($client.verifiedPublisher -and $client.verifiedPublisher.displayName) { $publisher = [string]$client.verifiedPublisher.displayName }
    $otherTenant = ($client.appOwnerOrganizationId -and [string]$client.appOwnerOrganizationId -ne [string]$ctx.TenantId)

    $flags = @()
    if ($risky.Count -gt 0) { $flags += 'Risky scopes' }
    if (-not $publisher -and $otherTenant) { $flags += 'Unverified publisher' }
    if ($otherTenant) { $flags += 'Other tenant' }

    $consent = 'Admin'
    if ($g.consentType -eq 'Principal') { $consent = 'User' }

    $rows.Add([pscustomobject][ordered]@{
        'Consent'          = $consent
        'App'              = [string]$client.displayName
        'Verified publisher' = $publisher
        'User'             = Get-UserUpn ([string]$g.principalId)
        'API'              = [string]$api.displayName
        'Scopes'           = ($scopeList -join ' ')
        'Risky scopes'     = ($risky -join ' ')
        'Flags'            = ($flags -join ', ')
        'App ID'           = [string]$client.appId
        'Grant ID'         = [string]$g.id
        'ClientSpId'       = [string]$g.clientId
        'ResourceSpId'     = [string]$g.resourceId
        'PrincipalId'      = [string]$g.principalId
        'ConsentType'      = [string]$g.consentType
    })
}

# ---------- Report ----------
if (-not $Revoke) {
    $sorted = @($rows | Sort-Object { $_.'Risky scopes' -eq '' }, Consent, App, User)
    Write-Host ''
    $rows | Group-Object Consent | ForEach-Object { [pscustomobject]@{ Consent = $_.Name; Grants = $_.Count } } | Format-Table -AutoSize | Out-Host
    foreach ($f in 'Risky scopes', 'Unverified publisher', 'Other tenant') {
        $n = @($rows | Where-Object { ($_.Flags -split ', ') -contains $f }).Count
        Write-Host ("{0,-22} {1}" -f $f, $n)
    }
    $userRisky = @($sorted | Where-Object { $_.Consent -eq 'User' -and $_.'Risky scopes' })
    if ($userRisky.Count -gt 0) {
        Write-Host ''
        Write-Host 'User consents with risky scopes:'
        $userRisky | Select-Object App, User, 'Risky scopes', Flags | Format-Table -AutoSize | Out-Host
    }
    $csvFile = Join-Path $OutputFolder ('EntraConsents-{0}.csv' -f (Get-Date -Format 'yyyyMMdd-HHmm'))
    $sorted | Export-Csv -Path $csvFile -Delimiter ';' -Encoding UTF8 -NoTypeInformation
    Write-Host "Written: $csvFile"
    return
}

# ---------- Revoke ----------
$plan = @($rows | Where-Object {
    ($_.App -eq $ClientApp -or $_.'App ID' -eq $ClientApp) -and
    ($IncludeAdminConsent -or $_.Consent -eq 'User') -and
    (-not $UserPrincipalName -or $_.User -eq $UserPrincipalName)
})
if ($plan.Count -eq 0) { Write-Host "No matching grants for app '$ClientApp'."; return }

Write-Host ''
Write-Host 'Grants to revoke:'
$plan | Select-Object Consent, App, User, API, Scopes | Format-Table -AutoSize | Out-Host
if ($WhatIfPreference) { Write-Host "WhatIf: $($plan.Count) grant(s) would be revoked. Nothing changed."; return }
if (-not $Force) {
    $answer = Read-Host "Revoke $($plan.Count) grant(s)? (y/N)"
    if ($answer -notmatch '^(y|yes|j|ja)$') { Write-Host 'Cancelled. Nothing changed.'; return }
}

$log = New-Object System.Collections.Generic.List[object]
foreach ($p in $plan) {
    $result = 'Revoked'
    try { Invoke-MgGraphRequest -Method DELETE -Uri "$graph/oauth2PermissionGrants/$($p.'Grant ID')" | Out-Null }
    catch { $result = "Failed: $($_.Exception.Message)" }
    $entry = $p | Select-Object App, User, API, ClientSpId, ResourceSpId, PrincipalId, ConsentType
    $entry | Add-Member -NotePropertyName Scope -NotePropertyValue $p.Scopes
    $entry | Add-Member -NotePropertyName Result -NotePropertyValue $result
    $log.Add($entry)
}
$log | Select-Object App, User, API, Scope, Result | Format-Table -AutoSize | Out-Host
$logFile = Join-Path $OutputFolder ('EntraConsentRevoke-{0}.csv' -f (Get-Date -Format 'yyyyMMdd-HHmm'))
$log | Export-Csv -Path $logFile -Delimiter ';' -Encoding UTF8 -NoTypeInformation
Write-Host "Written: $logFile"
Write-Host "Undo: .\Get-EntraUserConsentReport.ps1 -UndoCsv `"$logFile`""
