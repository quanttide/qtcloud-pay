use clap::{Args, Parser, Subcommand};
use clap_complete::Shell;

/// 量潮支付账本核心命令行工作台（qtcloud-pay CLI）。
///
/// 设计文档：data/roadmap/platform/cli.md。CLI 只做展示与参数组装，账务逻辑（结算、幂等、状态机）全在服务端。
#[derive(Debug, Parser)]
#[command(name = "qtcloud-pay", version)]
pub struct Cli {
    #[command(flatten)]
    pub global: GlobalArgs,

    #[command(subcommand)]
    pub command: Command,
}

#[derive(Debug, Clone, Args)]
pub struct GlobalArgs {
    /// 账本核心 API 地址（优先级：参数 > QTCLOUD_PAY_API_BASE > QTPAY_SERVER_URL > config.toml）
    #[arg(long, global = true)]
    pub server: Option<String>,

    /// 用户访问令牌（JWT；也可用 QTCLOUD_PAY_TOKEN）
    #[arg(long, global = true)]
    pub token: Option<String>,

    /// JSON 输出（金额保持整数分，供脚本消费）
    #[arg(long, global = true)]
    pub json: bool,

    /// 只输出结果与错误
    #[arg(long, global = true)]
    pub quiet: bool,

    /// 禁用 ANSI 着色（非 TTY 自动禁用）
    #[arg(long, global = true)]
    pub no_color: bool,
}

#[derive(Debug, Subcommand)]
pub enum Command {
    /// 总览：服务端地址、里程碑状态与今日待办
    Status,

    /// 账户与余额
    Accounts(AccountsArgs),

    /// 充值登记（对公打款入账）
    Recharges(RechargesArgs),

    /// 优惠券发放与查询
    Coupons(CouponsArgs),

    /// 代金券发放与查询
    Vouchers(VouchersArgs),

    /// 订单结算与查询
    Orders(OrdersArgs),

    /// 商品目录（课堂/数据/云服务权威定价）
    Products(ProductsArgs),

    /// 支付渠道：发起支付 / 查询 / 退款
    Pay(PayArgs),

    /// 对账：余额校验、一致性检查与银行流水比对
    Reconcile(ReconcileArgs),

    /// 参数配置（计费抵扣顺序）
    Config(ConfigArgs),

    /// 里程碑验收
    Milestone(MilestoneArgs),

    /// 生成 shell 补全
    Completions(CompletionsArgs),
}

#[derive(Debug, Args)]
pub struct AccountsArgs {
    #[command(subcommand)]
    pub action: AccountsAction,
}

#[derive(Debug, Subcommand)]
pub enum AccountsAction {
    /// 创建账户（按 customer_id）
    Create {
        /// 客户 id（身份云 sub）
        #[arg(long)]
        customer_id: String,
    },
    /// 按 customer_id 幂等查建账户（POST /customers/{id}/account）
    Ensure {
        /// 客户 id（身份云 sub）
        #[arg(long)]
        customer_id: String,
    },
    /// 查询账户与余额
    Get { account_id: String },
    /// 按 customer_id 查询账户
    ByCustomer {
        #[arg(long)]
        customer_id: String,
    },
    /// 查询交易流水
    Transactions {
        account_id: String,
        /// 交易类型过滤：recharge/consume/issue/redeem（或 充值/消费/发券/核销）
        #[arg(long = "type")]
        type_: Option<String>,
        /// 返回条数
        #[arg(long)]
        limit: Option<u32>,
        /// 偏移
        #[arg(long)]
        offset: Option<u32>,
    },
    /// 导出账单（CSV）
    Statement {
        account_id: String,
        /// 输出文件路径（缺省输出到 stdout）
        #[arg(short, long)]
        output: Option<String>,
    },
}

#[derive(Debug, Args)]
pub struct RechargesArgs {
    #[command(subcommand)]
    pub action: RechargesAction,
}

#[derive(Debug, Subcommand)]
pub enum RechargesAction {
    /// 充值登记（对公打款入账）
    Create {
        account_id: String,
        /// 金额（元，如 100.00，转整数分提交）
        #[arg(long)]
        amount: String,
        /// 打款凭证号（幂等键，必填）
        #[arg(long)]
        receipt_no: String,
    },
}

#[derive(Debug, Args)]
pub struct CouponsArgs {
    #[command(subcommand)]
    pub action: CouponsAction,
}

#[derive(Debug, Subcommand)]
pub enum CouponsAction {
    /// 发放优惠券（幂等键 = 发放批次号）
    Issue {
        account_id: String,
        /// 类型：rate 折扣券 / threshold 满减券
        #[arg(long)]
        kind: String,
        /// 折扣率（rate 时必填，如 0.9 = 9 折）
        #[arg(long)]
        rate: Option<f64>,
        /// 满减门槛（元，threshold 时必填）
        #[arg(long)]
        threshold: Option<String>,
        /// 满减金额（元，threshold 时必填）
        #[arg(long)]
        amount: Option<String>,
        /// 适用范围：all / cloud / course / data / product
        #[arg(long)]
        scope: Option<String>,
        /// 指定商品 id（scope=product 时）
        #[arg(long)]
        product_id: Option<String>,
        /// 有效期（YYYY-MM-DD 或 RFC3339）
        #[arg(long)]
        expires_at: Option<String>,
        /// 发放张数（默认 1）
        #[arg(long, default_value_t = 1)]
        count: i32,
        /// 发放批次号（幂等键，必填）
        #[arg(long)]
        batch_no: String,
    },
    /// 查询优惠券
    List { account_id: String },
}

#[derive(Debug, Args)]
pub struct VouchersArgs {
    #[command(subcommand)]
    pub action: VouchersAction,
}

#[allow(clippy::large_enum_variant)]
#[derive(Debug, Subcommand)]
pub enum VouchersAction {
    /// 发放代金券（幂等键 = 发放批次号）
    Issue {
        account_id: String,
        /// 面值（元）
        #[arg(long)]
        amount: String,
        /// 适用范围：all / cloud / course / data / product
        #[arg(long)]
        scope: Option<String>,
        /// 指定商品 id（scope=product 时）
        #[arg(long)]
        product_id: Option<String>,
        /// 有效期（YYYY-MM-DD 或 RFC3339）
        #[arg(long)]
        expires_at: Option<String>,
        /// 发放张数（默认 1）
        #[arg(long, default_value_t = 1)]
        count: i32,
        /// 发放批次号（幂等键，必填）
        #[arg(long)]
        batch_no: String,
        /// 发放渠道（如 classroom-practice）
        #[arg(long)]
        channel: Option<String>,
        /// 奖励类型（如 first_completion / output_assessment）
        #[arg(long)]
        bonus_type: Option<String>,
        /// 业务来源引用（如任务交付单号）
        #[arg(long)]
        source_ref: Option<String>,
        /// 备注
        #[arg(long)]
        note: Option<String>,
    },
    /// 查询代金券
    List { account_id: String },
}

#[derive(Debug, Args)]
pub struct OrdersArgs {
    #[command(subcommand)]
    pub action: OrdersAction,
}

#[derive(Debug, Subcommand)]
pub enum OrdersAction {
    /// 下单并结算（幂等键 = 订单号）
    Create {
        /// 账户 id
        #[arg(long)]
        account: String,
        /// 客户 id（customer_id）
        #[arg(long, default_value = "")]
        customer_id: String,
        /// 商品 id
        #[arg(long)]
        product_id: Option<String>,
        /// 业务范围（传 product_id 时可省略，由服务端按商品定价）
        #[arg(long)]
        scope: Option<String>,
        /// 订单金额（元；传 product_id 时可省略，服务端按商品定价）
        #[arg(long)]
        amount: Option<String>,
        /// 订单号（幂等键，必填）
        #[arg(long)]
        order_no: String,
    },
    /// 查询订单与结算明细
    Get { order_id: String },
}

#[derive(Debug, Args)]
pub struct ProductsArgs {
    #[command(subcommand)]
    pub action: ProductsAction,
}

#[derive(Debug, Subcommand)]
pub enum ProductsAction {
    /// 列出商品目录
    List,
    /// 查询商品
    Get { product_id: String },
    /// 幂等录入或更新商品（PUT /products/{id}）
    Put {
        product_id: String,
        /// 商品名称
        #[arg(long, default_value = "")]
        name: String,
        /// 业务范围：course / data / cloud
        #[arg(long)]
        scope: String,
        /// 价格（元）
        #[arg(long)]
        amount: String,
        /// 停用该商品
        #[arg(long, default_value_t = false)]
        inactive: bool,
    },
}

#[derive(Debug, Args)]
pub struct PayArgs {
    #[command(subcommand)]
    pub action: PayAction,
}

#[derive(Debug, Subcommand)]
pub enum PayAction {
    /// 发起支付（POST /pay，金额单位为元）
    Create {
        /// 商户订单号
        #[arg(long)]
        order_id: String,
        /// 金额（元）
        #[arg(long)]
        amount: String,
        /// 商品标题
        #[arg(long)]
        subject: Option<String>,
    },
    /// 查询支付状态（GET /query/{order_id}）
    Query { order_id: String },
    /// 渠道退款（POST /refund，金额单位为元）
    Refund {
        #[arg(long)]
        order_id: String,
        /// 退款金额（元）
        #[arg(long)]
        refund_amount: String,
        #[arg(long)]
        reason: Option<String>,
    },
}

#[derive(Debug, Args)]
pub struct ReconcileArgs {
    /// 待校验账户 id（可多个；--consistency 时可留空）
    pub accounts: Vec<String>,

    /// 银行流水 CSV（对公打款核对，默认列 date/amount/remark）
    #[arg(long)]
    pub bank: Option<String>,

    /// 银行流水列名映射，如 date=交易日期,amount=金额,remark=备注
    #[arg(long)]
    pub bank_cols: Option<String>,

    /// 只执行全账本一致性检查（GET /reconcile/consistency）
    #[arg(long)]
    pub consistency: bool,
}

#[derive(Debug, Args)]
pub struct ConfigArgs {
    #[command(subcommand)]
    pub action: ConfigAction,
}

#[derive(Debug, Subcommand)]
pub enum ConfigAction {
    /// 计费抵扣顺序（BillingRule.priority）
    #[command(subcommand)]
    BillingRule(BillingRuleAction),
}

#[derive(Debug, Subcommand)]
pub enum BillingRuleAction {
    /// 展示默认抵扣顺序
    Show,
    /// 设置抵扣顺序（预留：服务端参数 API 就绪后启用）
    Set {
        /// 优先级，如 coupon:voucher:balance
        #[arg(long)]
        priority: String,
    },
}

#[derive(Debug, Args)]
pub struct MilestoneArgs {
    #[command(subcommand)]
    pub action: MilestoneAction,
}

#[derive(Debug, Subcommand)]
pub enum MilestoneAction {
    /// 里程碑列表（本地验收登记）
    List,
    /// 验收打勾并记录日期（写入 ~/.config/qtcloud-pay/state.toml）
    Check {
        milestone: String,
        /// 验收结论备注
        #[arg(long)]
        note: Option<String>,
    },
    /// 自动执行验收（当前支持 M1）
    Verify { milestone: String },
}

#[derive(Debug, Args)]
pub struct CompletionsArgs {
    /// shell 类型
    #[arg(value_enum)]
    pub shell: Shell,
}
