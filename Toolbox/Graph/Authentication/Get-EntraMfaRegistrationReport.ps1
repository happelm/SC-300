<#
.SYNOPSIS
    Shows for every user which authentication methods are registered and how strong the strongest
    one is - before you switch on a policy that requires MFA or phishing-resistant MFA.

.DESCRIPTION
    A Conditional Access policy that requires phishing-resistant MFA locks out everyone who has no
    passkey yet (Lab 2.1). The registration report in the admin center (Authentication methods ->
    User registration details) shows the data, but you can't group or export it the way a rollout
    plan needs. This script reads the same report from Graph and writes one CSV row per user.

    Strength (column Strength)
      Phishing-resistant  Passkey (FIDO2, Authenticator, Windows Hello), Windows Hello for Business,
                          certificate-based authentication, macOS Platform Credential.
      MFA                 At least one MFA method, none of them phishing-resistant.
      None                No MFA method.

    Flags (column Flags, several possible)
      Admin without phishing-resistant method   The accounts to fix first.
      Phone methods only                        SMS or voice as the only MFA method.
      No MFA method                             Can't satisfy any MFA requirement.

    Every request is GET. Nothing is changed in the tenant.

.PARAMETER UserType
    Member (default), Guest or All.

.PARAMETER OutputFolder
    Folder for the CSV file. Default: the current folder.

.PARAMETER TenantId
    Tenant for app-only sign-in (with -ClientId and -CertificateThumbprint), or to pick the tenant
    of an interactive sign-in.

.PARAMETER ClientId
    App registration for unattended runs. Needs AuditLog.Read.All as application permission.

.PARAMETER CertificateThumbprint
    Certificate of that app registration in the current user's certificate store.

.EXAMPLE
    .\Get-EntraMfaRegistrationReport.ps1

.EXAMPLE
    .\Get-EntraMfaRegistrationReport.ps1 -UserType All -OutputFolder 'C:\Temp\Mfa'

.NOTES
    Version : 1.0 (2026-12-03)
    Requires: Microsoft.Graph.Authentication 2.x, Windows PowerShell 5.1 or PowerShell 7,
              Microsoft Entra ID P1 or P2
    Scopes  : AuditLog.Read.All
    Role    : Reports Reader, Security Reader or Global Reader
    Graph   : v1.0 - reports/authenticationMethods/userRegistrationDetails
    The report is refreshed by Entra a few times a day; a method registered a minute ago may not show yet.
#>
param(
    [ValidateSet('Member', 'Guest', 'All')]
    [string] $UserType = 'Member',
    [string] $OutputFolder = (Get-Location).Path,
    [string] $TenantId,
    [string] $ClientId,
    [string] $CertificateThumbprint
)

$ErrorActionPreference = 'Stop'
$scopes = 'AuditLog.Read.All'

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

# methodsRegistered values (Graph userRegistrationDetails)
$phishingResistant = '^(passKey|fido2|windowsHelloForBusiness|x509Certificate|macOsSecureEnclaveKey|platformCredential)'
$mfaMethods        = '^(passKey|fido2|windowsHelloForBusiness|x509Certificate|macOsSecureEnclaveKey|platformCredential|microsoftAuthenticator|softwareOneTimePasscode|hardwareOneTimePasscode|mobilePhone|alternateMobilePhone|officePhone|externalAuthMethod|temporaryAccessPass)'
$phoneMethods      = '^(mobilePhone|alternateMobilePhone|officePhone)$'

$uri = "$graph/reports/authenticationMethods/userRegistrationDetails"
if ($UserType -ne 'All') { $uri += "?`$filter=userType eq '$($UserType.ToLower())'" }
$details = @(Get-GraphAll $uri)
Write-Host "Users in the report: $($details.Count)"

$rows = New-Object System.Collections.Generic.List[object]
foreach ($d in $details) {
    $methods = @($d.methodsRegistered | Where-Object { $_ })
    $mfa = @($methods | Where-Object { $_ -match $mfaMethods -and $_ -ne 'temporaryAccessPass' })
    $strong = @($methods | Where-Object { $_ -match $phishingResistant })

    $strength = 'None'
    if ($strong.Count -gt 0) { $strength = 'Phishing-resistant' }
    elseif ($mfa.Count -gt 0) { $strength = 'MFA' }

    $flags = @()
    if ($d.isAdmin -and $strength -ne 'Phishing-resistant') { $flags += 'Admin without phishing-resistant method' }
    if ($mfa.Count -gt 0 -and @($mfa | Where-Object { $_ -notmatch $phoneMethods }).Count -eq 0) { $flags += 'Phone methods only' }
    if ($strength -eq 'None') { $flags += 'No MFA method' }

    $rows.Add([pscustomobject][ordered]@{
        'Strength'          = $strength
        'Name'              = [string]$d.userDisplayName
        'UPN'               = [string]$d.userPrincipalName
        'Type'              = [string]$d.userType
        'Admin'             = [string]$d.isAdmin
        'Methods'           = ($methods -join ', ')
        'Default method'    = [string]$d.userPreferredMethodForSecondaryAuthentication
        'System preferred'  = (@($d.systemPreferredAuthenticationMethods) -join ', ')
        'SSPR registered'   = [string]$d.isSsprRegistered
        'Passwordless capable' = [string]$d.isPasswordlessCapable
        'Flags'             = ($flags -join ', ')
        'Last updated'      = [string]$d.lastUpdatedDateTime
    })
}

$order = @{ 'None' = 1; 'MFA' = 2; 'Phishing-resistant' = 3 }
$sorted = @($rows | Sort-Object { $_.Admin -ne 'True' }, { $order[$_.Strength] }, Name)

Write-Host ''
$rows | Group-Object Strength | Sort-Object { $order[$_.Name] } |
    ForEach-Object { [pscustomobject]@{ Strength = $_.Name; Users = $_.Count; Percent = [math]::Round(100 * $_.Count / [math]::Max(1, $rows.Count)) } } |
    Format-Table -AutoSize | Out-Host
foreach ($f in 'Admin without phishing-resistant method', 'Phone methods only', 'No MFA method') {
    $n = @($rows | Where-Object { ($_.Flags -split ', ') -contains $f }).Count
    Write-Host ("{0,-42} {1}" -f $f, $n)
}

New-Item -Path $OutputFolder -ItemType Directory -Force | Out-Null
$csvFile = Join-Path $OutputFolder ('EntraMfaRegistration-{0}.csv' -f (Get-Date -Format 'yyyyMMdd-HHmm'))
$sorted | Export-Csv -Path $csvFile -Delimiter ';' -Encoding UTF8 -NoTypeInformation
Write-Host ''
Write-Host "Written: $csvFile"
