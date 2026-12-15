# NEXT — точка продолжения (пишется по AD.1 при окончании сессии/контекста)

Обновлено: 2026-12-15 (UTC). Ветка: `arena/273139c8-klon`.

## Что сделано на этой итерации

- Проверены доступы: репозиторий `georgblya-rgb/Klon` публичный, auth `gh` работает, квота Actions для публичного репозитория бесплатна.
- Зафиксирована причина отказа от Unity (AC.2): ран `49631343610` ветки `arena/176f7d1a-klon` упал на Preflight — нет секретов активации Unity Personal; секреты в чате не запрашиваются (AD.1), покупка запрещена (AC.1). Чужая ветка и её работа сохранены (AD.1).
- Создан Android-only проект **Godot 4.8-stable**: `project.godot`, `export_presets.cfg` (только Android, minSdk 34, arm64-v8a, Gradle-путь), техническая сцена `scenes/technical_boot.tscn` с явной маркировкой «ТЕХНИЧЕСКАЯ СБОРКА — НЕ ФИНАЛЬНАЯ ИГРА», headless-тесты `tests/test_runner.gd`.
- CI: `.github/workflows/android-ci.yml` — закреплённые версии, импорт, smoke, тесты, ephemeral-подпись keytool, экспорт, автопроверки (apksigner/badging/ABI/debuggable), SHA-256, артефакт на 7 дней с инструкцией скачивания.
- Документация: `Docs/CI/Toolchain.md` (версии, решение, инструкция), `Docs/Spec/*` (конституция/спецификация/план/задачи — ручной аналог Spec Kit по AD.2).
- Установлены скиллы и инструменты по запросу владельца (2026-12-15): каталог `gamedev-skills` (82 скилла + router) в `.agents/skills/`, `android-profiler` из `github/android/skills`, **Spec Kit** (`specify` + `.specify/` + конституция + фича `specs/001-stage-1-technical-apk/` со spec/plan/tasks), **graphifyy** (`graphify extract . --code-only`). Инвентарь, статус 14 запрошенных скиллов и команды перестановки: `Docs/Tools/Skills.md`; пины каталога: `skills-lock.json`. В Git не коммитятся только сторонние копии скиллов (`.gitignore`).

## Команды

```bash
git push origin arena/273139c8-klon        # публикация ветки -> триггер CI
gh run list --repo georgblya-rgb/Klon --limit 5
gh run view <run-id> --log-failed           # диагностика упавшего шага
gh run download <run-id> -n KaskadRacing-technical-android-<sha> -D out/
sha256sum -c out/KaskadRacing-technical.apk.sha256
adb install -r out/KaskadRacing-technical.apk
```

## Результаты / хэш APK

- **Статус этапа 1: ВЫПОЛНЕНО.** Зелёный прогон CI `49659481360` (коммит `39f6e9d`, все 16 шагов ✓; предыдущие зелёные: `49658483101` @ `a6b4ad4`, `49657550317` @ `aa543b5`).
- **APK**: `KaskadRacing-technical.apk`, 71 882 758 байт (~68.5 MiB; в артефакте ZIP ~27 MiB — .so ужимаются).
- **SHA-256 APK** (сборка `39f6e9d`): `900c530f71bd236197b24ea88c89595ef2f86897c9ae919fb3ec24d5ca1f03e9`
  (каждая пересборка даёт новый хэш — актуальный публикуется аннотацией `APK SHA-256:` в последнем зелёном ране; в репозитории оставлен ровно один артефакт, дубликаты старых ранов удалены).
- **Артефакт**: `KaskadRacing-technical-android-39f6e9d746883039a2bb867868115b3eb8d8e4ad` (ZIP 27 062 389 байт, хранение 7 дней).
- **Проверки в ране**: apksigner (v2) ✓; badging: package `com.kaskad.nightracing`, `versionCode='1'`, `minSdkVersion:'34'`, `targetSdkVersion:'36'`, `native-code: 'arm64-v8a'`; в манифесте `minSdkVersion=34`; нативные .so только `lib/arm64-v8a/`; `debuggable` не установлен (release); smoke-сцен 300 кадров без ERROR; GDScript-тесты 5/5.
- **Скачивание**: `gh run list --repo georgblya-rgb/Klon --limit 1` → последний зелёный ран → Artifacts → `KaskadRacing-technical-android-<sha>` → `sha256sum -c` → `adb install -r` (подробно: `Docs/CI/Toolchain.md` и `DOWNLOAD.txt` в артефакте).

## Следующая задача

Этап 2 — **вертикальный срез** (по спецификации, после первого APK): одна полноценная гонка на тех же закреплённых версиях — оригинальный кузов (эскиз, не чужая модель), аркадное управление и дрифт, соперники, нитро, HUD, финишный экран, сохранение; тяжёлый кейс «мокрый ночной асфальт + свет + трафик + нитро»; замер FPS на Dimensity 8300-Ultra 90+ либо пометка **UNVERIFIED** с воспроизводимым сценарием замера (без реального устройства в рантайме агента — UNVERIFIED, AC.3/AD.3).

Работать по Spec Kit: создать фичу `./.specify/scripts/bash/create-new-feature.sh --short-name stage-2-vertical-slice "Vertical slice"` → spec.md → plan.md → tasks.md (критерии брать из TXT, разделы этапа 2). Применять скиллы по `Docs/Tools/Skills.md`: дисциплины (physics-tuning, camera-systems, shader-programming, save-systems, performance-optimization) концептуально к Godot-коду, `android-profiler`/Perfetto — при наличии устройства; Unity-скиллы только справочно (движок не менять).

## Блокеры

- **Нет физического устройства** у агента → аппаратный критерий 90+ FPS на Dimensity 8300-Ultra до его появления = **UNVERIFIED** (не PASS). Минимальное действие владельца (когда понадобится): выполнить `adb install -r` того же APK по SHA-256 и приложить отчёт — но это этап 2+, сейчас не требуется.
- Unity-путь не блокер: заменён на Godot по AC.2. Вернуть Unity можно только если владелец сам добавит секреты активации в GitHub UI; это НЕ требуется для текущего этапа.
