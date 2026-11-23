-- 009: Shared food catalog (read by every signed-in user).
-- Sources: 'manufacturer' (seeded from the brand's own product pages, with the page URL),
--          'community' (a user chose to share a food they added), 'api' (reserved for a future food-data API).
-- Run once in the Supabase SQL Editor. Safe to re-run: the seed skips rows that already exist.

create table if not exists public.food_catalog (
  id uuid primary key default gen_random_uuid(),
  brand text check (char_length(brand) <= 80),
  name text not null check (char_length(name) between 1 and 120),
  kcal_per_kg numeric check (kcal_per_kg between 400 and 6000),
  kcal_per_cup numeric check (kcal_per_cup between 100 and 1000),
  kcal_per_unit numeric check (kcal_per_unit between 0.5 and 1000),
  unit_name text check (unit_name in ('can','pouch','piece','serving')),
  source text not null check (source in ('manufacturer','community','api')),
  source_url text,
  contributed_by uuid references auth.users(id) on delete set null default auth.uid(),
  created_at timestamptz not null default now(),
  constraint catalog_has_kcal check (coalesce(kcal_per_kg, kcal_per_cup, kcal_per_unit) is not null),
  constraint catalog_unit_needs_name check (kcal_per_unit is null or unit_name is not null)
);

-- the same food with the same label numbers is stored once
create unique index if not exists food_catalog_dedupe on public.food_catalog
  (lower(coalesce(brand, '')), lower(name), coalesce(kcal_per_kg, 0), coalesce(kcal_per_cup, 0), coalesce(kcal_per_unit, 0));
create index if not exists food_catalog_search on public.food_catalog (lower(name));

alter table public.food_catalog enable row level security;

drop policy if exists catalog_read on public.food_catalog;
create policy catalog_read on public.food_catalog for select to authenticated using (true);

-- users may only add 'community' rows as themselves, without a source link; nobody edits rows from the app
drop policy if exists catalog_share on public.food_catalog;
create policy catalog_share on public.food_catalog for insert to authenticated
  with check (source = 'community' and contributed_by = auth.uid() and source_url is null);

drop policy if exists catalog_unshare on public.food_catalog;
create policy catalog_unshare on public.food_catalog for delete to authenticated
  using (source = 'community' and contributed_by = auth.uid());

revoke all on public.food_catalog from anon;
grant select, insert, delete on public.food_catalog to authenticated;

-- remember which catalog entry a saved food came from (or was shared as)
alter table public.foods add column if not exists catalog_id uuid references public.food_catalog(id) on delete set null;

-- Seed: Royal Canin US cat foods, copied from the "Calorie content" line of each product page on royalcanin.com (Nov 2026).
insert into public.food_catalog (brand, name, kcal_per_kg, kcal_per_cup, kcal_per_unit, unit_name, source, source_url)
values
  ('Royal Canin', 'Persian Kitten Dry Cat Food', 4031, 427, null, null, 'manufacturer', 'https://www.royalcanin.com/us/cats/products/retail-products/persian-kitten-2554'),
  ('Royal Canin', 'Siamese Adult Dry Cat Food', 3775, 344, null, null, 'manufacturer', 'https://www.royalcanin.com/us/cats/products/retail-products/siamese-adult-2551'),
  ('Royal Canin', 'American Shorthair Adult Dry Cat Food', 3656, 333, null, null, 'manufacturer', 'https://www.royalcanin.com/us/cats/products/retail-products/american-shorthair-adult-4350'),
  ('Royal Canin', 'Ragdoll Adult Dry Cat Food', 3795, 402, null, null, 'manufacturer', 'https://www.royalcanin.com/us/cats/products/retail-products/ragdoll-adult-2515'),
  ('Royal Canin', 'Maine Coon Adult Dry Cat Food', 3846, 362, null, null, 'manufacturer', 'https://www.royalcanin.com/us/cats/products/retail-products/maine-coon-adult-2550'),
  ('Royal Canin', 'Bengal Adult Dry Cat Food', 3809, 404, null, null, 'manufacturer', 'https://www.royalcanin.com/us/cats/products/retail-products/bengal-adult-4370'),
  ('Royal Canin', 'Persian Adult Dry Cat Food', 3988, 411, null, null, 'manufacturer', 'https://www.royalcanin.com/us/cats/products/retail-products/persian-adult-2552'),
  ('Royal Canin', 'Appetite Control Care Thin Slices in Gravy Canned Cat Food', 652, null, 55, 'can', 'manufacturer', 'https://www.royalcanin.com/us/cats/products/retail-products/appetite-control-care-thin-slices-in-gravy-1469'),
  ('Royal Canin', 'Sensitive Digestion Dry Cat Food', 4079, 469, null, null, 'manufacturer', 'https://www.royalcanin.com/us/cats/products/retail-products/sensitive-digestion-2521'),
  ('Royal Canin', 'Dental Care Dry Cat Food', 3533, 322, null, null, 'manufacturer', 'https://www.royalcanin.com/us/cats/products/retail-products/dental-care-2532'),
  ('Royal Canin', 'Hairball Care Dry Cat Food', 3564, 342, null, null, 'manufacturer', 'https://www.royalcanin.com/us/cats/products/retail-products/hairball-care-2534'),
  ('Royal Canin', 'Digestive Care Dry Cat Food', 3659, 333, null, null, 'manufacturer', 'https://www.royalcanin.com/us/cats/products/retail-products/digestive-care-2555'),
  ('Royal Canin', 'Appetite Control Care Dry Cat Food', 3302, 284, null, null, 'manufacturer', 'https://www.royalcanin.com/us/cats/products/retail-products/appetite-control-care-2563'),
  ('Royal Canin', 'Kitten Loaf in Sauce Canned Cat Food', 914, null, 78, 'can', 'manufacturer', 'https://www.royalcanin.com/us/cats/products/retail-products/kitten-loaf-in-sauce-1200/1'),
  ('Royal Canin', 'Digestive Care Loaf In Sauce', 806, null, 117, 'can', 'manufacturer', 'https://www.royalcanin.com/us/cats/products/retail-products/digestive-care-loaf-in-sauce-4180/2'),
  ('Royal Canin', 'Mother & Babycat Ultra Soft Mousse in Sauce Canned Cat Food', 923, null, 134, 'can', 'manufacturer', 'https://www.royalcanin.com/us/cats/products/retail-products/mother-%26-babycat-ultra-soft-mousse-in-sauce-4098/2'),
  ('Royal Canin', 'Mother & Babycat Ultra Soft Mousse in Sauce Canned Cat Food', 923, null, 78, 'can', 'manufacturer', 'https://www.royalcanin.com/us/cats/products/retail-products/mother-%26-babycat-ultra-soft-mousse-in-sauce-4098/1'),
  ('Royal Canin', 'Urinary Care Dry Cat Food', 3520, 317, null, null, 'manufacturer', 'https://www.royalcanin.com/us/cats/products/retail-products/urinary-care-1800'),
  ('Royal Canin', 'Kitten Spayed/Neutered Dry Cat Food', 3260, 280, null, null, 'manufacturer', 'https://www.royalcanin.com/us/cats/products/retail-products/kitten-spayed--neutered-2562'),
  ('Royal Canin', 'Kitten Dry Cat Food', 3823, 367, null, null, 'manufacturer', 'https://www.royalcanin.com/us/cats/products/retail-products/kitten-2522'),
  ('Royal Canin', 'Digestive Care Loaf In Sauce', 806, null, 69, 'can', 'manufacturer', 'https://www.royalcanin.com/us/cats/products/retail-products/digestive-care-loaf-in-sauce-4180/1'),
  ('Royal Canin', 'Indoor Adult Morsels in Gravy Canned Cat Food', 763, null, 65, 'can', 'manufacturer', 'https://www.royalcanin.com/us/cats/products/retail-products/indoor-adult-morsels-in-gravy-1279'),
  ('Royal Canin', 'Mother & Babycat Dry Cat Food', 4211, 484, null, null, 'manufacturer', 'https://www.royalcanin.com/us/cats/products/retail-products/mother-%26-babycat-2544'),
  ('Royal Canin', 'Indoor Adult Dry Cat Food', 3534, 325, null, null, 'manufacturer', 'https://www.royalcanin.com/us/cats/products/retail-products/indoor-adult-2529'),
  ('Royal Canin', 'Kitten Thin Slices in Gravy Canned Cat Food', 893, null, 76, 'can', 'manufacturer', 'https://www.royalcanin.com/us/cats/products/retail-products/kitten-thin-slices-in-gravy-1462'),
  ('Royal Canin', 'Weight Care Adult Dry Cat Food', 3209, 254, null, null, 'manufacturer', 'https://www.royalcanin.com/us/cats/products/retail-products/weight-care-2524'),
  ('Royal Canin', 'Spayed & Neutered Thin Slices in Gravy Canned Cat Food', 692, null, 59, 'can', 'manufacturer', 'https://www.royalcanin.com/us/cats/products/retail-products/spayed--neutered-thin-slices-in-gravy-4095'),
  ('Royal Canin', 'Fit And Active Dry Cat Food', 3666, 334, null, null, 'manufacturer', 'https://www.royalcanin.com/us/cats/products/retail-products/fit-and-active-2520'),
  ('Royal Canin', 'Maine Coon Kitten Dry Cat Food', 4052, 430, null, null, 'manufacturer', 'https://www.royalcanin.com/us/cats/products/retail-products/maine-coon-kitten-2558'),
  ('Royal Canin', 'Weight Care Thin Slices in Gravy', 644, null, 55, 'can', 'manufacturer', 'https://www.royalcanin.com/us/cats/products/retail-products/weight-care-thin-slices-in-gravy-1433/1'),
  ('Royal Canin', 'Hair & Skin Care Dry Cat Food', 3981, 430, null, null, 'manufacturer', 'https://www.royalcanin.com/us/cats/products/retail-products/hair%26skin-care-2526'),
  ('Royal Canin', 'Adult Instinctive Loaf in Sauce', 805, null, 68, 'can', 'manufacturer', 'https://www.royalcanin.com/us/cats/products/retail-products/adult-instinctive-loaf-in-sauce-4146/1'),
  ('Royal Canin', 'Weight Care Loaf in Sauce', 661, null, 96, 'can', 'manufacturer', 'https://www.royalcanin.com/us/cats/products/retail-products/weight-care-loaf-in-sauce-1478/2'),
  ('Royal Canin', 'Hair & Skin Care Thin Slices in Gravy Canned Cat Food', 900, null, 77, 'can', 'manufacturer', 'https://www.royalcanin.com/us/cats/products/retail-products/hair%26skin-care-thin-slices-in-gravy-1475'),
  ('Royal Canin', 'Indoor Long Hair Dry Cat Food', 3596, 381, null, null, 'manufacturer', 'https://www.royalcanin.com/us/cats/products/retail-products/indoor-long-hair-usa-only-2549'),
  ('Royal Canin', 'Feline Weight Care Thin Slices In Gravy', 644, null, 93, 'can', 'manufacturer', 'https://www.royalcanin.com/us/cats/products/retail-products/weight-care-thin-slices-in-gravy-1433/2'),
  ('Royal Canin', 'Kitten Loaf in Sauce Canned Cat Food', 914, null, 133, 'can', 'manufacturer', 'https://www.royalcanin.com/us/cats/products/retail-products/kitten-loaf-in-sauce-1200/2'),
  ('Royal Canin', 'Adult Instinctive Thin Slices in Gravy', 777, null, 66, 'can', 'manufacturer', 'https://www.royalcanin.com/us/cats/products/retail-products/adult-instinctive-thin-slices-in-gravy-4059/1'),
  ('Royal Canin', 'Instinctive 7+ Thin Slices In Gravy Canned Cat Food', 755, null, 64, 'can', 'manufacturer', 'https://www.royalcanin.com/us/cats/products/retail-products/instinctive-7%2b-thin-slices-in-gravy-4083'),
  ('Royal Canin', 'Hair & Skin Care Loaf In Sauce Canned Cat Food', 959, null, 82, 'can', 'manufacturer', 'https://www.royalcanin.com/us/cats/products/retail-products/hair%26skin-care-loaf-in-sauce-1202/1'),
  ('Royal Canin', 'Adult Instinctive Loaf In Sauce', 805, null, 117, 'can', 'manufacturer', 'https://www.royalcanin.com/us/cats/products/retail-products/adult-instinctive-loaf-in-sauce-4146/2'),
  ('Royal Canin', 'Urinary Care Thin Slices In Gravy Canned Cat Food', 714, null, 61, 'can', 'manufacturer', 'https://www.royalcanin.com/us/cats/products/retail-products/urinary-care--thin-slices-in-gravy-1588/1'),
  ('Royal Canin', 'Digestive Care Thin Slices In Gravy Canned Cat Food', 789, null, 114, 'can', 'manufacturer', 'https://www.royalcanin.com/us/cats/products/retail-products/digestive-care-thin-slices-in-gravy-1430/2'),
  ('Royal Canin', 'Digestive Care Thin Slices In Gravy Canned Cat Food', 789, null, 67, 'can', 'manufacturer', 'https://www.royalcanin.com/us/cats/products/retail-products/digestive-care-thin-slices-in-gravy-1430/1'),
  ('Royal Canin', 'Fussy Adult Dry Cat Food', 3878, 388, null, null, 'manufacturer', 'https://www.royalcanin.com/us/cats/products/retail-products/fussy-2531'),
  ('Royal Canin', 'Hair & Skin Care Loaf In Sauce Canned Cat Food', 959, null, 139, 'can', 'manufacturer', 'https://www.royalcanin.com/us/cats/products/retail-products/hair%26skin-care-loaf-in-sauce-1202/2'),
  ('Royal Canin', 'Weight Care Loaf in Sauce', 661, null, 56, 'can', 'manufacturer', 'https://www.royalcanin.com/us/cats/products/retail-products/weight-care-loaf-in-sauce-1478/1'),
  ('Royal Canin', 'Indoor 7+ Dry Cat Food', 3587, 308, null, null, 'manufacturer', 'https://www.royalcanin.com/us/cats/products/retail-products/indoor-7%2b-2548'),
  ('Royal Canin', 'Digestive Care Chunks In Gravy Pouch', 788, null, 67, 'pouch', 'manufacturer', 'https://www.royalcanin.com/us/cats/products/retail-products/digestive-care-chunks-in-gravy-4076'),
  ('Royal Canin', 'Hairball Care This Slices In Gravy Canned Cat Food', 652, null, 55, 'can', 'manufacturer', 'https://www.royalcanin.com/us/cats/products/retail-products/hairball-care-thin-slices-in-gravy-1589'),
  ('Royal Canin', 'Indoor 7+ Morsels In Gravy Canned Cat Food', 766, null, 65, 'can', 'manufacturer', 'https://www.royalcanin.com/us/cats/products/retail-products/indoor-7%2b-morsels-in-gravy-1307'),
  ('Royal Canin', 'Royal Canin Feline Health Nutrition Aging 11+', 3829, 360, null, null, 'manufacturer', 'https://www.royalcanin.com/us/cats/products/retail-products/aging-11%2b-2561'),
  ('Royal Canin Veterinary Diet', 'Feline Renal Support F', 3836, 376, null, null, 'manufacturer', 'https://www.royalcanin.com/us/cats/products/vet-products/renal-support-f-3949'),
  ('Royal Canin Veterinary Diet', 'Feline Renal Support Early Consult loaf in sauce', 964, null, 82, 'can', 'manufacturer', 'https://www.royalcanin.com/us/cats/products/vet-products/renal-support-early-consult-loaf-in-sauce-1244'),
  ('Royal Canin Veterinary Diet', 'Feline Renal Support Early Consult', 3647, 299, null, null, 'manufacturer', 'https://www.royalcanin.com/us/cats/products/vet-products/renal-support-early-consult-1242'),
  ('Royal Canin Veterinary Diet', 'Feline Renal Support D Thin Slices in Gravy', 1149, null, 98, 'can', 'manufacturer', 'https://www.royalcanin.com/us/cats/products/vet-products/renal-support-d-thin-slices-in-gravy-4167'),
  ('Royal Canin Veterinary Diet', 'Feline Satiety Support Weight Management loaf in sauce', 567, null, 82, 'can', 'manufacturer', 'https://www.royalcanin.com/us/cats/products/vet-products/satiety-support-weight-management-4251'),
  ('Royal Canin Veterinary Diet', 'Feline Renal Support T thin slices in gravy', 969, null, 82, 'can', 'manufacturer', 'https://www.royalcanin.com/us/cats/products/vet-products/renal-support-t-thin-slices-in-gravy-4166'),
  ('Royal Canin Veterinary Diet', 'Feline Renal Support + Hydrolyzed Protein', 3982, 402, null, null, 'manufacturer', 'https://www.royalcanin.com/us/cats/products/vet-products/multifunction-renal-support-%2b-hydrolyzed-protein-6531'),
  ('Royal Canin Veterinary Diet', 'Feline Renal Support A', 3811, 347, null, null, 'manufacturer', 'https://www.royalcanin.com/us/cats/products/vet-products/renal-support-a-3900'),
  ('Royal Canin Veterinary Diet', 'Feline Urinary SO morsels in gravy', 765, null, 65, 'can', 'manufacturer', 'https://www.royalcanin.com/us/cats/products/vet-products/feline-urinary-so-morsels-in-gravy-canned-cat-food-4032'),
  ('Royal Canin Veterinary Diet', 'Feline Urinary Treats', 3277, null, 1.3, 'piece', 'manufacturer', 'https://www.royalcanin.com/us/cats/products/vet-products/treats-urinary-feline-1060'),
  ('Royal Canin Veterinary Diet', 'Feline Renal Support Liquid Cat Food', 898, null, null, null, 'manufacturer', 'https://www.royalcanin.com/us/cats/products/vet-products/renal-liquid-cat-4951'),
  ('Royal Canin Veterinary Diet', 'Feline Gastrointestinal Treats', 3475, null, 1, 'piece', 'manufacturer', 'https://www.royalcanin.com/us/cats/products/vet-products/treats-gastrointestinal-feline-1063'),
  ('Royal Canin Veterinary Diet', 'Feline Urinary SO® Aging 7+ + Calm loaf in sauce', 829, null, 120, 'can', 'manufacturer', 'https://www.royalcanin.com/us/cats/products/vet-products/urinary-so-aging7%2b-%2b-calm-1270'),
  ('Royal Canin Veterinary Diet', 'Feline Urinary SO® Aging 7+ + Calm', 3466, 308, null, null, 'manufacturer', 'https://www.royalcanin.com/us/cats/products/vet-products/urinary-so-aging-7%2b-%2b-calm-1264'),
  ('Royal Canin Veterinary Diet', 'Feline Renal Support S', 4054, 397, null, null, 'manufacturer', 'https://www.royalcanin.com/us/cats/products/vet-products/renal-support-s-4171'),
  ('Royal Canin Veterinary Diet', 'Feline Calm', 3448, 331, null, null, 'manufacturer', 'https://www.royalcanin.com/us/cats/products/vet-products/calm-3955'),
  ('Royal Canin Veterinary Diet', 'Feline Dental', 3536, 290, null, null, 'manufacturer', 'https://www.royalcanin.com/us/cats/products/vet-products/dental-cat-dry-2971'),
  ('Royal Canin Veterinary Diet', 'Feline Weight Control', 3167, 250, null, null, 'manufacturer', 'https://www.royalcanin.com/us/cats/products/vet-products/weight-control-cat-dry-2721'),
  ('Royal Canin Veterinary Diet', 'Feline Urinary SO® + Calm', 3350, 322, null, null, 'manufacturer', 'https://www.royalcanin.com/us/cats/products/vet-products/urinary-so-%2b-calm-6533'),
  ('Royal Canin Veterinary Diet', 'Feline Urinary SO® Moderate Calorie morsels in gravy', 658, null, 56, 'can', 'manufacturer', 'https://www.royalcanin.com/us/cats/products/vet-products/urinary-so-moderate-calorie-4080'),
  ('Royal Canin Veterinary Diet', 'Feline Urinary SO® + Hydrolyzed Protein', 3628, 334, null, null, 'manufacturer', 'https://www.royalcanin.com/us/cats/products/vet-products/multifunction-urinary-so-%2b-hydrolyzed-protein-6530'),
  ('Royal Canin Veterinary Diet', 'Feline Urinary SO® Moderate Calorie', 3319, 299, null, null, 'manufacturer', 'https://www.royalcanin.com/us/cats/products/vet-products/urinary-so-moderate-calorie-3954'),
  ('Royal Canin Veterinary Diet', 'Feline Satiety Support Weight Management', 2956, 234, null, null, 'manufacturer', 'https://www.royalcanin.com/us/cats/products/vet-products/satiety-support-weight-management-3943'),
  ('Royal Canin Veterinary Diet', 'Feline Urinary SO®', 3659, 315, null, null, 'manufacturer', 'https://www.royalcanin.com/us/cats/products/vet-products/urinary-so-3901'),
  ('Royal Canin Veterinary Diet', 'Feline Satiety Support Weight Management thin slices in gravy', 597, null, 51, 'can', 'manufacturer', 'https://www.royalcanin.com/us/cats/products/vet-products/satiety-support-weight-management-1070'),
  ('Royal Canin Veterinary Diet', 'Feline Gastrointestinal Fiber Response Thin Slices In Gravy', 712, null, 61, 'can', 'manufacturer', 'https://www.royalcanin.com/us/cats/products/vet-products/gastrointestinal-fiber-response-thin-slices-in-gravy-2732'),
  ('Royal Canin Veterinary Diet', 'Feline Gastrointestinal Fiber Response', 3693, 362, null, null, 'manufacturer', 'https://www.royalcanin.com/us/cats/products/vet-products/gastrointestinal-fiber-response-4007'),
  ('Royal Canin Veterinary Diet', 'Feline Gastrointestinal Hydrolyzed Protein', 3870, 348, null, null, 'manufacturer', 'https://www.royalcanin.com/us/cats/products/vet-products/gastrointestinal-hydrolyzed--protein-2735'),
  ('Royal Canin Veterinary Diet', 'Feline Renal Support E loaf in sauce', 1043, null, 151, 'can', 'manufacturer', 'https://www.royalcanin.com/us/cats/products/vet-products/renal-support-e-loaf-in-sauce-4168'),
  ('Royal Canin Veterinary Diet', 'Feline Urinary SO® loaf in sauce', 820, null, 119, 'can', 'manufacturer', 'https://www.royalcanin.com/us/cats/products/vet-products/urinary-so-1254'),
  ('Royal Canin Veterinary Diet', 'Feline Urinary SO® + Satiety', 2911, 239, null, null, 'manufacturer', 'https://www.royalcanin.com/us/cats/products/vet-products/multifunction-veterinary-diet-urinary-%2b-satiety-feline-6532'),
  ('Royal Canin Veterinary Diet', 'Feline Selected Protein PR Loaf In Sauce', 1007, null, 146, 'can', 'manufacturer', 'https://www.royalcanin.com/us/cats/products/vet-products/selected-protein-pr-1336'),
  ('Royal Canin Veterinary Diet', 'Feline Glycoadvanced Loaf in Sauce', 638, null, 93, 'can', 'manufacturer', 'https://www.royalcanin.com/us/cats/products/vet-products/glycoadvanced-tmmc-8072'),
  ('Royal Canin Veterinary Diet', 'Feline Hydrolyzed Protein HP', 3923, 330, null, null, 'manufacturer', 'https://www.royalcanin.com/us/cats/products/vet-products/hydrolyzed-protein-hp-3902'),
  ('Royal Canin Veterinary Diet', 'Feline Glycoadvanced', 3180, 299, null, null, 'manufacturer', 'https://www.royalcanin.com/us/cats/products/vet-products/glycoadvanced-tmmc-8070'),
  ('Royal Canin Veterinary Diet', 'Feline Selected Protein PD', 3531, 332, null, null, 'manufacturer', 'https://www.royalcanin.com/us/cats/products/vet-products/selected-protein-pd-1280'),
  ('Royal Canin Veterinary Diet', 'Feline Selected Protein PR Dry Cat Food', 3548, 334, null, null, 'manufacturer', 'https://www.royalcanin.com/us/cats/products/vet-products/selected-protein-pr-1284'),
  ('Royal Canin Veterinary Diet', 'Feline Ultamino', 3762, 335, null, null, 'manufacturer', 'https://www.royalcanin.com/us/cats/products/vet-products/ultamino-1950'),
  ('Royal Canin Veterinary Diet', 'Feline Gastrointestinal Loaf', 1121, null, 163, 'can', 'manufacturer', 'https://www.royalcanin.com/us/cats/products/vet-products/gastrointestinal-loaf-1289'),
  ('Royal Canin Veterinary Diet', 'Feline Weight Control loaf in sauce', 778, null, 113, 'can', 'manufacturer', 'https://www.royalcanin.com/us/cats/products/vet-products/weight-control-loaf--in-sauce-1501'),
  ('Royal Canin Veterinary Diet', 'Feline Satiety + Hydrolyzed Protein Dry Cat Food', 3016, 238, null, null, 'manufacturer', 'https://www.royalcanin.com/us/cats/products/vet-products/satiety-%2b-hydrolyzed-protein-1074'),
  ('Royal Canin Veterinary Diet', 'Feline Gastrointestinal', 3886, 439, null, null, 'manufacturer', 'https://www.royalcanin.com/us/cats/products/vet-products/gastrointestinal-3905'),
  ('Royal Canin Veterinary Diet', 'Feline Satiety Treats', 2956, null, 0.9, 'piece', 'manufacturer', 'https://www.royalcanin.com/us/cats/products/vet-products/treats-satiety-feline-1062'),
  ('Royal Canin', 'Aging 11+ Loaf in Sauce Wet Cat Food', 864, null, 125, 'can', 'manufacturer', 'https://www.royalcanin.com/us/cats/products/retail-products/aging-11%2b-ultra-soft-mousse-in-sauce-8074'),
  ('Royal Canin Veterinary Diet', 'Feline URINARY SO + CALM thin slices in gravy', 736, null, 63, 'can', 'manufacturer', 'https://www.royalcanin.com/us/cats/products/vet-products/urinary-so-%2b-calm-thin-slices-in-gravy-6551'),
  ('Royal Canin Veterinary Diet', 'Feline Gastrointestinal Kitten Ultra Soft Mousse in Sauce', 954, null, 138, 'can', 'manufacturer', 'https://www.royalcanin.com/us/cats/products/vet-products/gastrointestinal-kitten-ultra-soft-mousse-in-sauce-1227'),
  ('Royal Canin Veterinary Diet', 'Feline Gastrointestinal Kitten', 4130, 475, null, null, 'manufacturer', 'https://www.royalcanin.com/us/cats/products/vet-products/gastrointestinal-kitten-1228'),
  ('Royal Canin Veterinary Diet', 'Feline Gastrointestinal Moderate Calorie', 3436, 313, null, null, 'manufacturer', 'https://www.royalcanin.com/us/cats/products/vet-products/gastrointestinal-moderate-calorie-4008'),
  ('Royal Canin Veterinary Diet', 'Feline Selected Protein PD loaf', 1100, null, 160, 'can', 'manufacturer', 'https://www.royalcanin.com/us/cats/products/vet-products/selected-protein-pd-1334'),
  ('Royal Canin Veterinary Diet', 'Feline Gastrointestinal Moderate Calorie Thin Slices In Gravy', 701, null, 60, 'can', 'manufacturer', 'https://www.royalcanin.com/us/cats/products/vet-products/gastrointestinal-moderate-calorie-thin-slices-in-gravy-3850'),
  ('Royal Canin Veterinary Diet', 'Feline Urinary SO® + Satiety + Calm loaf in sauce', 605, null, 100, 'can', 'manufacturer', 'https://www.royalcanin.com/us/cats/products/vet-products/urinary-so-%2b-satiety-%2b-calm-1267'),
  ('Royal Canin Veterinary Diet', 'Feline Hydrolyzed Protein Treats', 3930, null, 1.6, 'piece', 'manufacturer', 'https://www.royalcanin.com/us/cats/products/vet-products/treats-hydrolyzed-protein-feline-1061')
on conflict do nothing;

-- check: select source, count(*) from public.food_catalog group by source;
