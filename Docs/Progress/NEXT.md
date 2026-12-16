# NEXT — точка продолжения (пишется по AD.1 при окончании сессии/контекста)

Обновлено: 2026-12-16 (UTC). Ветка: `arena/273139c8-klon`.

## Аппаратные правки итоговой сборки (бета-тест, 2026-12-15)

Замечания с устройства беты → правки внесены без ожидания повторной аппаратной
проверки (проверка будет по итоговому APK):

1. **Инверсия стрелок** (← поворачивал вправо): карта ввода была верна
   (KEY_LEFT=4194319→steer_left), но `apply_arcade_forces` считал
   `desired_yaw = steer×1.9`, а положительный yaw в Godot = поворот ВЛЕВО
   (правило правой руки). Фикс: минус в `desired_yaw` (`base_car.gd`) —
   одной правкой чинятся стрелки/клавиши/◀▶/геймпад/слайдер И ИИ-соперники.
2. **Наклон не работал**: с Godot 4.3 `input_devices/sensors/enable_accelerometer`
   по умолчанию false → `get_accelerometer()` = Vector3.ZERO на Android.
   Фикс: `sensors/enable_accelerometer=true` в project.godot + знак сенсора
   (чтение «вверх прибора»: крен вправо = −X экрана) в новом
   `ControlSettings.tilt_to_steer()` + мёртвая зона0.10 + сглаживание
   в `player_car` (lerpf dt×12). Ось X = горизонталь экрана во всех
   ориентациях (Godot ремапит по display rotation — проверено по исходнику
   `GodotInputHandler.java`).
3. **Не тронуто** (работало): автогаз, touch-кнопки ГАЗ/тормоз/нитро/пауза,
   запуск карьеры.

Регрессия: новый `tests/test_steer_sign.gd` (карта ←/→, флаг акселерометра,
знак yaw для steer±1), `test_controls` — наклон вправо −4.9→+0.5, мёртвая
зона, крен −9.8→+1. CI stage-2 = **19 тестов**.

4. **Сетка до «ПУСК!»** (побочный эффект фикса ИИ): соперники раньше ехали
   уже на отсчёте3.4с и врезались в стоящего игрока (v0≈5 м/с в
   `test_nitro_pushes_without_throttle`). Фикс: `race._set_cars_held(true)`
   в конце `_spawn_cars`, снятие при переходе в RACING и в
   `debug_finish_race`; игрок при этом всегда мог ждать отсчёт на месте.

**Итоговый зелёный прогон: CI `49874493209` @ `93c2063`** —19 тестов,
дымы, APK `KaskadRacing-technical-android-93c2063194dbf318189a7609310231ba635bf115`
(артефакт Actions,7 дней). Статус: **итоговая версия собрана — аппаратная
проверка по итоговому файлу**.

## Спека-006 «полная сборка» — ВЫПОЛНЕНА (2026-12-16): статус «готов к аппаратной проверке»

- Все вехи закрыты, финальный зелёный CI **`49856463536`** (commit `c245891`,
  18 headless-скриптов + дымы + APK). Прогоны по вехам: M1 `49823608702`,
  M2 `49830926124`, M3 `49836078283`, M4 `49839639731`, M5 `49853184152`,
  M6 `49856463536`. Отчёт: `specs/006-full-assembly/report.md`; план:
  `plan.md`; задачи T001–T007 [x].
- **M1 пауза/навигация**: HUD ⏸, оверлей (ПРОДОЛЖИТЬ/С НАЧАЛА/В ГАРАЖ),
  `get_tree().paused`, Android back идемпотентен (GO_BACK приходит дважды),
  garage→boot→quit; `config/quit_on_go_back=false`; `test_pause`.
- **M2 спецсобытия**: `scripts/special_events.gd` —32 события Z.SE из спеки,
  ротация окнами (якорь 2026-01-01), архив в профиле + повтор отдельной
  попыткой (пин от ротации), аренда-машина, свои трассы, награды
  car/cash/part/vinyl (gold→cash×10); `test_special_events`.
- **M3 звук**: автолоад `Sound` (`sound_manager.gd`) — PCM-синтез без ассетов:
  мотор3 слоя pitch1→2, нитро/скрип/ветер/сирена, SFX+джинглы, процедурная
  музыка, шины Music/SFX, ducking, громкость в `user://audio_settings.json`;
  `test_sound`.
- **M4 управление**: `control_settings.gd` —4 схемы (стрелки/наклон/руль-
  слайдер/геймпад RT-LT-A-B-stick-Start), чувствительность0.5–2×, инверсия,
  автогаз, вибрация (`Input.vibrate_handheld`, `permissions/VIBRATE=true`),
  пауза Start/P; настройки в гараже; `test_controls`.
- **M5 режимы**: кнопки ДРИФТ (60с, очки ×1..×5, звёзды5k/15k/30k →
  200/600/1200/2000₡) и КУГ (время на круг, соло, призрак лучшего круга);
  `prof.pending_mode`; `test_modes` (+watchdog90с).
- **M6 тюнинг**: `tuning.gd` —6 слотов ур.1–5 (2000…15000₡, до+20%),
  setup прижим/передатка, визуал (20 цветов/неон/тонировка/спойлер/диски) —
  применяется в гонке, секция ТЮНИНГ в гараже; `test_tuning`.
- **Ключевые уроки006**: в SceneTree-скрипте нет `get_tree()` (это Node);
  `NOTIFICATION_WM_GO_BACK_REQUEST` квалифицировать через `Node.`; автолоады
  (и их `_ready`) регистрируются после первого кадра в `--script` — спавн
  сцен/`load` garage только после `await`; гонка читает узел «Profile»
  (дубликат имени ломает мост pending_mode); `Input.vibrate_handheld` (не OS);
  `PackedByteArray.append_array` (blit_array нет); CI-диагностика — check-runs
  annotations; тесты с ротацией фиксируют серию пином (детерминизм по дате).
- **Аппаратная проверка**: APK артефакта
  `KaskadRacing-technical-android-c245891…` (7-дневный доступ), установка
  `adb install -r`, хеш — `sha256sum -c …apk.sha256`; чек-лист: пауза+back,
 32 события/архив/аренда, звук/громкость,4 схемы+вибрация, дрифт/куг,
  тюнинг в гараже и статы в гонке.


## Что сделано на этой итерации

- Проверены доступы: репозиторий `georgblya-rgb/Klon` публичный, auth `gh` работает, квота Actions для публичного репозитория бесплатна.
- Зафиксирована причина отказа от Unity (AC.2): ран `49631343610` ветки `arena/176f7d1a-klon` упал на Preflight — нет секретов активации Unity Personal; секреты в чате не запрашиваются (AD.1), покупка запрещена (AC.1). Чужая ветка и её работа сохранены (AD.1).
- Создан Android-only проект **Godot 4.8-stable**: `project.godot`, `export_presets.cfg` (только Android, minSdk 34, arm64-v8a, Gradle-путь), техническая сцена `scenes/technical_boot.tscn` с явной маркировкой «ТЕХНИЧЕСКАЯ СБОРКА — НЕ ФИНАЛЬНАЯ ИГРА», headless-тесты `tests/test_runner.gd`.
- CI: `.github/workflows/android-ci.yml` — закреплённые версии, импорт, smoke, тесты, ephemeral-подпись keytool, экспорт, автопроверки (apksigner/badging/ABI/debuggable), SHA-256, артефакт на 7 дней с инструкцией скачивания.
- Документация: `Docs/CI/Toolchain.md` (версии, решение, инструкция), `Docs/Spec/*` (конституция/спецификация/план/задачи — ручной аналог Spec Kit по AD.2).
- Установлены скиллы и инструменты по запросу владельца (2026-12-15): каталог `gamedev-skills` (82 скилла + router) в `.agents/skills/`, `android-profiler` из `github/android/skills`, **Spec Kit** (`specify` + `.specify/` + конституция + фича `specs/001-stage-1-technical-apk/` со spec/plan/tasks), **graphifyy** (`graphify extract . --code-only`). Инвентарь, статус 14 запрошенных скиллов и команды перестановки: `Docs/Tools/Skills.md`; пины каталога: `skills-lock.json`. В Git не коммитятся только сторонние копии скиллов (`.gitignore`).
- **Этап 2 (вертикальный срез) — ВЫПОЛНЕНО, зелёный CI `49684128678` (коммит `0ac7c2a`)**: `scripts/` (profile с энергией AB.3/атомарными транзакциями/журналом requestId, ads_stub, car_body/base_car/player_car/ai_car, track со сглаженным кольцом, chase_cam, hud, touch_pad_button, thrust_scale, race), `fx/wet_road.gdshader`, `scenes/race/race.tscn`, `scenes/technical_boot` расширен (гонка/энергия/реклама-заглушка). Тесты: profile 8, track 5, race_flow 4 (async), compile_shaders, test_scripts_compile; workflow: Stage-2 tests, дым гонки 400 кадров, frame probe (p50=13.82ms p95=20.73ms FRAME_BUDGET_OK — НЕ=device FPS), проверки «нет рекламы» в Verify APK.
- **APK этапа 2**: SHA-256 `f5eb9f2e387b21e12bc937c8af0bbc8052f4ecf5426f0031d10b6dd987a2f39a`, 71 969 673 байт, артефакт `KaskadRacing-technical-android-0ac7c2ad0efa213fa24df501edd3f97121ee640f`.
- **Ключевые фиксы этапа 2** (уроки для продолжения): `Object.get` 2 арг — только Dictionary; в SceneTree `--script` `add_child` откладывает `_ready` до первого кадра → `await physics_frame`; ожидания в тестах по игровому времени (`race_time_s`/фазе), не по кадрам; контактное трение машин 0 (аркадные grip/brake — силами; 0.85×g≈8.3 гасил тягу); `can_sleep=false` (спящий RigidBody игнорирует силы); ручки Catmull-Rom `/6` (0.5 давали перелёт); старые 16 точек трассы давали угол 154° на старте → заменены на гладкое 15-точечное кольцо (повороты ≤39°); `root` вне дерева → `get_tree().root`; диагностика падений через `gh api …/check-runs/<job>/annotations` (логи артефактов при падении до экспорта недоступны).
- **Этап 2.5 (вертикальный сценарий прогресса) — ВЫПОЛНЕНО, зелёный CI `49692600931` (коммит `105026b`, все шаги ✓, включая смоук гаража)**:
  - `scenes/garage/garage.tscn` + `garage.gd` — хаб: витрина 3 машин («Наличные/Чертежи» + источник, AA.4), кнопка рекламы disabled «Пока недоступно», блок спецсобытия (билеты/узлы/звёзды/награда), статистика и навигация.
  - `scripts/event_service.gd` (Y.5): 8 полей инстанса, состояния Announced→EntryOpen→Registered→InProgress→RewardReady/Expired→Archived, билеты cap 6 +1/2100 с (включительный тик, без клэмпа назад), AttemptId: резерв на commit, возврат до управления, погашение на контроле, ledger идемпотентности, tail window +5 мин, компенсация500 без второй выдачи, `restart_from_archive`.
  - Режим события в `race.gd` (без основной энергии; отсчёт→confirm; финиш→`complete_node` без карьерной награды; выход до отсчёта→возврат), HUD `status_label`, `player_car` скорости из каталога (`max_speed`/`base_accel`), `MENU_SCENE`=гараж, boot-кнопка «ГАРАЖ И СТАРТ».
  - Тесты: `test_event` (6), `test_vertical_scenario` (E2E AA.7 п.3: свежий→2 гонки→покупка→рестарт→выбор→событие→Archived→повтор с компенсацией→энергия/реклама), `test_event_race_mode`; каталог/выбор — в `test_catalog_profile`; 8 файлов в цикле CI.
  - Ключевые фиксы: снимок cash — ДО второго claim; рестарт сейва — ПОСЛЕ завершения узла; `:=` на Variant-членах (явные типы); `hud.status_label` (старого `race_status_label` не существовало).
- **Этап 2.6 (контент: Части 9/10/14) — ВЫПОЛНЕН, три зелёных прогона CI**:
  - **36 машин** по таблице спеки 10.2 (`car_catalog.gd`): классы D–S, конвертация статов (maxSpeed=topSpeed/3.6, accel=27.78/0-100), grant-гейт (gift/purchase), A/S=10 чертежей; стартовый подарок `ar_kromka`, покупная цель `ar_skat` (3 000), приз события `ka_ebb`. CI `49695722276`.
  - **6 трасс** по Части 14 (`Track.VARIANTS` + `variant_points`): Соляная арка/Якорные доки/Ветряной виадук/Каменное кольцо/Приливный тоннель/Охровый уступ — метаданные (тип/сложность/длина/погода) + геометрия колец (повороты ≤50°); `race.track_variant`. CI `49696980697`.
  - **Карьера 50** по Части 9 (`career_service.gd`): 5 глав ×10, цепочка открытия (≥1 звезда), `stars_for` по targetPlace, награды главы 1 дословно (12 800 ₡), вехи-машины 10/20/30/40/50 с компенсацией 500, `career_progress` в сейве v2; гараж: статистика N/50/звёзды + кнопка, гонка: трасса события, финиш → `complete_career_event`. CI `49698387405`.
  - **Аудит**: `Reports/Economy/slice-audit.md` (VERIFIED-метрики: 184 200 ₡ карьеры, 3 гонки до первой покупки; −30% к референсу — UNVERIFIED).
  - spec-004 (`specs/004-stage-2-6-content/`): spec/plan/tasks, T001–T013 [x].
- **Скилл ponytail установлен** (`.agents/skills/ponytail/SKILL.md`, MIT, `DietrichGebert/ponytail`) — режим минимального полного дифа; записан в `Docs/Tools/Skills.md` (#15).

## Команды

```bash
git push origin arena/273139c8-klon        # публикация ветки -> триггер CI
gh run list --repo georgblya-rgb/Klon --limit 5
gh run view <run-id> --log-failed           # диагностика упавшего шага
gh run download <run-id> -n KaskadRacing-technical-android-<sha> -D out/
sha256sum -c out/KaskadRacing-technical.apk.sha256
adb install -r out/KaskadRacing-technical.apk
```

- **Этап 2.6 (финал)**: зелёный ран `49699318807` (`5f98d3c`); APK SHA-256 `aa975764792257a1ec070b97051ab5b69a1a734e6b32f12e2f2305dec0fe826f`, 72 036 672 байт, артефакт `KaskadRacing-technical-android-5f98d3cde7107a675a0230790bbc7591b7e0bc5c`.

## Результаты / хэш APK

- **Статус этапа 1: ВЫПОЛНЕНО.** Зелёный прогон CI `49659481360` (коммит `39f6e9d`, все 16 шагов ✓; предыдущие зелёные: `49658483101` @ `a6b4ad4`, `49657550317` @ `aa543b5`).
- **APK**: `KaskadRacing-technical.apk`, 71 882 758 байт (~68.5 MiB; в артефакте ZIP ~27 MiB — .so ужимаются).
- **SHA-256 APK** (сборка `39f6e9d`): `900c530f71bd236197b24ea88c89595ef2f86897c9ae919fb3ec24d5ca1f03e9`
  (каждая пересборка даёт новый хэш — актуальный публикуется аннотацией `APK SHA-256:` в последнем зелёном ране; в репозитории оставлен ровно один артефакт, дубликаты старых ранов удалены).
- **Артефакт**: `KaskadRacing-technical-android-39f6e9d746883039a2bb867868115b3eb8d8e4ad` (ZIP 27 062 389 байт, хранение 7 дней).
- **Проверки в ране**: apksigner (v2) ✓; badging: package `com.kaskad.nightracing`, `versionCode='1'`, `minSdkVersion:'34'`, `targetSdkVersion:'36'`, `native-code: 'arm64-v8a'`; в манифесте `minSdkVersion=34`; нативные .so только `lib/arm64-v8a/`; `debuggable` не установлен (release); smoke-сцен 300 кадров без ERROR; GDScript-тесты 5/5.
- **Скачивание**: `gh run list --repo georgblya-rgb/Klon --limit 1` → последний зелёный ран → Artifacts → `KaskadRacing-technical-android-<sha>` → `sha256sum -c` → `adb install -r` (подробно: `Docs/CI/Toolchain.md` и `DOWNLOAD.txt` в артефакте).

- **Этап 2.5**: зелёный ран `49692600931` (`105026b`); APK SHA-256 `56f38a97e640fb6d03db62dbf1a4361b175c891e4475ff907fa6aa556fa6f070`, 72 017 908 байт, артефакт `KaskadRacing-technical-android-105026b7af8518b5c5d07d1f1fa6217e27d92def`.

## Этап 2.7-багфикс (нитро + скролл гаража) — 2026-12-15

Дефекты с устройства (APK `634b8b2`): «Нитро не ускоряет машину» и «Список
машин не листается». Спека `specs/005-nitro-scroll-fixes/` (spec-kit).

- **Нитро**: `tick_nitro` не уменьшал `nitro_left_s` (буст не истекал/не
  ощущался), краевой конвейер терял нажатия → level-семантика `held` каждый
  физшаг; drive floor 0.55 (толчок и без газа); FOV-кик +10 (76); emissive
  пламени «NitroFlames» на хвосте (toggle по `nitro_active`).
- **Гараж**: `refresh()` перестраивал карточки каждую секунду (`free()` обрывал
  drag) + `mouse_filter=STOP` у панелей съедал тач → сигнатуры `_cars_sig`/
  `_event_sig` (пересборка только по изменению), временные строки отдельно
  (`_update_event_info`), `IGNORE` у некликабельных контролей, preserve
  `scroll_vertical`, явный `emulate_mouse_from_touch=true`.
- **Тесты**: `test_nitro.gd` (3 кейса: touch-путь, boost ratio >1.4×, drain
  ~2 c, кулдаун 4.5 c, drive без газа, FOV 76), `test_garage_scroll.gd`
  (3 кейса: стабильный refresh, rebuild по profile_changed, IGNORE/STOP,
  extent, preserve). Цикл CI: 9 → 11 скриптов.
- **Результат**: ран `49813839445`/`2ab5a7f` **GREEN** (11 тестов + оба
  smoke + Upload); артефакт
  `KaskadRacing-technical-android-2ab5a7f7a81a3852068ed7caaed6737d8c69909b`
  (zip 27 228 379 B; sha256 APK не извлечён — host артефактов вне allowlist
  песочницы).
- graphifyy прогнан (`extract --code-only`): экстрактор не парсит GDScript
  (16/83) — связи фичи верифицированы grep'ом (ограничение в Docs/Tools/Skills.md).

## Следующая задача

**Следующий этап по спеке — остановка перед аппаратной проверкой** (п.4 Шага:
расширение завершено: режимы/машины/события/трассы среза есть; тюнинг Части 13,
32 спецсобытия Части 11 и полный UI Часть 15 — кандидаты следующих этапов по
приоритету после QA). Требуется **владелец**: установка последнего APK на
Dimensity 8300-Ultra, заполнение `Reports/Performance/fps-scenario.md`
(Vulkan, Perfetto FrameTimeline), ручной прогон AA.7 п.3 на устройстве.
Эмулятор — только smoke. Всё без устройства остаётся UNVERIFIED.

## Статус вех (по Y.7)

- Этап 1 (Android-only репо + зелёный pipeline + APK): **Verified** (раны `49664702985`/`49684128678`).
- Этап 2 (вертикальный срез гонки): **Implemented + CI-Verified**; аппаратный FPS-гейт: **Planned/UNVERIFIED** (нет устройства).
- Этап 2.5 (прогресс + спецсобытие): **Implemented + CI-Verified** (ран `49692600931`); аппаратная часть (touch-FPS в гараже/событии): **UNVERIFIED**.
- Этап 2.6 (каталог 36 / трассы 6 / карьера 50): **Implemented + CI-Verified** (раны `49695722276`, `49696980697`, `49698387405`); экономический аудит: отчёт есть, сравнения −30% **UNVERIFIED**.
- 32 спецсобытия (Часть 11), тюнинг (Часть 13), полный UI (Часть 15), визуальное ревью: **Planned**.
- Реклама: NotConfigured, кнопка видима и неактивна — **Verified** (проверка в CI Verify APK).

## Аудит TXT V6 FINAL + добивка объёма (2026-12-15)

Сверка с исходным промптом → `specs/006-full-assembly/spec.md` (раздел
«Аудит соответствия TXT V6 FINAL»): матрица ✓/⚠️/❌. Добавлено в этом коммите:
- **Спринт** (1 круг, 3 соперника) и **Циркулярная** (3 круга, 4 соперника) —
  кнопки в гараже, `_laps`/`_rival_count` в race,4-й соперник на сетке.
- **Rubber-band** у ИИ (`ai_car.rubber_anchor` → gap×0.15, кламп ×0.90…1.15).
- **Палитра52 цвета, диски20** (Часть13), свотчи — HFlow (перенос строк).
- Тест `test_content_volume` — CI-loop = **20 тестов**.
Осталось (дорожная карта в спеке): Дрэг/Погоня/Дейли/Сезон, локализация,
достижения/лидерборды, винилы-редактор, XP; аппаратное — UNVERIFIED (AD.3).
