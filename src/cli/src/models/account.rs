use serde::{Deserialize, Serialize};

use crate::money::Money;

/// 账户（客户虚拟钱包）。
#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct Account {
    pub id: String,
    #[serde(default)]
    pub customer_id: String,
    pub balance: Money,
    #[serde(default)]
    pub created_at: String,
    #[serde(default)]
    pub updated_at: String,
}

impl Account {
    pub fn balance_cents(&self) -> i64 {
        self.balance.amount
    }
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct CreateAccountRequest {
    pub customer_id: String,
}
