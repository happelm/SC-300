<#
.SYNOPSIS
    Finds guests and users who have not signed in for a while, invitations nobody accepted, and
    accounts that never signed in - and disables selected inactive guests with preview, CSV log
    and undo.

.DESCRIPTION
    signInActivity is not shown in the user list of the admin center, and guests pile up: every
    project, every partner, every test invitation leaves an account behind. This script reads all
    users with their last interactive and non-interactive sign-in and writes one CSV row per account
    that needs a look.

    Status
      Inactive            Last sign-in older than -InactiveDays.
      Never signed in     No sign-in at all, account older than -InactiveDays.
      Pending invitation  Guest who has not redeemed the invitation for more than -PendingDays.
      Active              Only listed with -IncludeActive.

    Modes
      Report  : default, read-only.
      Disable : -DisableGuests - sets accountEnabled = false for the GUESTS in the report (status
                Inactive, Never signed in or Pending invitation). Member accounts are never changed.
                Preview with -WhatIf. Every change is written to a CSV log.
      Undo    : -UndoCsv <log> - enables every account with Result = Disabled again.

    Disabling is the reversible first step; delete guests only after they stayed disabled for a while.
    Users who sign in only to apps that don't report to Entra (rare) look inactive - check before you act.

.PARAMETER InactiveDays
    Days without sign-in after which an account counts as inactive. Default 90.

.PARAMETER PendingDays
    Days after which an unredeemed invitation is reported. Default 30.

.PARAMETER UserType
    All (default), Guest or Member.

.PARAMETER IncludeActive
    Also write active accounts to the CSV.

.PARAMETER DisableGuests
    Disable the guests in the report (see Modes).

.PARAMETER UndoCsv
    CSV log of an earlier -DisableGuests run.

.PARAMETER Force
    Disable without the y/N question after the preview. -WhatIf still only previews.

.PARAMETER OutputFolder
    Folder for the CSV files. Default: the current folder.

.PARAMETER TenantId
    Tenant for app-only sign-in (with -ClientId and -CertificateThumbprint), or to pick the tenant
    of an interactive sign-in.

.PARAMETER ClientId
    App registration for unattended report runs. Needs User.Read.All and AuditLog.Read.All as
    application permissions.

.PARAMETER CertificateThumbprint
    Certificate of that app registration in the current user's certificate store.

.EXAMPLE
    .\Get-EntraInactiveAccounts.ps1 -InactiveDays 90

.EXAMPLE
    .\Get-EntraInactiveAccounts.ps1 -UserType Guest -InactiveDays 1 -DisableGuests -WhatIf

.EXAMPLE
    .\Get-EntraInactiveAccounts.ps1 -UndoCsv .\EntraGuestsDisabled-20261203-1030.csv

.NOTES
    Version : 1.0 (2026-12-03)
    Requires: Microsoft.Graph.Authentication 2.x, Windows PowerShell 5.1 or PowerShell 7,
              Microsoft Entra ID P1 or P2 (signInActivity)
    Scopes  : Report - User.Read.All, AuditLog.Read.All
              Disable/Undo - User.ReadWrite.All, AuditLog.Read.All
    Role    : Report - Global Reader or Reports Reader. Disable - User Administrator
    Graph   : v1.0 - users (signInActivity, externalUserState), PATCH users/{id} accountEnabled
    signInActivity is updated with a delay of up to a few hours; a sign-in from a minute ago may not show yet.
#>
[CmdletBinding(SupportsShouldProcess = $true)]
param(
    [int] $InactiveDays = 90,
    [int] $PendingDays = 30,
    [ValidateSet('All', 'Guest', 'Member')]
    [string] $UserType = 'All',
    [switch] $IncludeActive,
    [switch] $DisableGuests,
    [string] $UndoCsv,
    [switch] $Force,
    [string] $OutputFolder = (Get-Location).Path,
    [string] $TenantId,
    [string] $ClientId,
    [string] $CertificateThumbprint
)

$ErrorActionPreference = 'Stop'
$scopes = 'User.Read.All', 'AuditLog.Read.All'
if ($DisableGuests -or $UndoCsv) { $scopes = 'User.ReadWrite.All', 'AuditLog.Read.All' }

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

function Set-AccountEnabled ([string] $Id, [bool] $Enabled) {
    $body = @{ accountEnabled = $Enabled } | ConvertTo-Json
    Invoke-MgGraphRequest -Method PATCH -Uri "$graph/users/$Id" -Body $body -ContentType 'application/json' | Out-Null
}

# ---------- Undo ----------
if ($UndoCsv) {
    $undoRows = @(Import-Csv -LiteralPath $UndoCsv -Delimiter ';' | Where-Object { $_.Result -eq 'Disabled' })
    Write-Host "Accounts to enable again: $($undoRows.Count)"
    $log = New-Object System.Collections.Generic.List[object]
    foreach ($r in $undoRows) {
        $result = 'Enabled'
        if ($PSCmdlet.ShouldProcess($r.UPN, 'Enable account')) {
            try { Set-AccountEnabled $r.'User ID' $true } catch { $result = "Failed: $($_.Exception.Message)" }
        }
        else { $result = 'WhatIf' }
        $log.Add([pscustomobject][ordered]@{ Name = $r.Name; UPN = $r.UPN; 'User ID' = $r.'User ID'; Result = $result })
    }
    $log | Format-Table -AutoSize | Out-Host
    $logFile = Join-Path $OutputFolder ('EntraGuestsEnabled-{0}.csv' -f (Get-Date -Format 'yyyyMMdd-HHmm'))
    $log | Export-Csv -Path $logFile -Delimiter ';' -Encoding UTF8 -NoTypeInformation
    Write-Host "Written: $logFile"
    return
}

# GET with paging: follows @odata.nextLink until the last page
function Get-GraphAll ([string] $Uri) {
    while ($Uri) {
        $page = Invoke-MgGraphRequest -Method GET -Uri $Uri -OutputType HashTable
        foreach ($item in $page.value) { $item }
        $Uri = $page.'@odata.nextLink'
    }
}
function ConvertTo-Date ($Value) {
    if ($Value -is [datetime]) { return $Value.ToUniversalTime() }
    if ($Value) { return [datetime]::Parse([string]$Value, [Globalization.CultureInfo]::InvariantCulture, [Globalization.DateTimeStyles]::AdjustToUniversal) }
    return [datetime]::MinValue
}
function Format-Date ([datetime] $Value) {
    if ($Value.Year -gt 1) { return $Value.ToLocalTime().ToString('yyyy-MM-dd HH:mm') }
    return ''
}

# ---------- Read ----------
$uri = "$graph/users?`$select=id,displayName,userPrincipalName,mail,userType,accountEnabled,createdDateTime,externalUserState,externalUserStateChangeDateTime,assignedLicenses,signInActivity"
if ($UserType -ne 'All') { $uri += "&`$filter=userType eq '$UserType'" }
$users = @(Get-GraphAll $uri)
Write-Host "Accounts read: $($users.Count)"

$now = (Get-Date).ToUniversalTime()
$inactiveCutoff = $now.AddDays(-$InactiveDays)
$pendingCutoff  = $now.AddDays(-$PendingDays)
$rows = New-Object System.Collections.Generic.List[object]

foreach ($u in $users) {
    $created = ConvertTo-Date $u.createdDateTime
    $interactive = [datetime]::MinValue
    $nonInteractive = [datetime]::MinValue
    if ($u.signInActivity) {
        $interactive    = ConvertTo-Date $u.signInActivity.lastSignInDateTime
        $nonInteractive = ConvertTo-Date $u.signInActivity.lastNonInteractiveSignInDateTime
    }
    $last = $interactive
    if ($nonInteractive -gt $last) { $last = $nonInteractive }

    $status = 'Active'
    $days = ''
    if ($u.userType -eq 'Guest' -and $u.externalUserState -eq 'PendingAcceptance') {
        $since = ConvertTo-Date $u.externalUserStateChangeDateTime
        if ($since.Year -le 1) { $since = $created }
        $days = [int][math]::Floor(($now - $since).TotalDays)
        if ($since -lt $pendingCutoff) { $status = 'Pending invitation' }
    }
    elseif ($last.Year -le 1) {
        $days = [int][math]::Floor(($now - $created).TotalDays)
        if ($created -lt $inactiveCutoff) { $status = 'Never signed in' }
    }
    else {
        $days = [int][math]::Floor(($now - $last).TotalDays)
        if ($last -lt $inactiveCutoff) { $status = 'Inactive' }
    }
    if ($status -eq 'Active' -and -not $IncludeActive) { continue }

    $rows.Add([pscustomobject][ordered]@{
        'Status'               = $status
        'Days'                 = $days
        'Type'                 = [string]$u.userType
        'Name'                 = [string]$u.displayName
        'UPN'                  = [string]$u.userPrincipalName
        'Mail'                 = [string]$u.mail
        'Enabled'              = [string]$u.accountEnabled
        'Licenses'             = @($u.assignedLicenses).Where({ $_ }).Count
        'Last sign-in'         = Format-Date $interactive
        'Last non-interactive' = Format-Date $nonInteractive
        'Created'              = Format-Date $created
        'Invitation'           = [string]$u.externalUserState
        'User ID'              = [string]$u.id
    })
}

$order = @{ 'Pending invitation' = 1; 'Never signed in' = 2; 'Inactive' = 3; 'Active' = 4 }
$sorted = @($rows | Sort-Object { $order[$_.Status] }, Type, @{ Expression = { [int]$_.Days }; Descending = $true })

Write-Host ''
$rows | Group-Object Status, Type | Sort-Object Name |
    ForEach-Object { [pscustomobject]@{ 'Status, type' = $_.Name; Accounts = $_.Count } } | Format-Table -AutoSize | Out-Host
$licensed = @($rows | Where-Object { $_.Status -ne 'Active' -and $_.Licenses -gt 0 }).Count
Write-Host "Inactive accounts that still hold licenses: $licensed"

$csvFile = Join-Path $OutputFolder ('EntraInactiveAccounts-{0}.csv' -f (Get-Date -Format 'yyyyMMdd-HHmm'))
$sorted | Export-Csv -Path $csvFile -Delimiter ';' -Encoding UTF8 -NoTypeInformation
Write-Host "Written: $csvFile"

if (-not $DisableGuests) { return }

# ---------- Disable guests ----------
$plan = @($sorted | Where-Object { $_.Type -eq 'Guest' -and $_.Status -ne 'Active' -and $_.Enabled -eq 'True' })
if ($plan.Count -eq 0) { Write-Host 'No enabled guest in the report - nothing to disable.'; return }

Write-Host ''
Write-Host 'Guests to disable:'
$plan | Select-Object Status, Days, Name, UPN | Format-Table -AutoSize | Out-Host
if ($WhatIfPreference) { Write-Host "WhatIf: $($plan.Count) guest(s) would be disabled. Nothing changed."; return }
if (-not $Force) {
    $answer = Read-Host "Disable $($plan.Count) guest(s)? (y/N)"
    if ($answer -notmatch '^(y|yes|j|ja)$') { Write-Host 'Cancelled. Nothing changed.'; return }
}

$log = New-Object System.Collections.Generic.List[object]
foreach ($p in $plan) {
    $result = 'Disabled'
    try { Set-AccountEnabled $p.'User ID' $false } catch { $result = "Failed: $($_.Exception.Message)" }
    $log.Add([pscustomobject][ordered]@{ Status = $p.Status; Name = $p.Name; UPN = $p.UPN; 'User ID' = $p.'User ID'; Result = $result })
}
$log | Format-Table -AutoSize | Out-Host
$logFile = Join-Path $OutputFolder ('EntraGuestsDisabled-{0}.csv' -f (Get-Date -Format 'yyyyMMdd-HHmm'))
$log | Export-Csv -Path $logFile -Delimiter ';' -Encoding UTF8 -NoTypeInformation
Write-Host "Written: $logFile"
Write-Host "Undo: .\Get-EntraInactiveAccounts.ps1 -UndoCsv `"$logFile`""
