---
title: 'Lab 4.4 – Roll back with Entra Backup and Recovery'
lab:
    title: 'Lab 4.4 – Roll back with Entra Backup and Recovery'
    module: 'Day 4 – Governance and monitoring'
---

# Lab 4.4 – Roll back with Entra Backup and Recovery

**Estimated time:** 30 minutes

> **Draft:** This lab is new and has not been run in this environment yet. If a step behaves differently, tell the trainer.

**Goal:** You see everything this course changed in your tenant since Monday, break a Conditional Access policy and delete a group on purpose, and put both back with one recovery job – object IDs, memberships and settings included.

**Why:** A wrong click in a Conditional Access policy, a script that deleted the wrong groups, an attacker who changed the authentication methods policy: until recently the answer was "do you have an export?". Microsoft Entra Backup and Recovery takes a backup of the critical directory objects **every day, automatically** – users, groups, apps, service principals, Conditional Access policies, named locations, the authentication methods policy, authentication strengths, the authorization policy. With Entra ID P1 or P2 (Standard plan) the last **seven days** are kept; nobody can switch it off, change or delete a backup, not even a Global Administrator. Your lab tenant has P2 and has existed since the first course day – so there are backups of the whole week.

### Part A – What is there

1. **Entra ID → Backup and recovery → Overview**. Read the plan (**Standard**) and the number of backups.

2. **Backups** – one backup per day. Note the dates: the oldest one is from the beginning of the course week, the newest one from last night or today.

   Your Global Administrator role includes **Microsoft Entra Backup Administrator**. In production give the operators **Microsoft Entra Backup Reader** (look, compare) or **Backup Administrator** (compare and recover) instead.

3. **Hard deletion protection (preview)** – **look only, don't turn it on.** Read what it does: for the first **seven days** after a soft delete, nobody can permanently delete a protected object – not even a Global Administrator, not even an attacker with that role. The page warns: *Protection is permanent – once enabled, hard deletion protection cannot be removed or undone for protected objects.* That is the point: a protection an attacker could switch off first would be worth nothing. In a lab tenant you don't want a setting you can never undo.

   Hard deletion is the one gap of Backup and Recovery: it restores soft-deleted and changed objects, never hard-deleted ones.

### Part B – The course week as a difference report

4. Select the **oldest** backup → **Create difference report**. Choose **Include only certain types of objects** → **Conditional Access policies**, **Groups**, **Applications** → **Create difference report**.

5. **Difference reports** – the status goes from **Loading data** (the first report against a backup loads it, which can take several minutes) to **In progress** to **Completed**. Continue with Part C meanwhile and come back.

6. Open the completed report. Every policy, group and app you created this week is there with the recovery action **Soft delete**; policies you changed show **Update** with the number of **Changed attributes**. Open the changed attributes of one policy: **Backup value** against **Report value**.

   This is the reason you never recover "everything" to an old backup: a recovery to Monday would soft-delete the work of the whole week. You recover **only the objects that went wrong**.

### Part C – Break something

7. **Conditional Access → Policies →** `LAB202 – Block device code flow` (Lab 2.2; if you don't have it, take any `LAB` policy). Rename it to `LAB202 – BROKEN`, set **Enable policy** to **Off** → **Save**. Copy its **Policy ID** from the URL or the policy overview.

8. **Groups →** `SC300-Passwordless` (Lab 2.1 – Bianca Pisani is its member, and `LAB201` targets it; if you don't have it, take `SC300-DeviceCode-Exception` from Lab 2.2). It must be older than the newest backup – a group created today is not in any backup yet. Note its **Object ID** and the members → **Delete**.

   The group is now **soft-deleted** (**Groups → Deleted groups**). Don't select **Permanently delete** – a hard-deleted object can't be recovered by anything.

### Part D – Recover only what broke

9. **Backups** → select the **newest** backup – check that its time stamp is **before** your changes in Part C → **Create difference report** → **Include only specific objects by their ID**:

   | Object type | Object ID |
   |---|---|
   | Conditional Access policy | ID of `LAB202` |
   | Group | Object ID of the deleted group |

   **Create difference report** and wait for **Completed**.

10. Open the report: the policy shows **Update** with the changed attributes `displayName` and `state`; the group shows **Restore**.

11. **Recover** → confirm. **Recovery History** shows the job until it is **Completed**.

12. Check the result: `LAB202` has its old name and is **On** again. The group is back under **All groups** with the **same Object ID** and its members – a group created again by hand would have a new ID, and every policy or access package that pointed to the old one would be broken. Open `LAB201`: it targets the recovered group again without any change.

13. **Monitoring & health → Audit logs** – filter **Service: Backup and Recovery** (or search the activity for *recovery*): the recovery job and every object it changed.

### Checkpoint

- [ ] The difference report against the oldest backup showed this week's lab objects with **Soft delete**
- [ ] The scoped report showed exactly your two objects with **Update** and **Restore**
- [ ] After the recovery `LAB202` has its name and state back, and the group has its old object ID and members

**Note:** Backup and Recovery covers **selected properties** of the supported objects. It doesn't recover hard-deleted objects, authentication methods of users (passkeys, Authenticator), app secrets, or objects synchronized from on-premises Active Directory (those are recovered in AD). **Hard deletion protection** (preview, step 3) blocks permanent deletion for the first seven days after a soft delete and can't be turned off – plan it for production, together with protected actions (Lab 2.3) on the hard-delete permissions.

**Backup, soft delete and export – which for what:** The recycle bin (**Deleted users**, **Deleted groups**, app registrations) restores a deleted object for 30 days, but not a wrong change. Backup and Recovery restores both, for seven days (30 with the Premium plan). An export of your policies as files (Lab 4.6) keeps any version for as long as you store it – and shows what changed between two of them.
