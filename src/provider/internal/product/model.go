package product

import "time"

// Product 商品目录条目：课堂/数据/云服务等商品的权威定价。
// 订单携带 product_id 时，服务端按此处的价格结算，不接受客户端任意金额。
type Product struct {
	ID        string    `gorm:"primaryKey;size:64" json:"id"`
	Name      string    `gorm:"size:128" json:"name,omitempty"`
	Scope     string    `gorm:"size:32" json:"scope"` // course / data / cloud
	Amount    int64     `json:"amount"`               // 价格（分）
	Active    bool      `gorm:"default:true" json:"active"`
	CreatedAt time.Time `json:"created_at"`
	UpdatedAt time.Time `json:"updated_at"`
}
