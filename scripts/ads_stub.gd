class_name AdAvailability
extends RefCounted
## AA.5/AB.4: будущие интерфейсы рекламы. Текущий APK — NotConfigured по умолчанию.
## Никаких SDK, сетевых вызовов, ID. Кнопка «Восстановить за рекламу» в UI disabled
## и НЕ вызывает эти методы; методы существуют только как контракт на будущее.

const NOT_CONFIGURED: bool = false


static func is_reward_available() -> bool:
	return NOT_CONFIGURED


## Будущий rewarded: сейчас всегда отказ, без сетевых запросов.
static func request_reward(_placement: String) -> bool:
	return false
