# Карта привязки текстур и материалов (`Track_SaltArc`)

По контракту `AgentContract.md` §1.3 `.meta`-файлы не создавались вручную и GUID новых ассетов не выдумывались. После первого открытия проекта в **Unity 2022.3.62f3** (когда Unity сгенерирует `.meta`) интегратору достаточно связать слоты по таблице ниже (≈ 1–2 минуты в инспекторе).

## 1. Текстуры → URP-материалы (`Assets/Art/Tracks/Materials/`)

Все материалы созданы под `Universal Render Pipeline/Lit` (`serializedVersion: 7`, SRP Batcher-совместимые, `m_EnableInstancingVariants: 1`).

| Материал | `_BaseMap` | `_BumpMap` (Normal) | `_MetallicGlossMap` | `_EmissionMap` | Заметки |
|---|---|---|---|---|---|
| `M_SaltArc_RoadDry.mat` | `T_SaltArc_AsphaltDry_Albedo.png` | `T_SaltArc_AsphaltDry_Normal.png` | `T_SaltArc_AsphaltDry_MetallicSmoothness.png` | — | Smoothness Source: Metallic Alpha, `_Smoothness: 1` после привязки карты |
| `M_SaltArc_RoadWet.mat` | `T_SaltArc_AsphaltWet_Albedo.png` | `T_SaltArc_AsphaltWet_Normal.png` | `T_SaltArc_AsphaltWet_MetallicSmoothness.png` | — | Лужи достигают smoothness ~0.92–0.96 |
| `M_SaltArc_WetPuddle.mat` | — | `T_SaltArc_AsphaltWet_Normal.png` | `T_SaltArc_PuddleMask.png` | — | Ультра-гладкие оверлеи луж (`_Smoothness: 0.96`, `_Metallic: 0.22`) |
| `M_SaltArc_ConcreteBarrier.mat` | `T_SaltArc_ConcreteBarrier_Albedo.png` | `T_SaltArc_ConcreteBarrier_Normal.png` | — | — | С соляным налётом и оранжево-чёрной полосой сверху |
| `M_SaltArc_SteelTruss.mat` | `T_SaltArc_SteelTruss_Albedo.png` | — | — | — | `_Metallic: 0.78`, `_Smoothness: 0.48` |
| `M_SaltArc_SaltCrystal.mat` | `T_SaltArc_SaltCrystal_Albedo.png` | `T_SaltArc_SaltCrystal_Normal.png` | — | — | Лёгкое холодное свечение кристаллов |
| `M_SaltArc_BuildingSkyline.mat` | `T_SaltArc_BuildingWindows_Albedo.png` | — | — | `T_SaltArc_BuildingWindows_Emission.png` | Окна без доп. источников света |
| `M_SaltArc_NeonCyan.mat` | — | — | — | — | HDR Emission `(0.12, 2.60, 3.40)` |
| `M_SaltArc_NeonAmber.mat` | — | — | — | — | HDR Emission `(3.20, 1.80, 0.30)` |
| `M_SaltArc_NeonMagenta.mat` | — | — | — | — | HDR Emission `(3.00, 0.35, 1.50)` |
| `M_SaltArc_ChevronBoard.mat` | `T_SaltArc_Chevron_Emission.png` | — | — | `T_SaltArc_Chevron_Emission.png` | Стрелки `>>>` (поверните UV/объект по направлению поворота) |
| `M_SaltArc_StartFinishBanner.mat` | `T_SaltArc_StartFinish_Checker.png` | — | — | `T_SaltArc_StartFinish_Checker.png` | Геометрический шашечный баннер |
| `M_SaltArc_CurbGlowRight.mat` | — | — | — | — | Тёплые янтарные маячки правой кромки |
| `M_SaltArc_NitroPickup.mat` | — | — | — | — | Бирюзовый маркер нитро |

## 2. Назначение материалов в сцене `Track_SaltArc.unity`

Сейчас все `MeshRenderer` в сцене и префабах ссылаются на официальный `Packages/com.unity.render-pipelines.universal/Runtime/Materials/Lit.mat` (`guid: 31321ba15b8f8eb4c954353edc038b1d`) — без битых ссылок и без вымышленных GUID. При сборке арт-версии сцены назначьте материалы по группам:

| Группа / префикс объектов | Материал | Опциональный `.obj`-меш (вместо кубов) |
|---|---|---|
| `01_Route_RoadAndColliders/RoadSlab_*_Dry` | `M_SaltArc_RoadDry.mat` | `SM_SaltArc_RoadDry_Part1.obj`, `Part2.obj` (коллайдеры оставить на `RoadSlab_*`!) |
| `01_Route_RoadAndColliders/RoadSlab_*_Wet` | `M_SaltArc_RoadWet.mat` | `SM_SaltArc_RoadWet_Stress.obj` |
| `02_Route_Barriers/Barrier_*` | `M_SaltArc_ConcreteBarrier.mat` | `SM_SaltArc_Barriers_Part1/WetStress/Part2.obj` |
| `03_Markers_StartFinishCheckpoints/StartGate`, `FinishGate` (`Banner`) | `M_SaltArc_StartFinishBanner.mat` | `SM_SaltArc_Gantry.obj` |
| `03_Markers_StartFinishCheckpoints/*/GlowStrip`, `MarkerBar`, `MarkerPylon_*` | `M_SaltArc_NeonCyan.mat` | — |
| `03_Markers_StartFinishCheckpoints/NitroPickup_*` | `M_SaltArc_NitroPickup.mat` | `SM_SaltArc_NitroPylon.obj` |
| `04_Wayfinding_LampsAndChevrons/StreetLamp_*` | `M_SaltArc_SteelTruss.mat` | `SM_SaltArc_StreetLamp.obj` |
| `04_Wayfinding_LampsAndChevrons/Chevron_*` | `M_SaltArc_ChevronBoard.mat` | `SM_SaltArc_ChevronSign.obj` |
| `05_WetNightSector_Heavy/WetGalleriaBay_*/Col_*`, `Roof*` | `M_SaltArc_SteelTruss.mat` | `SM_SaltArc_WetCanopyBay.obj` |
| `05_WetNightSector_Heavy/*/WetPuddle_Overlay` | `M_SaltArc_WetPuddle.mat` | — |
| `05_WetNightSector_Heavy/*/NeonCeiling_Cyan` | `M_SaltArc_NeonCyan.mat` | — |
| `05_WetNightSector_Heavy/*/NeonCeiling_Amber` | `M_SaltArc_NeonAmber.mat` | — |
| `05_WetNightSector_Heavy/*/NeonCross_Magenta` | `M_SaltArc_NeonMagenta.mat` | — |
| `05_WetNightSector_Heavy/*/GalleriaTower_*` | `M_SaltArc_BuildingSkyline.mat` | `SM_SaltArc_BuildingTower.obj` |
| `06_Landmarks_SaltArc_And_Skyline/HeroMonument_SaltArc/*` | `M_SaltArc_SaltCrystal.mat` | `SM_SaltArc_HeroArch.obj` |
| `06_Landmarks_SaltArc_And_Skyline/SaltMound_*` | `M_SaltArc_SaltCrystal.mat` | `SM_SaltArc_SaltMound.obj` |
| `06_Landmarks_SaltArc_And_Skyline/SkylineTower_*` | `M_SaltArc_BuildingSkyline.mat` | `SM_SaltArc_BuildingTower.obj` |
| `07_Ground_SaltFlats/SaltFlats_GroundPlane` | `M_SaltArc_ConcreteBarrier.mat` (тёмный тинт) | — |

Примечание по `.obj`: координаты вершин в `Assets/Art/Tracks/Models/*.obj` уже отзеркалены по X и порядок индексов граней инвертирован под стандартный импортёр Wavefront `.obj` в Unity — при импорте меши встают в точные мировые координаты `(x, y, z)` без дополнительного поворота или масштабирования.
