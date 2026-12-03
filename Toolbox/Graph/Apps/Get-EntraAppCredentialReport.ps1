<#
.SYNOPSIS
    Lists every client secret and certificate of the app registrations in the tenant with its expiry
    date and owners, and flags expired, soon expiring and long-lived credentials.

.DESCRIPTION
    The admin center shows credentials app by app (App registrations -> app -> Certificates & secrets).
    An expired secret in a daemon or an integration is a classic Monday-morning outage - and nobody
    sees it coming, because nobody opens 80 app registrations to look. This script reads all of them
    at once and writes one CSV row per credential.

    Status
      Expired          End date is in the past.
      Expires soon     End date within -Days days.
      OK               Valid longer than -Days days.

    Flags (column Flags, several possible)
      Secret           A password. Prefer a certificate, or workload identity federation / managed identity.
      Valid > 1 year   Lifetime longer than 12 months - Microsoft recommends shorter-lived secrets.
      No owner         Nobody to tell when it expires.

    With -IncludeEnterpriseApps the script also reads credentials on service principals that belong to
    this tenant (typically SAML signing certificates of enterprise apps).

    Every request is GET. Nothing is changed in the tenant.

.PARAMETER Days
    Credentials that expire within this many days get the status "Expires soon". Default 30.

.PARAMETER IncludeEnterpriseApps
    Also report credentials on service principals owned by this tenant.

.PARAMETER OutputFolder
    Folder for the CSV file. Default: the current folder.

.PARAMETER TenantId
    Tenant for app-only sign-in (with -ClientId and -CertificateThumbprint), or to pick the tenant
    of an interactive sign-in.

.PARAMETER ClientId
    App registration for unattended runs. Needs the application permission Application.Read.All.

.PARAMETER CertificateThumbprint
    Certificate of that app registration in the current user's certificate store.

.EXAMPLE
    .\Get-EntraAppCredentialReport.ps1

.EXAMPLE
    .\Get-EntraAppCredentialReport.ps1 -Days 60 -IncludeEnterpriseApps

.NOTES
    Version : 1.0 (2026-12-03)
    Requires: Microsoft.Graph.Authentication 2.x, Windows PowerShell 5.1 or PowerShell 7
    Scopes  : Application.Read.All
    Role    : Global Reader, or any role that can read app registrations
    Graph   : v1.0 - applications (passwordCredentials, keyCredentials, owners), servicePrincipals
#>
param(
    [int] $Days = 30,
    [switch] $IncludeEnterpriseApps,
    [string] $OutputFolder = (Get-Location).Path,
    [string] $TenantId,
    [string] $ClientId,
    [string] $CertificateThumbprint
)

$ErrorActionPreference = 'Stop'
$scopes = 'Application.Read.All'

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

function ConvertTo-Date ($Value) {
    if ($Value -is [datetime]) { return $Value.ToUniversalTime() }
    if ($Value) { return [datetime]::Parse([string]$Value, [Globalization.CultureInfo]::InvariantCulture, [Globalization.DateTimeStyles]::AdjustToUniversal) }
    return [datetime]::MinValue
}
function Format-Date ([datetime] $Value) {
    if ($Value.Year -gt 1) { return $Value.ToLocalTime().ToString('yyyy-MM-dd') }
    return ''
}

$now  = (Get-Date).ToUniversalTime()
$rows = New-Object System.Collections.Generic.List[object]

function Add-Credentials ($Object, [string] $Kind, [string] $Owners) {
    $creds = @()
    foreach ($p in @($Object.passwordCredentials)) { if ($p) { $creds += @{ Type = 'Secret'; Cred = $p } } }
    foreach ($k in @($Object.keyCredentials)) { if ($k) { $creds += @{ Type = 'Certificate'; Cred = $k } } }
    foreach ($c in $creds) {
        $start = ConvertTo-Date $c.Cred.startDateTime
        $end   = ConvertTo-Date $c.Cred.endDateTime
        $daysLeft = [int][math]::Floor(($end - $now).TotalDays)
        $status = 'OK'
        if ($end -lt $now) { $status = 'Expired' }
        elseif ($daysLeft -le $Days) { $status = 'Expires soon' }

        $flags = @()
        if ($c.Type -eq 'Secret') { $flags += 'Secret' }
        if ($start.Year -gt 1 -and ($end - $start).TotalDays -gt 366) { $flags += 'Valid > 1 year' }
        if (-not $Owners) { $flags += 'No owner' }

        $rows.Add([pscustomobject][ordered]@{
            'Status'      = $status
            'Days left'   = $daysLeft
            'Application' = [string]$Object.displayName
            'Kind'        = $Kind
            'Credential'  = $c.Type
            'Description' = [string]$c.Cred.displayName
            'Start'       = Format-Date $start
            'End'         = Format-Date $end
            'Owners'      = $Owners
            'Flags'       = ($flags -join ', ')
            'App ID'      = [string]$Object.appId
            'Key ID'      = [string]$c.Cred.keyId
        })
    }
}

function Get-OwnerText ($Object) {
    $names = @()
    foreach ($o in @($Object.owners)) {
        if (-not $o) { continue }
        if ($o.userPrincipalName) { $names += [string]$o.userPrincipalName } else { $names += [string]$o.displayName }
    }
    return ($names -join ', ')
}

# 1. App registrations
$apps = @(Get-GraphAll "$graph/applications?`$select=id,appId,displayName,passwordCredentials,keyCredentials&`$expand=owners(`$select=id,displayName,userPrincipalName)")
Write-Host "App registrations: $($apps.Count)"
foreach ($a in $apps) { Add-Credentials $a 'App registration' (Get-OwnerText $a) }

# 2. Optional: service principals owned by this tenant (SAML signing certificates and the like)
if ($IncludeEnterpriseApps) {
    $sps = @(Get-GraphAll "$graph/servicePrincipals?`$select=id,appId,displayName,appOwnerOrganizationId,passwordCredentials,keyCredentials&`$expand=owners(`$select=id,displayName,userPrincipalName)")
    $own = @($sps | Where-Object { [string]$_.appOwnerOrganizationId -eq [string]$ctx.TenantId -and (@($_.passwordCredentials).Count + @($_.keyCredentials).Count) -gt 0 })
    Write-Host "Enterprise apps of this tenant with credentials: $($own.Count)"
    foreach ($s in $own) { Add-Credentials $s 'Enterprise app' (Get-OwnerText $s) }
}

# 3. Summary and CSV
$order = @{ 'Expired' = 1; 'Expires soon' = 2; 'OK' = 3 }
$sorted = @($rows | Sort-Object { $order[$_.Status] }, 'Days left')

Write-Host ''
$rows | Group-Object Status | Sort-Object { $order[$_.Name] } |
    ForEach-Object { [pscustomobject]@{ Status = $_.Name; Credentials = $_.Count } } | Format-Table -AutoSize | Out-Host
foreach ($f in 'Secret', 'Valid > 1 year', 'No owner') {
    $n = @($rows | Where-Object { ($_.Flags -split ', ') -contains $f }).Count
    Write-Host ("{0,-16} {1}" -f $f, $n)
}
$soon = @($sorted | Where-Object { $_.Status -ne 'OK' })
if ($soon.Count -gt 0) {
    Write-Host ''
    $soon | Select-Object Status, 'Days left', Application, Credential, End, Owners | Format-Table -AutoSize | Out-Host
}

New-Item -Path $OutputFolder -ItemType Directory -Force | Out-Null
$csvFile = Join-Path $OutputFolder ('EntraAppCredentials-{0}.csv' -f (Get-Date -Format 'yyyyMMdd-HHmm'))
$sorted | Export-Csv -Path $csvFile -Delimiter ';' -Encoding UTF8 -NoTypeInformation
Write-Host "Written: $csvFile"
