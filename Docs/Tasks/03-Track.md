# Задача 03 — Трасса и графика (один ночной маршрут)

**BASE:** см. `Docs/Architecture/AgentContract.md` §1.2 (`BASE_BRANCH`/`BASE_SHA`). Приложи базовый коммит/архив + `AgentContract.md` §2.3, §3.1 + V6 Части 5, 14, 15.

**ЦЕЛЬ:** Один ночной городской маршрут («Соляная арка», `salt_arc`): читаемый ночной сектор, локальные отражения/неон/мокрый сектор, стресс-участок. Реализация интерфейсов трассы §3.1, `Tracks.json` по схеме, паспорта ассетов.

**МОЖНО МЕНЯТЬ (TRACK_ALLOWED_PATHS):**
- `Assets/Art/Tracks/` (модели, материалы, текстуры этой трассы)
- `Assets/Prefabs/Tracks/` (префабы трассы: дорога, барьеры, фонари, здания, арки)
- `Assets/Scenes/Track_SaltArc.unity` (арт-сцена трассы)
- `Assets/Data/Tracks.json` — содержимое записи `salt_arc` (схему не менять)
- `Docs/Rights/` (`AssetRegister.csv` — записи своих ассетов, паспорта)

**НЕ ТРОГАТЬ:**
- Контроллер гонки (`RaceCore`/`Input`/`Vehicle`), CI, `Assets/Settings/` (URP-ассет целиком — только патч), общий SceneList, `ProjectSettings/*`, `Packages/manifest.json`, `00_Boot.unity`, `01-05` сцены меню, `Assets/Scripts/Core/`, физику машины.

**КРИТЕРИЙ (сдача):**
- Трасса регистрирует якоря чекпоинтов через `RegisterCheckpoint`/`Tracks.json` (позиции, радиусы, `IsFinish`). Переименование объектов сцен не ломает гонку. Прогресс `GetProgress` 0..1 растёт по чекпоинтам, `IsWrongWay`/`GetNextCheckpoint` работают.
- Ночной визуал: baked lighting (не realtime на всё), неон/локальные отражения, мокрый сектор, один Directional Light, туман, draw calls <150 на трассе, ассеты ≤2048, ASTC. Статика объединена (Static Batching/SRP Batcher).
- Данные `salt_arc` в `Tracks.json` по схеме §3.1: `id`, `name`, `length`, `type`, `checkpoints`, `spawnPoints`, `nitroPickups`, `driftZones`, `waypoints`, `difficulty`, `unlockLevel`. Единицы: метры, градусы.
- `Docs/Rights/AssetRegister.csv`: для каждого ассета — источник, автор, лицензия, URL/дата проверки, статус. `Pending/Unknown/Expired` запрещает публичную упаковку (AB.2). Чужие бренды/ассеты/шрифты/музыка — запрещены (AB.1).
- Не обещай 90+ FPS: статус device QA — `UNVERIFIED` до теста на телефоне (AD.3). Не пиши про «проверено на устройстве».

**КАК ВЕРНУТЬ:**
```
BASE: <коммит>
RESULT: <коммит ветки/PR/ZIP>
FILES: <что добавлено/изменено>
INTEGRATE: <порядок, подключение сцены, какие ассеты>
VERIFIED: <проверка, команда, PASS/FAIL>
UNVERIFIED: <что не проверено (в т.ч. FPS на устройстве)>
BLOCKER: <что мешает, что нужно>
NEXT: <следующий шаг>
```
Плюс `DELIVERY.md` + заполненный `AssetRegister.csv`. Если ZIP — только изменённые файлы, без `Library`/кэшей/секретов.
