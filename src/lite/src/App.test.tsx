import { describe, it, expect, afterEach } from 'vitest'
import { render, screen, cleanup } from '@testing-library/react'
import '@testing-library/jest-dom/vitest'
import App from './App'
import { PRODUCTS, PRICE_NOTE, yuan } from './data/catalog'

afterEach(cleanup)

describe('商品与价格页', () => {
  it('渲染品牌与页面标题', () => {
    render(<App />)
    expect(screen.getByText('量潮支付云')).toBeInTheDocument()
    expect(screen.getByRole('heading', { name: '商品与价格' })).toBeInTheDocument()
    expect(screen.getByText(PRICE_NOTE)).toBeInTheDocument()
  })

  it('在售三件商品，顺序照契约 fixtures', () => {
    render(<App />)
    const names = screen.getAllByRole('heading', { level: 3 }).map((h) => h.textContent)
    expect(names).toEqual([
      'AI 编程课程',
      'AI 编程课程 · VIP 组合',
      '升级 VIP',
    ])
  })

  it('价格是 99 / 999 / 900 元', () => {
    render(<App />)
    expect(screen.getByText('¥99')).toBeInTheDocument()
    expect(screen.getByText('¥999')).toBeInTheDocument()
    expect(screen.getByText('¥900')).toBeInTheDocument()
  })

  it('已下架的三件（咨询 / 超额额度 / 日常课程）不再出现', () => {
    render(<App />)
    for (const gone of ['一对一咨询预约', '超额申请额度', '日常课程', '元/小时']) {
      expect(screen.queryByText(gone)).not.toBeInTheDocument()
    }
  })
})

describe('数据口径', () => {
  it('产品键与契约 order.json 一致', () => {
    expect(PRODUCTS.map((p) => p.id)).toEqual([
      'course-ai-programming',
      'bundle-ai-programming-vip',
      'service-vip-upgrade',
    ])
  })

  it('金额是整数分，且为整元', () => {
    expect(PRODUCTS.map((p) => p.priceCents)).toEqual([9900, 99900, 90000])
    for (const p of PRODUCTS) {
      expect(Number.isInteger(p.priceCents)).toBe(true)
      expect(p.priceCents % 100).toBe(0)
      expect(yuan(p.priceCents)).not.toBe('')
    }
  })

  it('每件商品都有名字与说明，不出现空卡片', () => {
    for (const p of PRODUCTS) {
      expect(p.name).not.toBe('')
      expect(p.summary).not.toBe('')
    }
  })
})
