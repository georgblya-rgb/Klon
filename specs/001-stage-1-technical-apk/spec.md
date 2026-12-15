# Feature Specification: Этап 1 — технический Android-APK (Каскад: Ночные заезды)

**Feature Branch**: `001-stage-1-technical-apk` (имя-конвенция Spec Kit; работа ведётся в ветке сессии `arena/273139c8-klon`)

**Created**: 2026-12-15

**Status**: Implemented & Verified (CI run `49659481360`, 16/16 шагов, 2026-12-15)

**Input**: User description: «Android-проект с закреплёнными версиями и установочным APK через CI (AC.1–AC.5) после fallback Unity→Godot (AC.2, причина в Docs/CI/Toolchain.md)»

## User Scenarios & Testing *(mandatory)*

### User Story 1 — Владелец получает установочный APK из CI (Priority: P1)

Владелец пушит ветку — GitHub Actions собирает APK, проверяет его и публикует как артефакт вместе с SHA-256 и инструкцией скачивания. Владелец скачивает ZIP, сверяет хэш, ставит `adb install -r` на устройство Android 14+ (arm64).

**Why this priority**: AC.1 — установочный APK из CI без ручной сборки — основной результат этапа; без него нечего проверять на устройстве.

**Independent Test**: Запуск workflow на push; в ране есть артефакт `KaskadRacing-technical-android-<sha>` с APK, `DOWNLOAD.txt`, STEP_SUMMARY; на устройстве `adb install -r` проходит без ошибок.

**Acceptance Scenarios**:

1. **Given** чистый коммит в ветке, **When** сработал `android-apk.yml`, **Then** 16/16 шагов зелёные и APK-артефакт опубликован.
2. **Given** скачанный ZIP, **When** выполнить `sha256sum -c` по SHA-256 из STEP_SUMMARY/notice, **Then** контроль сходится.
3. **Given** APK, **When** `adb install -r`, **Then** установка успешна (minSdk 34, arm64-v8a).

---

### User Story 2 — Проверка технических маркеров автоматически (Priority: P2)

CI сам проверяет маркеры этапа: подпись v2, package id, версия, minSdk, ABI, отсутствие debuggable, наличие нативных .so arm64; smoke-сцена и headless-тесты честно сообщают о провале.

**Why this priority**: AC.3/AC.4 — проверка в CI обязательна, но важна после самого факта сборки (P1).

**Independent Test**: Подделать один маркер (например, minSdk) → CI падает с `::error::`; исправить → зелёный.

**Acceptance Scenarios**:

1. **Given** собранный APK, **When** шаг Verify, **Then** apksigner OK, `package='com.kaskad.nightracing'`, `minSdkVersion:'34'` (или `sdkVersion:'34'` — оба формата badging), `targetSdkVersion:'36'`, `native-code 'arm64-v8a'`, без `debuggable`.
2. **Given** сбой в одном из шагов, **When** лог CI, **Then** ран красный + понятная диагностика (`::error::`/шаг-вывод).

---

### User Story 3 — Автономность, нулевой бюджет, сохранение чужой работы (Priority: P3)

Ни один шаг не тратит деньги и не запрашивает секреты в чате; публичность репозитория не меняется; история Unity-ветки не удалена; при недоступности Unity-активации проект честно уходит на Godot с фиксацией причины.

**Why this priority**: AC.2/AD — нарушение любого пункта блокирует дальнейшую работу, но при штатном течении не заметно пользователю.

**Independent Test**: `git branch -a` показывает обе ветки; workflow не содержит purchase/платных экшенов; в чате нет запросов токенов.

**Acceptance Scenarios**:

1. **Given** неудачная активация Unity (run `49631343610`, Preflight fail), **When** применён AC.2, **Then** проект на Godot 4.8-stable, причина записана в `Docs/CI/Toolchain.md`.
2. **Given** любой шаг CI, **When** просмотр `permissions`, **Then** только `contents: read`, без покупок и платных сервисов.

---

### Edge Cases

- aapt2 build-tools 36.1.0 печатает badging как `minSdkVersion:'34'` вместо `sdkVersion:'34'` → проверка принимает оба формата.
- Лимитированный доступ к логам рана из песочницы → диагностика через `::error/notice::`-аннотации и API check-runs.
- Повторный запуск того же коммита → concurrency `android-apk-${{ github.ref }}` отменяет устаревшие раны, дубликатов артефактов не остаётся.
- Сбой `set -e` без диагностики → `trap ERR` с LINENO, FAIL-аккумуляция в Verify, дамп badging/manifest.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-001**: Сборка APK выполняется ТОЛЬКО в GitHub Actions на push/`workflow_dispatch`; ручная сборка не требуется; другие платформы (iOS/Web/десктоп) не настраиваются.
- **FR-002**: Версии инструментов закреплены и читаются из `Docs/CI/Toolchain.md`: Godot **4.8-stable** (шаблоны `4.8.stable`), JDK (Temurin 17), Android SDK (cmdline-tools/build-tools 36.1.0/platform 36), NDK/cmake по документации Godot.
- **FR-003**: APK соответствует: package `com.kaskad.nightracing`, versionCode ≥1, minSdk 34, targetSdk 36, ABI только `arm64-v8a`, подпись v2 (apksigner), без `debuggable`.
- **FR-004**: CI выполняет: импорт проекта → smoke-прогон сцены 300 кадров → `tests/test_runner.gd` (честный exit code) → экспорт → автопроверки (FR-003 + манифест + нативные .so) → SHA-256 → артефакт с инструкцией скачивания (retention 7 дней).
- **FR-005**: Технический сценарий маркирован в самом приложении (BuildLabel «ТЕХНИЧЕСКАЯ СБОРКА», подписи «Android-версия», «minSdk 34») и в имени артефакта — не выдаётся за финальную игру.
- **FR-006**: Сцена технического прицела: оригинальные примитивы, базовое ночное освещение, FPS-счётчик; рантайм стартует без ошибок импорта ресурсов (ETC2/ASTC импорт включён).
- **FR-007**: Расходы — 0 ₽; секреты запрашиваются только в GitHub Secrets владельца; публичность репозитория не меняется; ветка `arena/176f7d1a-klon` сохранена.
- **FR-008**: Причина отказа от Unity (недоступность активации на бесплатном плане) и версии инструментов зафиксированы в `Docs/CI/Toolchain.md`; фиксация истории в `Docs/Progress/NEXT.md`.

### Key Entities

- **QA APK** (`build/android/...` в ране): installable-артефакт этапа с SHA-256 и DOWNLOAD.txt.
- **Toolchain record** (`Docs/CI/Toolchain.md`): закреплённые версии + история починки CI + статус верификации.
- **Техническая сцена** (`scenes/technical_boot.tscn`): валидационный рантайм-маркер сборки.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: Зелёный ран содержит ровно один APK-артефакт; хэш из STEP_SUMMARY сходится с содержимым ZIP (`sha256sum -c`).
- **SC-002**: На устройстве Android 14+ arm64 `adb install -r` устанавливает APK с первого раза; badging подтверждает minSdk 34 и package id.
- **SC-003**: Ни один шаг CI/разработки не требует оплаты; сумма расходов = 0 ₽.
- **SC-004**: Метрики FPS для железа на этом этапе НЕ заявляются (90+ FPS — UNVERIFIED до этапа 2 с реальным устройством).
- **SC-005**: Повторяемость: любой коммит ветки даёт воспроизводимый APK с фиксированным toolchain и падает при нарушении любого маркера (проверено на подделках minSdk).

## Assumptions

- Этап 1 не включает геймплей/контент игры — только валидационная сборка (технический сценарий).
- Реального устройства в песочнице нет → установка на устройство — шаг владельца после скачивания артефакта.
- Ретеншн артефактов 7 дней; для постоянного доступа — пересборка по коммиту (SHA в имени артефакта воспроизводим).
- Unity Personal остаётся доступной альтернативой в будущем, но смена движка обратно не требуется (AC.2/AD.2).
