---
title: 'Lab 4.6 – Entra hygiene as code'
lab:
    title: 'Lab 4.6 – Entra hygiene as code'
    module: 'Day 4 – Governance and monitoring'
---

# Lab 4.6 – Entra hygiene as code

**Estimated time:** 45 minutes

> **Draft:** This lab is new and has not been run in this environment yet. If a step behaves differently, tell the trainer.

**Goal:** Six scripts answer the questions every Entra tenant needs answered once a month – who is admin, which secrets expire, who consented to what, which guests are dead, who can't do MFA, what changed in Conditional Access. Two of them also fix what they find, with a preview, a log and an undo. At the end one report runs unattended with a certificate.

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

### Part D – Unattended (optional)

The reports can run every morning without anybody signing in – with an app registration and a certificate, exactly like `Employee Sync` in Lab 3.5.

10. Certificate on the lab VM. If the certificate from Lab 3.5 is still there (`Get-ChildItem Cert:\CurrentUser\My | Where-Object Subject -eq 'CN=Employee Sync'`), use it. On a new VM create one and upload it to **App registrations → Employee Sync → Certificates & secrets → Certificates → Upload certificate**:

    ```powershell
    $cert = New-SelfSignedCertificate -Subject 'CN=Employee Sync' -CertStoreLocation Cert:\CurrentUser\My -KeyExportPolicy NonExportable -NotAfter (Get-Date).AddMonths(6)
    Export-Certificate -Cert $cert -FilePath C:\Toolbox\EmployeeSync.cer | Out-Null
    $cert.Thumbprint
    ```

11. **Employee Sync → API permissions → Add a permission → Microsoft Graph → Application permissions** → `Application.Read.All` → **Grant admin consent**.

12. Run the credential report as the app – no sign-in window:

    ```powershell
    Set-Location C:\Toolbox\Apps
    .\Get-EntraAppCredentialReport.ps1 -TenantId <tenant ID> -ClientId <client ID of Employee Sync> -CertificateThumbprint <thumbprint> -OutputFolder C:\Toolbox\Reports
    ```

13. Schedule it daily:

    ```powershell
    $arguments = '-NoProfile -ExecutionPolicy Bypass -File C:\Toolbox\Apps\Get-EntraAppCredentialReport.ps1 -TenantId <tenant ID> -ClientId <client ID> -CertificateThumbprint <thumbprint> -OutputFolder C:\Toolbox\Reports'
    $action  = New-ScheduledTaskAction -Execute 'powershell.exe' -Argument $arguments
    $trigger = New-ScheduledTaskTrigger -Daily -At 7am
    Register-ScheduledTask -TaskName 'Entra app credential report' -Action $action -Trigger $trigger | Out-Null
    Start-ScheduledTask -TaskName 'Entra app credential report'
    ```

    A few seconds later there is a new CSV in `C:\Toolbox\Reports`. **Sign-in logs → Service principal sign-ins** shows `Employee Sync` signing in with a certificate.

### Checkpoint

- [ ] The role report shows a role scoped to an administrative unit, one scoped to an app, and one held through PIM for Groups
- [ ] `Changes.csv` showed your exclusion in `LAB204` as the only change between two exports
- [ ] You revoked a user consent and restored it from the log
- [ ] You disabled an inactive guest with preview and log, and enabled it again with the undo
- [ ] Optional: the credential report ran as a scheduled task with a certificate

**Note:** The scheduled task in Part D runs only while you are signed in, and the certificate lives in your user profile – fine for a lab. In production run it on a server under a dedicated account, or as an Azure Automation runbook with a **managed identity** (no certificate at all, Microsoft lab 16). Clean up: delete the task (`Unregister-ScheduledTask 'Entra app credential report' -Confirm:$false`) and remove `Application.Read.All` from Employee Sync.

**Why `-WhatIf`, log and undo:** A script changes a hundred objects as fast as one. The preview shows what it is about to do, the log is the evidence of what it did, and the undo makes a wrong run a five-minute problem instead of a weekend. Build every script that changes your tenant this way.
