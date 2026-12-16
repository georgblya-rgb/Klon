# Implementation Plan: Этап 2.6 — контент (004)

**Branch**: `arena/273139c8-klon` · **Spec**: `specs/004-stage-2-6-content/spec.md`

## Конституция
Как spec-002/003: приоритет AD→AC→AB→AA→Y/Z; нулевой бюджет; оригинальный
контент; CI-верификация каждого блока; без подтверждений между блоками.

## Механика (Tech Stack)
Godot 4.8 (GDScript) + GitHub Actions (та же CI-лестница: 9 headless-скриптов,
смоуки, frame probe, экспорт APK). Данные контента — кодовые константы
(таблицы спеки), не внешние ассеты.

## Модули
1. **Каталог (Часть 10)** — `scripts/car_catalog.gd`: 36 записей из таблицы
   10.2 (конвертация topSpeed/3.6, accel=27.78/0-100), grant-гейт, константы
   STARTER/DELTA/EVENT.
2. **Трассы (Часть 14)** — `scripts/track.gd`: `VARIANTS` (метаданные) +
   `variant_points(i)` (6 колец, повороты ≤50°); `race.track_variant`.
3. **Карьера (Часть 9)** — `scripts/career_service.gd` (50 событий, открытие,
   звёзды), `profile.complete_career_event` (награды/вехи/компенсация),
   разводка `race.gd`/`garage.gd`.
4. **Аудит (Часть 12)** — `Reports/Economy/slice-audit.md`.

## Tasks
- [x] M1 Каталог 36 + тесты → CI green `49695722276`
- [x] M2 Трассы 6 + `test_variants_geometry` → CI green `49696980697`
- [x] M3 Карьера 50 + `test_career` + гараж/гонка → CI green `49698387405`
- [x] M4 Аудит + документация (этот коммит)

## Testing
- Юнит: `test_catalog_profile` (7), `test_track` (6), `test_career` (6),
  регресс всех прежних файлов (итог 9 скриптов в цикле CI).
- Интеграция: смоуки boot/race/garage, E2E `test_vertical_scenario`.

## Risks
- Масштаб трасс-колец компактный (арена), спековые длины — в метаданных.
- Режимы событий спеки упрощены до гонки с условием позиции.
- Сравнения −30% — UNVERIFIED без референса.
