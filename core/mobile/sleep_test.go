package mobile

import (
	"path/filepath"
	"slices"
	"testing"

	"github.com/mtpali/FirefoxVPN/core/internal/config"
	"github.com/mtpali/FirefoxVPN/core/internal/routing"
)

// The phone's proxy never sleeps: the setting is turned off on start,
// whatever the config said.
func TestPhoneNeverSleeps(t *testing.T) {
	path := filepath.Join(t.TempDir(), config.FileName)
	cfg := config.Default()
	if cfg.Proxy.IdleSleep == 0 {
		t.Fatal("the default sleeps; the phone turns it off")
	}
	if err := config.Save(path, cfg); err != nil {
		t.Fatal(err)
	}
	if err := prepareMobileConfig(path); err != nil {
		t.Fatal(err)
	}
	loaded, _, err := config.Load(path)
	if err != nil {
		t.Fatal(err)
	}
	if loaded.Proxy.IdleSleep != 0 {
		t.Fatalf("idle_sleep %v", loaded.Proxy.IdleSleep)
	}
}

func TestPhoneIranRoutingOnFirstRunOnly(t *testing.T) {
	path := filepath.Join(t.TempDir(), config.FileName)
	start := func() config.Config {
		t.Helper()
		if err := prepareMobileConfig(path); err != nil {
			t.Fatal(err)
		}
		cfg, created, err := config.Load(path)
		if err != nil || created {
			t.Fatalf("load after start: created=%t err=%v", created, err)
		}
		if err := cfg.Validate(); err != nil {
			t.Fatal(err)
		}
		return cfg
	}
	cfg := start()
	if !cfg.Routing.Enabled || cfg.Routing.Region != "ir" || !slices.Equal(cfg.Routing.Direct, routing.RegionRules("ir")) || cfg.Proxy.IdleSleep != 0 {
		t.Fatalf("unexpected default settings: %+v", cfg.Routing)
	}
	if cfg.Proxy.Country != "" || cfg.Proxy.Server != "" {
		t.Fatal("routing preset changed the exit server")
	}
	cfg.Routing.Region = "tr"
	cfg.Routing.Direct = routing.RegionRules("tr")
	if err := config.Save(path, cfg); err != nil {
		t.Fatal(err)
	}
	cfg = start()
	if cfg.Routing.Region != "tr" || !cfg.Routing.Enabled {
		t.Fatal("overrode a saved country")
	}
	cfg.Routing.Enabled = false
	if err := config.Save(path, cfg); err != nil {
		t.Fatal(err)
	}
	if start().Routing.Enabled {
		t.Fatal("overrode disabled routing")
	}
}

func TestPhoneProxySharedByDefault(t *testing.T) {
	path := filepath.Join(t.TempDir(), config.FileName)
	load := func() config.Config {
		t.Helper()
		if err := prepareMobileConfig(path); err != nil {
			t.Fatal(err)
		}
		cfg, _, err := config.Load(path)
		if err != nil {
			t.Fatal(err)
		}
		return cfg
	}
	cfg := load()
	if cfg.Proxy.Listen != "0.0.0.0:8080" || cfg.Dashboard.Listen != config.DefaultDashboardListen {
		t.Fatal("wrong listener scope")
	}
	cfg.Proxy.Listen = "127.0.0.1:10900"
	cfg.Proxy.Username, cfg.Proxy.Password = "test", "example"
	if err := config.Save(path, cfg); err != nil {
		t.Fatal(err)
	}
	next := load()
	if next.Proxy.Listen != cfg.Proxy.Listen || next.Proxy.Username != cfg.Proxy.Username || next.Proxy.Password != cfg.Proxy.Password {
		t.Fatal("did not preserve local-only access, port and login")
	}
}
