
$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12

$root = Split-Path -Parent $PSScriptRoot
$manifests = Join-Path $root 'preservation\manifests'
$game = Join-Path $root 'data\.minecraft'
$bin = Join-Path $game 'bin'
$resources = Join-Path $game 'resources'
$iconPath = Join-Path $root 'preservation\assets\Minecraft.ico'

function Get-VerifiedFile($url, $hash, $size, $dest) {
    if ($hash -notmatch '^[a-fA-F0-9]{40}$' -or $url -notmatch '^https://(launcher\.mojang\.com|piston-data\.mojang\.com|libraries\.minecraft\.net|resources\.download\.minecraft\.net)/') {
        throw 'Unexpected download metadata'
    }

    if ((Test-Path -LiteralPath $dest -PathType Leaf) -and
        (Get-Item -LiteralPath $dest).Length -eq $size -and
        (Get-FileHash -LiteralPath $dest -Algorithm SHA1).Hash -eq $hash) {
        return
    }

    New-Item -ItemType Directory -Force -Path (Split-Path -Parent $dest) | Out-Null
    $tmp = "$dest.download-$([guid]::NewGuid())"

    try {
        Invoke-WebRequest -UseBasicParsing -Uri $url -OutFile $tmp

        if ((Get-Item -LiteralPath $tmp).Length -ne $size -or
            (Get-FileHash -LiteralPath $tmp -Algorithm SHA1).Hash -ne $hash) {
            throw "Download verification failed: $dest"
        }

        Move-Item -LiteralPath $tmp -Destination $dest -Force
    }
    finally {
        if (Test-Path -LiteralPath $tmp) {
            Remove-Item -LiteralPath $tmp -Force
        }
    }
}

function Get-Artifact($artifact, $dest) {
    Get-VerifiedFile $artifact.url $artifact.sha1 $artifact.size $dest
}

function New-MinecraftIcon {
    Write-Host 'Generating Minecraft shortcut icon...'

    $images = @(16, 32) | ForEach-Object {
        @{
            Size = $_
            Bytes = [System.IO.File]::ReadAllBytes(
                (Join-Path $resources "icons\icon_${_}x${_}.png")
            )
        }
    }

    New-Item -ItemType Directory -Force `
        -Path (Split-Path -Parent $iconPath) | Out-Null

    $tmpIcon = "$iconPath.tmp"

    try {
        $writer = New-Object System.IO.BinaryWriter(
            [System.IO.File]::Create($tmpIcon)
        )

        try {
            # ICO file header
            $writer.Write([uint16]0)
            $writer.Write([uint16]1)
            $writer.Write([uint16]$images.Count)

            $offset = 6 + (16 * $images.Count)

            # Image directory entries
            foreach ($img in $images) {
                $writer.Write([byte]$img.Size)
                $writer.Write([byte]$img.Size)
                $writer.Write([byte]0)
                $writer.Write([byte]0)
                $writer.Write([uint16]1)
                $writer.Write([uint16]32)
                $writer.Write([uint32]$img.Bytes.Length)
                $writer.Write([uint32]$offset)

                $offset += $img.Bytes.Length
            }

            # Embedded PNG image data
            foreach ($img in $images) {
                $writer.Write([byte[]]$img.Bytes)
            }
        }
        finally {
            $writer.Dispose()
        }

        Move-Item -LiteralPath $tmpIcon -Destination $iconPath -Force
    }
    finally {
        if (Test-Path -LiteralPath $tmpIcon) {
            Remove-Item -LiteralPath $tmpIcon -Force
        }
    }

    Write-Host 'Minecraft shortcut icon generated.' -ForegroundColor Green
}

try {
    # Load official Minecraft manifests
    $version = Get-Content -LiteralPath (Join-Path $manifests 'b1.4.json') -Raw | ConvertFrom-Json
    $assets = Get-Content -LiteralPath (Join-Path $manifests 'pre-1.6.json') -Raw | ConvertFrom-Json

    # Download Minecraft and Java libraries
    Write-Host 'Checking Minecraft Beta 1.4 and libraries...'

    Get-Artifact $version.downloads.client (Join-Path $bin 'minecraft.jar')

    $libraries = [ordered]@{
        'net.java.jinput:jinput:2.0.5' = 'jinput.jar'
        'net.java.jutils:jutils:1.0.0' = 'jutils.jar'
        'org.lwjgl.lwjgl:lwjgl:2.9.0' = 'lwjgl.jar'
        'org.lwjgl.lwjgl:lwjgl_util:2.9.0' = 'lwjgl_util.jar'
    }

    foreach ($name in $libraries.Keys) {
        $lib = @($version.libraries | Where-Object name -eq $name)[0]
        Get-Artifact $lib.downloads.artifact (Join-Path $bin $libraries[$name])
    }

    # Download and extract Windows native libraries
    Write-Host 'Checking Windows native libraries...'

    Add-Type -AssemblyName System.IO.Compression.FileSystem

    $nativeDir = Join-Path $bin 'natives'
    New-Item -ItemType Directory -Force -Path $nativeDir | Out-Null

    $nativeTemp = Join-Path ([System.IO.Path]::GetTempPath()) `
        "MinecraftLegacy-$([guid]::NewGuid())"

    New-Item -ItemType Directory -Force -Path $nativeTemp | Out-Null

    try {
        foreach ($name in @(
            'org.lwjgl.lwjgl:lwjgl-platform:2.9.0',
            'net.java.jinput:jinput-platform:2.0.5'
        )) {
            $lib = @($version.libraries | Where-Object name -eq $name)[0]
            $artifact = $lib.downloads.classifiers.'natives-windows'
            $archiveName = [IO.Path]::GetFileName($artifact.path)
            $archive = Join-Path $nativeTemp $archiveName

            Get-Artifact $artifact $archive

            $zip = [IO.Compression.ZipFile]::OpenRead($archive)

            try {
                foreach ($entry in $zip.Entries) {
                    if ($entry.FullName -match '^[a-zA-Z0-9_.-]+\.dll$') {
                        $dest = Join-Path $nativeDir $entry.Name

                        [IO.Compression.ZipFileExtensions]::ExtractToFile(
                            $entry, $dest, $true
                        )
                    }
                }
            }
            finally {
                $zip.Dispose()
            }

            # Remove archives left by previous installer versions
            $oldArchive = Join-Path $bin $archiveName

            if (Test-Path -LiteralPath $oldArchive) {
                Remove-Item -LiteralPath $oldArchive -Force
            }
        }
    }
    finally {
        if (Test-Path -LiteralPath $nativeTemp) {
            Remove-Item -LiteralPath $nativeTemp -Recurse -Force
        }
    }

    # Reconstruct legacy resources
    Write-Host 'Checking legacy Minecraft resources...'

    $items = @(
        $assets.objects.PSObject.Properties |
        Where-Object {
            $_.Name -notin @(
                'READ_ME_I_AM_VERY_IMPORTANT',
                'pack.mcmeta'
            )
        }
    )

    $i = 0

    foreach ($item in $items) {
        $i++
        $name = $item.Name

        if ($name -match '(^/|\\|:|(^|/)\.\.?(/|$))') {
            throw "Unsafe asset path: $name"
        }

        $hash = $item.Value.hash

        if ($hash -notmatch '^[a-fA-F0-9]{40}$') {
            throw "Invalid asset hash: $name"
        }

        $url = 'https://resources.download.minecraft.net/' +
            $hash.Substring(0,2) + '/' + $hash

        Get-VerifiedFile $url $hash $item.Value.size `
            (Join-Path $resources ($name.Replace('/','\')))

        if ($i % 25 -eq 0 -or $i -eq $items.Count) {
            Write-Host "Assets checked: $i / $($items.Count)"
        }
    }

    # Generate shortcut icon from verified official assets
    New-MinecraftIcon

    Write-Host 'Game files verified and ready.' -ForegroundColor Green
    exit 0
}
catch {
    Write-Host $_ -ForegroundColor Red
    exit 1
}
