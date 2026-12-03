---
title: 'Lab 4.1 – Just-in-time admin access with PIM for Groups'
lab:
    title: 'Lab 4.1 – Just-in-time admin access with PIM for Groups'
    module: 'Day 4 – Governance and monitoring'
---

# Lab 4.1 – Just-in-time admin access with PIM for Groups

**Estimated time:** 40 minutes

> **Draft:** This lab is new and has not been run in this environment yet. If a step behaves differently, tell the trainer.

**Goal:** Alex Wilber gets *User Administrator* only by activating his membership in a group – with a justification, your approval and an end time – and loses it again automatically.

**Why:** Microsoft lab 26 makes a user eligible for a role directly. In larger tenants the role goes to a **group**, and PIM manages the **membership**: one place for the request, the approval and the review, no matter whether the group carries an Entra role, an Azure role or access to an app. You also see the difference between the two layers: the group holds the role permanently, the person holds the group only just in time.

Needs no earlier lab. Run Microsoft lab 26 first if you have not used PIM before.

```text
Alex Wilber ──eligible──▶ SC300-UserAdmins-JIT ──active, permanent──▶ User Administrator
            (PIM for Groups:                     (role assigned to the group)
             justification, approval, 1 hour)
```

### Part A – The group that carries the role

1. **Entra ID → Groups → New group**:

   | Setting | Value |
   |---|---|
   | Group type | Security |
   | Group name | `SC300-UserAdmins-JIT` |
   | Microsoft Entra roles can be assigned to the group | **Yes** |
   | Members | none |

   **Yes** is only possible when the group is created. A role-assignable group is protected: only Privileged Role Administrators and Global Administrators can change its members – otherwise any Groups Administrator could make themselves User Administrator.

2. **Roles & admins → User Administrator → + Add assignments** – select the group `SC300-UserAdmins-JIT`, assignment type **Active**, **permanently assigned**. The group holds the role all the time; it is harmless as long as it has no members.

3. Before the activation, test the starting point: in an **InPrivate window**, sign in as Alex Wilber at `https://entra.microsoft.com` → **Users → Diego Siciliani → Properties → Edit**. Alex Wilber cannot change the job title – same as the 403 in Lab 3.1.

### Part B – Membership just in time

Do this part as admin in your normal browser window.

4. **ID Governance → Privileged Identity Management → Groups** – select `SC300-UserAdmins-JIT` in the list → **Settings → Member → Edit**:

   | Setting | Value |
   |---|---|
   | Activation maximum duration (hours) | **1** |
   | On activation, require | **None** |
   | Require justification on activation | **Yes** |
   | Require approval to activate | **Yes** – approver: your admin account |

   **Update.** In production choose **Azure MFA** for *On activation, require* – or, better, an authentication context with a phishing-resistant strength (Lab 2.3).

5. **Assignments → + Add assignments** – role **Member**, select Alex Wilber, assignment type **Eligible**, end date after the course.

### Part C – Request, approve, use

6. As Alex Wilber (**InPrivate window**): Entra admin center → **ID Governance → Privileged Identity Management → My roles → Groups** → `SC300-UserAdmins-JIT` → **Activate** → justification `Reset job titles for reorg` → **Activate**. The request is **Pending approval**.

7. As admin: **Privileged Identity Management → Approve requests → Groups** – open the request, read the justification, **Approve** with a comment.

8. As Alex Wilber: **My roles → Groups → Active assignments** shows the membership with its end time. Reload the browser page (**F5**).

9. Repeat the test from Part A: **Diego Siciliani → Properties → Edit** → change the job title → **Save**. It works now.

10. As admin: **Groups → SC300-UserAdmins-JIT → Members** – Alex Wilber is a member. **Users → Alex Wilber → Assigned roles** – *User Administrator*, through the group.

### Part D – The evidence

11. As admin: **Privileged Identity Management → Groups → SC300-UserAdmins-JIT → My audit** – request, approval with your comment, activation, and later the automatic end.

12. The same in Graph Explorer, method **GET** – needs `PrivilegedAssignmentSchedule.Read.AzureADGroup` (**Modify permissions → Consent**). The group's object ID is on **Groups → SC300-UserAdmins-JIT → Overview**:

    ```text
    https://graph.microsoft.com/v1.0/identityGovernance/privilegedAccess/group/assignmentScheduleRequests?$filter=groupId eq '{object ID of the group}'&$select=createdDateTime,principalId,action,status,justification
    ```

    `action` **selfActivate** is Alex Wilber's request with his justification, `status` **Provisioned** means approved and active. Your eligible assignment from Part B is not here – PIM keeps eligibility in a separate list. To see it, replace `assignmentScheduleRequests` with `eligibilityScheduleRequests` in the URL (Graph Explorer then needs `PrivilegedEligibilitySchedule.ReadWrite.AzureADGroup` – the Read permission is not enough for this list): one entry with `action` **adminAssign**.

### Checkpoint

- [ ] Before the activation Alex Wilber could not change a job title; after it, he could
- [ ] The activation needed a justification and your approval
- [ ] Alex Wilber is a member of `SC300-UserAdmins-JIT` only while the activation runs, and holds *User Administrator* through it
- [ ] Audit and Graph show request, approval and justification

**Note:** After one hour the membership – and with it the role – ends without anyone doing anything. Sessions that already have a token keep it until it expires; for an emergency revoke, end the activation in PIM **and** select **Revoke sessions** on the user.

**PIM for roles or PIM for Groups?** Eligible directly on the role (Microsoft lab 26) is fine for a few admins. A group scales: one approval flow for many people, the same group can also carry Azure roles (Microsoft lab 11) and app access, and an access review on the group covers everything it grants. The price is the extra layer – an admin who reads only **Assigned roles** must look at the group to understand where the role comes from.

**The same pattern for exceptions:** If you did Lab 2.2, manage `SC300-DeviceCode-Exception` the same way – select it under **Privileged Identity Management → Groups**, Member settings, Alex Wilber **Eligible**. The exception group is then empty by default and filled for one hour, with a justification, when someone really needs device code flow.
