# Klon — «Каскад: Ночные заезды»

Мобильная аркадная гонка для **Android 14+ (minSdk 34, arm64-v8a)**, собираемая в устанавливаемый APK через GitHub Actions. Рабочее название проекта; товарная марка не проверена.

**Статус:** полная сборка (спеки 001–006): 36 машин, 6 трасс, 50 событий карьеры, 32 спецсобытия, режимы (быстрая/спринт/циркулярная/дрифт/КУГ), тюнинг, звук, пауза; маркировка технической сборки сохранена. Аппаратная приёмка (FPS/графика/экономика по AA) — на устройстве владельца. Подробные контракты: `specs/`, `Docs/Spec/`.

## Сборка APK (бесплатно, без покупок)

1. GitHub → **Actions** → workflow **«Technical Android APK (Godot)»** → последний зелёный запуск.
2. **Artifacts** → `KaskadRacing-technical-android-<sha>` → **Download artifact** (хранится 7 дней).
3. `unzip` → `sha256sum -c KaskadRacing-technical.apk.sha256` → `adb install -r KaskadRacing-technical.apk`.

Те же шаги — в `DOWNLOAD.txt` внутри артефакта и в Step Summary рана.

## Стек (закреплён)

- Движок: **Godot 4.8-stable** (fallback по AC.2 — бесплатная Unity-активация недоступна; см. `Docs/CI/Toolchain.md`).
- CI: GitHub Actions, `ubuntu-latest`, Temurin JDK 17, Android SDK 36 / build-tools 36.1.0 / NDK 29.0.14206865.
- Подпись этапа 1: одноразовый `keytool`-ключ в CI; релиз-ключ — только GitHub Secrets владельца (не в Git/чате).

## Структура

```
project.godot            — Android-only проект Godot 4.8
export_presets.cfg       — пресет Android: minSdk 34, arm64-v8a, Gradle
scenes/technical_boot.*  — техническая сцена-маркер (явно помечена)
tests/test_runner.gd     — headless-тесты с честным exit code
.github/workflows/       — android-ci.yml (сборка + автопроверки + артефакт)
Docs/CI/Toolchain.md     — закреплённые версии, инструкции, запись решения
Docs/Spec/               — конституция/спецификация/план/задачи (этапы)
Docs/Progress/NEXT.md    — точка продолжения сессии (AD.1)
```

## Локальная проверка

```bash
godot --headless --path . --import
godot --headless --path . --script res://tests/test_runner.gd
godot --headless --path . --export-release "Android" build/android/KaskadRacing-technical.apk
```
