use serde::{Deserialize, Serialize};

use crate::api::{ApiError, Client};
use crate::money::Money;

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct Discrepancy {
    #[serde(default)]
    pub kind: String,
    #[serde(default)]
    pub account_id: String,
    #[serde(default)]
    pub balance: Option<Money>,
    #[serde(default)]
    pub expected: Option<Money>,
    #[serde(default)]
    pub transfer_id: Option<i64>,
    #[serde(default)]
    pub reason: String,
}

impl Client {
    /// GET /reconcile/consistency 全账本一致性检查。
    pub async fn reconciliation_consistency(&self) -> Result<Vec<Discrepancy>, ApiError> {
        #[derive(Deserialize)]
        struct Response {
            #[serde(default)]
            discrepancies: Vec<Discrepancy>,
        }
        let body: Response = self.get("/reconcile/consistency", None).await?;
        Ok(body.discrepancies)
    }
}
