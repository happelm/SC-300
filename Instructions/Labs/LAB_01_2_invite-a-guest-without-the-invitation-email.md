---
title: 'Lab 1.2 – Invite a guest without the invitation email'
lab:
    title: 'Lab 1.2 – Invite a guest without the invitation email'
    module: 'Day 1 – Identities and external users'
---

# Lab 1.2 – Invite a guest without the invitation email

**Estimated time:** 25 minutes

> **Draft:** This lab is new and has not been run in this environment yet. If a step behaves differently, tell the trainer.

**Goal:** Invite a guest with Microsoft Graph, get the redeem URL that the admin center never shows, redeem it, and see which cross-tenant settings decided whether that worked.

**Why:** Invitation emails come from `invites@<your-tenant>.onmicrosoft.com` and often land in spam or are rejected by the recipient's mail system. In a hosted lab tenant they frequently do not arrive at all. The redeem URL removes the dependency on mail: you hand it over yourself. Knowing where the URL comes from also explains why it is not in the portal – it only exists in the response to the invitation request.

You need a personal mailbox you can sign in to – an `outlook.com` account or any other address (Email one-time passcode works for every mailbox).

### Part A – Invite and redeem

1. Check the starting point: **Entra ID → External Identities → External collaboration settings**. Note the values of **Guest invite settings** and **Collaboration restrictions**.

2. Start PowerShell from the `C:\LabFiles` folder:

   ```powershell
   Set-Location C:\LabFiles
   PowerShell.exe -ExecutionPolicy Bypass -File .\New-GuestInvitation.ps1 -Email "<your personal address>"
   ```

   Sign in as admin when asked. The script prints `GuestObjectId`, `Status` (`PendingAcceptance`) and `RedeemUrl`.

3. Find the guest in **Entra ID → Users**. **Invitation state** shows **Pending acceptance**. Look for the redeem URL anywhere on the user page – it is not there.

4. Open the redeem URL in an **InPrivate window** and sign in with your personal account. Accept the consent page.

5. As admin, refresh the guest: **Invitation state** is now **Accepted**.

   Open Graph Explorer (`https://aka.ms/ge`), signed in with your admin account. Listing other users needs `User.Read.All` – Graph Explorer only has `User.Read` (your own profile) by default. Enter the URL first, then open the tab **Modify permissions** – it lists the permissions for exactly that URL – and select **Consent** next to `User.Read.All`. Without it the query fails with **403 Forbidden**. If the tab says *Permissions for the query are missing on this tab*, select **Open the permissions panel** and search for the permission there.

   Method **GET**:

   ```text
   https://graph.microsoft.com/v1.0/users?$filter=userType eq 'Guest'&$select=displayName,mail,userPrincipalName,externalUserState,externalUserStateChangeDateTime,creationType
   ```

### Part B – Who decided

6. **Entra ID → External Identities → Cross-tenant access settings → Default settings → Edit inbound defaults** – read the three tabs **B2B collaboration**, **B2B direct connect** and **Trust settings**. Do not change them.

7. On **Trust settings**, look at **Trust multifactor authentication from Microsoft Entra tenants**. Default is off: a guest from a partner tenant who already did MFA at home is asked again in your tenant if your Conditional Access requires MFA.

### Checkpoint

- [ ] The guest exists and shows **Accepted** without an invitation email being sent
- [ ] You can name the setting that controls whether MFA from a partner tenant counts in your tenant

**Note:** A personal Microsoft account (`outlook.com`) redeems with that account. An address that has neither a Microsoft account nor an Entra account redeems with **Email one-time passcode**: a code is mailed to the address – that mail comes from Microsoft and usually arrives even when the invitation mail does not.
