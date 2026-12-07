import { PRODUCTS, PRICE_NOTE, quotaSummary, perHour } from './data/catalog'
import './App.css'

// 商品与价格页：公开可看，不需要登录；一件商品一张卡。
// 外壳照 lite 家族惯例（微信式顶栏 + 单页正文 + 页脚口径）。
function App() {
  return (
    <div className="liteApp">
      <header className="appBar">
        <span className="appBarSlot" aria-hidden="true" />
        <h1 className="appBarTitle">量潮支付云</h1>
        <span className="appBarSlot" aria-hidden="true" />
      </header>

      <main className="liteMain">
        <h2 className="liteSectionTitle">商品与价格</h2>
        <p className="liteHint">钱包里的钱和代金券，花在下面这几件事上。</p>

        <ul className="productList">
          {PRODUCTS.map((p) => (
            <li className="productCard" key={p.id}>
              <div className="productHead">
                <h3 className="productName">{p.name}</h3>
                <span className="productPrice">{p.priceDisplay}</span>
              </div>

              {p.rankPrices && (
                <dl className="rankTable">
                  {p.rankPrices.map((r) => (
                    <div className="rankRow" key={r.rank}>
                      <dt>{r.rankLabel}</dt>
                      <dd>{perHour(r.priceCents)}</dd>
                    </div>
                  ))}
                </dl>
              )}

              {p.quotas && (
                <ul className="quotaList">
                  {p.quotas.map((q) => (
                    <li key={q.name}>{quotaSummary(q)}</li>
                  ))}
                </ul>
              )}

              <p className="productNote">{p.note}</p>
            </li>
          ))}
        </ul>

        <p className="priceNote">{PRICE_NOTE}</p>
      </main>
    </div>
  )
}

export default App
