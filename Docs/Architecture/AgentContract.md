# AgentContract — «Каскад: Ночные заезды» (интеграционный контракт)

**Статус:** БАЗА (base commit для трёх исполнителей, не полная игра)
**Версия контракта:** 1.0 (базовый коммит)
**Дата:** 2026-12-15
**Координатор:** интегратор (единственный, канонический проект)
**Источники требований:** `Kaskad_Night_Racing_Final_Agent_Prompt.txt` (V6 FINAL ANDROID, 15.12.2026) + `Kaskad_Arena_Multi_Agent_Playbook.txt` (регламент параллельной работы). Приоритет: AC → AD → AB → AA → Y/Z → примеры (V6, сводка). Этот контракт не отменяет AC/AB/AA/Y/Z, а фиксирует границы и интерфейсы для первого APK.

> Этот файл — единственный источник правды по границам и интерфейсам на момент базового коммита.
> Исполнители не меняют этот файл без согласования с интегратором (PR с описанием причины).

---

## 1. Движок, точная версия, где находится проект

### 1.1. Движок (зафиксирован)

| Компонент | Значение (точное) | Источник |
|---|---|---|
| Движок | **Unity 2022.3 LTS, патч 2022.3.62f3** | V6, Часть 3.1 («2022.3.62f3 или новее») |
| Рендер | **URP 14.0.11** (Universal Render Pipeline, Forward) | V6, Часть 3.1 |
| Язык | **C# 9.0, .NET Standard 2.1**, Api Compatibility Level: .NET Standard 2.1 | V6, Часть 3.1 |
| Input | **Input System 1.7.0** + старый Input (Active Input Handler: Both) | V6, Часть 3.1 |
| Текст | **TextMeshPro 3.0.6** (весь текст, не `UnityEngine.UI.Text`) | V6, Часть 3.1 |
| JSON | **Newtonsoft JSON 3.2.1** (конфиги, `Tracks.json`) | V6, Часть 3.1 |
| Тесты | **Test Framework 1.1.33** (EditMode + PlayMode) | AA.6 (тесты отдельными шагами с XML) |
| Платформа | **Только Android 14+** (`minSdkVersion=34`), **ARM64 (`arm64-v8a`)**, **IL2CPP**, **Landscape** | V6 сводка, AA.1 |
| Графика API | **Vulkan — основной**, **OpenGL ES 3 — проверенный fallback** (90+ обещается только на Vulkan) | AA.1, V6 Часть 3.5 |
| Тулчейн | Unity-bundled JDK/SDK/NDK/Gradle (версии фиксирует CI-исполнитель после первой успешной сборки в `Docs/CI/Toolchain.md`; до этого — значения по умолчанию Unity 2022.3.62f3) | AA.1, AA.6 |

**Отложены (не входят в базовый коммит, добавляются только патчем интегратора):**
Addressables 1.21.19+, DOTween 1.2.745, UniRx/Zenject, Firebase (заглушка), Mobile Notifications 2.2+. Для первого APK (одна машина, одна трасса) они не нужны. DOTween не входит в Unity Package Manager — для MVP использовать встроенные анимации/корутины.

**Запасной стек (Godot 4):** по AC.2 / AD.2 — только если бесплатная конфигурация Unity Personal объективно не позволяет штатно собрать Android 14+ ARM64 APK в GitHub Actions. Решение принимает интегратор после отчёта CI-исполнителя, без ожидания промежуточного согласования, с фиксацией причины в `Docs/CI/Toolchain.md`. Переход на Godot не меняет продуктовые критерии (Android 14+, ARM64, первый APK) и не переписывает значительный рабочий проект без проверки вариантов. На момент базового коммита запасной стек **не активирован** — базовый проект создан под Unity 2022.3.62f3.

### 1.2. Где находится проект

- **Корень репозитория = корень Unity-проекта.** `Assets/`, `ProjectSettings/`, `Packages/` лежат в корне репозитория `Klon` (AA.6: «Репозиторий содержит полный Unity-проект: `Assets/`, `Packages/`, `ProjectSettings/`, …»).
- На момент базового коммита репозиторий **не содержал Unity-проекта** (только `README.md`, коммит `4761bb9`). Совместимость проверять нечего — проект создан с нуля по V6. Это зафиксировано в отчёте интегратора.
- **Рабочая ветка (BASE_BRANCH):** `arena/7f864c01-klon` (текущая сессионная ветка Arena; ветка `integration/kaskad-vslice`, запрошенная в задании, **не создана** — Arena фиксирует сессию на текущей ветке, создание/пуш другой ветки запрещено системными правилами; см. §10 и блок `БЛОКЕРЫ` в отчёте). Все три исполнителя начинают от `BASE_SHA` этой ветки.
- **Родитель базового коммита:** `4761bb9a559f23c3ca31827fc84b95dec5ff6775` (`main`, Initial commit).
- **Главные сцены (имена фиксированы):**
  - `Assets/Scenes/00_Boot.unity` — **главная сцена** (интегратор). Boot → MainMenu/гонка. Для первого APK: Boot → гонка → Results overlay.
  - `Assets/Scenes/Test_Race.unity` — **тестовая сцена гонки** (исполнитель гонки, тестовая геометрия).
  - `Assets/Scenes/Track_SaltArc.unity` — **арт-сцена трассы «Соляная арка»** (исполнитель трассы).
- **Список сцен** хранится в `ProjectSettings/EditorBuildSettings.asset` (интегратор-only, см. §4). На базовом коммите в списке только `00_Boot.unity`; `Test_Race` и `Track_SaltArc` добавляются патчем интегратора после интеграции.

### 1.3. Что входит в базовый коммит (минимальная основа)

- `ProjectSettings/ProjectVersion.txt` (Unity 2022.3.62f3), `ProjectSettings/ProjectSettings.asset` (минимальный), `ProjectSettings/QualitySettings.asset` (минимальный), `ProjectSettings/EditorBuildSettings.asset` (только `00_Boot`).
- `Packages/manifest.json` (зафиксированные версии выше), `Packages/packages-lock.json` (заглушка — генерируется Unity при первом открытии; CI проверяет, что lockfile соответствует manifest).
- `Assets/Scripts/Core/Contracts/` — интерфейсы контракта (интегратор, см. §3). Реализации — исполнители.
- `Assets/Scripts/Core/GameManager.cs` — минимальный стаб (события `OnRaceStart`/`OnRaceFinish`, методы `StartRace`/`FinishRace`/`Pause`/`Resume`/`QuitToMenu` с логами, без игровой логики). Гонка использует его, но не переписывает (см. §4).
- `Assets/Data/Tracks.json` — **тестовые данные** одной прямой трассы (`test_straight`, 3 чекпоинта) для проверки гонки до получения арт-трассы. Не является финальной трассой. Исполнитель трассы заменяет/добавляет `salt_arc` по той же схеме (см. §3.1).
- Папки-границы с `README.md` (владение, что можно/нельзя) — без игровой логики, без арта, без workflow.
- `.gitignore` (Unity: `Library/`, `Temp/`, `Obj/`, `Build/`, `Logs/`, Gradle-кэши, артефакты), `.gitattributes` (LFS для арта >1 МБ), `README.md`, `Docs/Progress/Timeline.md`, `Docs/Rights/AssetRegister.csv` (пустой реестр по AB.2).
- `.github/workflows/README.md` — только указатель (CI-исполнитель добавляет `android-ci.yml`; интегратор workflow не создаёт, чтобы не дублировать зону CI).

**Не входит в базовый коммит (зоны исполнителей):** workflow сборки, код гонки/машины/ввода, арт трассы, URP-ассеты (создаются Unity при первом открытии; интегратор фиксирует их после), финальный APK.

**`.meta`-файлы:** не создаются вручную и GUID не выдумываются (Playbook §3). Unity генерирует `.meta` при первом открытии. В коммит идут только исходники без `.meta`; после первого открытия в Unity интегратор коммитит сгенерированные `.meta` отдельным коммитом. Для ZIP-транспорта (вариант B) `.meta` передаются, если они уже есть.

---

## 2. Границы файлов (CI / гонка / трасса / интегратор)

> Правило: **один файл — один владелец.** Параллельные изменения одной Unity-сцены или `ProjectSettings` запрещены (Playbook §1). Исполнитель не пишет в чужую зону без патча, согласованного интегратором.

### 2.1. CI-исполнитель (бесплатная Android-сборка)

**Может менять (CI_ALLOWED_PATHS):**
- `.github/workflows/` — workflow `android-ci.yml` и вспомогательные workflow (только CI-исполнитель).
- `Assets/Editor/Build/` — Android editor build scripts (`Build.AndroidCI.BuildApk` — обязательная точка входа по AA.6, Editor assembly).
- `Docs/CI/` — документация CI, `Toolchain.md` (версии JDK/SDK/NDK/Gradle), инструкции скачивания артефакта, отчёты проверок.

**Не трогает:** геймплей (`Assets/Scripts/RaceCore/`, `Input/`, `Vehicle/`, `Tracks/`), арт трассы, `ProjectSettings/*` (предлагает список изменений в `Docs/CI/Proposals.md`, применяет интегратор), `Packages/manifest.json` (предлагает, применяет интегратор), сцены.

### 2.2. Исполнитель гонки (первая проходимая гонка)

**Может менять (RACE_ALLOWED_PATHS):**
- `Assets/Scripts/RaceCore/` — `RaceMode`/`SprintMode`, `RaceFlow`, `CheckpointSystem` (логика), `TrackManager` (логика загрузки/прогресса).
- `Assets/Scripts/Input/` — реализация `IInputProvider` (Input Actions, touch pointer ID + timestamp, FixedUpdate-сэмплирование, очередь `NitroEdge`).
- `Assets/Scripts/Vehicle/` — `CarController`, `CarPhysics` (аркадная, велосипедная модель + slip angle), `CarStats` (ScriptableObject), камера машины.
- `Assets/Scripts/Tracks/` — логика чекпоинтов/пикапов (не арт; арт — зона трассы).
- `Assets/Scenes/Test_Race.unity` — тестовая сцена на независимой геометрии (до получения арт-трассы).
- `Assets/Tests/` — EditMode/PlayMode тесты гонки (`Track_CheckpointsInOrder` и др.).

**Не трогает:** главный SceneList (`EditorBuildSettings.asset`), CI (`.github/workflows/`), URP-ассет целиком (`Assets/Settings/`), экономику/энергию, общие `ProjectSettings`, `Packages/manifest.json`, `Assets/Scenes/00_Boot.unity`, арт трассы (`Assets/Art/Tracks/`, `Assets/Prefabs/Tracks/`).

### 2.3. Исполнитель трассы и графики (один ночной маршрут)

**Может менять (TRACK_ALLOWED_PATHS):**
- `Assets/Art/Tracks/` — модели, материалы, текстуры именно этой трассы (мокрый сектор, локальные отражения, ночной свет, стресс-участок).
- `Assets/Prefabs/Tracks/` — префабы трассы (дорога, барьеры, фонари, здания, арки).
- `Assets/Scenes/Track_SaltArc.unity` — отдельная арт-сцена трассы.
- `Assets/Data/Tracks.json` — **содержимое** записи трассы (чекпоинты, спавны, пикапы, вейпоинты) по схеме §3.1. Схему (имена полей) не меняет без интегратора.
- `Docs/Rights/` — паспорта ассетов, `AssetRegister.csv` (записи именно этой трассы).

**Не трогает:** игровой контроллер (`RaceCore`/`Input`/`Vehicle`), CI, общие профили/URP-ассет целиком (предлагает патч, применяет интегратор), главный SceneList, `ProjectSettings`, `Packages`, `00_Boot.unity`. Не меняет физические параметры машины. Не обещает 90+ FPS до измерения на телефоне.

### 2.4. Интегратор (координатор, канонический проект)

**Владеет (интегратор-only):**
- `Docs/Architecture/` (этот контракт), `Docs/Tasks/` (карточки), `Docs/Progress/` (таймлайн, `NEXT.md`).
- `Assets/Scripts/Core/` — `GameManager`, `Contracts/` (интерфейсы §3), `ResultsUI` (экран результата), `QualityManager` (заглушка для первого APK).
- `Assets/Scenes/00_Boot.unity` — главная сцена, композиция сцен, UI-заглушки.
- `ProjectSettings/` (все), `Packages/manifest.json` + `packages-lock.json`, `Assets/Settings/` (URP-ассеты, Quality), `Assets/Data/` (схемы; содержимое `Tracks.json` — трасса, см. выше).
- `.gitignore`, `.gitattributes`, `README.md`, `.github/workflows/README.md` (указатель).
- Интеграция веток, финальный APK, приёмка по §5.

**Интегратор не переписывает код исполнителей без необходимости** (Playbook §4, шаг 2). Исправления — маленькими патчами с указанием причины.

### 2.5. Сводная таблица

| Путь | Владелец | Кто может предлагать изменения |
|---|---|---|
| `.github/workflows/` | CI | только CI |
| `Assets/Editor/Build/` | CI | только CI |
| `Docs/CI/` | CI | только CI |
| `Assets/Scripts/RaceCore/`, `Input/`, `Vehicle/`, `Tracks/` | Гонка | только Гонка |
| `Assets/Scenes/Test_Race.unity` | Гонка | только Гонка |
| `Assets/Tests/` | Гонка | только Гонка |
| `Assets/Art/Tracks/`, `Assets/Prefabs/Tracks/` | Трасса | только Трасса |
| `Assets/Scenes/Track_SaltArc.unity` | Трасса | только Трасса |
| `Assets/Data/Tracks.json` (содержимое) | Трасса | Трасса (схема — интегратор) |
| `Docs/Rights/` | Трасса (свои ассеты) | Трасса |
| `Docs/Architecture/`, `Docs/Tasks/` | Интегратор | все (через PR, применяет интегратор) |
| `Assets/Scripts/Core/` | Интегратор | Гонка/Трасса/CI — только патчем |
| `Assets/Scenes/00_Boot.unity` | Интегратор | только интегратор |
| `ProjectSettings/` | Интегратор | все — только списком/патчем |
| `Packages/manifest.json` | Интегратор | все — только списком/патчем |
| `Assets/Settings/` (URP) | Интегратор | Трасса/Гонка — только патчем |
| `README.md`, `.gitignore`, `.gitattributes` | Интегратор | все — только патчем |

---

## 3. Интерфейсы (гонка ↔ трасса ↔ ввод ↔ HUD ↔ результат)

> Принцип (Playbook §4, шаг 1): **геймплей не зависит от конкретного имени сцены или ассета**, если достаточно интерфейса. Гонка получает маршрут/чекпоинты через провайдер, ввод — через провайдер, сообщает о старте/финише/результате через события `GameManager`. Имена сцен/префабов не являются контрактом.

Контрактные типы лежат в `Assets/Scripts/Core/Contracts/` (namespace `KaskadRacing.Core.Contracts`). Реализации — в зонах §2. Сигнатуры ниже — нормативные; исполнитель реализует их без переименования. Несовпадение сигнатуры = блокер интеграции.

### 3.1. Как гонка получает маршрут и чекпоинты

**Провайдер:** `ITrackDataProvider` (реализация — `TrackManager` в `Assets/Scripts/Tracks/`, зона гонки; данные — `Tracks.json` + якоря сцены, зона трассы).

```csharp
// KaskadRacing.Core.Contracts
public interface ITrackDataProvider
{
    string TrackId { get; }
    float TrackLengthMeters { get; }                       // длина, м (SI)
    IReadOnlyList<Vector3> Checkpoints { get; }            // по порядку, м
    IReadOnlyList<Vector3> SpawnPoints { get; }            // стартовые позиции, м
    IReadOnlyList<Vector3> NitroPickups { get; }           // м
    IReadOnlyList<Vector3> Waypoints { get; }              // для AI/трафика, м
    float GetProgress(Vector3 playerPos);                  // 0..1 (distance = cp/total + seg/next)
    bool IsWrongWay(Vector3 playerPos);
    Vector3 GetNextCheckpoint(Vector3 playerPos);
    Task LoadTrackAsync(string trackId);                   // async, без фризов
    void UnloadTrack();
}
```

**Чекпоинты:** `ICheckpointSystem` (реализация — `CheckpointSystem`, зона гонки; триггеры `SphereCollider` на якорях трассы, зона трассы).

```csharp
public interface ICheckpointSystem
{
    int CurrentCheckpointIndex { get; }   // следующий обязательный
    int TotalCheckpoints { get; }
    bool IsFinished { get; }
    event Action<int> OnCheckpointPassed; // index пройденного
    event Action OnFinish;                // все обязательные пройдены по порядку
    event Action<bool> OnWrongWay;        // true = неверный путь
    void Reset();
    void RegisterCheckpoint(CheckpointAnchor anchor);
}
public sealed class CheckpointAnchor
{
    public int Index; public Vector3 Position; public float RadiusMeters; public bool IsFinish;
}
```

**Правила:**
- Чекпоинты **обязательные и упорядоченные**. Финиш засчитывается **только** после прохождения всех чекпоинтов по порядку (включая финишный). Пропуск чекпоинта = финиш не засчитан (см. §5).
- `GetProgress` = `(currentCheckpoint / totalCheckpoints) + (distanceToNext / segmentLength)` (V6 Часть 5/14).
- `IsWrongWay` — по направлению к следующему чекпоинту (dot product / прогресс не растёт).
- Гонка **не ищет** чекпоинты по имени объекта в сцене. Трасса регистрирует якоря через `RegisterCheckpoint` (или провайдер читает `Tracks.json`). Переименование объектов сцены не ломает гонку.
- **Формат данных трассы** (`Assets/Data/Tracks.json`, схема фиксирована интегратором; пример — V6 Часть 14.7):

```json
{
  "id": "salt_arc",
  "name": "Соляная арка",
  "length": 2400,
  "type": ["Sprint", "Circuit"],
  "weather": "NightClear",
  "timeOfDay": "Night",
  "trafficDensity": 12,
  "checkpoints": [{"x": 0, "y": 0, "z": 0}],
  "spawnPoints": [{"x": 0, "y": 0, "z": 0, "rotation": 0}],
  "nitroPickups": [{"x": 0, "y": 0, "z": 0}],
  "driftZones": [{"x": 0, "y": 0, "z": 0, "radius": 20}],
  "waypoints": [{"x": 0, "y": 0, "z": 0}],
  "difficulty": "Easy",
  "unlockLevel": 1
}
```

Единицы в JSON: метры (SI), градусы для `rotation`. Координаты: Unity (левая, Y-вверх), метры. `length` — метры.

### 3.2. Как гонка получает ввод

**Провайдер:** `IInputProvider` (интерфейс — интегратор; реализация — `InputManager` в `Assets/Scripts/Input/`, зона гонки).

```csharp
public enum ControlScheme { Arrows, Tilt, SteeringWheel, Gamepad }
public interface IInputProvider
{
    ControlScheme Scheme { get; set; }
    float Sensitivity { get; set; }   // 1.0 по умолчанию
    bool AutoGas { get; set; }
    float GetSteer();                 // -1..1 (лево/право)
    float GetGas();                   // 0..1
    float GetBrake();                 // 0..1
    bool IsNitroPressed();            // удержание
    bool IsHandbrakePressed();
    bool IsPausePressed();            // edge
    void CalibrateTilt();
}
```

**Правила (V6 Часть 7 + строка 4996):**
- `Update` читает Input Actions с **touch pointer ID и timestamp**; `FixedUpdate` сэмплирует состояние. Команды типа `NitroEdge` переносятся очередью до обработки одного физического шага. Удержание ≠ edge (не путать).
- Фиксированный шаг физики: **0.02 с (50 Гц)**, Max Physics Steps 2, Solver Iterations 6 (V6 Часть 5.3). Таймеры/начисления/управление не зависят от FPS.
- До `START` (обратный отсчёт) ввод игнорируется (кроме паузы). После `START` — полный ввод.
- Гонка не читает `Input.GetAxis` напрямую — только через `IInputProvider`. Смена схемы (`Arrows`/`Tilt`/`SteeringWheel`/`Gamepad`) не меняет код гонки.

### 3.3. Как гонка сообщает о старте, финише и результате

**Фасад:** `IRaceFlow` (реализация — `GameManager` в `Assets/Scripts/Core/`, интегратор; гонка вызывает методы, HUD/Results слушают события).

```csharp
public enum GameState { Boot, MainMenu, Garage, Tuning, Race, Results, Paused }
public interface IRaceFlow
{
    GameState CurrentState { get; }
    event Action<GameState> OnStateChanged;
    event Action OnRaceStart;                 // после обратного отсчёта (START)
    event Action<RaceResults> OnRaceFinish;   // после финишного чекпоинта
    void StartRace(string eventId, string trackId, string carId);
    void FinishRace(RaceResults results);
    void Pause(); void Resume(); void QuitToMenu();
    void SetState(GameState state);
}
public sealed class RaceResults
{
    public int Position;        // 1..N
    public float Time;          // секунды (SI)
    public int DriftPoints;
    public float MaxSpeed;      // км/ч (отображение; внутри — м/с × 3.6)
    public float NitroUsed;     // 0..100
    public int CashReward;
    public int GoldReward;
    public List<string> PartsReward;
    public int BlueprintsReward;
    public int Stars;           // 0..3
}
```

**Режим гонки:** `RaceMode` (базовый класс, зона гонки; для первого APK — `SprintMode`).

```csharp
public enum RaceType { Sprint, Circuit, Drift, TimeTrial, Drag, Pursuit }
public abstract class RaceMode : MonoBehaviour
{
    public RaceType Type { get; protected set; }
    public float RaceTime { get; protected set; }   // секунды
    public int Lap { get; protected set; }
    public int Position { get; protected set; }
    public event Action OnFinish;
    public abstract void Start();
    public abstract void UpdateMode(float dt);
    public abstract void Finish();
    public abstract RaceResults CalculateResults();
}
```

**Последовательность (нормативная):**
1. `StartRace(eventId, trackId, carId)` → `SetState(Race)` → загрузка трассы (`LoadTrackAsync`) → спавн машины на `SpawnPoints[0]` → обратный отсчёт `3-2-1-СТАРТ` (HUD, см. §3.4) → `OnRaceStart` (машина разблокирована).
2. Гонка: чекпоинты по порядку (`OnCheckpointPassed`) → финишный чекпоинт → `OnFinish` (режима) → `CalculateResults()` → `FinishRace(results)` → `OnRaceFinish(results)` → `SetState(Results)` → экран результата (интегратор, `ResultsUI`).
3. Пауза: `Pause()`/`Resume()` (не сбрасывает таймер энергии/гонки). Выход: `QuitToMenu()`.

**Состояние машины:** `ICarState` (реализация — `CarController` в `Assets/Scripts/Vehicle/`, зона гонки).

```csharp
public enum CarState { Normal, Drifting, Nitro, Crashed, Finished }
public interface ICarState
{
    CarState State { get; }
    float SpeedMetersPerSecond { get; }  // SI, внутри
    float SpeedKmh { get; }              // отображение (× 3.6)
    float Nitro { get; }                 // 0..100
    int DriftPoints { get; }
    int DriftMultiplier { get; }         // x1/x2/x3/x5
    event Action OnDriftStart;
    event Action<int> OnDriftEnd;        // points
    event Action OnNitroUsed;
    event Action<float> OnCrash;         // intensity 0..1
}
```

### 3.4. События HUD (гонка → HUD, без зависимости от имён объектов)

HUD (интегратор, `Assets/Scripts/Core/`, для первого APK — заглушка) слушает события, а не опрашивает гонку каждый кадр. Обновление HUD — **раз в 0.1 с** (не каждый кадр), без `string concat` в кадре (V6 Часть 5.9).

```csharp
public interface IHudEvents
{
    event Action<float> OnSpeedChanged;            // км/ч
    event Action<int, int> OnPositionChanged;      // pos, total
    event Action<int, int> OnLapChanged;           // lap, totalLaps
    event Action<float> OnTimeChanged;             // секунды
    event Action<int, int> OnDriftPointsChanged;   // points, multiplier
    event Action<float> OnNitroChanged;            // 0..100
    event Action<int> OnCountdown;                 // 3,2,1,0=СТАРТ
    event Action OnFinish;                         // «ФИНИШ!»
    event Action<bool> OnWrongWay;                 // «Неверный путь» + стрелка
}
```

HUD-элементы для первого APK (V6 Часть 15.2, HUD): позиция, круг, время, скорость (км/ч), нитро-бар, очки дрифта + множитель, обратный отсчёт, «ФИНИШ!», «Неверный путь», пауза. Мини-карта, спидометр-стрелка — после первого APK.

### 3.5. Единицы, физика, производительность (обязательные)

- **SI в физике:** метры, секунды, м/с, м/с². Отображение: км/ч = м/с × 3.6. `RaceResults.MaxSpeed` — км/ч (отображение). `CarStats.TopSpeed` — км/ч в данных, конвертируется в м/с при симуляции.
- **Модель:** аркадная, велосипедная + slip angle для дрифта. `Rigidbody` — **kinematic**, ручная физика в `FixedUpdate` (50 Гц). **Не** `WheelCollider` (V6 Часть 6.1). Коллайдеры: `BoxCollider` на машину (1), `SphereCollider` на чекпоинты/пикапы. Слои: только нужные (`Player`, `Traffic`, `World`, `Pickup`).
- **GC Alloc = 0 в гонке:** пулы объектов (`Pool<T>`), без `new`/`LINQ`/`string concat` в `Update` (V6 Часть 5.3). `Instantiate`/`Destroy` в гонке запрещены (пулы, prewarm 20–50).
- **События вместо polling:** не проверять `if (player.finished)` каждый кадр — использовать `OnFinish`/`OnRaceFinish` (V6 Часть 5.3).
- **Камера:** chase (для первого APK). FOV 60→78 со скоростью — после первого APK.

---

## 4. Кто может менять общие ProjectSettings, Packages, список сцен и главную сцену

**Ответ: только интегратор (координатор).** Исполнители не правят эти файлы напрямую — они описывают нужное изменение в PR/отчёте (`INTEGRATE` + `Docs/CI/Proposals.md` для CI), интегратор применяет и коммитит.

| Общий файл | Владелец | Правило |
|---|---|---|
| `ProjectSettings/*` (все) | Интегратор | Исполнители — только список/патч. Прямая правка = конфликт, откат. |
| `Packages/manifest.json`, `packages-lock.json` | Интегратор | Новые пакеты — через `INTEGRATE` (имя, версия, причина). Без интегратора пакеты не добавляются. |
| `ProjectSettings/EditorBuildSettings.asset` (SceneList) | Интегратор | `Test_Race`/`Track_SaltArc` добавляются интегратором после интеграции. |
| `Assets/Scenes/00_Boot.unity` (главная сцена) | Интегратор | Исполнители не редактируют. Композиция сцен — интегратор. |
| `Assets/Settings/` (URP-ассеты, Quality) | Интегратор | RaceCore не меняет URP-ассет целиком; Трасса предлагает патч. |
| `Assets/Scripts/Core/` | Интегратор | Гонка/Трасса/CI — только патчем с обоснованием. |
| `Docs/Architecture/AgentContract.md` | Интегратор | Изменения — только PR интегратору. |

**Исключение:** CI-исполнитель может править `ProjectSettings` **только** если интегратор делегировал это конкретной карточкой (например, Android Player Settings для подписи) с указанием точных полей. Делегирование фиксируется в `Docs/Tasks/01-CI.md` и в отчёте (`INTEGRATE`).

**Ветки:** каждый исполнитель работает в своей ветке от `BASE_SHA` (например, `work/ci-bootstrap`, `work/race-core`, `work/track-art`). Не пишет в `main`, не использует force push, не меняет чужое. Интегрирует только координатор (Playbook §3, вариант A). Если общий репозиторий недоступен — вариант B (ZIP/diff, см. §8).

---

## 5. Критерий первого APK (приёмка интегратора)

Первый APK — **технический**, не «готовая игра». Критерий — один интегрированный APK, который устанавливается и позволяет доехать до результата (Playbook §6). 90+ FPS на Dimensity 8300-Ultra — **не** критерий первого APK (это следующий гейт вертикального среза по AA.2 после тяжёлого визуального случая).

### 5.1. Обязательный чек-лист (все пункты — PASS)

- [ ] **Сборка:** APK собран в GitHub Actions (не локально), `IL2CPP`, `arm64-v8a`, `minSdk=34`, `Vulkan` основной. Имя артефакта: `KaskadRacing-android-<version>-<sha>.apk` + `.sha256` + manifest metadata + логи без секретов (AA.6).
- [ ] **Проверка:** `apksigner` проверен, `minSdk=34`, package id, `versionCode`, ABI, флаг `debuggable`, нативные библиотеки. SHA-256 совпадает с артефактом. Manifest не содержит рекламных SDK/разрешений (AB.4/AA.5).
- [ ] **Установка/запуск:** устанавливается на Android 14+ (ARM64), запускается без краша, Boot → гонка без зависания (<3 с, V6 Часть 23.2).
- [ ] **Одна машина:** одна вымышленная машина (оригинальный кузов, без чужих брендов, AB.1), управляемая (газ/тормоз/руль/нитро/ручник по §3.2).
- [ ] **Одна трасса:** один маршрут (тестовая геометрия или `salt_arc`), читаемый ночной сектор, без зависимости гонки от имён объектов.
- [ ] **Управляемый старт:** обратный отсчёт `3-2-1-СТАРТ`, машина заблокирована до `START`, `OnRaceStart` срабатывает один раз.
- [ ] **Обязательные чекпоинты:** все чекпоинты проходится по порядку; пропуск чекпоинта = финиш не засчитан; `OnCheckpointPassed`/`OnWrongWay` работают; прогресс `GetProgress` растёт.
- [ ] **Финиш:** после финишного чекпоинта — `OnFinish` → `FinishRace(RaceResults)` → `OnRaceFinish` один раз.
- [ ] **Экран результата:** показывает позицию, время, очки дрифта, макс. скорость, награды (`CashReward`, `BlueprintsReward`, `Stars`); кнопки «ЕЩЁ РАЗ» (рестарт гонки) и «В МЕНЮ» работают; рестарт не теряет владение/прогресс.
- [ ] **HUD:** скорость, позиция, время, нитро, дрифт, отсчёт, «ФИНИШ!», «Неверный путь» обновляются (раз в 0.1 с).
- [ ] **Энергия/реклама:** в APK нет рекламных SDK/сети; кнопка «Восстановить за рекламу» видна в панели энергии и **disabled** с текстом «Пока недоступно» (AB.4). Для первого APK достаточно отсутствия SDK и видимой неактивной кнопки в заглушке энергии (полная EnergyService — после).
- [ ] **Оригинальность:** нет чужих ассетов/брендов/звуков; `Docs/Rights/AssetRegister.csv` заполнен для использованных ассетов (AB.2).
- [ ] **Бюджет 0 ₽:** нет платных функций/лицензий/ассетов; подпись QA APK — debug key (штатный JDK), секреты не в Git (AC).

### 5.2. Что не требуется для первого APK

- 90+ FPS на Dimensity 8300-Ultra (следующий гейт, AA.2, с Perfetto/FrameTimeline).
- Полный каталог (36 машин, 6 трасс, 50 событий, 32 спецсобытия), экономика/чертежи/тюнинг, ИИ соперников, звук/музыка, локализация.
- Публикация в Google Play, AAB, IAP, реклама.

### 5.3. Порядок подключения (Playbook §4, шаг 2)

CI технический APK → игровая петля на тестовой геометрии → трасса/материалы/чекпоинты → единый интеграционный APK. Не держать независимые ветки без проверки много дней. Интегратор запрашивает одну сборку после интеграции согласованной группы изменений (не тяжёлую сборку на каждом коммите).

---

## 6. Ветвление, приёмка изменений, отчётность

### 6.1. Ветки

- База: `BASE_BRANCH` (см. §1.2), `BASE_SHA` — коммит базового коммита интегратора.
- Исполнители: `work/ci-bootstrap`, `work/race-core`, `work/track-art` (имена рекомендуемые, фиксирует интегратор). Каждый — от `BASE_SHA`.
- Интегратор мержит в `BASE_BRANCH` маленькими пакетами. `main` не трогается до приёмки первого APK. Force push запрещён.

### 6.2. Формат сдачи (обязателен для всех)

Каждое задание: `BASE / ЦЕЛЬ / МОЖНО МЕНЯТЬ / НЕ ТРОГАТЬ / КРИТЕРИЙ / КАК ВЕРНУТЬ`.
Каждый результат заканчивается блоком (Playbook §6):

```
BASE: <коммит или архив, с которого начинал>
RESULT: <коммит ветки, PR или имя ZIP>
FILES: <что добавлено/изменено; отдельно согласованные удаления>
INTEGRATE: <порядок применения, зависимости, команды/сцены>
VERIFIED: <проверка, команда и факт PASS/FAIL>
UNVERIFIED: <то, что не проверил>
BLOCKER: <что конкретно мешает и что нужно>
NEXT: <следующий шаг без повторного планирования>
```

«Все чаты ответили» не является критерием готовности. Этап 1 закончен, когда один интегрированный APK устанавливается и позволяет доехать до результата.

### 6.3. Транспорт кода (вариант A/B)

- **Вариант A (общий репозиторий):** все видят один `BASE_SHA`, пишут в свои ветки, интегратор мержит. Тест транспорта: один исполнитель создаёт `docs/workflow-smoke.md`, интегратор видит файл (Playbook §3). Если проба не удалась — вариант B, репозиторий публично не открывать.
- **Вариант B (без общего репозитория):** интегратор даёт один baseline-архив/коммит всем. Исполнитель возвращает ZIP только изменённых/добавленных файлов с путями от корня + `DELIVERY.md` + список удалений (если разрешены). Без `Library`/`Temp`/`Obj`/кэшей/секретов/подписи. Интегратор распаковывает в промежуточное место, сверяет пути, применяет после просмотра. Не заменять источник целиком архивом другого чата. Токены/пароли между чатами не пересылать.

### 6.4. Учёт времени (Playbook §2)

Интегратор ведёт `Docs/Progress/Timeline.md`: `t0` (начало), `t1` (базовый коммит), `t2` (первый APK), `t3` (первая гонка установленным APK), `t4` (устройство и отчёт по AA), время ожидания/повторной работы, число запусков CI. Оценка ускорения — только после первой гонки по реальному темпу.

---

## 7. Нулевой бюджет и запреты (AC/AB/AA)

- **Бюджет 0 ₽:** никаких обязательных покупок, подписок, пробных тарифов с автописанием, платных лицензий, ассетов, плагинов, моделей, шрифтов, музыки, генераторов, API, облачных серверов, больших CI-раннеров, платной подписи/публикации (AC.1).
- **Движок:** только бесплатная Unity Personal при штатной активации; не покупать Pro/Build Automation, не обходить активацию (AC.2). До контента — проверка: пустой Android 14+ ARM64 проект штатно собирается в GitHub Actions без платных функций.
- **GitHub Actions:** не включать платное потребление; стандартный Linux runner в бесплатной квоте; тяжёлая сборка по запросу/контрольным вехам; короткий срок хранения артефактов; приватный репозиторий публично не делать (AC.3). Если продолжение требует оплаты — `STOP/BLOCKED`, не платная сборка.
- **Контент:** Blender, Krita/GIMP, Audacity, собственные/легально доступные бесплатные материалы. Бесплатная загрузка ≠ разрешение на распространение (AB). Платные примеры/пакеты из старых приложений — не зависимости.
- **Подпись:** QA APK — локальный ключ/debug key штатного JDK; секреты в GitHub Secrets/Environments, не в Git, не в артефактах, не в логах (AA.6).
- **Реклама:** в текущем APK нет рекламного SDK/провайдера/ID/сети/показов. Кнопка «Восстановить за рекламу» — видна, disabled, «Пока недоступно» (AB.4/AA.5). Будущие интерфейсы `IAdAvailability`/`IRewardGrantService` — `NotConfigured` по умолчанию.
- **Энергия (для будущих этапов, не первого APK):** `capacity=12`, `regenEverySeconds=480`, `regenUnits=1`, новый профиль 12/12 (AB.3). Для первого APK — только отсутствие SDK + неактивная кнопка.
- **Оригинальность (AB.1/AB.2):** вымышленный город Соляные Ворота, оригинальные машины/карта/UI/звук; без чужих брендов в коде, манифесте, публикации. `Docs/Rights/AssetRegister.csv` обязателен. Маркер `Pending/Unknown/Expired` запрещает публичную упаковку.
- **Публикация:** не публиковать игру, не заводить платный аккаунт магазина без отдельного решения владельца (AC.4).

---

## 8. Риски, блокеры, что проверено на базовом коммите

### 8.1. Риски (требуют проверки CI-исполнителем)

- **Unity 2022.3.62f3 + Android 14 (minSdk 34):** CI проверяет, что bundled NDK/SDK поддерживают `minSdk 34`, `arm64-v8a`, 16-КБ страницы (AA.1). Если старый стек не проходит — интегратор утверждает переход на актуальную LTS (Unity 6000.0 LTS, V6 Часть 3.1) патчем, без смены контрактов. Не снижать `minSdk` для охвата.
- **Unity Personal активация в GitHub Actions:** наличие репозитория ≠ наличие активации (AA.6). Владелец предоставляет лицензию штатным способом через Secrets/runner; агент лицензию не материализует. CI фиксирует факт в `Docs/CI/Toolchain.md`.
- **URP-ассеты и `ProjectSettings.asset`:** на базовом коммите — минимальные заглушки (без Unity Editor в песочнице). При первом открытии в Unity интегратор/CI генерирует полные ассеты и коммитит их + `.meta` отдельным коммитом. До этого сборка не запускается.
- **Квота GitHub Actions:** CI проверяет фактический бюджет/квоты (compute/artifacts/cache/LFS) до запуска (AC.3).

### 8.2. Что проверено интегратором на базовом коммите

- Репозиторий доступен: `git fetch`/`git ls-remote` успешны, `gh auth status` — залогинен как `georgblya-rgb`, родитель `4761bb9` виден.
- Репозиторий **не содержал** Unity-проекта (только `README.md`) — создан с нуля, совместимость не проверялась (нечего проверять).
- Структура папок-границ, `ProjectVersion.txt`, `manifest.json`, интерфейсы `Contracts/`, `Tracks.json` (тест), `.gitignore`/`.gitattributes` созданы и закоммичены.
- Unity Editor в песочнице **отсутствует** — компиляция C# и сборка APK **не проверялись** (помечено `UNVERIFIED` в отчёте). Это ожидаемо: тяжёлая сборка — задача CI-исполнителя после базового коммита.
- Ветка `integration/kaskad-vslice` **не создана** (системное ограничение Arena: сессия привязана к `arena/7f864c01-klon`, создание/пуш другой ветки запрещено). Базовый коммит пушится в `arena/7f864c01-klon`, который выполняет роль `BASE_BRANCH`. См. блок `БЛОКЕРЫ`.

### 8.3. Блокеры (минимальные действия)

- **B1 (ветка):** запрошенная `integration/kaskad-vslice` не создана из-за ограничения сессии. Минимальное действие: владелец/интегратор в обычном Git создаёт `integration/kaskad-vslice` от `BASE_SHA` и переключает исполнителей на неё; до этого все работают от `arena/7f864c01-klon`. Альтернатива: переименовать текущую ветку вне Arena (не делать внутри сессии).
- **B2 (Unity/CI):** сборка APK требует Unity Personal активации + квоты Actions. Минимальное действие: владелец проверяет квоты и предоставляет Unity-лицензию штатным способом (Secrets/runner) для CI-исполнителя; CI фиксирует `Toolchain.md`. До этого — только файловый базовый коммит.
- **B3 (устройство):** аппаратный тест (Dimensity 8300-Ultra, Perfetto) невозможен без физического устройства. Минимальное действие: после первого APK — один пакет проверки по AD.3 («НУЖЕН ТЕСТ НА ТЕЛЕФОНЕ»). До этого статус device QA — `UNVERIFIED`.

---

## 9. Ссылки

- V6: Часть 3 (стек), Часть 5 (оптимизация), Часть 6 (физика), Часть 7 (управление), Часть 14 (трассы), Часть 15 (UI/HUD), Часть 17 (код/сигнатуры), Часть 22 (сборка), Приложения AD/AC/AB/AA.
- Playbook: §1 (четыре чата), §2 (скорость), §3 (доступ/бюджет/транспорт), §4 (порядок шагов), §5 (сообщения 1–5), §6 (формат сдачи).
- Карточки исполнителей: `Docs/Tasks/01-CI.md`, `02-Race.md`, `03-Track.md` (самодостаточные, с `BASE`/`ЦЕЛЬ`/`МОЖНО МЕНЯТЬ`/`НЕ ТРОГАТЬ`/`КРИТЕРИЙ`/`КАК ВЕРНУТЬ`).

---

*Конец контракта. Изменения — только через интегратора.*
