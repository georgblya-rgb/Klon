# Implementation Plan: Этап 2 — вертикальный срез

**Branch**: `002-stage-2-vertical-slice` (работа: `arena/273139c8-klon`) | **Date**: 2026-12-15 | **Spec**: [spec.md](./spec.md)

## Summary

Одна полноценная ночная гонка на тяжёлом материале (мокрый асфальт-шейдер, свет фонарей/вывесок, трафик, нитро) + петля экономики (энергия AB.3, Cash+чертежи AA.4, атомарная покупка, сохранение) + честный статус FPS UNVERIFIED со сценарием замера. Ядро — процедурные оригинальные ресурсы (сплайн-трасса, кузов, HUD) без единого стороннего ассета.

## Technical Context

**Language/Version**: GDScript 2.0 (типизация по умолчанию), Godot 4.8-stable

**Primary Dependencies**: только движок: RigidBody3D (аркадная физика с axis-lock), Curve3D (сплайн трассы), ArrayMesh (полотно), ShaderMaterial (wet_road.gdshader), Control/HUD (CanvasLayer), JSON-сейв (user://profile.json)

**Storage**: локальный JSON-профиль, атомарная запись tmp+.bak+rename (скилл save-systems), version=1, миграции — заготовка

**Testing**: headless-сьюниты в CI — `test_profile` (таблица AB.3, покупка, бэкап), `test_track` (сплайн/сектора), `test_race_flow` (сцена: отсчёт→RACING, движение, соперники, финиш+награда, нехватка энергии+disabled-кнопка), `compile_shaders`, `frame_probe` (регрессия, не зачёт)

**Target Platform**: Android 14+ arm64, mobile-рендерер; landscape, мультитач-зоны

**Performance Goals**: физика 60 Hz фикс., interpolation включён; бюджет света — ~8 OmniLight без теней; статус 90+ FPS = UNVERIFIED (Reports/Performance/fps-scenario.md)

**Constraints**: 0 ₽; без рекламы/SDK/сети; оригинальный контент; гейт энергии до старта; техническая маркировка сохраняется

**Scale/Scope**: 1 трасса (480 сэмплов, ~650 м), 1+3+5 машин, 3 круга, HUD/результат/нехватка, ~15 скриптов

## Constitution Check

- **I. Нулевой бюджет** — PASS: только примитивы/шейдеры движка, CI бесплатный.
- **II. Автономность/честность** — PASS: FPS UNVERIFIED + сценарий; тесты честные (exit code), без имитаций замера.
- **III. Оригинальный контент** — PASS: кузов/трасса/HUD/подписи — собственные (Docs/Design/car-slice.md), нет чужих брендов.
- **IV. Android-only/CI** — PASS: тот же 16+4-шаговый пайплайн, новые тесты и smoke гонки в CI, автопроверки расширены (нет рекламы в манифесте/исходниках).
- **V. Этапность** — PASS: спецсобытие и каталог НЕ трогаем (запланировано, spec: Planned).

## Project Structure

### Documentation (this feature)

```text
specs/002-stage-2-vertical-slice/   # spec/plan/tasks (этот цикл)
Docs/Design/car-slice.md            # авторский эскиз кузова (AB.1)
Reports/Performance/fps-scenario.md # воспроизводимый замер AA.2, статус UNVERIFIED
```

### Source Code (repository root)

```text
scripts/
├── profile.gd        # автолоад: энергия AB.3, экономика AA.4, JSON-сейв
├── ads_stub.gd       # IAdAvailability-заглушка NotConfigured (AA.5)
├── track.gd          # сплайн, полотно, стены, декор, секторы
├── car_body.gd       # процедурный оригинальный кузов
├── base_car.gd       # общая аркадная физика + прогресс/круги/respawn
├── player_car.gd     # ввод (actions/touch), edge-очередь нитро
├── ai_car.gd         # соперники + трафик по сплайну
├── chase_cam.gd      # камера погони (1-exp сглаживание, hard-cut)
├── hud.gd            # асимметричный HUD, оверлеи, disabled-кнопка рекламы
├── touch_pad_button.gd / thrust_scale.gd
└── race.gd           # фазы BLOCKED→COUNTDOWN→RACING→FINISHED, награды
fx/wet_road.gdshader  # мокрый асфальт: маски намокания, разметка
scenes/race/race.tscn
tests/{test_profile,test_track,test_race_flow,compile_shaders,frame_probe}.gd
```

## Complexity Tracking

Отклонений нет. Известные упрощения среза (документированы в spec Assumptions): без спецсобытия, без запечённых теней/ cubemaps (AA.3 — этап 3+), баланс покупки UNVERIFIED.
