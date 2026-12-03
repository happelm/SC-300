---
title: 'Lab 4.8 – Investigate the whole course in the logs'
lab:
    title: 'Lab 4.8 – Investigate the whole course in the logs'
    module: 'Day 4 – Governance and monitoring'
---

# Lab 4.8 – Investigate the whole course in the logs

**Estimated time:** 35 minutes

> **Draft:** This lab is new and has not been run in this environment yet. If a step behaves differently, tell the trainer.

**Goal:** Answer seven questions about the four course days from the logs – first in the admin center, then with one Graph call each.

**Why:** Every lab of this course left traces: blocked sign-ins, device codes, consents, a daemon with two kinds of credentials, just-in-time admins, partner guests. Reading them back is the skill you need on the first day of a real incident: who did what, which policy decided, which app got which permission. The admin center answers one question at a time; Graph answers it in a form you can save, filter and turn into a report. Risk detections and risky users are covered in Lab 4.2 and not repeated here.

Use your admin account. For each question, enter the URL in Graph Explorer first, then open the tab **Modify permissions** – it lists the permissions for exactly that URL – and select **Consent** for the one in the table. You consent once per permission:

| Permission | Questions |
|---|---|
| `AuditLog.Read.All` | 1, 2, 3, 5 |
| `Application.Read.All` | 4 |
| `RoleManagement.Read.Directory` | 6 – already consented in Lab 1.1 |
| `PrivilegedAssignmentSchedule.ReadWrite.AzureADGroup` | 6 – already consented in Lab 4.1 |
| `EntitlementManagement.Read.All` | 7 – already consented in Lab 4.4 |

A query without the matching permission fails with **403 Forbidden**. Replace `{start}` with the first course day, for example `2026-11-30`. Sign-in logs reach back 30 days.

### The questions

1. **Which Conditional Access policies blocked a sign-in this week?** (`LAB201` without passkey, `LAB202` device code, `LAB205` from Tor …)
   Admin center: **Sign-in logs** → filter **Status: Failure** → tab **Conditional Access** of each entry.
   Graph, method **GET**:

   ```text
   https://graph.microsoft.com/v1.0/auditLogs/signIns?$filter=conditionalAccessStatus eq 'failure' and createdDateTime ge {start}T00:00:00Z&$select=createdDateTime,userPrincipalName,appDisplayName,ipAddress,appliedConditionalAccessPolicies&$top=50
   ```

   In the result, look for `appliedConditionalAccessPolicies` entries with `result` **failure** – that is the policy that decided.

2. **Who used device code flow?** (Labs 2.2 and 3.4)
   Admin center: **Sign-in logs → Add filters → Authentication protocol → Device code**.

   ```text
   https://graph.microsoft.com/beta/auditLogs/signIns?$filter=authenticationProtocol eq 'deviceCode'&$select=createdDateTime,userPrincipalName,appDisplayName,status
   ```

3. **Which apps received consent, and from whom?** (Labs 3.2, 3.4, 3.5, 3.7)
   Admin center: **Audit logs → Activity: Consent to application**.

   ```text
   https://graph.microsoft.com/v1.0/auditLogs/directoryAudits?$filter=activityDisplayName eq 'Consent to application' and activityDateTime ge {start}T00:00:00Z&$select=activityDateTime,initiatedBy,targetResources,result
   ```

   `initiatedBy` is the user who clicked; in `targetResources`, `modifiedProperties` shows whether it was an admin consent (`ConsentContext.IsAdminConsent` **True**) and which scopes. Find the `Mail.Read` approval for Graph Explorer from Lab 3.7.

4. **Which application permissions does `Employee Sync` hold right now?** (Lab 3.5 – this is the current state, not a log)

   ```text
   https://graph.microsoft.com/v1.0/servicePrincipals?$filter=displayName eq 'Employee Sync'&$select=id,appId,displayName
   ```

   Then, with the `id` from that result:

   ```text
   https://graph.microsoft.com/v1.0/servicePrincipals/{id}/appRoleAssignments?$select=resourceDisplayName,appRoleId,createdDateTime
   ```

   Two entries: `Employee API` and `Microsoft Graph`. The result shows only the GUID of each role – compare `appRoleId` with the app role in the manifest of `Employee API` (Lab 3.3).

5. **When did `Employee Sync` sign in, and with which credential?** (Lab 3.5 – secret, then certificate)
   Admin center: **Sign-in logs → Service principal sign-ins**.

   ```text
   https://graph.microsoft.com/beta/auditLogs/signIns?$filter=signInEventTypes/any(t: t eq 'servicePrincipal') and createdDateTime ge {start}T00:00:00Z&$select=createdDateTime,appDisplayName,ipAddress,clientCredentialType,status&$top=50
   ```

   Without the `signInEventTypes` filter Graph returns only interactive user sign-ins. `clientCredentialType` shows **clientSecret** for the first runs and **certificate** or **clientAssertion** after Part D of Lab 3.5 – exactly what you would check before you delete an old secret.

6. **Who got admin rights just in time, and why?**
   Admin center: **Privileged Identity Management → Microsoft Entra roles → Resource audit**, and **Groups → SC300-UserAdmins-JIT → Audit**.
   Role activations (Microsoft lab 26):

   ```text
   https://graph.microsoft.com/v1.0/roleManagement/directory/roleAssignmentScheduleRequests?$filter=action eq 'selfActivate'&$select=createdDateTime,principalId,roleDefinitionId,justification,status
   ```

   Group activations (Lab 4.1) – object ID of `SC300-UserAdmins-JIT` from **Groups**:

   ```text
   https://graph.microsoft.com/v1.0/identityGovernance/privilegedAccess/group/assignmentScheduleRequests?$filter=groupId eq '{object ID of the group}'&$select=createdDateTime,principalId,action,status,justification
   ```

7. **Which partner users got access through an access package, and is it still active?** (Lab 4.4)
   Admin center: **Entitlement management → Access packages → Partner project → Assignments** (select **Status: All**).

   ```text
   https://graph.microsoft.com/v1.0/identityGovernance/entitlementManagement/assignments?$expand=target,accessPackage($select=displayName)&$select=state,status,schedule
   ```

   `target` names the guest (display name and email), `state` shows **delivered** or – after you removed it – **expired**.

### Checkpoint

- [ ] You found at least one sign-in blocked by a policy you created this week, and named the policy
- [ ] You found the device code sign-ins from Lab 2.2 or 3.4
- [ ] You can name the actor of the `Mail.Read` admin consent from Lab 3.7
- [ ] You saw `Employee Sync` sign in with both a secret and a certificate
- [ ] You found the justification of a PIM activation – for a role or for the group
- [ ] You found the partner's access package assignment from Lab 4.4

**Note:** Sign-in logs are kept for 30 days with P1/P2, audit logs as well. For longer retention and for queries that join sign-ins and audit events, send the logs to a Log Analytics workspace (**Diagnostic settings**) – Microsoft lab 27 shows the KQL side. Custom security attribute changes from Lab 4.3 are in a separate audit log on purpose; reading them needs the Attribute Log Reader role.

**Why some queries use beta:** `authenticationProtocol`, `signInEventTypes` and `clientCredentialType` are only filterable or available on the beta sign-in endpoint. Use beta for investigation, v1.0 for anything you automate.
