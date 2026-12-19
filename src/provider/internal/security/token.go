package security

import (
	"context"
	"errors"
	"strings"
	"time"

	"github.com/quanttide/quanttide-auth-toolkit/packages/go/pkg/servicetoken"
	"github.com/quanttide/quanttide-auth-toolkit/packages/go/pkg/tokenverify"
)

var (
	ErrMissingSecretKey = errors.New("SECRET_KEY is required")
	ErrInvalidToken     = errors.New("invalid token")
	ErrExpiredToken     = errors.New("expired token")
)

const (
	defaultServiceIssuer   = "https://api.quanttide.com/qtcloud-auth"
	defaultServiceAudience = "qtcloud-pay"
)

type Claims struct {
	Subject  string
	Issuer   string
	Audience string
	Expiry   time.Time
	Roles    []string
	Scopes   []string
}

// HasScope 判断令牌是否包含指定 scope。
func (c *Claims) HasScope(scope string) bool {
	if c == nil {
		return false
	}
	for _, s := range c.Scopes {
		if s == scope {
			return true
		}
	}
	return false
}

type TokenVerifier struct {
	verifier        *tokenverify.Verifier
	signer          *servicetoken.Signer
	authIssuer      string
	authAudience    string
	serviceIssuer   string
	serviceAudience string
}

func NewTokenVerifier(secretKey, authPublicJWK, authPublicPEM, issuer, audience, serviceIssuer, serviceAudience string) (*TokenVerifier, error) {
	secretKey = strings.TrimSpace(secretKey)
	if secretKey == "" {
		return nil, ErrMissingSecretKey
	}
	serviceIssuer = strings.TrimSpace(serviceIssuer)
	if serviceIssuer == "" {
		serviceIssuer = defaultServiceIssuer
	}
	serviceAudience = strings.TrimSpace(serviceAudience)
	if serviceAudience == "" {
		serviceAudience = defaultServiceAudience
	}
	// issuer / audience 按用户 token 与服务 token 分别校验，不能放进全局配置：
	// 用户 access_token 的 aud 是 qtcloud-auth，服务 token 的 aud 是资源服务。
	verifier, err := tokenverify.New(tokenverify.Config{
		HMACSecret:      secretKey,
		StaticPublicJWK: authPublicJWK,
		StaticPublicPEM: authPublicPEM,
	})
	if err != nil {
		return nil, err
	}
	return &TokenVerifier{
		verifier:        verifier,
		signer:          servicetoken.NewSigner(secretKey, "qtcloud-pay", "qtcloud-pay"),
		authIssuer:      strings.TrimSpace(issuer),
		authAudience:    strings.TrimSpace(audience),
		serviceIssuer:   serviceIssuer,
		serviceAudience: serviceAudience,
	}, nil
}

func (v *TokenVerifier) SignServiceToken(subject string, ttl time.Duration) (string, error) {
	token, err := v.signer.Sign(subject, ttl)
	if err != nil {
		return "", ErrInvalidToken
	}
	return token, nil
}

func (v *TokenVerifier) Verify(raw string) (*Claims, error) {
	return v.verify(context.Background(), raw)
}

// VerifyWithContext 暴露给新接入代码使用，旧调用方仍可使用 Verify。
func (v *TokenVerifier) VerifyWithContext(ctx context.Context, raw string) (*Claims, error) {
	return v.verify(ctx, raw)
}

func (v *TokenVerifier) verify(ctx context.Context, raw string) (*Claims, error) {
	if ctx == nil {
		ctx = context.Background()
	}
	claims, err := v.verifier.Verify(ctx, raw)
	if err != nil {
		if errors.Is(err, tokenverify.ErrExpiredToken) {
			return nil, ErrExpiredToken
		}
		return nil, ErrInvalidToken
	}
	scopes := tokenScopes(claims.Raw)
	if hasString(scopes, ScopePayProvider) {
		if claims.Issuer != v.serviceIssuer || !hasString(claims.Audience, v.serviceAudience) {
			return nil, ErrInvalidToken
		}
	} else {
		if v.authIssuer != "" && claims.Issuer != v.authIssuer {
			return nil, ErrInvalidToken
		}
		if v.authAudience != "" && !hasString(claims.Audience, v.authAudience) {
			return nil, ErrInvalidToken
		}
	}
	audience := ""
	if len(claims.Audience) > 0 {
		audience = claims.Audience[0]
	}
	return &Claims{
		Subject:  claims.Subject,
		Issuer:   claims.Issuer,
		Audience: audience,
		Expiry:   claims.ExpiresAt,
		Roles:    claims.Roles,
		Scopes:   scopes,
	}, nil
}

func tokenScopes(raw map[string]any) []string {
	if raw == nil {
		return nil
	}
	switch v := raw["scope"].(type) {
	case string:
		return strings.Fields(v)
	case []string:
		return append([]string(nil), v...)
	case []any:
		out := make([]string, 0, len(v))
		for _, item := range v {
			if s, ok := item.(string); ok {
				out = append(out, strings.Fields(s)...)
			}
		}
		return out
	default:
		return nil
	}
}

func hasString(values []string, want string) bool {
	for _, value := range values {
		if value == want {
			return true
		}
	}
	return false
}
