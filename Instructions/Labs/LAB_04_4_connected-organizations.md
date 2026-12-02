---
title: 'Lab 4.4 – Partner access with connected organizations'
lab:
    title: 'Lab 4.4 – Partner access with connected organizations'
    module: 'Day 4 – Governance and monitoring'
---

# Lab 4.4 – Partner access with connected organizations

**Estimated time:** 40 minutes

> **Draft:** This lab is new and has not been run in this environment yet. If a step behaves differently, tell the trainer.

**Goal:** Users from your neighbour's tenant request access to a project group in **your** tenant themselves. You approve, Entra invites them as guests and adds them to the group – and removes them again when the access ends.

**Why:** Lab 1.2 invites guests one by one. That does not scale to a partner company with fifty people who come and go. A **connected organization** describes the partner once – its Entra tenant or its mail domain. An **access package** for that organization lets its users ask for exactly what they need, with approval and an end date. Nobody in your IT creates guest accounts by hand, and nobody forgets to remove them. Microsoft lab 22 creates a catalog but no access package and no external policy; lab 24 sets the external user lifecycle without anyone to apply it to.

**Work in pairs.** You and your neighbour each play both roles: provider in your own tenant, requester for the other tenant. Note your neighbour's tenant domain (`…onmicrosoft.com`, **Entra ID → Overview**). If the number of participants is odd, the trainer is your partner.

```text
Your tenant                                           Neighbour's tenant
Connected organization "Partner"  ◀── trusts ───────  users of that tenant
Access package  ──▶  request  ◀────────────────────── Alex Wilber (neighbour's)
approve  ──▶  guest invited, added to SC300-Partner-Project
```

### Part A – Describe the partner

1. **ID Governance → Entitlement management → Connected organizations → + Add connected organization**:

   | Tab | Value |
   |---|---|
   | Basics | Name `Partner – <neighbour's name>`, description `SC-300 lab partner` |
   | Directory + domain | **Add directory + domain** → enter the neighbour's full domain `….onmicrosoft.com` → **Add** → **Select**. Authentication type: **Microsoft Entra ID** |
   | Sponsors | Internal sponsor: your admin account |

   **Create.** The state is **Configured** – an organization you set up yourself. A connected organization that Entra creates automatically when an unknown user's request is approved starts as **Proposed**.

2. **Entra ID → External Identities → Cross-tenant access settings → Default settings** – inbound **B2B collaboration** must allow users and groups (the default). A connected organization does not override these settings – both must allow the partner.

### Part B – Something to request

3. **Groups → New group** – security group `SC300-Partner-Project`, no members.

4. **Entitlement management → Catalogs → + New catalog**: name `Partner collaboration`, **Enabled for external users: Yes** → **Create**. Open it → **Resources → + Add resources → Groups and Teams** → `SC300-Partner-Project` → **Add**.

   A catalog not enabled for external users – like the one from Microsoft lab 22 – cannot offer any access package to them.

5. **Access packages → + New access package**:

   | Tab | Value |
   |---|---|
   | Basics | Name `Partner project`, catalog `Partner collaboration` |
   | Resource roles | `SC300-Partner-Project` → role **Member** |
   | Requests | **For users not in your directory** → **Specific connected organizations** → `Partner – <neighbour's name>`. Require approval **Yes**, first approver **Specific approvers** → your admin account (the other choice for partners is **Sponsors** of the connected organization), require requestor justification **Yes**. Enable new requests **Yes** |
   | Requestor information | optional – one question *Which project role?* |
   | Lifecycle | Expire access packages **Number of days: 7**. Require access reviews: No |

   **Create.** Open the access package → **Overview** → copy the **My Access portal link** and send it to your neighbour (Teams chat, or read it out).

### Part C – Request as the partner

6. Open your **neighbour's** link in an **InPrivate window** and sign in with **Alex Wilber of your own tenant**. Entra recognizes the tenant as a connected organization of your neighbour and shows the access package.

   Accept the consent page – it lets your neighbour's tenant read your basic profile for the guest account.

7. **Request** → justification `Lab 4.4 – partner project` → answer the question → **Submit**. The status is **Pending approval**.

### Part D – Approve in your tenant

8. As your admin account: `https://myaccess.microsoft.com` → **Approvals** → the request of your neighbour's Alex Wilber → read the justification → **Approve** with a reason.

9. **Access package → Assignments** – status **Delivering**, then **Delivered**. **Users** – a new guest from the neighbour's tenant, **Invitation state: Accepted**, **Creation type: Invitation**. **Groups → SC300-Partner-Project → Members** – the guest is a member.

10. The partner side: your neighbour's Alex Wilber – that is you in the InPrivate window – refreshes **My Access → Access packages → Active**. The package is listed with its end date.

### Part E – What happens at the end

11. **Entitlement management → Settings → Manage the lifecycle of external users**:

    | Setting | Value |
    |---|---|
    | Block external user from signing in to this directory | **Yes** |
    | Remove external user | **Yes** |
    | Number of days before removing external user from this directory | **30** |

    **Save.** This applies when a guest who came in **through an access package** loses their last assignment.

12. **Access package → Assignments** → select the guest → **Remove access**. A few minutes later: the guest is no longer in the group, **Users → the guest → Account enabled: No**, and the account is scheduled for deletion.

13. Graph Explorer, method **GET** – needs `EntitlementManagement.Read.All`:

    ```text
    https://graph.microsoft.com/v1.0/identityGovernance/entitlementManagement/connectedOrganizations?$select=displayName,state,identitySources
    ```

    `state` is **configured** for yours; `identitySources` holds the partner's tenant ID and domain.

### Checkpoint

- [ ] Your neighbour's user could see and request the access package – nobody from another tenant could
- [ ] After your approval a guest account appeared and was added to `SC300-Partner-Project` without any manual step
- [ ] Removing the assignment blocked the guest and scheduled the account for deletion

**Note:** The policy targets **Specific connected organizations**. The alternative **All users (All connected organizations + any new external users)** lets anyone request – approval is then the only gate, and each approved unknown domain becomes a *Proposed* connected organization. Review those regularly.

**Why the external user lifecycle matters:** Guests invited by hand (Lab 1.2) stay forever unless someone reviews them. Guests that come in through an access package carry an end date with them, and the lifecycle setting closes the account behind them. That is the governed path for partners – the exam calls it *Manage the lifecycle of external users*.
