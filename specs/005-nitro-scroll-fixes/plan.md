# Plan: 005-nitro-scroll-fixes

Итеративный план (формат конституции: phases → increments → checklist),
зависимости = spec.md. Статус: implementation → CI.

## Phases

### Phase 1: Нитро — физика и активация (дефект A)
- [x] 1.1 `base_car.tick_nitro`: drain `nitro_left_s -= dt` (флор 0) + toggle
      пламён по `nitro_active`; level-семантика параметра `held`.
- [x] 1.2 `player_car`: удалить краевой конвейер (`_nitro_queue`, `_nitro_was`,
      `_unhandled_input`) → `tick_nitro(dt, _input_strength("nitro") > 0.5)`.
- [x] 1.3 `apply_arcade_forces`: drive floor 0.55 при `nitro_active`
      (толчок без газа; при газе поведение не меняется).
- [x] 1.4 `chase_cam.NITRO_FOV` 74 → 76 (+10 по спеке Part6.3).
- [x] 1.5 `car_body.build`: пара emissive-конусов «NitroFlames» на хвосте (+Z),
      `base_car.setup_car` линкует `nitro_flame`.

### Phase 2: Гараж — скролл (дефект B)
- [x] 2.1 Сигнатуры `_cars_sig` / `_event_sig` в `refresh()`: пересборка
      только по изменению; `scroll_vertical` сохраняется через пересборку.
- [x] 2.2 `_update_event_info()` — временные строки обновляются каждый тик
      без пересборки узлов/кнопок.
- [x] 2.3 `mouse_filter=IGNORE` на некликабельных контролах (root-луп,
      карточки/лейблы/боксы), кнопки остаются STOP.
- [x] 2.4 Явный `pointing/emulate_mouse_from_touch=true` в project.godot.
- [x] 2.5 Имена узлов (`CarScroll`, `Root`, `CarsBox`, …) для тестов.

### Phase 3: Тесты и CI
- [x] 3.1 `tests/test_nitro.gd` — 3 кейса AC-1 (touch-путь, boost ratio,
      drain/cooldown, drive без газа, FOV).
- [x] 3.2 `tests/test_garage_scroll.gd` — 3 кейса AC-2 (стабильность
      refresh, rebuild по сигналу, фильтры/extent/preserve).
- [x] 3.3 Цикл CI: 9 → 11 скриптов (AC-3).
- [x] 3.4 CI зелёный: ран `49813839445`/`2ab5a7f` success (11 скриптов + оба smoke + Upload).

### Phase 4: Фиксация
- [x] 4.1 tasks.md → [x], NEXT.md обновлён, Skills.md уже содержит
      ограничение graphifyy (GDScript без экстрактора), коммит docs.

## Increment checklist (AC → шаги)

- AC-1 → 1.1–1.5, 3.1, 3.3
- AC-2 → 2.1–2.5, 3.2, 3.3
- AC-3 → 3.3, 3.4
- AC-4 → существующие 9 тестов без изменений (регресс)
