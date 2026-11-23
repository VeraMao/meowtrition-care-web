// Shared food catalog: label calories every signed-in user can search.
// 'manufacturer' rows were copied from the brand's product page; 'community' rows were shared by a user.
import { supabase } from './supabase'
import type { Food } from './types'
import type { UnitName } from './food'

export interface CatalogFood {
  id: string; brand: string | null; name: string
  kcal_per_kg: number | null; kcal_per_cup: number | null; kcal_per_unit: number | null; unit_name: UnitName | null
  source: 'manufacturer' | 'community' | 'api'; source_url: string | null
}

/** Words to search for, stripped of characters that have meaning in a PostgREST filter. */
export function searchWords(q: string): string[] {
  return q.toLowerCase().replace(/[^\p{L}\p{N}\s/&'-]/gu, ' ').split(/\s+/).map(w => w.replace(/[,()]/g, '')).filter(w => w.length >= 2).slice(0, 5)
}

/** Every word must appear in the name or the brand. */
export async function searchCatalog(q: string, limit = 15): Promise<CatalogFood[]> {
  const words = searchWords(q)
  if (!words.length) return []
  let req = supabase.from('food_catalog').select('id,brand,name,kcal_per_kg,kcal_per_cup,kcal_per_unit,unit_name,source,source_url')
  for (const w of words) req = req.or(`name.ilike.%${w}%,brand.ilike.%${w}%`)
  const { data, error } = await req.order('name').limit(limit)
  if (error) throw new Error(error.message)
  return data as CatalogFood[]
}

export function sourceLabel(c: CatalogFood): string {
  if (c.source === 'manufacturer') return 'From the brand’s website'
  if (c.source === 'community') return 'Shared by a Meowtrition user'
  return 'From a food database'
}

/** Copy a catalog entry into the user's own food list, so it works like any food they added. */
export async function addFromCatalog(c: CatalogFood): Promise<Food> {
  const { data, error } = await supabase.from('foods').insert({
    name: c.name, brand: c.brand, kcal_per_kg: c.kcal_per_kg, kcal_per_cup: c.kcal_per_cup,
    kcal_per_unit: c.kcal_per_unit, unit_name: c.kcal_per_unit ? c.unit_name : null, catalog_id: c.id,
  }).select().single()
  if (error) throw new Error(error.message)
  return data as Food
}

/** Share a food's label numbers with other users. A duplicate of an existing entry is not an error. */
export async function shareFood(f: Pick<Food, 'name' | 'brand' | 'kcal_per_kg' | 'kcal_per_cup' | 'kcal_per_unit' | 'unit_name'>): Promise<'shared' | 'already' | 'skipped'> {
  if (!f.kcal_per_kg && !f.kcal_per_cup && !f.kcal_per_unit) return 'skipped'
  const { error } = await supabase.from('food_catalog').insert({
    name: f.name, brand: f.brand, kcal_per_kg: f.kcal_per_kg, kcal_per_cup: f.kcal_per_cup,
    kcal_per_unit: f.kcal_per_unit, unit_name: f.kcal_per_unit ? f.unit_name : null, source: 'community',
  })
  if (!error) return 'shared'
  if (error.code === '23505') return 'already'
  return 'skipped'   // e.g. numbers outside normal label ranges: keep it private, never block saving the food
}
