---
title: 'Lab 2.4 – Trigger and remediate user risk'
lab:
    title: 'Lab 2.4 – Trigger and remediate user risk'
    module: 'Day 2 – Authentication and access'
---

# Lab 2.4 – Trigger and remediate user risk

**Estimated time:** 30 minutes

> **Draft:** This lab is new and has not been run in this environment yet. If a step behaves differently, tell the trainer.

**Goal:** You mark Bianca Pisani as compromised, the user-risk policy makes her remediate at the next sign-in, and the risk state changes to remediated.

**Why:** The Microsoft lab 14 creates risk policies but never triggers one – so nobody sees what a user actually experiences. Real detections like anonymous IP or password spray take time to appear. Confirming a user as compromised sets the risk to **High** immediately, which makes the full loop visible in one lab: detection, policy, self-remediation, report.

Requires Lab 2.1 (Bianca Pisani has a passkey, so MFA is possible).

### Part A – Check what is already there

1. **Entra ID → Conditional Access → Policies** – are there Microsoft-managed risk policies (**Created by** = **Microsoft**), such as **Block access for high-risk users**? In the WWL lab tenants there are none – continue with step 2. In production tenants, a managed **Block** policy that is on would win over your own policy (Block beats everything) – set it to **Off** for a test like this one.

### Part B – The policy

2. **Conditional Access → Policies → + New policy**:

   | Setting | Value |
   |---|---|
   | Name | `LAB204 – High user risk – require risk remediation` |
   | Users | Include `SC300-Passwordless`; exclude your admin account |
   | Target resources | **All resources** |
   | Conditions → User risk | **Configure: Yes**, **High** |
   | Grant | **Grant access** → **Require risk remediation**. **Require authentication strength** is selected automatically – choose **Phishing-resistant MFA**. |
   | Session | **Sign-in frequency → Every time** (set automatically, mandatory) |
   | Enable policy | **On** |

   **Require risk remediation** is Microsoft's current recommendation. It replaces the older **Require password change**, which only works for users with a password. Bianca Pisani signs in with a passkey since Lab 2.1 – a password change does not fit her. With **Require risk remediation**, ID Protection picks the flow: secure password change if the risk involves a compromised password, otherwise session revocation and a fresh sign-in.

### Part C – Make Bianca high risk

Real detections such as anonymous IP or password spray appear only after minutes to hours, and you cannot trigger them reliably in a lab. So you do what a SOC analyst does after an incident: **confirm the user as compromised**. That sets the user risk to **High** immediately. This is the only place where Bianca Pisani becomes risky – nothing else in the course does it.

3. Note the object ID of Bianca Pisani: **Users →** Bianca Pisani **→ Overview → Object ID**.

   In Graph Explorer as admin, set method **POST** and enter the URL:

   ```text
   https://graph.microsoft.com/v1.0/identityProtection/riskyUsers/confirmCompromised
   ```

   Request body:

   ```json
   { "userIds": [ "<object ID of Bianca Pisani>" ] }
   ```

   Before you select **Run query**: open the tab **Modify permissions**. It lists the permissions for the URL you entered – select **Consent** next to `IdentityRiskyUser.ReadWrite.All`. Then **Run query**. If the tab says *Permissions for the query are missing on this tab*, select **Open the permissions panel** and search for the permission there.

   Expected response: **204 No Content**.

4. **ID Protection → Risky users** – refresh after a minute. Bianca Pisani is listed with risk level **High**, risk detail **Admin confirmed user compromised**.

### Part D – What the user experiences

5. In a fresh **InPrivate window**, sign in as Bianca Pisani at `https://myapplications.microsoft.com` with her passkey. Follow what Entra asks for – a second sign-in after session revocation, or a password change.

6. Back in **Risky users**, refresh. Open Bianca Pisani → **Risk history**. Then open the sign-in in **Sign-in logs → Conditional Access** and find `LAB204`.

### Checkpoint

- [ ] Bianca Pisani appeared as **High** risk after the Graph call
- [ ] The next sign-in of Bianca Pisani was interrupted by `LAB204` and she completed the remediation flow
- [ ] The risk state of Bianca Pisani is now **Remediated**

**Note:** Self-remediation only works for users who can already do MFA – otherwise the user is stuck and the helpdesk has to dismiss the risk. Register a method before you put users in scope of a risk policy. Clean up after the lab: set `LAB204` to **Off** and decide whether the Microsoft-managed risk policies go back **On**.

**Why confirm instead of dismiss:** **Confirm compromised** also feeds the machine learning behind ID Protection; **Dismiss** tells it the detection was wrong. Both are also buttons in the **Risky users** report – but only for users who are already listed there. A user without any risk is not in the list, so for Bianca Pisani the Graph call is the way in. It is the same operation a SOAR playbook or Defender XDR runs after an incident.
