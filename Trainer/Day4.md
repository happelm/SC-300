---
title: 'Trainer – Day 4'
---

# Day 4 – Governance and monitoring

[← Day 3](Day3.html) · [Trainer playbook](Playbook.html)

**Flow:** entitlement management → access reviews → terms of use → PIM (Microsoft 26) → PIM with authentication context and PIM for Groups (4.1) → external user lifecycle → ID Protection: user risk (2.4, if skipped on Day 2) and sign-in risk from Tor (4.3) → logs and Graph (4.2) → Secure Score.

Monitoring is the lever for extra time on Day 4: 2.4 and 4.3 together are about 80 minutes, and 4.3 has a built-in wait of 10–15 minutes – start it before a break or run 4.2 in the gap.

## Demos

### Demo 1 – Lifecycle Workflows

Not licensed in the hosted tenant – run it in your demo tenant.

1. Joiner workflow with a *Generate TAP and send email* task to the manager.

**Message:** connects Day 2 (TAP) with Day 4.

### Demo 2 – PIM "require MFA" vs. authentication context

1. Activate a role with the MFA setting – no prompt, the session already has MFA.
2. Activate a role with the authentication context – passkey prompt.

## Known issues

- **No Log Analytics in GoDeploy:** diagnostic settings need a workspace in a subscription of the *same* tenant plus Global or Security Administrator there. GoDeploy gives either a tenant (Global Administrator) or a subscription in another tenant (normal user) – never both. Workbooks, CA insights and Usage & insights pages that need a workspace stay empty; 4.2 and 4.3 use the built-in reports and Graph instead. Microsoft lab 27 covers KQL.
- **Lab 4.3 – Tor:** Microsoft documents *Anonymous IP address* as the one detection that is easy to simulate (real-time, report within 10–15 minutes). If a Tor exit node is refused, a new circuit usually helps. Untested in GoDeploy so far: whether the VM network lets Tor connect at all – check before the course; fallback is the trainer laptop or a phone hotspot with Tor Browser, signing in as Risk Tester.
- **Lab 4.3 – report-only results in Graph:** on v1.0 `reportOnlyFailure` and the other report-only values come back as `unknownFutureValue` without the header `Prefer: include-unknown-enum-members` – the lab uses beta for that query.
- Creating a terms of use page counts as a Conditional Access change – it fails while the protected actions from Lab 2.3 exist. Remove them before Microsoft lab 23.
- PIM activations take a minute or two to apply; sign out and in before testing the new role.

[← Day 3](Day3.html) · [Trainer playbook](Playbook.html)
