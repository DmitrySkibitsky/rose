# Runs tool/test-platform.sh for CI on Windows and prints its output (docs/development.md#ci).
#
# A test stuck in a system call leaves a process that cannot be killed. Started from the job's
# step it would hold the step's output open: no limit ends the step then, and the job's log is
# lost. Start-Process with a window style goes through the shell, which passes no handles on.
$ErrorActionPreference = 'Stop'
New-Item -ItemType Directory -Force build/tests | Out-Null
$log = 'build/tests/output.log'
$bash = Join-Path $env:ProgramFiles 'Git\bin\bash.exe'
$tests = Start-Process $bash "-c `"tool/test-platform.sh > $log 2>&1`"" -WindowStyle Hidden -PassThru
# Without it, PowerShell forgets the exit code of a process it did not wait for.
$null = $tests.Handle
$ended = $tests.WaitForExit(14 * 60 * 1000)
Get-Content $log -Encoding utf8
if (-not $ended) { throw 'FAILED: the tests did not end in 14 minutes' }
exit $tests.ExitCode
