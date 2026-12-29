# ZeroBounce Ruby SDK – test image (Ruby 3.4, as in the SDK CI matrix)
FROM ruby:3.4-alpine@sha256:9dcabcff41be1383e226da7504827406e535d3b694763881608240759dc68cdc

RUN apk add --no-cache build-base git

WORKDIR /app

COPY . .
# Gemfile.lock is BUNDLED WITH 2.5.23 (gemspec: bundler >= 2.5, < 5); the Ruby 3.4 image ships a newer Bundler.
RUN gem install bundler -v 2.5.23 && \
    bundle config set --local path 'vendor/bundle' && \
    bundle _2.5.23_ install

# The specs write fixture files, .rspec_status and coverage/ under /app, so the
# non-root test user owns it.
RUN chown -R 65532:65532 /app

USER 65532:65532

CMD ["bundle", "_2.5.23_", "exec", "rspec"]
