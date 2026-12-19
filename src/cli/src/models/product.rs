use serde::{Deserialize, Serialize};

use crate::money::Money;

/// 商品目录条目（与服务端 product.Product 契约对齐）。
#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct Product {
    pub id: String,
    #[serde(default)]
    pub name: String,
    pub scope: String,
    pub amount: Money,
    #[serde(default)]
    pub active: bool,
    #[serde(default)]
    pub created_at: String,
    #[serde(default)]
    pub updated_at: String,
}

/// 录入或更新商品请求（幂等键 = 路径中的 id）。
#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct UpsertProductRequest {
    #[serde(default)]
    pub name: String,
    pub scope: String,
    pub amount: Money,
    #[serde(skip_serializing_if = "Option::is_none")]
    pub active: Option<bool>,
}
