// Exact M2.9 primary identities: accepted servicing/authenticity reports, 2026-12-09.
// Registry I/O is injected so host tests exercise the production decision/diagnostics.
#pragma once
#include <array>
#include <cstdint>
#include <ostream>

namespace w76 {
struct BaselinePackage { const char* kb; const char* identity; };
inline constexpr std::array<BaselinePackage, 7> baselinePackages{{
    {"KB3020369", "Package_for_KB3020369~31bf3856ad364e35~amd64~~6.1.1.1"},
    {"KB3125574", "Package_for_KB3125574~31bf3856ad364e35~amd64~~6.1.4.4"},
    {"KB2670838", "Microsoft-Windows-PlatformUpdate-Win7-SRV08R2-Package-TopLevel~31bf3856ad364e35~amd64~~7.1.7601.16492"},
    {"KB4490628", "Package_for_KB4490628~31bf3856ad364e35~amd64~~6.1.1.2"},
    {"KB4474419", "Package_for_KB4474419~31bf3856ad364e35~amd64~~6.1.3.2"},
    {"KB4536952", "Package_for_KB4536952~31bf3856ad364e35~amd64~~6.1.1.3"},
    {"KB4534310", "Package_for_RollupFix~31bf3856ad364e35~amd64~~7601.24544.1.9"},
}};
struct CbsResult {
    std::uint32_t openError = 0, queryError = 0, type = 0, bytes = 0, state = 0;
};
// readIdentity must query CurrentState under the exact supplied primary key only.
// No QFE fallback, subpackage search, alternate version or superseded-state acceptance.
template<class Reader>
bool checkCbs(Reader readIdentity, std::ostream& diagnostics) {
    bool allInstalled = true;
    for (const auto& package : baselinePackages) {
        const auto r = readIdentity(package.identity);
        const char* reason = r.openError ? "open-error" : r.queryError ? "query-error" :
            r.type != 4 ? "wrong-type" : r.bytes != 4 ? "wrong-size" :
            r.state != 112 ? "not-installed" : "installed";
        const bool ok = !r.openError && !r.queryError && r.type == 4 && r.bytes == 4 && r.state == 112;
        diagnostics << "CBS kb=" << package.kb << " expected=\"" << package.identity
                    << "\" open_error=" << r.openError << " query_error=";
        if (r.openError) diagnostics << "NOT_RUN"; else diagnostics << r.queryError;
        diagnostics << " value_type=" << r.type << " value_bytes=" << r.bytes << " observed_state=";
        if (!r.openError && !r.queryError && r.type == 4 && r.bytes == 4) diagnostics << r.state;
        else diagnostics << "unavailable";
        diagnostics << " result=" << (ok ? "PASS" : "FAIL") << " reason=" << reason << '\n';
        allInstalled = allInstalled && ok;
    }
    diagnostics.flush();
    return allInstalled;
}
} // namespace w76
