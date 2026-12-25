# Published historical preview installer. No administrator rights or PATH/profile edits.
$ErrorActionPreference = 'Stop'
$tag = 'v0.2.0-beta.1'
$repo = 'https://github.com/sajimoraofficial/Sajimora'
$expected = '3c8fc4cc5ae602d7f220fe5e8081d14bba8582eed8d821b2f6cef4731bfcad76'
$arch = if ($env:PROCESSOR_ARCHITEW6432) { $env:PROCESSOR_ARCHITEW6432 } else { $env:PROCESSOR_ARCHITECTURE }
if ($arch -ne 'AMD64') { throw "Unsupported Windows architecture: $arch. See $repo/releases/tag/$tag" }
if (-not $env:LOCALAPPDATA) { throw 'LOCALAPPDATA must be set.' }
$base = Join-Path $env:LOCALAPPDATA 'Programs\Sajimora\releases'
$dest = Join-Path $base $tag
New-Item -ItemType Directory -Path $base -Force | Out-Null
$lock = Join-Path $base ".install-$tag.lock"
try { New-Item -ItemType Directory -Path $lock -ErrorAction Stop | Out-Null }
catch { throw "Another installation may be active. Check $lock before retrying." }
$tmp = Join-Path $base ('.install-' + [Guid]::NewGuid().ToString('N'))
try {
    New-Item -ItemType Directory -Path $tmp | Out-Null
    $archive = "sajimora-$tag-x86_64-pc-windows-msvc.zip"
    $zip = Join-Path $tmp $archive
    Write-Host "Downloading historical preview $tag..."
    Invoke-WebRequest -Uri "$repo/releases/download/$tag/$archive" -OutFile $zip -UseBasicParsing -TimeoutSec 180
    if ((Get-FileHash -LiteralPath $zip -Algorithm SHA256).Hash.ToLowerInvariant() -ne $expected) {
        throw 'Release archive checksum mismatch; nothing installed.'
    }
    $bin = Join-Path $tmp 'bin'
    Expand-Archive -LiteralPath $zip -DestinationPath $bin
    foreach ($name in @('sajimora.exe','sajimora-mcp.exe')) {
        $file = Join-Path $bin $name
        if (-not (Test-Path -LiteralPath $file -PathType Leaf)) { throw "Missing preview executable: $name" }
        if ((Get-Item -LiteralPath $file).Attributes -band [IO.FileAttributes]::ReparsePoint) { throw "Unexpected reparse point: $name" }
    }
    if (Test-Path -LiteralPath $dest) {
        foreach ($name in @('sajimora.exe','sajimora-mcp.exe')) {
            $old = Join-Path $dest $name
            $new = Join-Path $bin $name
            if (-not (Test-Path -LiteralPath $old -PathType Leaf) -or
                ((Get-Item -LiteralPath $old).Attributes -band [IO.FileAttributes]::ReparsePoint) -or
                (Get-FileHash -LiteralPath $old -Algorithm SHA256).Hash -ne (Get-FileHash -LiteralPath $new -Algorithm SHA256).Hash) {
                throw "Existing install differs: $dest. Refusing to overwrite."
            }
        }
    } else {
        Move-Item -LiteralPath $bin -Destination $dest
    }
    & (Join-Path $dest 'sajimora.exe') --version
    if ($LASTEXITCODE -ne 0) { throw 'CLI failed to start.' }
    & (Join-Path $dest 'sajimora-mcp.exe') --version
    if ($LASTEXITCODE -ne 0) { throw 'MCP failed to start.' }
    Write-Host "Installed verified historical preview at $dest"
    Write-Host 'Add that directory to PATH for your session, or use the absolute executable paths.'
    Write-Host 'No PATH, profiles, editor settings or repositories were changed.'
} finally {
    if (Test-Path -LiteralPath $tmp) { Remove-Item -LiteralPath $tmp -Recurse -Force }
    Remove-Item -LiteralPath $lock -Force
}
