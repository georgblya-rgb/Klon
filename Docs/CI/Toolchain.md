# Тулчейн Android-сборки «Каскад: Ночные заезды»

Статус: **этап 1 (технический APK)**. Движок: **Godot 4.8-stable** (fallback по AC.2/AD.2, см. раздел «Почему Godot»).

## Закреплённые версии (pinned)

| Компонент | Версия | Где закреплено |
|---|---|---|
| Godot (бинарник Linux x86_64) | `4.8-stable` | `.github/workflows/android-ci.yml`, env `GODOT_VERSION` |
| Godot export templates | `4.8.stable` (каталог `export_templates/4.8.stable`) | env `GODOT_DIR_VERSION`; URL: `godotengine/godot-builds/releases/download/4.8-stable/` |
| JDK | Temurin **17** | `actions/setup-java@v4`, `java-version: "17"` (в `config.gradle` Godot: `javaVersion = 17`) |
| Android build-tools | **36.1.0** | env `BUILD_TOOLS` (в `config.gradle` Godot: `buildTools = '36.1.0'`) |
| Android platform | **android-36** | env `ANDROID_PLATFORM` (`compileSdk = 36`) |
| Android NDK | **29.0.14206865** | env `ANDROID_NDK` (`ndkVersion` в build.gradle) |
| Android cmdline-tools | `latest` (каталог `cmdline-tools/latest` — его требует Godot) | шаг `Install pinned Android SDK packages` |
| Gradle / AGP / Kotlin | Gradle из wrapper шаблона Godot; **AGP 8.13.2**, **Kotlin 2.1.21** | закреплены в `android_source.zip` экспорт-шаблона Godot (`config.gradle`) |
| Runner | `ubuntu-latest` (стандартный бесплатный) | workflow `runs-on` |
| minSdk / targetSdk | **34** / 36 | `export_presets.cfg`: `gradle_build/min_sdk`, `gradle_build/target_sdk` |
| ABI | **arm64-v8a only** | `export_presets.cfg`: `architectures/arm64-v8a=true`, остальные `false` |
| Package id | `com.kaskad.nightracing` | `export_presets.cfg`: `package/unique_name` |
| Ретеншн артефактов | **7 дней** | workflow `retention-days: 7` (AC.3) |

## Почему Godot, а не Unity (AC.2, запись решения)

1. Unity-ветка `arena/176f7d1a-klon` (чужая работа — **не удалять**, AD.1) содержит GameCI-пайплайн `Technical Android APK`.
2. Запуск `49631343610` завершился на шаге **Preflight**: `Unity Personal activation secrets missing; see Docs/CI/Toolchain.md`. EditMode/PlayMode/сборка не выполнялись, APK не получен.
3. Секреты активации (`UNITY_LICENSE`, `UNITY_EMAIL`, `UNITY_PASSWORD`) может добавить только владелец репозитория через веб-интерфейс GitHub; **запрашивать их в чате запрещено** (AD.1), а ожидать действий владельца между этапами нельзя (AD.1).
4. Итог по AC.2: «бесплатная штатная активация Unity объективно недоступна» → **переход на бесплатный Godot 4 без покупки и без промежуточного согласования**. Покупка подписки для разблокировки сборки запрещена (AC.1/AC.2).
5. Квота GitHub Actions: репозиторий публичный → стандартный `ubuntu-latest` в бесплатной безлимитной квоте для публичных репозиториев; платное потребление не включается (AC.3). Проверка `actions/permissions` через API токена недоступна (403) — это не блокер, публичные репозитории не тарифицируются.

## Как устроен CI (`.github/workflows/android-ci.yml`)

Стадии (по спецификации: checkout → валидация → тесты → build → проверки → SHA-256 → артефакт):

1. `checkout` (закреплённый коммит ветки).
2. `setup-java` Temurin 17 + `setup-android` + `sdkmanager` закреплённых пакетов (platform-tools, android-36, build-tools 36.1.0, cmdline-tools/latest, NDK 29.0.14206865). Лицензии принимаются автоматически, бесплатно.
3. Установка Godot 4.8-stable + android-части export-шаблонов из `godot-builds` (кеш `actions/cache`).
4. Запись настроек редактора Godot (`~/.config/godot/editor_settings-4.tres`): `export/android/android_sdk_path`, `export/android/java_sdk_path` — **без секретов**.
5. `godot --headless --import` — импорт на свежем чекауте.
6. **Smoke test**: прогон `technical_boot.tscn` 300 кадров, grep `SCRIPT ERROR|^ERROR:` в логе (exit code у Godot нечестный — код берётся из лога).
7. **GDScript-тесты**: `tests/test_runner.gd` (SceneTree-раннер, честный `quit(1)`): метаданные проекта, загрузка главной сцены, маркировка «ТЕХНИЧЕСКАЯ СБОРКА», Android-only пресет, minSdk 34, arm64.
8. **Подпись**: одноразовый keystore генерируется в рантайме через `keytool` JDK и передаётся Godot через переменные `GODOT_ANDROID_KEYSTORE_RELEASE_*` / `GODOT_ANDROID_KEYSTORE_DEBUG_*`. Файл и пароль **не коммитятся и не запрашиваются в чате** (AC.2).
9. **Экспорт**: `godot --headless --export-release "Android"`. Используется Gradle-путь (`gradle_build/use_gradle_build=true`) — он единственный, где `gradle_build/min_sdk="34"` попадает в манифест через `-Pexport_version_min_sdk=34` (в non-Gradle пути Godot 4.8 не патчит `minSdkVersion` в шаблонном APK).
10. **Автопроверки APK** (наличие файла важнее кода выхода, из спецификации):
    - `apksigner verify --verbose --print-certs` — подпись валидна, v2-схема;
    - `aapt2 dump badging` — package id `com.kaskad.nightracing`, `versionCode='1'`, `sdkVersion:'34'`, `native-code: 'arm64-v8a'` (без чужих ABI);
    - `unzip -l` — нативные библиотеки только в `lib/arm64-v8a/*.so`;
    - `aapt2 dump xmltree AndroidManifest.xml` — флаг `debuggable` не установлен (release-сборка);
    - `minSdkVersion`/`targetSdkVersion` фиксируются в evidence.
11. **SHA-256**: `sha256sum` → файл `*.apk.sha256` (проверка: `sha256sum -c`).
12. **Артефакт**: `KaskadRacing-technical-android-<полный SHA коммита>` — APK + sha256 + DOWNLOAD.txt + evidence (badging, apksigner, логи), ретеншн 7 дней.

## Скачивание APK (инструкция для владельца)

1. GitHub → репозиторий → вкладка **Actions** → workflow **«Technical Android APK (Godot)»** → последний зелёный запуск.
2. Внизу страницы рана → **Artifacts** → `KaskadRacing-technical-android-<sha>` → **Download artifact** (ZIP, 7 дней хранения).
3. Распаковать: `unzip KaskadRacing-technical-android-*.zip`
4. Проверить: `sha256sum -c KaskadRacing-technical.apk.sha256`
5. Установить: `adb install -r KaskadRacing-technical.apk` (телефон Android 14+, ARM64) либо открыть APK файлом на телефоне.

Та же инструкция лежит в `DOWNLOAD.txt` внутри артефакта и в Step Summary рана.

## Политика подписи

- **Технический APK (этап 1)** — одноразовый CI-ключ `keytool`, генерируется в раннере, живёт только во время запуска. НЕ release-подпись.
- **QA/релизный ключ** — в будущем: владелец создаёт keystore сам и складывает в **GitHub Secrets репозитория через веб-интерфейс** (никогда в чат, никогда в Git). До тех пор релизная подпись не используется.
- Покупка платной подписи/сервисов — запрещена (AC.1).

## Локальная сборка (без CI)

```bash
# Требуется: Godot 4.8-stable, JDK 17, Android SDK (platforms;android-36, build-tools;36.1.0, ndk;29.0.14206865)
godot --headless --path . --import
godot --headless --path . --script res://tests/test_runner.gd
godot --headless --path . --export-release "Android" build/android/KaskadRacing-technical.apk
```

Для локального экспорта нужны настройки редактора (SDK/JDK пути) и keystore — см. разделы выше; секреты локально и в Git не хранятся.

## Статус верификации (этап 1)

- **Зелёный ран**: `49658483101` (коммит `a6b4ad4`), 16/16 шагов, ~2 мин; предыдущий зелёный `49657550317` (`aa543b5`).
- **APK**: 71 882 758 байт, SHA-256 `e74eaff0ab21d08654951a0bff77d2e1168b57b413b743581302a280b812dedb` (хэш каждой сборки публикуется аннотацией `APK SHA-256:` в ране).
- **Артефакт**: `KaskadRacing-technical-android-<sha>` (ZIP ≈25.8 MiB, ретеншн 7 дней).
- Факты из проверок: `minSdkVersion=34`, `targetSdkVersion=36`, package `com.kaskad.nightracing`, `versionCode=1`, ABI только `arm64-v8a`, подпись v2 (ephemeral keytool), `debuggable` не установлен.
- **Известные предупреждения (не блокируют)**: `actions/checkout@v4`, `actions/cache@v4`, `actions/setup-java@v4`, `actions/upload-artifact@v4` выполняются на принудительном node24 и ругаются на deprecation; миграция на новые majors — техработа при следующем удобном случае (не ломать зелёный пайплайн без нужды).

### История исправлений (полезно при рецидивах)

1. `android-actions/setup-android@v3` (node20) падал на принудительном node24 → заменён на ручную установку закреплённого cmdline-tools.
2. `--install-android-build-template` отдельно от экспорта висит в редакторе → передаётся только вместе с `--export-release`.
3. Экспорт требует `rendering/textures/vram_compression/import_etc2_astc=true` в `project.godot`.
4. В build-tools 36.x `aapt2 dump badging` печатает `minSdkVersion:'N'` (а не старое `sdkVersion:'N'`) — проверки принимают оба формата.
5. Логи ранов недоступны из рабочей песочницы агента → ошибки дублируются через `::error::`-аннотации (видны через `gh api .../check-runs/{id}/annotations`).

## Скиллы (AD.2)

Используются `godot-*` скиллы каталога `gamedev-skills/awesome-gamedev-agent-skills` вместо Unity-скиллов:

- `godot-export` — экспорт и CLI, шаблоны, пресеты;
- `godot-gdscript-headless-testing` — headless-тесты с честным exit code;
- `godot-gdscript`, `godot-3d-essentials`, `godot-ui-control`, `godot-signals-groups` — для этапов вертикального среза и полной игры.
