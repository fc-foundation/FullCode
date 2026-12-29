#Requires -Version 5.1
<#
.SYNOPSIS
    Resolves Terraform deployment targets from their config files.
.DESCRIPTION
    Reads infra/terraform/config/<environment>-<region>.tfvars and writes a JSON
    array of { target, environment, region } objects, which
    .github/workflows/terraform-deploy.yml uses as its job matrix. Fails if a
    file's name doesn't match the environment and region set inside it.
    See docs/specs/infra/005-config-driven-deployment.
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
        [string]$Name
    )

    $values = @(Get-Content -LiteralPath $File.FullName | ForEach-Object {
            if ($_ -cmatch "^$Name\s*=\s*`"([^`"]*)`"\s*((#|//).*)?$") { $Matches[1] }
        })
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
    if ($Target -cnotmatch "^[a-z0-9]+-[a-z0-9]+\z") {
        throw "Invalid target '$Target'. Expected <environment>-<region>. Valid targets: $validTargets."
    }

    $files = @($files | Where-Object { $_.BaseName -ceq $Target })
    if ($files.Count -eq 0) {
        throw "No config file for target '$Target'. Valid targets: $validTargets."
    }
}

$targets = @(foreach ($file in $files) {
        $environment = Get-ConfigValue -File $file -Name "environment"
        $region = Get-ConfigValue -File $file -Name "region"

        $expectedName = "$environment-$region.tfvars"
        if ($file.Name -cne $expectedName) {
            throw "$($file.Name): the file sets environment '$environment' and region '$region', so it must be named $expectedName."
        }

        [ordered]@{
            target      = $file.BaseName
            environment = $environment
            region      = $region
        }
    })

# -InputObject keeps a single target as a one-element array.
ConvertTo-Json -InputObject $targets -Compress
