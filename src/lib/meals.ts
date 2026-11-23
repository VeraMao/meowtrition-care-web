import type { FeedingLog } from './types'
import { fmtAmount, parseNumber } from './food'

/** The last few different meals (same food + amount + kcal counted once), newest first. */
export function recentMeals(rows: FeedingLog[], max = 3): FeedingLog[] {
  const seen = new Set<string>(), out: FeedingLog[] = []
  for (const r of [...rows].sort((a, b) => b.occurred_at.localeCompare(a.occurred_at))) {
    const k = `${r.food_id ?? r.food_name_snapshot ?? ''}|${r.amount ?? ''}|${r.amount_unit ?? ''}|${r.kcal}`
    if (!seen.has(k)) { seen.add(k); out.push(r) }
    if (out.length >= max) break
  }
  return out
}

export function mealLabel(r: FeedingLog) {
  return [r.amount && r.amount_unit ? fmtAmount(Number(r.amount), r.amount_unit) : null, r.food_name_snapshot, `${r.kcal} kcal`].filter(Boolean).join(' · ')
}


/** Bowl weighed before and after, in grams: 1 g of water is about 1 mL. Returns NaN if it can't be worked out. */
export function bowlDifference(before: string, after: string): number {
  const b = parseNumber(before), a = Number(String(after).replace(/,/g, '').trim())
  if (Number.isNaN(b) || after.trim() === '' || !Number.isFinite(a) || a < 0 || a > b) return NaN
  return Math.round((b - a) * 10) / 10
}
