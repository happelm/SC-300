# SC-300+ Microsoft Identity and Access Administrator

Lab instructions for the four-day SC-300 course. The labs combine the official Microsoft labs (marked *Microsoft*) with own labs that replace weak ones and cover topics the official set leaves out. Use the copy button on every code block.

**Lab environment:** one hosted Microsoft 365 E5 tenant per participant (`WWLx…onmicrosoft.com`). The own labs use two built-in users of that tenant: **Bianca Pisani** and **Alex Wilber** (Lab 0.1). Lab files: [Labfiles](https://github.com/happelm/SC-300/tree/main/Labfiles).

## Day 0 – Setup

Hosted tenant, the two lab users, two browser identities, Graph Explorer and Graph PowerShell.

| Lab | Title | Time |
|---|---|---|
| 0.1 | [Set up your lab](Instructions/Labs/LAB_00_1_set-up-your-lab.md) | 20&nbsp;min |

## Day 1 – Identities and external users

Users, groups and roles, administrative units, licensing, B2B collaboration, cross-tenant access, identity providers, hybrid identity.

| Lab | Title | Time |
|---|---|---|
| MS&nbsp;01 | [Manage user roles](https://microsoftlearning.github.io/SC-300-Identity-and-Access-Administrator/Instructions/Labs/Lab_01_ManageUserRoles.html) (Microsoft) | 30&nbsp;min |
| 1.1 | [Scope an admin role with an administrative unit](Instructions/Labs/LAB_01_1_scope-an-admin-role-with-an-administrative-unit.md) | 25&nbsp;min |
| MS&nbsp;03 | [Assign licenses using group membership](https://microsoftlearning.github.io/SC-300-Identity-and-Access-Administrator/Instructions/Labs/Lab_03_AssignLicensesToUsersByGroupMembershipAAD.html) (Microsoft) | 20&nbsp;min |
| MS&nbsp;04 | [Configure external collaboration settings](https://microsoftlearning.github.io/SC-300-Identity-and-Access-Administrator/Instructions/Labs/Lab_04_ConfigureExternalCollaborationSettings.html) (Microsoft) | 15&nbsp;min |
| 1.2 | [Invite a guest without the invitation email](Instructions/Labs/LAB_01_2_invite-a-guest-without-the-invitation-email.md) | 25&nbsp;min |
| 1.3 | [Google federation (Microsoft lab 06 with notes)](Instructions/Labs/LAB_01_3_google-federation-notes.md) | 40&nbsp;min |
| MS&nbsp;02 | [Working with tenant properties](https://microsoftlearning.github.io/SC-300-Identity-and-Access-Administrator/Instructions/Labs/Lab_02_WorkingWithTenantProperties.html) (Microsoft), optional | 15&nbsp;min |
| MS&nbsp;07 | [Add hybrid identity with Microsoft Entra Connect](https://microsoftlearning.github.io/SC-300-Identity-and-Access-Administrator/Instructions/Labs/Lab_07_AddHybridIdentityWithAzureADConnect.html) (Microsoft), trainer demo | – |

## Day 2 – Authentication and access

Authentication methods and strengths, Temporary Access Pass and passkeys, SSPR, Conditional Access, authentication flows, authentication context and protected actions, ID Protection, Global Secure Access (demo).

| Lab | Title | Time |
|---|---|---|
| 2.1 | [From password to passkey with a Temporary Access Pass](Instructions/Labs/LAB_02_1_from-password-to-passkey-with-a-temporary-access-pass.md) | 35&nbsp;min |
| MS&nbsp;09 | [Configure self-service password reset](https://microsoftlearning.github.io/SC-300-Identity-and-Access-Administrator/Instructions/Labs/Lab_09_ConfigureAndDeploySelfServicePasswordReset.html) (Microsoft) | 25&nbsp;min |
| MS&nbsp;13 | [Implement and test a Conditional Access policy](https://microsoftlearning.github.io/SC-300-Identity-and-Access-Administrator/Instructions/Labs/Lab_13_ImplementAndTestAConditionalAccessPolicy.html) (Microsoft) | 30&nbsp;min |
| 2.2 | [Block device code flow without breaking operations](Instructions/Labs/LAB_02_2_block-device-code-flow-without-breaking-operations.md) | 35&nbsp;min |
| 2.3 | [Authentication context and protected actions](Instructions/Labs/LAB_02_3_authentication-context-and-protected-actions.md) | 35&nbsp;min |
| 2.4 | [Trigger and remediate user risk](Instructions/Labs/LAB_02_4_trigger-and-remediate-user-risk.md) | 30&nbsp;min |
| 2.5 | [Deploy a Conditional Access baseline in report-only](Instructions/Labs/LAB_02_5_deploy-a-conditional-access-baseline.md) | 50&nbsp;min |
| MS&nbsp;12 | [Manage smart lockout values](https://microsoftlearning.github.io/SC-300-Identity-and-Access-Administrator/Instructions/Labs/Lab_12_ManageAzureADSmartLockoutValues.html) (Microsoft), if time permits | 10&nbsp;min |

## Day 3 – Workload identities and apps

Delegated and application permissions, consent, app registrations, exposing an API, app roles, credentials, custom roles, Defender for Cloud Apps.

| Lab | Title | Time |
|---|---|---|
| 3.1 | [Delegated permissions in Graph Explorer](Instructions/Labs/LAB_03_1_delegated-permissions-in-graph-explorer.md) | 30&nbsp;min |
| 3.2 | [Your own single-page app](Instructions/Labs/LAB_03_2_your-own-single-page-app.md) | 40&nbsp;min |
| 3.3 | [Expose your own API](Instructions/Labs/LAB_03_3_expose-your-own-api.md) | 25&nbsp;min |
| 3.4 | [Client app with delegated access to your API](Instructions/Labs/LAB_03_4_client-app-with-delegated-access.md) | 30&nbsp;min |
| 3.5 | [Daemon access with an app role](Instructions/Labs/LAB_03_5_daemon-access-with-an-app-role.md) | 55&nbsp;min |
| MS&nbsp;16 | [Azure Key Vault and managed identities](https://microsoftlearning.github.io/SC-300-Identity-and-Access-Administrator/Instructions/Labs/Lab_16_UsingAzureKeyVaultForManagedIdentities.html) (Microsoft) – the top of the credential order after 3.5 | 25&nbsp;min |
| 3.6 | [Delegate app credential management with a custom role](Instructions/Labs/LAB_03_6_delegate-app-credential-management.md) | 40&nbsp;min |
| 3.7 | [User consent and the admin consent workflow](Instructions/Labs/LAB_03_7_user-consent-and-the-admin-consent-workflow.md) | 25&nbsp;min |
| MS&nbsp;20 | [Implement access management for apps](https://microsoftlearning.github.io/SC-300-Identity-and-Access-Administrator/Instructions/Labs/Lab_20_ImplementAccessManagementForApps.html) (Microsoft) | 10&nbsp;min |
| MS&nbsp;17 | [Defender for Cloud Apps discovery and restrictions](https://microsoftlearning.github.io/SC-300-Identity-and-Access-Administrator/Instructions/Labs/Lab_17_DefenderForCloudAppsDiscoveryAndRestrictions.html) (Microsoft) | 20&nbsp;min |
| MS&nbsp;18 | [Defender for Cloud Apps access policies](https://microsoftlearning.github.io/SC-300-Identity-and-Access-Administrator/Instructions/Labs/Lab_18_DefenderForCloudAppsAccessPolicies.html) (Microsoft), if time permits | 30&nbsp;min |

## Day 4 – Governance and monitoring

Entitlement management, access reviews, terms of use, PIM for roles and groups, lifecycle of external users, ID Protection, custom security attributes, backup and recovery, configuration as code, scripting, logs and Secure Score.

| Lab | Title | Time |
|---|---|---|
| 4.5&nbsp;A | [Configuration as code: snapshot and drift](Instructions/Labs/LAB_04_5_configuration-as-code-snapshot-and-drift.md) – Part A first thing in the morning | 15&nbsp;min |
| MS&nbsp;22 | [Entitlement management catalog and access package](https://microsoftlearning.github.io/SC-300-Identity-and-Access-Administrator/Instructions/Labs/Lab_22_CreateAndManageACatalogOfResourcesInAADEntitlementManagement.html) (Microsoft) | 30&nbsp;min |
| MS&nbsp;25 | [Access reviews for internal and external users](https://microsoftlearning.github.io/SC-300-Identity-and-Access-Administrator/Instructions/Labs/Lab_25_CreatingAccessReviewsForUsers.html) (Microsoft) | 20&nbsp;min |
| MS&nbsp;23 | [Terms of use and acceptance reporting](https://microsoftlearning.github.io/SC-300-Identity-and-Access-Administrator/Instructions/Labs/Lab_23_AddTermsOfUseAcceptanceReporting.html) (Microsoft) | 25&nbsp;min |
| MS&nbsp;26 | [PIM for Microsoft Entra roles](https://microsoftlearning.github.io/SC-300-Identity-and-Access-Administrator/Instructions/Labs/Lab_26_ConfigurePrivilegedIdentityManagementForAADRoles.html) (Microsoft) | 30&nbsp;min |
| 4.1 | [Just-in-time admin access with PIM for Groups](Instructions/Labs/LAB_04_1_just-in-time-access-with-pim.md) | 40&nbsp;min |
| MS&nbsp;11 | [Assign Azure resource roles in PIM](https://microsoftlearning.github.io/SC-300-Identity-and-Access-Administrator/Instructions/Labs/Lab_11_AssignAzureResourceRolesInPrivilegedIdentityManagement.html) (Microsoft) | 20&nbsp;min |
| MS&nbsp;24 | [Lifecycle of external users](https://microsoftlearning.github.io/SC-300-Identity-and-Access-Administrator/Instructions/Labs/Lab_24_ManageTheLifecycleOfExternalUsersInAADIdentityGovernanceSettings%20.html) (Microsoft), optional | 10&nbsp;min |
| 2.4 | [Trigger and remediate user risk](Instructions/Labs/LAB_02_4_trigger-and-remediate-user-risk.md) – if not done on Day 2 | 30&nbsp;min |
| 4.2 | [Sign-in risk from Tor and the Graph investigation](Instructions/Labs/LAB_04_2_sign-in-risk-from-tor-and-the-graph-investigation.md) | 50&nbsp;min |
| 4.3 | [Custom security attributes](Instructions/Labs/LAB_04_3_custom-security-attributes.md) | 35&nbsp;min |
| 4.4 | [Roll back with Entra Backup and Recovery](Instructions/Labs/LAB_04_4_roll-back-with-entra-backup-and-recovery.md) | 30&nbsp;min |
| 4.6 | [Entra hygiene as code](Instructions/Labs/LAB_04_6_entra-hygiene-as-code.md) – scripts from the [Toolbox](Toolbox/README.md) | 45&nbsp;min |
| 4.5&nbsp;B | [Configuration as code: snapshot and drift](Instructions/Labs/LAB_04_5_configuration-as-code-snapshot-and-drift.md) – Part B, at least 6 hours after Part A | 15&nbsp;min |
| MS&nbsp;10 | [Microsoft Entra ID authentication for Windows and Linux VMs](https://microsoftlearning.github.io/SC-300-Identity-and-Access-Administrator/Instructions/Labs/Lab_10_AzureADAuthenticationForWindowsAndLinuxVM.html) (Microsoft), if time permits – VM deployment takes a while | 30&nbsp;min |
| 4.7 | [Investigate the whole course in the logs](Instructions/Labs/LAB_04_7_investigate-with-sign-in-and-audit-logs.md) | 35&nbsp;min |
| MS&nbsp;27 | [Microsoft Sentinel KQL for Entra data](https://microsoftlearning.github.io/SC-300-Identity-and-Access-Administrator/Instructions/Labs/Lab_27_MicrosoftSentinelKustoQueries.html) (Microsoft) | 30&nbsp;min |
| MS&nbsp;28 | [Identity Secure Score](https://microsoftlearning.github.io/SC-300-Identity-and-Access-Administrator/Instructions/Labs/Lab_28_MonitorIdentitySecureScore.html) (Microsoft) | 15&nbsp;min |

## Reference

- [Concepts – applications and workload identities](Instructions/Concepts.md) – object model, flows, credentials, permissions, APIs, tokens, hardening, abbreviations.
- [Appendix](Instructions/Appendix.md) – lab conventions, objects, error codes, cleanup

## For trainers

[Trainer playbook](Trainer/Playbook.md) – which Microsoft labs to skip and why, lab environment, checklist; one page per day ([1](Trainer/Day1.md), [2](Trainer/Day2.md), [3](Trainer/Day3.md), [4](Trainer/Day4.md)) with flow, demos and known issues.
