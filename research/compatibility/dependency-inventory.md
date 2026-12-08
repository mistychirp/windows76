# Static dependency inventory model

The scanner reads one flat application directory and one architecture-specific
stock catalog. The stock sources are the immediate PE module candidates in
the original Windows 7 SP1 guest's System32 (AMD64) or SysWOW64 (i386).
The scanner records the exact file name, SHA-256, machine, OS/subsystem header
versions, and named, ordinal and forwarded exports for each catalog entry.
Module matching is case-insensitive, while named exports are case-sensitive.
The inventory retains unsupported and malformed candidates so they cannot
silently become missing DLL diagnoses.

Each normal or delay import in each local module is reported individually,
including ordinal imports. The model indexes local providers and stock
providers for the selected architecture and follows export forwarders by
name or ordinal. Colliding providers, wrong machines, unreadable modules,
missing DLLs, missing names and missing ordinals have separate statuses.
A failed forwarder retains the whole chain and its terminal reason. Cycle
detection and a depth limit bound the walk. The Windows76 coverage marker
for Kernel32's IsWow64Process2 describes the existing owned implementation
even when the stock export is absent. It does not imply that a stock
application can bind to it.

The scanner decodes the observed Windows 7 v2 API-set namespace and records
the section's SHA-256 and per-contract default and importer-specific hosts.
A host selected from the observed schema is a candidate. If the matching
export is present, the result stays `api_set_candidate` to reflect loader
uncertainty. Missing contracts or unresolved hosts are `unresolved_api_set`,
even if the requested name resembles a DLL. The schema data and each
forwarder hop appear in the JSON report. The format is based on the
[API-set layout study](https://www.geoffchappell.com/studies/windows/win32/apisetschema/)
and [System Informer v2 declarations](https://github.com/winsiderss/phnt/blob/master/ntpebteb.h).
Microsoft documents the distinction between an API-set name and its actual
host in the [Windows API-set overview](https://learn.microsoft.com/en-us/windows/win32/apiindex/windows-apisets).

The scanner inventories every in-scope local PE, including extension
modules that a workload may never load. It has no dynamic import results.
It does not emulate activation contexts, registry settings, KnownDLLs,
system search paths, side-by-side assemblies or API-set runtime selection.
A found export establishes a static table match only. The scanner
does not edit, load, or run its inputs. Full generated catalogs and
package inputs stay outside Git.

[Acquisition, validation and observed gaps](../../reports/2026-12-08-m2-dependency-inventory.md)
