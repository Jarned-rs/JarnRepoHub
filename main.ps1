param (
    [string]$path = (Get-Location).Path,
    [switch]$dirty
    )

#Finding the repos in a folder with the .git ending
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

#taking the raw git info and gets the headings 
function ConvertFrom-GitStatus {
    param(
        [string]$path,
        [string]$raw
    )
    $lines = @($raw -split "\r?\n" | Where-Object { $_ -ne "" }) 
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

#get the repos status and keeps it as text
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

#making the table 
function Show-RepoHub {
    param (
        $rows,
        $dirty
    )
    if ($dirty -eq $true) {
        $rows = @($rows | Where-Object {$_.State -eq "Dirty"})
    }
    if ($rows.Count -eq 0) {
        Write-Host "Nothing to show!"
        return
    }
    $rows | Sort-Object Repo | Format-Table
}

#running it all
$repos = @(Find-Repo -path $path)
$raws = Get-RawStatus -paths $repos
foreach ($r in $raws) {
    $rows += @(ConvertFrom-GitStatus -path $r.Path -raw $r.Raw)
}
Show-RepoHub -rows $rows -dirty $dirty