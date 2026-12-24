# Contributing to naptime

## Running tests

| Host | Command |
| --- | --- |
| Linux | `./run.sh` |
| Linux with Wine | `./run.sh --wine` |
| Windows | `./run.ps1` |
| Windows with WSL | `./run.ps1 -Wsl` |

Run `./run.sh --help` on Linux or `Get-Help ./run.ps1 -Full` on Windows to see all options.

The helpers use BYOND on your path or in `BYOND_BIN`. To test multiple builds, place each bin directory at `$BYOND_ROOT/<build>/<linux or windows>/byond/bin` and pass a version from `builds.txt` with `--build` or `-Build`. WSL uses the Linux build.

```sh
./run.sh --build 515.1637 --filter pointers --verbose
./run.sh --list
./run.sh --suite strings
```

```powershell
./run.ps1 -Build 515.1637 -Filter pointers -Verbose
./run.ps1 -List
./run.ps1 -Suite strings
```

Filters include child cases. To run just the named case, add `--exact` or `-Exact`.

Use `--seed` on Linux or `-Seed` on Windows with a number from 0 to 32767 to shuffle the main suite. Reuse the seed to repeat the same order with the same build and filter. The startup stack check always runs first.

To see every list test, append `-params "filter=lists&verbose=1"` to the server command (`dd.exe` on Windows, `DreamDaemon` on Linux). Add `&exact=1` inside the quotes to match one case. Use `-params "list=1"` to list cases or `-params "seed=42"` to shuffle them.

### Helper exit codes

| Exit | Result |
| --- | --- |
| 0 | Tests passed or matched known failures with no defect skips, or the listing succeeded. |
| 1 | A check failed unexpectedly. |
| 2 | Compilation, execution, or the runner failed. |
| 3 | A BYOND bug forced a skip, a known failure passed, or no selected test could run. |

Each `SKIP` line names the test and the reason. Missing features (`UNSUPPORTED`) and missing platform support or setup (`UNAVAILABLE`) only make a run neutral when no test ran.

## Isolated suites

Run an isolated suite with `./run.sh --suite NAME` or `./run.ps1 -Suite NAME`. Add `--list` or `-List` to list its cases.

| Suite | Checks |
| --- | --- |
| `constructor` | Constructor overrides that affect the whole world |
| `output` | Input and output overloads and resource errors |
| `debug`, `overflow` | Error handling and call stacks |
| `diagnostics`, `progress`, `compiler_projects` | Compiler errors, warnings, map progress, and multi-project or CLI checks |
| `files`, `flist_accented`, `icons`, `map` | Files, icons, maps, and world lifecycle |
| `http` | HTTP and HTTPS on 127.0.0.1 |
| `incremental` | Renamed resources across builds |
| `insert` | List recovery after an allocation failure |
| `limits`, `macros`, `resources`, `strings`, `var_ids`, `late_member_vars`, `appearance_ids` | Large inputs and internal ID limits |
| `logging` | World output and runtime errors |
| `peer` | Startup, requests, and file transfers between two worlds on 127.0.0.1 |
| `pixel_mode`, `tile_mode`, `tiled_icons` | Movement modes and tiled icon operations |
| `reboot` | Pathfinding after a world restart |
| `serialization` | Savefile imports from files |
| `server` | Safe mode, world settings, tick rate, and shutdown |
| `while` | A labeled loop that fails to compile on affected builds |

On Windows, install Git for Windows to run suites that use shell setup (`diagnostics`, `progress`, `compiler_projects`, `flist_accented`, `peer`, `http`, `logging`, `limits`, `incremental`, `var_ids`, `late_member_vars`, `macros`, `error_filename`, `map_c_65536_new`, `timezone`, `world_del`, and `while`).

`http` runs a local Python 3 server, and `diagnostics` and `compiler_projects` use Python 3 for generated fixtures and output checks (`error_filename`, `map_c_65536_new`, and `late_member_vars` generate fixtures with `awk`). Set `PYTHON` to your Python 3 executable if `python3` is not available. For HTTPS, set `NAPTIME_TEST_CERT` and `NAPTIME_TEST_KEY` to absolute paths for a 127.0.0.1 test certificate and its key. Without them, the HTTPS check is unavailable.

On Linux, `progress` uses `script` and `insert` uses `prlimit`. Both checks are unavailable on Wine and Windows.

In `diagnostics`, the `inode` check uses `unshare` on Linux to mount a temporary overlay in a private namespace and needs permission to mount it. The `executor` check also requires Linux.

`files` passes `scratch=1` because the helpers run in a temporary directory.

## Adding a test

Add a proc to the matching file under `tests/`. Register it in that file's `register_*` proc and give it a unique path.

```dm
/proc/register_example()
    test("text/example/length", /proc/check_example_length)

/proc/check_example_length()
    CHECK_EQ(length_char("é"), 1)
    CHECK_EQ(length("é"), 2)
```

Pass the forum post ID or a list of IDs as the third argument when available, and add any new forum post title to `report/reports.tsv`. Add reference links in `report/topics.tsv` when helpful. If you add a new file under `tests/`, include it in `naptime.dme` and call its register proc from `/world/New()`.

- `CHECK_EQ(actual, expected)` compares values.
- `CHECK_VALUE(actual, expected)` checks an expression that may throw an error.
- `CHECK_CALL(statement)` records a runtime error and keeps checking its effects.

Keep the intended result in the test and record known failures in `compat/known.dm`, or in `known_failures(id)` inside an isolated `.dme`. If the failure changes, the test fails. An unexpected pass returns exit 3.

Guard unsupported syntax in `compat/features.dm`. Check feature support before applying a safety guard. When a case cannot run, register it with a reason.

- Use `unsupported(id, reason)` before a feature exists.
- Use `skip(id, reason)` for crashes, hangs, and compiler bugs.
- Use `unavailable(id, reason)` for a missing platform or setup.

Put cases that can stop the main suite from compiling or finishing in `isolated/`. Use a separate `.dme` there when a case needs a different build setup.

## Reports

Download the **report** artifact from GitHub Actions and open `naptime.html` to browse results. Search by test name, forum ID, or reference topic. On the published site, select a result and choose **Copy link** to share it. Use the test status filter to see unsupported or unavailable tests.

The overview counts tests that ran and tests skipped because of a BYOND bug. Red marks the first build with a regression. Amber marks existing failures and grey marks skips. Unsupported features, missing setup, and missing results do not count against a build.

A pass followed by a skip or failure counts as a regression. A skip or failure followed by a pass counts as a fix. The first passing build of a new feature shows new support. Missing results and unavailable tests leave gaps.

To build a local report on Linux, run `python3 -m ci.report run` and open `naptime.html` offline. Set `BYOND_ROOT` to compare builds. Use `--installed` for every installed build in `builds.txt` and `--all-suites` to include isolated suites.

```sh
python3 -m ci.report run --build 515.1637 516.1692
python3 -m ci.report run --installed --platform linux wine --all-suites
```

To reuse results, save one verbose log per build and suite from the same checkout and build a report with `python3 -m ci.report logs`. Use `--windows` for native Windows logs.

```sh
./run.sh --verbose > linux.log
./run.sh --wine --verbose > wine.log
python3 -m ci.report logs --linux linux.log --wine wine.log
```

Both commands accept `-o results.json` to write JSON data alone. Each platform lists results in case order. Each `runs` string follows `versions` and uses `p` for pass, `b` for known failure, `f` for failure, `e` for error, `x` for unexpected pass, `s` for skipped, `u` for unsupported, `a` for unavailable, and `-` for unrecorded.

## Coverage audit

Save a separate log for each build and suite with `--verbose --trace` from the same checkout. The audit flags missing results, duplicate cases, tests that never ran, and checks that no run reached. A single build will leave gaps. Exit 3 flags an unexpected pass or a runtime check blocked by a known compiler failure.

```sh
python3 -m ci.audit logs/*
```

Use `--sources FILE` for each tab-separated index. Each row needs `status` and space-separated `cases`. Only `blocked`, `excluded`, and `index` rows can omit `cases`. Add `--require-mapped` to find cases absent from all indexes.

## CI and releases

After changing `ci/`, run the Python tests.

```sh
python3 -m unittest discover -s ci
```

For a standalone GitHub Actions check, use `ci/github.sh` with the same options as `./run.sh`. It needs write permission for checks and the workflow token in `GH_TOKEN`. It posts a separate check with a neutral result for exit 3.

Every push to `main` tests all supported builds on Linux, Wine, and Windows. Linux has no archive for 516.1654. CI caches ZIP files from the [BYOND mirror](https://byond-builds.dm-lang.org/) and checks their hashes in `ci/archives.sha256` before use.

**BYOND releases** checks the mirror daily in the public upstream repository. To add one build now, run the workflow with its version or use GitHub CLI.

```sh
gh workflow run releases.yml -f build=516.1693
```

The workflow pins new archives in `ci/archives.sha256`, commits `builds.txt`, and starts the full matrix. Existing hashes stay pinned. A second archive for an existing build also starts a run.

To repeat the full matrix, run **naptime** with **Run every supported build**. Clear that option to test only the oldest and newest builds. Set a seed to compare normal and shuffled results. Download `changes.tsv` from the **report** artifact to review regressions, fixes, unexpected passes, unused failure rules, and stale version skips.

Successful full runs on `main` update the `reports` branch. The [site](https://naptime.sohpea.dev/) copies public reports every five minutes. CI checks the latest report and [history](https://naptime.sohpea.dev/history/). To retry publication without repeating the tests, run **Publish report** with the full run ID.

### Report publishing

Create a GitHub Actions environment named `reports`. Under **Deployment branches and tags**, allow only the `main` branch. The publisher reads the SSH private key from the environment secret `REPORTS_DEPLOY_KEY`. Add the matching public key as a repository deploy key with write access. Run **Publish report** with a blank run ID to check SSH access without changing the branch.

Create an active branch ruleset for `reports`. Enable **Restrict updates** and grant **Deploy keys** an **Always allow** bypass. This covers every write deploy key in the repository. Keep the bypass off `main`. To block force pushes and deletions for the publisher too, put those restrictions in a separate ruleset without a bypass.

## License and attribution

[MIT](LICENSE). The original tests came from [the BYOND cache test suite](https://gist.github.com/sohpeach/8cf1084f844089fae0c6391c4d8673c7).
