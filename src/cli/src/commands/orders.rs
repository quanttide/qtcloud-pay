use serde::Serialize;
use tabled::Tabled;

use crate::args::{OrdersAction, OrdersArgs};
use crate::commands::Ctx;
use crate::error::CliError;
use crate::models::order::{CreateOrderRequest, Order};
use crate::money::{self, Money};
use crate::output;
use crate::status;

pub async fn run(ctx: &Ctx, args: OrdersArgs) -> Result<(), CliError> {
    match args.action {
        OrdersAction::Create {
            account,
            customer_id,
            product_id,
            scope,
            amount,
            order_no,
        } => {
            create(
                ctx,
                &account,
                &customer_id,
                product_id.as_deref(),
                scope.as_deref(),
                amount.as_deref(),
                &order_no,
            )
            .await
        }
        OrdersAction::Get { order_id } => get(ctx, &order_id).await,
    }
}

#[allow(clippy::too_many_arguments)]
async fn create(
    ctx: &Ctx,
    account: &str,
    customer_id: &str,
    product_id: Option<&str>,
    scope: Option<&str>,
    amount: Option<&str>,
    order_no: &str,
) -> Result<(), CliError> {
    let amount = match amount {
        Some(raw) => {
            let cents = money::parse_yuan_to_cents(raw).map_err(CliError::Usage)?;
            if cents <= 0 {
                return Err(CliError::Usage("订单金额必须大于 0".to_string()));
            }
            Some(Money::cny(cents))
        }
        None => None,
    };
    if amount.is_none() && product_id.is_none() {
        return Err(CliError::Usage(
            "订单金额（--amount）与商品（--product-id）至少填一项".to_string(),
        ));
    }
    if order_no.trim().is_empty() {
        return Err(CliError::Usage(
            "订单号（--order-no）必填，作为幂等键".to_string(),
        ));
    }
    let order = ctx
        .client
        .create_order(&CreateOrderRequest {
            order_id: order_no.trim().to_string(),
            customer_id: customer_id.to_string(),
            account_id: account.to_string(),
            product_id: product_id.map(str::to_string),
            scope: scope.map(str::to_string),
            amount,
        })
        .await?;
    if ctx.json {
        return output::print_json(&order);
    }
    println!("✔ 订单已结算（订单号 {}）", order.id);
    print_order(ctx, &order);
    Ok(())
}

async fn get(ctx: &Ctx, order_id: &str) -> Result<(), CliError> {
    let order = ctx.client.get_order(order_id).await?;
    if ctx.json {
        return output::print_json(&order);
    }
    print_order(ctx, &order);
    Ok(())
}

#[derive(Debug, Clone, Serialize, Tabled)]
struct DetailRow {
    #[tabled(rename = "步骤")]
    step: String,
    #[tabled(rename = "来源")]
    source: String,
    #[tabled(rename = "抵扣")]
    amount: String,
}

fn step_name(step: &str) -> String {
    match step {
        "coupon" => "优惠券".to_string(),
        "voucher" => "代金券".to_string(),
        "balance" => "余额".to_string(),
        other => other.to_string(),
    }
}

fn print_order(ctx: &Ctx, order: &Order) {
    println!("订单\t{}", order.id);
    println!("客户\t{}", order.customer_id);
    println!("账户\t{}", order.account_id);
    if let Some(product) = &order.product_id {
        println!("商品\t{product}");
    }
    if let Some(scope) = &order.scope {
        println!("范围\t{scope}");
    }
    println!("金额\t{}", money::format_cents(order.amount.amount, false));
    println!("状态\t{}", status::status_chip(&order.status, ctx.color));
    let rows: Vec<DetailRow> = order
        .settle_detail
        .iter()
        .map(|d| DetailRow {
            step: step_name(&d.kind),
            source: d.ref_id.to_string(),
            amount: money::format_cents_colored(d.amount.amount, true, ctx.color),
        })
        .collect();
    println!("抵扣明细（{} 项）", rows.len());
    println!("{}", output::table(rows));
}
