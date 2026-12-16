# Tasks: Этап 2 — вертикальный срез

**Input**: `specs/002-stage-2-vertical-slice/` (spec/plan) · **Prerequisites**: этап 1 зелёный (run `49664702985`)

**Status**: Implemented — ожидается зелёный прогон CI (обновить после верификации).

## Phase 1: Setup (общая инфраструктура)

- [x] T001 `project.godot`: автолоад Profile, `physics_interpolation=true`, input actions (steer/throttle/brake/nitro), имена слоёв, тики 60
- [x] T002 `scripts/profile.gd`: энергия AB.3 (12/480 с/UTC-догон/резерв-журнал), экономика AA.4, JSON-сейв tmp+.bak, version=1
- [x] T003 `scripts/ads_stub.gd`: NotConfigured-интерфейс (AA.5), без сети

## Phase 2: Foundational (трасса и машины)

- [x] T004 `scripts/track.gd`: закрытый сплайн (собственный план кварталов), полотно ArrayMesh, стены-сегменты, пол, старт-ворота, фасады/вывески/фонари (бюджет: без теней), секторы/подсказка поворота, сетка стартов
- [x] T005 `fx/wet_road.gdshader`: маски намокания (2 октавы шума по миру), локальная roughness-вариация, бело-янтарная разметка, без планарных проходов
- [x] T006 `scripts/car_body.gd` + `Docs/Design/car-slice.md`: процедурный оригинальный кузов (AB.1), раздельные материалы
- [x] T007 `scripts/base_car.gd` + `player_car.gd` + `ai_car.gd`: физика в фикс. шаге, CCD/speed-cap, axis-lock, дрифт-сцеп, edge-очередь нитро, прогресс/круги, respawn-якорь
- [x] T008 `scripts/chase_cam.gd`: собственная ветвь, 1-exp сглаживание, FOV-кик нитро, hard-cut

## Phase 3: User Story 1 — Полноценная гонка (P1) 🎯

- [x] T009 `scripts/race.gd` + `scenes/race/race.tscn`: фазы BLOCKED→COUNTDOWN→RACING→FINISHED, окружение ночь/туман/луна, спавн 1+3+5, позиции, круги (3), таймер
- [x] T010 `scripts/hud.gd` + `touch_pad_button.gd` + `thrust_scale.gd`: асимметрия (скорость/вертикальная шкала/блок сектора), мультитач-зоны, маркер сборки, оверлей результата
- [x] T011 Финиш: позиция/время/лучший круг/награды, «Ещё раз»/«В меню»; тяжёлый материал: мокрый асфальт + свет + трафик + нитро в одном прогоне
- [x] T012 Mid-track restart: HUD «⟲» → последний якорь, сброс импульсов/latch, без засчёта финиша

## Phase 4: User Story 2 — Сохранение и экономика (P2)

- [x] T013 Гейт старта: `begin/confirm/cancel` резерва (идемпотентно), выход до confirm → возврат
- [x] T014 Экран нехватки: количество/цена/время + кнопка «Восстановить за рекламу» disabled «Пока недоступно»; панель энергии и кнопка — в меню (два состояния AB.4)
- [x] T015 Награды: Cash 800–1000 по позиции + 2 целевых чертежа (гарантированный источник = эта гонка); покупка Z.CAR.D.001 (1500/3, UNVERIFIED) атомарно, остаток чертежей сохраняется
- [x] T016 Сохранение владений/лучших кругов/журналов через рестарт (save_now на границах)

## Phase 5: User Story 3 — Честный FPS (P3)

- [x] T017 `Reports/Performance/fps-scenario.md`: устройство, команды Perfetto (android-profiler), пороги AA.2, шаблон отчёта; статус **UNVERIFIED**
- [x] T018 `tests/frame_probe.gd` + шаг CI: регрессия скриптов/физики с пометкой «не зачёт AA.2»

## Phase 6: Tests & CI (честная верификация)

- [x] T019 `tests/test_profile.gd`: таблица AB.3 (7:59/8:00/24:00/95:59/96:00/11+2), резерв/refund, атомарная покупка (4 кейса), .bak-восстановление, NotConfigured
- [x] T020 `tests/test_track.gd`: сэмплы/окно nearest/сектора/сетка/дистанция
- [x] T021 `tests/test_race_flow.gd`: сборка сцены, отсчёт→RACING, движение игрока, прогресс соперников, HUD, финиш+награда, нехватка+disabled-кнопка
- [x] T022 `tests/compile_shaders.gd` + workflow: шаги Stage-2 tests, smoke гонки, frame probe, проверки «нет рекламы» (badging/манифест/исходники), YAML валиден
- [x] T023 **Верификация**: зелёный прогон CI `49684128678` на коммите `0ac7c2a` — все шаги ✓; Status и NEXT.md обновлены

## Dependencies

T001→T002/T003 → T004–T008 → T009–T016 → T019–T022 → T023 (verdict). Спецсобытие AA.7 (п.3 «завершение одного спецсобытия») — НЕ в этом срезе, Planned на этап 2.5/3.
