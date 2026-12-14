# Makefile — build & run rhole via docker compose.
#
# The image tag is taken from `git describe --tags`, so every build produces a
# uniquely tagged image (e.g. `rhole:v0.5.0-17-ga292f7e`).
#
#   make build            # build the image, tagged with the current git describe
#   make up               # start server + client
#   make down             # stop & remove the containers
#   make log              # follow the logs
#   make version          # print the tag that would be used
#
# Other useful targets:
#   make build-push       # build and push to a registry (set REGISTRY=...)
#   make shell            # open a shell in the server container
#   make clean            # remove the built images

SHELL := /bin/bash
.DEFAULT_GOAL := build

# Compose reads .env automatically; IMAGE_TAG/VERSION are exported by the
# targets below so that `docker compose` picks them up.
COMPOSE := docker compose

# `git describe --tags` needs the git history and tags. When they are missing
# (shallow clone, exported tarball) fall back to a short sha, then to "dev".
GIT_DESCRIBE := $(shell git describe --tags --always --dirty 2>/dev/null || echo dev)

# The tag of the image and the version reported by the binary.
IMAGE_TAG ?= $(GIT_DESCRIBE)
VERSION ?= $(GIT_DESCRIBE)

# Registry prefix used by `make build-push`.
REGISTRY ?=

.PHONY: build build-push up down restart ps log shell version clean help

## Build the image; the tag comes from `git describe --tags`.
build:
	@echo ">> building image rhole:$(IMAGE_TAG)"
	@IMAGE_TAG=$(IMAGE_TAG) VERSION=$(VERSION) $(COMPOSE) build

## Build the image and push it to $(REGISTRY)/rhole:$(IMAGE_TAG).
build-push:
	@test -n "$(REGISTRY)" || { echo "REGISTRY is required, e.g. make build-push REGISTRY=ghcr.io/me"; exit 1; }
	@echo ">> building image $(REGISTRY)/rhole:$(IMAGE_TAG)"
	@IMAGE_TAG=$(IMAGE_TAG) VERSION=$(VERSION) $(COMPOSE) build
	@docker tag rhole:$(IMAGE_TAG) $(REGISTRY)/rhole:$(IMAGE_TAG)
	@docker push $(REGISTRY)/rhole:$(IMAGE_TAG)

## Start the server and the client.
up:
	@IMAGE_TAG=$(IMAGE_TAG) VERSION=$(VERSION) $(COMPOSE) up -d

## Stop and remove the containers.
down:
	@$(COMPOSE) down

## Restart the containers.
restart: down up

## Show the container status.
ps:
	@$(COMPOSE) ps

## Follow the container logs.
log:
	@$(COMPOSE) logs -f

## Open a shell in the server container.
shell:
	@$(COMPOSE) exec server /bin/sh

## Print the tag that the next build would use.
version:
	@echo "$(IMAGE_TAG)"

## Remove the built images.
clean:
	@$(COMPOSE) down --rmi local 2>/dev/null || true
	@-docker image rm rhole:$(IMAGE_TAG) 2>/dev/null || true

## Show this help.
help:
	@grep -E '^## ' $(MAKEFILE_LIST) | sed -e 's/## //'
