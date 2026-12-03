# Toolbox

PowerShell scripts for the recurring Microsoft Entra tasks that are tedious in the admin center – reports for audits and reviews, and a few changes with a safety net. You use them in [Lab 4.6](../Instructions/Labs/LAB_04_6_entra-hygiene-as-code.md) and can take them home afterwards.

| Folder | What is in it |
|---|---|
| [Graph](Graph) | Read and change Microsoft Entra with Microsoft Graph: roles, app credentials, consents, inactive accounts, MFA registration, Conditional Access |

All scripts sign in interactively and use the tenant of the signed-in admin, or run unattended with an app registration and a certificate (`-TenantId`, `-ClientId`, `-CertificateThumbprint`). Scripts that change the tenant show a preview, ask for confirmation, support `-WhatIf`, write a CSV log and undo with `-UndoCsv`.

## Run a script

1. Download the toolbox to `C:\Toolbox` (Lab 4.6, Part A), or open a script on GitHub and select **Download raw file**.
2. Open Windows PowerShell (not elevated) in the script's folder and allow scripts for this window:

   ```powershell
   Set-ExecutionPolicy -Scope Process Bypass -Force
   ```

   The scripts install the module `Microsoft.Graph.Authentication` for your account if it is missing. Running them in the same window keeps the Graph sign-in between scripts.
3. Run the script and sign in with an admin account. The first run asks for consent to the permissions.

```powershell
.\<script>.ps1 <parameters>
```

Every script has help with all parameters: `Get-Help .\<script>.ps1 -Full`. CSV files use the delimiter `;` and UTF-8, so Excel with German regional settings opens them directly.

## Graph

| File | Purpose | Changes the tenant | Example |
|---|---|---|---|
| `Roles/Get-EntraPrivilegedRoleReport.ps1` | Every role assignment – active and eligible, direct and through groups (including PIM for Groups), with scope (tenant, administrative unit, single app). Flags permanent privileged roles, guests and service principals with roles, counts Global Administrators. | No | `.\Get-EntraPrivilegedRoleReport.ps1 -PrivilegedOnly` |
| `Apps/Get-EntraAppCredentialReport.ps1` | Every client secret and certificate of all app registrations with expiry date and owners. Flags expired, soon expiring, secrets, lifetimes over one year, apps without owner. | No | `.\Get-EntraAppCredentialReport.ps1 -Days 60 -IncludeEnterpriseApps` |
| `Consent/Get-EntraUserConsentReport.ps1` | Every delegated permission grant (user and admin consent) with app, publisher, user and scopes. Flags risky scopes (mail, files, chat, directory, `offline_access`), unverified publishers and apps from other tenants. Revokes user consents of one app. | `-Revoke`, `-UndoCsv` | `.\Get-EntraUserConsentReport.ps1 -Revoke -ClientApp 'Graph Explorer' -WhatIf` |
| `Accounts/Get-EntraInactiveAccounts.ps1` | Guests and users without sign-in for `-InactiveDays`, accounts that never signed in, unredeemed invitations; inactive accounts that still hold licenses. Disables inactive guests. | `-DisableGuests`, `-UndoCsv` | `.\Get-EntraInactiveAccounts.ps1 -UserType Guest -DisableGuests -WhatIf` |
| `Authentication/Get-EntraMfaRegistrationReport.ps1` | Registered methods per user and the strongest one: phishing-resistant, MFA, none. Flags admins without a phishing-resistant method and users with phone methods only. | No | `.\Get-EntraMfaRegistrationReport.ps1` |
| `ConditionalAccess/Export-EntraConditionalAccess.ps1` | All Conditional Access policies as JSON, a summary with names instead of IDs, an inventory of all exclusions – and with `-CompareTo` every property that changed since an earlier export. | No | `.\Export-EntraConditionalAccess.ps1 -CompareTo .\CA-Export-20261203-0815` |

Status: tested in a Microsoft hosted lab tenant (SC-300, December 2026). Run each script once in a test tenant before you use it in production – start with `-WhatIf` for every mode that changes something.
