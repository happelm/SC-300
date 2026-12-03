---
title: 'Trainer – Day 3'
---

# Day 3 – Workload identities and apps

[← Day 2](Day2.html) · [Trainer playbook](Playbook.html) · [Day 4 →](Day4.html)

This is the day where most uncertainty sits. The labs form one chain – keep the order.

**Flow:** application object vs. service principal → delegated permissions in Graph Explorer (3.1) → own SPA (3.2) → own API (3.3) → delegated client (3.4) → daemon with app role, secret then certificate (3.5) → managed identities and Key Vault (Microsoft 16) → credential delegation and application management policy (3.6) → workload identity federation (demo) → consent (3.7) → Defender for Cloud Apps.

The reference for participants is [Concepts](../Instructions/Concepts.html) – point to its sections instead of repeating slides.

## Whiteboard first

| | App registration (application object) | Enterprise app (service principal) |
|---|---|---|
| Exists | once, in the home tenant | once per tenant that uses the app |
| Holds | client ID, redirect URIs, requested permissions, credentials, exposed API, app roles | consent grants, user assignment, Conditional Access targeting, local role assignments |
| Graph | `/applications` | `/servicePrincipals` |

Then the client type question: *can this app keep a secret from the person running it?*

- **No** → public client (SPA, mobile, desktop, CLI) → auth code + PKCE or device code, no credential.
- **Yes** → confidential client → auth code (web app) or client credentials (daemon), credential order managed identity › workload identity federation › certificate › secret.

## Demos

### Demo 1 – Same token, different app

1. Decode a Graph Explorer token (Lab 3.1) and a token from the own SPA (Lab 3.2) side by side.
2. `aud` and `scp` are identical, `appid` is different.

### Demo 2 – Dynamic consent

1. Show the SPA working with an **empty** API permissions blade.
2. Show the grant under **Enterprise apps → Permissions**.
3. Show where the declaration is mandatory: `/.default` in Lab 3.5.

**Message:** `requiredResourceAccess` is a declaration; the `oauth2PermissionGrant` on the service principal is the permission.

### Demo 3 – The jobTitle 403

1. Same call as standard user (403) and as User Administrator (204).

**Message:** delegated = scope ∩ user rights.

### Demo 4 – Workload identity federation: the credential nobody has to store

After Lab 3.5, ~15 min. Runs from a separate demo repository in your own GitHub account; participants need no GitHub account and only watch. Set it up before the session (see the traps below).

1. App registration `Employee Sync WIF` with the Graph application permission `User.Read.All` and admin consent.
2. **Certificates & secrets → Federated credentials → + Add credential → GitHub Actions deploying Azure resources**: organization, repository, entity **Branch**, `main`. Show the generated subject `repo:<owner>/<repo>:ref:refs/heads/main` and the audience `api://AzureADTokenExchange`.
3. Copy [`wif-demo.yml`](https://github.com/happelm/SC-300/blob/main/Trainer/wif-demo.yml) to `.github/workflows/` of the demo repository, set the three repository variables, run it with **Run workflow**.
4. Step 1 of the workflow prints the GitHub token: `iss` is GitHub, `sub` is exactly the subject from the federated credential.
5. Step 2 sends that token as `client_assertion` to the same `/token` endpoint as the client credentials script – and gets an Entra token with `roles`. No secret in the repo, nothing to rotate.
6. Break it on purpose: run the workflow from another branch – `AADSTS700213` (no matching federated identity record). The subject is the trust boundary.

**Traps:** the subject is matched **case-sensitively** (`repo:Happelm/…` ≠ `repo:happelm/…`), and a freshly added federated credential can take a few minutes to replicate – the first run may fail with `AADSTS70021`.

**Message:** this is free and is what every pipeline that still uses a stored secret should move to. For Azure resources the `azure/login` action does the same two calls.

### Demo 5 – The SPA from Lab 3.2 behind Application Proxy

After Lab 3.2 or with the App Proxy slides, ~15 min. Tested on a GoDeploy VM: the same SPA, reachable from outside, with SSO.

1. On the VM that runs `serve -l 3000`: **Entra ID → Enterprise apps → Application proxy → Download connector service**, install and register the connector.
2. **Enterprise apps → + New application → Add an on-premises application**: name `ProxySPAApp`, internal URL `http://localhost:3000/`, pre-authentication **Microsoft Entra ID**. The external URL becomes `https://proxyspaapp-<tenant>.msappproxy.net`.
3. Open the external URL as Alex Wilber in an **InPrivate window**. **First error:** *Need admin approval*, with no way to request it.
   - Cause: since 30 June 2026 App Proxy no longer grants admin consent for `User.Read` on creation. App Proxy apps have **Assignment required = Yes**, so users can never consent themselves, and without the admin consent workflow (Lab 3.7) there is no request button.
   - Fix: on `ProxySPAApp` **Permissions → Grant admin consent**, and **Users and groups** → assign Alex Wilber.
4. Reload. The page loads – **second error** on sign-in: `AADSTS50011`, the redirect URI `https://proxyspaapp-<tenant>.msappproxy.net` does not match. The client ID in the message is **SC300 SPA Demo**, not the proxy app.
   - Fix: **App registrations → SC300 SPA Demo → Authentication → Single-page application → Add URI**, exactly as in the message, without a trailing slash (`window.location.origin` has none). Keep `http://localhost:3000`.
   - Under **Web** instead of **SPA** you get `AADSTS9002326` next.
5. Reload. Two sign-ins: first App Proxy pre-authentication against `ProxySPAApp`, then MSAL against `SC300 SPA Demo` – the second runs silently through SSO.

**Message:** two apps, two service principals, two consents. Admin consent lets the **app** in, assignment lets the **user** in – different things. App Proxy protects the door; the SPA still signs in on its own and needs its own redirect URI.

### Demo 6 – Error messages with AI

1. Paste an `AADSTS` error into Claude and let it explain cause and fix.
2. Verify against the error code reference.
3. Ask it to generate a Graph script with permission GUIDs and check the GUIDs with `Find-MgGraphPermission`.

**Message:** AI as sparring partner, not oracle.

## Labs and the skills outline

Useful when someone asks why we leave the Microsoft lab guide:

| Objective (Plan and implement workload identities) | Covered in |
|---|---|
| Plan for app registrations | Concepts 1–2, Lab 3.3 |
| Create app registrations | Labs 3.2, 3.3, 3.4, 3.5 |
| Configure app authentication | Lab 3.2 (SPA, PKCE), 3.4 (public client), 3.5 (secret, certificate), WIF demo |
| Configure API permissions | Labs 3.1, 3.2, 3.4, 3.5 |
| Create app roles | Lab 3.3, 3.5 |
| Configure and manage user and admin consent | Labs 3.2, 3.4, 3.7 |
| Assign Microsoft Entra roles to manage enterprise applications | Lab 3.6 |

## Known issues

- `aboutMe`, `skills`, `interests` are SharePoint user profile attributes, not directory attributes – they often fail on `v1.0` for reasons that have nothing to do with permissions. Use `mobilePhone` for write tests.
- `AADSTS9002326` (*cross-origin token redemption is permitted only for the Single-Page Application client type*) – the redirect URI is under **Web** instead of **SPA**. Shows up the moment someone publishes the SPA behind Application Proxy (Demo 5) and adds the new URL to the wrong platform.
- A `PATCH` that sets a property to the value it already has returns **204 without a permission check**. Lab 3.5 therefore sets `Chief Sync Officer`, while Lab 3.1 and the SPA use `Chief Demo Officer` – otherwise the jobTitle 403 (Demo 3) disappears after Lab 3.5. If it still returns 204, clear Alex Wilber's job title as admin.
- After the private network connector is installed (Demo 5), Windows PowerShell no longer finds modules installed with `-Scope CurrentUser`: `Connect-MgGraph` *is not recognized*, `Import-Module` says *no valid module file was found*. `$env:PSModulePath` then starts with `C:\Program Files\Microsoft Entra private network connector\Modules\` and lacks `Documents\WindowsPowerShell\Modules`. Only on the VM with the connector – for the session: `$env:PSModulePath = "$HOME\Documents\WindowsPowerShell\Modules;$env:PSModulePath"`; permanently: install the Graph modules with `-Scope AllUsers` from an elevated PowerShell. Run Demo 5 after Lab 3.5, or on a VM nobody uses for Graph PowerShell.
- `npx serve` fails with *could not determine executable to run* on fresh Node installs – install `serve` globally.
- The SPA demo shows a clear message for the usual setup errors (placeholder IDs, `file://`, MSAL not loaded). If a participant reports "nothing happens on sign-in", open the browser console.
- `Update-MgUser` with the application permission `User.ReadWrite.All` fails with 403 for users that hold admin roles – make sure Alex Wilber has no role assignment left (Lab 3.5, Part D).
- The application management policy in Lab 3.6 also blocks admins. It is scoped to `Employee Sync` on purpose; a tenant-wide *Block password addition* would break Lab 3.5 Part B for everyone who runs it later.
- Admin consent workflow takes up to an hour to become active after enabling it – enable it before lunch, use it after.

[← Day 2](Day2.html) · [Trainer playbook](Playbook.html) · [Day 4 →](Day4.html)
