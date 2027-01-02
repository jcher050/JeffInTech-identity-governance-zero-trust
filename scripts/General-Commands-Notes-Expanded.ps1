return
# EXPLANATION: I copy one command at a time. This stops the whole file from running.



hostname
# EXPLANATION: Checks which server I'm on.



Install-WindowsFeature AD-Domain-Services `
    -IncludeManagementTools
# EXPLANATION: Installs Active Directory Domain Services and the management tools.



Get-WindowsFeature AD-Domain-Services
# EXPLANATION: Checks if AD DS is installed.



Install-ADDSForest `
    -DomainName "corp.example.com" `
    -DomainNetbiosName "EXAMPLE" `
    -InstallDns
# EXPLANATION: Creates the first domain in a new forest, installs DNS and restarts the server.



Get-ADForest
# EXPLANATION: Shows the forest name, forest mode and UPN suffixes.



Get-ADDomain
# EXPLANATION: Shows the domain information and the paths to the default containers.



Get-ADDomainController
# EXPLANATION: Checks which domain controller I'm connected to and if it's a global catalog.



dcdiag
# EXPLANATION: Runs the domain controller health checks. DFSREvent and SystemLog failed in my lab.



Resolve-DnsName corp.example.com
# EXPLANATION: Checks if my domain resolves to the right IP address.



Resolve-DnsName `
    -Type SRV `
    "_ldap._tcp.dc._msdcs.corp.example.com"
# EXPLANATION: Shows which domain controller and port a computer can use for LDAP.



Resolve-DnsName login.microsoftonline.com
# EXPLANATION: Checks if my server can resolve the Microsoft sign-in address.



Set-ADForest `
    -Identity "corp.example.com" `
    -UPNSuffixes @{Add="example.com"}
# EXPLANATION: Adds example.com as a sign-in option for my AD users.



Get-ADForest |
    Select-Object -ExpandProperty UPNSuffixes
# EXPLANATION: Checks if the new UPN suffix was added.



Import-Module ActiveDirectory
# EXPLANATION: Loads the Active Directory commands in PowerShell.



$DomainDN = (Get-ADDomain).DistinguishedName
$ParentOU = "OU=JeffInTech,$DomainDN"
$OUs = @(
    "Users"
    "CloudSync"
    "LegacySync"
    "Servers"
)

foreach ($OU in $OUs) {
    New-ADOrganizationalUnit `
        -Name $OU `
        -Path $ParentOU
}
# EXPLANATION: Creates the four OUs under my existing JeffInTech OU.



$ParentOU = "OU=JeffInTech,$((Get-ADDomain).DistinguishedName)"
Get-ADOrganizationalUnit `
    -Filter * `
    -SearchBase $ParentOU |
    Select-Object Name,DistinguishedName
# EXPLANATION: Lists my OUs and their full paths so I can copy the right one into Cloud Sync.



Import-Module ActiveDirectory

$BaseOU = "OU=JeffInTech,$((Get-ADDomain).DistinguishedName)"

$Users = @(
    @{
        Name = "CloudSyncUser02"
        OU = "CloudSync"
        Department = "IT"
    }
    @{
        Name = "CloudSyncUser03"
        OU = "CloudSync"
        Department = "HR"
    }
    @{
        Name = "LegacySyncUser01"
        OU = "LegacySync"
        Department = "Sales"
    }
    @{
        Name = "LegacySyncUser02"
        OU = "LegacySync"
        Department = "Finance"
    }
    @{
        Name = "LegacySyncUser03"
        OU = "LegacySync"
        Department = "IT"
    }
    @{
        Name = "LocalOnlyUser01"
        OU = "Users"
        Department = "IT"
    }
)

foreach ($User in $Users) {
    $Existing = Get-ADUser `
        -Filter "SamAccountName -eq '$($User.Name)'" -ErrorAction Stop

    if ($Existing) {
        Write-Host "[EXISTS] $($User.Name)"
        continue
    }

    $Password = Read-Host `
        "Enter password for $($User.Name)" `
        -AsSecureString

    $Parameters = @{
        Name = $User.Name
        DisplayName = $User.Name
        SamAccountName = $User.Name
        UserPrincipalName = "$($User.Name.ToLower())@example.com"
        Path = "OU=$($User.OU),$BaseOU"
        Department = $User.Department
        Company = "JeffInTech"
        AccountPassword = $Password
        Enabled = $true
    }

    New-ADUser @Parameters -ErrorAction Stop
    Write-Host "[CREATED] $($User.Name)"
}
# EXPLANATION: I already had CloudSyncUser01, so I used this to create the other six users and skip duplicates.



$BaseOU = "OU=JeffInTech,$((Get-ADDomain).DistinguishedName)"
Get-ADUser `
    -Filter * `
    -SearchBase $BaseOU `
    -Properties Department,UserPrincipalName |
    Select-Object Name,UserPrincipalName,Department,Enabled |
    Format-Table
# EXPLANATION: Shows all seven test users, their sign-in names, departments and account status.



Get-ADUser -Filter * -SearchBase "OU=CloudSync,OU=JeffInTech,$((Get-ADDomain).DistinguishedName)" |
    Select-Object Name,Enabled,DistinguishedName
# EXPLANATION: Lists just the accounts in the CloudSync OU.



ipconfig /all
# EXPLANATION: Shows the IP address, gateway and DNS servers on my Cloud Sync server.



Test-NetConnection DC01.corp.example.com -Port 389
# EXPLANATION: Checks if the Cloud Sync server can reach the domain controller over LDAP.



Test-NetConnection login.microsoftonline.com -Port 443
# EXPLANATION: Checks if the server can reach Microsoft's sign-in page over port 443.



Add-Computer `
    -DomainName "corp.example.com" `
    -Credential (Get-Credential) `
    -Restart
# EXPLANATION: Joins my second server to the domain and restarts it.



Get-CimInstance Win32_ComputerSystem |
    Select-Object Name,Domain,PartOfDomain
# EXPLANATION: I check for PartOfDomain = True after the server restarts.



Get-KdsRootKey
# EXPLANATION: Checks if a KDS root key exists for the managed service account. Keep the output private.



services.msc
# EXPLANATION: Opens Windows Services so I can check the provisioning agent.



Get-Service |
    Where-Object {
        $_.DisplayName -like "*Provisioning Agent*" -or
        $_.DisplayName -like "*Agent Updater*"
    } |
    Format-Table Name,DisplayName,Status
# EXPLANATION: Checks if the provisioning agent and its updater are both running.



Get-ADUser -Identity "CloudSyncUser01" |
    Format-List Name,SamAccountName,UserPrincipalName,DistinguishedName,Enabled
# EXPLANATION: This is where I noticed the space in CloudSync User01.



Get-ADUser -Identity "CloudSyncUser01" |
    Select-Object -ExpandProperty DistinguishedName
# EXPLANATION: Returns the user's full AD path without the column heading.



Get-ADUser -Identity "CloudSyncUser01" |
    Select-Object -ExpandProperty DistinguishedName |
    Set-Clipboard
# EXPLANATION: Copies the exact path I used in Provision on demand after getting ResourceNotFound.



New-ADOrganizationalUnit `
    -Name "PrivilegedAccounts" `
    -Path "OU=JeffInTech,DC=corp,DC=example,DC=com" `
    -ProtectedFromAccidentalDeletion $true
# EXPLANATION: Creates a separate OU for my admin accounts outside the CloudSync OU.



$Password = Read-Host "Enter password" -AsSecureString

New-ADUser `
    -Name "Lab Admin - AD Administrator" `
    -GivenName "Lab" `
    -Surname "Admin" `
    -SamAccountName "ADM-Lab" `
    -UserPrincipalName "ADM-Lab@example.com" `
    -Path "OU=PrivilegedAccounts,OU=JeffInTech,DC=corp,DC=example,DC=com" `
    -Description "Dedicated on-premises AD administrative account" `
    -AccountPassword $Password `
    -Enabled $true
# EXPLANATION: Creates my separate AD account. I still have to assign the admin permissions.



Get-ADGroupMember "Domain Admins" -Recursive |
    Select-Object Name,SamAccountName
# EXPLANATION: Checks who has Domain Admin access, including users in nested groups.



Add-ADGroupMember -Identity "Domain Admins" -Members "ADM-Lab"
# EXPLANATION: Gives the dedicated lab account full Domain Admin access.



Get-ADGroupMember "Domain Admins" |
    Select-Object Name,SamAccountName
# EXPLANATION: Lists the direct members so I can verify who I added or removed.



runas /user:EXAMPLE\ADM-Lab powershell.exe
# EXPLANATION: Opens a separate PowerShell window with my new admin account.



Remove-ADGroupMember -Identity "Domain Admins" -Members "CloudSyncUser01"
# EXPLANATION: Removes the test user from Domain Admins after I verified my new admin account.



Get-Command Connect-MgGraph,Get-MgContext,Get-MgUser,Disconnect-MgGraph
# EXPLANATION: Checks if the Graph commands I need are available.



Connect-MgGraph -Scopes "Organization.Read.All","Group.ReadWrite.All","User.ReadWrite.All" -TenantId "example.onmicrosoft.com"
# EXPLANATION: Requests access to read organization details and manage users and groups.



$TenantId = "example.onmicrosoft.com"

$Scopes = @(
    "User.Read.All"
    "User.ReadWrite.All"
    "User-LifeCycleInfo.ReadWrite.All"
    "Group.ReadWrite.All"
)

Connect-MgGraph `
    -TenantId $TenantId `
    -Scopes $Scopes `
    -ContextScope Process `
    -UseDeviceCode
# EXPLANATION: Signs me into Graph with a device code for user, group and lifecycle changes.



Connect-MgGraph -Scopes "User.Read.All"
# EXPLANATION: Requests read access to users so I can check which accounts synced.



sudo pwsh
# EXPLANATION: Opens PowerShell as root on my Mac. I don't need this for Graph access.



exit
# EXPLANATION: Closes the current PowerShell session.



Set-MgGraphOption -DisableLoginByWAM $true
# EXPLANATION: Turns off the Windows sign-in broker for Graph. This setting doesn't apply to my Mac.



Disconnect-MgGraph
# EXPLANATION: Signs me out of the current Graph session.



Connect-MgGraph -TenantId "example.onmicrosoft.com" -Scopes "User.Read.All" -ContextScope Process -UseDeviceCode
# EXPLANATION: This is how I signed back into the right tenant after getting the 403 error.



Get-MgContext | Select-Object Account,TenantId,Scopes
# EXPLANATION: Shows which account and tenant I'm using and what permissions I have.



Get-MgUser `
    -Filter "startswith(userPrincipalName,'cloudsyncuser')" `
    -All `
    -Property DisplayName,UserPrincipalName,Department,OnPremisesSyncEnabled,OnPremisesLastSyncDateTime |
    Select-Object DisplayName,UserPrincipalName,Department,OnPremisesSyncEnabled,OnPremisesLastSyncDateTime |
    Format-Table -AutoSize
# EXPLANATION: Shows my three Cloud Sync users, their departments and the last time each account synced.



Get-MgUser -Filter "startswith(userPrincipalName,'legacysyncuser')" -All `
    -Property DisplayName,UserPrincipalName,OnPremisesSyncEnabled |
    Select-Object DisplayName,UserPrincipalName,OnPremisesSyncEnabled
# EXPLANATION: Checks if any of my LegacySync users show up in Entra.



Get-MgUser -Filter "startswith(userPrincipalName,'localonlyuser')" -All `
    -Property DisplayName,UserPrincipalName,OnPremisesSyncEnabled |
    Select-Object DisplayName,UserPrincipalName,OnPremisesSyncEnabled
# EXPLANATION: Checks if my local-only test account shows up in Entra.



Set-ADUser -Identity "CloudSyncUser01" `
    -Department "Sales" `
    -Title "Sales Analyst"
# EXPLANATION: Changes the first user's department from Finance to Sales and updates the job title.



Get-MgUser -UserId "cloudsyncuser01@example.com" `
    -Property DisplayName,Department,JobTitle,OnPremisesLastSyncDateTime |
    Select-Object DisplayName,Department,JobTitle,OnPremisesLastSyncDateTime
# EXPLANATION: Checks if the new department and job title made it over to Entra.



Get-MgUser `
    -UserId "cloudsyncuser02@example.com" `
    -Property DisplayName,AccountEnabled |
    Select-Object DisplayName,AccountEnabled
# EXPLANATION: I ran this before and after each change to see AccountEnabled go from True to False and back to True.



Disable-ADAccount -Identity "CloudSyncUser02"
# EXPLANATION: Disables the second test account in AD.



Enable-ADAccount -Identity "CloudSyncUser02"
# EXPLANATION: Enables the account again after I confirmed it was disabled in Entra.



Get-ADUser "CloudSyncUser02"
# EXPLANATION: Checks if the account is enabled in AD.



Get-ADUser "CloudSyncUser03"
# EXPLANATION: I ran this before and after deleting the third test user to verify the removal in AD.



Remove-ADUser -Identity "CloudSyncUser03"
# EXPLANATION: Deletes the third test user from AD. The deletion can also sync to Entra.



Get-ItemProperty `
    "HKLM:\SYSTEM\CurrentControlSet\Control\SecurityProviders\SCHANNEL\Protocols\TLS 1.2\Client" `
    -ErrorAction SilentlyContinue
# EXPLANATION: Checks the TLS 1.2 client setting. Both of my servers showed Enabled = 1.



nltest /dsgetdc:corp.example.com
# EXPLANATION: Checks if the server can find a domain controller.



Get-Service VaultSvc
# EXPLANATION: Checks if Windows Credential Manager is running.



Get-KdsRootKey | Select-Object IsFormatValid,EffectiveTime
# EXPLANATION: Shows when the KDS key takes effect and whether its format is valid without printing the key.



eventvwr.msc
# EXPLANATION: Opens Event Viewer so I can check the logs around the time the error happened.



Import-Module ADSync
# EXPLANATION: Loads the Entra Connect Sync commands on the Connect Sync server.



Import-Module ADSyncDiagnostics
# EXPLANATION: Loads the password sync diagnostics for Entra Connect Sync.



Import-Module "C:\Program Files\Microsoft Azure Active Directory Connect\Tools\ADSyncDiagnostics.psm1"
# EXPLANATION: Loads the same module by its file path if PowerShell can't find it by name.



Get-Command Invoke-ADSyncDiagnostics -Syntax
# EXPLANATION: Shows which parameters my installed version accepts.



Invoke-ADSyncDiagnostics -PasswordSync
# EXPLANATION: Checks for password hash sync issues affecting multiple users.



Get-ADSyncConnector | Select-Object Name,Type
# EXPLANATION: Lists my connectors so I can copy the exact AD connector name.



Import-Module ActiveDirectory
Import-Module "C:\Program Files\Microsoft Azure Active Directory Connect\Tools\ADSyncDiagnostics.psm1"

$ADConnector = "corp.example.com"
$UserDN = (Get-ADUser -Identity "LegacySyncUser01").DistinguishedName

Invoke-ADSyncDiagnostics -PasswordSync -ADConnectorName $ADConnector -DistinguishedName $UserDN
# EXPLANATION: Checks password hash sync for one user on the specified Entra Connect Sync connector.



Get-Command Test-AzureADConnectHealthConnectivity -Syntax
# EXPLANATION: Shows the options available for the installed Connect Health agent.



Test-AzureADConnectHealthConnectivity
# EXPLANATION: Tests the server's connection to the Connect Health monitoring service.



Connect-MgGraph -Scopes "RoleManagement.ReadWrite.Directory"
# EXPLANATION: Requests permission to manage Entra directory role assignments.



$RoleDefinitionId = Read-Host "Enter role definition ID"
$PrincipalId = Read-Host "Enter user or group object ID"

New-MgRoleManagementDirectoryRoleAssignment `
    -DirectoryScopeId "/" `
    -RoleDefinitionId $RoleDefinitionId `
    -PrincipalId $PrincipalId `
    -WhatIf
# EXPLANATION: Previews a role assignment for the entire tenant because the scope is "/".



Get-Service
# EXPLANATION: Lists all services on the local computer along with their statuses.



Get-Service -Name WinRM
# EXPLANATION: Checks if Windows Remote Management is running.



Start-Service -Name WinRM
# EXPLANATION: Starts the Windows Remote Management service.



Stop-Service -Name WinRM
# EXPLANATION: Stops WinRM and can disconnect a remote session.



$ComputerName = "CLIENT10"
# EXPLANATION: Stores the name CLIENT10 in the variable $ComputerName.



Get-Service -ComputerName CLIENT10
# EXPLANATION: Lists the services on CLIENT10 using Windows PowerShell 5.1.



Invoke-Command -ComputerName CLIENT10 -ScriptBlock { Get-Service }
# EXPLANATION: Runs Get-Service on CLIENT10 using PowerShell remoting.



Enter-PSSession -ComputerName CLIENT10
# EXPLANATION: Starts an interactive PowerShell session on CLIENT10.



Exit-PSSession
# EXPLANATION: Ends the remote session and takes me back to my computer.



Get-Process
# EXPLANATION: Displays a list of all currently running processes on the local machine.



Get-Process -ComputerName CLIENT10,CLIENT11,CLIENT12 | Out-File C:\clientprocesses.txt -NoClobber
# EXPLANATION: Saves the running processes from three computers to a text file using Windows PowerShell 5.1.



Get-Command
# EXPLANATION: Lists the commands available in PowerShell.



Get-Command -Verb Get
# EXPLANATION: Shows commands that use the verb Get.



Get-Command -Noun Net
# EXPLANATION: Finds commands whose noun is exactly Net.



Get-Command -Noun Net*
# EXPLANATION: Finds commands with nouns starting with Net, like Get-NetIPConfiguration.



Get-Command -Noun *Net
# EXPLANATION: Finds commands with nouns ending in Net.



Get-Command -Noun *Net*
# EXPLANATION: Finds commands with Net anywhere in the noun.



Get-Command -Verb Remove -Noun *Net*
# EXPLANATION: Lists Remove commands with Net in the noun without removing anything.



Get-Help Get-EventLog
# EXPLANATION: Shows the help page for Get-EventLog in Windows PowerShell 5.1.



Get-Help Get-ADUser -Examples
# EXPLANATION: Shows examples of how to look up AD users.



Get-Command Get-MgUser -Syntax
# EXPLANATION: Shows the different ways I can use Get-MgUser.



Get-EventLog -LogName Security -Newest 10
# EXPLANATION: Retrieves the 10 most recent Security log entries in Windows PowerShell 5.1.



Get-EventLog -LogName Security -Newest 10 | Format-List
# EXPLANATION: Shows the same 10 entries in a list so they're easier to read.



Get-EventLog -LogName Security -Newest 10 | Format-List | Out-File C:\security_log.txt -NoClobber
# EXPLANATION: Saves the 10 most recent Security log entries to a text file.



Get-EventLog -LogName Security -ComputerName CLIENT10 -Newest 10 | Format-List | Out-File C:\remote_security_log.txt -NoClobber
# EXPLANATION: Gets the last 10 Security events from CLIENT10 and saves them on my computer.



Get-WinEvent -LogName Security -MaxEvents 10 |
    Select-Object TimeCreated,Id,ProviderName,Message
# EXPLANATION: Shows the last 10 Security events with the date, event ID, source and message.



$num1 = 1
# EXPLANATION: Assigns the value 1 to the variable $num1.



$num2 = 2
# EXPLANATION: Assigns the value 2 to the variable $num2.



$num1 + $num2
# EXPLANATION: Adds the two variables and returns 3.



Get-ExecutionPolicy
# EXPLANATION: Displays the current PowerShell execution policy.



Get-ExecutionPolicy -List
# EXPLANATION: Shows the execution policy set at each scope.



Set-ExecutionPolicy -ExecutionPolicy Bypass -Scope Process
# EXPLANATION: Requests Bypass for the current PowerShell session only.
