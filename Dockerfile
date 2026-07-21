# ---- build stage ----
FROM golang:1.22 AS build
WORKDIR /src

# Cache module downloads separately from source so rebuilds are fast.
COPY go.mod ./
RUN go mod download

COPY . .
# VERSION is passed in from CI (the git SHA). CGO off => a static binary that
# runs on distroless with no libc.
ARG VERSION=dev
RUN CGO_ENABLED=0 go build -ldflags "-X main.version=${VERSION}" -o /golden-path .

# ---- runtime stage ----
# distroless: no shell, no package manager, tiny attack surface. nonroot user.
FROM gcr.io/distroless/static-debian12:nonroot
COPY --from=build /golden-path /golden-path
EXPOSE 8080
USER nonroot:nonroot
ENTRYPOINT ["/golden-path"]
