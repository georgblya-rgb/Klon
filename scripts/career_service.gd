class_name CareerService
extends RefCounted
## Карьера (Часть 9): 5 глав × 10 событий = 50. Данные — тип/трасса/условие/
## награда по спецификации; открытие: событие N доступно после N-1 (≥1 звезда).
## Режимы спеки (Дрифт/Время/Дрэг) в срезе исполняются как гонка на выбранной
## трассе с условием по позиции (targetPlace: 0 = «финишировать»).

const CHAPTERS := 5
const EVENTS_PER_CHAPTER := 10
const TOTAL := 50

## Награды главы 1 — по спеке 9.2; главы 2-5 — масштабирование по главе
## (спека даёт только вехи: 20/30/40/50 — машины, награды за главу).
const _CASH: Array = [
	[500, 800, 1000, 1000, 1500, 1500, 2000, 2000, 2500, 0],      # глава 1 (0 = машина)
	[1500, 1800, 2000, 2200, 2500, 2800, 3000, 3200, 3500, 0],    # глава 2
	[2500, 2800, 3000, 3300, 3500, 3800, 4000, 4300, 4500, 0],    # глава 3
	[4000, 4300, 4500, 4800, 5000, 5300, 5500, 5800, 6000, 0],    # глава 4
	[6000, 6500, 7000, 7500, 8000, 8500, 9000, 9500, 10000, 0],   # глава 5
]

## Машины-вехи спеки 9.2–9.6 (события 10/20/30/40/50).
const _CAR_MILESTONES := {10: "ar_kromka", 20: "ka_ebb", 30: "ra_crease", 40: "lu_prism", 50: "va_meridian"}

## Условия по позиции (спека 9.2: «финишировать / 2-е / победа»);
## цикл повторяется по главам. 0 = финишировать (любая позиция).
const _TARGETS := [0, 2, 0, 0, 1, 0, 3, 0, 1, 0]


static func event_at(idx: int) -> Dictionary:
	if idx < 0 or idx >= TOTAL:
		return {}
	var chapter := idx / EVENTS_PER_CHAPTER
	var in_chapter := idx % EVENTS_PER_CHAPTER
	var cash := int(_CASH[chapter][in_chapter])
	var milestone: String = str(_CAR_MILESTONES.get(idx + 1, ""))
	return {
		"idx": idx,
		"chapter": chapter + 1,
		"inChapter": in_chapter + 1,
		"trackVariant": (idx * 5 + chapter) % 6,
		"targetPlace": int(_TARGETS[in_chapter]),
		"cash": cash,
		"carReward": milestone,
	}


## Условие спеки 9.1: открытие следующего события после прохождения предыдущего
## (минимум 1 звезда). Событие 1 открыто всегда.
static func is_unlocked(idx: int, progress: Dictionary) -> bool:
	if idx < 0 or idx >= TOTAL:
		return false
	if idx == 0:
		return true
	return int(progress.get(str(idx - 1), 0)) >= 1


## Первое непройденное/открытое событие для кнопки «Старт карьеры».
static func next_event_idx(progress: Dictionary) -> int:
	for i: int in TOTAL:
		if int(progress.get(str(i), 0)) >= 1:
			continue
		if is_unlocked(i, progress):
			return i
	return -1  # все 50 пройдены


## Звёзды по позиции (спека 9.7): условие по targetPlace → победа 3, 2-е 2,
## иначе 1; при провале условия — 0 (награды нет).
static func stars_for(position: int, target_place: int) -> int:
	if target_place > 0 and position > target_place:
		return 0
	if position == 1:
		return 3
	if position == 2:
		return 2
	return 1


static func total_stars(progress: Dictionary) -> int:
	var s := 0
	for k: Variant in progress:
		s += int(progress[k])
	return s
