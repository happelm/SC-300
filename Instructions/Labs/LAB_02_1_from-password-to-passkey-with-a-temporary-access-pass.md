---
title: 'Lab 2.1 – From password to passkey with a Temporary Access Pass'
lab:
    title: 'Lab 2.1 – From password to passkey with a Temporary Access Pass'
    module: 'Day 2 – Authentication and access'
---

# Lab 2.1 – From password to passkey with a Temporary Access Pass

**Estimated time:** 45 minutes

> **Draft:** This lab is new and has not been run in this environment yet. If a step behaves differently, tell the trainer.

**Goal:** Bianca Pisani gets a Temporary Access Pass (TAP), registers a passkey in Microsoft Authenticator with it, and from then on a Conditional Access policy accepts only phishing-resistant sign-ins for this user.

**Why:** The Microsoft lab 08 still teaches per-user MFA – the model Microsoft recommends switching away from. Modern onboarding has no password and no SMS in it: the helpdesk issues a short-lived TAP, the user registers a phishing-resistant method, and Conditional Access requires exactly that strength. This lab builds that chain end to end.

You need your phone with Microsoft Authenticator (Android 14 or later, iOS 17 or later).

### Part A – Where are we coming from

1. **Entra ID → Users → Per-user MFA** – check that no user is **Enabled** or **Enforced**. Per-user MFA and Conditional Access MFA should not be mixed: per-user MFA asks on every sign-in and ignores everything Conditional Access knows about the session.

2. **Entra ID → Authentication methods → Policies** – this page is now the only place where authentication methods are managed. The method settings in the old MFA service settings and in **Password reset → Authentication methods** were retired on 30 September 2025, and so was the **Manage migration** switch. If you find older guides that tell you to enable a method there, ignore them.

### Part B – Enable the methods

3. **Entra ID → Groups → New group** – security group `SC300-Passwordless`, member: Bianca Pisani.

4. **Authentication methods → Policies → Temporary Access Pass** → **Enable**, target `SC300-Passwordless`. **Configure**:

   | Setting | Value |
   |---|---|
   | Minimum lifetime | 1 hour |
   | Maximum lifetime | 8 hours |
   | Default lifetime | 1 hour |
   | One-time use | **Yes** |

5. **Authentication methods → Policies → Passkey (FIDO2)** → **Enable**, target `SC300-Passwordless`. On **Configure**, if a banner offers passkey profiles, opt in. Add a profile:

   | Setting | Value |
   |---|---|
   | Name | `Authenticator passkeys` |
   | Passkey types | **Device-bound** |
   | Target specific AAGUIDs | **Allow** → **+ Add AAGUID → Microsoft Authenticator** |

   On **Enable and target**, assign this profile to `SC300-Passwordless` and **Save**.

### Part C – Onboard the user

6. **Entra ID → Users →** Bianca Pisani **→ Authentication methods → + Add authentication method → Temporary Access Pass** – one-time use, 1 hour. Copy the pass – it is shown only once.

7. Check what will happen at sign-in: **Authentication methods → Registration campaign**. In most tenants the state is **Microsoft managed** – then every user who is enabled for passkeys is asked to set one up right after a sign-in with MFA. The TAP counts as MFA, so Bianca Pisani will usually be nudged immediately.

8. In the user browser (sign out first), go to `https://myapplications.microsoft.com` and sign in as Bianca Pisani. Choose **Use a Temporary Access Pass** instead of the password. You have 10 minutes with a one-time TAP – the TAP is gone after the first sign-in, the session is what counts.

   - **If you see "Set up a passkey"** (the registration campaign): **Next** → in the Windows dialog choose **iPhone, iPad or Android device** → scan the QR code with the phone and save the passkey in **Microsoft Authenticator** → name it → **Done**.
   - **If no prompt appears** (campaign off, or snoozed): go to `https://aka.ms/mysecurityinfo` → **+ Add sign-in method → Passkey** → **Microsoft Authenticator** and follow the prompts on the phone.

   Either way the result is the same passkey in Authenticator. The campaign is how users meet it in real life; Security info is the way a helpdesk explains it on the phone.

9. Check: `https://aka.ms/mysecurityinfo` lists **Passkey in Microsoft Authenticator** for Bianca Pisani.

### Part D – Require the strength

10. **Entra ID → Conditional Access → Policies → + New policy**:

    | Setting | Value |
    |---|---|
    | Name | `LAB201 – Phishing-resistant MFA – SC300-Passwordless` |
    | Users | Include `SC300-Passwordless`; exclude your admin account |
    | Target resources | **All resources** |
    | Grant | **Require authentication strength → Phishing-resistant MFA** |
    | Enable policy | **On** |

11. In a fresh InPrivate window, sign in as Bianca Pisani at `https://myapplications.microsoft.com` – first with **password** only (use **Other ways to sign in** if the passkey is offered).

12. Sign in again, this time with the **passkey**.

13. As admin: **Entra ID → Monitoring & health → Sign-in logs** – open both sign-ins of Bianca Pisani. Check **Authentication Details** and the **Conditional Access** tab.

### Checkpoint

- [ ] Bianca Pisani signed in with a TAP and registered a passkey in Authenticator
- [ ] A password sign-in of Bianca Pisani is not enough – the user is asked for a stronger method
- [ ] The passkey sign-in succeeds; the sign-in log shows the passkey and `LAB201` as **Success**

**Note – order matters:** If `LAB201` is on before the user has a passkey, the user can no longer register one. The TAP is not phishing-resistant, and the Security info page is itself a resource – `LAB201` targets **All resources**, so it applies there too.

A separate policy for the user action **Register security information** does **not** help: it is evaluated *in addition to* every policy that targets All resources, not instead of them. The user must satisfy both.

What works in production:

| Option | How | Trade-off |
|---|---|---|
| **Custom authentication strength** | **Authentication methods → Authentication strengths → + New**: all phishing-resistant combinations **plus Temporary Access Pass (one-time use)**. Use this strength in the policy instead of the built-in one. | Simple. A TAP is short-lived and issued by the helpdesk, so accepting it is a deliberate, controlled exception. |
| **Split by platform** | Desktop policy: passkey only. Mobile policy (Android, iOS): TAP or passkey. The user signs in to Authenticator on the phone with the TAP and registers the passkey there. | Microsoft's documented pattern for passkeys in Authenticator. Two policies to maintain. |
| **Onboarding group** | New users start in a group that is excluded from the policy and are moved into it after registration – manually or with a Lifecycle Workflow. | Works with any method, but the exclusion is a gap and must be watched. |

Lab tip: to see the lock-out, issue Bianca Pisani a second TAP while `LAB201` is on and try to open Security info. Then switch `LAB201` to the custom strength and try again.

**Why not SMS or Authenticator push:** Both can be relayed by an adversary-in-the-middle phishing page. A passkey is bound to the real sign-in domain – the phishing page cannot get a valid signature for `login.microsoftonline.com`.
