param(
    [ValidateSet('Assets', 'Import', 'Run', 'Test', 'Evidence', 'Export')]
    [string]$Mode = 'Run',
    [ValidateRange(2, 180)]
    [int]$BenchmarkSeconds = 6,
    [switch]$PhotoStudy,
    [switch]$StudioStudy,
    [switch]$ArcStudy,
    [switch]$FurnitureStudy
)

$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$project = Join-Path $root 'game'
$local = Join-Path $root '_local'
$env:APPDATA = Join-Path $local 'appdata-roaming'
$env:LOCALAPPDATA = Join-Path $local 'appdata-local'
$env:TEMP = Join-Path $local 'temp'
$env:TMP = $env:TEMP
$env:XDG_CACHE_HOME = Join-Path $local 'cache'
New-Item -ItemType Directory -Force -Path $env:APPDATA,$env:LOCALAPPDATA,$env:TEMP,$env:XDG_CACHE_HOME | Out-Null

function Invoke-HavenExecutable([string]$Executable, [string[]]$Arguments) {
    & $Executable @Arguments
    if ($LASTEXITCODE -ne 0) {
        throw "$(Split-Path -Leaf $Executable) exited with status $LASTEXITCODE."
    }
}

function Start-HavenProcess([string]$Executable, [string[]]$Arguments) {
    $launch = [System.Diagnostics.ProcessStartInfo]::new($Executable)
    $launch.WorkingDirectory = $root
    $launch.CreateNoWindow = $true
    $launch.UseShellExecute = $false
    foreach ($argument in $Arguments) { $launch.ArgumentList.Add($argument) }
    return [System.Diagnostics.Process]::Start($launch)
}

function Test-WindowsPackage([string]$Executable, [string]$Profile, [string]$Log, [int]$Generation) {
    $process = Start-HavenProcess $Executable @('--log-file', $Log)
    try {
        $watch = [System.Diagnostics.Stopwatch]::StartNew()
        $started = $false
        $writerId = Join-Path $Profile 'writer.lock\pid.txt'
        $firstSave = Join-Path $Profile 'world-0000000001.json'
        while (!$process.HasExited -and $watch.Elapsed.TotalSeconds -lt 24) {
            $process.Refresh()
            if ($process.MainWindowHandle -ne 0 -and (Test-Path -LiteralPath $firstSave) -and (Test-Path -LiteralPath $writerId) -and (Get-Content -LiteralPath $writerId -Raw) -eq $process.Id -and $watch.Elapsed.TotalSeconds -ge 1.5) {
                $started = $true
                break
            }
            Start-Sleep -Milliseconds 150
        }
        if (!$started) { throw "Exported Haven did not start with expected profile generation $Generation. See $Log." }
        $process.Refresh()
        if (!$process.CloseMainWindow() -or !$process.WaitForExit(10000) -or $process.ExitCode -ne 0) {
            throw "Exported Haven did not close cleanly. See $Log."
        }
        if (!(Select-String -LiteralPath $Log -Quiet -SimpleMatch "generation=$Generation writable=true sofa_glb=true")) {
            throw "Exported Haven did not write the expected startup evidence. See $Log."
        }
    } finally {
        if (!$process.HasExited) { $process.Kill(); $process.WaitForExit(10000) | Out-Null }
        $process.Dispose()
    }
}

if ($Mode -eq 'Assets') {
    $blender = Join-Path $local 'tools\blender-5.2.5\blender-5.2.5-windows-x64\blender.exe'
    if (!(Test-Path -LiteralPath $blender -PathType Leaf)) { throw 'The approved portable Blender 5.2.5 is missing from _local/tools.' }
    $env:BLENDER_USER_RESOURCES = Join-Path (Split-Path -Parent $blender) 'portable'
    $env:USERPROFILE = Join-Path $local 'process-profile'
    New-Item -ItemType Directory -Force -Path $env:BLENDER_USER_RESOURCES,$env:USERPROFILE | Out-Null
    foreach ($script in @('build_assets.py', 'build_room_assets.py', 'build_cloud_sofa.py')) {
        Invoke-HavenExecutable $blender @('--background', '--factory-startup', '--disable-autoexec', '--offline-mode', '--python-exit-code', '1', '--python', (Join-Path $PSScriptRoot $script), '--', $root)
    }
    Invoke-HavenExecutable 'python.exe' @('-B', (Join-Path $PSScriptRoot 'build_landscape_audio.py'))
    Invoke-HavenExecutable 'python.exe' @('-B', (Join-Path $PSScriptRoot 'build_footsteps.py'))
    return
}

$godot = Join-Path $local 'tools\godot-4.7.2\Godot_v4.7.2-stable_win64_console.exe'
$godotApplication = Join-Path (Split-Path -Parent $godot) 'Godot_v4.7.2-stable_win64.exe'
if (!(Test-Path -LiteralPath $godot -PathType Leaf)) { throw 'The approved portable Godot 4.7.2 console executable is missing from _local/tools.' }
if (!(Test-Path -LiteralPath (Join-Path (Split-Path -Parent $godot) '._sc_') -PathType Leaf)) { throw 'Set Godot self-contained mode before starting the editor.' }

$stamp = Get-Date -Format 'yyyyMMdd-HHmmss-fff'
$scratch = Join-Path $local "runs\$stamp-$($Mode.ToLowerInvariant())"
New-Item -ItemType Directory -Force -Path $scratch | Out-Null
$shared = @('--path', $project)

switch ($Mode) {
    'Import' {
        Invoke-HavenExecutable $godot ($shared + @('--headless', '--import', '--log-file', (Join-Path $scratch 'import.log')))
    }
    'Run' {
        Invoke-HavenExecutable $godot ($shared + @('--log-file', (Join-Path $scratch 'haven.log')))
    }
    'Test' {
        $headless = $shared + @('--headless')
        $syntaxLog = Join-Path $scratch 'syntax.log'
        Invoke-HavenExecutable $godot ($headless + @('--check-only', '--script', 'res://world/home.gd', '--log-file', $syntaxLog))
        if (Select-String -LiteralPath $syntaxLog -Quiet -Pattern '^(SCRIPT ERROR|ERROR):') { throw "Main scene compilation failed. See $syntaxLog." }
        Invoke-HavenExecutable $godot ($headless + @('--script', 'res://tests/import_probe.gd', '--log-file', (Join-Path $scratch 'assets.log')))
        $testScript = $headless + @('--script', 'res://tests/storage_probe.gd')
        Invoke-HavenExecutable $godot ($testScript + @('--log-file', (Join-Path $scratch 'storage.log'), '--', (Join-Path $scratch 'profile'), 'test'))
        $interrupted = Join-Path $scratch 'interrupted-profile'
        $marker = Join-Path $interrupted 'interruption-ready'
        $writer = Start-HavenProcess $godotApplication ($testScript + @('--log-file', (Join-Path $scratch 'interrupted.log'), '--', $interrupted, 'hold'))
        try {
            $timeout = [System.Diagnostics.Stopwatch]::StartNew()
            while (!(Test-Path -LiteralPath $marker) -and !$writer.HasExited -and $timeout.Elapsed.TotalSeconds -lt 10) {
                Start-Sleep -Milliseconds 100
            }
            if (!(Test-Path -LiteralPath $marker) -or $writer.HasExited) { throw 'The isolated test writer did not reach its interruption point.' }
            $writer.Kill()
            if (!$writer.WaitForExit(10000)) { throw 'The interrupted writer did not exit.' }
        } finally {
            if (!$writer.HasExited) { $writer.Kill(); $writer.WaitForExit(10000) | Out-Null }
            $writer.Dispose()
        }
        Invoke-HavenExecutable $godot ($testScript + @('--log-file', (Join-Path $scratch 'recovery.log'), '--', $interrupted, 'recover'))
    }
    'Evidence' {
        $imagePath = Join-Path $scratch 'captures'
        $arguments = $shared + @('--resolution', '2560x1440', '--disable-vsync', '--log-file', (Join-Path $scratch 'graphics.log'), '--', "--data-root=$(Join-Path $scratch 'profile')", "--evidence-dir=$imagePath", "--bench-seconds=$BenchmarkSeconds")
        if ($StudioStudy -or $ArcStudy) {
            $baseline = Join-Path $local 'layout-fixtures/dev61-g212'
            $versionFile = 'world-0000000212.json'
            if ($ArcStudy) {
                $baseline = Join-Path $local 'layout-fixtures/dev64-g47'
                $versionFile = 'world-0000000047.json'
            }
            if (!(Test-Path -LiteralPath (Join-Path $baseline $versionFile))) { throw 'Missing isolated test baseline.' }
            $profile = Join-Path $scratch 'profile'
            if (Test-Path -LiteralPath $profile) { throw 'Studio tests require a new empty profile path.' }
            Copy-Item -LiteralPath $baseline -Destination $profile -Recurse
            $arguments = @('--audio-driver','Dummy','--quit-after','5400') + $arguments
            if ($ArcStudy) { $arguments += '--arc-study=true' } else { $arguments += '--studio-study=true' }
        }
        if ($PhotoStudy) { $arguments += '--photo-study=true' }
        if ($FurnitureStudy) { $arguments += '--furniture-study=true' }
        $gameProcess = Start-HavenProcess $godotApplication $arguments
        $peakPrivate = 0L
        $peakWorking = 0L
        try {
            $timeout = [System.Diagnostics.Stopwatch]::StartNew()
            while (!$gameProcess.WaitForExit(200)) {
                if ($timeout.Elapsed.TotalSeconds -gt ($BenchmarkSeconds + 100)) { throw 'The graphical evidence run timed out.' }
                $gameProcess.Refresh()
                if (!$gameProcess.HasExited) {
                    $peakPrivate = [Math]::Max($peakPrivate, $gameProcess.PrivateMemorySize64)
                    $peakWorking = [Math]::Max($peakWorking, $gameProcess.WorkingSet64)
                }
            }
            [ordered]@{ PeakSampledPrivateBytes = $peakPrivate; PeakSampledWorkingSetBytes = $peakWorking } |
                ConvertTo-Json | Set-Content -LiteralPath (Join-Path $scratch 'windows-process.json') -Encoding utf8
            if ($gameProcess.ExitCode -ne 0) { throw "Graphical probe exited with $($gameProcess.ExitCode). Evidence directory $scratch." }
            if (Select-String -LiteralPath (Join-Path $scratch 'graphics.log') -Quiet -Pattern '^(SCRIPT ERROR|SHADER ERROR|ERROR):') { throw "Graphical probe logged an engine error. Evidence directory $scratch." }
        } finally {
            if (!$gameProcess.HasExited) { $gameProcess.Kill(); $gameProcess.WaitForExit(10000) | Out-Null }
            $gameProcess.Dispose()
        }
    }
    'Export' {
        $templates = Join-Path (Split-Path -Parent $godot) 'editor_data\export_templates\4.7.2.stable'
        if (!(Test-Path -LiteralPath (Join-Path $templates 'windows_release_x86_64.exe') -PathType Leaf)) { throw 'The matching Godot 4.7.2 Windows x86_64 release template is missing.' }
        $bundle = Join-Path $scratch 'Haven'
        New-Item -ItemType Directory -Path $bundle | Out-Null
        $executable = Join-Path $bundle 'Haven.exe'
        Invoke-HavenExecutable $godot ($shared + @('--headless', '--export-release', 'Windows Desktop', $executable, '--log-file', (Join-Path $scratch 'export.log')))
        Invoke-HavenExecutable $godot ($shared + @('--headless', '--script', 'res://tests/license_dump.gd', '--', (Join-Path $bundle 'GODOT-LICENSES.txt')))
        Copy-Item -LiteralPath (Join-Path $root 'tools\Windows-Prototype.txt') -Destination (Join-Path $bundle 'README.txt')
        $profile = Join-Path $scratch 'haven-data'
        Test-WindowsPackage $executable $profile (Join-Path $scratch 'package-first-launch.log') 0
        $savedProfile = Join-Path $profile 'world-0000000001.json'
        if (!(Test-Path -LiteralPath $savedProfile -PathType Leaf)) { throw 'The packaged application did not save beside the program directory.' }
        Test-WindowsPackage $executable $profile (Join-Path $scratch 'package-second-launch.log') 1
        $config = Select-String -LiteralPath (Join-Path $project 'project.godot') -Pattern '^config/version="([^"]+)"$'
        $version = $config.Matches[0].Groups[1].Value
        $zip = Join-Path $scratch "Haven-v$version-win64.zip"
        Compress-Archive -Path $bundle -DestinationPath $zip
        Get-FileHash -LiteralPath $zip
    }
}

Write-Output "Evidence and logs: $scratch"
