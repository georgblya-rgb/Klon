# Сдача задачи 03 — Трасса «Соляная арка» (`salt_arc`)

```
BASE: c4531a4dea8a49798b4fdcd29120163559e86055 (arena/7f864c01-klon)
RESULT: рабочая ветка arena/1cbcae31-klon (локальный/отправленный коммит — см. итоговый ответ)
FILES:
  - Assets/Scenes/Track_SaltArc.unity (новая сцена, 2400 м Sprint + 500 м WetNightSector_Heavy + монумент «Соляная арка»)
  - Assets/Data/Tracks.json (test_straight сохранён без изменений; добавлена запись salt_arc по схеме TrackData.cs)
  - Assets/Art/Tracks/Models/*.obj (14 оригинальных Wavefront OBJ мешей, 6480 треугольников суммарно)
  - Assets/Art/Tracks/Textures/*.png (16 процедурных бесшовных PBR текстур <=1024px, ~3.3 МБ, каждая <600 КБ)
  - Assets/Art/Tracks/Materials/*.mat (14 URP 14.0.11 Lit материалов, serializedVersion: 7, SRP Batcher)
  - Assets/Art/Tracks/MaterialMapping.md (таблица привязки текстур и материалов после генерации .meta)
  - Assets/Art/Tracks/TextureImportGuide.md (рекомендации ASTC / mipmaps / bake для Android)
  - Assets/Art/Tracks/DELIVERY.md (этот документ)
  - Assets/Prefabs/Tracks/*.prefab (8 модульных префабов Unity 2022.3)
  - Docs/Rights/AssetRegister.csv (55 записей Approved, 0 Pending/Unknown/Expired)
  - Docs/Rights/Track_SaltArc_Passport.md (паспорт оригинальности и происхождения)
  - Docs/Rights/Track_SaltArc_RoutePreview.png (схема маршрута сверху, вне Assets/)
INTEGRATE: см. разделы ниже
VERIFIED: статическая проверка JSON, геометрии, PNG, OBJ, Unity YAML, GUID, коллизий, чекпоинтов, света и границ — PASS (0 ошибок)
UNVERIFIED: открытие/импорт в Unity 2022.3.62f3, визуальная проверка рендера в URP, запекание lightmap/ReflectionProbe/Occlusion, реальный draw calls в Frame Debugger, производительность/FPS на Android 14 / Dimensity 8300-Ultra (Perfetto)
BLOCKER: в песочнице отсутствует Unity Editor; URP-ассет (Assets/Settings/) и EditorBuildSettings.asset принадлежат интегратору
NEXT: интегратор открывает проект в Unity 2022.3.62f3 -> генерирует/коммитит .meta -> привязывает текстуры/материалы по MaterialMapping.md -> добавляет Track_SaltArc.unity в EditorBuildSettings.asset -> запекает свет и пробы -> интегрирует RaceCore и запускает первый APK и будущий стресс-тест FPS на устройстве
```

---

## 1. Структура маршрута «Соляная арка» (`salt_arc`)

Оригинальный вымышленный маршрут в ночном индустриально-портовом городе **Соляные Ворота** (`Sprint`, точная длина `2400.0 м`, ширина полотна `18.0 м`, высота проезжей части `y = 0.0 м`, асфальтированные карманы `s = -45..0 м` и `s = 2400..2445 м` с торцевыми отбойниками):

1. `s = 0..300 м` — прямая «Портовые ворота» (направление `+Z`, `SpawnPoints[0] = (0, 0, 0, rotation: 0)`).
2. `s = 300..441.37 м` — правая дуга `R = 180 м, +45°` (`driftZones[0]`).
3. `s = 441.37..701.37 м` — промышленная прямая вдоль соляных отвалов.
4. `s = 701.37..872.41 м` — левая дуга эски `R = 140 м, -70°` (`driftZones[1]`).
5. `s = 872.41..952.41 м` — короткая связка `80 м`.
6. `s = 952.41..1096.40 м` — правая дуга выхода `R = 150 м, +55°` (курс `+30°`).
7. **`s = 1096.40..1596.40 м` — ТЯЖЁЛЫЙ НОЧНОЙ МОКРЫЙ УЧАСТОК `05_WetNightSector_Heavy` (`500 м` прямая)**: крытая стальная галерея из 20 пролётов, тёмный мокрый асфальт и оверлеи луж (`WetPuddle_Overlay`), плотные неоновые полосы (cyan/amber/magenta), городские башни с окнами-эмиссией по обоим бортам, `2` запечённые box-projected `ReflectionProbe` (`128`, `importance=2`), `10` запечённых акцентных источников и `6` дополнительных `Mixed` источников без теней для будущего теста бликов и FPS.
8. `s = 1596.40..1763.96 м` — левая дуга «Соляная арка» `R = 160 м, -60°` (`driftZones[2]`), на `s = 1651.4 м` трассу перекрывает монументальная двойная параболическая **«Соляная арка»** (пролёт `46 м`, высота `28 м`).
9. `s = 1763.96..2400.0 м` — финальная скоростная прямая к финишным воротам (`Checkpoint_09_Finish`, `s = 2400 м`, курс `-30°`).

Минимальный зазор между несмежными точками осевой линии: **142.9 м** (самопересечений нет).
Максимальный угол между направлением движения и вектором на следующий чекпоинт: **37.6°** (ложных `IsWrongWay` нет).

## 2. Как подключить маршрут к гонке (по `AgentContract.md` §3.1)

Код машины, `RaceCore`, `RaceFlow`, `Core`, `ProjectSettings`, `Packages`, `00_Boot.unity` и CI **не менялись**.

1. **Через `Tracks.json` (рекомендуемый основной способ для `TrackManager : ITrackDataProvider`):**
   - `Assets/Data/Tracks.json` содержит **две** записи: исходную `test_straight` (индекс `0`, не изменена) и новую `salt_arc` (индекс `1`).
   - Передача `trackId = "salt_arc"` в `StartRace(eventId, "salt_arc", carId)` / `LoadTrackAsync("salt_arc")` отдаст:
     - `length = 2400`, `type = ["Sprint"]`, `weather = "NightClear"`, `timeOfDay = "Night"`, `trafficDensity = 8`, `difficulty = "Easy"`, `unlockLevel = 1`
     - `spawnPoints` — 4 стартовые позиции (`[0]` на `(0, 0, 0, rot=0)`)
     - `checkpoints` — 10 упорядоченных точек (`[0..8]` промежуточные, `[9]` финиш на `s = 2400 м`)
     - `nitroPickups` — 10 позиций под пикапы (включая 3 внутри мокрой галереи)
     - `driftZones` — 3 зоны дрифта на дугах
     - `waypoints` — 61 точка через каждые `40 м`
2. **Через триггеры сцены `Assets/Scenes/Track_SaltArc.unity` (`ICheckpointSystem`):**
   - Интегратор добавляет `Assets/Scenes/Track_SaltArc.unity` в `ProjectSettings/EditorBuildSettings.asset` и загружает её (standalone или additive к `00_Boot.unity`).
   - **Не ищите чекпоинты по имени объекта.** Подключите компонент регистрации из зоны гонки (`Assets/Scripts/Tracks/`) к `10` объектам под `03_Markers_StartFinishCheckpoints` (у каждого уже стоит `SphereCollider` с `m_IsTrigger: 1`, `m_Radius: 11.5 м`, перекрывающий всю ширину дороги `±9.2 м`) и передайте `CheckpointAnchor { Index = i, Position = pos, RadiusMeters = 11.5f, IsFinish = (i == 9) }` в `ICheckpointSystem.RegisterCheckpoint(...)`.
   - Позиции всех 10 триггеров в сцене совпадают с `Tracks.json` с точностью `< 5 мм`.
3. **Коллизии дороги и барьеров:**
   - `01_Route_RoadAndColliders`: `125` перекрывающихся статических `RoadSlab_*` (`BoxCollider`, верхняя грань строго `y = 0.0 м`).
   - `02_Route_Barriers`: `250` боковых барьеров + `2` торцевые стенки (`Backstop_Start`, `Backstop_Finish`, `BoxCollider`).
   - Проверена плотная сетка `12 445` точек (`-44..2444 м` × 5 полос `[-8.5..+8.5 м]`): `0` разрывов дороги, `0` вторжений барьеров на полосу.
4. **Привязка материалов и запекание:**
   - После генерации `.meta` в Unity привяжите текстуры к `M_SaltArc_*.mat` и назначьте материалы группам сцены по `Assets/Art/Tracks/MaterialMapping.md`.
   - Настройки Android ASTC и параметры запекания света — в `Assets/Art/Tracks/TextureImportGuide.md`.
   - Перед тестом в `00_Boot.unity` удалите или отключите `00_Lighting_And_Camera/Preview_Camera_Start` (камера предназначена для предпросмотра сцены трассы и несёт `AudioListener`).

## 3. Будущий тест FPS на тяжёлом ночном участке (`05_WetNightSector_Heavy`)

1. Раздел `05_WetNightSector_Heavy` (`s = 1096.4..1596.4 м`) объединяет мокрое покрытие, оверлеи луж, перекрытия галереи, плотный неон, городские фасады, `2` box-projected `ReflectionProbe` и `6` дополнительных `Mixed`-источников без теней.
2. По умолчанию дальность дополнительных источников — `32 м` при шаге `~82 м` (на один пиксель обычно приходится не более `1` доп. источника). Для более жёсткого стресс-теста на устройстве (4+ перекрывающихся источника на пиксель) интегратор может временно увеличить `Range` у `WetStress_AdditionalLight_*` до `65 м` в тестовой сборке и снять замеры Perfetto/FrameTimeline на Android 14 / Dimensity 8300-Ultra.
3. **Производительность на телефоне (в т.ч. 90+ FPS) НЕ подтверждена** — статус `UNVERIFIED` до замера на физическом устройстве.

## 4. Фактически проведённые проверки (без Unity Editor)

Скрипт статической проверки (запускался вне репозитория в `/tmp/verify_salt_arc.py`):

- `Tracks.json`: `test_straight` идентичен `BASE_SHA`, `salt_arc` строго соответствует полям `TrackData.cs`, длина по вейпоинтам `2398.4 м` (~`2400 м`), симуляция порядка чекпоинтов и `IsWrongWay` (dot product) — **0** ложных срабатываний, прогресс монотонен (`0 → 1`) — **PASS**.
- `16` PNG текстур: валидный заголовок PNG, 8-bit RGB/RGBA, степени двойки, `≤1024×1024`, каждая `<600 КБ` — **PASS**.
- `14` Wavefront `.obj`: `6480` треугольников, единичные нормали, `0` вырожденных треугольников, `0` NaN/Inf, у всех 3 дорожных мешей нормали направлены строго вверх (`+Y`) и полотно лежит на `y = 0.0` — **PASS**.
- `14` URP `.mat`, `8` `.prefab`, `Track_SaltArc.unity` (`3573` YAML-блоков): валидный заголовок Unity 2022.3 YAML, `0` дублирующихся `fileID`, `0` битых внутренних ссылок, `0` неразрешённых/вымышленных GUID, симметричная иерархия `Transform` — **PASS**.
- Бюджет света в сцене: `1` Directional (`MoonLight_Key`), `35` `Baked`, `6` `Mixed` без теней, `0` локальных теневых источников, `3` `Baked` `ReflectionProbe` — **PASS**.
- Коллизии: `10` чекпоинтов `SphereCollider (isTrigger=1, r=11.5)` совпадают с `Tracks.json` (`<5 мм`); `12 445` проверочных точек дорожного коридора дают `0` разрывов и `0` вторжений барьеров — **PASS**.
- Отсутствие ручных `.meta`-файлов: `0` файлов `.meta` в репозитории — **PASS**.
