use serde::Serialize;
use tabled::Tabled;

use crate::args::{ProductsAction, ProductsArgs};
use crate::commands::Ctx;
use crate::error::CliError;
use crate::models::product::{Product, UpsertProductRequest};
use crate::money::{self, Money};
use crate::output;

pub async fn run(ctx: &Ctx, args: ProductsArgs) -> Result<(), CliError> {
    match args.action {
        ProductsAction::List => list(ctx).await,
        ProductsAction::Get { product_id } => get(ctx, &product_id).await,
        ProductsAction::Put {
            product_id,
            name,
            scope,
            amount,
            inactive,
        } => put(ctx, &product_id, &name, &scope, &amount, inactive).await,
    }
}

#[derive(Debug, Clone, Serialize, Tabled)]
struct ProductRow {
    #[tabled(rename = "商品 id")]
    id: String,
    #[tabled(rename = "名称")]
    name: String,
    #[tabled(rename = "范围")]
    scope: String,
    #[tabled(rename = "价格")]
    amount: String,
    #[tabled(rename = "状态")]
    active: String,
}

fn row_of(p: &Product) -> ProductRow {
    ProductRow {
        id: p.id.clone(),
        name: p.name.clone(),
        scope: p.scope.clone(),
        amount: money::format_cents(p.amount.amount, false),
        active: if p.active { "启用" } else { "停用" }.to_string(),
    }
}

async fn list(ctx: &Ctx) -> Result<(), CliError> {
    let products = ctx.client.list_products().await?;
    if ctx.json {
        return output::print_json(&products);
    }
    let rows: Vec<ProductRow> = products.iter().map(row_of).collect();
    println!("商品目录（{} 条）", rows.len());
    println!("{}", output::table(rows));
    Ok(())
}

async fn get(ctx: &Ctx, product_id: &str) -> Result<(), CliError> {
    let product = ctx.client.get_product(product_id).await?;
    if ctx.json {
        return output::print_json(&product);
    }
    println!("{}", output::table(vec![row_of(&product)]));
    Ok(())
}

async fn put(
    ctx: &Ctx,
    product_id: &str,
    name: &str,
    scope: &str,
    amount: &str,
    inactive: bool,
) -> Result<(), CliError> {
    if product_id.trim().is_empty() {
        return Err(CliError::Usage("商品 id 必填".to_string()));
    }
    let cents = money::parse_yuan_to_cents(amount).map_err(CliError::Usage)?;
    if cents <= 0 {
        return Err(CliError::Usage("价格必须大于 0".to_string()));
    }
    let req = UpsertProductRequest {
        name: name.to_string(),
        scope: scope.trim().to_string(),
        amount: Money::cny(cents),
        active: if inactive { Some(false) } else { Some(true) },
    };
    let product = ctx.client.upsert_product(product_id.trim(), &req).await?;
    if ctx.json {
        return output::print_json(&product);
    }
    println!("✔ 商品已保存（{}）", product.id);
    println!("{}", output::table(vec![row_of(&product)]));
    Ok(())
}
