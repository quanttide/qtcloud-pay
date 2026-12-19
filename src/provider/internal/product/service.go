package product

import (
	"context"
	"errors"
	"strings"

	"gorm.io/gorm"
)

var (
	// ErrNotFound 商品不存在。
	ErrNotFound = errors.New("product: not found")
	// ErrInvalid 商品请求不合法。
	ErrInvalid = errors.New("product: invalid product")
)

// Service 商品目录服务。
type Service struct {
	db   *gorm.DB
	repo Repository
}

// NewService 创建商品目录服务。
func NewService(db *gorm.DB, repo Repository) *Service {
	return &Service{db: db, repo: repo}
}

// Get 查询商品。
func (s *Service) Get(ctx context.Context, id string) (*Product, error) {
	p, err := s.repo.Get(s.db.WithContext(ctx), strings.TrimSpace(id))
	if errors.Is(err, gorm.ErrRecordNotFound) {
		return nil, ErrNotFound
	}
	return p, err
}

// List 列出全部商品。
func (s *Service) List(ctx context.Context) ([]Product, error) {
	return s.repo.List(s.db.WithContext(ctx))
}

// Upsert 幂等录入或更新商品。
func (s *Service) Upsert(ctx context.Context, p *Product) (*Product, error) {
	if p == nil {
		return nil, ErrInvalid
	}
	p.ID = strings.TrimSpace(p.ID)
	p.Name = strings.TrimSpace(p.Name)
	p.Scope = strings.TrimSpace(p.Scope)
	if p.ID == "" || p.Amount <= 0 {
		return nil, ErrInvalid
	}
	switch p.Scope {
	case "course", "data", "cloud", "all":
	default:
		return nil, ErrInvalid
	}
	if err := s.repo.Upsert(s.db.WithContext(ctx), p); err != nil {
		if errors.Is(err, gorm.ErrDuplicatedKey) {
			// 并发 upsert 冲突：按已存在处理
			return s.Get(ctx, p.ID)
		}
		return nil, err
	}
	return s.Get(ctx, p.ID)
}
