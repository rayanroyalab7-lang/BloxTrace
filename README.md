# BloxTrace 1.1

Find where a Roblox asset ID from Output occurs in your place. Select the instance, jump to a matching script line, or review an unmatched ID. English and French UI. Local only. No API key, networking, telemetry or code execution from the scanned project.

## Install

Close Roblox Studio. Put only BloxTrace.rbxm in your local Roblox Plugins folder (%LOCALAPPDATA%\Roblox\Plugins on Windows). Restart Studio and open BloxTrace in Plugins. Click EN to switch languages. Do not install the XML copy alongside the binary.

## Reproduce the sample

Open Demo.rbxlx. In Logs, turn Studio history off, paste demo/Output.txt and click Apply & scan. Expect three flagged locations (one Sound, one ModuleScript line, one Animation) and one unmatched ID. Try the four filters and search by ID, type, path or property. JSON includes every page in the current filter. Concatenate chunks without delimiters. Reports contain asset IDs and paths but omit code and raw logs.

In edit mode, preview a replacement on a supported literal property. Confirm once, inspect the result and undo in Studio. Scan again after manual edits or undo. The plugin refuses stale edits, same-ID replacements and changes without an undo recording. It never edits scripts. Verify asset type and permissions yourself.

## Scope

Scan.luau lists supported services, classes and properties. History reads retained warnings and errors when accessible. Pasted input accepts one message per line. Matching uses common English and some French phrases. Counts are per input line per ID, so a pasted copy of history can duplicate counts. Script matches are textual, including comments and bare numeric tokens for logged IDs. Runtime-only objects, dynamic IDs and unreadable content can be missed. Never treat a reference as proof of availability or an old error as proof of a current outage.

## Build and tests

With Rojo 7.7 and PowerShell, run ./build.ps1 from this folder. It builds binary and XML plugins, a demo and an isolated test place. It also checks the XML against each source. Open Checks.rbxlx in Studio and press Play. Expect 23 checks in Output. Alternatively run luau tests/core.spec.luau with the standalone Luau CLI. Test native navigation, permissions, undo and docking separately in Studio before releasing.

- src/Core.luau handles matching, sorting, reporting and guarded replacements.
- src/Scan.luau reads Studio instances and opens locations.
- src/UI.luau implements shared UI controls.
- src/init.server.luau handles the dock, language, filters and workflows.

For contributions, include a minimal anonymized log line and a regression check. Avoid sharing private place files or full logs. See LIRE-MOI.md for the French walkthrough. MIT licensed.
