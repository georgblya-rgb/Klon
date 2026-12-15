# Установленные агент-скиллы и инструменты

Обновлено: 2026-12-15 (UTC). Установлено по запросу владельца: «Установи скилы с GitHub и следуй им при необходимости».

## Источники и повторная установка

| Инструмент | Источник | Команда установки |
|---|---|---|
| Каталог геймдев-скиллов (82 скилла + router) | `github.com/gamedev-skills/awesome-gamedev-agent-skills` (Apache-2.0) | `npx skills add gamedev-skills/awesome-gamedev-agent-skills -y` |
| `android-profiler` | `github.com/android/skills` (Google) | клон репо → скопировать `profilers/android-profiler/` в `.agents/skills/` |
| Spec Kit (`specify`) | `github.com/github/spec-kit` (MIT) | `uv tool install specify-cli` → `specify init --here --force --non-interactive --integration none` |
| `graphifyy` (`graphify`) | `github.com/Graphify-Labs/graphify` → PyPI `graphifyy` | `uv tool install graphifyy` → `graphify extract . --code-only` |

- Точные пины (коммиты каталога) — в `skills-lock.json` в корне репозитория.
- Файлы скиллов лежат в `.agents/skills/`, `agent/skills/` и симлинках `.claude/skills/` → **в Git не коммитятся** (сторонний код, лицензии; переставляются командами выше).

## Запрошенные 14 скиллов: статус и применение

| # | Скилл | Статус | Когда применять |
|---|---|---|---|
| 1 | Spec Kit | Установлен: CLI `specify`, инфраструктура `.specify/`, конституция `.specify/memory/constitution.md`, фича `specs/001-stage-1-technical-apk/` (spec/plan/tasks) | Процесс каждого этапа: спецификация → план → задачи → реализация → проверка. Новая фича: `./.specify/scripts/bash/create-new-feature.sh --short-name <name> "<описание>"` |
| 2 | `unity-build-pipeline` | Установлен (каталог) | **Справочно**: стек проекта — Godot (AC.2/AD.2). Адаптировать идеи CI/сборки под `godot-export` и `.github/workflows/android-ci.yml`; буквално Unity-примерам не следовать |
| 3 | `unity-csharp-scripting` | Установлен | Справочно: язык проекта — GDScript; см. `godot-gdscript`, `godot-csharp` |
| 4 | `unity-input-system` | Установлен | Этап 2+: аркадное управление/дрифт — концепции переносить, API — Input Godot (`input-systems`, `godot-*`) |
| 5 | `unity-physics` | Установлен | Этап 2+: физика гоночной модели — см. `godot-physics`, `physics-tuning` |
| 6 | `physics-tuning` | Установлен | Этап 2+: тюнинг сцепления/дрифта/нитро — применяется концептуально к Godot |
| 7 | `camera-systems` | Установлен | Этап 2+: камера погони/кинематографика — применяется концептуально |
| 8 | `shader-programming` | Установлен | Этап 2+: мокрый ночной асфальт, свет, — см. `godot-shaders` |
| 9 | `save-systems` | Установлен | Этап 2+: сохранение прогресса/энергии — применяется концептуально (Godot `ConfigFile`/resources) |
| 10 | `graphifyy` | Установлен; граф построен (`graphify extract . --code-only`) | После значимых рефакторингов — перегенерировать граф; локально в `graphify-out/` (в Git не коммитится). Полезные команды: `graphify explain "<node>"`, `graphify path "A" "B"`. **Ограничение (проверено 2026-12-15)**: экстрактор 0.9.112 не парсит GDScript/.tscn/.godot — в графе пока CI-workflow и Spec Kit-скрипты; при обновлении пакета перепроверить поддержку `.gd` |
| 11 | `performance-optimization` | Установлен | Этап 2+: профилирование кадров/памяти перед замером FPS |
| 12 | `unity-build-size` | Установлен | Справочно: размер APK держим через Godot export-настройки; Unity-примеры адаптировать |
| 13 | `android-profiler` | Установлен из `github.com/android/skills` | Этап 2+: замеры на реальном устройстве (CPU/GPU/кадры, heap) |
| 14 | `perfetto-trace-analysis` | **Отдельного скилла в `android/skills` нет** (поиск по репо пуст): содержимое входит в `android-profiler` — `workflows/perfetto-trace-recording/`, `references/perfetto/` | Этап 2+: запись и анализ Perfetto-трейсов для отчёта по 90+ FPS / UNVERIFIED |
| 15 | `ponytail` | Установлен из `github.com/DietrichGebert/ponytail` (MIT) → `.agents/skills/ponytail/SKILL.md` | Режим «ленивого senior» на весь проект: минимальный полный диф, без незапрошенной гибкости, корень причины бага, тест на нетривиальную логику, в конце ответа — что пропущено и какие риски. Запреты скилла (валидация, обработка ошибок, доступность, калибровка железа) не сокращаются |

## Что уже применено (следование скиллам)

- **Spec Kit**: заполнена конституция проекта, создана и закрыта фича `001-stage-1-technical-apk` (все задачи отмечены, статус Verified в spec.md).
- **graphifyy**: граф сгенерирован (команда выше); скилл `graphify` установлен в пользовательские каталоги `~/.claude/skills/` и `~/.agents/skills/`. Учтено ограничение: без поддержки GDScript экстрактором граф сейчас покрывает CI и Spec Kit-инфраструктуру; для игрового кода следить за обновлениями `graphifyy`.
- **Дисциплины (physics-tuning, camera-systems, shader-programming, save-systems, performance-optimization)** и **android-profiler** — применяются на этапе 2 (вертикальный срез); сейчас, до геймплейного кода и устройства, их применять не к чему.
- **Unity-скиллы**: по AC.2/AD.2 НЕ переводят проект на Unity — используются только как справка, главные для стека `godot-*` скиллы (в каталоге установлены: `godot-3d-essentials`, `godot-physics`, `godot-shaders`, `godot-export`, `godot-gdscript-headless-testing` и др.).

## Скилл router

`router/SKILL.md` (в `.agents/skills/router/`) — маршрутизатор каталога: подсказывает, какой скилл взять под задачу (2D/3D, движок, жанр, дисциплина).
