# clean.ps1 - Nettoyage disque Windows complet

Write-Host "LinfaBoost - Nettoyage Windows" -ForegroundColor Cyan
Write-Host "================================" -ForegroundColor Cyan

$total_freed = 0

function Get-FolderSize($path) {
    if (Test-Path $path) {
        return (Get-ChildItem $path -Recurse -ErrorAction SilentlyContinue | Measure-Object -Property Length -Sum).Sum
    }
    return 0
}

# --- DOSSIERS TEMPORAIRES ---
$temp_folders = @(
    $env:TEMP,
    $env:TMP,
    "C:\Windows\Temp",
    "C:\Windows\Prefetch",
    "$env:LOCALAPPDATA\Temp",
    "$env:LOCALAPPDATA\Microsoft\Windows\INetCache",
    "$env:LOCALAPPDATA\Microsoft\Windows\Temporary Internet Files"
)

Write-Host "`nNettoyage dossiers temporaires..."
foreach ($folder in $temp_folders) {
    if (Test-Path $folder) {
        $size = Get-FolderSize $folder
        try {
            Remove-Item "$folder\*" -Recurse -Force -ErrorAction SilentlyContinue
            $freed = [math]::Round($size / 1MB, 2)
            $total_freed += $size
            Write-Host "  [OK] $folder - ${freed}MB liberes"
        } catch {
            Write-Host "  [SKIP] $folder - acces refuse"
        }
    }
}

# --- CORBEILLE ---
Write-Host "`nVidage corbeille..."
try {
    Clear-RecycleBin -Force -ErrorAction SilentlyContinue
    Write-Host "  [OK] Corbeille videe"
} catch {}

# --- WINDOWS UPDATE CACHE ---
Write-Host "`nNettoyage cache Windows Update..."
Stop-Service -Name wuauserv -Force -ErrorAction SilentlyContinue
$wu_size = Get-FolderSize "C:\Windows\SoftwareDistribution\Download"
Remove-Item "C:\Windows\SoftwareDistribution\Download\*" -Recurse -Force -ErrorAction SilentlyContinue
Start-Service -Name wuauserv -ErrorAction SilentlyContinue
$total_freed += $wu_size
Write-Host "  [OK] Cache WU nettoye - $([math]::Round($wu_size/1MB,2))MB liberes"

# --- LOGS SYSTEME ---
Write-Host "`nNettoyage logs systeme..."
$logs = @(
    "C:\Windows\Logs",
    "C:\Windows\System32\winevt\Logs"
)
foreach ($log in $logs) {
    if (Test-Path $log) {
        $size = Get-FolderSize $log
        Remove-Item "$log\*.log" -Force -ErrorAction SilentlyContinue
        Remove-Item "$log\*.etl" -Force -ErrorAction SilentlyContinue
        $total_freed += $size
        Write-Host "  [OK] $log nettoye"
    }
}

# --- MINIATURES WINDOWS ---
Write-Host "`nNettoyage cache miniatures..."
$thumb = "$env:LOCALAPPDATA\Microsoft\Windows\Explorer"
if (Test-Path $thumb) {
    $size = Get-FolderSize $thumb
    Remove-Item "$thumb\thumbcache_*.db" -Force -ErrorAction SilentlyContinue
    $total_freed += $size
    Write-Host "  [OK] Cache miniatures nettoye"
}

# --- RAPPORT FINAL ---
$total_mb = [math]::Round($total_freed / 1MB, 2)
$total_gb = [math]::Round($total_freed / 1GB, 2)
Write-Host "`n================================"
Write-Host "NETTOYAGE TERMINE !"
Write-Host "Espace libere : ${total_mb}MB (${total_gb}GB)"
Write-Host "================================"
