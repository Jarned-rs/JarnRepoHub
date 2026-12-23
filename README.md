# JarnRepoHub
A simple powershell script to show basic information about your git repos in a folder

## Why I built it?
- This project was meant to be a small weekend project.
- It was also a good intro to git functions within powershell.

## Features
- Finds all repos one level inside a folder
- One clean table with clean/dirty, ahead, behind
- -Path to pick the folder
- -Dirty only shows repos with changes
- -Fetch refreshed ahead/behind from Github first in parallel
- -Pull updates repos that are clean
- Error handling

## Requirements
- Powershell 7 preferred
- Windows has been tested (not sure about other OS's!)
- This execution policy "Set-ExecutionPolicy RemoteSigned -Scope CurrentUser"
- Git installed

## Install and Run
Run this command: 
```Powershell
Invoke-WebRequest -Uri "https://raw.githubusercontent.com/Jarned-rs/JarnRepoHub/refs/heads/main/main.ps1" -OutFile hn.ps1
```
or
```Powershell
curl.exe -L -o hn.ps1 https://raw.githubusercontent.com/Jarned-rs/JarnRepoHub/refs/heads/main/main.ps1
```
Then run ./main.ps1 -path (with your projects folder path here)

## Photo
<img width="370" height="162" alt="Screenshot 2026-12-23 at 19 58 01" src="https://github.com/user-attachments/assets/6f50402b-c712-4b55-a810-994a8f169ff4" />
