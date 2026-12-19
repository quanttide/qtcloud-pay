use serde::Serialize;
use tabled::Tabled;

use crate::args::{VouchersAction, VouchersArgs};
use crate::commands::Ctx;
use crate::error::CliError;
use crate::models::voucher::IssueVoucherRequest;
use crate::money::{self, Money};
use crate::output;
use crate::status;

pub async fn run(ctx: &Ctx, args: VouchersArgs) -> Result<(), CliError> {
    match args.action {
        VouchersAction::Issue {
            account_id,
            amount,
            scope,
            product_id,
            expires_at,
            count,
            batch_no,
            channel,
            bonus_type,
            source_ref,
            note,
        } => {
            issue(
                ctx,
                &account_id,
                &amount,
                scope.as_deref(),
                product_id.as_deref(),
                expires_at.as_deref(),
                count,
                &batch_no,
                channel.as_deref(),
                bonus_type.as_deref(),
                source_ref.as_deref(),
                note.as_deref(),
            )
            .await
        }
        VouchersAction::List { account_id } => list(ctx, &account_id).await,
    }
}

#[allow(clippy::too_many_arguments)]
async fn issue(
    ctx: &Ctx,
    account_id: &str,
    amount: &str,
    scope: Option<&str>,
    product_id: Option<&str>,
    expires_at: Option<&str>,
    count: i32,
    batch_no: &str,
    channel: Option<&str>,
    bonus_type: Option<&str>,
    source_ref: Option<&str>,
    note: Option<&str>,
) -> Result<(), CliError> {
    if batch_no.trim().is_empty() {
        return Err(CliError::Usage(
            "发放批次号（--batch-no）必填，作为幂等键".to_string(),
        ));
    }
    if count <= 0 {
        return Err(CliError::Usage("发放张数 --count 必须大于 0".to_string()));
    }
    let amount_cents = money::parse_yuan_to_cents(amount).map_err(CliError::Usage)?;
    if amount_cents <= 0 {
        return Err(CliError::Usage("代金券面值必须大于 0".to_string()));
    }
    let expires_at = match expires_at {
        Some(raw) => {
            if chrono::NaiveDate::parse_from_str(raw, "%Y-%m-%d").is_ok() {
                Some(format!("{raw}T23:59:59+08:00"))
            } else if chrono::DateTime::parse_from_rfc3339(raw).is_ok() {
                Some(raw.to_string())
            } else {
                return Err(CliError::Usage(format!(
                    "日期格式非法：{raw}（应为 YYYY-MM-DD 或 RFC3339）"
                )));
            }
        }
        None => None,
    };
    let result = ctx
        .client
        .issue_voucher(
            account_id,
            &IssueVoucherRequest {
                amount: Money::cny(amount_cents),
                scope: scope.unwrap_or("all").to_string(),
                product_id: product_id.map(str::to_string),
                expires_at,
                count,
                batch_no: batch_no.trim().to_string(),
                note: note.map(str::to_string),
                channel: channel.map(str::to_string),
                bonus_type: bonus_type.map(str::to_string),
                source_ref: source_ref.map(str::to_string),
            },
        )
        .await?;
    if ctx.json {
        return output::print_json(&result);
    }
    println!("✔ 代金券已发放（批次 {}）", result.batch_no);
    println!("账户\t{}", result.account_id);
    println!(
        "面值\t{}",
        money::format_cents_colored(amount_cents, true, ctx.color)
    );
    println!("张数\t{}", result.count);
    Ok(())
}

#[derive(Debug, Clone, Serialize, Tabled)]
struct VoucherRow {
    #[tabled(rename = "券 id")]
    id: String,
    #[tabled(rename = "面值")]
    amount: String,
    #[tabled(rename = "适用范围")]
    scope: String,
    #[tabled(rename = "有效期")]
    expires_at: String,
    #[tabled(rename = "状态")]
    status: String,
}

async fn list(ctx: &Ctx, account_id: &str) -> Result<(), CliError> {
    let vouchers = ctx.client.list_vouchers(account_id).await?;
    if ctx.json {
        return output::print_json(&vouchers);
    }
    let rows: Vec<VoucherRow> = vouchers
        .iter()
        .map(|v| VoucherRow {
            id: v.id.to_string(),
            amount: money::format_cents(v.amount.amount, false),
            scope: v.scope.clone(),
            expires_at: v.expires_at.clone(),
            status: status::status_chip(&v.status, ctx.color),
        })
        .collect();
    println!("账户 {account_id} 代金券（{} 张）", rows.len());
    println!("{}", output::table(rows));
    Ok(())
}
