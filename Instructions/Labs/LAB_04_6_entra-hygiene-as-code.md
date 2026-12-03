---
title: 'Lab 4.6 – Entra hygiene as code'
lab:
    title: 'Lab 4.6 – Entra hygiene as code'
    module: 'Day 4 – Governance and monitoring'
---

# Lab 4.6 – Entra hygiene as code

**Estimated time:** 45 minutes

> **Draft:** This lab is new and has not been run in this environment yet. If a step behaves differently, tell the trainer.

**Goal:** Six scripts answer the questions every Entra tenant needs answered once a month – who is admin, which secrets expire, who consented to what, which guests are dead, who can't do MFA, what changed in Conditional Access. Two of them also fix what they find, with a preview, a log and an undo. At the end you see how the same reports run unattended in Azure Automation.

**Why:** Each of these questions takes an afternoon of clicking in the admin center – one role, one app, one user at a time – so in practice nobody asks them until an auditor or an incident does. As scripts they take a minute, produce the same CSV every month and can run on a schedule. The scripts follow one pattern you can reuse: read everything, flag what matters, change only after a preview, log every change, undo from the log.

The scripts live in the [Toolbox](https://github.com/happelm/SC-300/tree/main/Toolbox) of this course – see its README for all parameters.

### Part A – Get the toolbox

1. On the lab VM, in Windows PowerShell (not elevated):

   ```powershell
   New-Item C:\Toolbox -ItemType Directory -Force | Out-Null
   Invoke-WebRequest https://github.com/happelm/SC-300/archive/refs/heads/main.zip -OutFile "$env:TEMP\SC-300.zip"
   Expand-Archive "$env:TEMP\SC-300.zip" -DestinationPath "$env:TEMP\SC-300" -Force
   Copy-Item "$env:TEMP\SC-300\SC-300-main\Toolbox\Graph\*" C:\Toolbox -Recurse -Force
   Get-ChildItem C:\Toolbox -Recurse -Filter *.ps1 | Select-Object Directory, Name
   ```

2. Allow scripts for this window, then sign in to Graph once with every permission the scripts of Parts B and C need. Sign in with your admin account and select **Consent on behalf of your organization** → **Accept**. Keep using **this one window** for the whole lab – the scripts then reuse the sign-in without asking again:

   ```powershell
   Set-ExecutionPolicy -Scope Process Bypass -Force
   Connect-MgGraph -NoWelcome -Scopes @(
       'RoleManagement.Read.Directory', 'Directory.Read.All', 'PrivilegedEligibilitySchedule.ReadWrite.AzureADGroup'  # Roles
       'Application.Read.All'                                                                                          # Apps
       'DelegatedPermissionGrant.ReadWrite.All', 'User.Read.All'                                                       # Consent (incl. revoke)
       'User.ReadWrite.All', 'AuditLog.Read.All'                                                                       # Accounts (incl. disable), MFA
       'Policy.Read.All'                                                                                               # Conditional Access
   )
   ```

### Part B – Five reports

3. **Who is admin – and how?**

   ```powershell
   Set-Location C:\Toolbox\Roles
   .\Get-EntraPrivilegedRoleReport.ps1
   ```

   Open the CSV (`Invoke-Item (Get-ChildItem .\*.csv | Sort-Object LastWriteTime | Select-Object -Last 1).FullName`). Find Bianca Pisani's *Helpdesk Administrator* with scope **Administrative unit: AU-Sales** (Lab 1.1), Alex Wilber's *App Credential Manager* on **application: Employee Sync** (Lab 3.6), and *User Administrator* through **SC300-UserAdmins-JIT** with **Eligible member (PIM for Groups)** (Lab 4.1). The admin center needs three different pages for these three answers.

4. **Which secrets and certificates expire?**

   ```powershell
   Set-Location C:\Toolbox\Apps
   .\Get-EntraAppCredentialReport.ps1 -Days 400
   ```

   `-Days 400` makes every credential created this week count as *Expires soon*, so the lab has something to show. `Employee Sync` has a secret and a certificate (Lab 3.5) – the flag **Secret** marks the one to replace.

5. **Who consented to what?**

   ```powershell
   Set-Location C:\Toolbox\Consent
   .\Get-EntraUserConsentReport.ps1
   ```

   The admin consent for `Mail.Read` on Graph Explorer from Lab 3.7 shows up with **Risky scopes**. Alex Wilber's user consents to `SC300 SPA Demo` (Lab 3.2) and `Employee Client` (Lab 3.4) are there too.

6. **Who can't do MFA?**

   ```powershell
   Set-Location C:\Toolbox\Authentication
   .\Get-EntraMfaRegistrationReport.ps1
   ```

   Bianca Pisani: **Phishing-resistant** (passkey, Lab 2.1). Risk Tester (Lab 4.2): **None**. Your admin account: probably **Admin without phishing-resistant method** – the first finding of every real review.

7. **What does Conditional Access look like – and what changed?**

   ```powershell
   Set-Location C:\Toolbox\ConditionalAccess
   .\Export-EntraConditionalAccess.ps1
   ```

   Open `Exclusions.csv` in the new `CA-Export-…` folder: every excluded user, group, role and app across all policies, with names. The 31 baseline policies of Lab 2.5 each exclude their own `… - Exclude` group.

   Now change something: **Conditional Access →** `LAB204` → exclude **Diego Siciliani** → **Save**. Export again and compare – replace the folder name with your first export:

   ```powershell
   .\Export-EntraConditionalAccess.ps1 -CompareTo .\CA-Export-<timestamp of the first run>
   ```

   `Changes.csv` shows `LAB204`, property `conditions.users.excludeUsers`, old and new value. Remove the exclusion again afterwards.

### Part C – Change with a safety net

8. **Revoke a user consent.** Preview first:

   ```powershell
   Set-Location C:\Toolbox\Consent
   .\Get-EntraUserConsentReport.ps1 -Revoke -ClientApp 'SC300 SPA Demo' -UserPrincipalName '<UPN of Alex Wilber>' -WhatIf
   ```

   Then run it without `-WhatIf` and confirm with **y**. The script prints the log file and the undo command. Run the report from step 5 again: the grant is gone. Undo:

   ```powershell
   .\Get-EntraUserConsentReport.ps1 -UndoCsv <path to the EntraConsentRevoke-….csv log>
   ```

9. **Disable inactive guests.** In a real tenant you use `-InactiveDays 90`. Here the guest from Lab 1.2 last signed in on Monday, so `-InactiveDays 1` finds it:

   ```powershell
   Set-Location C:\Toolbox\Accounts
   .\Get-EntraInactiveAccounts.ps1 -UserType Guest -InactiveDays 1 -DisableGuests -WhatIf
   ```

   Run it without `-WhatIf`, confirm, check **Users →** the guest **→ Account enabled: No**. Undo with the printed `-UndoCsv` command.

   `signInActivity` is updated with a delay of up to a few hours. A guest who signed in this morning can still look inactive – which is exactly why the script disables instead of deleting, and logs everything.

### Part D – Unattended in Azure Automation (read only)

The reports are only worth something if they run every month without anybody remembering them. The clean way needs no server, no password and no certificate:

| Step | What you do | Why |
|---|---|---|
| **Automation account** | Create an Azure Automation account and turn on its **system-assigned managed identity**. | The managed identity is a service principal in your tenant whose credential Azure manages and rotates – nothing to store, nothing to expire (Microsoft lab 16 uses the same idea with Key Vault). |
| **Graph permissions** | Give the managed identity the **application** permissions of the report, for example `Application.Read.All` for the credential report. | Managed identities have no **API permissions** page and no *Grant admin consent* button. The permissions are app role assignments, set once by an admin with Graph or PowerShell (`appRoleAssignedTo` on the Microsoft Graph service principal) – the same object Lab 3.5 created for `Employee Sync` with the button. |
| **Module** | Add `Microsoft.Graph.Authentication` to the account's runtime environment (PowerShell 7.4). | The scripts only use `Connect-MgGraph` and `Invoke-MgGraphRequest` from this module. |
| **Runbook** | Import the script as a PowerShell runbook. Instead of `-TenantId -ClientId -CertificateThumbprint` it connects with `Connect-MgGraph -Identity`. | One line differs from the interactive version; everything else – paging, flags, CSV – stays the same. |
| **Output** | Write the CSV to an Azure Storage account or send it by mail or to a Teams channel. | A runbook has no `C:\` that anybody reads. |
| **Schedule** | Link a schedule, for example monthly on the first day, 06:00. | Job history and output stay in the Automation account – evidence for the auditor that the review ran. |

Read-only reports are a good start. Before a runbook **changes** objects – revoke consents, disable accounts – it needs the same safety net as in Part C: a log you keep, an undo, and a limit on how many objects one run may change.

### Checkpoint

- [ ] The role report shows a role scoped to an administrative unit, one scoped to an app, and one held through PIM for Groups
- [ ] `Changes.csv` showed your exclusion in `LAB204` as the only change between two exports
- [ ] You revoked a user consent and restored it from the log
- [ ] You disabled an inactive guest with preview and log, and enabled it again with the undo
- [ ] You can explain why a managed identity in Azure Automation needs no secret and how it gets its Graph permissions

**Why `-WhatIf`, log and undo:** A script changes a hundred objects as fast as one. The preview shows what it is about to do, the log is the evidence of what it did, and the undo makes a wrong run a five-minute problem instead of a weekend. Build every script that changes your tenant this way.
