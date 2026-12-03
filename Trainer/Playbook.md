---
title: 'Trainer playbook'
---

# SC-300 trainer playbook

How this course is run: which Microsoft labs we keep or replace and why, the lab environment, and what changed in Entra. Each day has its own page with flow, demos and the issues that have cost time before. Participants may read this too – nothing here is a secret, and knowing the traps is part of the skill.

> Before every run: check the [study guide](https://learn.microsoft.com/credentials/certifications/resources/study-guides/sc-300) for a new skills outline and run every lab marked *draft* once in a fresh hosted tenant.

## Day by day

Flow, demos, discussion questions and known issues for each day:

| Day | Topic | Demos |
|---|---|---|
| [Day 1](Day1.html) | Identities and external users | Object IDs, restricted management AU, Entra Connect / Cloud Sync |
| [Day 2](Day2.html) | Authentication and access | Per-user MFA vs. CA, device code phishing, context vs. strength, Global Secure Access, CA baseline |
| [Day 3](Day3.html) | Workload identities and apps | Token comparison, dynamic consent, jobTitle 403, workload identity federation, SPA behind App Proxy, errors with AI |
| [Day 4](Day4.html) | Governance and monitoring | Lifecycle Workflows, PIM MFA vs. authentication context |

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
| 26 PIM for roles | Keep, extend → 4.1 | Eligible directly on the role; 4.1 adds PIM for Groups with approval – the pattern for larger tenants. Authentication context on activation: trainer demo (Day 4) |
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
| PIM *Iteration 2* beta APIs retired October 28, 2026 | Retired | Old scripts break; Lab 4.7 uses the current `roleAssignmentScheduleRequests` API |
| Agent ID, agent lifecycle policies, Conditional Access for agents | GA / Preview | Day 1 or 4 outlook; the baseline's CA5xx policies are skipped (Agent 365 licensing) |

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
- [ ] Graph calls in Lab 4.7 (sign-in logs, audit logs, PIM requests) run once – they are checked against the documentation only
