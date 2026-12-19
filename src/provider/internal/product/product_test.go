package product_test

import (
	"bytes"
	"encoding/json"
	"net/http"
	"net/http/httptest"
	"testing"

	"gorm.io/driver/sqlite"
	"gorm.io/gorm"

	"github.com/quanttide/qtcloud-pay/src/provider/internal/product"
	productgorm "github.com/quanttide/qtcloud-pay/src/provider/internal/product/gorm"
)

func newProductServer(t *testing.T) *httptest.Server {
	t.Helper()
	db, err := gorm.Open(sqlite.Open(":memory:"), &gorm.Config{TranslateError: true})
	if err != nil {
		t.Fatal(err)
	}
	sqlDB, _ := db.DB()
	sqlDB.SetMaxOpenConns(1)
	if err := db.AutoMigrate(&product.Product{}); err != nil {
		t.Fatal(err)
	}
	svc := product.NewService(db, productgorm.NewProductRepo())
	mux := http.NewServeMux()
	product.NewHandler(svc).Register(mux)
	ts := httptest.NewServer(mux)
	t.Cleanup(ts.Close)
	return ts
}

func TestTransport_ProductUpsertGetList(t *testing.T) {
	ts := newProductServer(t)
	body := `{"name":"第一课","scope":"course","amount":{"amount":10000,"currency":"CNY"}}`
	req, _ := http.NewRequest(http.MethodPut, ts.URL+"/products/lesson:course:lesson", bytes.NewReader([]byte(body)))
	req.Header.Set("Content-Type", "application/json")
	resp, err := http.DefaultClient.Do(req)
	if err != nil {
		t.Fatal(err)
	}
	defer resp.Body.Close()
	if resp.StatusCode != http.StatusOK {
		t.Fatalf("status = %d, want 200", resp.StatusCode)
	}

	resp, err = http.Get(ts.URL + "/products/lesson:course:lesson")
	if err != nil {
		t.Fatal(err)
	}
	defer resp.Body.Close()
	var got map[string]any
	json.NewDecoder(resp.Body).Decode(&got)
	if got["id"] != "lesson:course:lesson" || got["scope"] != "course" {
		t.Fatalf("product = %v", got)
	}
	if amt, _ := got["amount"].(map[string]any); amt["amount"] != float64(10000) {
		t.Fatalf("amount = %v", got["amount"])
	}

	resp2, err := http.Get(ts.URL + "/products")
	if err != nil {
		t.Fatal(err)
	}
	defer resp2.Body.Close()
	var list struct {
		Products []map[string]any `json:"products"`
	}
	json.NewDecoder(resp2.Body).Decode(&list)
	if len(list.Products) != 1 {
		t.Fatalf("products = %v", list.Products)
	}
}

func TestTransport_ProductErrors(t *testing.T) {
	ts := newProductServer(t)
	resp, err := http.Get(ts.URL + "/products/missing")
	if err != nil {
		t.Fatal(err)
	}
	defer resp.Body.Close()
	if resp.StatusCode != http.StatusNotFound {
		t.Errorf("missing status = %d, want 404", resp.StatusCode)
	}

	req, _ := http.NewRequest(http.MethodPut, ts.URL+"/products/bad", bytes.NewReader([]byte(`{"scope":"course","amount":{"amount":0,"currency":"CNY"}}`)))
	req.Header.Set("Content-Type", "application/json")
	resp2, err := http.DefaultClient.Do(req)
	if err != nil {
		t.Fatal(err)
	}
	defer resp2.Body.Close()
	if resp2.StatusCode != http.StatusBadRequest {
		t.Errorf("bad status = %d, want 400", resp2.StatusCode)
	}
}
