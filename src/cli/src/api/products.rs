use crate::api::{ApiError, Client};
use crate::models::product::{Product, UpsertProductRequest};

impl Client {
    /// GET /products 商品目录列表。
    pub async fn list_products(&self) -> Result<Vec<Product>, ApiError> {
        #[derive(serde::Deserialize)]
        struct ListResponse {
            #[serde(default)]
            products: Vec<Product>,
        }
        let body: ListResponse = self.get("/products", None).await?;
        Ok(body.products)
    }

    /// GET /products/{id} 查询商品。
    pub async fn get_product(&self, id: &str) -> Result<Product, ApiError> {
        self.get(&format!("/products/{id}"), None).await
    }

    /// PUT /products/{id} 幂等录入或更新商品。
    pub async fn upsert_product(
        &self,
        id: &str,
        req: &UpsertProductRequest,
    ) -> Result<Product, ApiError> {
        self.put(&format!("/products/{id}"), req).await
    }
}
