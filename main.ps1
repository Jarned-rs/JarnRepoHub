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

Find-Repo -path $path