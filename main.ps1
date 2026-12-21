param (
    [string]$path = (Get-Location).Path
    )

function Find-Repo {
    param (
        [string]$path
    )
    $folders = Get-ChildItem -Path $path -Directory
    foreach ($folder in $folders) {
        $gitpath = Join-Path $Folder.FullName ".git"
        if (Test-Path $gitpath) {
            $folder.FullName
        }
    }
}

function ConvertFrom-GitStatus {
    param(
        [string]$path,
        [string]$raw
    )
    $lines = @($raw -split "\r?\n" | Where-Object { $_ -ne "" })   # FIXED: backslashes, empty lines dropped
    $headLine = $lines | Where-Object {$_ -like "# branch.head*"}
    $branch = ($headLine -split " ")[2]
    $abLine = $lines | Where-Object {$_ -like "# branch.ab*"}

    if ($null -eq $abLine) {
        $ahead = "-"
        $behind = "-"
    }
    else {
        $parts = $abLine -split " "
        $ahead = [int]($parts[2].TrimStart("+"))
        $behind = [int]($parts[3].TrimStart("-"))
    }
    $changed = @($lines | Where-Object { $_ -notlike "#*" }).Count   # FIXED: input piped in, $_ used
    if ($changed -gt 0) {
        $state = "Dirty"
    }
    else {
        $state = "Clean"
    }
    $name = Split-Path $path -Leaf
    return [PSCustomObject]@{ Repo = $name; Branch = $branch; State = $state; Ahead = $ahead; Behind = $behind; Changed = $changed}
}

function Get-RawStatus {
    param (
        [string[]]$paths
    )
    foreach ($p in $paths) {
        $output = git -C $p status --porcelain=v2 --branch
        $raw = $output -join "`n"
        [PSCustomObject]@{Path = $p; Raw = $raw}
    }
}

$repos = @( Find-Repo -path $path )
$results = Get-RawStatus -Paths $repos
    foreach ($r in $results) {
    ConvertFrom-GitStatus -path $r.Path -raw $r.Raw | Format-Table
}