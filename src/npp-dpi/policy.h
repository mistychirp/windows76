#pragma once
#include <cstdint>

namespace W76NppDpi
{
constexpr uint32_t sentinel = 0xe0760001;
enum class Route { provider, unavailable, outside_contract, rejected };

template<typename T> struct Reading
{
	T value{};
	uint32_t error{};
};

template<typename T> struct Decision
{
	Reading<T> result;
	Reading<T> attempt;
	Route route;
};

template<typename Provider, typename Fallback, typename Accept>
auto dispatch(bool ready, bool eligible, uint32_t incoming, Provider provider, Fallback fallback, Accept accept)
{
	using T = decltype(provider(sentinel).value);
	if (!ready || !eligible)
		return Decision<T>{fallback(incoming), {}, ready ? Route::outside_contract : Route::unavailable};

	const auto attempt = provider(sentinel);
	if (attempt.error == sentinel && accept(attempt.value))
		return Decision<T>{{attempt.value, incoming}, attempt, Route::provider};
	return Decision<T>{fallback(incoming), attempt, Route::rejected};
}

constexpr bool sampledDpi(unsigned dpi)
{
	return dpi == 96 || dpi == 120 || dpi == 144 || dpi == 192;
}
}
