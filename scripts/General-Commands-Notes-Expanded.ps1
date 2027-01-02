# JeffInTech  |  General Commands Notes  |  Expanded edition
# PowerShell, Active Directory and Microsoft Graph  •  SC-300
#
# HOW I USE THIS FILE
# Open in VS Code. Press Ctrl+F or Cmd+F and search by command, problem or [section].
# Each example is inside a block comment. Select ONLY the code inside the comment markers
# and copy it to the right console. Running this file as a whole does nothing.
# Use 00 for variables in each session. For a new server, start with 01 or 07.
# Source numbers refer to pages of the original 152-page screenshot PDF.
# 01–16 follow Phase 3. 17–22 preserve and update my older general notes.
# Repeated checks are grouped. Examples use variables in place of private values.
# Commands marked as added checks are reusable suggestions, not recorded results.
#
# READ     Inspect information. Some checks require elevated read access.
# INPUT    Set values in the current console. LOCAL can change files or clipboard.
# PREVIEW  -WhatIf previews the change. Credential prompts can still appear.
#          Only remove -WhatIf from a single reviewed command for an approved change.
# OPEN     Launch a console or tool. SESSION changes a connection or session.
# HISTORY  Earlier commands for recognition. Skip these during ordinary checks.
#
# QUICK LOOKUP
# ResourceNotFound or RedirectionNotSupported ........ [09]
# Check who has Domain Admins access ................. [10]
# Graph sign-in, 403 Forbidden or UnknownError ....... [11] and [12]
# Did the change reach Entra? ........................ [13] to [15]
# Agent running but sync still failing ............... [03], [08] and [16]
# Password hash sync diagnostics for Connect Sync .... [17]
#
# SECTION INDEX
# [00] Start here • Set my lab values
# [01] Install the AD DS server role
# [02] Build and check the forest
# [03] Troubleshoot DNS and network access
# [04] Add an alternate UPN suffix
# [05] Build the OU structure
# [06] Create and check the test users
# [07] Join the Cloud Sync server
# [08] Check KDS and the provisioning agent
# [09] Fix ResourceNotFound during on-demand provisioning
# [10] Separate the pilot user from the administrator
# [11] Connect to Microsoft Graph and check the session
# [12] Prove which pilot users synced
# [13] Test a department and job title change
# [14] Test disable and re-enable
# [15] Verify the deletion test
# [16] Troubleshoot the Cloud Sync environment
# [17] Diagnose password hash synchronization
# [18] Review an Entra directory role assignment
# [19] Manage Windows services and processes
# [20] Find commands and read help
# [21] Read and save Windows security events
# [22] Practice variables and inspect execution policy

#region [00] Start here • Set my lab values
# Windows and Graph | Reusable setup

# 00.01  [READ]  Load AD tools and identify the domain
<#
Import-Module ActiveDirectory
$Domain = Get-ADDomain -ErrorAction Stop
$DomainDNS = $Domain.DNSRoot
$DomainDN = $Domain.DistinguishedName
$NetBIOS = $Domain.NetBIOSName
$BaseOU = "OU=JeffInTech,$DomainDN"
$PilotOU = "OU=CloudSync,$BaseOU"
$DC = Get-ADDomainController -Discover -DomainName $DomainDNS | Select-Object -ExpandProperty HostName -First 1
$DomainDNS, $BaseOU, $DC
#>
# EXPLANATION: I run this on a domain-connected Windows machine with AD tools after the forest
#              exists. Check the printed domain, OU and controller before any change. Rerun it in a
#              new Windows session. These variables do not cross between computers.

# 00.02  [INPUT]  Set the sign-in suffix and the dedicated administrator name
<#
$Suffix = Read-Host 'Lab UPN suffix without the @ sign'
$AdminSam = Read-Host 'Dedicated lab admin account name without the domain'
#>
# EXPLANATION: The sign-in suffix can differ from the AD DNS domain. I use the suffix for UPNs and
#              the directory path for OUs. Only enter names here. Passwords have separate secure
#              prompts.

# 00.03  [INPUT]  Set the Microsoft Graph session values
<#
$TenantId = Read-Host 'Intended Entra tenant ID'
$Suffix = Read-Host 'Pilot UPN suffix without the @ sign'
#>
# EXPLANATION: Run this in the Graph console, including on a Mac. Use the actual cloud UPN for
#              individual lookups if Entra displays a different suffix. Tenant and user identifiers
#              stay out of this file.
#endregion

#region [01] Install the AD DS server role
# 3.4 • Domain controller VM • Source 147–144

# 01.01  [READ]  Check which server I am using
<#
hostname.exe
#>
# EXPLANATION: I check the name before every server change. In this lab the domain controller and
#              the Cloud Sync agent run on different VMs.

# 01.02  [PREVIEW]  Install Active Directory Domain Services
<#
Install-WindowsFeature -Name AD-Domain-Services -IncludeManagementTools -WhatIf
#>
# EXPLANATION: On the intended Windows Server, I install the AD DS role and its management tools.
#              Check Success and Restart Needed after installation. Promotion is a separate action.

# 01.03  [READ]  Confirm the role is installed
<#
Get-WindowsFeature -Name AD-Domain-Services
#>
# EXPLANATION: I expect Installed before starting the forest wizard.
#endregion

#region [02] Build and check the forest
# 3.5 • First domain controller • Source 141–134

# 02.01  [PREVIEW]  Create the first forest and install DNS
<#
$NewForest = Read-Host 'New AD DNS domain'
$ShortName = Read-Host 'New NetBIOS domain name'
Install-ADDSForest -DomainName $NewForest -DomainNetbiosName $ShortName -InstallDns -WhatIf
#>
# EXPLANATION: Only for a brand-new forest. A live promotion prompts for the directory recovery
#              password and can restart the server. Never repeat this on the existing lab. After
#              reboot use 00 to load AD variables.

# 02.02  [READ]  Find the forest root and available sign-in suffixes
<#
Get-ADForest | Select-Object RootDomain, ForestMode, UPNSuffixes
#>
# EXPLANATION: I look here first when an alternate user sign-in suffix is missing.

# 02.03  [READ]  Look up directory naming and default paths
<#
Get-ADDomain | Select-Object DNSRoot, NetBIOSName, DistinguishedName, UsersContainer
#>
# EXPLANATION: DistinguishedName gives me the DC= components for my OU paths. UsersContainer shows
#              where the domain puts users by default.

# 02.04  [READ]  Check the domain controller role
<#
Get-ADDomainController | Select-Object HostName, Enabled, IsGlobalCatalog, IsReadOnly
#>
# EXPLANATION: I checked that the server was enabled, hosted the global catalog and was writable. A
#              writable controller reports IsReadOnly as False.

# 02.05  [READ]  Find failed domain controller checks
<#
dcdiag.exe
#>
# EXPLANATION: I read each test separately. Connectivity, Advertising and SysVolCheck passed.
#              DFSREvent and SystemLog failed. The screenshots leave both retests open.
#endregion

#region [03] Troubleshoot DNS and network access
# 3.6 and 3.10 • Both servers • Source 129–127, 116

# 03.01  [READ]  Inspect the DNS servers assigned to Windows
<#
ipconfig.exe /all
#>
# EXPLANATION: I compare the active adapter's DNS server with the lab DNS address. Keep the
#              resulting host, IP and adapter details private.

# 03.02  [READ]  Check internal name resolution
<#
Resolve-DnsName -Name $DomainDNS
#>
# EXPLANATION: I compare the A record with the expected private address. Before joining the agent
#              server, use the input lines in 07 for the domain and DC.

# 03.03  [READ]  Find the LDAP service record
<#
Resolve-DnsName -Type SRV -Name "_ldap._tcp.dc._msdcs.$DomainDNS"
#>
# EXPLANATION: I look at NameTarget and Port. The lab returned the controller on port 389. This
#              tells me where to connect.

# 03.04  [READ]  Check external name resolution
<#
Resolve-DnsName -Name 'login.microsoftonline.com'
#>
# EXPLANATION: I look for addresses or aliases. If this works but sign-in fails, I check the TCP
#              connection next.

# 03.05  [READ]  Test the path to AD and Microsoft sign-in
<#
Test-NetConnection -ComputerName $DC -Port 389
Test-NetConnection -ComputerName 'login.microsoftonline.com' -Port 443
#>
# EXPLANATION: I check TcpTestSucceeded separately for LDAP and HTTPS. Both returned True in the
#              lab. A successful TCP connection alone cannot verify authentication.
#endregion

#region [04] Add an alternate UPN suffix
# 3.7 • AD • Source 125–126

# 04.01  [PREVIEW]  Add the sign-in suffix to my forest
<#
$Forest = Get-ADForest
Set-ADForest -Identity $Forest.Name -UPNSuffixes @{Add=$Suffix} -WhatIf
#>
# EXPLANATION: I add the suffix only if it is missing. This makes the suffix available for new
#              UPNs. Existing usernames stay unchanged.

# 04.02  [READ]  Read the suffix list back
<#
Get-ADForest | Select-Object -ExpandProperty UPNSuffixes
#>
# EXPLANATION: I confirm that the suffix is available before creating the pilot accounts.
#endregion

#region [05] Build the OU structure
# 3.8 • AD • Source 124

# 05.01  [READ]  Check the parent and list its child OUs
<#
Get-ADOrganizationalUnit -Identity $BaseOU
Get-ADOrganizationalUnit -Filter * -SearchBase $BaseOU |
    Select-Object Name, DistinguishedName
#>
# EXPLANATION: I make sure the JeffInTech parent exists. After creating the child OUs I repeat this
#              check and compare their full paths with the Cloud Sync scope.

# 05.02  [PREVIEW]  Create the four child OUs
<#
$OUs = 'Users','CloudSync','LegacySync','Servers'
foreach ($OU in $OUs) {
    New-ADOrganizationalUnit -Name $OU -Path $BaseOU -WhatIf
}
#>
# EXPLANATION: I used one loop to build four branches. Keep only missing OUs in the list. Only
#              CloudSync was selected for the pilot.
#endregion

#region [06] Create and check the test users
# 3.9 • AD • Source 123–118

# 06.01  [PREVIEW]  Build six more accounts and skip existing users
<#
$Users = @(
    @{Name='CloudSyncUser02';  OU='CloudSync';  Department='IT'}
    @{Name='CloudSyncUser03';  OU='CloudSync';  Department='HR'}
    @{Name='LegacySyncUser01'; OU='LegacySync'; Department='Sales'}
    @{Name='LegacySyncUser02'; OU='LegacySync'; Department='Finance'}
    @{Name='LegacySyncUser03'; OU='LegacySync'; Department='IT'}
    @{Name='LocalOnlyUser01';  OU='Users';      Department='IT'}
)
foreach ($User in $Users) {
    $Sam = $User.Name
    $Existing = Get-ADUser -Filter {SamAccountName -eq $Sam} -ErrorAction Stop
    if ($Existing) {
        Write-Host "[EXISTS] $Sam"
        continue
    }
    $Password = Read-Host "Enter password for $Sam" -AsSecureString
    $Parameters = @{
        Name              = $Sam
        DisplayName       = $Sam
        SamAccountName    = $Sam
        UserPrincipalName = "$($Sam.ToLowerInvariant())@$Suffix"
        Path              = "OU=$($User.OU),$BaseOU"
        Department        = $User.Department
        Company           = 'JeffInTech'
        AccountPassword   = $Password
        Enabled           = $true
    }
    New-ADUser @Parameters -WhatIf -ErrorAction Stop
}
#>
# EXPLANATION: I already had CloudSyncUser01. This reconstructed loop covers the other six creation
#              messages. The hashtable passes named parameters to New-ADUser. Even preview mode
#              prompts for passwords. Rerunning live after the deletion test could recreate User03.

# 06.02  [READ]  Count accounts and check their departments
<#
$LabUsers = Get-ADUser -Filter * -SearchBase $BaseOU -Properties Department,UserPrincipalName
$LabUsers | Select-Object Name,UserPrincipalName,Department,Enabled | Format-Table -AutoSize
$LabUsers.Count
#>
# EXPLANATION: My initial count was seven. The explicit count is a convenience. This search covers
#              the whole JeffInTech branch, so later admin creation and deletion can change it.

# 06.03  [READ]  Check exactly which users are under the pilot OU
<#
Get-ADUser -Filter * -SearchBase $PilotOU | Select-Object Name,Enabled,DistinguishedName
#>
# EXPLANATION: Added check. I use this smaller list when comparing the AD scope with the Graph
#              results. The first pilot contained three users.
#endregion

#region [07] Join the Cloud Sync server
# 3.10 • Member server • Source 116–113

# 07.01  [INPUT]  Prepare before joining the domain
<#
$DomainDNS = Read-Host 'Existing AD DNS domain'
$DC = Read-Host 'Domain controller fully qualified hostname'
#>
# EXPLANATION: Use the host name and domain from the controller. Run the checks in 03 from this
#              server first.

# 07.02  [PREVIEW]  Join and restart the server
<#
Add-Computer -DomainName $DomainDNS -Credential (Get-Credential) -Restart -WhatIf
#>
# EXPLANATION: I supply a domain account with permission to join the computer. A live join restarts
#              Windows and interrupts the remote session.

# 07.03  [READ]  Verify domain membership after the restart
<#
Get-CimInstance Win32_ComputerSystem | Select-Object Name,Domain,PartOfDomain
#>
# EXPLANATION: I expect the correct domain and PartOfDomain equal to True before installing the
#              agent.
#endregion

#region [08] Check KDS and the provisioning agent
# 3.11–3.12 • Source 112–111, 72–71

# 08.01  [READ]  Check whether Windows can see a KDS root key
<#
Get-KdsRootKey | Select-Object IsFormatValid,EffectiveTime
#>
# EXPLANATION: I checked this while preparing the group managed service account. The first result
#              was empty. Later both servers returned a valid key. I limit the output to avoid
#              exposing key material.

# 08.02  [OPEN]  Inspect services interactively
<#
services.msc
#>
# EXPLANATION: I open Windows Services on the agent server to check the provisioning agent and its
#              updater.

# 08.03  [READ]  Find the provisioning agent and updater together
<#
Get-Service | Where-Object {
    $_.DisplayName -like '*Provisioning Agent*' -or
    $_.DisplayName -like '*Agent Updater*'
} | Format-Table Name,DisplayName,Status
#>
# EXPLANATION: Both services showed Running. I checked the agent in Entra separately. Tasks
#              3.13–3.15 covered portal configuration, mappings and deletion protection.
#endregion

#region [09] Fix ResourceNotFound during on-demand provisioning
# 3.16 • AD • Source 60–48

# 09.01  [READ]  Find the pilot user's exact identity
<#
Get-ADUser -Identity 'CloudSyncUser01' |
    Format-List Name,SamAccountName,UserPrincipalName,DistinguishedName,Enabled
#>
# EXPLANATION: The name in the AD path was CloudSync User01 with a space. The account name was
#              CloudSyncUser01. Enter the actual account after -Identity. Typing the angle-bracket
#              placeholder literally caused RedirectionNotSupported.

# 09.02  [READ]  Return only the distinguished name
<#
Get-ADUser -Identity 'CloudSyncUser01' | Select-Object -ExpandProperty DistinguishedName
#>
# EXPLANATION: I use this when I want just the path in my console. The next version copies it for
#              me.

# 09.03  [LOCAL]  Copy the full distinguished name for Provision on demand
<#
Get-ADUser -Identity 'CloudSyncUser01' -ErrorAction Stop |
    Select-Object -ExpandProperty DistinguishedName |
    Set-Clipboard
#>
# EXPLANATION: ExpandProperty returns the value without a column heading. I pasted it in Entra and
#              the import succeeded. The short name and UPN had failed. This replaces clipboard
#              contents. Provisioning in the portal can create or update a real cloud account.
#endregion

#region [10] Separate the pilot user from the administrator
# 3.16 • AD • Source 47–36

# 10.01  [PREVIEW]  Create a protected OU outside the pilot
<#
New-ADOrganizationalUnit -Name 'PrivilegedAccounts' -Path $BaseOU -ProtectedFromAccidentalDeletion $true -WhatIf
#>
# EXPLANATION: I placed this OU beside CloudSync. Check the actual sync scope before storing an
#              administrator here.

# 10.02  [PREVIEW]  Create the separate administrator identity
<#
$AdminName = Read-Host 'Full name for the AD administrator'
$Password = Read-Host 'Enter password' -AsSecureString
$AdminParams = @{
    Name = "$AdminName - AD Administrator"
    GivenName = (Read-Host 'Given name')
    Surname = (Read-Host 'Surname')
    SamAccountName = $AdminSam
    UserPrincipalName = "$AdminSam@$Suffix"
    Path = "OU=PrivilegedAccounts,$BaseOU"
    Description = 'Dedicated on-premises AD administrative account'
    AccountPassword = $Password
    Enabled = $true
}
New-ADUser @AdminParams -WhatIf
#>
# EXPLANATION: I created a separate account with a secure password prompt. Its OU and description
#              do not grant administrative access.

# 10.03  [READ]  Compare direct and nested Domain Admins membership
<#
Get-ADGroupMember -Identity 'Domain Admins' | Select-Object Name,SamAccountName
Get-ADGroupMember -Identity 'Domain Admins' -Recursive | Select-Object Name,SamAccountName
#>
# EXPLANATION: The first query shows direct members. The second expands nested groups. I found
#              CloudSyncUser01 in the results. This was separate from the earlier import failure.

# 10.04  [PREVIEW]  Review the lab administrator assignment
<#
Get-ADUser -Identity $AdminSam | Select-Object SamAccountName,Enabled,DistinguishedName
Add-ADGroupMember -Identity 'Domain Admins' -Members $AdminSam -WhatIf
#>
# EXPLANATION: This was a high-privilege lab change. Confirm the identity, authorized need and
#              duration before proceeding. Keep ordinary sync users out of this group. Recheck
#              membership afterward and remove temporary access when the task ends.

# 10.05  [OPEN]  Start a separate Windows PowerShell session
<#
runas.exe "/user:$NetBIOS\$AdminSam" powershell.exe
#>
# EXPLANATION: I entered the password at the prompt. Opening the window verified sign-in. I checked
#              membership separately and kept the original admin session open until I had verified
#              alternate access.

# 10.06  [PREVIEW]  Remove elevated access from the test account
<#
Remove-ADGroupMember -Identity 'Domain Admins' -Members 'CloudSyncUser01' -WhatIf
#>
# EXPLANATION: Once another authorized admin could sign in, I removed the direct assignment and
#              listed the group again. Recheck both membership queries above. If the user appears
#              only under -Recursive, inspect the nested group.
#endregion

#region [11] Connect to Microsoft Graph and check the session
# 3.17 • Graph PowerShell • Source 31–27

# 11.01  [READ]  Check the installed Graph commands
<#
Get-Command Connect-MgGraph,Get-MgContext,Get-MgUser,Disconnect-MgGraph
#>
# EXPLANATION: Added check. I use Microsoft.Graph.Authentication for sign-in and
#              Microsoft.Graph.Users for user lookup. Run the Graph inputs in 00 in this same
#              console.

# 11.02  [SESSION]  Request User.Read.All in the intended tenant
<#
Connect-MgGraph -TenantId $TenantId -Scopes 'User.Read.All' -ContextScope Process -UseDeviceCode
#>
# EXPLANATION: I used the device prompt for the intended tenant. Process keeps the context in this
#              PowerShell process. Only complete a sign-in I initiated. Never share a device code.

# 11.03  [READ]  Verify the signed-in account, tenant and permissions
<#
Get-MgContext | Select-Object Account,TenantId,Scopes
#>
# EXPLANATION: I check all three before querying. The returned scopes can include earlier grants.
#              Keep the output private. A successful browser sign-in alone did not establish that
#              Get-MgUser could read the data.

# 11.04  [SESSION]  Clear the current Graph connection
<#
Disconnect-MgGraph
#>
# EXPLANATION: When I saw DeviceCodeCredential authentication failed and then a separate 403, I
#              disconnected, used the explicit tenant connection above and checked the context
#              again. I did not isolate one cause for both errors.

# 11.05  [SESSION]  Recognize the earlier interactive sign-in
<#
Connect-MgGraph -Scopes 'User.Read.All'
#>
# EXPLANATION: This earlier attempt relied on the selected account and tenant. I prefer the
#              explicit tenant version above when comparing labs.

# 11.06  [HISTORY]  Identify the extra PowerShell session on macOS
<#
sudo pwsh
exit
#>
# EXPLANATION: The first line started a privileged shell on the Mac. The second left it. I use a
#              normal pwsh session for Graph. Local elevation does not grant Entra permissions. Do
#              not paste exit into a session you want to keep.

# 11.07  [HISTORY]  Recognize the broader sign-in attempts
<#
Connect-MgGraph -Scopes 'Organization.Read.All','Group.ReadWrite.All','User.ReadWrite.All' -TenantId $TenantId
$Scopes = 'User.Read.All','User.ReadWrite.All','User-LifeCycleInfo.ReadWrite.All','Group.ReadWrite.All'
Connect-MgGraph -TenantId $TenantId -Scopes $Scopes -ContextScope Process -UseDeviceCode
#>
# EXPLANATION: These are two earlier sign-in examples. The second requests lifecycle and group
#              write access. I did not need those write scopes to read the three pilot users. Use
#              the User.Read.All example for validation.

# 11.08  [HISTORY]  Identify the WAM option from troubleshooting
<#
Set-MgGraphOption -DisableLoginByWAM $true
#>
# EXPLANATION: This changes a Windows authentication option. My screenshot was from a Mac. I cannot
#              attribute the successful query to this line. Skip it for normal device sign-in.
#endregion

#region [12] Prove which pilot users synced
# 3.17 • Graph • Source 29–27

# 12.01  [READ]  Get department, sync status and last sync time
<#
$Fields = 'DisplayName','UserPrincipalName','Department','OnPremisesSyncEnabled','OnPremisesLastSyncDateTime'
Get-MgUser -Filter "startswith(userPrincipalName,'cloudsyncuser')" -All -Property $Fields |
    Select-Object -Property $Fields |
    Format-Table -AutoSize
#>
# EXPLANATION: I asked Graph for the properties first, then selected the columns to display. All
#              three users showed True and a last sync time. The prefix filter only returns
#              matching UPNs. It cannot prove the other accounts stayed out.

# 12.02  [READ]  Check the comparison accounts separately
<#
Get-MgUser -Filter "startswith(userPrincipalName,'legacysyncuser')" -All -Property $Fields |
    Select-Object -Property $Fields
Get-MgUser -Filter "startswith(userPrincipalName,'localonlyuser')" -All -Property $Fields |
    Select-Object -Property $Fields
#>
# EXPLANATION: Added follow-up. Run the Fields assignment above first. Investigate any match. These
#              checks cover the named prefixes only. I did not capture a result for them in the
#              walkthrough.
#endregion

#region [13] Test a department and job title change
# 3.18 • AD then Entra • Source 25–24, 26

# 13.01  [PREVIEW]  Move the first pilot user from Finance to Sales
<#
Set-ADUser -Identity 'CloudSyncUser01' -Department 'Sales' -Title 'Sales Analyst' -WhatIf
#>
# EXPLANATION: I changed two attributes on the AD account. In Entra the department changed from
#              Finance to Sales and the title changed from Financial Analyst to Sales Analyst. The
#              command does not move the account between OUs.

# 13.02  [READ]  Compare the new values in Graph
<#
Get-MgUser -UserId "CloudSyncUser01@$Suffix" -Property DisplayName,Department,JobTitle,OnPremisesLastSyncDateTime |
    Select-Object DisplayName,Department,JobTitle,OnPremisesLastSyncDateTime
#>
# EXPLANATION: Added equivalent of my portal check. AD calls it Title and Graph calls it JobTitle.
#              Compare values as well as the last sync time.
#endregion

#region [14] Test disable and re-enable
# 3.18 • Graph and AD • Source 22–20, 23, 18, 14

# 14.01  [READ]  Read the cloud status before and after each change
<#
Get-MgUser -UserId "CloudSyncUser02@$Suffix" -Property DisplayName,AccountEnabled |
    Select-Object DisplayName,AccountEnabled
#>
# EXPLANATION: I ran this first, then repeated it after each AD change. I observed True, then
#              False, then True. The first checks after disabling still returned True. Wait for the
#              cloud status to change before reversing the test.

# 14.02  [PREVIEW]  Disable the second pilot user in AD
<#
Disable-ADAccount -Identity 'CloudSyncUser02' -WhatIf
#>
# EXPLANATION: A live change disables the account. I watched AccountEnabled in Graph until it
#              showed False and checked the portal before restoring the account.

# 14.03  [PREVIEW]  Restore the second pilot user
<#
Enable-ADAccount -Identity 'CloudSyncUser02' -WhatIf
#>
# EXPLANATION: After the approved lab test, I enabled the account again. I repeated the AD and
#              cloud checks separately.

# 14.04  [READ]  Verify the local account state
<#
Get-ADUser -Identity 'CloudSyncUser02' | Select-Object Name,Enabled
#>
# EXPLANATION: Enabled returned True in AD. The Graph property for the same check is
#              AccountEnabled.
#endregion

#region [15] Verify the deletion test
# 3.18 • AD and Entra • Source 19–16

# 15.01  [READ]  Identify the exact AD object
<#
Get-ADUser -Identity 'CloudSyncUser03' | Select-Object Name,Enabled,DistinguishedName
#>
# EXPLANATION: I verified the third pilot user and OU first. Run the same lookup again after
#              deletion. An object-not-found error is meaningful here because the earlier lookup
#              succeeded.

# 15.02  [PREVIEW]  Preview deletion of the third lab user
<#
Remove-ADUser -Identity 'CloudSyncUser03' -WhatIf
#>
# EXPLANATION: A live deletion can propagate to Entra. Keep the preview for reference. I confirmed
#              removal in AD. The active Entra list changed, but I still need a Deleted users entry
#              or provisioning log to confirm the cloud deletion.
#endregion

#region [16] Troubleshoot the Cloud Sync environment
# 3.19 • Both Windows servers • Source 13–1

# 16.01  [READ]  Read the TLS 1.2 client registry setting
<#
$TlsPath = 'HKLM:\SYSTEM\CurrentControlSet\Control\SecurityProviders\SCHANNEL\Protocols\TLS 1.2\Client'
Get-ItemProperty -Path $TlsPath -ErrorAction SilentlyContinue
#>
# EXPLANATION: Enabled was 1 on both servers. This checks configuration only. If nothing prints,
#              rerun without SilentlyContinue so the error is visible. A missing value does not by
#              itself mean TLS is disabled.

# 16.02  [READ]  Test domain controller discovery
<#
nltest.exe "/dsgetdc:$DomainDNS"
#>
# EXPLANATION: I ran this on both servers. A successful response identified a domain controller. If
#              it fails, review the DNS and SRV checks in 03.

# 16.03  [READ]  Compare the Credential Manager service
<#
Get-Service -Name VaultSvc
#>
# EXPLANATION: I saw Running on the agent server and Stopped on the controller. The difference
#              alone did not prove the cause of a setup failure.

# 16.04  [READ]  Repeat the KDS check without displaying the key
<#
Get-KdsRootKey | Select-Object IsFormatValid,EffectiveTime
#>
# EXPLANATION: Later I could see a valid root key from both servers. The evidence does not
#              establish when the key was created.

# 16.05  [OPEN]  Review logs for the time of the failure
<#
eventvwr.msc
#>
# EXPLANATION: I opened Applications and Services Logs on each server. For a future incident,
#              record the log, provider, event ID and time. I did not capture a specific confirming
#              event here.
#endregion

#region [17] Diagnose password hash synchronization
# Original notes • Microsoft Entra Connect Sync server

# 17.01  [READ]  Locate the Connect Sync diagnostic commands
<#
Import-Module ADSync
Import-Module ADSyncDiagnostics
Get-Command Invoke-ADSyncDiagnostics -Syntax
#>
# EXPLANATION: Use the server hosting Connect Sync. These tools belong to a different sync engine
#              from the Phase 3 Cloud Sync agent. Confirm the module is installed before
#              proceeding.

# 17.02  [READ]  Load diagnostics by path if discovery fails
<#
Import-Module 'C:\Program Files\Microsoft Azure Active Directory Connect\Tools\ADSyncDiagnostics.psm1'
#>
# EXPLANATION: Alternative from my notes. Use only if this is the actual installation path. If the
#              first import worked, skip this one.

# 17.03  [READ]  Investigate password synchronization across the deployment
<#
Invoke-ADSyncDiagnostics -PasswordSync
#>
# EXPLANATION: I use this diagnostic when many users are affected. It does not switch password hash
#              sync on or change the sync schedule.

# 17.04  [READ]  List the configured connectors
<#
Get-ADSyncConnector | Select-Object Name,Type
#>
# EXPLANATION: I identify the exact on-premises AD connector by name. Picking the first name
#              containing a period could select the wrong connector.

# 17.05  [READ]  Investigate one user's password synchronization
<#
Import-Module ActiveDirectory
$ADConnector = Read-Host 'Exact AD connector name'
$Sam = Read-Host 'AD account name'
$UserDN = (Get-ADUser -Identity $Sam -ErrorAction Stop).DistinguishedName
Invoke-ADSyncDiagnostics -PasswordSync -ADConnectorName $ADConnector -DistinguishedName $UserDN
#>
# EXPLANATION: The connector selects the directory and the DN identifies one object. These
#              parameters make this a targeted diagnostic. Read the result before changing
#              settings.

# 17.06  [READ]  Check the Connect Health monitoring path
<#
Get-Command Test-AzureADConnectHealthConnectivity -Syntax
Test-AzureADConnectHealthConnectivity
#>
# EXPLANATION: Check the installed syntax first and supply the Sync role if prompted. On a Connect
#              Health server, this tests connectivity to the monitoring service. This cannot
#              establish that an individual password synchronized.
#endregion

#region [18] Review an Entra directory role assignment
# Original notes • Microsoft Graph Identity Governance

# 18.01  [SESSION]  Request the directory role management permission
<#
Connect-MgGraph -TenantId $TenantId -Scopes 'RoleManagement.ReadWrite.Directory' -ContextScope Process
Get-MgContext | Select-Object Account,TenantId,Scopes
#>
# EXPLANATION: This requests a sensitive delegated permission. Use an authorized admin session only
#              for this task. Verify the tenant, account, consent and required Entra role first.

# 18.02  [PREVIEW]  Preview a tenant-wide directory role assignment
<#
$PrincipalId = Read-Host 'Intended principal object ID'
$RoleDefinitionId = Read-Host 'Directory role definition ID'
$Assignment = @{
    DirectoryScopeId = '/'
    RoleDefinitionId = $RoleDefinitionId
    PrincipalId = $PrincipalId
}
New-MgRoleManagementDirectoryRoleAssignment @Assignment -WhatIf
#>
# EXPLANATION: The principal receives the role, the definition specifies permissions, and / means
#              the entire tenant. A live call creates an active assignment. Use a narrower scope
#              where appropriate. This is separate from AD group membership and Azure RBAC.
#endregion

#region [19] Manage Windows services and processes
# Original notes • Windows PowerShell

# 19.01  [READ]  List local services and inspect WinRM
<#
Get-Service
Get-Service -Name WinRM
#>
# EXPLANATION: The first lists all services. The second checks whether Windows Remote Management is
#              running.

# 19.02  [PREVIEW]  Preview starting WinRM
<#
Start-Service -Name WinRM -WhatIf
#>
# EXPLANATION: Use only if the service should run. Starting it alone does not configure remoting.

# 19.03  [PREVIEW]  Preview stopping WinRM
<#
Stop-Service -Name WinRM -WhatIf
#>
# EXPLANATION: A live stop can interrupt remote administration. Do not stop the service supporting
#              your current connection.

# 19.04  [INPUT]  Set the remote machine name
<#
$ComputerName = 'CLIENT10'
#>
# EXPLANATION: Replace the quoted example with the authorized target. The next entries reuse this
#              variable.

# 19.05  [READ]  List services on a remote Windows computer
<#
Get-Service -ComputerName $ComputerName
#>
# EXPLANATION: Windows PowerShell 5.1 example. For PowerShell 7 with remoting configured, use the
#              next entry.

# 19.06  [READ]  Query services through PowerShell remoting
<#
Invoke-Command -ComputerName $ComputerName -ScriptBlock { Get-Service }
#>
# EXPLANATION: Added alternative. Runs Get-Service on the remote Windows host and returns the list
#              to my console.

# 19.07  [SESSION]  Open an interactive remote session
<#
Enter-PSSession -ComputerName $ComputerName
#>
# EXPLANATION: Subsequent commands run on the remote host. Check the prompt. Use Exit-PSSession to
#              return.

# 19.08  [SESSION]  Return to my local console
<#
Exit-PSSession
#>
# EXPLANATION: Ends an interactive remoting session. Use this from the remote prompt.

# 19.09  [READ]  List processes on this computer
<#
Get-Process
#>
# EXPLANATION: I check names, process IDs, CPU time and memory use here.

# 19.10  [LOCAL]  Save process information from several computers
<#
Get-Process -ComputerName CLIENT10,CLIENT11,CLIENT12 |
    Out-File -FilePath "$HOME/clientprocesses.txt" -NoClobber
#>
# EXPLANATION: Windows PowerShell 5.1 example. Substitute the hosts first. NoClobber prevents
#              replacing an existing report. For PowerShell 7 use Invoke-Command with Get-Process.
#endregion

#region [20] Find commands and read help
# Original notes • PowerShell

# 20.01  [READ]  List available commands and narrow by verb
<#
Get-Command
Get-Command -Verb Get
#>
# EXPLANATION: The first lists available commands. The second shows commands whose verb is Get.

# 20.02  [READ]  Use wildcard searches to find network commands
<#
Get-Command -Noun 'Net'
Get-Command -Noun 'Net*'
Get-Command -Noun '*Net'
Get-Command -Noun '*Net*'
Get-Command -Verb Remove -Noun '*Net*'
#>
# EXPLANATION: In order these mean exact, starts with, ends with, contains and contains with the
#              Remove verb. These lines only search command names. Get-NetIPConfiguration matches
#              Net*.

# 20.03  [READ]  Read help and examples for a command
<#
Get-Help Get-EventLog
Get-Help Get-ADUser -Examples
Get-Command Get-MgUser -Syntax
#>
# EXPLANATION: I use help for the purpose, examples for a starting command and syntax to confirm
#              parameters in the installed version. Get-EventLog is a Windows PowerShell 5.1
#              command.
#endregion

#region [21] Read and save Windows security events
# Original notes • Windows • Requires log access

# 21.01  [READ]  Read the ten most recent Security events
<#
Get-EventLog -LogName Security -Newest 10
Get-EventLog -LogName Security -Newest 10 | Format-List
#>
# EXPLANATION: Windows PowerShell 5.1. The second line changes the layout so I can read individual
#              fields.

# 21.02  [LOCAL]  Save a local Security report
<#
Get-EventLog -LogName Security -Newest 10 | Format-List |
    Out-File -FilePath "$HOME/security_log.txt" -NoClobber
#>
# EXPLANATION: This writes readable text to my home folder. Security logs can expose identities and
#              network details. Keep raw exports private.

# 21.03  [LOCAL]  Save the same report from another computer
<#
Get-EventLog -LogName Security -ComputerName $ComputerName -Newest 10 | Format-List |
    Out-File -FilePath "$HOME/remote_security_log.txt" -NoClobber
#>
# EXPLANATION: Windows PowerShell 5.1. Set the machine in 19 first. The file is written locally.

# 21.04  [READ]  Read events with Get-WinEvent
<#
Get-WinEvent -LogName Security -MaxEvents 10 |
    Select-Object TimeCreated,Id,ProviderName,Message
#>
# EXPLANATION: Added Windows alternative for PowerShell 7. I compare the event time with the failed
#              action.
#endregion

#region [22] Practice variables and inspect execution policy
# Original notes • PowerShell

# 22.01  [LOCAL]  Store and add numbers
<#
$Num1 = 1
$Num2 = 2
$Num1 + $Num2
#>
# EXPLANATION: The first two lines store numbers. The last returns 3. Use quotes for a computer
#              name or other string.

# 22.02  [READ]  Check effective policy and its source
<#
Get-ExecutionPolicy
Get-ExecutionPolicy -List
#>
# EXPLANATION: The first shows the effective policy. The second shows each scope. Without a
#              specified scope Set-ExecutionPolicy normally targets LocalMachine.

# 22.03  [HISTORY]  Recognize the Bypass example from my notes
<#
Set-ExecutionPolicy -ExecutionPolicy Bypass -Scope Process
#>
# EXPLANATION: This weakens execution-policy checks for the current process. Closing that process
#              ends the override. Group Policy can take precedence. Skip this for the reference
#              file and review unfamiliar code before using it.
#endregion

#region Command index • Entry numbers
# Add-ADGroupMember                               10.04
# Add-Computer                                    07.02
# Connect-MgGraph                                 11.01, 11.02, 11.05, 11.07, 18.01
# dcdiag.exe                                      02.05
# Disable-ADAccount                               14.02
# Disconnect-MgGraph                              11.01, 11.04
# Enable-ADAccount                                14.03
# Enter-PSSession                                 19.07
# eventvwr.msc                                    16.05
# Exit-PSSession                                  19.08
# Format-List                                     09.01, 21.01, 21.02, 21.03
# Format-Table                                    06.02, 08.03, 12.01
# Get-ADDomain                                    00.01, 02.03
# Get-ADDomainController                          00.01, 02.04
# Get-ADForest                                    02.02, 04.01, 04.02
# Get-ADGroupMember                               10.03
# Get-ADOrganizationalUnit                        05.01
# Get-ADSyncConnector                             17.04
# Get-ADUser                                      06.01, 06.02, 06.03, 09.01, 09.02, 09.03, 10.04, 14.04, 15.01, 17.05, 20.03
# Get-CimInstance                                 07.03
# Get-Command                                     11.01, 17.01, 17.06, 20.01, 20.02, 20.03
# Get-Credential                                  07.02
# Get-EventLog                                    20.03, 21.01, 21.02, 21.03
# Get-ExecutionPolicy                             22.02
# Get-Help                                        20.03
# Get-ItemProperty                                16.01
# Get-KdsRootKey                                  08.01, 16.04
# Get-MgContext                                   11.01, 11.03, 18.01
# Get-MgUser                                      11.01, 12.01, 12.02, 13.02, 14.01, 20.03
# Get-Process                                     19.09, 19.10
# Get-Service                                     08.03, 16.03, 19.01, 19.05, 19.06
# Get-WindowsFeature                              01.03
# Get-WinEvent                                    21.04
# hostname.exe                                    01.01
# Import-Module                                   00.01, 17.01, 17.02, 17.05
# Install-ADDSForest                              02.01
# Install-WindowsFeature                          01.02
# Invoke-ADSyncDiagnostics                        17.01, 17.03, 17.05
# Invoke-Command                                  19.06
# ipconfig.exe                                    03.01
# New-ADOrganizationalUnit                        05.02, 10.01
# New-ADUser                                      06.01, 10.02
# New-MgRoleManagementDirectoryRoleAssignment     18.02
# nltest.exe                                      16.02
# Out-File                                        19.10, 21.02, 21.03
# powershell.exe                                  10.05
# pwsh                                            11.06
# Read-Host                                       00.02, 00.03, 02.01, 06.01, 07.01, 10.02, 17.05, 18.02
# Remove-ADGroupMember                            10.06
# Remove-ADUser                                   15.02
# Resolve-DnsName                                 03.02, 03.03, 03.04
# runas.exe                                       10.05
# Select-Object                                   00.01, 02.02, 02.03, 02.04, 04.02, 05.01, 06.02, 06.03, 07.03, 08.01, 09.02, 09.03, 10.03, 10.04, 11.03, 12.01, 12.02, 13.02, 14.01, 14.04, 15.01, 16.04, 17.04, 18.01, 21.04
# services.msc                                    08.02
# Set-ADForest                                    04.01
# Set-ADUser                                      13.01
# Set-Clipboard                                   09.03
# Set-ExecutionPolicy                             22.03
# Set-MgGraphOption                               11.08
# Start-Service                                   19.02
# Stop-Service                                    19.03
# Test-AzureADConnectHealthConnectivity           17.06
# Test-NetConnection                              03.05
# Where-Object                                    08.03
# Write-Host                                      06.01
#endregion

# Microsoft Learn • Further reading
# https://learn.microsoft.com/en-us/entra/identity/hybrid/connect/tshoot-connect-password-hash-synchronization
# https://learn.microsoft.com/en-us/powershell/module/microsoft.graph.authentication/connect-mggraph
# https://learn.microsoft.com/en-us/powershell/module/microsoft.graph.authentication/set-mggraphoption
# https://learn.microsoft.com/en-us/powershell/module/microsoft.graph.identity.governance/new-mgrolemanagementdirectoryroleassignment
# https://learn.microsoft.com/en-us/powershell/module/microsoft.powershell.security/set-executionpolicy
# https://learn.microsoft.com/en-us/powershell/module/activedirectory/get-aduser
# https://learn.microsoft.com/en-us/powershell/module/microsoft.graph.users/get-mguser
