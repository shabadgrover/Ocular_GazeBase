param (
    [string]$BaseDir = "c:\Users\Dell\Downloads\GazeBase_v2_0",
    [string]$OutputDir = "c:\Users\Dell\Downloads\GazeBase_v2_0\Extracted_RAN"
)

# Load ZIP assembly
Add-Type -AssemblyName System.IO.Compression.FileSystem

if (-not (Test-Path -Path $OutputDir)) {
    New-Item -ItemType Directory -Path $OutputDir | Out-Null
}

Write-Host "Starting extraction of RAN (Random Saccade) tasks..."

# Get all zip files in Round_* directories
$zipFiles = Get-ChildItem -Path $BaseDir -Filter "*.zip" -Recurse | Where-Object { $_.DirectoryName -match "Round_\d+" }

$total = $zipFiles.Count
$count = 0

foreach ($zip in $zipFiles) {
    $count++
    if ($count % 50 -eq 0) {
        Write-Host "Processed $count / $total archives..."
    }

    try {
        $zipArchive = [System.IO.Compression.ZipFile]::OpenRead($zip.FullName)
        foreach ($entry in $zipArchive.Entries) {
            if ($entry.Name -like "*RAN*.csv") {
                $targetPath = Join-Path -Path $OutputDir -ChildPath $entry.Name
                # Extract if it doesn't already exist
                if (-not (Test-Path -Path $targetPath)) {
                    [System.IO.Compression.ZipFileExtensions]::ExtractToFile($entry, $targetPath, $true)
                }
            }
        }
    }
    catch {
        Write-Host "Error processing $($zip.FullName): $_"
    }
    finally {
        if ($null -ne $zipArchive) {
            $zipArchive.Dispose()
        }
    }
}

Write-Host "Extraction complete! All RAN files are in $OutputDir"
Write-Host "Combining all RAN CSVs into a single dataset..."

$combinedFile = "c:\Users\Dell\Downloads\GazeBase_v2_0\GazeBase_RAN_Combined.csv"
$csvFiles = Get-ChildItem -Path $OutputDir -Filter "*.csv"

if ($csvFiles.Count -gt 0) {
    # Read the header from the first file
    $firstFile = $csvFiles[0]
    $header = Get-Content -Path $firstFile.FullName -TotalCount 1
    Set-Content -Path $combinedFile -Value $header
    
    $csvCount = 0
    foreach ($csv in $csvFiles) {
        $csvCount++
        if ($csvCount % 100 -eq 0) {
            Write-Host "Appended $csvCount / $($csvFiles.Count) CSV files..."
        }
        # Append content skipping the first line (header)
        # Using Select-Object -Skip 1 is slow for many files, let's use a faster approach if needed, 
        # but for small CSVs it's fine.
        Get-Content -Path $csv.FullName | Select-Object -Skip 1 | Add-Content -Path $combinedFile
    }
    Write-Host "Combined file saved to $combinedFile"
} else {
    Write-Host "No CSV files found to combine."
}
