package product

import "gorm.io/gorm"

// Repository 商品目录存储接口。
type Repository interface {
	Get(db *gorm.DB, id string) (*Product, error)
	List(db *gorm.DB) ([]Product, error)
	Upsert(db *gorm.DB, p *Product) error
}
