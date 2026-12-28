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

# Local source art for the quarantine and machine encounters.
foreach ($asset in @(
    @('alien2low_poly.glb','monsters/local'),
    @('Security Camera by J-Toastie - a6J7IDufQP.glb','models/local')
)) {
    $target = Join-Path $levels "ASCEND_Level_04/$($asset[1])/$($asset[0])"
    if (Test-Path -LiteralPath $target) { continue }
    [void][IO.Directory]::CreateDirectory((Split-Path -Parent $target))
    Copy-Item -LiteralPath (Join-Path $Downloads "ASCEND_Level_04/$($asset[0])") -Destination $target
}
$george = Join-Path $levels 'ASCEND_Level_05/monsters/local/George.gltf'
if (!(Test-Path -LiteralPath $george)) {
    $sourceZip = Join-Path $Downloads 'ASCEND_Level_05/glTF-20261228T141947Z-1-001.zip'
    $pack = [IO.Compression.ZipFile]::OpenRead($sourceZip)
    try {
        $items = @($pack.Entries | Where-Object { $_.FullName -like '*/George.gltf' })
        if ($items.Count -ne 1) { throw "Expected one copy of George.gltf in $sourceZip" }
        [void][IO.Directory]::CreateDirectory((Split-Path -Parent $george))
        [IO.Compression.ZipFileExtensions]::ExtractToFile($items[0], $george, $false)
    } finally {
        $pack.Dispose()
    }
}
Write-Output 'Local art ready. Open Godot and let imports finish.'
