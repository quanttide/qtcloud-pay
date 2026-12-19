package gorm

import (
	"gorm.io/gorm"
	"gorm.io/gorm/clause"

	"github.com/quanttide/qtcloud-pay/src/provider/internal/product"
)

// ProductRepo 商品目录 GORM 仓库。
type ProductRepo struct{}

// NewProductRepo 创建商品目录 GORM 仓库。
func NewProductRepo() *ProductRepo {
	return &ProductRepo{}
}

func (r *ProductRepo) Get(db *gorm.DB, id string) (*product.Product, error) {
	var p product.Product
	if err := db.Where("id = ?", id).First(&p).Error; err != nil {
		return nil, err
	}
	return &p, nil
}

func (r *ProductRepo) List(db *gorm.DB) ([]product.Product, error) {
	var list []product.Product
	err := db.Order("id ASC").Find(&list).Error
	return list, err
}

func (r *ProductRepo) Upsert(db *gorm.DB, p *product.Product) error {
	return db.Clauses(clause.OnConflict{
		Columns: []clause.Column{{Name: "id"}},
		DoUpdates: clause.AssignmentColumns([]string{
			"name", "scope", "amount", "active", "updated_at",
		}),
	}).Create(p).Error
}

var _ product.Repository = (*ProductRepo)(nil)
