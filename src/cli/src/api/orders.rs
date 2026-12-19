use crate::api::{ApiError, Client};
use crate::models::order::{CreateOrderRequest, Order};

impl Client {
    /// POST /orders 下单并结算（幂等键 = 订单号）。
    pub async fn create_order(&self, req: &CreateOrderRequest) -> Result<Order, ApiError> {
        self.post("/orders", req).await
    }

    /// GET /orders/{id} 订单与结算明细。
    pub async fn get_order(&self, order_id: &str) -> Result<Order, ApiError> {
        self.get(&format!("/orders/{order_id}"), None).await
    }
}
