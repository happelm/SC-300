---
title: 'Trainer – Day 4'
---

# Day 4 – Governance and monitoring

[← Day 3](Day3.html) · [Trainer playbook](Playbook.html)

**Flow:** configuration snapshot and monitor first thing in the morning (4.6 A) → entitlement management (Microsoft 22) → access reviews → terms of use → PIM (Microsoft 26) → PIM for Groups with approval (4.1) → Azure resources in PIM (Microsoft 11) → external user lifecycle → ID Protection: user risk (2.4, if skipped on Day 2) and sign-in risk from Tor (4.2) → custom security attributes (4.3) → partner access with connected organizations, in pairs (4.4) → backup and recovery (4.5) → Entra hygiene as code (4.7) → drift from the morning (4.6 B) → the whole course in the logs (4.8) → KQL (Microsoft 27) → Secure Score.

Monitoring is the lever for extra time on Day 4: 2.4 and 4.2 together are about 80 minutes, and 4.2 has a built-in wait of 10–15 minutes – start it before a break or run 4.3 in the gap.

## Demos

### Demo 1 – Lifecycle Workflows

Not licensed in the hosted tenant – run it in your demo tenant.

1. Joiner workflow with a *Generate TAP and send email* task to the manager.

**Message:** connects Day 2 (TAP) with Day 4.

### Demo 2 – PIM "require MFA" vs. authentication context

1. Activate a role with the MFA setting – no prompt, the session already has MFA.
2. Activate a role with the authentication context – passkey prompt.

## Known issues

- **No Log Analytics in GoDeploy:** diagnostic settings need a workspace in a subscription of the *same* tenant plus Global or Security Administrator there. GoDeploy gives either a tenant (Global Administrator) or a subscription in another tenant (normal user) – never both. Workbooks, CA insights and Usage & insights pages that need a workspace stay empty; 4.8 and 4.2 use the built-in reports and Graph instead. Microsoft lab 27 covers KQL.
- **Lab 4.6 – timing:** a monitor runs every 6 hours, fixed. Part A must happen before about 10:00, otherwise Part B finds no result before the end of the day. If the drift is not there yet in the afternoon, show `configurationMonitoringResults` and come back to it after Lab 4.8. Untested in the WWL tenants: whether the *Unified Tenant Configuration Management* service principal exists already and whether the portal page grants the permissions in one go – the lab has the Graph fallback.
- **Lab 4.5 – backup times:** Standard backups are taken once a day at a time Microsoft picks. The scoped difference report in Part D needs a backup taken **before** the changes in Part C – if the newest one is from after them, take the one before. The first difference report against a backup loads it first (status *Loading data*), which can take several minutes – start Part B before a break.
- **Lab 4.7 – scripts:** written against the Graph documentation, property names checked against the demo tenant (mslab.live) with Lokka, not run end to end in a WWL tenant yet. They need `Microsoft.Graph.Authentication` with `-Scope CurrentUser` – on a VM with the private network connector (Day 3, Demo 5) the user module path is missing, see Day 3 known issues. Part D (unattended) reuses `Employee Sync` from Lab 3.5; on a new VM it creates a new certificate.
- **Lab 4.2 – Tor:** Microsoft documents *Anonymous IP address* as the one detection that is easy to simulate (real-time, report within 10–15 minutes). If a Tor exit node is refused, a new circuit usually helps. Untested in GoDeploy so far: whether the VM network lets Tor connect at all – check before the course; fallback is the trainer laptop or a phone hotspot with Tor Browser, signing in as Risk Tester.
- **Lab 4.2 – Defender XDR disables Risk Tester:** in the WWL tenant automatic attack disruption disabled Risk Tester after the Tor sign-ins (tested 2026-12-03). Neither ID Protection nor Conditional Access disables accounts – Audit logs show the Defender service as actor. Dismissing the user risk does not enable the account. Step 17: the participants open the case in the Defender portal (**Cases**, new, at the top of the menu – formerly Incidents) and enable the account again – one Tor sign-in, and XDR acts without an admin.
- **Lab 4.3 – Graph Explorer as tagged app:** untested whether a Microsoft first-party service principal such as Graph Explorer accepts a custom security attribute in every tenant. If **Add assignment** is missing on it, tag `Employee Client` or `SC300 SPA Demo` instead and sign in through that app – Lab 4.3, Part D.
- **Lab 4.4 – pairs:** every participant needs the neighbour's `…onmicrosoft.com` domain and must request with **their own** Alex Wilber. Odd number: be the partner yourself with your demo tenant. The request page appears only if the partner tenant is a *Configured* connected organization **and** the access package policy targets it – check both first when someone sees *no access packages*.
- **Lab 4.8 is the closing lab:** it reads the traces of 2.2, 3.x, 4.1, 4.2 and 4.4. Questions whose lab was skipped simply return nothing – say so up front.
- Creating a terms of use page counts as a Conditional Access change – it fails while the protected actions from Lab 2.3 exist. Remove them before Microsoft lab 23.
- **PIM for Groups in Graph Explorer:** `assignmentScheduleRequests` and `eligibilityScheduleRequests` returned 403 with the documented `…Read.AzureADGroup` permissions – Graph Explorer needs `PrivilegedAssignmentSchedule.ReadWrite.AzureADGroup` and `PrivilegedEligibilitySchedule.ReadWrite.AzureADGroup` (tested 2026-12-03). Labs 4.1 and 4.8 say so.
- PIM activations apply right away in our tests – a browser reload (F5) is enough. Many docs still say to sign out and in.

[← Day 3](Day3.html) · [Trainer playbook](Playbook.html)
