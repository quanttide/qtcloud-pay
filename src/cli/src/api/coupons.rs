use crate::api::{ApiError, Client};
use crate::models::coupon::{Coupon, IssueCouponRequest, IssueCouponResult};
use crate::models::voucher::{IssueVoucherRequest, IssueVoucherResult, Voucher};

impl Client {
    /// POST /accounts/{id}/coupons 发放优惠券（幂等键 = 发放批次号）。
    pub async fn issue_coupon(
        &self,
        account_id: &str,
        req: &IssueCouponRequest,
    ) -> Result<IssueCouponResult, ApiError> {
        self.post(&format!("/accounts/{account_id}/coupons"), req).await
    }

    /// GET /accounts/{id}/coupons 查询优惠券。
    pub async fn list_coupons(&self, account_id: &str) -> Result<Vec<Coupon>, ApiError> {
        #[derive(serde::Deserialize)]
        struct ListResponse {
            #[serde(default)]
            coupons: Vec<Coupon>,
        }
        let body: ListResponse = self.get(&format!("/accounts/{account_id}/coupons"), None).await?;
        Ok(body.coupons)
    }

    /// POST /accounts/{id}/vouchers 发放代金券（幂等键 = 发放批次号）。
    pub async fn issue_voucher(
        &self,
        account_id: &str,
        req: &IssueVoucherRequest,
    ) -> Result<IssueVoucherResult, ApiError> {
        self.post(&format!("/accounts/{account_id}/vouchers"), req).await
    }

    /// GET /accounts/{id}/vouchers 查询代金券。
    pub async fn list_vouchers(&self, account_id: &str) -> Result<Vec<Voucher>, ApiError> {
        #[derive(serde::Deserialize)]
        struct ListResponse {
            #[serde(default)]
            vouchers: Vec<Voucher>,
        }
        let body: ListResponse = self.get(&format!("/accounts/{account_id}/vouchers"), None).await?;
        Ok(body.vouchers)
    }
}
