---
title: 'Appendix – Conventions, objects, error codes'
---

# Appendix – Conventions, objects, error codes

## Conventions

- **Bianca Pisani** and **Alex Wilber** are the built-in users of the own labs ([Lab 0.1](Labs/LAB_00_1_set-up-your-lab.html)). Bianca becomes passwordless and later privileged; Alex stays a standard user.
- **Admin** – your normal browser window, signed in as `admin@WWLx…`. **Bianca or Alex** – always an **InPrivate window** (`Ctrl+Shift+N`). Close all **InPrivate windows** to switch user.
- In Graph Explorer, set the method in the drop-down left of the URL box, clear the URL box and paste only the URL from the lab. Values in `{braces}` or `<angle brackets>` are placeholders.

## Objects created in the own labs

| Object | Type | Lab | Used again in |
|---|---|---|---|
| `AU-Sales` | Administrative unit | 1.1 | – |
| `SC300-Passwordless` | Security group (Bianca Pisani) | 2.1 | 2.3, 2.4 |
| `SC300-DeviceCode-Exception` | Security group, empty by default | 2.2 | 3.4, 4.1 (optional) |
| `LAB201 – Phishing-resistant MFA – SC300-Passwordless` | Conditional Access policy | 2.1 | 2.3 |
| `LAB202 – Block device code flow` | Conditional Access policy | 2.2 | 3.4 |
| `LAB203 – Step-up c1 – phishing-resistant` | Conditional Access policy | 2.3 | – |
| `LAB204 – High user risk – require risk remediation` | Conditional Access policy | 2.4 | – |
| `CA000`–`CA404` (31 policies), `… - Exclude` groups, `ALLOWED COUNTRIES` | Conditional Access baseline, report-only | 2.5 | 4.7, 4.8 |
| `Phishing-resistant step-up` (`c1`) | Authentication context | 2.3 | – |
| `SC300 SPA Demo` | App registration (SPA) | 3.2 | 3.7 |
| `Employee API` | App registration (resource) | 3.3 | 3.4, 3.5, 3.6 |
| `Employee Client` | App registration (public client) | 3.4 | – |
| `Employee Sync` | App registration (daemon) – secret, certificate `CN=Employee Sync`, Graph `User.ReadWrite.All` | 3.5 | 3.6, 4.7, 4.8 |
| `App Credential Manager` | Custom role | 3.6 | – |
| *Block password addition* for `Employee Sync` | Application management policy | 3.6 | – |
| `SC300-UserAdmins-JIT` | Role-assignable security group, *User Administrator* active; Alex Wilber eligible member via PIM | 4.1 | – |
| `Risk Tester` (`risk.tester`) | User without MFA | 4.2 | – |
| `LAB205 – Medium and high sign-in risk – require MFA` | Conditional Access policy | 4.2 | – |
| Attribute sets `HR` (`CostCenter`, `Clearance`) and `AppSecurity` (`Sensitivity`) | Custom security attributes – cannot be deleted, only deactivated | 4.3 | – |
| `LAB206 – Apps tagged High – require MFA` | Conditional Access policy, report-only | 4.3 | – |
| `SC300-Delete-Me` (only if `SC300-Partner-Project` doesn't exist) | Security group, deleted and recovered | 4.5 | – |
| Application permissions of *Unified Tenant Configuration Management*, snapshot `SC300 Day 4 baseline`, monitor `SC300 Entra baseline` | Tenant Configuration Management | 4.6 | – |
| `C:\Toolbox`, scheduled task `Entra app credential report`, `Application.Read.All` on Employee Sync | Scripts and unattended run | 4.7 | – |
| `Partner – <neighbour>` | Connected organization | 4.4 | – |
| `Partner collaboration` / `Partner project` / `SC300-Partner-Project` | Catalog, access package, security group | 4.4 | 4.5, 4.8 |

## Order dependencies

- Lab 2.3 and 2.4 need the passkey of Bianca Pisani from Lab 2.1.
- **Before the Microsoft terms of use lab (Day 4):** remove the protected actions from Lab 2.3. Creating a terms of use page counts as a Conditional Access change and fails otherwise.
- Keep the baseline from Lab 2.5 in **report-only**. Switched on, `CA205` blocks every unmanaged lab VM and `CA004` blocks the device code flow of Lab 3.4.
- If `LAB202` is on, device code flow for Alex Wilber needs the exception group (Lab 3.4) – or, just in time, the PIM-managed group (Lab 4.1, last note).

## Error codes you will meet

| Code | Meaning | Typical cause in these labs |
|---|---|---|
| `AADSTS50011` | Redirect URI mismatch | Port, trailing slash or `http`/`https` differs from the app registration (Lab 3.2) |
| `AADSTS53003` | Blocked by Conditional Access | `LAB202` blocks device code flow (Lab 2.2) |
| `AADSTS530036` | Refresh token invalid due to authentication flow checks | Protocol tracking after a device code session (Lab 2.2) |
| `AADSTS65001` | No consent | Admin-only scope requested by a user (Lab 3.4) or consent not granted |
| `AADSTS700016` | Application not found in directory | Wrong client ID, or the app is in another tenant |
| `AADSTS7000218` | Request body must contain `client_assertion` or `client_secret` | **Allow public client flows** not set to Yes (Lab 3.4) |
| `AADSTS7000215` | Invalid client secret | The Secret **ID** was used instead of the **Value** (Lab 3.5) |
| `AADSTS9002326` | Cross-origin token redemption only for SPA | Redirect URI registered under **Web** instead of **Single-page application** (Lab 3.2) |
| `AADSTS500011` | Resource principal not found | Wrong application ID URI – often the client ID of the client app instead of the API |
| `invalid_scope` | The scope is not valid for this flow | Client credentials with a single permission instead of `<resource>/.default` (Lab 3.5) |
| `AADSTS700213` | No matching federated identity record for the subject | Workload identity federation: subject differs – branch, environment, or upper/lower case |
| Token without `roles` | – | Admin consent for the application permission is missing; Entra still issues the token, the API rejects the call (Lab 3.5) |
| HTTP 403 `Authorization_RequestDenied` | Insufficient privileges | Delegated call for an attribute the user may not change (Lab 3.1) |
| HTTP 204 | No content | **Success** of a `PATCH` – the body is empty on purpose |

## Cleanup after the course

1. Turn off or delete `LAB201`–`LAB206` and delete the user Risk Tester.
1. Custom security attributes (Lab 4.3): remove the values, deactivate the attributes, remove your three Attribute roles.
1. Entitlement management (Lab 4.4): remove the assignments, delete the access package, the catalog and the connected organization.
1. Remove the baseline from Lab 2.5 with the cleanup commands at the end of that lab.
1. **Enterprise apps → Application policies** – turn **Block password addition** off or remove `Employee Sync` from it.
1. Remove the Graph application permission `User.ReadWrite.All` from `Employee Sync` (**Enterprise apps → Employee Sync → Permissions → Revoke**) and delete the certificate from `Cert:\CurrentUser\My`.
1. Remove protected actions, PIM settings changes and the eligible assignments.
1. Delete the app registrations from the table above – their service principals go with them.
1. Delete the custom role `App Credential Manager`, the groups and `AU-Sales`.
1. Turn the admin consent workflow from Lab 3.7 off if you do not keep it, and revoke the `Mail.Read` admin consent for Graph Explorer (**Enterprise apps → Graph Explorer → Permissions**).
