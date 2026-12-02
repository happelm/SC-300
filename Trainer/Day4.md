---
title: 'Trainer – Day 4'
---

# Day 4 – Governance and monitoring

[← Day 3](Day3.html) · [Trainer playbook](Playbook.html)

**Flow:** entitlement management → access reviews → terms of use → PIM (Microsoft 26) → PIM with authentication context and PIM for Groups (4.1) → external user lifecycle → logs and Graph (4.2) → Secure Score.

## Demos

### Demo 1 – Lifecycle Workflows

Not licensed in the hosted tenant – run it in your demo tenant.

1. Joiner workflow with a *Generate TAP and send email* task to the manager.

**Message:** connects Day 2 (TAP) with Day 4.

### Demo 2 – PIM "require MFA" vs. authentication context

1. Activate a role with the MFA setting – no prompt, the session already has MFA.
2. Activate a role with the authentication context – passkey prompt.

## Known issues

- Creating a terms of use page counts as a Conditional Access change – it fails while the protected actions from Lab 2.3 exist. Remove them before Microsoft lab 23.
- PIM activations take a minute or two to apply; sign out and in before testing the new role.

[← Day 3](Day3.html) · [Trainer playbook](Playbook.html)
