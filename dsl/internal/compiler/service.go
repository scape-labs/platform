package compiler

import (
	"github.com/scape-labs/platform/dsl/internal/parser"
	"github.com/scape-labs/platform/dsl/pkg/manifest"
)

// CompileService produces the core/v1 Service for the given service.yaml.
//
// TODO: pick ClusterIP vs LoadBalancer based on Tier.
func CompileService(_ *parser.Service) (manifest.Service, error) {
	return manifest.Service{}, nil
}
