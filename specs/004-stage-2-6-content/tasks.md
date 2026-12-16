# Tasks: Этап 2.6 — контент (004)

**Spec**: `specs/004-stage-2-6-content/spec.md` · **Plan**: `plan.md`

## M1 — Каталог 36 машин (Часть 10)
- [x] T001 Таблица 10.2 → `car_catalog.gd` (36 записей, конвертация статов)
- [x] T002 grant-гейт (gift/purchase), константы STARTER=ar_kromka, DELTA=ar_skat, EVENT=ka_ebb
- [x] T003 `test_catalog_full_36` (уникальность, диапазоны классов, A/S=10)
- [x] T004 Ремап E2E/тестов под цены (3 000/3) → CI `49695722276` ✓

## M2 — Шесть трасс (Часть 14)
- [x] T005 `Track.VARIANTS` (метаданные 6 трасс) + `variant_points`
- [x] T006 `race.track_variant` (карьера выбирает трассу)
- [x] T007 `test_variants_geometry` (6/6, повороты ≤55°, запекание) → CI `49696980697` ✓

## M3 — Карьера 50 (Часть 9)
- [x] T008 `career_service.gd`: 50 событий, цепочка открытия, `stars_for`
- [x] T009 `profile`: `career_progress` в сейве, `complete_career_event`
       (награда один раз, max-звёзды, вехи+компенсация 500)
- [x] T010 Разводка: race (финиш → карьера, трасса события), garage
       (статистика N/50/звёзды, кнопка старта, мост pending_career_idx)
- [x] T011 `test_career` (6) → CI `49698387405` ✓

## M4 — Аудит и документация
- [x] T012 `Reports/Economy/slice-audit.md` (VERIFIED/UNVERIFIED по Y.3)
- [x] T013 spec/plan/tasks (004), NEXT.md, статус вех
- [x] T014 Финальный зелёный CI: ран `49699318807` (`5f98d3c`), все шаги ✓; APK SHA-256 `aa975764…e826f` (72 036 672 байт)

## Verification
Каждый миляston — push → полный CI (тесты + смоуки + APK). Аппаратная
проверка — отдельно, с владельцем (ждём).
