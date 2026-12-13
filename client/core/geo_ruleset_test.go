package core

import (
	"os"
	"path/filepath"
	"strings"
	"testing"

	"github.com/metacubex/mihomo/common/orderedmap"
	"github.com/metacubex/mihomo/config"
	"github.com/metacubex/mihomo/constant"
)

func TestConvertGeoRulesToMirrorRuleSets(t *testing.T) {
	raw := config.DefaultRawConfig()
	raw.Rule = []string{
		"GEOSITE,CN,DIRECT",
		"GEOIP,CN,DIRECT,no-resolve",
		"GEOSITE,geolocation-!cn,PROXY",
		"SRC-GEOIP,CN,DIRECT",
		"AND,((GEOSITE,google),(NETWORK,UDP)),PROXY",
		"DOMAIN-SUFFIX,example.com,DIRECT",
		"MATCH,PROXY",
	}
	raw.DNS.NameServerPolicy = orderedmap.New[string, any]()
	raw.DNS.NameServerPolicy.Set("geosite:cn", "https://doh.pub/dns-query")
	raw.DNS.FallbackFilter.GeoIP = true

	if !convertGeoRules(raw) {
		t.Fatal("convertedCnDirect = false, want true")
	}
	want := []string{
		"RULE-SET,bh-geosite-cn,DIRECT",
		"RULE-SET,bh-geoip-cn,DIRECT,no-resolve",
		"RULE-SET,bh-geosite-geolocation-not-cn,PROXY",
		"AND,((RULE-SET,bh-geosite-google),(NETWORK,UDP)),PROXY",
		"DOMAIN-SUFFIX,example.com,DIRECT",
		"MATCH,PROXY",
	}
	if strings.Join(raw.Rule, "\n") != strings.Join(want, "\n") {
		t.Fatalf("rules = %v, want %v", raw.Rule, want)
	}
	provider := raw.RuleProvider["bh-geosite-cn"]
	if provider["url"] != "https://aaa.getbesthubs.com/ruleset/geo/geosite/cn.mrs" ||
		provider["behavior"] != "domain" || provider["format"] != "mrs" ||
		provider["interval"] != 172800 {
		t.Fatalf("geosite-cn provider = %v", provider)
	}
	if raw.RuleProvider["bh-geoip-cn"]["behavior"] != "ipcidr" {
		t.Fatalf("geoip-cn provider = %v", raw.RuleProvider["bh-geoip-cn"])
	}
	if _, ok := raw.DNS.NameServerPolicy.Get("rule-set:bh-geosite-cn"); !ok {
		t.Fatal("nameserver-policy geosite: key not converted to rule-set:")
	}
	if raw.DNS.FallbackFilter.GeoIP {
		t.Fatal("fallback-filter geoip stayed on")
	}
}

func TestGuardGeoRulesConvertsAndKeepsCnFallbackUntilCached(t *testing.T) {
	home := t.TempDir()
	previous := constant.Path.HomeDir()
	constant.SetHomeDir(home)
	t.Cleanup(func() { constant.SetHomeDir(previous) })

	raw := config.DefaultRawConfig()
	raw.Rule = []string{"GEOSITE,CN,DIRECT", "MATCH,PROXY"}
	raw.RuleProvider = map[string]map[string]any{
		"remote": {"type": "http", "url": "https://example.com/rules.yaml"},
	}
	raw.ProxyProvider = map[string]map[string]any{
		"nodes": {"type": "http", "url": "https://example.com/nodes.yaml"},
	}
	guardGeoRulesMode(raw, true)
	want := []string{
		"RULE-SET,bh-geosite-cn,DIRECT",
		"DOMAIN-SUFFIX,cn,DIRECT",
		"MATCH,PROXY",
	}
	if strings.Join(raw.Rule, "\n") != strings.Join(want, "\n") {
		t.Fatalf("uncached rules = %v, want %v", raw.Rule, want)
	}
	if _, ok := raw.RuleProvider["remote"]; !ok {
		t.Fatal("http rule provider dropped; rule sets need it")
	}
	if _, ok := raw.ProxyProvider["nodes"]; ok {
		t.Fatal("http proxy provider kept on iOS")
	}

	dir := filepath.Join(home, "ruleset")
	if err := os.MkdirAll(dir, 0o755); err != nil {
		t.Fatal(err)
	}
	if err := os.WriteFile(filepath.Join(dir, "geosite-cn.mrs"), []byte("x"), 0o644); err != nil {
		t.Fatal(err)
	}
	raw.Rule = []string{"GEOSITE,CN,DIRECT", "MATCH,PROXY"}
	guardGeoRulesMode(raw, true)
	if len(raw.Rule) != 2 || raw.Rule[0] != "RULE-SET,bh-geosite-cn,DIRECT" {
		t.Fatalf("cached rules = %v, want no .cn fallback", raw.Rule)
	}
}
