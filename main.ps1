param (
    [string]$path = (Get-Location).Path,
    [switch]$dirty,
    [switch]$fetch,
    [switch]$pull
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
    $changed = @($lines | Where-Object { $_ -notlike "#*" }).Count 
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
        [string[]]$paths,
        [switch]$fetch
    )
    $doFetch = $fetch.IsPresent
    $paths | ForEach-Object -Parallel {
        $p = $_
        if ($using:doFetch) {
            $env:GIT_TERMINAL_PROMPT = "0"
            git -C $p fetch --quiet
            if ($LASTEXITCODE -ne 0) {
                Write-Host "Fetch for $($p) failed, ahead and/or behind may be inaccurate" -ForegroundColor Yellow
            }
        }
        $output = git -C $p status --porcelain=v2 --branch
        if ($LASTEXITCODE -ne 0){
            Write-Host "Skipped $($p): git status failed" -ForegroundColor Yellow
            return
        }
        $raw = $output -join "`n"
        [PSCustomObject]@{Path = $p; Raw = $raw}
    } -ThrottleLimit 5
    Remove-Item Env:GIT_TERMINAL_PROMPT -ErrorAction SilentlyContinue
}

#making the table 
function Show-RepoHub {
    param (
        $rows,
        $dirty
    )
    $total = $rows.Count
    $dirtyCount =  @($rows | Where-Object {$_.State -eq "Dirty"}).Count
    $behindRows = @($rows | Where-Object {$_.Behind -is [int]})
    $behindRows = @($behindRows | Where-Object {$_.Behind -gt 0})
    $behindCount = $behindRows.Count
    if ($dirty -eq $true) {
        $rows = @($rows | Where-Object {$_.State -eq "Dirty"})
    }
    if ($rows.Count -eq 0) {
        Write-Host "Nothing to show!"
        return
    }
    $rows | Sort-Object Repo | Format-Table | Out-Host
    Write-Host "Total: $($total), Dirty: $($dirtyCount), Behind: $($behindCount)"
}

#error handling
if (-not (Test-Path $path -PathType Container)) {
    Write-Host "Folder not found at: $($path)" -ForegroundColor Yellow
    exit 1
}
$gitCMD = Get-Command git -ErrorAction SilentlyContinue
if ($null -eq $gitCMD) {
    Write-Host "Git is not installed or not on your PATH" -ForegroundColor Yellow
    exit 1
}

#running it all
$repos = @(Find-Repo -path $path)
$raws = Get-RawStatus -paths $repos -fetch:($fetch -or $pull)
$rows = @()
foreach ($r in $raws) {
    $rows += @(ConvertFrom-GitStatus -path $r.Path -raw $r.Raw)
}
Show-RepoHub -rows $rows -dirty $dirty

if ($pull -eq $true) {
    $canditates = @($rows | Where-Object {$_.behind -is [int]})
    $canditates = @($canditates | Where-Object {$_.behind -gt 0})
    $canditates = @($canditates | Where-Object {$_.state -eq "Clean"})
    $canditates = @($canditates | Where-Object {$_.ahead -eq 0})
    if ($canditates.Count -eq 0) {
        Write-Host "Nothing to pull"
        exit 0
    }
    Write-Host "Will update (clean, behind, nothing unpushed): "
    foreach ($c in $canditates) {
        Write-Host "  $($c.Repo) (Behind: $($c.behind))"
    }
    $answer = Read-Host "Would you like to pull these repos? (y/n)"
    if ($answer -ne "y") {
        Write-Host "Cancelled"
        exit 0
    }
    $env:GIT_TERMINAL_PROMPT = "0"
    foreach ($c in $canditates) {
        $repopath = Join-Path -Path $path -ChildPath $c.Repo
        git -C $repoPath pull --ff-only --quiet
        if ($LASTEXITCODE -eq 0) {
            Write-Host "Updated $($c.Repo)" -ForegroundColor Green
        }
        else {
            Write-Host "Could not update $($c.Repo)" -ForegroundColor Yellow
        }
    }
    Remove-Item Env:GIT_TERMINAL_PROMPT -ErrorAction SilentlyContinue
    Write-Host "Done" -ForegroundColor DarkGreen
    Write-Host "Run again without -pull to see new status" -BackgroundColor DarkBlue
}