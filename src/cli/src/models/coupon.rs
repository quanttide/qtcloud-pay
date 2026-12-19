use serde::{Deserialize, Serialize};

use crate::money::Money;

/// 优惠券（与服务端 coupon.Coupon 契约对齐）。
#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct Coupon {
    pub id: i64,
    pub account_id: String,
    #[serde(rename = "type")]
    pub kind: String,
    #[serde(default)]
    pub rate: Option<i64>,
    #[serde(default)]
    pub threshold: Option<Money>,
    #[serde(default)]
    pub amount: Option<Money>,
    #[serde(default)]
    pub scope: String,
    #[serde(default)]
    pub product_id: Option<String>,
    #[serde(default)]
    pub expires_at: String,
    #[serde(default)]
    pub status: String,
    #[serde(default)]
    pub used_at: Option<String>,
    #[serde(default)]
    pub order_id: Option<String>,
    #[serde(default)]
    pub created_at: String,
}

/// 发放优惠券请求（幂等键 = 发放批次号）。
#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct IssueCouponRequest {
    #[serde(rename = "type")]
    pub kind: String,
    #[serde(skip_serializing_if = "Option::is_none")]
    pub rate: Option<i64>,
    #[serde(skip_serializing_if = "Option::is_none")]
    pub threshold: Option<Money>,
    #[serde(skip_serializing_if = "Option::is_none")]
    pub amount: Option<Money>,
    pub scope: String,
    #[serde(skip_serializing_if = "Option::is_none")]
    pub product_id: Option<String>,
    #[serde(skip_serializing_if = "Option::is_none")]
    pub expires_at: Option<String>,
    pub count: i32,
    pub batch_no: String,
    #[serde(skip_serializing_if = "Option::is_none")]
    pub note: Option<String>,
}

/// 发券结果。
#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct IssueCouponResult {
    pub account_id: String,
    pub batch_no: String,
    pub count: i32,
}
