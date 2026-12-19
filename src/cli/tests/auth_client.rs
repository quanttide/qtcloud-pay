use std::io::{Read, Write};
use std::net::TcpListener;
use std::sync::{Arc, Mutex};
use std::thread;

use qtcloud_pay_cli::api::Client;
use qtcloud_pay_cli::auth::AuthConfig;

fn start_mock(responses: Vec<String>, seen: Arc<Mutex<Vec<String>>>) -> String {
    let listener = TcpListener::bind("127.0.0.1:0").unwrap();
    let addr = listener.local_addr().unwrap();
    thread::spawn(move || {
        for body in responses {
            let Ok((mut stream, _)) = listener.accept() else {
                break;
            };
            let mut buf = [0u8; 8192];
            let n = stream.read(&mut buf).unwrap_or(0);
            let req = String::from_utf8_lossy(&buf[..n]).to_string();
            seen.lock().unwrap().push(req);
            let resp = format!(
                "HTTP/1.1 200 OK\r\nContent-Type: application/json\r\nContent-Length: {}\r\nConnection: close\r\n\r\n{}",
                body.len(),
                body
            );
            let _ = stream.write_all(resp.as_bytes());
        }
    });
    format!("http://{addr}")
}

#[tokio::test]
async fn client_credentials_is_exchanged_and_sent_as_bearer() {
    let seen = Arc::new(Mutex::new(Vec::new()));
    let account = r#"{"id":"acc_1","customer_id":"u1","balance":{"amount":100,"currency":"CNY"},"created_at":"2026-12-19T00:00:00Z","updated_at":"2026-12-19T00:00:00Z"}"#;
    let base = start_mock(
        vec![
            r#"{"access_token":"svc-token","expires_in":300}"#.to_string(),
            account.to_string(),
        ],
        seen.clone(),
    );
    let auth = AuthConfig {
        token: None,
        admin_token: None,
        client_id: Some("cid".into()),
        client_secret: Some("csecret".into()),
        auth_base_url: base.clone(),
        scope: Some("pay:provider".into()),
    };
    let client = Client::new(base, auth).unwrap();
    let acc = client.get_account("acc_1").await.unwrap();
    assert_eq!(acc.balance_cents(), 100);

    let seen = seen.lock().unwrap();
    assert_eq!(seen.len(), 2);
    assert!(seen[0].starts_with("POST /oauth/token"));
    assert!(seen[0].contains("grant_type=client_credentials"));
    assert!(seen[1].starts_with("GET /accounts/acc_1"));
    assert!(seen[1].contains("Bearer svc-token"));
}

#[tokio::test]
async fn explicit_user_token_skips_token_exchange() {
    let seen = Arc::new(Mutex::new(Vec::new()));
    let account = r#"{"id":"acc_1","customer_id":"u1","balance":{"amount":1,"currency":"CNY"},"created_at":"","updated_at":""}"#;
    let base = start_mock(vec![account.to_string()], seen.clone());
    let auth = AuthConfig {
        token: Some("user-jwt".into()),
        admin_token: Some("admin-tok".into()),
        client_id: Some("cid".into()),
        client_secret: Some("csecret".into()),
        auth_base_url: base.clone(),
        scope: None,
    };
    let client = Client::new(base, auth).unwrap();
    client.get_account("acc_1").await.unwrap();
    let seen = seen.lock().unwrap();
    assert_eq!(seen.len(), 1);
    assert!(seen[0].contains("Bearer user-jwt"));
    assert!(seen[0].contains("x-admin-token: admin-tok") || seen[0].contains("X-Admin-Token: admin-tok"));
}
