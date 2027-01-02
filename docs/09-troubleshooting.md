# JeffInTech | Phase 3 troubleshooting

I documented the errors I ran into while building the hybrid identity lab. I kept the setup errors, user lookup and Microsoft Graph results separate because each failed at a different step.

[Open the full screenshot walkthrough](../screenshots/JeffInTech_Phase_3_Hybrid_Identity_Engineering.pdf). Evidence numbers refer to the captions in that PDF. The examples omit private directory details.

## Issue: failed test DFSREvent / failed test SystemLog

### Symptoms

After I promoted the server, dcdiag reported failures for DFSREvent and SystemLog.

### Investigation

I read the replication warning and the time service and application events in the report. Connectivity and SysVolCheck passed.

### Root Cause

I could see which tests failed. The report did not establish a single underlying cause.

### Resolution

I continued with DNS and domain discovery checks. I did not capture a repair for either failed test.

### Validation

Later lookups worked. I still need a repeat dcdiag result for both tests before I can close this issue.

### Evidence

Task 3.5 · [Evidence 017](../screenshots/JeffInTech_Phase_3_Hybrid_Identity_Engineering.pdf#page=20) · [Evidence 018](../screenshots/JeffInTech_Phase_3_Hybrid_Identity_Engineering.pdf#page=21) · [Evidence 025](../screenshots/JeffInTech_Phase_3_Hybrid_Identity_Engineering.pdf#page=28) · [Evidence 142](../screenshots/JeffInTech_Phase_3_Hybrid_Identity_Engineering.pdf#page=145) · [Evidence 144](../screenshots/JeffInTech_Phase_3_Hybrid_Identity_Engineering.pdf#page=147)

Command reference

```powershell
dcdiag
```

## Issue: Provided credentials are not in Domain Admin or Enterprise Admin group.

### Symptoms

The provisioning agent wizard stopped when I submitted the AD credentials for the managed service account.

### Investigation

I opened Member Of for the setup user. The later view listed Domain Admins and Domain Users.

### Root Cause

The wizard rejected the credentials at that point. I did not capture the account’s effective membership at the instant it failed.

### Resolution

I retried setup and reached the domain confirmation screen. Later I moved administrative work to a dedicated account.

### Validation

The wizard passed the credential check. A separate permissions error appeared during configuration. I later verified removal of the pilot user from Domain Admins.

### Evidence

Task 3.12 · [Evidence 051](../screenshots/JeffInTech_Phase_3_Hybrid_Identity_Engineering.pdf#page=54) · [Evidence 052](../screenshots/JeffInTech_Phase_3_Hybrid_Identity_Engineering.pdf#page=55) · [Evidence 053](../screenshots/JeffInTech_Phase_3_Hybrid_Identity_Engineering.pdf#page=56) · [Evidence 057](../screenshots/JeffInTech_Phase_3_Hybrid_Identity_Engineering.pdf#page=60) · [Evidence 117](../screenshots/JeffInTech_Phase_3_Hybrid_Identity_Engineering.pdf#page=120)

## Issue: Error while configuring permissions on gmsa.

### Symptoms

The wizard reached managed account setup, then reported an error involving the current security context.

### Investigation

I checked which server and Windows session I was using. I compared the wizard’s status before and after the retry.

### Root Cause

The message points to the security context. Changing sessions and reinstalling in the same retry left the precise cause unconfirmed.

### Resolution

I used a different Windows session, uninstalled the package, reinstalled it and repeated the configuration.

### Validation

The wizard completed, both Windows services showed Running and Entra listed the agent as active.

### Evidence

Task 3.12 · [Evidence 057](../screenshots/JeffInTech_Phase_3_Hybrid_Identity_Engineering.pdf#page=60) · [Evidence 059](../screenshots/JeffInTech_Phase_3_Hybrid_Identity_Engineering.pdf#page=62) · [Evidence 061](../screenshots/JeffInTech_Phase_3_Hybrid_Identity_Engineering.pdf#page=64) · [Evidence 079](../screenshots/JeffInTech_Phase_3_Hybrid_Identity_Engineering.pdf#page=82) · [Evidence 082](../screenshots/JeffInTech_Phase_3_Hybrid_Identity_Engineering.pdf#page=85) · [Evidence 083](../screenshots/JeffInTech_Phase_3_Hybrid_Identity_Engineering.pdf#page=86)

## Issue: User canceled authentication.

### Symptoms

During the reinstall, the Microsoft Entra sign-in stopped before I reached the service account page.

### Investigation

I checked the Trusted sites list and the Microsoft sign-in addresses in the embedded browser.

### Root Cause

The wizard recorded a canceled sign-in. The screenshots do not establish why it closed.

### Resolution

I retried the sign-in and worked through the password and Microsoft Authenticator prompts.

### Validation

I reached Configure Service Account and subsequently completed the wizard.

### Evidence

Task 3.12 · [Evidence 066](../screenshots/JeffInTech_Phase_3_Hybrid_Identity_Engineering.pdf#page=69) · [Evidence 067](../screenshots/JeffInTech_Phase_3_Hybrid_Identity_Engineering.pdf#page=70) · [Evidence 069](../screenshots/JeffInTech_Phase_3_Hybrid_Identity_Engineering.pdf#page=72) · [Evidence 070](../screenshots/JeffInTech_Phase_3_Hybrid_Identity_Engineering.pdf#page=73) · [Evidence 072](../screenshots/JeffInTech_Phase_3_Hybrid_Identity_Engineering.pdf#page=75) · [Evidence 079](../screenshots/JeffInTech_Phase_3_Hybrid_Identity_Engineering.pdf#page=82)

## Issue: ResourceNotFound

### Symptoms

Provision on demand stopped at Import object. Both the short name and the user principal name failed.

### Investigation

I checked the saved OU scope and the AD user’s distinguishedName. Its common name was “CloudSync User01” with a space.

### Root Cause

The two inputs failed to resolve this object in the test. Its full AD distinguished name worked. I did not isolate the space as the cause.

### Resolution

I copied the full value returned by AD and pasted it into Provision on demand for this one user.

### Validation

Import, scope and matching passed. Entra created the user and the exported department was Finance. I performed the administrator cleanup later.

### Evidence

Task 3.16 · [Evidence 090](../screenshots/JeffInTech_Phase_3_Hybrid_Identity_Engineering.pdf#page=93) · [Evidence 093](../screenshots/JeffInTech_Phase_3_Hybrid_Identity_Engineering.pdf#page=96) · [Evidence 094](../screenshots/JeffInTech_Phase_3_Hybrid_Identity_Engineering.pdf#page=97) · [Evidence 100](../screenshots/JeffInTech_Phase_3_Hybrid_Identity_Engineering.pdf#page=103) · [Evidence 101](../screenshots/JeffInTech_Phase_3_Hybrid_Identity_Engineering.pdf#page=104) · [Evidence 102](../screenshots/JeffInTech_Phase_3_Hybrid_Identity_Engineering.pdf#page=105) · [Evidence 103](../screenshots/JeffInTech_Phase_3_Hybrid_Identity_Engineering.pdf#page=106) · [Evidence 104](../screenshots/JeffInTech_Phase_3_Hybrid_Identity_Engineering.pdf#page=107) · [Evidence 105](../screenshots/JeffInTech_Phase_3_Hybrid_Identity_Engineering.pdf#page=108)

Command reference

```powershell
Get-ADUser -Identity 'CloudSyncUser01' |
    Select-Object -ExpandProperty DistinguishedName |
    Set-Clipboard
```

## Issue: The '&lt;' operator is reserved for future use.

### Symptoms

PowerShell returned RedirectionNotSupported when I tried to retrieve the user’s directory path.

### Investigation

I compared the failed command with the value in the AD Attribute Editor.

### Root Cause

I had typed the example placeholder `<username>` literally and appended the directory path to the end of the command. Parsing stopped at the angle bracket.

### Resolution

I supplied CloudSyncUser01 to -Identity and requested the DistinguishedName property separately.

### Validation

Get-ADUser returned the enabled account and its full directory path. I copied that value to the on-demand test.

### Evidence

Task 3.16 · [Evidence 098](../screenshots/JeffInTech_Phase_3_Hybrid_Identity_Engineering.pdf#page=101) · [Evidence 099](../screenshots/JeffInTech_Phase_3_Hybrid_Identity_Engineering.pdf#page=102) · [Evidence 102](../screenshots/JeffInTech_Phase_3_Hybrid_Identity_Engineering.pdf#page=105) · [Evidence 103](../screenshots/JeffInTech_Phase_3_Hybrid_Identity_Engineering.pdf#page=106)

Command reference

```powershell
Get-ADUser -Identity 'CloudSyncUser01' |
    Select-Object -ExpandProperty DistinguishedName
```

## Issue: DeviceCodeCredential authentication failed

### Symptoms

Get-MgUser reported an object reference error after the device sign-in flow. I had no results to compare with the portal.

### Investigation

I compared the sign-in confirmation with the PowerShell output and checked how I had connected to Microsoft Graph.

### Root Cause

The error identified the authentication stage. I did not isolate the cause of the object reference error.

### Resolution

I retried the connection. One attempt returned a separate 403 response. I then disconnected and connected again for the intended tenant.

### Validation

The later query returned the three pilot users and their last sync times. The browser sign-in alone had not verified the query.

### Evidence

Task 3.17 · [Evidence 122](../screenshots/JeffInTech_Phase_3_Hybrid_Identity_Engineering.pdf#page=125) · [Evidence 123](../screenshots/JeffInTech_Phase_3_Hybrid_Identity_Engineering.pdf#page=126) · [Evidence 124](../screenshots/JeffInTech_Phase_3_Hybrid_Identity_Engineering.pdf#page=127) · [Evidence 125](../screenshots/JeffInTech_Phase_3_Hybrid_Identity_Engineering.pdf#page=128) · [Evidence 126](../screenshots/JeffInTech_Phase_3_Hybrid_Identity_Engineering.pdf#page=129)

## Issue: 403 (Forbidden) / UnknownError

### Symptoms

Microsoft Graph rejected my Get-MgUser request while I was checking the synced accounts.

### Investigation

I reviewed the Graph session, the requested read scope and the tenant context. I also compared the results with All users in Entra.

### Root Cause

The response showed a denied request. It did not identify a specific missing role, permission or consent.

### Resolution

I ran Disconnect-MgGraph, then reconnected with an explicit tenant, process context, device sign-in and User.Read.All. I checked Get-MgContext before retrying.

### Validation

The query returned Finance, IT and HR for the three pilot users. All three showed OnPremisesSyncEnabled as True.

### Evidence

Task 3.17 · [Evidence 125](../screenshots/JeffInTech_Phase_3_Hybrid_Identity_Engineering.pdf#page=128) · [Evidence 126](../screenshots/JeffInTech_Phase_3_Hybrid_Identity_Engineering.pdf#page=129) · [Evidence 121](../screenshots/JeffInTech_Phase_3_Hybrid_Identity_Engineering.pdf#page=124)

Command reference

```powershell
Get-MgContext | Select-Object Account, TenantId, Scopes

Get-MgUser -Filter "startsWith(userPrincipalName,'cloudsyncuser')" -All `
    -Property DisplayName,Department,OnPremisesSyncEnabled,OnPremisesLastSyncDateTime |
    Select-Object DisplayName,Department,OnPremisesSyncEnabled,OnPremisesLastSyncDateTime
```

## Follow-up checks

- Rerun the two failed domain controller diagnostics and retain their results.
- Check the local-only and legacy pilot names separately in Entra. The successful Graph filter only selected Cloud Sync users.
- Capture the Deleted users entry or a provisioning log for CloudSyncUser03. I confirmed its deletion in AD and observed the change in the Entra user list.
