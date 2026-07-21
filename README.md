![ci](https://github.com/PradeepKandepaneni/golden-path/actions/workflows/ci.yaml/badge.svg)

![ci](https://github.com/PradeepKandepaneni/golden-path/actions/workflows/ci.yaml/badge.svg)

# golden-path

A minimal, **runnable-for-free** platform-engineering golden path: open a PR and a
service gets tested, containerised, and deployed to Kubernetes by an automated
pipeline — no clicking, no tickets, no cloud bill.

The tiny Go service in here is deliberately boring. **The service is not the
point — the paved road around it is.** This repo demonstrates the pattern a
platform team gives its developers: a single, opinionated path from code to a
running workload, with the boring-but-critical parts (testing, immutable image
tags, health checks, a hardened pod) built in by default.

> Runs end-to-end on your laptop with a local [`kind`](https://kind.sigs.k8s.io/)
> cluster and in CI on GitHub's free runners. **Total cost to run this repo: $0.**

---

## Architecture

```
  git push / PR
        │
        ▼
┌─────────────────────┐     ┌──────────────────────────────────────────┐
│  GitHub Actions     │     │            local (make up)               │
│  ─────────────      │     │            ─────────────                 │
│  1. go vet + test   │     │  same steps, against a kind cluster on   │
│  2. docker build    │     │  your machine — curl localhost:8080      │
│  3. kind create     │     └──────────────────────────────────────────┘
│  4. load image      │
│  5. kubectl apply   │            image tag = git SHA (immutable)
│  6. rollout status  │            distroless + non-root pod
│  7. smoke test      │            readiness / liveness probes
└─────────────────────┘
```

## Run it locally (zero cost)

Prerequisites: `go`, `docker`, [`kind`](https://kind.sigs.k8s.io/docs/user/quick-start/#installation), `kubectl`, `make`.

```bash
make up      # create kind cluster, build image, load it, deploy, smoke test
curl localhost:8080/
make down    # tear the cluster down when you're done
```

`make help` lists every target. To iterate on just the code without a cluster:

```bash
make run     # runs the service on localhost:8080
make test    # unit tests
```

## What the pipeline actually does

Every push and PR runs [`.github/workflows/ci.yaml`](.github/workflows/ci.yaml):

1. **Test gate** — `go vet` and unit tests must pass before anything is built.
2. **Build** — a multi-stage [`Dockerfile`](Dockerfile) produces a static binary
   on a `distroless` non-root base (small image, minimal attack surface).
3. **Immutable tag** — the image is tagged with the **git SHA**, and the
   manifest is pinned to that exact tag before deploy. No `:latest`, ever.
4. **Ephemeral cluster** — a `kind` cluster is created inside the runner.
5. **Deploy + verify** — manifests are applied and the job **fails** unless the
   rollout completes and a smoke test gets a real response from the service.

Because it deploys to a throwaway cluster and asserts the app actually serves
traffic, a green check here means the golden path genuinely works — not just
that the code compiled.

## Roadmap — the credibility layers

This is the **thin slice**: one service, end-to-end, green. Each item below bolts
onto the working spine without changing it. (Build them one at a time; a finished
thin slice beats a half-built everything.)

- [ ] **Supply-chain security** — generate an SBOM with `syft` and scan the image
      with `trivy` in CI; fail the build on critical CVEs.
- [ ] **Policy as code** — enforce the pod hardening (non-root, no privilege
      escalation, dropped capabilities) cluster-wide with `kyverno` or OPA
      Gatekeeper, so the golden path is guaranteed, not just suggested.
- [ ] **GitOps delivery** — hand deploys to `Argo CD`: commits to a manifests
      repo become the source of truth instead of imperative `kubectl apply`.
- [ ] **Real infrastructure** — a `Terraform`/`OpenTofu` module for an **EKS**
      cluster as the documented "production" path. Spin up only to capture
      evidence, then `terraform destroy` — EKS is **not** free
      (~$0.10/hr control plane + nodes), so never leave it running.

## Cost

| Piece                         | Cost           |
|-------------------------------|----------------|
| GitHub Actions (public repo)  | Free, unlimited |
| Local `kind` cluster          | Free (your CPU) |
| All tooling (Go, Terraform, ArgoCD, syft, trivy, kyverno) | Free / open source |
| **EKS** (roadmap, optional)   | **Paid** — destroy when done |

## License

MIT. Use it, fork it, rip out the parts you need.
