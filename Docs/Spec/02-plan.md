# План (plan) — технический стек и порядок работ

Замена Unity/URP/C# инструкций выбранному стеку — по AC.2, без согласования.

## Стек (закреплён)

- **Движок:** Godot **4.8-stable**, рендер `mobile` (Vulkan), GDScript 2.0 со статической типизацией.
- **Платформа:** Android-only. minSdk 34, targetSdk 36, arm64-v8a, APK (не AAB), Gradle-путь экспорта (единственный путь, где minSdk из пресета попадает в манифест).
- **CI:** GitHub Actions, `ubuntu-latest`, Temurin JDK 17, Android SDK (build-tools 36.1.0, platform android-36, NDK 29.0.14206865, cmdline-tools/latest), Godot-бинарник и android-шаблоны из официального `godot-builds` (кеш).
- **Подпись этапа 1:** ephemeral `keytool`-ключ в раннере (env `GODOT_ANDROID_KEYSTORE_*`), не в Git. Релиз-ключ владельца — позже, только GitHub Secrets UI.
- **Инструменты контента (этапы 2–3):** Blender, Krita/GIMP, Audacity; все материалы собственные или с подтверждёнными правами (AB).

## Архитектура (этап 2+, ориентиры из оригинала адаптированы под Godot)

- `scenes/` — сцены; autoloads: `Save` (JSON в `user://`), `Energy` (12/12, +1/480с), `Garage` (36 машин, чертежи), `RaceFlow` (состояния заезда), `Economy`.
- Контроллер аркадной езды: `CharacterBody3D`-подобная логика на Godot-физике, дрифт/нитро как параметры кузова.
- HUD — `CanvasLayer` + `Control` (скилл `godot-ui-control`); сигналы — типизированные (скилл `godot-signals-groups`).
- Тяжёлый кейс освещения — `WorldEnvironment` + прожекторы/мокрый асфальт, профили качества ступенями (по слабости устройства).

## Порядок работ

1. ~~Этап 1: проект + CI + техническая сцена~~ → зелёный прогон CI, APK, sha256 (текущая итерация).
2. Этап 2: вертикальный срез одной гонки; после — QA на реальном устройстве (AD.3) или UNVERIFIED.
3. Этап 3: каталоги (36/6/50/32), экономика, спецсобытия; приёмка по Y/Z.

## Риски и митигации

- Unity Personal недоступен → уже заменён на Godot (AC.2), запись в `Docs/CI/Toolchain.md`.
- Нет устройства у агента → UNVERIFIED + воспроизводимый сценарий; не выдавать PASS.
- Диск/время раннера под NDK → кеш Godot, только android-часть tpz, ретеншн 7 дней, concurrency-cancel.
- Ошибки ручного `export_presets.cfg` → автопроверки в CI + headless-тесты на пресет (Android-only, minSdk, arm64).
