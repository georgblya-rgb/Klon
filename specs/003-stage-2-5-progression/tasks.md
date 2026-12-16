# Tasks: Этап 2.5 — вертикальный сценарий прогресса

## 1. Данные и профиль

- [x] T001 `scripts/car_catalog.gd`: 3 машины (S.001 подарок / D.001 покупная 1500+3 / E.001 призовая), поля витрины (Наличные/Чертежи/источник/balanceStatus), хелперы `get_car`, `all_ids`.
- [x] T002 `profile.gd` v2: `selected_car_id` + `select_car()` (валидация по owned), стартовый подарок S.001 (fresh/reset/load-дефолт), `try_purchase_car` через каталог, event_state в capture/apply (инстанс/билеты/прогресс/ledger/journal), pendingEventAttempt с возвратом билета при загрузке, миграция v1→v2.
- [x] T003 `tests/test_catalog_profile.gd`: подарок, отказы покупки без изменения баланса, атомарность+журнал, выбор/валидация, reload-персистентность, билеты-реген в профиле (cap/2100с), pending-возврат.

## 2. Спецсобытие

- [x] T004 `scripts/event_service.gd`: определение `Z.EVT.SERIES.001` (3 узла, «короткая серия», objectives/rewards/stars), instanceId-поля, state machine (Announced→…→Archived/Expired), билеты (резерв на controlled start, refund до управления), `begin_attempt`/`confirm_attempt`/`cancel_attempt`, `complete_node` (ledger-идемпотентность по attemptId, награды узла), `claim_rewards` (выдача E.001 или компенсация 500), закрытие по closesAtUtc, журнал для «прошло».
- [x] T005 `tests/test_event.gd`: состояния, cap6/+1 за 2100с, резерв/возврат/pending-загрузка, попытки без энергии, идемпотентность ledger, выдача/компенсация/архив без второй выдачи, Expired.

## 3. UI и гонка

- [x] T006 `scenes/garage/garage.tscn` + `garage.gd`: витрина (карточки машин, две суммы, источник, покупка с причиной отказа), выбор машины, карточка события (состояние/билеты/узлы/кнопки), энергия + «Восстановить за рекламу» неактивна, кнопки «Гонка»/«Назад».
- [x] T007 Связка: boot RaceButton → гараж; HUD меню race → гараж; race: параметры выбранной машины из каталога; режим события (без энергии, награда узла, статус в HUD).
- [x] T008 `tests/test_vertical_scenario.gd` (R4.1): свежий профиль → гонки → накопление → покупка (+отказы) → reload → выбор → событие до Archived (включая компенсацию) → энергия/реклама-проверки.

## 4. CI и документация

- [x] T009 Workflow: добавить три скрипта в шаг Stage-2 tests; YAML валиден.
- [x] T010 `Docs/Design/event-slice.md` (контракты Y.5/Z.0 в коде), обновить Status/NEXT.md.
- [x] T011 **Верификация**: зелёный прогон CI `49692600931` на коммите `105026b` — все шаги ✓ (включая смоук гаража); Status и NEXT.md обновлены.

## Order

T001→T002/T003 → T004/T005 → T006/T007/T008 → T009 → T010 → T011 (verdict).
