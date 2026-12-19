use crate::args::{PayAction, PayArgs};
use crate::commands::Ctx;
use crate::error::CliError;
use crate::output;

pub async fn run(ctx: &Ctx, args: PayArgs) -> Result<(), CliError> {
    match args.action {
        PayAction::Create {
            order_id,
            amount,
            subject,
        } => {
            let amount: f64 = amount
                .trim()
                .parse()
                .map_err(|_| CliError::Usage(format!("金额格式非法：{amount}（单位元）")))?;
            if amount <= 0.0 {
                return Err(CliError::Usage("支付金额必须大于 0".to_string()));
            }
            if order_id.trim().is_empty() {
                return Err(CliError::Usage("--order-id 必填".to_string()));
            }
            let value = ctx
                .client
                .channel_pay(order_id.trim(), amount, subject.as_deref())
                .await?;
            print_value(ctx, &value)
        }
        PayAction::Query { order_id } => {
            let value = ctx.client.channel_query(&order_id).await?;
            print_value(ctx, &value)
        }
        PayAction::Refund {
            order_id,
            refund_amount,
            reason,
        } => {
            let amount: f64 = refund_amount
                .trim()
                .parse()
                .map_err(|_| CliError::Usage(format!("退款金额格式非法：{refund_amount}（单位元）")))?;
            if amount <= 0.0 {
                return Err(CliError::Usage("退款金额必须大于 0".to_string()));
            }
            let value = ctx
                .client
                .channel_refund(&order_id, amount, reason.as_deref())
                .await?;
            print_value(ctx, &value)
        }
    }
}

fn print_value(ctx: &Ctx, value: &serde_json::Value) -> Result<(), CliError> {
    if ctx.json {
        return output::print_json(value);
    }
    println!("{}", serde_json::to_string_pretty(value).unwrap_or_default());
    Ok(())
}
