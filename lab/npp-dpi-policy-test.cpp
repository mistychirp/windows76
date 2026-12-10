#include "policy.h"
#include <cassert>
#include <cstdio>

int main()
{
	using namespace W76NppDpi;
	constexpr uint32_t incoming = 0x1234;
	unsigned attempts = 0, fallbacks = 0;
	const auto fallback = [&](uint32_t error) {
		assert(error == incoming);
		++fallbacks;
		return Reading<int>{19, 42};
	};
	const auto provider = [&](uint32_t error) {
		assert(error == sentinel);
		++attempts;
		return Reading<int>{17, sentinel};
	};
	const auto metricOkay = [](int x) { return x >= 0; };

	const auto disabled = dispatch(false, true, incoming, provider, fallback, metricOkay);
	assert(disabled.route == Route::unavailable && disabled.result.value == 19 && disabled.result.error == 42);
	const auto absent = dispatch(false, true, incoming, provider, fallback, metricOkay);
	assert(absent.route == Route::unavailable && attempts == 0 && fallbacks == 2);
	const auto unsupported = dispatch(true, false, incoming, provider, fallback, metricOkay);
	assert(unsupported.route == Route::outside_contract && attempts == 0 && fallbacks == 3);
	const auto routed = dispatch(true, true, incoming, provider, fallback, metricOkay);
	assert(routed.route == Route::provider && routed.result.value == 17 && routed.result.error == incoming);
	assert(routed.attempt.error == sentinel && attempts == 1 && fallbacks == 3);

	const auto zero = [](uint32_t e) { return Reading<int>{0, e}; };
	const auto validZeroMetric = dispatch(true, true, incoming, zero, fallback, metricOkay);
	assert(validZeroMetric.route == Route::provider && validZeroMetric.result.error == incoming);
	const auto zeroWindowDpi = dispatch(true, true, incoming, zero, fallback, [](int x) { return x > 0; });
	assert(zeroWindowDpi.route == Route::rejected && zeroWindowDpi.result.error == 42);
	const auto refused = dispatch(true, true, incoming,
		[](uint32_t) { return Reading<int>{0, 50}; }, fallback, metricOkay);
	assert(refused.route == Route::rejected && refused.attempt.error == 50 && refused.result.value == 19);
	const auto positiveWithError = dispatch(true, true, incoming,
		[](uint32_t) { return Reading<int>{144, 87}; }, fallback, metricOkay);
	assert(positiveWithError.route == Route::rejected && positiveWithError.attempt.value == 144);

	int original = 180, trial = original;
	const auto badRectangle = [&](uint32_t) { trial = 700; return Reading<bool>{false, 534}; };
	const auto oldRectangle = [&](uint32_t e) { assert(e == incoming && original == 180); return Reading<bool>{true, e}; };
	const auto rectangle = dispatch(true, true, incoming, badRectangle, oldRectangle, [](bool value) { return value; });
	if (rectangle.route == Route::provider)
		original = trial;
	assert(rectangle.route == Route::rejected && rectangle.attempt.error == 534 && original == 180);
	assert(sampledDpi(96) && sampledDpi(120) && sampledDpi(144) && sampledDpi(192));
	assert(!sampledDpi(0) && !sampledDpi(143) && !sampledDpi(240));
	std::puts("PASS 10 routing and target cases");
}
