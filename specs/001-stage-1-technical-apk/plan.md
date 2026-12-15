# Implementation Plan: Этап 1 — технический Android-APK

**Branch**: `001-stage-1-technical-apk` (работа: `arena/273139c8-klon`) | **Date**: 2026-12-15 | **Spec**: [spec.md](./spec.md)

## Summary

Собрать минимальную Android-only сборку игры «Каскад: Ночные заезды», которая ставится на устройство Android 14+ (arm64) и выходит ЦЕЛИКОМ из CI: push → GitHub Actions → импорт → smoke → тесты → экспорт APK → автопроверки → SHA-256 → артефакт с инструкцией. Технический статус сборки виден в UI (BuildLabel) и в имени артефакта. Движок — Godot 4.8-stable (fallback с Unity по AC.2, причина и история — `Docs/CI/Toolchain.md`).

## Technical Context

**Language/Version**: GDScript, Godot **4.8-stable** (шаблоны экспорта `4.8.stable`)

**Primary Dependencies**: Android SDK (cmdline-tools, build-tools 36.1.0, platform android-36, NDK/cmake по Godot-докам), Temurin JDK 17, `keytool`/`apksigner`/`aapt2` из Android SDK

**Storage**: N/A на этом этапе (только project files; сохранения — этап 2+, скилл save-systems)

**Testing**: `tests/test_runner.gd` (SceneTree-скрипт, честный exit code, 5 утверждений) + smoke-прогон `scenes/technical_boot.tscn` 300 кадров в headless CI

**Target Platform**: Android 14+ (minSdk 34), ARM64 (`arm64-v8a`), package `com.kaskad.nightracing`

**Project Type**: mobile-app (Godot-проект + Gradle-экспорт, единый APK)

**Performance Goals**: на этапе 1 — информационный FPS-счётчик в сцене; аппаратный критерий 90+ FPS НЕ заявляется (UNVERIFIED до этапа 2 с реальным устройством)

**Constraints**: бюджет 0 ₽; без ручной сборки; без чужих ассетов/брендов; без IAP/рекламы; diagnostics через `::error/notice::` (логи ранов недоступны из песочницы)

**Scale/Scope**: 1 сцена, 1 пресет, 5 тестов, 1 workflow (16 шагов), 1 артефакт/ран

## Constitution Check

*GATE: Must pass before Phase 0 research. Re-check after Phase 1 design.*

- **I. Нулевой бюджет (AC)** — PASS: только бесплатный Godot/JDK/SDK/раннер; подпись — keytool; покупок нет.
- **II. Автономность и честность (AD)** — PASS: работал без подтверждений; блокер Unity зафиксирован и решён минимально (AC.2); NEXT.md заполнен; ветка Unity сохранена; секреты в чат не запрашивались.
- **III. Оригинальный контент и честные метрики (AB/AA/Y/Z)** — PASS: примитивы/подписи оригинальны; FPS-заявлений на этапе 1 нет.
- **IV. Android-only и CI-воспроизводимость** — PASS: единственный workflow, все 16 шагов, автопроверки манифеста/подписи/ABI.
- **V. Приоритеты и этапность** — PASS: AC/AD выполнены первыми; этапы 2–3 не начаты раньше времени.

Re-check после Phase 1: без отклонений (Complexity Tracking пуст).

## Project Structure

### Documentation (this feature)

```text
specs/001-stage-1-technical-apk/
├── plan.md              # этот файл
├── spec.md              # критерии приёмки этапа 1 (заполнен)
└── tasks.md             # чеклист выполнения (все пункты отмечены)

Docs/
├── Spec/{00-constitution,01-spec,02-plan,03-tasks}.md   # исходные документы этапа 1 (история)
├── CI/Toolchain.md      # закреплённые версии + история починки CI + статус верификации
├── Progress/NEXT.md     # результаты, команды, хэш APK, следующая задача
└── Tools/Skills.md      # инвентарь установленных скиллов и их применение
```

### Source Code (repository root)

```text
project.godot            # Godot 4.8, Android-only, mobile renderer, ETC2/ASTC
export_presets.cfg       # Android/Gradle: min_sdk 34, target_sdk 36, arm64-only
icon.svg                 # оригинальная иконка
scenes/
├── technical_boot.tscn  # техническая сцена (примитивы, свет, подписи, FPS)
└── technical_boot.gd
tests/test_runner.gd     # 5 headless-утверждений, честный exit code
.github/workflows/android-ci.yml  # 16-шаговый пайплайн + верификация + notice
README.md                # быстрый старт + инструкция скачивания APK
```

## Complexity Tracking

Нет отклонений от конституции; упрощения не требуются. Сложность этапа — только в починке CI (см. `Docs/CI/Toolchain.md`, раздел Fix History: cmdline-tools, шаблоны, ETC2-ключ, badging-формат aapt2 36).
