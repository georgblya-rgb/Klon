# Android CI workflow — зона CI-исполнителя

Интегратор **не создаёт** `android-ci.yml`, чтобы не дублировать зону CI.

CI-исполнитель добавляет сюда workflow по V6 AA.6 и `Docs/Tasks/01-CI.md`:

- checkout → валидация (SDK/license/LFS/сцены) → EditMode/PlayMode тесты (XML)
  → batch build IL2CPP arm64 → проверка manifest/подписи (`apksigner`, `minSdk=34`,
  ABI, `debuggable`) → SHA-256 → артефакт
  `KaskadRacing-android-<version>-<sha>.apk` + `.sha256` + логи без секретов.
- Стандартный Linux runner, бесплатная квота GitHub Actions (AC.3).
- Секреты Unity/подписи — только GitHub Secrets/Environments, не в Git, не в логах.
- Точка входа сборки: `Build.AndroidCI.BuildApk` (`Assets/Editor/Build/`).

Каждый workflow перед коммитом: `actionlint` / проверка `on`-событий и `permissions`
(минимальные права). Не ставить `pull_request_target` без необходимости.
