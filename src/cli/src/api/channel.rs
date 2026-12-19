use serde_json::Value;

use crate::api::{ApiError, Client};

impl Client {
    /// POST /pay 发起支付（渠道 API 金额单位为元）。
    pub async fn channel_pay(
        &self,
        order_id: &str,
        amount: f64,
        subject: Option<&str>,
    ) -> Result<Value, ApiError> {
        let mut body = serde_json::json!({ "order_id": order_id, "amount": amount });
        if let Some(subject) = subject {
            body["subject"] = Value::String(subject.to_string());
        }
        self.post_raw_value("/pay", &body).await
    }

    /// GET /query/{order_id} 支付状态查询。
    pub async fn channel_query(&self, order_id: &str) -> Result<Value, ApiError> {
        self.get(&format!("/query/{order_id}"), None).await
    }

    /// POST /refund 渠道退款（金额单位为元）。
    pub async fn channel_refund(
        &self,
        order_id: &str,
        refund_amount: f64,
        reason: Option<&str>,
    ) -> Result<Value, ApiError> {
        let mut body = serde_json::json!({ "order_id": order_id, "refund_amount": refund_amount });
        if let Some(reason) = reason {
            body["reason"] = Value::String(reason.to_string());
        }
        self.post_raw_value("/refund", &body).await
    }
}
