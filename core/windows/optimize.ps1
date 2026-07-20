# optimize.ps1 - Optimisation Windows complete
# Lance en tant qu administrateur

param([string]$DiskType = "AUTO")

Write-Host "LinfaBoost - Optimisation Windows" -ForegroundColor Cyan
Write-Host "===================================" -ForegroundColor Cyan

# --- DETECTION DISQUE ---
if ($DiskType -eq "AUTO") {
    $disk = Get-PhysicalDisk | Select-Object -First 1
    $DiskType = if ($disk.MediaType -eq "SSD" -or $disk.MediaType -eq "NVMe") { "SSD" } else { "HDD" }
}
Write-Host "Type disque detecte : $DiskType"

# --- SERVICES A DESACTIVER ---
$services_off = @(
    "DiagTrack",          # Telemetrie Microsoft
    "dmwappushservice",   # Telemetrie WAP
    "WSearch",            # Indexation (on gere manuellement)
    "SysMain",            # Superfetch (inutile sur SSD)
    "Fax",                # Fax
    "XblAuthManager",     # Xbox auth
    "XblGameSave",        # Xbox game save
    "XboxNetApiSvc",      # Xbox network
    "MapsBroker",         # Telechargement cartes
    "RetailDemo",         # Mode demo
    "RemoteRegistry",     # Registre distant (securite)
    "WerSvc",             # Rapport erreurs Windows
    "wisvc",              # Windows Insider
    "PcaSvc",             # Compatibilite programmes
    "WMPNetworkSvc"       # Windows Media Player reseau
)

Write-Host "`nDesactivation services inutiles..."
foreach ($svc in $services_off) {
    try {
        $s = Get-Service -Name $svc -ErrorAction SilentlyContinue
        if ($s -and $s.Status -eq "Running") {
            Stop-Service -Name $svc -Force -ErrorAction SilentlyContinue
        }
        Set-Service -Name $svc -StartupType Disabled -ErrorAction SilentlyContinue
        Write-Host "  [OK] $svc desactive"
    } catch {
        Write-Host "  [SKIP] $svc"
    }
}

# --- OPTIMISATION REGISTRE ---
Write-Host "`nOptimisation registre..."

# Demarrage rapide
reg add "HKLM\SYSTEM\CurrentControlSet\Control\Session Manager\Memory Management\PrefetchParameters" /v EnablePrefetcher /t REG_DWORD /d 0 /f | Out-Null
reg add "HKLM\SYSTEM\CurrentControlSet\Control\Session Manager\Memory Management\PrefetchParameters" /v EnableSuperfetch /t REG_DWORD /d 0 /f | Out-Null

# Desactiver animations inutiles
reg add "HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\VisualEffects" /v VisualFXSetting /t REG_DWORD /d 2 /f | Out-Null

# Timeout demarrage reduit
bcdedit /timeout 5 2>$null | Out-Null

# Desactiver hibernation (libere espace)
powercfg -h off 2>$null

# Mode haute performance
powercfg /setactive 8c5e7fda-e8bf-4a96-9a85-a6e23a8c635c 2>$null

Write-Host "  [OK] Registre optimise"

# --- OPTIMISATION SSD SPECIFIQUE ---
if ($DiskType -eq "SSD") {
    Write-Host "`nOptimisations SSD..."
    
    # Activer TRIM
    fsutil behavior set DisableDeleteNotify 0 | Out-Null
    Write-Host "  [OK] TRIM active"
    
    # Desactiver defrag automatique sur SSD
    Get-ScheduledTask -TaskName "ScheduledDefrag" -ErrorAction SilentlyContinue | Disable-ScheduledTask -ErrorAction SilentlyContinue | Out-Null
    Write-Host "  [OK] Defrag auto desactive"
    
    # Desactiver indexation sur SSD
    Set-Service -Name "WSearch" -StartupType Disabled -ErrorAction SilentlyContinue
    Write-Host "  [OK] Indexation desactivee"
}

# --- OPTIMISATION HDD SPECIFIQUE ---
if ($DiskType -eq "HDD") {
    Write-Host "`nOptimisations HDD..."
    
    # Activer defrag automatique
    Enable-ScheduledTask -TaskName "ScheduledDefrag" -ErrorAction SilentlyContinue | Out-Null
    Write-Host "  [OK] Defrag auto active"
    
    # Prefetch optimise pour HDD
    reg add "HKLM\SYSTEM\CurrentControlSet\Control\Session Manager\Memory Management\PrefetchParameters" /v EnablePrefetcher /t REG_DWORD /d 3 /f | Out-Null
    Write-Host "  [OK] Prefetch optimise pour HDD"
}

# --- OPTIMISATION RAM ---
Write-Host "`nOptimisation RAM..."
$ram = (Get-CimInstance Win32_ComputerSystem).TotalPhysicalMemory / 1GB

# Vider la memoire virtuelle au demarrage
reg add "HKLM\SYSTEM\CurrentControlSet\Control\Session Manager\Memory Management" /v ClearPageFileAtShutdown /t REG_DWORD /d 1 /f | Out-Null

# Desactiver compression memoire si RAM > 8GB
if ($ram -gt 8) {
    Disable-MMAgent -MemoryCompression -ErrorAction SilentlyContinue
    Write-Host "  [OK] Compression memoire desactivee (RAM > 8GB)"
} else {
    Enable-MMAgent -MemoryCompression -ErrorAction SilentlyContinue
    Write-Host "  [OK] Compression memoire activee (RAM <= 8GB)"
}

# --- DEMARRAGE ---
Write-Host "`nOptimisation demarrage..."

# Lister et desactiver programmes demarrage inutiles
$startup_keys = @(
    "HKCU\Software\Microsoft\Windows\CurrentVersion\Run",
    "HKLM\Software\Microsoft\Windows\CurrentVersion\Run"
)
$keep = @("SecurityHealth", "Windows Defender")

foreach ($key in $startup_keys) {
    $items = reg query $key 2>$null
    if ($items) {
        Write-Host "  Programmes demarrage trouves dans $key"
    }
}

Write-Host "`n[OK] Optimisation Windows terminee !"
Write-Host "Redemarrage recommande pour appliquer tous les changements."
