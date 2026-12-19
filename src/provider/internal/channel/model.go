package channel

import "github.com/quanttide/quanttide-pay-toolkit/packages/go/pkg/status"

// PayRequest 支付请求
type PayRequest struct {
	OrderID   string         `json:"order_id"`             // 商户订单号
	Amount    float64        `json:"amount"`               // 金额（元）
	Subject   string         `json:"subject,omitempty"`    // 商品标题
	NotifyURL string         `json:"notify_url,omitempty"` // 异步通知地址
	ReturnURL string         `json:"return_url,omitempty"` // 同步跳转地址
	Metadata  map[string]any `json:"metadata,omitempty"`   // 额外参数（如微信 openid）
}

// PayResponse 支付响应
type PayResponse struct {
	TradeID     string `json:"trade_id,omitempty"`     // 支付平台交易号
	PayURL      string `json:"pay_url,omitempty"`      // 支付链接
	RawResponse any    `json:"raw_response,omitempty"` // 原始响应
}

// OrderStatus 订单状态。Status 为统一支付状态（契约见工具库 pkg/status）。
type OrderStatus struct {
	TradeID string               `json:"trade_id,omitempty"` // 支付平台交易号
	OrderID string               `json:"order_id"`           // 商户订单号
	Status  status.PaymentStatus `json:"status"`             // 状态
	Amount  float64              `json:"amount"`             // 实付金额
	PaidAt  string               `json:"paid_at,omitempty"`  // 支付时间
}

// RefundRequest 退款请求
type RefundRequest struct {
	OrderID      string  `json:"order_id"`           // 商户订单号
	TradeID      string  `json:"trade_id,omitempty"` // 支付平台交易号
	RefundAmount float64 `json:"refund_amount"`      // 退款金额
	Reason       string  `json:"reason,omitempty"`   // 退款原因
}

// RefundResponse 退款响应。Status 为统一退款状态（契约见工具库 pkg/status）。
type RefundResponse struct {
	RefundID string              `json:"refund_id"` // 退款单号
	Status   status.RefundStatus `json:"status"`    // 退款状态
}
