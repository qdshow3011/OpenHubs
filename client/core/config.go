package core

import (
	"errors"
	"os"
	"path/filepath"
	"runtime"
	"strings"
	"sync"

	"github.com/metacubex/mihomo/adapter"
	"github.com/metacubex/mihomo/adapter/inbound"
	"github.com/metacubex/mihomo/adapter/provider"
	"github.com/metacubex/mihomo/component/age"
	"github.com/metacubex/mihomo/component/auth"
	"github.com/metacubex/mihomo/component/dialer"
	"github.com/metacubex/mihomo/component/resolver"
	"github.com/metacubex/mihomo/config"
	"github.com/metacubex/mihomo/constant"
	"github.com/metacubex/mihomo/hub"
	"github.com/metacubex/mihomo/hub/route"
	authStore "github.com/metacubex/mihomo/listener/auth"
	LC "github.com/metacubex/mihomo/listener/config"
	"github.com/metacubex/mihomo/log"
	"github.com/metacubex/mihomo/tunnel"
)

var (
	configMu      sync.Mutex
	currentConfig *config.Config

	errConfigNotApplied = errors.New("config is not applied")
	errNotInitialized   = errors.New("not initialized")
)

var setupConfig = applyConfig

func handleSetupConfig(params *SetupParams) error {
	if !isInit.Load() {
		return errNotInitialized
	}
	return setupConfig(params)
}

func handleReadConfig(params PathParams) (*config.RawConfig, error) {
	return readRawConfig(params.Path)
}

func readRawConfig(path string) (*config.RawConfig, error) {
	defer scheduleLoadMemoryRelease()
	buf, err := os.ReadFile(path)
	if err != nil {
		return nil, err
	}
	return unmarshalRawConfig(buf)
}

func handleGetProxyDefinition(params NameParams) (map[string]any, error) {
	name := params.Name
	raw, err := readRawConfig(runningConfigPath())
	if err != nil {
		return nil, err
	}
	if proxy := lookupProxy(name); proxy != nil {
		if pdName := proxy.ProxyInfo().ProviderName; pdName != "" {
			pd, running := tunnel.ProvidersSnapshot()[pdName]
			mapping, declared := raw.ProxyProvider[pdName]
			if !running || !declared {
				return nil, nil
			}
			return provider.ProxyMapping(pd, mapping, name)
		}
	}
	for _, mapping := range raw.Proxy {
		if mapping["name"] == name {
			return mapping, nil
		}
	}
	return nil, nil
}

func handleValidateConfig(params PathParams) *string {
	if _, err := readRawConfig(params.Path); err != nil {
		message := err.Error()
		return &message
	}
	return nil
}

func handleDecryptConfig(params DecryptConfigParams) (string, error) {
	buf, err := os.ReadFile(params.Path)
	if err != nil {
		return "", err
	}
	buf, err = age.DecryptBytes(buf, params.AgeSecretKey)
	if err != nil {
		return "", err
	}
	return string(buf), nil
}

// mihomo writes the NTP time with settimeofday, which Android's app seccomp
// policy answers by killing the process rather than with EPERM, and which the
// iOS sandbox does not permit either.
var systemTimeWritable = runtime.GOOS != "android" && runtime.GOOS != "ios"

func loadConfig(path string) (*config.Config, error) {
	buf, err := os.ReadFile(path)
	if err != nil {
		return nil, err
	}
	raw, err := unmarshalRawConfig(buf)
	if err != nil {
		return nil, err
	}
	guardGeoRules(raw)
	recordSetupStagef(
		"parsing raw config proxies=%d groups=%d rules=%d",
		len(raw.Proxy), len(raw.ProxyGroup), len(raw.Rule),
	)
	cfg, err := config.ParseRawConfig(raw)
	if err != nil {
		return nil, err
	}
	return withPlatformLimits(cfg), nil
}

// On iOS the core runs in the packet tunnel extension. Anything that
// makes config parsing touch the network or build large matchers
// (geo data download, GEOSITE matcher construction, remote provider
// fetch) hangs setup in connecting until the extension is killed, so
// those are stripped before parsing. The MATCH tail rule keeps
// routing working without the geo shortcuts.
func guardGeoRules(raw *config.RawConfig) {
	guardGeoRulesMode(raw, runtime.GOOS == "ios")
}

func guardGeoRulesMode(raw *config.RawConfig, enabled bool) {
	if !enabled {
		return
	}
	// Geo rules are dropped on iOS even when the data files are present:
	// building the GEOSITE,CN succinct matcher parses the whole
	// GEOSITE.dat inside the packet tunnel extension, and with the
	// extension's memory limit the parse never finishes (stage stuck
	// at "parsing config", heap 2MB, tunnel killed in connecting).
	// A .cn suffix rule keeps most domestic traffic direct; the MATCH
	// tail keeps everything else routing through the proxy.
	drop := map[string]bool{
		"GEOSITE": true, "GEOIP": true, "SRC-GEOIP": true,
		"IP-ASN": true, "SRC-IP-ASN": true,
	}
	raw.DNS.FallbackFilter.GeoIP = false
	raw.GeodataMode = false
	raw.GeoAutoUpdate = false
	if raw.DNS.NameServerPolicy != nil {
		for pair := raw.DNS.NameServerPolicy.Oldest(); pair != nil; {
			next := pair.Next()
			if strings.HasPrefix(strings.ToLower(pair.Key), "geosite:") {
				raw.DNS.NameServerPolicy.Delete(pair.Key)
			}
			pair = next
		}
	}
	// Remote providers fetch synchronously while parsing; in the
	// extension that blocks setup on the network. Drop http providers
	// and the rules/groups that reference them.
	removedRuleProviders := map[string]bool{}
	for name, mapping := range raw.RuleProvider {
		if providerType(mapping) == "http" {
			removedRuleProviders[name] = true
			delete(raw.RuleProvider, name)
		}
	}
	removedProxyProviders := map[string]bool{}
	for name, mapping := range raw.ProxyProvider {
		if providerType(mapping) == "http" {
			removedProxyProviders[name] = true
			delete(raw.ProxyProvider, name)
		}
	}
	if len(removedProxyProviders) > 0 {
		for _, group := range raw.ProxyGroup {
			use, ok := group["use"].([]any)
			if !ok {
				continue
			}
			kept := use[:0]
			for _, item := range use {
				if name, ok := item.(string); ok && removedProxyProviders[name] {
					continue
				}
				kept = append(kept, item)
			}
			group["use"] = kept
		}
	}
	filter := func(rules []string) []string {
		kept := make([]string, 0, len(rules))
		for _, rule := range rules {
			parts := strings.Split(rule, ",")
			kind := strings.ToUpper(strings.TrimSpace(parts[0]))
			if drop[kind] {
				continue
			}
			if kind == "RULE-SET" && len(parts) > 1 &&
				removedRuleProviders[strings.TrimSpace(parts[1])] {
				continue
			}
			kept = append(kept, rule)
		}
		return kept
	}
	raw.Rule = filter(raw.Rule)
	for name, rules := range raw.SubRules {
		raw.SubRules[name] = filter(rules)
	}
	// Domestic direct without geo: insert .cn suffix before MATCH.
	for i, rule := range raw.Rule {
		if strings.HasPrefix(strings.ToUpper(strings.TrimSpace(rule)), "MATCH") {
			raw.Rule = append(raw.Rule, "")
			copy(raw.Rule[i+1:], raw.Rule[i:])
			raw.Rule[i] = "DOMAIN-SUFFIX,cn,DIRECT"
			break
		}
	}
	log.Warnln("ios: geo rules and remote providers stripped for tunnel parse")
}

func providerType(mapping map[string]any) string {
	if value, ok := mapping["type"].(string); ok {
		return strings.ToLower(strings.TrimSpace(value))
	}
	return ""
}

func withPlatformLimits(cfg *config.Config) *config.Config {
	if runtime.GOOS == "ios" {
		// The core runs inside the packet tunnel extension: the TUN
		// arrives as a descriptor, the app talks to the core over
		// provider messages, and every listener or background updater
		// only spends the extension's small memory budget.
		cfg.General.MixedPort = 0
		cfg.General.Port = 0
		cfg.General.SocksPort = 0
		cfg.General.RedirPort = 0
		cfg.General.TProxyPort = 0
		cfg.General.Tun.Enable = false
		cfg.General.GeoAutoUpdate = false
		cfg.General.Sniffing = false
		cfg.DNS.Listen = ""
		cfg.Profile.StoreSelected = false
		cfg.Profile.StoreFakeIP = false
		if cfg.Sniffer != nil {
			cfg.Sniffer.Enable = false
		}
	}
	if cfg.NTP.WriteToSystem && !systemTimeWritable {
		log.Warnln("ntp write-to-system ignored: this platform does not let apps set the system time")
		cfg.NTP.WriteToSystem = false
	}
	return cfg
}

func runningConfigPath() string {
	return filepath.Join(constant.Path.HomeDir(), "config.yaml")
}

func loadSetupConfig(params *SetupParams) (*config.Config, error) {
	path := runningConfigPath()
	if params.Base != nil {
		return loadConfigWithBase(params.Base, path)
	}
	return loadConfig(path)
}

func applyConfig(params *SetupParams) error {
	runtime.GC()
	configMu.Lock()
	defer configMu.Unlock()

	applyOptions(params.Options)
	recordSetupStage("parsing config")
	cfg, err := loadSetupConfig(params)
	recordSetupStage("config parsed")
	if err != nil {
		// The fallback is what keeps the listeners serving while the host
		// reports the error, but it applies a config with no proxies in it.
		// From the UI that is indistinguishable from a subscription that went
		// dead: the profile still lists every node, every delay test answers
		// Timeout, and nothing routes. Name the real cause in the log.
		logError(
			"config apply failed, falling back to the built-in default - no proxies will be available: %v",
			err,
		)
		fallback, fallbackErr := config.ParseRawConfig(config.DefaultRawConfig())
		if fallbackErr != nil {
			return err
		}
		cfg = fallback
	}

	currentConfig = cfg
	recordSetupStage("applying config to hub")
	hub.ApplyConfig(cfg)
	recordSetupStage("hub applied")
	currentRuleTable.observe()
	patchSelectGroup(params.SelectedMap)
	recordSetupStage("updating listeners")
	updateListeners(cfg)
	recordSetupStage("listeners updated")
	// After the listeners: a probe sent while the TUN is rebuilt carries the
	// older epoch, and its failure goes with it.
	bumpRouteEpoch()
	reconcileGeoUpdater()
	scheduleLoadMemoryRelease()
	if err != nil {
		// The host tells this apart from a call that failed: the default config runs.
		return &MethodError{Code: "config_rejected", Message: err.Error()}
	}
	return nil
}

func updateConfig(params *UpdateParams) error {
	configMu.Lock()
	defer configMu.Unlock()
	if currentConfig == nil {
		return errConfigNotApplied
	}

	general := currentConfig.General
	if params.MixedPort != nil {
		general.MixedPort = *params.MixedPort
	}
	if params.AllowLan != nil {
		general.AllowLan = *params.AllowLan
	}
	if params.FindProcessMode != nil {
		general.FindProcessMode = *params.FindProcessMode
		tunnel.SetFindProcessMode(general.FindProcessMode)
	}
	if params.TCPConcurrent != nil {
		general.TCPConcurrent = *params.TCPConcurrent
		dialer.SetTcpConcurrent(general.TCPConcurrent)
	}
	if params.UnifiedDelay != nil {
		general.UnifiedDelay = *params.UnifiedDelay
		adapter.UnifiedDelay.Store(general.UnifiedDelay)
	}
	routeChange := routeUnchanged
	if params.Mode != nil {
		if general.Mode != *params.Mode {
			routeChange = routeMoved
		}
		general.Mode = *params.Mode
		tunnel.SetMode(general.Mode)
	}
	if params.LogLevel != nil {
		general.LogLevel = *params.LogLevel
		log.SetLevel(general.LogLevel)
	}
	// Turning IPv6 on moves a direct dial to another exit address while the
	// route it takes stays the same.
	if params.IPv6 != nil {
		if general.IPv6 != *params.IPv6 {
			routeChange = routeReset
		}
		general.IPv6 = *params.IPv6
		resolver.DisableIPv6 = !general.IPv6
	}
	if params.Tun != nil {
		patchTun(&general.Tun, params.Tun)
	}
	patchController(params)
	if params.Authentication != nil {
		applyAuthentication(currentConfig, *params.Authentication)
	}
	if params.Options != nil {
		applyOptions(*params.Options)
	}

	updateListeners(currentConfig)
	for geoType, link := range params.GeoXUrl {
		setGeoResourceUrl(geoType, link)
	}
	syncGeoUpdater(params.GeoAutoUpdate, params.GeoUpdateInterval)
	if routeChange != routeUnchanged {
		changeRoute(routeChange)
	}
	return nil
}

func applyOptions(options CoreOptions) {
	setTestURL(options.TestURL)
	provider.SetDefaultTestTimeout(timeoutFromMillis(options.DelayTestTimeout, 0))
	skipCertVerify.Store(options.SkipCertVerify)
}

func patchTun(target *LC.Tun, params *tunSchema) {
	target.Enable = params.Enable
	if params.AutoRoute != nil {
		target.AutoRoute = *params.AutoRoute
	}
	if params.Device != nil {
		target.Device = *params.Device
	}
	if params.Stack != nil {
		target.Stack = *params.Stack
	}
}

func routeConfig(cfg *config.Config) *route.Config {
	controller := cfg.Controller
	routeCfg := &route.Config{
		Addr:        controller.ExternalController,
		TLSAddr:     controller.ExternalControllerTLS,
		UnixAddr:    controller.ExternalControllerUnix,
		PipeAddr:    controller.ExternalControllerPipe,
		RoutingMark: controller.ExternalControllerRoutingMark,
		Secret:      controller.Secret,
		DohServer:   controller.ExternalDohServer,
		IsDebug:     cfg.General.LogLevel == log.DEBUG,
		Cors: route.Cors{
			AllowOrigins:        controller.Cors.AllowOrigins,
			AllowPrivateNetwork: controller.Cors.AllowPrivateNetwork,
		},
	}
	if cfg.TLS != nil {
		routeCfg.Certificate = cfg.TLS.Certificate
		routeCfg.PrivateKey = cfg.TLS.PrivateKey
		routeCfg.ClientAuthType = cfg.TLS.ClientAuthType
		routeCfg.ClientAuthCert = cfg.TLS.ClientAuthCert
		routeCfg.EchKey = cfg.TLS.EchKey
	}
	return routeCfg
}

func patchController(params *UpdateParams) {
	controller := currentConfig.Controller
	address, secret := controller.ExternalController, controller.Secret
	if params.ExternalController != nil {
		address = *params.ExternalController
	}
	if params.Secret != nil {
		secret = *params.Secret
	}
	if address == controller.ExternalController && secret == controller.Secret {
		return
	}
	controller.ExternalController, controller.Secret = address, secret
	route.ReCreateServer(routeConfig(currentConfig))
}

func applyAuthentication(cfg *config.Config, authentication []string) {
	users := make([]auth.AuthUser, 0, len(authentication))
	for _, line := range authentication {
		if user, pass, found := strings.Cut(line, ":"); found {
			users = append(users, auth.AuthUser{User: user, Pass: pass})
		}
	}
	cfg.General.Authentication = authentication
	cfg.Users = users
	authStore.Default.SetAuthenticator(auth.NewAuthenticator(users))
	if len(users) > 0 {
		// A loopback exemption would let any local app bypass the credentials.
		cfg.General.SkipAuthPrefixes = nil
		inbound.SetSkipAuthPrefixes(nil)
	}
}
