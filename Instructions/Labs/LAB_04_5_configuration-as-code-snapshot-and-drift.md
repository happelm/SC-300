---
title: 'Lab 4.5 – Configuration as code: snapshot and drift'
lab:
    title: 'Lab 4.5 – Configuration as code: snapshot and drift'
    module: 'Day 4 – Governance and monitoring'
---

# Lab 4.5 – Configuration as code: snapshot and drift

**Estimated time:** 15 minutes in the morning (Part A), 15 minutes in the afternoon (Part B)

> **Draft:** This lab is new and has not been run in this environment yet. If a step behaves differently, tell the trainer.

**Goal:** You capture your tenant's Conditional Access and authentication settings as JSON, turn the snapshot into a monitor, change a policy – and in the afternoon the monitor tells you exactly which property drifted from the baseline.

**Why:** Backup and Recovery (Lab 4.4) rolls objects back after something went wrong. **Tenant Configuration Management** in Tenant Governance works the other way round: you describe how the tenant **should** look – a *baseline*, as JSON – and a monitor compares the real tenant with it every six hours and reports every difference as *drift*. The same baseline can describe Entra, Intune, Exchange, Teams, Defender and Purview settings. Entra ID P1 or P2 includes up to 30 monitors and 800 monitored resources per day.

**Do Part A first thing in the morning.** A monitor runs every **6 hours** – the interval is fixed. The drift shows up in the afternoon, not during the lab.

### Part A – Snapshot, baseline, monitor (morning)

1. **Entra ID → Tenant governance → Configuration management permissions** (in some tenants **Tenant governance → Configuration management → Permissions**). The service that reads your settings is the enterprise app **Unified Tenant Configuration Management** (app ID `03b07b79-c5bc-4b5e-9bfa-13acf4a99998`). It needs application permissions for every resource type it reads.

   On **Application permissions**, add and grant these Microsoft Graph permissions:

   | Permission | Needed for |
   |---|---|
   | `Policy.Read.All` | Conditional Access, named locations, authorization policy |
| `Policy.Read.AuthenticationMethod` | Authentication method policy – `Policy.Read.All` does not cover it |
   | `Application.Read.All`, `Group.Read.All`, `User.Read.All` | Names of the apps, groups and users a policy targets |
   | `RoleManagement.Read.Directory` | Roles a policy targets |
   | `Agreement.Read.All`, `CustomSecAttributeDefinition.Read.All` | Terms of use and app filters in policies (Labs 4.3, Microsoft lab 23) |

   If the page says the service principal doesn't exist yet: Graph Explorer, method **POST**, URL `https://graph.microsoft.com/v1.0/servicePrincipals`, body `{ "appId": "03b07b79-c5bc-4b5e-9bfa-13acf4a99998" }` (needs `Application.ReadWrite.All`), then reload the page.

   These are app-only permissions of a Microsoft service in **your** tenant – the same pattern as `Employee Sync` in Lab 3.5, just with Microsoft as the publisher.

2. **Tenant governance → Snapshots → New snapshot**:
   - Resources: **Microsoft Entra** → **Conditional access policy**, **Named location policy**, **Authentication method policy**, **Authorization policy**.
   - Name: `SC300 Day 4 baseline` (8 to 32 characters, letters, digits and spaces only).
   - **Permissions** step: everything must be green. If not, grant what is missing and go back.
   - **Create**.

3. Refresh until the status is **Succeeded** (or **Partially successful** – open it and read which resources failed). Open the snapshot → **Configuration baseline** → **Download**. Save it as `C:\LabFiles\SC300-baseline.json`.

   Open the file in Notepad and find `LAB201`. Each policy is a *resource* with `resourceType` `microsoft.entra.conditionalaccesspolicy` and its *properties* – `State`, `IncludeGroups`, `ExcludeUsers`, `BuiltInControls` and many more, with **names** instead of object IDs. This is the format you would keep in Git and review like code.

   Snapshots are deleted after **7 days**. The downloaded file is your copy.

4. In the snapshot, select **Create as monitor**. The wizard imports the baseline (IDs and metadata are removed). Name: `SC300 Entra baseline` → review the permissions → **Create monitor**.

5. Now change something on purpose: **Conditional Access → Policies →** `LAB201` (Lab 2.1) → **Enable policy: Report-only** → **Save**. Note the time.

   Leave it like that until the afternoon. Report-only means Bianca Pisani's passkey is no longer enforced – in this lab tenant that is acceptable.

### Part B – Drift (afternoon, at least 6 hours after Part A)

6. **Tenant governance → Configuration management → Monitors** → `SC300 Entra baseline` → **Monitor results**: one entry per run, with status and the number of drifts.

7. Tab **Drifts**: `LAB201`, property `State`, baseline value **enabled**, current value **enabledForReportingButNotEnforced**. Every other policy, including the ones that changed earlier this week, matches – they are in the baseline as they were this morning. If a run happened while `LAB202` was broken in Lab 4.4, you see that drift too – already marked **fixed** by the next run after the recovery.

8. The same in Graph Explorer, method **GET** – needs `ConfigurationMonitoring.Read.All`:

   ```text
   https://graph.microsoft.com/v1.0/admin/configurationManagement/configurationDrifts?$select=baselineResourceDisplayName,resourceType,status,firstReportedDateTime,driftedProperties
   ```

   Each drift names the resource and lists `driftedProperties` with `propertyName`, `desiredValue` and `currentValue`. `driftedProperties` only comes back when you ask for it in `$select`.

9. Fix the drift: set `LAB201` back to **On**. The next monitor run marks the drift as **fixed** – you don't close it by hand. Or, if the change was intended, update the baseline instead: a monitor reports differences from the baseline, it doesn't judge which side is right.

### Checkpoint

- [ ] The snapshot succeeded, and `C:\LabFiles\SC300-baseline.json` contains your `LAB` policies as resources with readable properties
- [ ] The monitor `SC300 Entra baseline` exists and has at least one result
- [ ] The drift names `LAB201`, property `State`, with the baseline and the current value
- [ ] After setting `LAB201` back to **On**, the next run marks the drift as fixed

**Note:** *Drift remediation* (put the baseline value back from the drift view) and monitors in **applyOnce** mode (apply a baseline once, for example to a new tenant) are in preview and work only with delegated permissions of an administrator who holds the matching workload role. Deploying baselines to other tenants needs a governance relationship between the tenants.

**Backup, drift, export – three questions:** *Can I undo it?* – Backup and Recovery (Lab 4.4). *Did anybody change it?* – a monitor (this lab). *What did it look like in March?* – your own exports in Git (Lab 4.6, `Export-EntraConditionalAccess.ps1`).
