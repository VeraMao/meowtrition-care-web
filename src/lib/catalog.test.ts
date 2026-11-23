import { describe, expect, it } from 'vitest'
import { searchWords, sourceLabel, type CatalogFood } from './catalog'

describe('searchWords', () => {
  it('splits into lowercase words and drops 1-letter ones', () => expect(searchWords('Royal Canin  Urinary S O')).toEqual(['royal', 'canin', 'urinary']))
  it('removes characters that would break the search filter', () => {
    expect(searchWords('c/d (multicare), 100%*')).toEqual(['c/d', 'multicare', '100'])
    expect(searchWords('a.b,c')).toEqual([])
  })
  it('keeps brand punctuation and non-English letters', () => expect(searchWords("Hill's Science Diet 希尔思")).toEqual(["hill's", 'science', 'diet', '希尔思']))
  it('caps the number of words', () => expect(searchWords('one two three four five six seven').length).toBe(5))
})

describe('sourceLabel', () => {
  const c = (source: CatalogFood['source']) => ({ source } as CatalogFood)
  it('says where the numbers came from', () => {
    expect(sourceLabel(c('manufacturer'))).toMatch(/brand/)
    expect(sourceLabel(c('community'))).toMatch(/user/)
  })
})
