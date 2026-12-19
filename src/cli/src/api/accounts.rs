use crate::api::{ApiError, Client};
use crate::models::account::{Account, CreateAccountRequest};
use crate::models::transaction::{RechargeRequest, RechargeResult, Transaction};

impl Client {
    /// POST /accounts 创建账户（按 customer_id）。
    pub async fn create_account(&self, customer_id: &str) -> Result<Account, ApiError> {
        self.post(
            "/accounts",
            &CreateAccountRequest { customer_id: customer_id.to_string() },
        )
        .await
    }

    /// POST /customers/{customer_id}/account 幂等查建账户（200 已存在 / 201 新建）。
    pub async fn ensure_account(&self, customer_id: &str) -> Result<Account, ApiError> {
        let path = format!("/customers/{customer_id}/account");
        let empty = serde_json::json!({});
        self.post(&path, &empty).await
    }

    /// GET /accounts/{id} 账户与余额。
    pub async fn get_account(&self, id: &str) -> Result<Account, ApiError> {
        self.get(&format!("/accounts/{id}"), None).await
    }

    /// GET /customers/{customer_id}/account 按客户查账户。
    pub async fn get_account_by_customer(&self, customer_id: &str) -> Result<Account, ApiError> {
        self.get(&format!("/customers/{customer_id}/account"), None).await
    }

    /// GET /accounts/{id}/transactions 交易流水（支持 limit / offset）。
    pub async fn list_transactions(
        &self,
        id: &str,
        limit: Option<u32>,
        offset: Option<u32>,
    ) -> Result<Vec<Transaction>, ApiError> {
        let mut query: Vec<(&str, String)> = Vec::new();
        if let Some(limit) = limit {
            query.push(("limit", limit.to_string()));
        }
        if let Some(offset) = offset {
            query.push(("offset", offset.to_string()));
        }
        let query = if query.is_empty() { None } else { Some(query.as_slice()) };
        #[derive(serde::Deserialize)]
        struct ListResponse {
            #[serde(default)]
            transactions: Vec<Transaction>,
        }
        let body: ListResponse = self.get(&format!("/accounts/{id}/transactions"), query).await?;
        Ok(body.transactions)
    }

    /// GET /accounts/{id}/statement 账单导出（CSV 文本）。
    pub async fn statement(&self, id: &str) -> Result<String, ApiError> {
        self.get_text(&format!("/accounts/{id}/statement")).await
    }

    /// POST /accounts/{id}/recharges 充值登记（幂等键 = 打款凭证号）。
    pub async fn create_recharge(
        &self,
        account_id: &str,
        req: &RechargeRequest,
    ) -> Result<RechargeResult, ApiError> {
        self.post(&format!("/accounts/{account_id}/recharges"), req).await
    }

    /// POST /accounts/{id}/refunds 退款登记（幂等键 = 退款凭证号）。
    pub async fn create_refund(
        &self,
        account_id: &str,
        req: &RechargeRequest,
    ) -> Result<RechargeResult, ApiError> {
        self.post(&format!("/accounts/{account_id}/refunds"), req).await
    }
}
