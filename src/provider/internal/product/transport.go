package product

import (
	"encoding/json"
	"errors"
	"net/http"
	"strings"
	"time"

	"github.com/quanttide/quanttide-pay-toolkit/packages/go/pkg/httpapi"
	"github.com/quanttide/quanttide-pay-toolkit/packages/go/pkg/money"
)

// Handler 商品目录 API。
type Handler struct {
	svc *Service
}

// NewHandler 创建商品目录 API。
func NewHandler(svc *Service) *Handler {
	return &Handler{svc: svc}
}

// Register 注册商品目录路由。
func (h *Handler) Register(mux *http.ServeMux) {
	mux.HandleFunc("GET /products", h.handleList)
	mux.HandleFunc("GET /products/{id}", h.handleGet)
	mux.HandleFunc("PUT /products/{id}", h.handleUpsert)
}

type productDTO struct {
	ID        string       `json:"id"`
	Name      string       `json:"name,omitempty"`
	Scope     string       `json:"scope"`
	Amount    *money.Money `json:"amount"`
	Active    bool         `json:"active"`
	CreatedAt time.Time    `json:"created_at"`
	UpdatedAt time.Time    `json:"updated_at"`
}

func toDTO(p *Product) productDTO {
	return productDTO{
		ID: p.ID, Name: p.Name, Scope: p.Scope,
		Amount: money.New(p.Amount, money.CNY), Active: p.Active,
		CreatedAt: p.CreatedAt, UpdatedAt: p.UpdatedAt,
	}
}

func (h *Handler) handleList(w http.ResponseWriter, r *http.Request) {
	list, err := h.svc.List(r.Context())
	if err != nil {
		httpapi.WriteServiceError(w, err, errMapper)
		return
	}
	out := make([]productDTO, 0, len(list))
	for i := range list {
		out = append(out, toDTO(&list[i]))
	}
	httpapi.WriteJSON(w, http.StatusOK, map[string]any{"products": out})
}

func (h *Handler) handleGet(w http.ResponseWriter, r *http.Request) {
	id := strings.TrimSpace(r.PathValue("id"))
	if id == "" {
		httpapi.WriteError(w, http.StatusBadRequest, "missing product id")
		return
	}
	p, err := h.svc.Get(r.Context(), id)
	if err != nil {
		httpapi.WriteServiceError(w, err, errMapper)
		return
	}
	httpapi.WriteJSON(w, http.StatusOK, toDTO(p))
}

func (h *Handler) handleUpsert(w http.ResponseWriter, r *http.Request) {
	id := strings.TrimSpace(r.PathValue("id"))
	if id == "" {
		httpapi.WriteError(w, http.StatusBadRequest, "missing product id")
		return
	}
	var req struct {
		Name   string       `json:"name"`
		Scope  string       `json:"scope"`
		Amount *money.Money `json:"amount"`
		Active *bool        `json:"active"`
	}
	if err := json.NewDecoder(r.Body).Decode(&req); err != nil {
		httpapi.WriteError(w, http.StatusBadRequest, "invalid request body")
		return
	}
	p := &Product{
		ID: id, Name: req.Name, Scope: req.Scope,
		Amount: money.CentsOf(req.Amount), Active: true,
	}
	if req.Active != nil {
		p.Active = *req.Active
	}
	saved, err := h.svc.Upsert(r.Context(), p)
	if err != nil {
		httpapi.WriteServiceError(w, err, errMapper)
		return
	}
	httpapi.WriteJSON(w, http.StatusOK, toDTO(saved))
}

var errMapper = httpapi.Mapper(func(err error) int {
	switch {
	case errors.Is(err, ErrNotFound):
		return http.StatusNotFound
	case errors.Is(err, ErrInvalid):
		return http.StatusBadRequest
	}
	return 0
})
