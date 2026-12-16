# Tasks: 005-nitro-scroll-fixes

Формат конституции: T001…T00N, статус `[ ]` / `[x]` (проставляет execute-этап).

- [x] T001 `base_car.gd`: drain `nitro_left_s` + flame toggle в `tick_nitro`,
      level-параметр `held`; drive floor 0.55 в `apply_arcade_forces`.
- [x] T002 `player_car.gd`: удалить `_nitro_queue`/`_nitro_was`/`_unhandled_input`,
      вызов `tick_nitro(dt, held)` каждый физшаг.
- [x] T003 `chase_cam.gd`: NITRO_FOV 76; `car_body.gd`: «NitroFlames»
      (emissive-конусы, хвост +Z); линковка `nitro_flame` в `setup_car`.
- [x] T004 `garage.gd`: сигнатуры `_cars_sig`/`_event_sig`, `_update_event_info()`,
      preserve `scroll_vertical`, mouse_filter IGNORE для некликабельных,
      имена узлов для тестов.
- [x] T005 `project.godot`: `pointing/emulate_mouse_from_touch=true`.
- [x] T006 `tests/test_nitro.gd`: AC-1 (активация touch-путём, boost ratio,
      drain ~2 c, кулдаун 4.5 c, толчок без газа, FOV 76).
- [x] T007 `tests/test_garage_scroll.gd`: AC-2 (стабильный refresh, rebuild по
      profile_changed, IGNORE/STOP, extent, preserve позиции).
- [x] T008 CI-цикл: +test_nitro +test_garage_scroll (11 скриптов).
- [x] T009 CI зелёный (ран `49813839445`/`2ab5a7f`, 11 тестов + smokes),
      артефакт `KaskadRacing-technical-android-2ab5a7f7a81a3852068ed7caaed6737d8c69909b`,
      NEXT.md/Skills.md обновлены.

## Verification

- AC-1 → T006 (run: test_nitro)
- AC-2 → T007 (run: test_garage_scroll)
- AC-3 → T008/T009 (workflow android-ci.yml)
- AC-4 → прежние 9 тестов в том же цикле (без изменений)
