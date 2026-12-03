---
title: 'Lab 4.3 – Custom security attributes'
lab:
    title: 'Lab 4.3 – Custom security attributes'
    module: 'Day 4 – Governance and monitoring'
---

# Lab 4.3 – Custom security attributes

**Estimated time:** 35 minutes

**Goal:** You define attributes that even a Global Administrator cannot see by default, assign them to users and to an app, find users by attribute in Graph, and let a Conditional Access policy target apps by attribute instead of by name.

**Why:** Directory attributes such as `department` or `jobTitle` can be read by every user in the tenant and changed by many admins. Custom security attributes are the opposite: only holders of four dedicated roles can define, assign or read them – **not even the Global Administrator** by default. That makes them the place for sensitive business data (clearance, cost center for billing, project codes) and for tags that drive security decisions. No Microsoft lab covers them.

Needs no earlier lab. Free with every Entra ID tenant.

### Part A – Locked out as Global Administrator

1. **Entra ID → Custom security attributes**. **+ Add attribute set** is greyed out – your Global Administrator role does not include it.

2. **Users → MOD Administrator → Assigned roles → + Add assignments** – select these three roles at once, assignment type **Active**, permanently assigned (PIM defaults to **Eligible** – see Lab 1.1, step 3):

   | Role | Allows |
   |---|---|
   | Attribute Definition Administrator | Create attribute sets and attributes |
   | Attribute Assignment Administrator | Assign and read values on users and apps |
   | Attribute Log Reader | Read the separate audit log for attribute changes |

   Reload the page (**F5**). The roles are separate on purpose: whoever defines the attributes does not automatically see the values, and whoever reads the logs cannot change anything.

### Part B – Define

3. **Custom security attributes → + Add attribute set**: name `HR`, description `Sensitive personnel data`, maximum number of attributes `10` → **Add**.

4. Open `HR` → **+ Add attribute**:

   | Attribute | Data type | Multiple values | Predefined values only | Values |
   |---|---|---|---|---|
   | `CostCenter` | String | No | No | – |
   | `Clearance` | String | No | **Yes** | `Public`, `Internal`, `Confidential` |

5. **+ Add attribute set** `AppSecurity`, then attribute `Sensitivity` – String, single value, predefined values `Standard`, `High`.

   Attribute sets are the unit of delegation: you can assign the Attribute roles **per set**, so the HR team manages `HR` and nobody else even sees it.

### Part C – Assign and find

6. **Users → Alex Wilber → Custom security attributes → + Add assignment** – `HR` / `CostCenter` = `4711`, `HR` / `Clearance` = `Confidential` → **Save**. Do the same for **Diego Siciliani** (`4711`, `Internal`) and **Pradeep Gupta** (`4712`, `Public`).

7. Open **Users → Alex Wilber → Properties**. The custom security attributes are not listed there – they live in their own blade, and the normal user list and profile card do not show them.

8. Graph Explorer, method **GET**. Two extras this time:
   - Permission `CustomSecAttributeAssignment.Read.All`. **Modify permissions** lists only the permissions Graph Explorer associates with the URL, and this one is not among them: select your profile picture (top right) → **Consent to permissions**, search for `CustomSecAttribute` → **Consent** next to `CustomSecAttributeAssignment.Read.All`.
   - Tab **Request headers**: key `ConsistencyLevel`, value `eventual` – filtering on custom security attributes is an *advanced query*.

   ```text
   https://graph.microsoft.com/v1.0/users?$count=true&$select=displayName,customSecurityAttributes&$filter=customSecurityAttributes/HR/CostCenter eq '4711'
   ```

   Expected: Alex Wilber and Diego Siciliani. Filter values are **case-sensitive**.

   The permission alone is not enough: without one of the Attribute Assignment roles the same query returns `customSecurityAttributes: null` – the role decides, as in every delegated call (scope ∩ user rights).

### Part D – Target apps by attribute

9. **Enterprise apps → Graph Explorer** (set the filter **Application type** to **Microsoft applications**, or search by name – its service principal exists since Lab 3.1) → **Custom security attributes → + Add assignment** – `AppSecurity` / `Sensitivity` = `High` → **Save**.

10. **Conditional Access → Policies → + New policy**:

    | Setting | Value |
    |---|---|
    | Name | `LAB206 – Apps tagged High – require MFA` |
    | Users | Include **Alex Wilber** |
    | Target resources | **Select resources → Select resources based on attributes: None → Edit filter → Configure: Yes** → attribute `Sensitivity`, operator **Equals**, value `High` |
    | Grant | **Require multifactor authentication** |
    | Enable policy | **Report-only** |

    Only attributes of type **String** can be used in this filter. The policy names no app – any app that gets the tag later is covered without touching the policy.

11. In an **InPrivate window**, sign in as Alex Wilber at `https://aka.ms/ge` (Graph Explorer), then at `https://myapplications.microsoft.com`.

12. **Sign-in logs** → the sign-ins of Alex Wilber → tab **Report-only**. `LAB206` applies to Graph Explorer (*Report-only: Failure* or *would require MFA*) and is **not applied** to My Apps. Graph Explorer often appears only under **User sign-ins (non-interactive)**: it is a single-page app that gets its tokens silently with the existing browser session – Conditional Access evaluates those sign-ins too.

### Part E – The separate audit log

13. **Monitoring & health → Audit logs → Custom Security** – every definition and every value assignment from this lab, with actor and old/new value. The normal **Directory** tab does not show them.

14. The same in Graph – needs `CustomSecAttributeAuditLogs.Read.All`, again through **Consent to permissions** (profile picture, top right):

    ```text
    https://graph.microsoft.com/beta/auditLogs/customSecurityAttributeAudits?$top=20
    ```

### Checkpoint

- [ ] As Global Administrator alone you could not add an attribute set
- [ ] The Graph filter on `HR/CostCenter` returned exactly two users
- [ ] `LAB206` was evaluated for Graph Explorer and not for My Apps – based on the tag, not on a list of apps
- [ ] The attribute changes appear under **Audit logs → Custom Security**, not under **Directory**

**Note:** Attribute sets and attributes **cannot be deleted** – only attributes can be deactivated (**Edit → Is active: No**). Plan names before production. Clean up the lab: remove the values, deactivate the attributes, set `LAB206` to **Off**, and remove your three Attribute roles.

**Where else they are used:** Azure attribute-based access control on storage (a user's `Project` must match the blob's tag) and user provisioning to apps. Dynamic membership rules for groups do not support them.
