---
title: 'Lab 3.1 – Delegated permissions in Graph Explorer'
lab:
    title: 'Lab 3.1 – Delegated permissions in Graph Explorer'
    module: 'Day 3 – Workload identities and apps'
---

# Lab 3.1 – Delegated permissions in Graph Explorer

**Estimated time:** 30 minutes

> **Draft:** This lab is new and has not been run in this environment yet. If a step behaves differently, tell the trainer.

**Goal:** As Alex Wilber, change your own mobile phone number through Microsoft Graph, fail to change your own job title – and explain why the second call fails although the app has the permission.

**Why:** This is the permission model without any code and without your own app registration. Graph Explorer is a Microsoft multitenant app; its first use only creates a service principal in your tenant. Everything you see here – scopes, consent, the token, the 403 – applies one to one to every app your users sign in to.

### Part A – Prepare the new lab VM

The lab VM is new again on Day 3. The labs of today need the lab files (`entra-spa-demo` in Lab 3.2, the scripts in Labs 3.4 and 3.5).

1. In PowerShell, download them (same block as Lab 0.1, step 7):

   ```powershell
   New-Item C:\LabFiles -ItemType Directory -Force | Out-Null
   Invoke-WebRequest https://github.com/happelm/SC-300/archive/refs/heads/main.zip -OutFile "$env:TEMP\SC-300.zip"
   Expand-Archive "$env:TEMP\SC-300.zip" -DestinationPath "$env:TEMP\SC-300" -Force
   Copy-Item "$env:TEMP\SC-300\SC-300-main\Labfiles\*" C:\LabFiles -Recurse -Force
   Get-ChildItem C:\LabFiles
   ```

### Part B – Read

Use an **InPrivate window**, signed in as Alex Wilber.

2. Open `https://aka.ms/ge` and sign in as Alex Wilber. Method **GET**, version **v1.0**:

   ```text
   https://graph.microsoft.com/v1.0/me?$select=displayName,jobTitle,department,mobilePhone
   ```

   Without `$select` Graph returns only a default set of properties – `mobilePhone` is not always in it.

### Part C – Write an allowed attribute

3. Method **PATCH**, URL `https://graph.microsoft.com/v1.0/me`, **Request body**:

   ```json
   { "mobilePhone": "+43 660 1234567" }
   ```

4. Before you run it: tab **Modify permissions**. If it says *Permissions for the query are missing on this tab*, select **Open the permissions panel**, search `User.ReadWrite` and select **Consent**. Accept the consent page. Then **Run query**.

   Expected: **204 No Content** – an empty response body is success.

5. Run the query from Part B again – the new number is there.

### Part D – Write an organizational attribute

6. Method **PATCH**, URL `https://graph.microsoft.com/v1.0/me`, **Request body**:

   ```json
   { "jobTitle": "Chief Demo Officer" }
   ```

   Expected: **403**, `Authorization_RequestDenied`, *Insufficient privileges*.

7. Try a bigger scope: **Modify permissions** → **Open the permissions panel** → search `User.ReadWrite.All` → **Consent**. Entra shows **Need admin approval** – Alex Wilber cannot consent to this permission himself. That is the expected result: `User.ReadWrite.All` requires admin consent.

   And even if an admin granted it, the `jobTitle` PATCH would still fail for Alex – see *Why the 403* below.

8. Tab **Access token** → copy the token → open `https://jwt.ms` and paste it. Look at three claims:

   | Claim | Value | Meaning |
   |---|---|---|
   | `aud` | `https://graph.microsoft.com` or `00000003-0000-0000-c000-000000000000` | The API the token is for – Microsoft Graph. Graph rejects any token with another audience. |
   | `appid` | `de8bc8b5-d9f9-48b1-a8ad-b748da725064` | The client that requested the token – Graph Explorer, an app registered in a Microsoft tenant, not in yours. |
   | `scp` | e.g. `openid profile User.Read User.ReadWrite email` | The delegated scopes Alex consented to. `User.ReadWrite.All` is missing – no admin approved it. And even if it were there, the 403 would stay. |

### Checkpoint

- [ ] `PATCH mobilePhone` returned **204**, `PATCH jobTitle` returned **403**
- [ ] You saw **Need admin approval** for `User.ReadWrite.All` and can explain why a bigger scope would not fix the 403 for Alex Wilber anyway

**Why the 403:** With delegated permissions the app acts *as the user*. The effective right is the **intersection** of the app's scope and what the user may do in the directory. A standard user may edit `mobilePhone` on their own account, but not `jobTitle` – that is an organizational attribute. The scope can be as big as you like; the user side of the intersection stays empty. With an admin role such as User Administrator the same call succeeds. With application permissions (Lab 3.5) there is no user at all, so only the scope counts.

**Note:** Do not test with `aboutMe`, `skills` or `interests`. These come from the SharePoint user profile, not from the directory, and often fail on `v1.0` for a completely different reason. A second, unrelated error in the same lab hides the lesson.
