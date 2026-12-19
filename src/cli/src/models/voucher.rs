use serde::{Deserialize, Serialize};

use crate::money::Money;

/// 代金券（与服务端 voucher.Voucher 契约对齐）。
#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct Voucher {
    pub id: i64,
    pub account_id: String,
    pub amount: Money,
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
    pub channel: Option<String>,
    #[serde(default)]
    pub bonus_type: Option<String>,
    #[serde(default)]
    pub source_ref: Option<String>,
    #[serde(default)]
    pub created_at: String,
}

/// 发放代金券请求（幂等键 = 发放批次号）。
#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct IssueVoucherRequest {
    pub amount: Money,
    pub scope: String,
    #[serde(skip_serializing_if = "Option::is_none")]
    pub product_id: Option<String>,
    #[serde(skip_serializing_if = "Option::is_none")]
    pub expires_at: Option<String>,
    pub count: i32,
    pub batch_no: String,
    #[serde(skip_serializing_if = "Option::is_none")]
    pub note: Option<String>,
    #[serde(skip_serializing_if = "Option::is_none")]
    pub channel: Option<String>,
    #[serde(skip_serializing_if = "Option::is_none")]
    pub bonus_type: Option<String>,
    #[serde(skip_serializing_if = "Option::is_none")]
    pub source_ref: Option<String>,
}

/// 发放代金券结果。
#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct IssueVoucherResult {
    pub account_id: String,
    pub batch_no: String,
    pub count: i32,
}
