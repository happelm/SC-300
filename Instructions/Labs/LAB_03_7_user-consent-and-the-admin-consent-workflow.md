---
title: 'Lab 3.7 – User consent and the admin consent workflow'
lab:
    title: 'Lab 3.7 – User consent and the admin consent workflow'
    module: 'Day 3 – Workload identities and apps'
---

# Lab 3.7 – User consent and the admin consent workflow

**Estimated time:** 25 minutes

> **Draft:** This lab is new and has not been run in this environment yet. If a step behaves differently, tell the trainer.

**Goal:** Alex Wilber asks for a permission he is not allowed to consent to, requests approval instead of getting stuck, and you approve the request and find the resulting grant.

**Why:** Consent phishing ("illicit consent grant") does not steal a password: the victim approves a malicious app, and its grant survives every password reset. That is why Microsoft keeps the most attractive permissions – mail, files, calendar, chat – out of user consent. Out of reach is not the same as safe: `Mail.Send` (internal phishing from a real colleague's mailbox), `Files.ReadWrite` (the victim's own OneDrive) and `User.ReadBasic.All` (a target list of every user) are still user-consentable, and `offline_access` keeps the access alive. Without the admin consent workflow a user who hits that wall sees *Need admin approval* and nothing else – and starts looking for workarounds. The workflow turns the wall into a request. Microsoft lab 21 only shows the admin side of consent; this lab shows the whole loop.

![Three checks decide whether a user can consent; the admin consent workflow turns the dead end into a request](media/consent-decision.svg)

### Part A – Hit the wall

1. **Entra ID → Enterprise apps → Consent and permissions → User consent settings** – check that **Let Microsoft manage your consent settings** is selected. Do not change it.

   This is the Microsoft-managed policy and the default for new tenants. Users may consent to delegated permissions that do not need an admin – **except** a list of high-value permissions that Microsoft maintains and updates: among them `Mail.Read`, `Files.Read.All`, `Sites.Read.All`, `Calendars.Read`, `Chat.Read`, `Contacts.ReadWrite`, `People.Read`. That is why Alex Wilber could consent to `User.ReadWrite` in Lab 3.2 and to `Employees.Read` in Lab 3.4.

2. In an **InPrivate window**, open Graph Explorer (`https://aka.ms/ge`) and sign in as Alex Wilber. Accept the consent page for the default permissions – they are not on the list.

3. Method **GET**, URL `https://graph.microsoft.com/v1.0/me/messages`. Open the tab **Modify permissions**. `Mail.Read` shows **Admin consent required: No** – select **Consent** anyway.

   Result: **Need admin approval** – and no way to ask for it.

   The column in Graph Explorer is a fixed property of the permission, the same in every tenant: *can* a user consent to it at all? Whether *this* user may is decided by your tenant's user consent policy, only after the click. Microsoft-managed excludes `Mail.Read`, so Alex Wilber is stopped although the column says No.

### Part B – Turn the wall into a request

4. As admin: **Consent and permissions → Admin consent settings**:

   | Setting | Value |
   |---|---|
   | Users can request admin consent to apps they are unable to consent to | **Yes** |
   | Who can review admin consent requests | your admin account |
   | Consent request expires after (days) | 7 |

   **Save.** It can take up to an hour until the workflow is active – do the next step after the break or after another lab.

   The workflow covers both reasons a user cannot consent: a permission that always needs an admin (**Admin consent required: Yes**, for example `User.Read.All`) and a permission your tenant policy excludes, like `Mail.Read` here.

5. As Alex Wilber, select **Consent** next to `Mail.Read` again (Part A). This time the page says **Approval required**. Enter a justification → **Request approval**.

### Part C – Review

6. As admin: **Enterprise apps → Activity → Admin consent requests → My pending** – open the request for **Graph Explorer** → **Review permissions and consent** → **Accept**.

7. As Alex Wilber, **Run query** again in Graph Explorer (sign in again if asked) – the messages are listed, no prompt.

8. **Enterprise apps → Graph Explorer → Permissions → Admin consent** – `Mail.Read` is listed. **Audit logs** → filter **Activity: Consent to application** – the entry shows who consented and to what.

### Checkpoint

- [ ] You can name what **Let Microsoft manage your consent settings** allows and what it excludes
- [ ] Alex Wilber got *Need admin approval* for `Mail.Read` without the workflow and *Approval required* with it
- [ ] The request appeared under **My pending** and was accepted
- [ ] The audit log shows the consent with your admin account as actor

**Note:** Accepting the request is **admin consent** – it grants `Mail.Read` to Graph Explorer for **every user** in the tenant, not only for Alex Wilber. Each user still reads only their own mail (delegated = scope ∩ user rights), but read what you approve. In production, approve per app, not per user request.

**If a user consented to a malicious app:** A password reset does nothing – the app holds its own refresh token. In this order:

1. Delete the grant: Graph `GET /oauth2PermissionGrants?$filter=clientId eq '{service principal object ID}'`, then `DELETE /oauth2PermissionGrants/{id}`. The portal (**Enterprise apps →** the app **→ Permissions**) only lists user consents; it has no button to remove them.
2. Revoke the user's sessions: **Users →** the user **→ Revoke sessions**.
3. Disable the app for everyone: **Enterprise apps →** the app **→ Properties → Enabled for users to sign in: No** – or delete the service principal.
4. Check what it did: **Audit logs** (*Consent to application*), sign-in logs filtered on the app, and in Exchange the sent items for mail the user never wrote.

Prevention for production: **Allow user consent for apps from verified publishers, for selected permissions** with your own *low impact* classification (`User.Read`, `openid`, `profile`, `email`), the admin consent workflow from this lab, and a regular review of user consents – in Defender for Cloud Apps with app governance and OAuth app policies.

**Why reviewers are not enough:** Being a reviewer does not grant the right to consent. To approve a request for Microsoft Graph **application** permissions the reviewer needs a role that may grant them; others can only deny or block.

**The other user consent options:** **Do not allow user consent** sends every new app to the workflow. **Allow user consent for apps from verified publishers, for selected permissions** allows only permissions you classify as *low impact* (**Permission classifications**), and only for apps from verified publishers or registered in your tenant. **Allow user consent for apps** is the legacy setting without the exclusion list – avoid it.
