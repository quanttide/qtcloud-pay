use serde::Serialize;
use tabled::Tabled;

use crate::args::{AccountsAction, AccountsArgs};
use crate::commands::Ctx;
use crate::error::CliError;
use crate::models::transaction::Transaction;
use crate::money;
use crate::output;
use crate::status;

pub async fn run(ctx: &Ctx, args: AccountsArgs) -> Result<(), CliError> {
    match args.action {
        AccountsAction::Create { customer_id } => create(ctx, &customer_id).await,
        AccountsAction::Ensure { customer_id } => ensure(ctx, &customer_id).await,
        AccountsAction::Get { account_id } => get(ctx, &account_id).await,
        AccountsAction::ByCustomer { customer_id } => by_customer(ctx, &customer_id).await,
        AccountsAction::Transactions {
            account_id,
            type_,
            limit,
            offset,
        } => transactions(ctx, &account_id, type_.as_deref(), limit, offset).await,
        AccountsAction::Statement { account_id, output } => {
            statement(ctx, &account_id, output.as_deref()).await
        }
    }
}

async fn create(ctx: &Ctx, customer_id: &str) -> Result<(), CliError> {
    let account = ctx.client.create_account(customer_id).await?;
    print_created(ctx, &account, "账户已创建")
}

async fn ensure(ctx: &Ctx, customer_id: &str) -> Result<(), CliError> {
    let account = ctx.client.ensure_account(customer_id).await?;
    print_created(ctx, &account, "账户已就绪")
}

fn print_created(ctx: &Ctx, account: &crate::models::account::Account, title: &str) -> Result<(), CliError> {
    if ctx.json {
        return output::print_json(account);
    }
    println!("✔ {title}");
    print_account(ctx, account);
    Ok(())
}

async fn get(ctx: &Ctx, account_id: &str) -> Result<(), CliError> {
    let account = ctx.client.get_account(account_id).await?;
    if ctx.json {
        return output::print_json(&account);
    }
    print_account(ctx, &account);
    println!("提示\t余额应等于交易求和：qtcloud-pay reconcile {account_id}");
    Ok(())
}

async fn by_customer(ctx: &Ctx, customer_id: &str) -> Result<(), CliError> {
    let account = ctx.client.get_account_by_customer(customer_id).await?;
    if ctx.json {
        return output::print_json(&account);
    }
    print_account(ctx, &account);
    Ok(())
}

fn print_account(ctx: &Ctx, account: &crate::models::account::Account) {
    println!("账户 id\t{}", account.id);
    println!("客户\t{}", account.customer_id);
    println!(
        "余额\t{}",
        money::format_cents_colored(account.balance_cents(), true, ctx.color)
    );
    if !account.created_at.is_empty() {
        println!("创建时间\t{}", account.created_at);
    }
}

#[derive(Debug, Clone, Serialize, Tabled)]
struct TransactionRow {
    #[tabled(rename = "类型")]
    kind: String,
    #[tabled(rename = "金额(分)")]
    amount: String,
    #[tabled(rename = "方向")]
    direction: String,
    #[tabled(rename = "时间")]
    created_at: String,
    #[tabled(rename = "订单")]
    order_id: String,
}

impl From<&Transaction> for TransactionRow {
    fn from(t: &Transaction) -> Self {
        let signed = t.signed_amount_cents();
        TransactionRow {
            kind: status::transaction_kind(&t.kind),
            amount: format!("{:+}", t.amount.amount),
            direction: if signed >= 0 { "+" } else { "-" }.to_string(),
            created_at: t.created_at.clone(),
            order_id: t.order_id.clone().unwrap_or_default(),
        }
    }
}

async fn transactions(
    ctx: &Ctx,
    account_id: &str,
    kind_filter: Option<&str>,
    limit: Option<u32>,
    offset: Option<u32>,
) -> Result<(), CliError> {
    let txns = ctx
        .client
        .list_transactions(account_id, limit, offset)
        .await?;
    let txns: Vec<&Transaction> = match kind_filter {
        Some(kind) => txns
            .iter()
            .filter(|t| t.kind == kind || status::transaction_kind(&t.kind) == kind)
            .collect(),
        None => txns.iter().collect(),
    };
    if ctx.json {
        return output::print_json(&txns);
    }
    let rows: Vec<TransactionRow> = txns.iter().map(|t| TransactionRow::from(*t)).collect();
    println!("账户 {account_id} 交易流水（{} 笔）", rows.len());
    println!("{}", output::table(rows));
    Ok(())
}

async fn statement(ctx: &Ctx, account_id: &str, output_path: Option<&str>) -> Result<(), CliError> {
    let body = ctx.client.statement(account_id).await?;
    match output_path {
        Some(path) => {
            std::fs::write(path, &body)
                .map_err(|e| CliError::Fatal(format!("写入 {path} 失败：{e}")))?;
            if !ctx.quiet {
                println!("✔ 账单已导出：{path}");
            }
        }
        None => print!("{body}"),
    }
    Ok(())
}
