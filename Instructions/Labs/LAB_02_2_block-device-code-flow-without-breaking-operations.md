---
title: 'Lab 2.2 – Block device code flow without breaking operations'
lab:
    title: 'Lab 2.2 – Block device code flow without breaking operations'
    module: 'Day 2 – Authentication and access'
---

# Lab 2.2 – Block device code flow without breaking operations

**Estimated time:** 40 minutes

> **Draft:** This lab is new and has not been run in this environment yet. If a step behaves differently, tell the trainer.

**Goal:** Device code flow is blocked for everyone except a documented exception group – and you saw the effect in report-only mode before you switched it on.

**Why:** Device code phishing needs no fake website: the attacker starts the flow, sends the victim a code, and the victim enters it on the real `microsoft.com/devicelogin` page and approves MFA. The tokens go to the attacker. Microsoft recommends blocking device code flow wherever possible. But some tools need it – headless setups like Microsoft Tunnel Gateway or Teams Rooms devices – so a blind block breaks operations. This lab is the safe rollout pattern: measure, report-only, exception, enforce.

### Part A – What Microsoft already did

1. **Entra ID → Conditional Access → Policies** – look for **Microsoft-managed: Block device code flow** (column **Created by** = **Microsoft**). Note its state.

   Microsoft creates this policy in report-only and turns it **On** no earlier than 30 days later unless an admin sets it to Off. In most lab tenants it is already **On** – and then any device code sign-in fails before your own policy even matters.

2. Open the policy. You can change only two things: the **state** and the **excluded users and groups**. Users, target resources, conditions and grant are locked. You cannot exclude **Device Registration Service** here – one reason why organizations duplicate the policy or build their own.

3. For this lab, set the Microsoft-managed policy to **Off** and **Save**. You replace it with your own policy `LAB202` – and at the end you decide which of the two stays.

### Part B – See the flow and its traces

4. In PowerShell, sign in as **Alex Wilber** with device code:

   ```powershell
   Disconnect-MgGraph -ErrorAction SilentlyContinue
   Connect-MgGraph -UseDeviceCode -Scopes "User.Read" -NoWelcome
   Get-MgContext | Select-Object Account, AuthType
   ```

   Open `https://microsoft.com/devicelogin` in the user browser, enter the code, sign in as Alex Wilber. If a consent page appears, accept it.

5. As admin: **Sign-in logs** → **Add filters → Authentication protocol → Device code**. The sign-in of Alex Wilber is listed with application **Microsoft Graph Command Line Tools**.

### Part C – Report-only

6. **Entra ID → Groups → New group** – security group `SC300-DeviceCode-Exception`, no members yet.

7. **Conditional Access → Policies → + New policy**:

   | Setting | Value |
   |---|---|
   | Name | `LAB202 – Block device code flow` |
   | Users | Include **All users**; exclude your admin account and `SC300-DeviceCode-Exception` |
   | Target resources | Include **All resources**; exclude **Device Registration Service** |
   | Conditions → Authentication flows | **Configure: Yes**, **Device code flow** |
   | Grant | **Block access** |
   | Enable policy | **Report-only** |

8. Repeat step 4 (disconnect, connect with device code as Alex Wilber). It still works.

9. Open the new sign-in in the log → tab **Report-only**. `LAB202` shows **Report-only: Failure** – this is the evidence you take to the change board before enforcing.

### Part D – Enforce and except

10. Set `LAB202` to **On**. Repeat step 4. The sign-in is blocked – note the error code in the browser (`AADSTS53003`).

11. Add Alex Wilber to `SC300-DeviceCode-Exception`. Wait a minute, repeat step 4. It works again.

12. Remove Alex Wilber from the group again.

### Checkpoint

- [ ] You found the Microsoft-managed policy, know its state and what you can and cannot change in it
- [ ] The sign-in log filter **Authentication protocol = Device code** shows the test sign-ins
- [ ] Report-only showed **Failure** for `LAB202` before you enforced it
- [ ] With `LAB202` on, device code sign-in of Alex Wilber is blocked; as a member of the exception group it works

**Note:** An exception is per account, not per tool. A user in the exception group can use device code flow for anything. Keep the group empty by default and grant membership just in time – Lab 4.1 does that with PIM for Groups.

**Why exclude Device Registration Service:** Since September 2024 an authentication flows policy that targets all resources also applies to device registration. Some device setups register through device code flow and would break without this exclusion.

**Protocol tracking:** A session that started with device code flow stays marked even after token refresh. If a user is blocked although the current sign-in was not device code, check **Original transfer method** in the sign-in details – error `AADSTS530036` is that case.

**Microsoft-managed policy or your own?** Both block device code flow. Keep the Microsoft-managed one if you need no exceptions beyond users and groups. Use your own (or **Duplicate** the managed one) when you need the **Device Registration Service** exclusion, a resource scope, or a naming scheme. Never run both with different exclusions – the stricter one always wins, and your exception group silently stops working. In the lab: leave `LAB202` on and the managed policy off, or the other way round – not both on.
