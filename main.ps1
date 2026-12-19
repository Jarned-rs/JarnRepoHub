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

Find-Repo -path $path

$raw = @'
# branch.head main
# branch.upstream origin/main
# branch.ab +2 -0
1 .M N... 100644 100644 100644 abc def src/app.ps1
? notes.txt
'@

ConvertFrom-GitStatus -path "C:\code\hn-TTY" -raw $raw | Format-Table  