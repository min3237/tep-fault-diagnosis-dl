$ErrorActionPreference = "Stop"

function Test-Admin {
    $identity = [Security.Principal.WindowsIdentity]::GetCurrent()
    $principal = New-Object Security.Principal.WindowsPrincipal($identity)
    return $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
}

if (-not (Test-Admin)) {
    Write-Host "This script must run as Administrator."
    Write-Host "Right-click PowerShell and choose 'Run as administrator', then run:"
    Write-Host "  C:\work\dlproject\setup_wsl_tf_gpu.ps1"
    pause
    exit 1
}

Write-Host "== Enabling WSL and VirtualMachinePlatform =="
dism.exe /online /enable-feature /featurename:Microsoft-Windows-Subsystem-Linux /all /norestart
dism.exe /online /enable-feature /featurename:VirtualMachinePlatform /all /norestart

Write-Host "== Setting WSL2 as default =="
wsl --set-default-version 2

Write-Host "== Installing Ubuntu =="
wsl --install -d Ubuntu

Write-Host ""
Write-Host "If Windows asks for a reboot, reboot first."
Write-Host "After Ubuntu opens, create the Linux username/password."
Write-Host "Then run the Linux commands in C:\work\dlproject\WSL_TF_GPU_COMMANDS.md"
pause
