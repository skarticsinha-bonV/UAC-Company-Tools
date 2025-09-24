# elevatedScript.ps1

$companyToolsDir = "C:\companyTools"
$launchLogFile = Join-Path $companyToolsDir "launch_log.txt"
$tempPathFile = Join-Path $companyToolsDir "path.txt"

function Write-Log-Task {
    param([string]$Message)
    $timestamp = Get-Date -Format "yyyy-MM-dd HH:mm:ss"
    $logEntry = "[$timestamp] [TASK] $Message"
    Add-Content -Path $launchLogFile -Value $logEntry
    Write-Host $logEntry
}

Write-Log-Task "Scheduled task started."

if (Test-Path $tempPathFile -PathType Leaf) {
    try {
        $appToLaunchPath = Get-Content $tempPathFile -Raw -Encoding UTF8
        $appToLaunchPath = $appToLaunchPath.Trim()
        Write-Log-Task "Read launch path: '$appToLaunchPath'"
        Remove-Item $tempPathFile -Force
        Write-Log-Task "Deleted temp file."
    }
    catch {
        Write-Log-Task "ERROR: Problem reading or deleting temp file. $($_.Exception.Message)"
        Exit 1
    }
} else {
    Write-Log-Task "ERROR: Temp file not found. Exiting."
    Exit 1
}

if ([string]::IsNullOrWhiteSpace($appToLaunchPath)) {
    Write-Log-Task "ERROR: Launch path is empty. Exiting."
    Exit 1
}

Write-Log-Task "Launching: '$appToLaunchPath'"

try {
    $fileExtension = [System.IO.Path]::GetExtension($appToLaunchPath).ToLowerInvariant()

    if ($fileExtension -eq ".msi") {
        Write-Log-Task "Detected MSI installer. Using silent installation via msiexec."

        $arguments = "/i `"$appToLaunchPath`" /qn /norestart"

        $process = Start-Process -FilePath "msiexec.exe" -ArgumentList $arguments -Wait -PassThru -ErrorAction Stop

        $exitCode = $process.ExitCode
        Write-Log-Task "MSI installer exited with code: $exitCode"
    }
    else {
        Write-Log-Task "Non-MSI file detected. Launching normally."

        $process = Start-Process -FilePath $appToLaunchPath -Wait -PassThru -ErrorAction Stop

        $exitCode = $process.ExitCode
        Write-Log-Task "Process exited. Exit code: $exitCode"
    }
}
catch {
    Write-Log-Task "ERROR: Failed to launch. $($_.Exception.Message)"
    Exit 1
}

Write-Log-Task "Scheduled task completed."
Exit 0
