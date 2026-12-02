# Public reusable version; sign in and choose subscription first.
& {
    $ErrorActionPreference = 'Stop'
    Import-Module Az.Accounts
    Import-Module Az.Resources

    $UserUPN = Read-Host 'Target organizational UPN'
    $SubscriptionId = Read-Host 'Subscription ID only'
    $VMName = 'WinServ01'
    $ResourceGroup = 'VMLab'
    $EnableEntraLogin = $true

    Set-AzContext -SubscriptionId $SubscriptionId | Out-Null
    $User = Get-AzADUser -UserPrincipalName $UserUPN
    if (-not $User.Id) { throw 'User Object ID not found.' }
    $ObjectId = $User.Id

    $VM = @(Get-AzResource -Name $VMName `
        -ResourceGroupName $ResourceGroup `
        -ResourceType 'Microsoft.Compute/virtualMachines')
    if ($VM.Count -ne 1 -or -not $VM[0].ResourceId) {
        throw 'Expected one matching VM with a resource ID.'
    }
    $VMScope = $VM[0].ResourceId
    $RGScope = $VMScope -replace '/providers/.*$', ''

    $Assignments = @(
        @{ Role = 'Virtual Machine Contributor'; Scope = $VMScope }
        @{ Role = 'Reader'; Scope = $RGScope }
    )
    if ($EnableEntraLogin) {
        $Assignments += @{
            Role = 'Virtual Machine Administrator Login'
            Scope = $VMScope
        }
    }

    foreach ($Assignment in $Assignments) {
        $Existing = Get-AzRoleAssignment -ObjectId $ObjectId `
            -Scope $Assignment.Scope | Where-Object {
                $_.RoleDefinitionName -eq $Assignment.Role -and
                $_.Scope -eq $Assignment.Scope
            }
        if ($Existing) {
            Write-Host "Already assigned: $($Assignment.Role)"
        } else {
            New-AzRoleAssignment -ObjectId $ObjectId `
                -RoleDefinitionName $Assignment.Role `
                -Scope $Assignment.Scope -ObjectType User | Out-Null
            Write-Host "Successfully assigned: $($Assignment.Role)"
        }
    }

    Get-AzRoleAssignment -ObjectId $ObjectId -Scope $VMScope |
        Format-Table DisplayName, RoleDefinitionName, Scope -Wrap
}
