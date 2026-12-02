---
title: 'Lab 1.1 – Scope an admin role with an administrative unit'
lab:
    title: 'Lab 1.1 – Scope an admin role with an administrative unit'
    module: 'Day 1 – Identities and external users'
---

# Lab 1.1 – Scope an admin role with an administrative unit

**Estimated time:** 25 minutes

> **Draft:** This lab is new and has not been run in this environment yet. If a step behaves differently, tell the trainer.

**Goal:** Bianca Pisani can reset passwords for the users of one administrative unit – and only for them.

**Why:** The Microsoft lab 01 assigns roles tenant-wide. In real organizations the helpdesk of a site or a subsidiary must not touch the CEO's account. Administrative units (AUs) are the Entra answer: the same built-in role, but limited to a set of objects. The difference only shows when you test both sides – what works and what does not.

1. **Entra ID → Roles & admins → Admin units → + Add**:

   | Setting | Value |
   |---|---|
   | Name | `AU-Sales` |
   | Restricted management administrative unit | **No** |

   Skip the role assignment page for now and create the AU.

2. Open `AU-Sales` → **Users → + Add member** – add **Diego Siciliani** and **Pradeep Gupta**. Do **not** add Alex Wilber.

   In production the members usually come from a dynamic rule, for example `user.department -eq "Sales"` (**Membership type: Dynamic User** when you create the AU). Static members keep the lab independent of the department values in your tenant.

3. In `AU-Sales` → **Roles and administrators** → **Helpdesk Administrator** → **+ Add assignments** – select Bianca Pisani → **Next**. On the **Setting** page set:

   | Setting | Value |
   |---|---|
   | Assignment type | **Active** |
   | Permanently assigned | **Yes** (or an end date after the course) |
   | Justification | `Lab 1.1` |

   The lab tenant has Entra ID P2, so the assignment runs through Privileged Identity Management and the default is **Eligible**. An eligible role does nothing until Bianca activates it – step 5 would fail and step 7 would return no result. PIM and eligible assignments are the topic of Lab 4.1 on day 4.

4. Check the scope from the user side: **Entra ID → Users →** Bianca Pisani **→ Assigned roles**. The assignment shows the scope `AU-Sales`, not `Directory`.

5. In an **InPrivate window**, sign in as Bianca Pisani at `https://entra.microsoft.com`. Open **Diego Siciliani** and select **Reset password**.

6. Still as Bianca Pisani, open Alex Wilber and try **Reset password**.

7. Back as admin, open Graph Explorer (`https://aka.ms/ge`) and sign in with your admin account. Graph Explorer has no permission to read role assignments yet. Enter the URL first, then open the tab **Modify permissions** – it lists the permissions for exactly that URL – and select **Consent** next to `RoleManagement.Read.Directory`. Without it the query fails with **403 Forbidden**. If the tab says *Permissions for the query are missing on this tab*, select **Open the permissions panel** and search for the permission there.

   Method **GET** – list the role assignments of Bianca Pisani (object ID from **Users →** Bianca Pisani **→ Overview**):

   ```text
   https://graph.microsoft.com/v1.0/roleManagement/directory/roleAssignments?$filter=principalId eq '{object ID of Bianca Pisani}'&$expand=roleDefinition($select=displayName)&$select=directoryScopeId
   ```

   `directoryScopeId` is `/administrativeUnits/{id}` for a scoped assignment and `/` for a tenant-wide one. Filtering on `directoryScopeId ne '/'` would be shorter, but Graph rejects `ne` and `startswith` on this property.

   `roleAssignments` lists **active** assignments only. An eligible assignment appears under `roleManagement/directory/roleEligibilitySchedules` instead – one more reason for **Active** in step 3.

### Checkpoint

- [ ] Bianca Pisani holds **Helpdesk Administrator** as an **active** assignment scoped to `AU-Sales`
- [ ] Bianca Pisani can reset the password of Diego Siciliani (member of `AU-Sales`)
- [ ] Bianca Pisani cannot reset the password of Alex Wilber (the button is missing or the action fails)
- [ ] Graph shows the assignment with `directoryScopeId` `/administrativeUnits/...`

**Note:** A Helpdesk Administrator can only reset passwords of users who hold no admin role (or only a limited set of roles). If step 5 fails, check that Diego Siciliani holds no role assignment from an earlier lab.

**Why "Restricted management" stays off here:** A restricted management AU also locks out tenant-wide admins – even a Global Administrator cannot change its members unless they hold a role scoped to that AU. Use it for objects that must not be touched by the general IT staff, such as executive accounts. Try it afterwards with a second AU if time permits, and see what the admin loses.
