{
  description = "Self-test flake for harryaskham/gh-actions FlakeHub workflows";

  # No inputs: tiny /bin/sh derivations whose store paths change with every
  # commit, so each run uploads fresh paths and the verify job proves FlakeHub
  # Cache serves a two-path closure that no public cache has, plus the Crane
  # dependency build behind it, and not the other build-time input.
  outputs = {self}: let
    systems = ["x86_64-linux" "aarch64-linux" "aarch64-darwin"];
    rev = self.rev or self.dirtyRev or "unknown";
    forAllSystems = f:
      builtins.listToAttrs (map (system: {
          name = system;
          value = f system;
        })
        systems);
  in {
    packages = forAllSystems (system: rec {
      dep = derivation {
        name = "gh-actions-selftest-dep";
        inherit system;
        builder = "/bin/sh";
        args = ["-c" "echo ${rev} > $out"];
      };
      # Stand-ins for build-time-only inputs: a Crane dependency build
      # (buildDepsOnly: <pname>-deps, doInstallCargoArtifacts) that the
      # workflow must push, and another *-deps that it must not.
      deps = derivation {
        name = "gh-actions-selftest-deps";
        inherit system;
        doInstallCargoArtifacts = "1";
        builder = "/bin/sh";
        args = ["-c" "echo cargo ${rev} > $out"];
      };
      other-deps = derivation {
        name = "gh-actions-selftest-npm-deps";
        inherit system;
        builder = "/bin/sh";
        args = ["-c" "echo npm ${rev} > $out"];
      };
      # Reads both at build time but keeps only dep: its closure is two paths.
      top = derivation {
        name = "gh-actions-selftest";
        inherit system;
        builder = "/bin/sh";
        args = ["-c" "read a < ${deps}; read b < ${other-deps}; echo ${dep} > $out"];
      };
      default = top;
    });
  };
}
