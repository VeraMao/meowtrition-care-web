import { useId } from 'react'
import { toInputValue } from '../lib/time'
import { inputCls } from './ui'

/** Moves a datetime-local value ("YYYY-MM-DDTHH:MM", browser local time) by some minutes. */
export function shiftInput(value: string, minutes: number): string {
  const d = new Date(value)
  return toInputValue(new Date(d.getTime() + minutes * 60e3))
}

function dayOffset(date: string, days: number) {
  const d = new Date(date + 'T12:00')
  d.setDate(d.getDate() + days)
  return toInputValue(d).slice(0, 10)
}

const chip = (on: boolean) =>
  `min-h-10 rounded-full border px-3 text-sm num ${on ? 'border-ink bg-ink text-white' : 'border-line'}`

/**
 * Date and time picker that is quick on a phone: Today / Yesterday chips, a time field
 * (iPhone shows its scroll wheel), and one-tap "Now", "30 min ago", "1 h ago".
 */
export function WhenPicker({ value, onChange }: { value: string; onChange: (v: string) => void }) {
  const id = useId()
  const date = value.slice(0, 10)
  const time = value.slice(11, 16)
  const today = toInputValue().slice(0, 10)
  const yesterday = dayOffset(today, -1)
  const setDate = (d: string) => d && onChange(`${d}T${time}`)
  const setTime = (t: string) => t && onChange(`${date}T${t}`)
  const ago = (min: number) => onChange(shiftInput(toInputValue(), -min))

  return (
    <fieldset className="space-y-2">
      <legend className="mb-1.5 text-sm font-medium">When</legend>
      <div className="flex flex-wrap items-center gap-2">
        <button type="button" className={chip(date === today)} aria-pressed={date === today} onClick={() => setDate(today)}>Today</button>
        <button type="button" className={chip(date === yesterday)} aria-pressed={date === yesterday} onClick={() => setDate(yesterday)}>Yesterday</button>
        <input aria-label="Date" type="date" max={today} className={inputCls + ' w-auto flex-1'} value={date} onChange={e => setDate(e.target.value)} />
      </div>
      <div className="flex flex-wrap items-center gap-2">
        <input id={id} aria-label="Time" type="time" className={inputCls + ' w-32'} value={time} onChange={e => setTime(e.target.value)} />
        <button type="button" className={chip(false)} onClick={() => ago(0)}>Now</button>
        <button type="button" className={chip(false)} onClick={() => ago(30)}>30 min ago</button>
        <button type="button" className={chip(false)} onClick={() => ago(60)}>1 h ago</button>
      </div>
    </fieldset>
  )
}
