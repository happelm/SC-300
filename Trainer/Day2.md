---
title: 'Trainer – Day 2'
---

# Day 2 – Authentication and access

[← Day 1](Day1.html) · [Trainer playbook](Playbook.html) · [Day 3 →](Day3.html)

**Flow:** methods policy → TAP and passkeys → authentication strengths → SSPR → Conditional Access (Microsoft 13) → authentication flows → authentication context and protected actions → ID Protection → Conditional Access baseline in report-only (2.5) → Global Secure Access (demo).

## Demos

### Demo 1 – Per-user MFA vs. Conditional Access

1. Open **Users → Per-user MFA** and the methods policy migration status side by side.

**Message:** per-user MFA still exists, but its method settings moved to the Authentication methods policy; MFA enforcement belongs in Conditional Access.

### Demo 2 – Device code phishing in 60 seconds

1. Start `Invoke-DeviceCodeFlow.ps1` with the first-party Graph PowerShell client ID.
2. Hand the code to a participant.
3. They sign in on the real Microsoft page – and the token lands in your console.
4. Then show the Conditional Access block.

**Message:** nothing explains the risk better.

### Demo 3 – Authentication context ≠ authentication strength

1. One policy on screen: context is the **target**, strength is the **grant**.

**Message:** the question "isn't authentication context the same as authentication strength?" comes up every time.

### Demo 4 – Global Secure Access

Needs an Entra-joined Windows 11 VM with the client.

1. Enable the Microsoft traffic profile.
2. Show source IP restoration in the sign-in log.
3. Create a Conditional Access policy with the **compliant network** condition.

Explain Internet Access and Private Access licensing (Entra Suite) on slides.

### Demo 5 – Conditional Access baseline

Before Lab 2.5.

1. Show the baseline running in your demo tenant (`Import-CABaseline.ps1` against mslab.live).
2. Walk through the persona model and the per-policy exclusion groups.
3. Open the report-only tab of a real sign-in.

**Message:** Microsoft lab 13 teaches one policy; this is what a tenant actually needs, and the naming scheme is the part participants take home.

## Discussion

Which of your production exceptions to device code flow are real? (Teams Rooms, Tunnel Gateway setup, Azure CLI on headless servers.) Which could move to workload identities?

## Known issues

- **Microsoft-managed policies:** none in the WWL lab tenants (checked 2026-12-01). Labs 2.2 and 2.4 only check for them; in customer tenants *Block device code flow* and the risk policies are often On and win over your own policies.
- **Lab 2.1 – background for questions (not in the lab):**
  - WWL tenants have TAP and Passkey (Default profile, no key restrictions) enabled for All users.
  - SSPR is scoped to the group `SSPRSecurityGroupUsers` – our lab users are not in it, so no SSPR registration wizard appears after the TAP sign-in. (If a user is in SSPR scope with *Require users to register when signing in*, the wizard *Keep your account secure* appears and asks for password-reset methods – a passkey is not an SSPR method.)
  - The **registration campaign** on *Microsoft managed* means Microsoft decides – currently **enabled**, nudging for passkeys after MFA with a fixed 1-day snooze; only *Disabled* turns it off.
  - Passkey on the **lab VM** (Windows Hello) instead of QR/Bluetooth cross-device: the GoDeploy VMs have no Bluetooth. Tested 2026-12-01: works after setting a Windows Hello PIN on the VM (step 4), with Enhanced mode off – Enhanced mode is RDP and sends the WebAuthn request to the client PC.
  - New since Nov 2026: *Allow password change after secure sign-in* (Password method → Configure) lets passkey users change their password in Security info without the old one – separate from SSPR.
- **TAP vs. phishing-resistant strength (Lab 2.1):** a policy for the user action *Register security information* is evaluated in addition to All-resources policies, not instead. With `LAB201` on, a TAP cannot reach Security info. Fix: custom authentication strength incl. TAP, or a mobile/desktop split.
- Turning on a phishing-resistant policy before the user has a passkey locks the user out of registration – the TAP itself is not phishing-resistant. Lab 2.1 has the right order.
- An authentication-flows policy that targets *All resources* also hits device registration since September 2024 – exclude **Device Registration Service**.
- Protected actions need the policy **On**; in report-only the step-up is never satisfied and the user loops.
- **Lab 2.4 – where the risk comes from:** Bianca Pisani becomes High risk only through `confirmCompromised` (Graph) in step 3 – nothing else sets it. `LAB204` uses **Require risk remediation** (works for passwordless users) instead of the old **Require password change**.
- Password change as risk remediation only works for users who can do MFA.
- Lab 2.5: The baseline's CA004 has no Device Registration Service exclusion; that difference to `LAB202` is a planned discussion point, not a bug in our lab.
- Our own lab policies are named `LAB201`–`LAB204` so they cannot be confused with the baseline's `CA201`–`CA204`.

[← Day 1](Day1.html) · [Trainer playbook](Playbook.html) · [Day 3 →](Day3.html)
