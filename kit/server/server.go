// Package server provides an opinionated HTTP server wrapper around Echo.
//
// Server is the HTTP server primitive every kit-based service uses. It is
// intended to wrap *echo.Echo, wire graceful shutdown via errgroup.Group,
// and integrate with kit/observability's tracer and meter so that every
// service inherits tracing, metrics, and health endpoints by default.
//
// Owner: platform/server.
//
// Example:
//
//	srv, err := server.NewServer(":8080")
//	if err != nil {
//	    return err
//	}
//	return srv.Start(ctx)
//
// TODO: wrap *echo.Echo, wire graceful shutdown, and integrate with the
// observability package's tracer/meter.
package server

import (
	"context"
	"errors"
)

// Server is the HTTP server primitive every kit-based service uses.
//
// TODO: hold *echo.Echo and *http.Server; expose Echo via .Router() for tests.
type Server struct {
	// addr is the listen address, e.g. ":8080".
	addr string
	// TODO: add fields: echo *echo.Echo, httpSrv *http.Server, logger *slog.Logger.
}

// NewServer constructs a Server bound to the given address.
//
// TODO: validate addr, register default middleware, expose liveness/readiness.
func NewServer(addr string) (*Server, error) {
	if addr == "" {
		return nil, errors.New("server: addr must not be empty")
	}
	return &Server{addr: addr}, nil
}

// Start blocks until the server stops or ctx is cancelled.
//
// TODO: implement graceful shutdown via errgroup.Group.
func (s *Server) Start(ctx context.Context) error {
	_ = ctx
	// TODO: return s.httpSrv.ListenAndServe() wrapped in errgroup.
	return nil
}
