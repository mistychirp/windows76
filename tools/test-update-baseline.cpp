// Host-only tests of the production CBS decision logic, not Win32 registry execution.
#include "../src/update-engine/baseline.h"
#include <iostream>
#include <map>
#include <sstream>
#include <stdexcept>
#include <string>

using Fixture = std::map<std::string, w76::CbsResult>;
// Independent fixture transcribed from accepted M2.9 identities and DP1 CBS receipts.
static const std::array<std::string, 7> identities{{
    "Package_for_KB3020369~31bf3856ad364e35~amd64~~6.1.1.1",
    "Package_for_KB3125574~31bf3856ad364e35~amd64~~6.1.4.4",
    "Microsoft-Windows-PlatformUpdate-Win7-SRV08R2-Package-TopLevel~31bf3856ad364e35~amd64~~7.1.7601.16492",
    "Package_for_KB4490628~31bf3856ad364e35~amd64~~6.1.1.2",
    "Package_for_KB4474419~31bf3856ad364e35~amd64~~6.1.3.2",
    "Package_for_KB4536952~31bf3856ad364e35~amd64~~6.1.1.3",
    "Package_for_RollupFix~31bf3856ad364e35~amd64~~7601.24544.1.9",
}};
static void require(bool ok, const std::string& message) {
    if (!ok) throw std::runtime_error(message);
}
int main() {
    try {
        Fixture good;
        for (const auto& identity : identities) good.emplace(identity, w76::CbsResult{0, 0, 4, 4, 112});
        unsigned scenarios = 0;
        auto run = [&](const Fixture& fixture, bool expected, const std::string& diagnostic) {
            std::ostringstream output;
            unsigned queries = 0;
            const bool result = w76::checkCbs([&](const char* identity) {
                require(queries < identities.size() && identity == identities[queries], "unexpected/non-primary registry lookup");
                ++queries;
                const auto it = fixture.find(identity);
                return it == fixture.end() ? w76::CbsResult{2, 0, 0, 0, 0} : it->second;
            }, output);
            require(result == expected, "incorrect baseline decision");
            require(queries == 7, "must diagnose all seven packages, even after failure");
            require(output.str().find(diagnostic) != std::string::npos, "missing diagnostic: " + diagnostic);
            for (const auto& identity : identities) require(output.str().find("expected=\"" + identity + "\"") != std::string::npos, "identity omitted");
            ++scenarios;
        };
        run(good, true, "observed_state=112 result=PASS reason=installed");
        run({}, false, "open_error=2 query_error=NOT_RUN"); // QFE-only cannot supply registry evidence.
        for (const auto& identity : identities) {
            auto missing = good;
            missing.erase(identity);
            run(missing, false, "reason=open-error");
            for (const auto& replacement : {
                    identity + ".extra", // KB substring or identity prefix is not enough.
                    identity.substr(0, identity.rfind('~') + 1) + "999.0.0.0",
                    identity.substr(0, identity.find("amd64")) + "x86" + identity.substr(identity.find("amd64") + 5),
                    std::string("Package_1_for_") + identity}) {
                auto f = missing;
                f.emplace(replacement, w76::CbsResult{0, 0, 4, 4, 112});
                run(f, false, "reason=open-error");
            }
            for (auto state : {0u, 64u, 80u, 96u, 128u}) {
                auto f = good; f.at(identity).state = state;
                run(f, false, "observed_state=" + std::to_string(state) + " result=FAIL reason=not-installed");
            }
            for (auto error : {2u, 5u}) {
                auto f = good; f.at(identity).openError = error;
                run(f, false, "open_error=" + std::to_string(error) + " query_error=NOT_RUN");
                f = good; f.at(identity).queryError = error;
                run(f, false, "query_error=" + std::to_string(error));
            }
            auto f = good; f.at(identity).type = 1;
            run(f, false, "observed_state=unavailable result=FAIL reason=wrong-type");
            for (auto bytes : {0u, 3u, 8u}) {
                f = good; f.at(identity).bytes = bytes;
                run(f, false, "observed_state=unavailable result=FAIL reason=wrong-size");
            }
            f = good; f.at(identity).queryError = 234; f.at(identity).bytes = 8;
            run(f, false, "query_error=234"); // ERROR_MORE_DATA, not a valid DWORD.
        }
        // The old guard could accept installed KB-named subpackages without their primaries.
        Fixture subpackages;
        for (const auto& package : w76::baselinePackages)
            subpackages.emplace(std::string("Package_1_for_") + package.kb + "~31bf3856ad364e35~amd64~~1.0.0.0", w76::CbsResult{0, 0, 4, 4, 112});
        run(subpackages, false, "reason=open-error");
        std::cout << "PASS: " << scenarios << " exact CBS fixture scenarios; native registry execution NOT RUN\n";
        return 0;
    } catch (const std::exception& e) {
        std::cerr << "FAIL: " << e.what() << '\n'; return 1;
    }
}
