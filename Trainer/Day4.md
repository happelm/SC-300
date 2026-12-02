---
title: 'Trainer – Day 4'
---

# Day 4 – Governance and monitoring

[← Day 3](Day3.html) · [Trainer playbook](Playbook.html)

**Flow:** entitlement management (Microsoft 22) → access reviews → terms of use → PIM (Microsoft 26) → PIM for Groups with approval (4.1) → Azure resources in PIM (Microsoft 11) → external user lifecycle → ID Protection: user risk (2.4, if skipped on Day 2) and sign-in risk from Tor (4.2) → custom security attributes (4.3) → partner access with connected organizations, in pairs (4.4) → the whole course in the logs (4.5) → KQL (Microsoft 27) → Secure Score.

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

- **No Log Analytics in GoDeploy:** diagnostic settings need a workspace in a subscription of the *same* tenant plus Global or Security Administrator there. GoDeploy gives either a tenant (Global Administrator) or a subscription in another tenant (normal user) – never both. Workbooks, CA insights and Usage & insights pages that need a workspace stay empty; 4.5 and 4.2 use the built-in reports and Graph instead. Microsoft lab 27 covers KQL.
- **Lab 4.2 – Tor:** Microsoft documents *Anonymous IP address* as the one detection that is easy to simulate (real-time, report within 10–15 minutes). If a Tor exit node is refused, a new circuit usually helps. Untested in GoDeploy so far: whether the VM network lets Tor connect at all – check before the course; fallback is the trainer laptop or a phone hotspot with Tor Browser, signing in as Risk Tester.
- **Lab 4.3 – Graph Explorer as tagged app:** untested whether a Microsoft first-party service principal such as Graph Explorer accepts a custom security attribute in every tenant. If **Add assignment** is missing on it, tag `Employee Client` or `SC300 SPA Demo` instead and sign in through that app – Lab 4.3, Part D.
- **Lab 4.4 – pairs:** every participant needs the neighbour's `…onmicrosoft.com` domain and must request with **their own** Alex Wilber. Odd number: be the partner yourself with your demo tenant. The request page appears only if the partner tenant is a *Configured* connected organization **and** the access package policy targets it – check both first when someone sees *no access packages*.
- **Lab 4.5 is the closing lab:** it reads the traces of 2.2, 3.x, 4.1, 4.2 and 4.4. Questions whose lab was skipped simply return nothing – say so up front.
- **Lab 4.2 – report-only results in Graph:** on v1.0 `reportOnlyFailure` and the other report-only values come back as `unknownFutureValue` without the header `Prefer: include-unknown-enum-members` – the lab uses beta for that query.
- Creating a terms of use page counts as a Conditional Access change – it fails while the protected actions from Lab 2.3 exist. Remove them before Microsoft lab 23.
- PIM activations take a minute or two to apply; sign out and in before testing the new role.

[← Day 3](Day3.html) · [Trainer playbook](Playbook.html)
