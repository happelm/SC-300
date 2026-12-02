---
title: 'Trainer playbook'
---

# SC-300 trainer playbook

How this course is run: what each day covers, which Microsoft labs we keep or replace and why, the demos, and the issues that have cost time before. Participants may read this too – nothing here is a secret, and knowing the traps is part of the skill.

> Before every run: check the [study guide](https://learn.microsoft.com/credentials/certifications/resources/study-guides/sc-300) for a new skills outline and run every lab marked *draft* once in a fresh hosted tenant.

## The course in one picture

| Day | Exam domain | Weight | Core message |
|---|---|---|---|
| 1 | Implement and manage user identities | 20–25 % | An identity is an object with lifecycle, scope and trust boundaries – not just a login |
| 2 | Implement authentication and access management | 25–30 % | Strength of the method, context of the request, risk of the user – three separate inputs to one decision |
| 3 | Plan and implement workload identities | 20–25 % | Every app is an identity. Delegated = scope ∩ user rights, app-only = scope |
| 4 | Plan and automate identity governance | 20–25 % | Standing access is the risk – grant just in time, review, log |

Weights as of the skills outline of **October 28, 2026** (unchanged from April 2026; minor wording changes only: OAuth 2.0 tokens dropped from the authentication methods bullet, *Internet Access for Microsoft 365* is now *Microsoft traffic profile for Microsoft 365*, *break-glass accounts* are now *emergency access accounts*).

**Course deck SC-300T00A (November 2026)** has five learning paths, mapped to the days like this:

| Learning path | Deck | Day |
|---|---|---|
| 1 Explore identity in Microsoft Entra ID (Zero Trust, tokens, Security Copilot) | 01 | 1 (short) |
| 2 Implement an identity management solution (users, groups, devices, roles, AUs, external identities, hybrid) | 02 | 1 |
| 3 Implement an authentication and access management solution (MFA, SSPR, methods, Conditional Access, ID Protection, Azure roles, managed identities, Global Secure Access) | 03 | 2 |
| 4 Implement access management for apps (MDCA, enterprise apps, consent, App Proxy, app registrations, app roles) | 04 | 3 |
| 5 Plan and implement an identity governance strategy (entitlement management, access reviews, PIM, emergency access, monitoring) | 05 | 4 |

The deck mentions exercises that have no Microsoft lab – *add app roles and receive them in the token* is covered by Labs 3.3–3.5. Global Secure Access gets eight slides in LP 3, MDCA lives in LP 4: the course is Entra ID first, which is why both stay demos here.

## Lab environment and licensing reality

Each participant gets a hosted Microsoft 365 E5 tenant (`WWLx…onmicrosoft.com`) and a lab VM through GoDeploy: Entra ID P2, Defender for Cloud Apps, local admin on the VM (Node.js, Graph PowerShell install without issues), an Azure subscription (Azure Policy may restrict VM sizes and regions – check **Policy → Assignments**), no Entra-joined Windows device.

| Feature | Available in the hosted tenant | How we teach it |
|---|---|---|
| Conditional Access, authentication strengths, authentication context, protected actions | Yes (P1) | Labs 2.1–2.3 |
| ID Protection, PIM, access reviews, entitlement management | Yes (P2) | Lab 2.4, 4.1, Microsoft labs |
| Lifecycle Workflows | **No** – needs Entra ID Governance or Entra Suite | Trainer demo |
| Global Secure Access – Microsoft traffic profile | License yes (P1), but needs an Entra-joined Windows 11 device with the client | Trainer demo |
| Global Secure Access – Internet Access, Private Access | **No** – needs Entra Suite or the standalone SKUs | Trainer demo, slides |
| Conditional Access for workload identities, risky workload identities | **No** – needs Workload ID Premium | Slides |
| Managed identities, Key Vault (Microsoft lab 16), VM sign-in (lab 10), PIM for Azure resources (lab 11) | Yes – Azure subscription in GoDeploy | Microsoft labs 16 (Day 3), 11 and 10 (Day 4) |

## Microsoft labs – keep, extend or replace

| Lab | Verdict | Reason |
|---|---|---|
| 00 Lab setup | Replace → 0.1 | Still says "Azure AD Premium P2 trial"; hosted tenant needs none of it |
| 01 Manage user roles | Keep, extend → 1.1 | Fine for roles; scoping with administrative units is missing |
| 02 Tenant properties | Optional | Low exam value |
| 03 Group-based licensing | Keep | Works and is tested |
| 04 External collaboration settings | Keep | Short, prerequisite for 1.2 |
| 05 Add guest users | Replace → 1.2 | Depends on the invitation mail, which often does not arrive |
| 06 Federated identity provider | Keep with notes → 1.3 | Breaks on Google's *Testing* publishing status |
| 07 Entra Connect | Demo | 670 lines, 50 "Azure AD" references, needs a DC |
| 08 Enable MFA | Replace → 2.1 | Teaches per-user MFA |
| 09 SSPR | Keep | Works |
| 10 VM sign-in | Optional | Day 4 if time permits – VM deployment and Azure Policy limits cost time |
| 11 PIM for Azure resources | Keep | Day 4 after 4.1 – Entra roles vs. Azure RBAC in the same PIM flow |
| 12 Smart lockout | Optional | Five settings, no test |
| 13 Conditional Access | Keep | One of the better labs: has a test and What If |
| 14 Risk policies | Replace → 2.4 | Creates policies, never triggers them |
| 15 MFA registration policy | Replace → 2.1 | Legacy ID Protection policy; registration belongs to Conditional Access and TAP now |
| 16 Key Vault and managed identity | Keep | Day 3 after 3.5 – managed identity is the top of the credential order |
| 17, 18 Defender for Cloud Apps | Keep | 18 if time permits |
| 19 Register an application | Replace → 3.3–3.6 | No token, no test; calls scopes "application permissions"; custom role with wrong permissions, never assigned |
| 20 Access management for apps | Keep | 5 minutes, user assignment |
| 21 Admin consent | Replace → 3.7 | Admin side only |
| 22 Entitlement management | Keep | Good |
| 23 Terms of use | Keep | Remove protected actions first (see known issues) |
| 24 External user lifecycle | Optional | Short |
| 25 Access reviews | Keep | Good |
| 26 PIM for roles | Keep, extend → 4.1 | Uses *Require MFA on activation*; authentication context is the better answer |
| 27 Sentinel KQL | Keep | Azure subscription in GoDeploy; needs a Log Analytics workspace |
| 28 Identity Secure Score | Keep | Short closing lab |

Not covered by any Microsoft lab although in the skills outline: Temporary Access Pass, passkeys, authentication flows (device code), authentication context, protected actions, admin consent workflow, cross-tenant access settings, Global Secure Access, Lifecycle Workflows, Microsoft Entra Kerberos.

## What changed in Entra since the labs were written (Nov 2026)

Mention these where they fit – none of them breaks a lab.

| Change | Status | Where in the course |
|---|---|---|
| Microsoft-provided SMS and voice delivery for MFA retires **February 1, 2027**; organizations need their own telephony provider (Soprano, Telesign, Infobip) or must move users off SMS/voice | GA, retirement | Day 2 – the strongest argument for Lab 2.1 |
| Passkey or passwordless as the **first** MFA method a user registers | GA, rollout until Feb 2027 | Day 2, Lab 2.1 – the TAP is still the clean way in a fresh lab tenant |
| Windows Hello for Business and macOS Platform SSO as standalone MFA factors – they satisfy step-up, authentication strength and sign-in frequency | GA, rollout from Nov 2026 | Day 2, Lab 2.3 |
| Universal Continuous Access Evaluation with device and user-risk signals – reauthentication within about two minutes | GA | Day 2, CAE |
| Conditional Access policy plans | Preview | Day 2, outlook |
| Guest lifecycle policies – disable or delete guests by sponsor, activity, redemption state | GA (Ignite), Governance license | Day 1 / Day 4 demo |
| Cloud Sync device sync for hybrid join; guided Connect Sync → Cloud Sync migration | GA | Day 1 hybrid demo |
| Expanded PIM (more resources, PIM-only mode, bulk) | Preview | Day 4, outlook |
| App management policy state `audit` – evaluate restrictions without enforcing | Preview (beta API) | Lab 3.6, Part B |
| PIM *Iteration 2* beta APIs retired October 28, 2026 | Retired | Old scripts break; Lab 4.2 uses the current `roleAssignmentScheduleRequests` API |
| Agent ID, agent lifecycle policies, Conditional Access for agents | GA / Preview | Day 1 or 4 outlook; the baseline's CA5xx policies are skipped (Agent 365 licensing) |

## Day 1 – Identities and external users

**Flow:** objects and roles → administrative units → licensing → B2B → identity providers → hybrid (demo).

**Demos**

1. *Object IDs everywhere* – one user in the admin center, then `GET /users/{upn}` in Graph Explorer. Point out `id`, `userPrincipalName`, `onPremisesSyncEnabled`. Sets up Day 3 – the same object model applies to service principals.
2. *Restricted management AU* – create one with a single user, show that the Global Administrator can no longer edit that user. Good discussion starter about who protects the executives.
3. *Entra Connect / Cloud Sync* – show the sync status in **Entra ID → Entra Connect**, explain cloud sync vs. connect sync, source of authority. Do not run Microsoft lab 07 in class.

**Discussion:** What does a guest object look like after redemption? (`userType`, `externalUserState`, `creationType`, identities collection.)

**Known issues**

- **Microsoft-managed policies:** none in the WWL lab tenants (checked 2026-12-01). Labs 2.2 and 2.4 only check for them; in customer tenants *Block device code flow* and the risk policies are often On and win over your own policies.
- **Lab 2.4 – where the risk comes from:** Bianca Pisani becomes High risk only through `confirmCompromised` (Graph) in step 3 – nothing else sets it. `LAB204` uses **Require risk remediation** (works for passwordless users) instead of the old **Require password change**.
- **Lab 2.1 – background for questions (not in the lab):** WWL tenants have TAP and Passkey (Default profile, no key restrictions) enabled for All users. SSPR is scoped to the group `SSPRSecurityGroupUsers` – our lab users are not in it, so no SSPR registration wizard appears after the TAP sign-in. (If a user is in SSPR scope with *Require users to register when signing in*, the wizard *Keep your account secure* appears and asks for password-reset methods – a passkey is not an SSPR method.) The **registration campaign** on *Microsoft managed* means Microsoft decides – currently **enabled**, nudging for passkeys after MFA with a fixed 1-day snooze; only *Disabled* turns it off. Passkey on the **lab VM** (Windows Hello) instead of QR/Bluetooth cross-device: the GoDeploy VMs have no Bluetooth. Tested 2026-12-01: works after setting a Windows Hello PIN on the VM (step 4), with Enhanced mode off – Enhanced mode is RDP and sends the WebAuthn request to the client PC. New since Nov 2026: *Allow password change after secure sign-in* (Password method → Configure) lets passkey users change their password in Security info without the old one – separate from SSPR.
- **TAP vs. phishing-resistant strength (Lab 2.1):** a policy for the user action *Register security information* is evaluated in addition to All-resources policies, not instead. With `LAB201` on, a TAP cannot reach Security info. Fix: custom authentication strength incl. TAP, or a mobile/desktop split.
- `roleAssignments?$filter=directoryScopeId ne '/'` fails with `Request_UnsupportedQuery` – Graph supports only `eq` on that property. The labs filter on `principalId` instead.
- Invitation emails come from `invites@<tenant>.onmicrosoft.com` since December 2025 (before: `invites@microsoft.com`). The onmicrosoft.com domain has no sender reputation; many recipients filter or reject it. Lab 1.2 avoids the mail entirely. For customers: set a verified custom domain as default (Exchange Online license needed) or send the redeem URL from your own system.
- Google federation: OAuth consent screen on *Testing* blocks every Google account that is not a listed test user – the error is on Google's side, not in Entra.
- The redeem URL exists only in the response to `POST /invitations`. Re-inviting the same address returns the same object ID and a fresh URL.

## Day 2 – Authentication and access

**Flow:** methods policy → TAP and passkeys → authentication strengths → SSPR → Conditional Access (Microsoft 13) → authentication flows → authentication context and protected actions → ID Protection → Conditional Access baseline in report-only (2.5) → Global Secure Access (demo).

**Demos**

1. *Per-user MFA vs. Conditional Access* – open **Users → Per-user MFA** and the methods policy migration status side by side. Message: per-user MFA still exists, but its method settings moved to the Authentication methods policy; MFA enforcement belongs in Conditional Access.
2. *Device code phishing in 60 seconds* – start `Invoke-DeviceCodeFlow.ps1` with the first-party Graph PowerShell client ID, hand the code to a participant, show that they sign in on the real Microsoft page and the token lands in your console. Then the Conditional Access block. Nothing explains the risk better.
3. *Authentication context ≠ authentication strength* – one policy on screen: context is the **target**, strength is the **grant**. The question "isn't authentication context the same as authentication strength?" comes up every time.
4. *Global Secure Access* (needs an Entra-joined Windows 11 VM with the client): enable the Microsoft traffic profile, show source IP restoration in the sign-in log, then a Conditional Access policy with the **compliant network** condition. Explain Internet Access and Private Access licensing (Entra Suite) on slides.

5. *Conditional Access baseline* – before Lab 2.5, show the baseline running in your demo tenant (`Import-CABaseline.ps1` against mslab.live) and walk through the persona model and the per-policy exclusion groups. Then the report-only tab of a real sign-in. Microsoft lab 13 teaches one policy; this is what a tenant actually needs, and the naming scheme is the part participants take home.

**Discussion:** Which of your production exceptions to device code flow are real? (Teams Rooms, Tunnel Gateway setup, Azure CLI on headless servers.) Which could move to workload identities?

**Known issues**

- Turning on a phishing-resistant policy before the user has a passkey locks the user out of registration – the TAP itself is not phishing-resistant. Lab 2.1 has the right order.
- An authentication-flows policy that targets *All resources* also hits device registration since September 2024 – exclude **Device Registration Service**.
- Protected actions need the policy **On**; in report-only the step-up is never satisfied and the user loops.
- Password change as risk remediation only works for users who can do MFA.
- Lab 2.5: The baseline's CA004 has no Device Registration Service exclusion; that difference to `LAB202` is a planned discussion point, not a bug in our lab.
- Our own lab policies are named `LAB201`–`LAB204` so they cannot be confused with the baseline's `CA201`–`CA204`.

## Day 3 – Workload identities and apps

This is the day where most uncertainty sits. The labs form one chain – keep the order.

**Flow:** application object vs. service principal → delegated permissions in Graph Explorer (3.1) → own SPA (3.2) → own API (3.3) → delegated client (3.4) → daemon with app role, secret then certificate (3.5) → credential delegation and application management policy (3.6) → workload identity federation (demo) → consent (3.7) → Defender for Cloud Apps.

The reference for participants is [Concepts](../Instructions/Concepts.html) – point to its sections instead of repeating slides.

**Whiteboard first**

| | App registration (application object) | Enterprise app (service principal) |
|---|---|---|
| Exists | once, in the home tenant | once per tenant that uses the app |
| Holds | client ID, redirect URIs, requested permissions, credentials, exposed API, app roles | consent grants, user assignment, Conditional Access targeting, local role assignments |
| Graph | `/applications` | `/servicePrincipals` |

Then the client type question: *can this app keep a secret from the person running it?* No → public client (SPA, mobile, desktop, CLI) → auth code + PKCE or device code, no credential. Yes → confidential client → auth code (web app) or client credentials (daemon), credential order managed identity › workload identity federation › certificate › secret.

**Demos**

1. *Same token, different app* – decode a Graph Explorer token (3.1) and a token from the own SPA (3.2) side by side: `aud` and `scp` identical, `appid` different.
2. *Dynamic consent* – show the SPA working with an **empty** API permissions blade, then show the grant under **Enterprise apps → Permissions**. `requiredResourceAccess` is a declaration; the `oauth2PermissionGrant` on the service principal is the permission. Then show where the declaration is mandatory: `/.default` in Lab 3.5.
3. *The jobTitle 403* – same call as standard user (403) and as User Administrator (204). Delegated = scope ∩ user rights.
4. *Workload identity federation – the credential nobody has to store* (after Lab 3.5, ~15 min). Runs from a separate demo repository in your own GitHub account; participants need no GitHub account and only watch.
   - App registration `Employee Sync WIF` with the Graph application permission `User.Read.All` and admin consent.
   - **Certificates & secrets → Federated credentials → + Add credential → GitHub Actions deploying Azure resources**: organization, repository, entity **Branch**, `main`. Show the generated subject `repo:<owner>/<repo>:ref:refs/heads/main` and the audience `api://AzureADTokenExchange`.
   - Copy [`wif-demo.yml`](https://github.com/happelm/SC-300/blob/main/Trainer/wif-demo.yml) to `.github/workflows/` of the demo repository, set the three repository variables, run it with **Run workflow**.
   - Step 1 prints the GitHub token: `iss` is GitHub, `sub` is exactly the subject from the federated credential. Step 2 sends that token as `client_assertion` to the same `/token` endpoint as the client credentials script – and gets an Entra token with `roles`. No secret in the repo, nothing to rotate.
   - Break it on purpose: run the workflow from another branch – `AADSTS700213` (no matching federated identity record). The subject is the trust boundary.
   - Two traps: the subject is matched **case-sensitively** (`repo:Happelm/…` ≠ `repo:happelm/…`), and a freshly added federated credential can take a few minutes to replicate – the first run may fail with `AADSTS70021`. Set it up before the session.
   - Message: this is free and is what every pipeline that still uses a stored secret should move to. For Azure resources the `azure/login` action does the same two calls.
5. *The SPA from Lab 3.2 behind Application Proxy* (~15 min, after Lab 3.2 or with the App Proxy slides). Tested on a GoDeploy VM: the same SPA, reachable from outside, with SSO.
   - On the VM that runs `serve -l 3000`: **Entra ID → Enterprise apps → Application proxy → Download connector service**, install and register the connector.
   - **Enterprise apps → + New application → Add an on-premises application**: name `ProxySPAApp`, internal URL `http://localhost:3000/`, pre-authentication **Microsoft Entra ID**. The external URL becomes `https://proxyspaapp-<tenant>.msappproxy.net`.
   - **Grant admin consent** for `User.Read` on the new enterprise app (**Permissions**). Since 30 June 2026 App Proxy no longer does this on creation. And **Users and groups** → assign Alex Wilber, because App Proxy apps have **Assignment required = Yes**.
   - Open the external URL as Alex Wilber in an **InPrivate window**. First error: *Need admin approval* with no way to request it. Cause: the missing admin consent above. With assignment required, users can never consent themselves, and without the admin consent workflow (Lab 3.7) there is no request button.
   - Second error after the page loads: `AADSTS50011` – the redirect URI `https://proxyspaapp-<tenant>.msappproxy.net` is missing in **SC300 SPA Demo** (the client ID in the message is the SPA, not the proxy app). Fix: **App registrations → SC300 SPA Demo → Authentication → Single-page application → Add URI**, exactly as in the message, without a trailing slash (`window.location.origin` has none). Keep `http://localhost:3000`.
   - Result: two sign-ins – first App Proxy pre-authentication against `ProxySPAApp`, then MSAL against `SC300 SPA Demo` – and the second one runs silently through SSO.
   - Message: two apps, two service principals, two consents. Admin consent lets the **app** in, assignment lets the **user** in – different things. App Proxy protects the door; the SPA still signs in on its own and needs its own redirect URI.
6. *Error messages with AI* – paste an `AADSTS` error into Claude and let it explain cause and fix; then verify against the error code reference. Good moment for "AI as sparring partner, not oracle": ask it to generate a Graph script with permission GUIDs and check the GUIDs with `Find-MgGraphPermission`.

**Day 3 labs and the skills outline** – useful when someone asks why we leave the Microsoft lab guide:

| Objective (Plan and implement workload identities) | Covered in |
|---|---|
| Plan for app registrations | Concepts 1–2, Lab 3.3 |
| Create app registrations | Labs 3.2, 3.3, 3.4, 3.5 |
| Configure app authentication | Lab 3.2 (SPA, PKCE), 3.4 (public client), 3.5 (secret, certificate), WIF demo |
| Configure API permissions | Labs 3.1, 3.2, 3.4, 3.5 |
| Create app roles | Lab 3.3, 3.5 |
| Configure and manage user and admin consent | Labs 3.2, 3.4, 3.7 |
| Assign Microsoft Entra roles to manage enterprise applications | Lab 3.6 |

**Known issues**

- `aboutMe`, `skills`, `interests` are SharePoint user profile attributes, not directory attributes – they often fail on `v1.0` for reasons that have nothing to do with permissions. Use `mobilePhone` for write tests.
- `AADSTS9002326` (*cross-origin token redemption is permitted only for the Single-Page Application client type*) – the redirect URI is under **Web** instead of **SPA**. Shows up the moment someone publishes the SPA behind Application Proxy (demo 5) and adds the new URL to the wrong platform.
- `npx serve` fails with *could not determine executable to run* on fresh Node installs – install `serve` globally.
- The SPA demo shows a clear message for the usual setup errors (placeholder IDs, `file://`, MSAL not loaded). If a participant reports "nothing happens on sign-in", open the browser console.
- `Update-MgUser` with the application permission `User.ReadWrite.All` fails with 403 for users that hold admin roles – make sure Alex Wilber has no role assignment left (Lab 3.5, Part D).
- The application management policy in Lab 3.6 also blocks admins. It is scoped to `Employee Sync` on purpose; a tenant-wide *Block password addition* would break Lab 3.5 Part B for everyone who runs it later.
- Admin consent workflow takes up to an hour to become active after enabling it – enable it before lunch, use it after.

## Day 4 – Governance and monitoring

**Flow:** entitlement management → access reviews → terms of use → PIM (Microsoft 26) → PIM with authentication context and PIM for Groups (4.1) → external user lifecycle → logs and Graph (4.2) → Secure Score.

**Demos**

1. *Lifecycle Workflows* (not licensed in the hosted tenant) – joiner workflow with a *Generate TAP and send email* task to the manager. Connects Day 2 (TAP) with Day 4.
2. *PIM "require MFA" vs. authentication context* – activate a role twice: once with the MFA setting (no prompt, the session already has MFA), once with the context (passkey prompt).

**Known issues**

- Creating a terms of use page counts as a Conditional Access change – it fails while the protected actions from Lab 2.3 exist. Remove them before Microsoft lab 23.
- PIM activations take a minute or two to apply; sign out and in before testing the new role.

## Exam traps worth one slide each

- ROPC (app collects user name and password) is never the right answer.
- Implicit flow for a new SPA is wrong – auth code with PKCE.
- Managed identity only exists for code running in Azure. On-premises: certificate or workload identity federation.
- A delegated call fails despite a big scope → the user lacks the directory right, not the app.
- Client credentials request `…/.default`, never single scopes.
- `PATCH` returning 204 is success.
- Authentication context is a target, authentication strength is a grant control.
- Block device code flow with Conditional Access → Conditions → Authentication flows; manage exceptions just in time.

## Pre-course checklist

- [ ] Study guide checked for a new skills outline
- [ ] Every *draft* lab run once in a hosted tenant – remove the draft banner and "(draft)" in `index.md`/`README.md` for each lab that ran
- [ ] Demo tenant with Entra Suite or Governance trial for Lifecycle Workflows and Global Secure Access, plus an Entra-joined Windows 11 VM with the GSA client
- [ ] `Import-CABaseline.ps1` run once against a fresh hosted tenant (Lab 2.5) and against the demo tenant
- [ ] Graph calls in Lab 4.2 (sign-in logs, audit logs, PIM requests) run once – they are checked against the documentation only
