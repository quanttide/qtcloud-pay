pub mod accounts;
pub mod channel;
pub mod coupons;
pub mod error;
pub mod orders;
pub mod products;
pub mod reconciliation;

pub use error::ApiError;

use serde::de::DeserializeOwned;
use serde::Deserialize;
use serde_json::Value;

use crate::auth::TokenSource;

pub struct Client {
    pub(crate) http: reqwest::Client,
    pub(crate) base_url: String,
    pub(crate) auth: TokenSource,
}

impl Client {
    pub fn new(base_url: String, auth: crate::auth::AuthConfig) -> Result<Client, ApiError> {
        let http = reqwest::Client::builder()
            .timeout(std::time::Duration::from_secs(30))
            .build()?;
        Ok(Client {
            http,
            base_url,
            auth: TokenSource::new(auth),
        })
    }

    pub(crate) fn url(&self, path: &str) -> String {
        format!("{}{}", self.base_url, path)
    }

    async fn request(
        &self,
        method: reqwest::Method,
        path: &str,
        query: Option<&[(&str, String)]>,
        body: Option<&Value>,
    ) -> Result<reqwest::Response, ApiError> {
        let mut last_401 = false;
        for attempt in 0..2 {
            let token = self.auth.bearer(&self.http, attempt > 0).await?;
            let mut req = self.http.request(method.clone(), self.url(path));
            if let Some(token) = token {
                req = req.bearer_auth(token);
            }
            if let Some(admin) = self.auth.admin_token() {
                req = req.header("X-Admin-Token", admin);
            }
            if let Some(query) = query {
                req = req.query(query);
            }
            if let Some(body) = body {
                req = req.json(body);
            }
            let resp = req.send().await?;
            if resp.status() == reqwest::StatusCode::UNAUTHORIZED
                && attempt == 0
                && self.auth.can_refresh()
            {
                last_401 = true;
                self.auth.invalidate();
                continue;
            }
            return Ok(resp);
        }
        let _ = last_401;
        Err(ApiError::Auth(
            "服务 token 刷新后仍被拒绝（401）".to_string(),
        ))
    }

    pub(crate) async fn get<T: DeserializeOwned>(
        &self,
        path: &str,
        query: Option<&[(&str, String)]>,
    ) -> Result<T, ApiError> {
        let resp = self
            .request(reqwest::Method::GET, path, query, None)
            .await?;
        parse(resp).await
    }

    pub(crate) async fn get_text(&self, path: &str) -> Result<String, ApiError> {
        let resp = self.request(reqwest::Method::GET, path, None, None).await?;
        let status = resp.status();
        let body = resp.text().await?;
        if !status.is_success() {
            return Err(map_error_body(status, &body));
        }
        Ok(body)
    }

    pub(crate) async fn put<T: DeserializeOwned, B: serde::Serialize>(
        &self,
        path: &str,
        body: &B,
    ) -> Result<T, ApiError> {
        let value = serde_json::to_value(body).map_err(ApiError::Decode)?;
        let resp = self
            .request(reqwest::Method::PUT, path, None, Some(&value))
            .await?;
        parse(resp).await
    }

    pub(crate) async fn post<T: DeserializeOwned, B: serde::Serialize>(
        &self,
        path: &str,
        body: &B,
    ) -> Result<T, ApiError> {
        let value = serde_json::to_value(body).map_err(ApiError::Decode)?;
        let resp = self
            .request(reqwest::Method::POST, path, None, Some(&value))
            .await?;
        parse(resp).await
    }

    pub(crate) async fn post_raw_value<B: serde::Serialize>(
        &self,
        path: &str,
        body: &B,
    ) -> Result<Value, ApiError> {
        self.post(path, body).await
    }
}

#[derive(Debug, Deserialize)]
struct ErrorBody {
    code: Option<String>,
    #[serde(default)]
    error: Option<String>,
    message: Option<String>,
}

fn map_error_body(status: reqwest::StatusCode, body: &str) -> ApiError {
    let err: ErrorBody = serde_json::from_str(body).unwrap_or(ErrorBody {
        code: None,
        error: None,
        message: None,
    });
    let code = err.error.or(err.code).unwrap_or_else(|| status.to_string());
    let message = err.message.unwrap_or_else(|| body.to_string());
    if status == reqwest::StatusCode::FORBIDDEN {
        return ApiError::Forbidden {
            status: status.as_u16(),
            message,
        };
    }
    if status.is_client_error() {
        return ApiError::Business { code, message };
    }
    ApiError::Server {
        status: status.as_u16(),
        body: body.to_string(),
    }
}

/// 发送请求并解析响应；4xx 归为业务错误，5xx 归为服务端错误。
pub(crate) async fn parse<T: DeserializeOwned>(resp: reqwest::Response) -> Result<T, ApiError> {
    let status = resp.status();
    let body = resp.text().await?;
    if !status.is_success() {
        return Err(map_error_body(status, &body));
    }
    serde_json::from_str(&body).map_err(ApiError::Decode)
}
