---
title: 'Lab 4.2 – Sign-in risk from Tor and the Graph investigation'
lab:
    title: 'Lab 4.2 – Sign-in risk from Tor and the Graph investigation'
    module: 'Day 4 – Governance and monitoring'
---

# Lab 4.2 – Sign-in risk from Tor and the Graph investigation

**Estimated time:** 50 minutes

> **Draft:** This lab is new and has not been run in this environment yet. If a step behaves differently, tell the trainer.

**Goal:** A real risk detection – a sign-in through the Tor network – runs into a sign-in risk policy, first in report-only, then enforced. You follow it through the admin center and answer the same questions with Graph, ending with a CSV report from PowerShell.

**Why:** Lab 2.4 sets user risk by hand (*admin confirmed compromised*). Here ID Protection finds the risk itself: Tor exit nodes are known anonymizers, and *Anonymous IP address* is a real-time detection – it is evaluated **during** the sign-in, so a sign-in risk policy can act on it at once. The lab tenant has no Log Analytics workspace, so everything you see comes from the built-in reports and from Graph – the way you work in any tenant before someone builds a SIEM.

```text
Tor sign-in  →  detection: anonymizedIPAddress  →  sign-in risk  →  LAB205 (report-only, then On)
                                                                 →  sign-in log, risk reports, Graph
```

Lab 2.4 (user risk) is a good warm-up but not required.

### Part A – Prepare

1. **Entra ID → Users → + New user → Create new user**: user principal name `risk.tester`, display name `Risk Tester`, note the password. No group, no role, no license needed.

   Microsoft's own guide for this simulation uses a user **without** MFA – so do not register any method for this user.

2. In an **InPrivate window**, sign in once as Risk Tester at `https://myapplications.microsoft.com` and change the password when asked. If Entra asks for more information or offers to register a method, choose **Skip for now** if possible. This normal sign-in from the lab VM is the baseline the Tor sign-in will be compared with.

3. **Conditional Access → Policies → + New policy**:

   | Setting | Value |
   |---|---|
   | Name | `LAB205 – Medium and high sign-in risk – require MFA` |
   | Users | Include **Risk Tester** |
   | Target resources | **All resources** |
   | Conditions → Sign-in risk | **Configure: Yes**, **High** and **Medium** |
   | Grant | **Require multifactor authentication** |
   | Session | **Sign-in frequency → Every time** |
   | Enable policy | **Report-only** |

   Report-only first: the sign-in goes through, and the log records what the policy *would* have done. This is how you roll out a risk policy in production.

4. Install the Tor Browser on the lab VM: download it from `https://www.torproject.org/download/`, install with the defaults, start it and select **Connect**.

### Part B – Sign in through Tor

5. In the Tor Browser, open `https://check.torproject.org` – it confirms that you use Tor.

6. In the same Tor window, open `https://myapps.microsoft.com` and sign in as Risk Tester with the password. You get in – the policy is only in report-only.

   If Microsoft refuses the sign-in or loops on a CAPTCHA, the Tor exit node is blocked: **New Tor circuit for this site** (the menu in the address bar) and try again.

7. Close the Tor Browser. The sign-in record is there within a few minutes; the risk reports can take **10–15 minutes**. Start Lab 4.3 in the meantime, or continue with the sign-in log.

### Part C – Admin center

8. **Monitoring & health → Sign-in logs** → filter **User: Risk Tester**. Compare the Tor sign-in with the baseline from step 2:

   | Field | Where |
   |---|---|
   | IP address and location | **Basic info** and **Location** – the Tor exit node, often in another country |
   | Risk level during sign-in, risk state, risk event types | **Basic info**, scroll down |
   | `LAB205` | **Report-only** tab – result *Report-only: Failure*: the policy would have required MFA, and Risk Tester has none |

9. **ID Protection → Risk detections** – **Anonymous IP address** for Risk Tester, **Detection timing: Real-time**. Then **Risky sign-ins** and **Risky users**: is Risk Tester listed as a risky user, and at which level?

   Sign-in risk belongs to one sign-in; user risk belongs to the account and is aggregated from detections over time. One Tor sign-in may or may not raise the user risk.

### Part D – The same questions in Graph

Graph Explorer, signed in as admin. For each query enter the URL first, then **Modify permissions → Consent** for the permission in the table:

| Permission | Needed for |
|---|---|
| `IdentityRiskEvent.Read.All` | Risk detections |
| `IdentityRiskyUser.ReadWrite.All` | Risky users and dismiss – consented in Lab 2.4 if you did it |
| `AuditLog.Read.All` | Sign-in logs |

10. **Which risk detections exist?** Method **GET**:

    ```text
    https://graph.microsoft.com/v1.0/identityProtection/riskDetections?$select=riskEventType,userPrincipalName,ipAddress,location,riskLevel,riskState,detectionTimingType,activityDateTime
    ```

    Find the entry with `riskEventType` **anonymizedIPAddress** for Risk Tester – `ipAddress` is the Tor exit node.

11. **Which of Risk Tester's sign-ins were risky?**

    ```text
    https://graph.microsoft.com/v1.0/auditLogs/signIns?$filter=startswith(userPrincipalName,'risk.tester')&$select=createdDateTime,ipAddress,riskLevelDuringSignIn,riskState,riskEventTypes_v2&$top=10
    ```

    The baseline sign-in from step 2 has `riskLevelDuringSignIn` **none**, the Tor sign-in a risk level and `riskEventTypes_v2` **anonymizedIPAddress**.

12. **Which users are risky right now?**

    ```text
    https://graph.microsoft.com/v1.0/identityProtection/riskyUsers?$select=id,userPrincipalName,riskLevel,riskState,riskDetail,riskLastUpdatedDateTime
    ```

    If you did Lab 2.4, Bianca Pisani is there too – `riskDetail` **adminConfirmedUserCompromised**, or a remediation value if she completed Lab 2.4, Part D. Two ways into the same list: a detection, and an admin's verdict.

### Part E – Enforce

13. Set `LAB205` to **On**.

14. Repeat the Tor sign-in as Risk Tester (Part B, new Tor Browser session). This time Conditional Access requires MFA – and Risk Tester has no method. Depending on the tenant, Entra blocks the sign-in or asks to register a method first: **do not register**, cancel. Either way the sign-in does not get through.

15. Find the blocked sign-in in the **Sign-in logs** (**Status: Failure**, **Conditional Access** tab: `LAB205` **Failure**), or in Graph – the query from step 11 with `status` and `conditionalAccessStatus`:

    ```text
    https://graph.microsoft.com/v1.0/auditLogs/signIns?$filter=startswith(userPrincipalName,'risk.tester')&$select=createdDateTime,ipAddress,status,riskLevelDuringSignIn,conditionalAccessStatus&$top=10
    ```

16. Close the case: the sign-in was your own test. If Risk Tester is listed under **Risky users**, dismiss the risk in Graph – the same operation as the **Dismiss user risk** button. Method **POST**:

    ```text
    https://graph.microsoft.com/v1.0/identityProtection/riskyUsers/dismiss
    ```

    ```json
    { "userIds": [ "<id of Risk Tester from step 12>" ] }
    ```

    Expected: **204 No Content**. Run step 12 again – `riskState` is **dismissed**.

17. **Who else reacted?** Dismiss changes the risk, not the account. Check **Users → Risk Tester → Account enabled** – in many tenants it is **No** now, although nobody disabled it by hand. Find out who did:

    - **Monitoring & health → Audit logs** – filter **Target: Risk Tester**. Activity *Disable account*, **Initiated by (actor)**: a Microsoft Defender service, not a person.
    - Defender portal `https://security.microsoft.com` → **Incidents & alerts → Incidents** – the incident for Risk Tester carries the tag **Attack disruption**. Open it: the alerts (sign-in from an anonymous IP address), the user, and the action *Disable user*.
    - **Actions & submissions → Action center → History** – the *Disable user* action with its time. Select it → **Undo**. Then **Account enabled** is **Yes** again.

    This is **automatic attack disruption** in Microsoft Defender XDR: Defender correlates the signals of several products and contains an account it considers compromised – without an admin, within minutes. ID Protection and Conditional Access never disable an account; they only decide about a sign-in. If **Account enabled** is still **Yes** in your tenant, Defender did not act – read the incident anyway if there is one.

### Part F – A report without Log Analytics (optional)

18. In PowerShell on the lab VM:

    ```powershell
    Install-Module Microsoft.Graph.Identity.SignIns, Microsoft.Graph.Reports -Scope CurrentUser -Force
    Connect-MgGraph -Scopes "IdentityRiskEvent.Read.All","AuditLog.Read.All"

    Get-MgRiskDetection -All |
        Select-Object ActivityDateTime, UserPrincipalName, RiskEventType, RiskLevel, RiskState, IpAddress,
            @{n='Country';e={$_.Location.CountryOrRegion}} |
        Export-Csv C:\LabFiles\risk-detections.csv -NoTypeInformation -Encoding UTF8

    Get-MgAuditLogSignIn -Filter "riskLevelDuringSignIn ne 'none'" -All |
        Select-Object CreatedDateTime, UserPrincipalName, IpAddress, RiskLevelDuringSignIn, RiskState,
            @{n='RiskEventTypes';e={$_.RiskEventTypesV2 -join ', '}} |
        Export-Csv C:\LabFiles\risky-sign-ins.csv -NoTypeInformation -Encoding UTF8

    Disconnect-MgGraph
    ```

    Open both files in Excel or Notepad. A scheduled script like this – with an app registration and a certificate, as in Lab 3.5 – is the simplest daily risk report you can build without a SIEM.

### Checkpoint

- [ ] The Tor sign-in shows the IP address of the Tor exit node, a sign-in risk and the detection **Anonymous IP address** (real-time)
- [ ] `LAB205` in report-only recorded *would require MFA* without blocking
- [ ] You found the same detection and the risky sign-in in Graph
- [ ] With `LAB205` on, the second Tor sign-in failed on Conditional Access
- [ ] Risk Tester's risk is **dismissed**
- [ ] You found out who disabled Risk Tester – or confirmed that nobody did – and enabled the account again

**Note:** Clean up – set `LAB205` to **Off**, delete Risk Tester, uninstall the Tor Browser. Tor is used here because it is the one detection Microsoft documents as easy to simulate; many organizations block Tor exit nodes outright with a named location and a Conditional Access block.

**Why require MFA and not block:** For sign-in risk, Microsoft recommends MFA – a real user can prove themselves and the risk is remediated, an attacker with only the password cannot. That only works for users who **have** a method; Risk Tester has none on purpose, so the policy stops him like a block would. That is the reason to register MFA before you put users in scope of a risk policy.

**Why there is no Log Analytics here:** Diagnostic settings for Entra logs need a workspace in an Azure subscription **of the same tenant** and a Global or Security Administrator in that tenant. The GoDeploy lab gives you either a tenant where you are Global Administrator or an Azure subscription in a different tenant where you are only a user – never both. Microsoft lab 27 shows the KQL side.
