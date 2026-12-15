# Задача 02 — Первая гонка (проходимый цикл)

**BASE:** см. `Docs/Architecture/AgentContract.md` §1.2 (`BASE_BRANCH`/`BASE_SHA`). Приложи базовый коммит/архив + `AgentContract.md` §3 (интерфейсы) + разделы геймплея V6 (Части 6, 7, 17).

**ЦЕЛЬ:** Первая проходимая гонка: старт → управление → машина → столкновение → чекпоинты → валидный финиш → события HUD → данные результата. Одна машина, тестовая геометрия (до получения арт-трассы).

**МОЖНО МЕНЯТЬ (RACE_ALLOWED_PATHS):**
- `Assets/Scripts/RaceCore/` (`RaceMode`/`SprintMode`, `RaceFlow`, `CheckpointSystem` логика, `TrackManager` логика)
- `Assets/Scripts/Input/` (реализация `IInputProvider`)
- `Assets/Scripts/Vehicle/` (`CarController`, `CarPhysics`, `CarStats`, камера)
- `Assets/Scripts/Tracks/` (логика чекпоинтов/пикапов)
- `Assets/Scenes/Test_Race.unity` (тестовая сцена)
- `Assets/Tests/` (EditMode/PlayMode тесты)

**НЕ ТРОГАТЬ:**
- Главный SceneList (`EditorBuildSettings.asset`), CI (`.github/workflows/`), URP-ассет целиком (`Assets/Settings/`), экономику/энергию, общие `ProjectSettings`, `Packages/manifest.json`, `Assets/Scenes/00_Boot.unity`, `Assets/Scripts/Core/` (только патчем), арт трассы (`Assets/Art/Tracks/`, `Assets/Prefabs/Tracks/`), `Assets/Data/Tracks.json` (только чтение).

**КРИТЕРИЙ (сдача):**
- Реализуй интерфейсы контракта §3 без переименования: `ITrackDataProvider`, `ICheckpointSystem`, `IInputProvider`, `IRaceFlow` (вызовы), `ICarState`, `IHudEvents` (события). Гонка не зависит от имён сцен/объектов.
- Управляемый старт: `3-2-1-СТАРТ`, блокировка до `START`, `OnRaceStart` один раз. Обязательные чекпоинты по порядку, пропуск = финиш не засчитан, `IsWrongWay`/`GetProgress` работают. Финиш → `FinishRace(RaceResults)` → `OnRaceFinish` один раз.
- Физика: SI, kinematic Rigidbody, FixedUpdate 50 Гц, велосипедная модель + slip angle, без `WheelCollider`, GC Alloc 0 (пулы, без LINQ/`new` в `Update`), события вместо polling.
- Ввод: Input Actions, touch pointer ID + timestamp, FixedUpdate-сэмплирование, очередь `NitroEdge`, схемы `Arrows`/`Tilt`/`SteeringWheel`/`Gamepad` через `IInputProvider`.
- Тесты: `Track_CheckpointsInOrder` (прогресс растёт), старт/финиш/пропуск чекпоинта. При отсутствии Unity собери проверяемую часть и явно отметь, что не компилировалось; не выдавай псевдокод за рабочую гонку.

**КАК ВЕРНУТЬ:**
```
BASE: <коммит>
RESULT: <коммит ветки/PR/ZIP>
FILES: <что добавлено/изменено>
INTEGRATE: <порядок, зависимости, инструкция подключения сцены>
VERIFIED: <проверка, команда, PASS/FAIL>
UNVERIFIED: <что не проверено>
BLOCKER: <что мешает, что нужно>
NEXT: <следующий шаг>
```
Плюс `DELIVERY.md` + инструкция подключения сцены. Не трогай главный SceneList/CI/URP/экономику/общие ProjectSettings.
