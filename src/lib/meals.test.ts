import { describe, expect, it } from 'vitest'
import { bowlDifference, mealLabel, recentMeals } from './meals'
import { timeZoneOptions, tzLabel } from './tz'
import { shiftInput } from '../components/WhenPicker'
import type { FeedingLog } from './types'

const meal = (id: string, at: string, kcal: number, extra: Partial<FeedingLog> = {}) =>
  ({ id, cat_id: 'c', occurred_at: at, kcal, food_id: 'f1', food_name_snapshot: 'C/D', amount: 0.5, amount_unit: 'cup', notes: null, ...extra }) as FeedingLog

describe('recentMeals', () => {
  it('keeps one copy of each repeated meal, newest first', () => {
    const rows = [meal('a', '2026-11-16T08:00:00Z', 172), meal('b', '2026-11-17T08:00:00Z', 172), meal('c', '2026-11-17T18:00:00Z', 85, { food_id: 'f2', food_name_snapshot: 'Tuna', amount: 1, amount_unit: 'can' })]
    const r = recentMeals(rows)
    expect(r.map(x => x.id)).toEqual(['c', 'b'])
  })
  it('caps the list', () => {
    const rows = [1, 2, 3, 4, 5].map(i => meal(String(i), `2026-11-1${i}T08:00:00Z`, i * 10))
    expect(recentMeals(rows).length).toBe(3)
  })
  it('labels amount, food and kcal', () => {
    expect(mealLabel(meal('a', '2026-11-16T08:00:00Z', 172))).toBe('½ cup · C/D · 172 kcal')
    expect(mealLabel(meal('a', '2026-11-16T08:00:00Z', 40, { amount: null, amount_unit: null, food_name_snapshot: null }))).toBe('40 kcal')
  })
})

describe('bowlDifference', () => {
  it('is before minus after, in mL', () => { expect(bowlDifference('520', '455')).toBe(65); expect(bowlDifference('1,020.5', '1000')).toBe(20.5) })
  it('allows nothing drunk', () => expect(bowlDifference('500', '500')).toBe(0))
  it('rejects after > before or missing values', () => {
    expect(bowlDifference('400', '455')).toBeNaN(); expect(bowlDifference('', '455')).toBeNaN(); expect(bowlDifference('500', '')).toBeNaN()
  })
})

describe('time pickers', () => {
  it('shifts a local datetime value', () => expect(shiftInput('2026-11-18T00:15', -30)).toBe('2026-11-17T23:45'))
  it('labels zones with city and offset', () => expect(tzLabel('Asia/Shanghai')).toBe('Shanghai (UTC+8)'))
  it('lists common zones first and keeps an unusual current zone', () => {
    const g = timeZoneOptions('America/Chicago')
    expect(g[0].zones).toContain('America/Chicago')
    expect(g.flatMap(x => x.zones)).toContain('Europe/Berlin')
    expect(timeZoneOptions('Etc/GMT+5').flatMap(x => x.zones)).toContain('Etc/GMT+5')
  })
})
