# Klon — «Каскад: Ночные заезды»

Базовый коммит интеграции (не полная игра). Unity 2022.3.62f3 LTS, URP 14.0.11, Android 14+ (minSdk 34), ARM64 (arm64-v8a), IL2CPP, Vulkan. Бюджет 0 ₽ (AC).

## Контракт

Единственный источник правды по границам и интерфейсам: [`Docs/Architecture/AgentContract.md`](Docs/Architecture/AgentContract.md).

Карточки исполнителей: `Docs/Tasks/01-CI.md`, `02-Race.md`, `03-Track.md`.

## Структура (границы)

- `Assets/Scripts/Core/` — интегратор: GameManager, Contracts (интерфейсы §3), HUD/Results заглушки.
- `Assets/Scripts/RaceCore/`, `Input/`, `Vehicle/`, `Tracks/` — геймплей (исполнитель гонки).
- `Assets/Scenes/00_Boot.unity` — главная сцена (интегратор). `Test_Race` — гонка, `Track_SaltArc` — трасса.
- `Assets/Art/Tracks/`, `Assets/Prefabs/Tracks/` — арт трассы (исполнитель трассы).
- `Assets/Data/Tracks.json` — схема (интегратор) + содержимое трасс (исполнитель трассы).
- `Assets/Editor/Build/`, `.github/workflows/` — CI (исполнитель CI).
- `ProjectSettings/`, `Packages/`, `Assets/Settings/` — только интегратор (см. §4 контракта).
- `Docs/CI/`, `Docs/Rights/`, `Docs/Progress/` — зона CI / трассы / интегратора.

## Сборка (первая, до CI)

1. Открой проект в **Unity 2022.3.62f3** (LTS). Unity сгенерирует `.meta`, `packages-lock.json`, полные URP-ассеты — закоммить их отдельным коммитом.
2. Настрой Android: minSdk 34, IL2CPP, ARM64, Vulkan (см. контракт §1.1). Точка входа CI: `Build.AndroidCI.BuildApk` (задача CI-исполнителя, `Docs/Tasks/01-CI.md`).
3. Первый APK: одна машина, одна трасса, управляемый старт, обязательные чекпоинты, финиш, экран результата (контракт §5).

## Запреты

Нет платных функций/лицензий/ассетов/рекламы в APK (AC/AB). Не публиковать игру. Не сливать в `main` до приёмки. Секреты — только GitHub Secrets.
