import { describe, it, expect, afterEach } from 'vitest'
import { render, screen, cleanup } from '@testing-library/react'
import '@testing-library/jest-dom/vitest'
import App from './App'
import { PRODUCTS, PRICE_NOTE, perHour, quotaSummary } from './data/catalog'

afterEach(cleanup)

describe('商品与价格页', () => {
  it('渲染品牌与页面标题', () => {
    render(<App />)
    expect(screen.getByText('量潮支付云')).toBeInTheDocument()
    expect(screen.getByRole('heading', { name: '商品与价格' })).toBeInTheDocument()
    expect(screen.getByText(PRICE_NOTE)).toBeInTheDocument()
  })

  it('三件商品都在，顺序照档案', () => {
    render(<App />)
    const names = screen.getAllByRole('heading', { level: 3 }).map((h) => h.textContent)
    expect(names).toEqual(['一对一咨询预约', '超额申请额度', '日常课程'])
  })

  it('一对一咨询列出五个职级档位与单价', () => {
    render(<App />)
    for (const r of PRODUCTS[0].rankPrices!) {
      expect(screen.getByText(r.rankLabel)).toBeInTheDocument()
      expect(screen.getByText(perHour(r.priceCents))).toBeInTheDocument()
    }
    expect(screen.getByText('100 元/小时')).toBeInTheDocument()
    expect(screen.getByText('500 元/小时')).toBeInTheDocument()
  })

  it('超额申请额度写清免费额度与超额单价', () => {
    render(<App />)
    for (const q of PRODUCTS[1].quotas!) {
      expect(screen.getByText(quotaSummary(q))).toBeInTheDocument()
    }
    expect(screen.getByText('立项申请：前 1 次免费，之后 100 元/次')).toBeInTheDocument()
    expect(screen.getByText('交付申请：前 3 次免费，之后 100 元/次')).toBeInTheDocument()
  })

  it('日常课程是 100 元/次', () => {
    render(<App />)
    expect(screen.getByText('100 元/次')).toBeInTheDocument()
  })
})

describe('数据口径', () => {
  it('每件商品都有价格与说明，不出现空卡片', () => {
    for (const p of PRODUCTS) {
      expect(p.name).not.toBe('')
      expect(p.priceDisplay).not.toBe('')
      expect(p.note).not.toBe('')
    }
  })

  it('职级档位价递增且都是整元', () => {
    const ranks = PRODUCTS[0].rankPrices!
    expect(ranks).toHaveLength(5)
    for (let i = 1; i < ranks.length; i++) {
      expect(ranks[i].priceCents).toBeGreaterThan(ranks[i - 1].priceCents)
    }
    for (const r of ranks) {
      expect(r.priceCents % 100).toBe(0)
    }
  })
})
