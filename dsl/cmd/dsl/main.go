// Command dsl is the scape-labs deployment DSL CLI.
//
// It compiles and validates service.yaml files into Kubernetes manifests.
// The intended subcommands are apply, validate, diff, and render — today
// this is a hand-rolled stub that prints a description and exits.
//
// Owner: platform/dsl.
//
// Example:
//
//	dsl validate ./service.yaml
//	dsl apply ./service.yaml --env staging
//
// TODO: move real subcommands (apply, validate, diff, render) from
// scape-labs/dsl/cmd/dsl.
package main

import (
	"fmt"
	"os"
)

// rootCmd is the cobra root command.
//
// TODO: switch to github.com/spf13/cobra; today this is a hand-rolled stub.
var rootCmd = &cmd{
	name:        "dsl",
	description: "compile and validate scape-labs service.yaml files",
}

type cmd struct {
	name        string
	description string
	subcommands []subcmd
}

type subcmd struct {
	name string
	desc string
}

func main() {
	// TODO: parse os.Args[1:], dispatch to the matching subcommand, or print
	// usage when the args don't match.
	if len(os.Args) < 2 {
		fmt.Fprintf(os.Stderr, "%s — %s\n", rootCmd.name, rootCmd.description)
		fmt.Fprintln(os.Stderr, "TODO: print usage")
		os.Exit(2)
	}
	fmt.Fprintln(os.Stderr, "dsl: stub — no real commands implemented yet")
	os.Exit(1)
}
