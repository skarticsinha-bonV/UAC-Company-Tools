# launch.ps1
param(
    [string]$FilePath
)

# --- Configuration ---
$companyToolsDir = "C:\companyTools"
$whiteListFile = Join-Path $companyToolsDir "whiteListedApps.txt"
$launchLogFile = Join-Path $companyToolsDir "launch_log.txt"
$tempPathFile = Join-Path $companyToolsDir "path.txt"
$scheduledTaskName = "runElevated"  # Ensure Task Scheduler task name is EXACTLY this

# --- Helper Function ---
function Write-Log {
    param([string]$Message)
    $timestamp = Get-Date -Format "yyyy-MM-dd HH:mm:ss"
    $logEntry = "[$timestamp] $Message"
    Add-Content -Path $launchLogFile -Value $logEntry
    Write-Host $logEntry
}

# --- Main Logic ---
$FilePath = $FilePath.Trim()

Write-Log "--------------------------------------------------"
Write-Log "Script started for file: '$FilePath'"

if (-not (Test-Path $FilePath -PathType Leaf)) {
    Write-Log "ERROR: File '$FilePath' not found."
    Exit 1
}

if (-not (Test-Path $whiteListFile -PathType Leaf)) {
    Write-Log "ERROR: Whitelist file missing."
    Exit 1
}

$installerName = Split-Path $FilePath -Leaf
Write-Log "Checking installer: '$installerName'"

try {
    $whiteListedPatterns = Get-Content $whiteListFile | Where-Object { $_ -and -not $_.StartsWith("#") }
}
catch {
    Write-Log "ERROR: Failed to read whitelist. $($_.Exception.Message)"
    Exit 1
}

$matchFound = $whiteListedPatterns | Where-Object { $installerName -like "*$_*" }

if (-not $matchFound) {
    Write-Log "INFO: '$installerName' is not whitelisted. Aborting."
    Exit 0
}

Write-Log "INFO: '$installerName' is whitelisted."

# Save installer path to temp file
try {
    $FilePath | Out-File -FilePath $tempPathFile -Encoding UTF8 -Force
    Write-Log "Saved path to '$tempPathFile'."
}
catch {
    Write-Log "ERROR: Failed to write temp file. $($_.Exception.Message)"
    Exit 1
}

# Trigger scheduled task using schtasks.exe
Write-Log "INFO: Attempting to trigger task '$scheduledTaskName' using schtasks.exe."

$triggerResult = schtasks.exe /Run /TN $scheduledTaskName 2>&1

if ($LASTEXITCODE -eq 0) {
    Write-Log "SUCCESS: Task '$scheduledTaskName' triggered successfully."
} else {
    Write-Log "ERROR: Failed to trigger task '$scheduledTaskName'. Details: $triggerResult"
    Exit 1
}

Write-Log "Script completed successfully."
Exit 0
