---
title: 'Lab 3.5 – Daemon access with an app role'
lab:
    title: 'Lab 3.5 – Daemon access with an app role'
    module: 'Day 3 – Workload identities and apps'
---

# Lab 3.5 – Daemon access with an app role

**Estimated time:** 55 minutes

**Goal:** A service **Employee Sync** gets an app-only token for your API with the client credentials flow – first with a secret, then with a certificate. The token has `roles` instead of `scp` and no user in it, and the service can change what Alex Wilber could not change in Lab 3.1.

**Why:** Nightly syncs, backup scripts, HR interfaces: nobody is at the keyboard. The old answer was a service account with a password; the right answer is an app identity that authenticates itself. Application permissions are not limited by any user's rights – a service with `Employees.Read.All` reads everything. That is why they always need admin consent, and why least privilege matters even more here.

Requires Lab 3.3.

### How it works

In the client credentials flow the app proves its identity directly with its own credential – there is no sign-in page and no user. Entra checks the credential, looks up which application permissions an admin has granted to this service principal on the requested resource, and writes them into the `roles` claim. The request names the resource with `/.default` instead of single permissions: nobody is there to be asked at runtime, so everything was decided beforehand, at admin consent, from what the app registration declares under **API permissions**.

The credential is the whole security of a daemon. A secret is sent with every request and works from any machine that has a copy. A certificate never leaves its machine: the script signs a short, time-limited assertion with the private key, and only that assertion travels. Part D shows the switch.

### Part A – Identity and credential

1. **App registrations → + New registration** – `Employee Sync`, single tenant, no redirect URI. Note the client ID.

2. **Certificates & secrets → + New client secret** – description `lab`, expires in **90 days** → copy the **Value** (not the Secret ID) right away.

   A secret is the quick start. Part D replaces it with a certificate – see [Concepts, section 3](../Concepts.html) for the full order of preference.

### Part B – Permission without consent

3. **API permissions → + Add a permission → APIs my organization uses → Employee API → Application permissions** → `Employees.Read.All` → **Add permissions**. Do **not** grant consent yet.

4. Get a token:

   ```powershell
   Set-Location C:\LabFiles
   Set-ExecutionPolicy -Scope Process Bypass -Force
   .\Get-ClientCredentialsToken.ps1 `
       -TenantId <tenant-id> -ClientId <client-id of Employee Sync> `
       -Resource "api://<client-id of Employee API>"
   ```

   Paste the secret when asked. Look at `roles`.

### Part C – With consent

5. As admin: **App registrations → Employee Sync → API permissions → Grant admin consent for <tenant>** → **Yes**. The status of `Employees.Read.All` changes to **Granted**.

   Where to click and why it does not matter: the **app registration** holds the *wish list* (`requiredResourceAccess`) – which permissions the app asks for. The **enterprise app** is the service principal of the app in your tenant – that is where the actual grant lands. **Grant admin consent** on the app registration and **Enterprise apps → Employee Sync → Permissions → Grant admin consent** do the same: they turn the wish list into a grant on the service principal. For an application permission that grant is an `appRoleAssignment`.

6. Wait one or two minutes, then run the script from Part B again. `roles` now contains `Employees.Read.All`.

   If `roles` is still empty: wait a little longer – the grant needs time to replicate, and a token request right after the consent can still see the old state. If it stays empty, check that in Part B you added an **Application permission** (not a delegated one) and that the app role in Lab 3.3 allows member type **Applications**.

7. **Enterprise apps → Employee Sync → Permissions** – the grant is listed under **Admin consent** with type **Application**.

### Part D – Certificate instead of secret

This part switches from your Employee API to **Microsoft Graph**: your API has no data behind it, Graph shows a visible effect. The mechanism – app-only token, `roles` claim, admin consent – is exactly the same.

A secret is a password: whoever copies it is the app. With a certificate only the public key goes to Entra; the private key stays in the certificate store of the machine that runs the job. Graph PowerShell signs a short assertion with it at every sign-in.

8. On your lab VM, create a self-signed certificate and export the public key:

   ```powershell
   $cert = New-SelfSignedCertificate -Subject "CN=Employee Sync" `
       -CertStoreLocation "Cert:\CurrentUser\My" -KeySpec Signature `
       -KeyExportPolicy NonExportable -NotAfter (Get-Date).AddMonths(6)
   Export-Certificate -Cert $cert -FilePath "$env:USERPROFILE\Desktop\EmployeeSync.cer" | Out-Null
   $cert.Thumbprint
   ```

   `NonExportable` means the private key can never leave this machine – not even by its admin.

9. **App registrations → Employee Sync → Certificates & secrets → Certificates → Upload certificate** → `EmployeeSync.cer`. Compare the thumbprint with the output of the previous step.

10. Give the service a Graph permission: **API permissions → + Add a permission → Microsoft Graph → Application permissions** → `User.ReadWrite.All` → **Add permissions → Grant admin consent**.

11. Sign in as the app – no user, no prompt:

    ```powershell
    # once per VM – Microsoft.Graph.Users brings Microsoft.Graph.Authentication along
    Install-Module Microsoft.Graph.Users -Scope CurrentUser -Force

    Connect-MgGraph -ClientId <client-id of Employee Sync> -TenantId <tenant-id> `
        -CertificateThumbprint <thumbprint> -NoWelcome
    Get-MgContext | Select-Object AppName, AuthType, Scopes
    ```

    `AuthType` is `AppOnly`; `Scopes` lists the application permissions from the token's `roles` claim.

12. Change the job title of Alex Wilber – the call that failed in Lab 3.1:

    ```powershell
    $alex = Get-MgUser -Filter "displayName eq 'Alex Wilber'"
    $alex.UserPrincipalName
    Update-MgUser -UserId $alex.Id -JobTitle "Chief Sync Officer"
    Get-MgUser -UserId $alex.Id -Property displayName,jobTitle | Select-Object DisplayName, JobTitle
    Disconnect-MgGraph
    ```

    The `Get-MgUser` right after the update often still shows the old job title – the change needs a few seconds to replicate. Wait a moment and run that line again (before `Disconnect-MgGraph`), or check **Users → Alex Wilber → Properties**.

13. **Entra ID → Monitoring & health → Sign-in logs → Service principal sign-ins** – find the sign-in of `Employee Sync`. **Client credential type** shows **Client secret** for Part B and C and **Client assertion** (certificate) for Part D.

### Checkpoint

- [ ] Without admin consent the token has **no** `roles` claim – Entra still issues it; your API would reject the call
- [ ] With admin consent, `roles` contains `Employees.Read.All`
- [ ] `scp` and `upn` are missing – there is no user in this token
- [ ] With the certificate, `Employee Sync` changed `jobTitle` of Alex Wilber – the same change that returned 403 for Alex Wilber in Lab 3.1
- [ ] The service principal sign-in log shows the secret and the certificate sign-ins with different credential types

**Why `/.default`:** With client credentials you never ask for single permissions. `/.default` means "everything already consented for this app on this resource". There is no one to ask at runtime, so the decision is made beforehand, at admin consent – and only from what is declared under **API permissions**. This is the case where the declaration from Lab 3.2 is mandatory.

**Compare with Lab 3.4 and 3.1:** Same API, same `aud`. Delegated: `scp` + user, rights = scope ∩ user rights. App-only: `roles`, no user, rights = scope. That is why `User.ReadWrite.All` as an application permission is one of the most powerful permissions in a tenant – treat the certificate like an admin password.

**Note:** `User.ReadWrite.All` as an application permission cannot change users who hold privileged admin roles. If changing the job title fails with 403, check that Alex Wilber has no role assignment left from an earlier lab.

**Remove the Graph permission** at the end of the course (Appendix → Cleanup).
