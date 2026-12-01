---
title: 'Lab 2.1 – From password to passkey with a Temporary Access Pass'
lab:
    title: 'Lab 2.1 – From password to passkey with a Temporary Access Pass'
    module: 'Day 2 – Authentication and access'
---

# Lab 2.1 – From password to passkey with a Temporary Access Pass

**Estimated time:** 35 minutes

> **Draft:** This lab is new and has not been run in this environment yet. If a step behaves differently, tell the trainer.

**Goal:** Bianca Pisani gets a Temporary Access Pass (TAP), uses it to create a passkey on your lab VM, and from then on Conditional Access accepts only a phishing-resistant sign-in for her.

**Why:** Modern onboarding has no password and no SMS in it: the helpdesk issues a short-lived TAP, the user creates a passkey with it, and Conditional Access requires exactly that strength. This lab builds the chain end to end – three steps, nothing more.

```text
Helpdesk issues TAP  →  user signs in with TAP, creates passkey  →  Conditional Access requires passkey
```

### Part A – Prepare (as admin)

1. **Entra ID → Groups → New group** – security group `SC300-Passwordless`, member: Bianca Pisani.

2. **Entra ID → Authentication methods → Policies** – check that **Temporary Access Pass** and **Passkey (FIDO2)** are **Enabled** for **All users**. In the WWL lab tenants both are already on – nothing to change. If not, enable both for All users.

3. **Entra ID → Users →** Bianca Pisani **→ Authentication methods → + Add authentication method → Temporary Access Pass** – lifetime **1 hour**, **One-time use: No**. Copy the pass – it is shown only once.

### Part B – Create the passkey (as Bianca Pisani)

Switch **Enhanced mode** of the lab VM **off** before you start (VM window toolbar → **Enhanced mode** / **Basic session**). Enhanced mode is an RDP connection – Windows then forwards passkey requests to your own PC instead of the VM.

4. On the lab VM: **Settings → Accounts → Sign-in options → PIN (Windows Hello) → Set up** – confirm with the password of the local VM account and choose a PIN. Without a Windows Hello PIN, Windows can't store a passkey on the VM and only offers a USB security key.

5. In the user browser (sign out first), go to `https://aka.ms/mysecurityinfo` and sign in as Bianca Pisani. Choose **Use a Temporary Access Pass** instead of the password.

   If a page **Let's keep your account secure** appears right after the sign-in, that is Microsoft's registration campaign – you can follow it and choose this Windows device, the result is the same. Otherwise continue with the next step.

6. **+ Add sign-in method → Passkey → Next**. Windows asks where to save the passkey: choose **this Windows device** (Windows Hello). Confirm with your Windows Hello **PIN**. Name the passkey `Lab VM` → **Done**.

   If Windows only offers a USB security key, the PIN from step 4 is missing or Enhanced mode is still on.

7. Security info now lists the **Passkey** for Bianca Pisani.

**Optional – a second passkey on your phone:** In **Microsoft Authenticator** (Android 14+, iOS 17+): **+ → Work or school account → Sign in** → Bianca Pisani's user name → **Use a Temporary Access Pass** → follow the prompts to create the passkey and allow Authenticator as passkey provider. Everything happens in the app – no QR code, no Bluetooth. Remove the account from Authenticator at the end of the course.

### Part C – Require the passkey

8. **Entra ID → Conditional Access → Policies → + New policy**:

   | Setting | Value |
   |---|---|
   | Name | `LAB201 – Phishing-resistant MFA – SC300-Passwordless` |
   | Users | Include `SC300-Passwordless`; exclude your admin account |
   | Target resources | **All resources** |
   | Grant | **Require authentication strength → Phishing-resistant MFA** |
   | Enable policy | **On** |

9. In a fresh InPrivate window, sign in as Bianca Pisani at `https://myapplications.microsoft.com` with her **password** (use **Other ways to sign in** if the passkey is offered first). The password is not enough – Entra asks for a stronger method.

10. Sign in again and choose **Face, fingerprint, PIN or security key** → Windows Hello PIN. You are in.

11. As admin: **Entra ID → Monitoring & health → Sign-in logs** – open both sign-ins of Bianca Pisani. Compare **Authentication Details** and the **Conditional Access** tab.

### Checkpoint

- [ ] Bianca Pisani signed in with a TAP and created a passkey
- [ ] With `LAB201` on, her password alone is not enough
- [ ] The passkey sign-in succeeds; the sign-in log shows the passkey and `LAB201` as **Success**

**Order matters:** Create the passkey first, then switch on `LAB201`. The TAP is not phishing-resistant – with `LAB201` already on, Bianca Pisani could not even reach Security info to create her passkey. In production you solve this with a custom authentication strength that also accepts a one-time TAP.

**Why not SMS or Authenticator push:** Both can be relayed by an adversary-in-the-middle phishing page. A passkey is bound to the real sign-in domain – the phishing page cannot get a valid signature for `login.microsoftonline.com`. Microsoft-provided SMS and voice MFA end on 1 February 2027.
