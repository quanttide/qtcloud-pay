use std::sync::Mutex;
use std::time::{Duration, Instant};

use serde::Deserialize;

use crate::api::ApiError;

const DEFAULT_AUTH_BASE: &str = "https://api.quanttide.com/qtcloud-auth";

#[derive(Debug, Clone)]
pub struct AuthConfig {
    pub token: Option<String>,
    pub admin_token: Option<String>,
    pub client_id: Option<String>,
    pub client_secret: Option<String>,
    pub auth_base_url: String,
    pub scope: Option<String>,
}

impl AuthConfig {
    pub fn from_env(token_flag: Option<&str>) -> Self {
        let token = token_flag
            .map(str::to_string)
            .filter(|s| !s.trim().is_empty())
            .or_else(|| env_nonempty("QTCLOUD_PAY_TOKEN"));
        let admin_token = env_nonempty("QTCLOUD_PAY_ADMIN_TOKEN");
        let client_id = env_nonempty("QTCLOUD_AUTH_CLIENT_ID");
        let client_secret = env_nonempty("QTCLOUD_AUTH_CLIENT_SECRET");
        let auth_base_url = env_nonempty("QTCLOUD_AUTH_BASE_URL")
            .unwrap_or_else(|| DEFAULT_AUTH_BASE.to_string());
        let scope = env_nonempty("QTCLOUD_AUTH_SCOPE");
        Self { token, admin_token, client_id, client_secret, auth_base_url, scope }
    }
}

fn env_nonempty(key: &str) -> Option<String> {
    std::env::var(key).ok().map(|v| v.trim().to_string()).filter(|v| !v.is_empty())
}

#[derive(Debug, Clone)]
struct CachedToken {
    token: String,
    expires_at: Instant,
}

/// 请求认证：用户 token 优先；否则服务账号 client_credentials（缓存 + 过期刷新）。
pub struct TokenSource {
    config: AuthConfig,
    cache: Mutex<Option<CachedToken>>,
}

impl TokenSource {
    pub fn new(config: AuthConfig) -> Self {
        Self { config, cache: Mutex::new(None) }
    }

    pub fn admin_token(&self) -> Option<&str> {
        self.config.admin_token.as_deref()
    }

    pub fn can_refresh(&self) -> bool {
        self.config.token.is_none()
            && self.config.client_id.is_some()
            && self.config.client_secret.is_some()
    }

    pub fn invalidate(&self) {
        if let Ok(mut cache) = self.cache.lock() {
            *cache = None;
        }
    }

    pub async fn bearer(
        &self,
        http: &reqwest::Client,
        force_refresh: bool,
    ) -> Result<Option<String>, ApiError> {
        if let Some(token) = &self.config.token {
            return Ok(Some(token.clone()));
        }
        if !self.can_refresh() {
            return Ok(None);
        }
        if !force_refresh {
            if let Ok(cache) = self.cache.lock() {
                if let Some(cached) = cache.as_ref() {
                    if Instant::now() < cached.expires_at {
                        return Ok(Some(cached.token.clone()));
                    }
                }
            }
        }
        let token = self.fetch_service_token(http).await?;
        if let Ok(mut cache) = self.cache.lock() {
            *cache = Some(token.clone());
        }
        Ok(Some(token.token))
    }

    async fn fetch_service_token(&self, http: &reqwest::Client) -> Result<CachedToken, ApiError> {
        let client_id = self
            .config
            .client_id
            .as_deref()
            .ok_or_else(|| ApiError::Auth("缺少 QTCLOUD_AUTH_CLIENT_ID".to_string()))?;
        let client_secret = self
            .config
            .client_secret
            .as_deref()
            .ok_or_else(|| ApiError::Auth("缺少 QTCLOUD_AUTH_CLIENT_SECRET".to_string()))?;
        let url = format!(
            "{}/oauth/token",
            self.config.auth_base_url.trim_end_matches('/')
        );
        let mut form: Vec<(&str, &str)> = vec![
            ("grant_type", "client_credentials"),
            ("client_id", client_id),
            ("client_secret", client_secret),
        ];
        if let Some(scope) = self.config.scope.as_deref() {
            form.push(("scope", scope));
        }
        let resp = http.post(url).form(&form).send().await?;
        let status = resp.status();
        let text = resp.text().await?;
        if !status.is_success() {
            return Err(ApiError::Auth(format!("换取服务 token 失败（HTTP {status}）：{text}")));
        }
        #[derive(Deserialize)]
        struct TokenResponse {
            access_token: String,
            #[serde(default)]
            expires_in: Option<u64>,
        }
        let body: TokenResponse = serde_json::from_str(&text).map_err(ApiError::Decode)?;
        if body.access_token.is_empty() {
            return Err(ApiError::Auth("身份云返回空 access_token".to_string()));
        }
        let ttl = body.expires_in.unwrap_or(300).saturating_sub(30).max(1);
        Ok(CachedToken {
            token: body.access_token,
            expires_at: Instant::now() + Duration::from_secs(ttl),
        })
    }
}
