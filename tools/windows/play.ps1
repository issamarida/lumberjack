# Lumber Journey launcher for Windows, run by Play.bat in the repo's root.
#
#   1. Fetches the newest version of the game (git pull), if the folder is a
#      git clone and the update is a plain fast-forward. Friends who all play
#      the newest version can always join each other's rooms.
#   2. The first time only: downloads Godot 4.7.2 for Windows from Godot's own
#      GitHub releases, checks it against the SHA-512 Godot published for it,
#      and keeps it in %LOCALAPPDATA%\LumberJourney (nothing is installed, and
#      deleting that folder removes it).
#   3. Imports the game's pictures and sounds when the game has changed since
#      the last time (a minute or two the first time, then only when needed).
#   4. Starts the game.
#
# Options: -NoUpdate skips step 1.

param([switch]$NoUpdate)

$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'
try { [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12 } catch {}

$Version = '4.7.2'
$Sha512 = '83decd58fdf67b9d657958a1ae6bf1929c20785315a81effe245874cdc57acb709bf868e00778a96984338c1b29dafdb453c6847747694621c6ecf5da2259993'
$ZipName = "Godot_v$Version-stable_win64.exe.zip"
$Urls = @(
	"https://github.com/godotengine/godot-builds/releases/download/$Version-stable/$ZipName",
	"https://github.com/godotengine/godot/releases/download/$Version-stable/$ZipName"
)

$Game = (Resolve-Path (Join-Path $PSScriptRoot '..\..')).Path
$Engine = Join-Path $env:LOCALAPPDATA "LumberJourney\godot-$Version"
$Exe = Join-Path $Engine "Godot_v$Version-stable_win64.exe"
$Console = Join-Path $Engine "Godot_v$Version-stable_win64_console.exe"
$Stamp = Join-Path $Game '.godot\play-imported.txt'

function Say([string]$text, [string]$color = 'Gray') {
	Write-Host "  $text" -ForegroundColor $color
}

# Runs a program and returns its exit code, never stopping the script over
# what it prints (Windows PowerShell treats a program's stderr as an error).
function Run([string]$file, [string[]]$arguments) {
	$old = $ErrorActionPreference
	$ErrorActionPreference = 'Continue'
	try {
		& $file @arguments 2>&1 | Out-Null
		return $LASTEXITCODE
	} finally {
		$ErrorActionPreference = $old
	}
}

# One line from a program (e.g. git rev-parse), or '' if it fails.
function Read-Line([string]$file, [string[]]$arguments) {
	$old = $ErrorActionPreference
	$ErrorActionPreference = 'Continue'
	try {
		$out = & $file @arguments 2>$null
		if ($LASTEXITCODE -ne 0 -or $null -eq $out) { return '' }
		return ([string]($out | Select-Object -First 1)).Trim()
	} finally {
		$ErrorActionPreference = $old
	}
}

try {
	Write-Host ''
	Write-Host '  LUMBER JOURNEY' -ForegroundColor Yellow
	Write-Host ''

	# 1. The newest version.
	$git = Get-Command git -ErrorAction SilentlyContinue
	$isClone = $git -and (Test-Path (Join-Path $Game '.git'))
	if ($isClone -and -not $NoUpdate) {
		Say 'Checking for a newer version...'
		$env:GIT_TERMINAL_PROMPT = '0'
		$before = Read-Line 'git' @('-C', $Game, 'rev-parse', 'HEAD')
		if ((Run 'git' @('-C', $Game, 'pull', '--ff-only', '--quiet')) -ne 0) {
			Say 'Could not update (offline, or files changed here). Playing the version you have.' 'DarkYellow'
		} elseif ((Read-Line 'git' @('-C', $Game, 'rev-parse', 'HEAD')) -ne $before) {
			Say 'Updated to the newest version.' 'Green'
		} else {
			Say 'Up to date.'
		}
	}

	# 2. The engine, the first time.
	if (-not (Test-Path $Exe) -or -not (Test-Path $Console)) {
		Say "First time: downloading the Godot $Version engine (86 MB)..."
		New-Item -ItemType Directory -Force -Path $Engine | Out-Null
		$zip = Join-Path $Engine $ZipName
		$got = $false
		foreach ($url in $Urls) {
			try {
				Invoke-WebRequest -Uri $url -OutFile $zip -UseBasicParsing
				$got = $true
				break
			} catch {
				Say "  ($url did not answer, trying the next one)" 'DarkGray'
			}
		}
		if (-not $got) { throw 'Could not download Godot. Check the internet connection and run Play.bat again.' }
		$hash = (Get-FileHash -Path $zip -Algorithm SHA512).Hash.ToLowerInvariant()
		if ($hash -ne $Sha512) {
			Remove-Item -Force $zip
			throw "The Godot download did not match the checksum Godot published, so it was deleted. Run Play.bat again."
		}
		Say 'Download checked. Unpacking...'
		Expand-Archive -Path $zip -DestinationPath $Engine -Force
		Remove-Item -Force $zip
		if (-not (Test-Path $Exe)) { throw "Unpacked Godot, but $Exe is missing." }
	}

	# 3. Pictures and sounds, when the game has changed.
	$head = if ($isClone) { Read-Line 'git' @('-C', $Game, 'rev-parse', 'HEAD') } else { 'no-git' }
	$imported = if (Test-Path $Stamp) { (Get-Content -Raw $Stamp).Trim() } else { '' }
	if ($head -eq '' -or $imported -ne $head) {
		if ($imported -eq '') {
			Say 'Getting the game ready (only the first time, a minute or two)...'
		} else {
			Say 'Getting the new version ready...'
		}
		Run $Console @('--headless', '--path', $Game, '--import') | Out-Null
		if (-not (Test-Path (Join-Path $Game '.godot\imported'))) {
			throw 'Godot could not prepare the game files.'
		}
		if ($head -ne '') { Set-Content -Path $Stamp -Value $head -Encoding ASCII }
	}

	# 4. Play. (--player keeps the developer tools off.)
	Say 'Starting. Have fun!' 'Green'
	Start-Process -FilePath $Exe -WorkingDirectory $Game -ArgumentList @('--path', "`"$Game`"", '--', '--player')
	exit 0
} catch {
	Write-Host ''
	Say "Something went wrong: $($_.Exception.Message)" 'Red'
	Write-Host ''
	exit 1
}
