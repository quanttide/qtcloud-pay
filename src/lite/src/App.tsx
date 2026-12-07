import { PRODUCTS, PRICE_NOTE, yuan } from './data/catalog'
import './App.css'

// 商品与价格页：公开可读、不需要登录；一件商品一张卡。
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
        <p className="liteHint">当前在售三件商品。</p>

        <ul className="productList">
          {PRODUCTS.map((p) => (
            <li className="productCard" key={p.id}>
              <div className="productHead">
                <h3 className="productName">{p.name}</h3>
                <span className="productPrice">¥{yuan(p.priceCents)}</span>
              </div>
              <p className="productNote">{p.summary}</p>
            </li>
          ))}
        </ul>

        <p className="priceNote">{PRICE_NOTE}</p>
      </main>
    </div>
  )
}

export default App
