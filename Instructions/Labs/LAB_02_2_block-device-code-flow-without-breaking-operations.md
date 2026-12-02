---
title: 'Lab 2.2 – Block device code flow without breaking operations'
lab:
    title: 'Lab 2.2 – Block device code flow without breaking operations'
    module: 'Day 2 – Authentication and access'
---

# Lab 2.2 – Block device code flow without breaking operations

**Estimated time:** 35 minutes

> **Draft:** This lab is new and has not been run in this environment yet. If a step behaves differently, tell the trainer.

**Goal:** Device code flow is blocked for everyone except a documented exception group – and you saw the effect in report-only mode before you switched it on.

**Why:** Device code phishing needs no fake website: the attacker starts the flow, sends the victim a code, and the victim enters it on the real `microsoft.com/devicelogin` page and approves MFA. The tokens go to the attacker. Microsoft recommends blocking device code flow wherever possible. But some tools need it – headless setups like Microsoft Tunnel Gateway or Teams Rooms devices – so a blind block breaks operations. This lab is the safe rollout pattern: measure, report-only, exception, enforce.

### Part A – Check for a Microsoft-managed policy

1. **Entra ID → Conditional Access → Policies** – is there a policy **Microsoft-managed: Block device code flow** (column **Created by** = **Microsoft**)? In the WWL lab tenants there is none – continue with Part B.

   In production tenants you will often find it: Microsoft creates it in report-only and switches it **On** after about 30 days. If it is on, every device code sign-in fails before your own policy matters – set it to **Off** while you build `LAB202`, or add your exception group to its exclusions.

### Part B – See the flow and its traces

2. In PowerShell, sign in as **Alex Wilber** with device code:

   ```powershell
   # once per VM – only the module that contains Connect-MgGraph
   Install-Module Microsoft.Graph.Authentication -Scope CurrentUser

   Disconnect-MgGraph -ErrorAction SilentlyContinue
   Connect-MgGraph -UseDeviceCode -Scopes "User.Read" -NoWelcome
   Get-MgContext | Select-Object Account, AuthType
   ```

   Open `https://microsoft.com/devicelogin` in an **InPrivate window**, enter the code, sign in as Alex Wilber. If a consent page appears, accept it.

3. As admin: **Sign-in logs** → **Add filters → Authentication protocol → Device code**. The sign-in of Alex Wilber is listed with application **Microsoft Graph Command Line Tools**.

### Part C – Report-only

4. **Entra ID → Groups → New group** – security group `SC300-DeviceCode-Exception`, no members yet.

5. **Conditional Access → Policies → + New policy**:

   | Setting | Value |
   |---|---|
   | Name | `LAB202 – Block device code flow` |
   | Users | Include **All users**; exclude your admin account and `SC300-DeviceCode-Exception` |
   | Target resources | Include **All resources**; exclude **Device Registration Service** |
   | Conditions → Authentication flows | **Configure: Yes**, **Device code flow** |
   | Grant | **Block access** |
   | Enable policy | **Report-only** |

6. Repeat the device code sign-in from Part B (disconnect, connect with device code as Alex Wilber). It still works.

7. Open the new sign-in in the log → tab **Report-only**. `LAB202` shows **Report-only: Failure** – this is the evidence you take to the change board before enforcing.

### Part D – Enforce and except

8. Set `LAB202` to **On**. Repeat the device code sign-in from Part B. The sign-in is blocked – note the error code in the browser (`AADSTS53003`).

9. Add Alex Wilber to `SC300-DeviceCode-Exception`. Wait a minute, repeat the device code sign-in from Part B. It works again.

10. Remove Alex Wilber from the group again.

### Checkpoint

- [ ] The sign-in log filter **Authentication protocol = Device code** shows the test sign-ins
- [ ] Report-only showed **Failure** for `LAB202` before you enforced it
- [ ] With `LAB202` on, device code sign-in of Alex Wilber is blocked; as a member of the exception group it works

**Note:** An exception is per account, not per tool. A user in the exception group can use device code flow for anything. Keep the group empty by default and grant membership just in time – Lab 4.1 does that with PIM for Groups.

**Why exclude Device Registration Service:** Since September 2024 an authentication flows policy that targets all resources also applies to device registration. Some device setups register through device code flow and would break without this exclusion.

**Protocol tracking:** A session that started with device code flow stays marked even after token refresh. If a user is blocked although the current sign-in was not device code, check **Original transfer method** in the sign-in details – error `AADSTS530036` is that case.

**Microsoft-managed policy or your own?** The Microsoft-managed policy only lets you change its state and the excluded users and groups. You cannot exclude **Device Registration Service** there – that is why organizations build their own policy like `LAB202`. Never run both on with different exclusions: the stricter one wins and your exception group silently stops working.
