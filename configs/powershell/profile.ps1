# Useful aliases
Set-Alias ll Get-ChildItem
Set-Alias g git
Set-Alias k kubectl

# Terraform with short subcommands, like git aliases, for the flow v, p, a. `tf` or `tf ?` lists
# them; anything else goes to terraform as is. Quote a flag whose value has a dot
# ('-var-file=x.tfvars'): PowerShell splits it at the dot.
function Write-TfPlanText {
    param([string]$Plan = "tfplan")
    $txt = "$Plan.txt"
    terraform show -no-color $Plan | Set-Content -Encoding utf8 $txt
    if ($LASTEXITCODE -ne 0) { return }
    Select-String -Path $txt -Pattern '^(Plan:|No changes)' | ForEach-Object Line
    Write-Host "Wrote $((Resolve-Path $txt).Path)"
}

$TfShorthands = [ordered]@{
    i = @{ Help = "init"; Run = { terraform init @args } }
    v = @{ Help = "fmt, then validate"; Run = {
            terraform fmt -recursive
            if ($LASTEXITCODE -eq 0) { terraform validate @args }
        } }
    p = @{ Help = "plan to tfplan.txt; -bin also keeps tfplan for tf a"; Run = {
            $keepBin = $args -contains "-bin"
            $planArgs = @($args | Where-Object { $_ -notin "-bin", "-txt" })
            terraform plan -out=tfplan @planArgs
            if ($LASTEXITCODE -ne 0) { return }
            Write-TfPlanText tfplan
            if (-not $keepBin) { Remove-Item tfplan }
        } }
    a = @{ Help = "apply tfplan from tf p -bin, no prompt"; Run = {
            if (-not (Test-Path tfplan)) {
                Write-Error "No tfplan here. Run tf p -bin first."
                return
            }
            terraform apply @args tfplan
        } }
}

function tf {
    if (-not $args -or $args[0] -eq "?") {
        $TfShorthands.GetEnumerator() | ForEach-Object { "tf {0}  {1}" -f $_.Key, $_.Value.Help }
        return
    }
    $entry = $TfShorthands[$args[0]]
    if (-not $entry) {
        terraform @args
        return
    }
    $rest = @($args | Select-Object -Skip 1)
    & $entry.Run @rest
}

# Enable terminal icons when available
if (Get-Module -ListAvailable -Name Terminal-Icons) {
    Import-Module Terminal-Icons
}

$ompConfig = "C:\config.omp.json"

Invoke-Expression (& oh-my-posh init pwsh --config $ompConfig)
