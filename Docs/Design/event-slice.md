# Спецсобытие и гараж — вертикальный сценарий (этап 2.5)

Контракты: AA.4 (витрина/атомарная покупка), AA.7 п.3 (сценарий целиком),
Y.3 (выбор машины), Y.5 (состояния/билеты/попытки), Z.0 («короткая серия»).

## Карта требований → код

| Требование | Код | Тест |
|---|---|---|
| Каталог 3 машин, подарок/покупка/приз | `scripts/car_catalog.gd` | `test_catalog_profile` |
| «Наличные X / Y» + «Чертежи A / B» + источник | `scenes/garage/garage.gd` (`_rebuild_cars`) | смоук гаража в CI |
| Атомарная покупка + журнал requestId | `profile.try_purchase_car` | `test_atomic_purchase`, `test_purchase_via_catalog` |
| Выбор машины, валидация, рестарт сейва | `profile.select_car`, `selectedCarId` | `test_selection_persists_and_validates` |
| Стартовый подарок (выдача, не покупка) | `profile._ensure_roster` | `test_starter_gift_and_selection` |
| Инстанс события (8 полей Y.5) | `event_service.ensure_instance` | `test_instance_and_states` |
| Состояния Announced→…→Archived/Expired | `event_service.catch_up/register/claim/archive` | `test_instance_and_states`, `test_expiry_and_tail_window` |
| Билеты cap 6, +1/2100 с, без клэмпа назад | `event_service.catch_up` (паттерн AB.3) | `test_ticket_cap_and_regen` |
| Резерв на controlled start, возврат до управления | `reserve/confirm/cancel_attempt` + возврат в `profile.apply_state` | `test_reserve_confirm_cancel`, `test_event_state_default_and_pending_refund` |
| Серия без основной энергии | `race._ready` event-ветка | `test_event_race_mode` |
| Абсолютные финиши, бот не замедляется без ввода | `NODES.targetPlace`, AI-скорость не зависит от ввода игрока | `test_node_completion_and_idempotency` |
| Ledger идемпотентен по attemptId | `event_service.complete_node` | `test_node_completion_and_idempotency` (повтор = no-op) |
| Машина за все узлы; звёзды — бонус | `claim_rewards` | `test_full_series_claim_and_archive_restart` |
| Компенсация500 без второй выдачи; повтор из архива | `claim_rewards` + `restart_from_archive` | там же + E2E |
| Tail window +5 мин | `complete_node` expired_tail | `test_expiry_and_tail_window` |
| Сценарий AA.7 п.3 целиком | — | **`tests/test_vertical_scenario.gd`** |
| Реклама NotConfigured, кнопка неактивна | `scripts/ads_stub.gd`, гараж/HUD кнопки disabled | `test_ads_not_configured`, E2E |

## Режим события в гонке (R3)

1. Гараж: `reserve_attempt` → билет списан, `pendingAttempt` записан → переход в `race.tscn`.
2. `race._ready`: наличие `pendingAttempt` ⇒ event-режим: без `begin_race_start`,
   статус-строка «СПЕЦСОБЫТИЕ · узел N/3» (HUD `status_label`).
3. Конец отсчёта ⇒ `events.confirm_attempt` (появление управления — билет остаётся списанным).
4. Выход до отсчёта ⇒ `cancel_attempt` (возврат); при перезагрузке сейва — возврат в `apply_state`.
5. Финиш ⇒ `complete_node(rank)` — награда узла, БЕЗ `grant_race_rewards` (без двойного дипа).
6. Retry в event-режиме ⇒ назад в гараж (новая попытка резервируется там).

## Сейв (v2)

Один атомарный файл: энергия + `selectedCarId` + `eventState`
{instance, status, tickets, progress, ledger, pendingAttempt/Node, activeAttempt,
claimed, journal}. Миграция v1→v2 — оверлей дефолтов (`test_save_migration_v1`).

## Ограничения среза (честно)

- Одно событие вместо 32; узлы-гонки — тот же race.tscn (режим), не отдельные трассы.
- Золото/запчасти/билеты «контрольных вех» не реализованы (вне этапа).
- «Прошло» — журнал в сейве, не отдельный экран архива.
- Сравнение −30% активного времени (Y.3) — UNVERIFIED до референсных данных.
