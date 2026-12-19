# naptime

naptime tests the BYOND compiler and server on builds from 515.1637 onward.

## Run without scripts

On Windows, compile with `dm.exe` and run the tests with `dd.exe`.

```powershell
dm.exe naptime.dme
dd.exe naptime.dmb -close -invisible -safe -ip 127.0.0.1
```

On Linux, use the native BYOND commands.

```sh
DreamMaker naptime.dme
DreamDaemon naptime.dmb -close -invisible -safe -ip 127.0.0.1
```

Read the summary above `DONE` and check that the server exited normally. On 516.1665, read `naptime.log` instead.

If a BYOND bug prevents a test from running, naptime prints `SKIP` with the test name and reason. An otherwise passing run ends with `RESULT NEUTRAL`.

## Run with helpers

The scripts use BYOND on your path or in `BYOND_BIN` and run in a temporary directory.

Linux

```sh
./run.sh
./run.sh --wine
./run.sh --filter pointers --verbose
./run.sh --help
```

Windows

```powershell
.\run.ps1
.\run.ps1 -Wsl
.\run.ps1 -Filter pointers -Verbose
Get-Help .\run.ps1 -Full
```
