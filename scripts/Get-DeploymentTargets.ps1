#Requires -Version 5.1
<#
.SYNOPSIS
    Resolves Terraform deployment targets from their config files.
.DESCRIPTION
    Reads infra/terraform/config/<environment>[-<subscription_alias>]-<region>.tfvars
    and writes a JSON array of { target, environment, region, github_environment }
    objects, which .github/workflows/terraform-deploy.yml uses as its job matrix.
    github_environment is <environment>, or <environment>-<subscription_alias>
    when the file sets an alias. Fails if a file's name doesn't match the values
    set inside it.
    See docs/specs/infra/005-config-driven-deployment and
    docs/specs/infra/006-multi-subscription-targets.
.PARAMETER Target
    Target to resolve, e.g. "dev-eastus2". Omit to resolve every config file.
.PARAMETER ConfigDirectory
    Folder that holds the config files. Defaults to infra/terraform/config.
.EXAMPLE
    ./scripts/Get-DeploymentTargets.ps1 -Target dev-eastus2
#>

[CmdletBinding()]
param(
    [string]$Target,

    [string]$ConfigDirectory = (Join-Path $PSScriptRoot "../infra/terraform/config")
)

$ErrorActionPreference = "Stop"

# Only matches unindented lines, so a key of the same name inside the tags map
# isn't picked up. "terraform fmt -check" enforces that indentation in CI.
function Get-ConfigValue {
    param(
        [System.IO.FileInfo]$File,
        [string]$Name,
        [switch]$Optional
    )

    $values = @(Get-Content -LiteralPath $File.FullName | ForEach-Object {
            if ($_ -cmatch "^$Name\s*=\s*`"([^`"]*)`"\s*((#|//).*)?$") { $Matches[1] }
        })
    if ($Optional -and $values.Count -eq 0) {
        return $null
    }
    if ($values.Count -ne 1) {
        throw "$($File.Name): expected exactly one top-level line like $Name = `"...`", found $($values.Count)."
    }

    return $values[0]
}

$files = @(Get-ChildItem -LiteralPath $ConfigDirectory -Filter "*.tfvars" -File | Sort-Object Name)
if ($files.Count -eq 0) {
    throw "No .tfvars config files found in $ConfigDirectory."
}

if ($PSBoundParameters.ContainsKey("Target")) {
    $validTargets = $files.BaseName -join ", "
    if ($Target -cnotmatch "^[a-z0-9]+(-[a-z0-9]+){1,2}\z") {
        throw "Invalid target '$Target'. Expected <environment>-<region> or <environment>-<subscription_alias>-<region>. Valid targets: $validTargets."
    }

    $files = @($files | Where-Object { $_.BaseName -ceq $Target })
    if ($files.Count -eq 0) {
        throw "No config file for target '$Target'. Valid targets: $validTargets."
    }
}

$targets = @(foreach ($file in $files) {
        $environment = Get-ConfigValue -File $file -Name "environment"
        $region = Get-ConfigValue -File $file -Name "region"
        $alias = Get-ConfigValue -File $file -Name "subscription_alias" -Optional
        if ($null -ne $alias -and $alias -cnotmatch "^[a-z0-9]+\z") {
            throw "$($file.Name): subscription_alias '$alias' must be lowercase alphanumeric."
        }

        $githubEnvironment = if ($null -ne $alias) { "$environment-$alias" } else { $environment }
        $expectedName = "$githubEnvironment-$region.tfvars"
        if ($file.Name -cne $expectedName) {
            throw "$($file.Name): the file sets environment '$environment', region '$region' and subscription_alias '$alias', so it must be named $expectedName."
        }

        [ordered]@{
            target             = $file.BaseName
            environment        = $environment
            region             = $region
            github_environment = $githubEnvironment
        }
    })

# -InputObject keeps a single target as a one-element array.
ConvertTo-Json -InputObject $targets -Compress
