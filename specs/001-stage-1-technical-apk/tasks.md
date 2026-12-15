# Tasks: Этап 1 — технический Android-APK

**Input**: Design documents from `specs/001-stage-1-technical-apk/`

**Prerequisites**: [plan.md](./plan.md) ✓, [spec.md](./spec.md) ✓ (research/data-model/contracts/quickstart — не требуются для этапа 1; отмечены ✗ скриптом setup)

**Tests**: тесты явно требуются спекой (FR-004) — включены в Phase 3.

**Status**: **ВСЕ ЗАДАЧИ ВЫПОЛНЕНЫ** — проверено CI run `49659481360` (16/16, 2026-12-15), APK SHA-256 `900c530f71bd236197b24ea88c89595ef2f86897c9ae919fb3ec24d5ca1f03e9`.

## Phase 1: Setup (Shared Infrastructure)

- [x] T001 Создать структуру проекта Godot (`project.godot`, `icon.svg`, `.gitignore`, `Docs/`)
- [x] T002 Закрепить версии в `Docs/CI/Toolchain.md` (Godot 4.8-stable, JDK 17, SDK build-tools 36.1.0)
- [x] T003 [P] Настроить `export_presets.cfg`: Android/Gradle, min_sdk 34, target_sdk 36, arm64-only, package `com.kaskad.nightracing`

---

## Phase 2: Foundational (Blocking Prerequisites)

**⚠️ CRITICAL**: без этого ни одна пользовательская история не работает.

- [x] T004 [P] Собрать workflow `.github/workflows/android-ci.yml` (checkout → JDK → cmdline-tools → SDK → кэш Godot → шаблоны → editor settings → импорт)
- [x] T005 Создать техническую сцену `scenes/technical_boot.tscn` (+`.gd`): примитивы, ночное освещение, BuildLabel «ТЕХНИЧЕСКАЯ СБОРКА», подписи Android/minSdk 34, FPS-счётчик
- [x] T006 [P] Подписать APK: ephemeral-ключ `keytool` в CI, переменные Godot keystore env

---

## Phase 3: User Story 1 — Установочный APK из CI (P1) 🎯 MVP

### Tests for User Story 1

- [x] T007 `tests/test_runner.gd`: версия/сцена/BuildLabel/minSdk/иконка/пресет — 5 утверждений, честный exit code

### Implementation for User Story 1

- [x] T008 Экспорт в CI: `--install-android-build-template --export-release "Android" build/android/...`
- [x] T009 SHA-256 + `DOWNLOAD.txt` + STEP_SUMMARY + `::notice::` с хэшем/размером/артефактом
- [x] T010 upload-artifact `KaskadRacing-technical-android-${{ github.sha }}` (7 дней, `if-no-files-found: error`), отмена устаревших ранов concurrency

---

## Phase 4: User Story 2 — Автопроверка маркеров (P2)

### Tests for User Story 2

- [x] T011 apksigner verify (v2+), badging: package/versionCode/`minSdkVersion:'34'` **и** `sdkVersion:'34'` (оба формата aapt2)/targetSdk 36/native-code arm64
- [x] T012 Manifest dump: `uses-sdk` minSdk 34; нативные `.so` только `lib/arm64-v8a/`; флаг debuggable отсутствует; FAIL-аккумуляция + `trap ERR` с LINENO

### Implementation for User Story 2

- [x] T013 Smoke-прогон 300 кадров в headless CI перед экспортом

---

## Phase 5: User Story 3 — Автономность и нулевой бюджет (P3)

- [x] T014 Зафиксировать fallback Unity→Godot (run `49631343610`, Preflight fail) в `Docs/CI/Toolchain.md`
- [x] T015 `permissions: contents: read` только; без платных экшенов/сервисов; публичность не менялась; ветка `arena/176f7d1a-klon` сохранена
- [x] T016 `Docs/Progress/NEXT.md`: результаты, команды скачивания, хэш APK, следующая задача, блокеры

---

## Phase 6: Polish & Cross-Cutting Concerns

- [x] T017 README: быстрый старт + инструкция установки APK
- [x] T018 Чистка: удалены дублирующие артефакты старых ранов (AC.3 — один финальный артефакт)
- [x] T019 Инвентарь скиллов Spec Kit/каталога: `Docs/Tools/Skills.md`

## Dependencies & Execution Order

Phase 1 → 2 → 3 (MVP) → 4 → 5 → 6; внутри Phase 3 T007 до T008 (тесты до экспорта).

## Notes

- Этап завершён: зелёный ран `49659481360`, артефакт `KaskadRacing-technical-android-39f6e9d…` (27,062,389 B), инструкция в `Docs/CI/Toolchain.md`.
- Следующая фича Spec Kit: `002-stage-2-vertical-slice` (создаётся скриптом `create-new-feature.sh` при старте этапа 2).
