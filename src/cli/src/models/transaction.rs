use serde::{Deserialize, Serialize};

use crate::money::Money;

/// 交易（不可变记录）。金额按类型决定方向：充值 +，退款/消费 −，其余 0。
#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct Transaction {
    pub id: i64,
    pub account_id: String,
    #[serde(rename = "type")]
    pub kind: String,
    pub amount: Money,
    #[serde(default)]
    pub balance_after: Option<Money>,
    #[serde(default)]
    pub order_id: Option<String>,
    #[serde(default)]
    pub note: Option<String>,
    #[serde(default)]
    pub created_at: String,
}

impl Transaction {
    pub fn amount_cents(&self) -> i64 {
        self.amount.amount
    }

    /// 余额方向的带符号金额（与服务端 ledger.SignedAmount 一致）。
    pub fn signed_amount_cents(&self) -> i64 {
        match self.kind.as_str() {
            "recharge" => self.amount.amount.abs(),
            "refund" | "consume" => -self.amount.amount.abs(),
            _ => 0,
        }
    }
}

/// 充值登记请求（幂等键 = 打款凭证号）。
#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct RechargeRequest {
    pub amount: Money,
    pub voucher_no: String,
    #[serde(skip_serializing_if = "Option::is_none")]
    pub note: Option<String>,
}

/// 充值 / 退款登记响应。
#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct RechargeResult {
    pub account_id: String,
}
