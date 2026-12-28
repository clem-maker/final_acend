# Restore locally licensed client art after a checkout. Does not overwrite existing files.
[CmdletBinding()]
param([string]$Downloads = (Join-Path $HOME 'Downloads'))
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.IO.Compression.FileSystem
$levels = Join-Path (Split-Path -Parent $PSScriptRoot) 'levels'
$surgery = Join-Path $levels 'ASCEND_Level_02/models/surgery'
$localArt = Join-Path $levels 'ASCEND_Level_03/monsters/local'
$source = Join-Path $Downloads 'ASCEND_Level_03/Slime Enemy by Quaternius - eSLKTsbl7F.glb'
$slime = Join-Path $localArt 'Slime.glb'
$archive = Join-Path $Downloads 'ASCEND_Level_02/psx-location-surgery-lite-lite.zip'
if (!(Test-Path -LiteralPath $slime) -and !(Test-Path -LiteralPath $source -PathType Leaf)) {
    throw "Missing $source"
}
$pack = [IO.Compression.ZipFile]::OpenRead($archive)
try {
    [void][IO.Directory]::CreateDirectory($surgery)
    foreach ($item in 'bed','lamp','mayo','optable','scrubsink','tray') {
        $name = "surgery_prop_$($item)_01.glb"
        $target = Join-Path $surgery $name
        if (Test-Path -LiteralPath $target) { continue }
        $entries = @($pack.Entries | Where-Object { $_.FullName -like "*/Props/GLB/$name" })
        if ($entries.Count -ne 1) { throw "Expected one copy of $name in $archive" }
        [IO.Compression.ZipFileExtensions]::ExtractToFile($entries[0], $target, $false)
    }
} finally {
    $pack.Dispose()
}
if (!(Test-Path -LiteralPath $slime)) {
    [void][IO.Directory]::CreateDirectory($localArt)
    [IO.File]::Copy($source, $slime, $false)
}
Write-Output 'Local art ready. Open Godot and let imports finish.'
