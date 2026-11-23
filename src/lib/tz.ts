// Time zone picker helpers.

const COMMON_TZ = ['America/New_York', 'America/Chicago', 'America/Denver', 'America/Phoenix', 'America/Los_Angeles', 'America/Anchorage', 'Pacific/Honolulu',
  'America/Toronto', 'America/Vancouver', 'Europe/London', 'Europe/Paris', 'Asia/Shanghai', 'Asia/Hong_Kong', 'Asia/Taipei', 'Asia/Tokyo', 'Asia/Singapore', 'Australia/Sydney']

export function deviceTz(): string | null {
  try { return Intl.DateTimeFormat().resolvedOptions().timeZone || null } catch { return null }
}

/** "America/Chicago" → "Chicago (UTC−6)", using the offset right now. */
export function tzLabel(z: string): string {
  const city = z.split('/').pop()!.replace(/_/g, ' ')
  try {
    const off = new Intl.DateTimeFormat('en-US', { timeZone: z, timeZoneName: 'shortOffset' }).formatToParts(new Date()).find(p => p.type === 'timeZoneName')?.value
    return `${city} (${(off ?? '').replace('GMT', 'UTC').replace('-', '−') || 'UTC'})`
  } catch { return city }
}

export function timeZoneOptions(current: string) {
  const all: string[] = (Intl as unknown as { supportedValuesOf?: (k: string) => string[] }).supportedValuesOf?.('timeZone') ?? COMMON_TZ
  const common = COMMON_TZ.filter(z => all.includes(z) || z === current)
  const rest = all.filter(z => !common.includes(z))
  if (!common.includes(current) && !rest.includes(current)) rest.unshift(current)
  return [{ label: 'Common', zones: common }, { label: 'All time zones', zones: rest }]
}
