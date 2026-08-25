<#
.SYNOPSIS
    Archives the entire CalServices Mobile project into a zip file.

.DESCRIPTION
    Creates a zip archive of the CalServices Mobile project.
    By default, it excludes transient build caches (such as build/, .dart_tool/, .gradle/, .idea/, .git/)
    to produce a clean, compact, and fast archive without path length issues.
    Use -IncludeBuildArtifacts to include literally everything.

.PARAMETER OutputPath
    Optional custom path or filename for the output zip archive.
    Default: calservices_mobile_backup_yyyyMMdd_HHmmss.zip in the project root.

.PARAMETER IncludeBuildArtifacts
    Switch to include build artifacts and cache folders (.dart_tool, build, .gradle, etc.).

.EXAMPLE
    .\zip_project.ps1
    .\zip_project.ps1 -OutputPath "calservices_mobile.zip"
    .\zip_project.ps1 -IncludeBuildArtifacts
#>

[CmdletBinding()]
param(
    [string]$OutputPath = "",
    [switch]$IncludeBuildArtifacts = $false
)

$ErrorActionPreference = "Stop"

# Project root directory (directory where this script is located)
$ProjectRoot = $PSScriptRoot
if (-not $ProjectRoot) {
    $ProjectRoot = (Get-Location).Path
}

# Timestamp for default filename
$Timestamp = Get-Date -Format "yyyyMMdd_HHmmss"
if (-not $OutputPath) {
    $OutputPath = Join-Path $ProjectRoot "calservices_mobile_backup_$Timestamp.zip"
} else {
    if (-not [System.IO.Path]::IsPathRooted($OutputPath)) {
        $OutputPath = Join-Path $ProjectRoot $OutputPath
    }
}

Write-Host "====================================================" -ForegroundColor Cyan
Write-Host " CalServices Mobile - Project Zip & Backup Tool     " -ForegroundColor Cyan
Write-Host "====================================================" -ForegroundColor Cyan
Write-Host "Source directory : $ProjectRoot"
Write-Host "Output zip file  : $OutputPath"
Write-Host "Include build/   : $IncludeBuildArtifacts"
Write-Host "----------------------------------------------------"

# Load .NET Compression library
Add-Type -AssemblyName System.IO.Compression
Add-Type -AssemblyName System.IO.Compression.FileSystem

# Folders to exclude by default
$ExcludedDirNames = [System.Collections.Generic.HashSet[string]]::new([System.StringComparer]::OrdinalIgnoreCase)
$null = $ExcludedDirNames.Add("build")
$null = $ExcludedDirNames.Add(".dart_tool")
$null = $ExcludedDirNames.Add(".gradle")
$null = $ExcludedDirNames.Add(".idea")
$null = $ExcludedDirNames.Add(".git")

# If the output file already exists, remove it
if (Test-Path -LiteralPath $OutputPath) {
    Write-Host "Removing existing file at destination..." -ForegroundColor Yellow
    Remove-Item -LiteralPath $OutputPath -Force
}

# Resolve destination directory
$OutDir = [System.IO.Path]::GetDirectoryName($OutputPath)
if ($OutDir -and -not (Test-Path -LiteralPath $OutDir)) {
    New-Item -ItemType Directory -Path $OutDir -Force | Out-Null
}

$ResolvedZipPath = [System.IO.Path]::GetFullPath($OutputPath)

Write-Host "Scanning project files..." -ForegroundColor Cyan

$FilesToZip = [System.Collections.Generic.List[System.IO.FileInfo]]::new()
$TotalBytes = [long]0

# Robust directory crawler that prunes excluded folders before entering
function Crawl-Directory([string]$dirPath) {
    try {
        $dirInfo = [System.IO.DirectoryInfo]::new($dirPath)
        
        # Collect files in current dir
        foreach ($file in $dirInfo.EnumerateFiles()) {
            # Skip any existing zip archives or the destination file
            if ($file.FullName -eq $ResolvedZipPath -or $file.Extension.ToLower() -eq ".zip") {
                continue
            }
            $script:FilesToZip.Add($file)
            $script:TotalBytes += $file.Length
        }

        # Collect subdirectories
        foreach ($subDir in $dirInfo.EnumerateDirectories()) {
            if (-not $IncludeBuildArtifacts -and $ExcludedDirNames.Contains($subDir.Name)) {
                # Skip excluded directories entirely (avoids deep MAX_PATH issues in build/ transforms)
                continue
            }
            Crawl-Directory -dirPath $subDir.FullName
        }
    } catch {
        Write-Warning "Could not access '$dirPath': $_"
    }
}

Crawl-Directory -dirPath $ProjectRoot

$TotalMB = [Math]::Round($TotalBytes / 1MB, 2)
Write-Host "Found $($FilesToZip.Count) files to archive (Uncompressed size: $TotalMB MB)." -ForegroundColor Green
Write-Host "Compressing into archive..." -ForegroundColor Cyan

$Stopwatch = [System.Diagnostics.Stopwatch]::StartNew()

try {
    $zipFileStream = [System.IO.File]::Open($ResolvedZipPath, [System.IO.FileMode]::Create)
    $archive = [System.IO.Compression.ZipArchive]::new($zipFileStream, [System.IO.Compression.ZipArchiveMode]::Create)

    $currentCount = 0
    $lastReportPercent = -1

    foreach ($file in $FilesToZip) {
        $currentCount++
        $relPath = $file.FullName.Substring($ProjectRoot.Length).TrimStart('\', '/')
        # Normalize relative path to forward slashes for cross-platform zip compatibility
        $entryName = $relPath.Replace('\', '/')

        # Create entry
        $entry = $archive.CreateEntry($entryName, [System.IO.Compression.CompressionLevel]::Optimal)
        $entryStream = $entry.Open()
        
        try {
            $fileStream = [System.IO.File]::Open($file.FullName, [System.IO.FileMode]::Open, [System.IO.FileAccess]::Read, [System.IO.FileShare]::ReadWrite)
            $fileStream.CopyTo($entryStream)
            $fileStream.Dispose()
        } catch {
            Write-Warning "Failed to read file '$($file.FullName)': $_"
        } finally {
            $entryStream.Dispose()
        }

        # Progress reporting
        $percent = [int](($currentCount / $FilesToZip.Count) * 100)
        if ($percent % 10 -eq 0 -and $percent -ne $lastReportPercent) {
            $lastReportPercent = $percent
            Write-Progress -Activity "Archiving CalServices Project" -Status "$percent% complete ($currentCount/$($FilesToZip.Count) files)" -PercentComplete $percent
        }
    }

    $archive.Dispose()
    $zipFileStream.Dispose()
    Write-Progress -Activity "Archiving CalServices Project" -Completed
} catch {
    Write-Error "Failed to create zip archive: $_"
    if ($zipFileStream) { $zipFileStream.Dispose() }
    exit 1
}

$Stopwatch.Stop()
$ZipFileInfo = Get-Item -LiteralPath $ResolvedZipPath
$ZipMB = [Math]::Round($ZipFileInfo.Length / 1MB, 2)
$DurationSec = [Math]::Round($Stopwatch.Elapsed.TotalSeconds, 2)

Write-Host "----------------------------------------------------"
Write-Host " [SUCCESS] Archive created successfully!" -ForegroundColor Green
Write-Host " Location   : $ResolvedZipPath" -ForegroundColor Green
Write-Host " Total Files: $($FilesToZip.Count)"
Write-Host " Size       : $ZipMB MB (compressed from $TotalMB MB)"
Write-Host " Time Taken : $DurationSec seconds"
Write-Host "====================================================" -ForegroundColor Cyan
