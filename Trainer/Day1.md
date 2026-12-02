---
title: 'Trainer – Day 1'
---

# Day 1 – Identities and external users

[← Trainer playbook](Playbook.html) · [Day 2 →](Day2.html)

**Flow:** objects and roles → administrative units → licensing → B2B → identity providers → hybrid (demo).

## Demos

### Demo 1 – Object IDs everywhere

1. Open one user in the admin center.
2. In Graph Explorer run `GET /users/{upn}`.
3. Point out `id`, `userPrincipalName`, `onPremisesSyncEnabled`.

**Message:** every identity is an object with an ID. This sets up Day 3 – the same object model applies to service principals.

### Demo 2 – Restricted management AU

1. Create a restricted management administrative unit with a single user.
2. Show that the Global Administrator can no longer edit that user.

**Message:** good discussion starter about who protects the executives.

### Demo 3 – Entra Connect / Cloud Sync

1. Show the sync status in **Entra ID → Entra Connect**.
2. Explain cloud sync vs. connect sync and source of authority.

Do not run Microsoft lab 07 in class.

## Discussion

What does a guest object look like after redemption? (`userType`, `externalUserState`, `creationType`, identities collection.)

## Known issues

- `roleAssignments?$filter=directoryScopeId ne '/'` fails with `Request_UnsupportedQuery` – Graph supports only `eq` on that property. The labs filter on `principalId` instead.
- Invitation emails come from `invites@<tenant>.onmicrosoft.com` since December 2025 (before: `invites@microsoft.com`). The onmicrosoft.com domain has no sender reputation; many recipients filter or reject it. Lab 1.2 avoids the mail entirely. For customers: set a verified custom domain as default (Exchange Online license needed) or send the redeem URL from your own system.
- Google federation: OAuth consent screen on *Testing* blocks every Google account that is not a listed test user – the error is on Google's side, not in Entra.
- The redeem URL exists only in the response to `POST /invitations`. Re-inviting the same address returns the same object ID and a fresh URL.

[← Trainer playbook](Playbook.html) · [Day 2 →](Day2.html)
