package order_test

import (
	"context"
	"testing"

	"gorm.io/driver/sqlite"
	"gorm.io/gorm"

	"github.com/quanttide/qtcloud-pay/src/provider/internal/account"
	accountgorm "github.com/quanttide/qtcloud-pay/src/provider/internal/account/gorm"
	"github.com/quanttide/qtcloud-pay/src/provider/internal/billing"
	billinggorm "github.com/quanttide/qtcloud-pay/src/provider/internal/billing/gorm"
	"github.com/quanttide/qtcloud-pay/src/provider/internal/coupon"
	coupongorm "github.com/quanttide/qtcloud-pay/src/provider/internal/coupon/gorm"
	"github.com/quanttide/qtcloud-pay/src/provider/internal/order"
	ordergorm "github.com/quanttide/qtcloud-pay/src/provider/internal/order/gorm"
	"github.com/quanttide/qtcloud-pay/src/provider/internal/product"
	productgorm "github.com/quanttide/qtcloud-pay/src/provider/internal/product/gorm"
	"github.com/quanttide/qtcloud-pay/src/provider/internal/transaction"
	transactiongorm "github.com/quanttide/qtcloud-pay/src/provider/internal/transaction/gorm"
	"github.com/quanttide/qtcloud-pay/src/provider/internal/voucher"
	vouchergorm "github.com/quanttide/qtcloud-pay/src/provider/internal/voucher/gorm"
)

func setupProductEnv(t *testing.T) (*gorm.DB, *account.Service, *product.Service, *order.Service) {
	t.Helper()
	db, err := gorm.Open(sqlite.Open(":memory:"), &gorm.Config{TranslateError: true})
	if err != nil {
		t.Fatal(err)
	}
	sqlDB, _ := db.DB()
	sqlDB.SetMaxOpenConns(1)
	if err := db.AutoMigrate(&account.Account{}, &transaction.Transaction{}, &coupon.Coupon{}, &voucher.Voucher{}, &order.Order{}, &billing.BillingRule{}, &product.Product{}); err != nil {
		t.Fatal(err)
	}
	txSvc := transaction.NewService(transactiongorm.NewTransactionRepo())
	accSvc := account.NewService(db, accountgorm.NewAccountRepo(), txSvc)
	couponSvc := coupon.NewService(db, coupongorm.NewCouponRepo(), txSvc)
	voucherSvc := voucher.NewService(db, vouchergorm.NewVoucherRepo(), txSvc)
	billingSvc := billing.NewService(billinggorm.NewBillingRuleRepo())
	productSvc := product.NewService(db, productgorm.NewProductRepo())
	orderSvc := order.NewService(db, ordergorm.NewOrderRepo(), accSvc, couponSvc, voucherSvc, billingSvc, txSvc, productSvc)
	return db, accSvc, productSvc, orderSvc
}

func TestSettle_ProductPricing(t *testing.T) {
	_, accSvc, productSvc, orderSvc := setupProductEnv(t)
	ctx := context.Background()
	if _, err := productSvc.Upsert(ctx, &product.Product{ID: "lesson:c1:l1", Name: "第一课", Scope: "course", Amount: 10000, Active: true}); err != nil {
		t.Fatal(err)
	}
	acc, _ := accSvc.Create(ctx, "cust_1")
	if err := accSvc.Recharge(ctx, acc.ID, 20000, "v-1", ""); err != nil {
		t.Fatal(err)
	}

	// 客户端不传金额：按商品价目结算
	ord, err := orderSvc.Settle(ctx, &order.SettleRequest{
		OrderID: "ORD-P1", AccountID: acc.ID, ProductID: "lesson:c1:l1",
	})
	if err != nil {
		t.Fatalf("Settle: %v", err)
	}
	if ord.Amount != 10000 || ord.Scope != "course" {
		t.Fatalf("order = %+v, want amount=10000 scope=course", ord)
	}
	got, _ := accSvc.Get(ctx, acc.ID)
	if got.Balance != 10000 {
		t.Fatalf("balance = %d, want 10000", got.Balance)
	}

	// 客户端金额与商品不一致：拒绝
	_, err = orderSvc.Settle(ctx, &order.SettleRequest{
		OrderID: "ORD-P2", AccountID: acc.ID, ProductID: "lesson:c1:l1", Amount: 1,
	})
	if err == nil {
		t.Fatal("expected invalid request for mismatched amount")
	}

	// 幂等重放返回同一订单，不重复扣款
	again, err := orderSvc.Settle(ctx, &order.SettleRequest{OrderID: "ORD-P1", AccountID: acc.ID, ProductID: "lesson:c1:l1"})
	if err != nil || again.ID != "ORD-P1" {
		t.Fatalf("idempotent settle = %+v, %v", again, err)
	}
	got, _ = accSvc.Get(ctx, acc.ID)
	if got.Balance != 10000 {
		t.Fatalf("balance after replay = %d, want 10000", got.Balance)
	}
}
