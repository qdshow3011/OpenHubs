package core

import (
	"os"
	"path/filepath"
	"regexp"
	"strings"

	"github.com/metacubex/mihomo/common/orderedmap"
	"github.com/metacubex/mihomo/config"
	"github.com/metacubex/mihomo/constant"
	"github.com/metacubex/mihomo/log"
)

// Geo rules become per-category .mrs rule sets served from the BestHubs
// mirror of MetaCubeX/meta-rules-dat. Building a GEOSITE matcher parses
// the whole GEOSITE.dat, which never finishes inside the iOS packet
// tunnel extension's memory limit; a single-category .mrs loads only
// what the config references, from the local cache when present, and
// the provider's first fetch runs off the parse path.
const (
	ruleSetMirrorBase   = "https://aaa.getbesthubs.com/ruleset"
	ruleSetIntervalSecs = 172800
)

var geoCategoryPattern = regexp.MustCompile(`^[a-z0-9][a-z0-9@!_-]*$`)

// convertGeoRules rewrites GEOSITE/GEOIP rules (including inside
// logical rules and nameserver-policy keys) to RULE-SET rules backed
// by mirror providers. Rules with no .mrs equivalent (SRC-GEOIP,
// IP-ASN) are dropped. It reports whether a geosite-cn direct rule
// was converted, so the caller can keep the .cn suffix fallback until
// the category file is cached.
func convertGeoRules(raw *config.RawConfig) (convertedCnDirect bool) {
	if raw.RuleProvider == nil {
		raw.RuleProvider = map[string]map[string]any{}
	}
	register := func(kind, category string) (string, bool) {
		category = strings.ToLower(strings.TrimSpace(category))
		if !geoCategoryPattern.MatchString(category) {
			return "", false
		}
		name := "bh-" + kind + "-" + strings.NewReplacer("@", "-", "!", "not-").Replace(category)
		if _, exists := raw.RuleProvider[name]; !exists {
			behavior := "domain"
			if kind == "geoip" {
				behavior = "ipcidr"
			}
			raw.RuleProvider[name] = map[string]any{
				"type":     "http",
				"behavior": behavior,
				"format":   "mrs",
				"interval": ruleSetIntervalSecs,
				"path":     "./ruleset/" + kind + "-" + category + ".mrs",
				"url":      ruleSetMirrorBase + "/geo/" + kind + "/" + category + ".mrs",
				"proxy":    "DIRECT",
			}
		}
		return name, true
	}

	convert := func(rules []string) []string {
		kept := make([]string, 0, len(rules))
		for _, rule := range rules {
			converted, keep := convertGeoRule(rule, register)
			if !keep {
				log.Warnln("geo rule dropped, no rule-set equivalent: %s", rule)
				continue
			}
			if converted == "RULE-SET,bh-geosite-cn,DIRECT" {
				convertedCnDirect = true
			}
			kept = append(kept, converted)
		}
		return kept
	}
	raw.Rule = convert(raw.Rule)
	for name, rules := range raw.SubRules {
		raw.SubRules[name] = convert(rules)
	}

	// nameserver-policy geosite: keys become rule-set: keys, which
	// mihomo resolves against the same providers.
	for _, policy := range []*orderedmap.OrderedMap[string, any]{
		raw.DNS.NameServerPolicy,
		raw.DNS.ProxyServerNameserverPolicy,
	} {
		if policy == nil {
			continue
		}
		for pair := policy.Oldest(); pair != nil; {
			next := pair.Next()
			if category, ok := strings.CutPrefix(strings.ToLower(pair.Key), "geosite:"); ok {
				if name, ok := register("geosite", category); ok {
					policy.Set("rule-set:"+name, pair.Value)
				}
				policy.Delete(pair.Key)
			}
			pair = next
		}
	}
	raw.DNS.FallbackFilter.GeoIP = false
	raw.DNS.FallbackFilter.GeoSite = nil
	raw.GeodataMode = false
	raw.GeoAutoUpdate = false
	return convertedCnDirect
}

var logicalGeoPattern = regexp.MustCompile(`(?i)\((GEOSITE|GEOIP),([^),]+)\)`)

func convertGeoRule(rule string, register func(kind, category string) (string, bool)) (string, bool) {
	parts := strings.Split(rule, ",")
	kind := strings.ToUpper(strings.TrimSpace(parts[0]))
	switch kind {
	case "GEOSITE", "GEOIP":
		if len(parts) < 3 {
			return "", false
		}
		name, ok := register(strings.ToLower(kind), parts[1])
		if !ok {
			return "", false
		}
		parts[0], parts[1] = "RULE-SET", name
		return strings.Join(parts, ","), true
	case "SRC-GEOIP", "IP-ASN", "SRC-IP-ASN":
		return "", false
	case "AND", "OR", "NOT":
		failed := false
		converted := logicalGeoPattern.ReplaceAllStringFunc(rule, func(match string) string {
			sub := logicalGeoPattern.FindStringSubmatch(match)
			name, ok := register(strings.ToLower(sub[1]), sub[2])
			if !ok {
				failed = true
				return match
			}
			return "(RULE-SET," + name + ")"
		})
		if failed || strings.Contains(strings.ToUpper(converted), "SRC-GEOIP") ||
			strings.Contains(strings.ToUpper(converted), "IP-ASN") {
			return "", false
		}
		return converted, true
	default:
		return rule, true
	}
}

// ruleSetCached reports whether the category file is already in the
// home directory, so parsing never waits on the network for it.
func ruleSetCached(kind, category string) bool {
	path := filepath.Join(
		constant.Path.HomeDir(), "ruleset", kind+"-"+category+".mrs",
	)
	info, err := os.Stat(path)
	return err == nil && info.Size() > 0
}
