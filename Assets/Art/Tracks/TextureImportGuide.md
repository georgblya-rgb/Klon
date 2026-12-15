# Рекомендации по импорту текстур для Android (`Track_SaltArc`)

Все текстуры в `Assets/Art/Tracks/Textures/` имеют размер степени двойки (`1024×1024` или `512×512`, лимит проекта `≤2048`) и вес `<600 КБ` каждая (суммарно ~3.3 МБ, без необходимости Git LFS).

Поскольку `.meta`-файлы генерируются Unity при первом открытии (`AgentContract.md` §1.3), задайте следующие настройки импорта для платформы **Android**:

| Текстура | Тип | sRGB | Max Size | Wrap Mode | Сжатие Android | Generate Mip Maps |
|---|---|---|---|---|---|---|
| `T_SaltArc_AsphaltDry_Albedo.png` | Default | On | 1024 | Repeat | ASTC 6×6 | On |
| `T_SaltArc_AsphaltDry_Normal.png` | Normal map | Off | 512 | Repeat | ASTC 5×5 | On |
| `T_SaltArc_AsphaltDry_MetallicSmoothness.png` | Default | Off | 1024 | Repeat | ASTC 6×6 | On |
| `T_SaltArc_AsphaltWet_Albedo.png` | Default | On | 1024 | Repeat | ASTC 6×6 | On |
| `T_SaltArc_AsphaltWet_Normal.png` | Normal map | Off | 512 | Repeat | ASTC 5×5 | On |
| `T_SaltArc_AsphaltWet_MetallicSmoothness.png` | Default | Off | 1024 | Repeat | ASTC 6×6 | On |
| `T_SaltArc_PuddleMask.png` | Default | Off | 512 | Repeat | ASTC 6×6 | On |
| `T_SaltArc_ConcreteBarrier_Albedo.png` | Default | On | 512 | Repeat | ASTC 6×6 | On |
| `T_SaltArc_ConcreteBarrier_Normal.png` | Normal map | Off | 512 | Repeat | ASTC 5×5 | On |
| `T_SaltArc_SaltCrystal_Albedo.png` | Default | On | 512 | Repeat | ASTC 6×6 | On |
| `T_SaltArc_SaltCrystal_Normal.png` | Normal map | Off | 512 | Repeat | ASTC 5×5 | On |
| `T_SaltArc_BuildingWindows_Albedo.png` | Default | On | 512 | Repeat | ASTC 6×6 | On |
| `T_SaltArc_BuildingWindows_Emission.png` | Default | On | 512 | Repeat | ASTC 6×6 | On |
| `T_SaltArc_SteelTruss_Albedo.png` | Default | On | 512 | Repeat | ASTC 6×6 | On |
| `T_SaltArc_Chevron_Emission.png` | Default | On | 512 | Clamp | ASTC 6×6 | On |
| `T_SaltArc_StartFinish_Checker.png` | Default | On | 512 | Clamp | ASTC 6×6 | On |

## Настройка запекания света и статического батчинга в Unity

1. В `Track_SaltArc.unity` вся статика уже помечена `m_StaticEditorFlags: 87` (`ContributeGI | OccluderStatic | BatchingStatic | OccludeeStatic | ReflectionProbeStatic`).
2. После назначения материалов и включения URP Asset интегратором выполните **Window → Rendering → Lighting → Generate Lighting** (запечёт `35` локальных источников `Baked`, `2` box-projected пробы внутри `05_WetNightSector_Heavy` и `1` глобальную пробу) и **Occlusion Culling → Bake** (`Smallest Occluder = 5`).
3. Локальные тени на всех точечных источниках отключены (`m_Shadows.m_Type: 0`), единственный Directional Light — `MoonLight_Key` (Mixed, мягкие тени).
4. После подключения URP можно проверить фактическое число draw calls в Frame Debugger / Profiler (цель `<150`, статус до запуска Unity — `UNVERIFIED`).
