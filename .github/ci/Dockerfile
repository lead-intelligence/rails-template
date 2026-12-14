# syntax=docker/dockerfile:1
# The image CI runs in (.github/workflows/ci.yml), published by
# .github/workflows/ci-image.yml: production's Debian and libvips (Dockerfile),
# the tools the tests use and the template's gems already built, so a run only
# installs the gems its app changed.

# From .ruby-version (ci-image.yml)
ARG RUBY_VERSION
FROM docker.io/library/ruby:$RUBY_VERSION-slim

# The system tests' Chrome, with no browser window: the full chromium also runs
# its toolbar and tabs, which no test sees, and this one uses a third less CPU.
# Ferrum looks for it as chromium. It sends no language unless told: the full one
# sends English. libssl-dev builds the openssl gem, which webauthn needs.
RUN apt-get update -qq && \
    apt-get install --no-install-recommends -y build-essential chromium-headless-shell curl file fonts-liberation git libssl-dev libvips libyaml-dev pkg-config && \
    printf '#!/bin/sh\nexec chromium-headless-shell --accept-lang=en-US,en "$@"\n' >/usr/local/bin/chromium && \
    chmod +x /usr/local/bin/chromium && \
    rm -rf /var/lib/apt/lists /var/cache/apt/archives

# The checkout belongs to another user than the container's root: git refuses
# it, and the tests that list the tracked files find none.
RUN git config --system --add safe.directory '*'

# charco_mobile is private and the image can be public: Bundler reads the gem
# with a build secret, then its code leaves the image, and each run fetches it.
COPY Gemfile Gemfile.lock /tmp/bundle/
RUN --mount=type=secret,id=BUNDLE_GITHUB__COM,env=BUNDLE_GITHUB__COM \
    cd /tmp/bundle && bundle install --jobs 4 && \
    rm -rf /tmp/bundle /usr/local/bundle/cache /usr/local/bundle/bundler/gems/charco_mobile-* /usr/local/bundle/bin/charco_mobile
