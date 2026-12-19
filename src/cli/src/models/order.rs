use serde::{Deserialize, Serialize};

use crate::money::Money;

/// 订单（与服务端 order.orderDTO 契约对齐）。
#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct Order {
    pub id: String,
    #[serde(default)]
    pub customer_id: String,
    pub account_id: String,
    #[serde(default)]
    pub product_id: Option<String>,
    #[serde(default)]
    pub scope: Option<String>,
    pub amount: Money,
    #[serde(default)]
    pub status: String,
    #[serde(default)]
    pub settle_detail: Vec<SettleDetail>,
    #[serde(default)]
    pub created_at: String,
    #[serde(default)]
    pub settled_at: Option<String>,
}

/// 逐项抵扣明细。
#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct SettleDetail {
    pub kind: String,
    #[serde(default)]
    pub ref_id: i64,
    pub amount: Money,
}

/// 下单并结算请求（幂等键 = 订单号）。
#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct CreateOrderRequest {
    pub order_id: String,
    #[serde(default)]
    pub customer_id: String,
    pub account_id: String,
    #[serde(skip_serializing_if = "Option::is_none")]
    pub product_id: Option<String>,
    #[serde(skip_serializing_if = "Option::is_none")]
    pub scope: Option<String>,
    #[serde(skip_serializing_if = "Option::is_none")]
    pub amount: Option<Money>,
}
