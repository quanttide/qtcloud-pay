use serde::Serialize;
use tabled::Tabled;

use crate::args::{CouponsAction, CouponsArgs};
use crate::commands::Ctx;
use crate::error::CliError;
use crate::models::coupon::{Coupon, IssueCouponRequest};
use crate::money::{self, Money};
use crate::output;
use crate::status;

pub async fn run(ctx: &Ctx, args: CouponsArgs) -> Result<(), CliError> {
    match args.action {
        CouponsAction::Issue {
            account_id,
            kind,
            rate,
            threshold,
            amount,
            scope,
            product_id,
            expires_at,
            count,
            batch_no,
        } => {
            #[allow(clippy::too_many_arguments)]
            issue(
                ctx,
                &account_id,
                &kind,
                rate,
                threshold.as_deref(),
                amount.as_deref(),
                scope.as_deref(),
                product_id.as_deref(),
                expires_at.as_deref(),
                count,
                &batch_no,
            )
            .await
        }
        CouponsAction::List { account_id } => list(ctx, &account_id).await,
    }
}

/// POST /accounts/{id}/coupons 发放优惠券（幂等键 = 发放批次号）
#[allow(clippy::too_many_arguments)]
async fn issue(
    ctx: &Ctx,
    account_id: &str,
    kind: &str,
    rate: Option<f64>,
    threshold: Option<&str>,
    amount: Option<&str>,
    scope: Option<&str>,
    product_id: Option<&str>,
    expires_at: Option<&str>,
    count: i32,
    batch_no: &str,
) -> Result<(), CliError> {
    if batch_no.trim().is_empty() {
        return Err(CliError::Usage(
            "发放批次号（--batch-no）必填，作为幂等键".to_string(),
        ));
    }
    if count <= 0 {
        return Err(CliError::Usage("发放张数 --count 必须大于 0".to_string()));
    }
    let kind = kind.to_lowercase();
    let (kind, rate, threshold_cents, amount_cents) = match kind.as_str() {
        "rate" | "discount" => {
            let rate =
                rate.ok_or_else(|| CliError::Usage("折扣券需要 --rate（如 0.9）".to_string()))?;
            if !(0.0 < rate && rate < 1.0) {
                return Err(CliError::Usage(
                    "折扣率应在 0 到 1 之间（如 9 折 = 0.9）".to_string(),
                ));
            }
            ("discount".to_string(), Some((rate * 100.0).round() as i64), None, None)
        }
        "threshold" | "full_reduction" => {
            let threshold = money::parse_yuan_to_cents(threshold.ok_or_else(|| {
                CliError::Usage("满减券需要 --threshold（门槛，元）".to_string())
            })?)
            .map_err(CliError::Usage)?;
            let amount =
                money::parse_yuan_to_cents(amount.ok_or_else(|| {
                    CliError::Usage("满减券需要 --amount（减额，元）".to_string())
                })?)
                .map_err(CliError::Usage)?;
            if amount <= 0 || amount >= threshold {
                return Err(CliError::Usage("满减券要求 0 < 减额 < 门槛".to_string()));
            }
            ("full_reduction".to_string(), None, Some(threshold), Some(amount))
        }
        other => {
            return Err(CliError::Usage(format!(
                "券类型非法：{other}（支持 rate / threshold）"
            )))
        }
    };
    let expires_at = normalize_expires(expires_at)?;
    let result = ctx
        .client
        .issue_coupon(
            account_id,
            &IssueCouponRequest {
                kind,
                rate,
                threshold: threshold_cents.map(Money::cny),
                amount: amount_cents.map(Money::cny),
                scope: scope.unwrap_or("all").to_string(),
                product_id: product_id.map(str::to_string),
                expires_at,
                count,
                batch_no: batch_no.trim().to_string(),
                note: None,
            },
        )
        .await?;
    if ctx.json {
        return output::print_json(&result);
    }
    println!("✔ 优惠券已发放（批次 {}）", result.batch_no);
    println!("账户\t{}", result.account_id);
    println!("张数\t{}", result.count);
    Ok(())
}

fn normalize_expires(raw: Option<&str>) -> Result<Option<String>, CliError> {
    let Some(raw) = raw else {
        return Ok(None);
    };
    if chrono::NaiveDate::parse_from_str(raw, "%Y-%m-%d").is_ok() {
        return Ok(Some(format!("{raw}T23:59:59+08:00")));
    }
    if chrono::DateTime::parse_from_rfc3339(raw).is_ok() {
        return Ok(Some(raw.to_string()));
    }
    Err(CliError::Usage(format!(
        "日期格式非法：{raw}（应为 YYYY-MM-DD 或 RFC3339）"
    )))
}

#[derive(Debug, Clone, Serialize, Tabled)]
struct CouponRow {
    #[tabled(rename = "券 id")]
    id: String,
    #[tabled(rename = "类型")]
    kind: String,
    #[tabled(rename = "参数")]
    params: String,
    #[tabled(rename = "适用范围")]
    scope: String,
    #[tabled(rename = "有效期")]
    expires_at: String,
    #[tabled(rename = "状态")]
    status: String,
}

impl CouponRow {
    fn from_coupon(c: &Coupon, color: bool) -> Self {
        let (kind, params) = match c.kind.as_str() {
            "discount" => (
                "折扣券".to_string(),
                format!("{} 折", c.rate.unwrap_or(0) as f64 / 10.0),
            ),
            "full_reduction" => (
                "满减券".to_string(),
                format!(
                    "满 {} 减 {}",
                    money::format_cents(c.threshold.as_ref().map(|m| m.amount).unwrap_or(0), false),
                    money::format_cents(c.amount.as_ref().map(|m| m.amount).unwrap_or(0), false)
                ),
            ),
            other => (other.to_string(), String::new()),
        };
        CouponRow {
            id: c.id.to_string(),
            kind,
            params,
            scope: c.scope.clone(),
            expires_at: c.expires_at.clone(),
            status: status::status_chip(&c.status, color),
        }
    }
}

/// GET /accounts/{id}/coupons 查询优惠券
async fn list(ctx: &Ctx, account_id: &str) -> Result<(), CliError> {
    let coupons = ctx.client.list_coupons(account_id).await?;
    if ctx.json {
        return output::print_json(&coupons);
    }
    let rows: Vec<CouponRow> = coupons
        .iter()
        .map(|c| CouponRow::from_coupon(c, ctx.color))
        .collect();
    println!("账户 {account_id} 优惠券（{} 张）", rows.len());
    println!("{}", output::table(rows));
    Ok(())
}
